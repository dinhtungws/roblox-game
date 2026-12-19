--!strict

-- HuntService (Phase 4 — Server-Authoritative Hunting Zone Orchestrator):
--   1. Validates HuntZone trigger (cooldown, equipped weapon, Range, not already hunting)
--      and fires EnterHuntZone to client
--   2. Validates SelectAnimal (exists, not already reserved, within player Range)
--   3. Authoritatively rolls Dice Luck, Size Tier (with exact [1 in X] odds), and Mutation
--      then fires HuntApproved to client
--   4. Grants rewards before approval and retires the target on CompleteHunt; cleans up reservation on AbortHunt / death / leave

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local DiceConfig = require(Config:WaitForChild("Dice"))
local EventsConfig = require(Config:WaitForChild("Events"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Types = require(Shared:WaitForChild("Types"))
local Maid = require(Shared:WaitForChild("Maid"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local BiomeAnimalService = require(script.Parent:WaitForChild("BiomeAnimalService"))

type HuntSession = {
	SessionId: string,
	StartedAt: number,
	ReservedAnimalId: string?,
	PendingResult: Types.HuntResultPayload?,
	Completed: boolean,
	LastValidatedPos: Vector3?,
	LastPositionAt: number,
	TravelBudget: number,
	LastBarrierWarnAt: number,
}

local HuntService = {
	Name = "HuntService",
}

local rng = Random.new()
local serviceMaid = Maid.new()
local remotes: RemotesRegistry.RemoteRegistry? = nil
local sessions: { [number]: HuntSession } = {}
local cooldownUntil: { [number]: number } = {}
local questHuntHook: ((Player, Types.RarityId, boolean) -> ())? = nil

function HuntService:SetQuestHuntHook(fn: (Player, Types.RarityId, boolean) -> ())
	questHuntHook = fn
end

function HuntService:IsPlayerHunting(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

local function rollDiceForProfile(
	profile: DataService.PlayerData,
	useLucky: boolean,
	luckMult: number
): ({ number }, { number }, number)
	-- Lucky Hunt rolls both top-three pools independently, bypassing dice.
	if useLucky then
		return {}, {}, 0
	end

	local lineup = DiceConfig.GetPlayerDiceLineup(profile)

	local faces: { number } = {}
	local rolls: { number } = {}
	local total = 1.0

	for _, tier in lineup do
		local face, mult = DiceConfig.RollSingleDie(tier, rng)
		table.insert(faces, face)
		table.insert(rolls, mult)
		total *= mult
	end

	total = math.max(1, math.floor(total * luckMult + 0.5))
	return faces, rolls, total
end

-- Presentation follows weapon Lucky, including the event weapon between Phoenix and Astral.
-- Columns are minimum Lucky, number of dice, rainbow dice, gold dice.
local weaponRows = {
	{ 1, 1, 0, 0 },
	{ 5, 2, 0, 0 },
	{ 22, 2, 0, 1 },
	{ 34, 3, 0, 1 },
	{ 50, 3, 0, 2 },
	{ 105, 4, 0, 2 },
	{ 220, 4, 0, 4 },
	{ 500, 5, 0, 5 },
	{ 5500, 5, 1, 4 },
	{ 22000, 6, 1, 5 },
	{ 36500, 6, 2, 4 },
	{ 60000, 7, 2, 5 },
	{ 120000, 7, 3, 4 },
	{ 195000, 8, 4, 4 },
	{ 650000, 8, 5, 3 },
}
local presentationRng = Random.new()
local function weaponRow(lucky: number, faces: { number }, rolls: { number }, total: number): { Types.DiceTier }
	local tiers: { Types.DiceTier } = {}
	if #faces == 0 then
		return tiers
	end
	local row = weaponRows[1]
	for _, candidate in weaponRows do
		if lucky >= candidate[1] then
			row = candidate
		end
	end
	local count = row[2]
	-- Fold overflow bonuses into the last visible die. Never discard paid bonuses.
	while #rolls > count do
		local extra = table.remove(rolls) :: number
		table.remove(faces)
		rolls[count] *= extra
	end
	-- Reveal factors of existing weapon luck, never add a second luck bonus.
	local remaining = lucky
	while #rolls < count do
		local choices = {}
		for face = 2, 6 do
			if remaining % face == 0 then
				table.insert(choices, face)
			end
		end
		local face = if #choices > 0 then choices[presentationRng:NextInteger(1, #choices)] else 1
		remaining /= face
		table.insert(faces, face)
		table.insert(rolls, face)
	end
	if count == 1 then
		rolls[1] = total
	end
	for i = 1, count do
		tiers[i] = if i <= row[3] then "Rainbow" elseif i <= row[3] + row[4] then "Gold" else "Normal"
	end
	return tiers
end

local function rollSizeTier(totalLuck: number, useLucky: boolean): (Types.SizeTierId, { Types.SizeStepEntry }, string)
	local sizeId, steps = DiceConfig.RollSize(totalLuck, useLucky, rng)
	return sizeId, steps, NumberFormat.Odds(steps[#steps].OddsDenom)
end

local function rollMutation(totalLuck: number, useLucky: boolean): Types.MutationId
	local blizzard = EventService:IsBlizzardActive()
	return DiceConfig.RollMutation(totalLuck, blizzard, useLucky, rng)
end

local function clearSession(player: Player)
	local s = sessions[player.UserId]
	if s then
		if s.PendingResult then
			BiomeAnimalService:ConsumeAnimal(s.PendingResult.AnimalInstanceId)
		elseif s.ReservedAnimalId then
			BiomeAnimalService:ReleaseAnimal(s.ReservedAnimalId, player.UserId)
		end
		sessions[player.UserId] = nil
	end
	BiomeAnimalService:ReleaseAllForUser(player.UserId)
end

local function getPortalReturnCFrame(): CFrame
	local lobby = Workspace:FindFirstChild("Lobby")
	local huntZone = lobby and (lobby:FindFirstChild("HuntingZone") or lobby:FindFirstChild("HuntingPortal"))
	local trigger = huntZone and huntZone:FindFirstChild("HuntZoneTrigger")
	if trigger and trigger:IsA("BasePart") then
		return CFrame.new(Vector3.new(0, BiomesConfig.LobbyFloorY + 3.5, trigger.Position.Z + 14))
	end
	return CFrame.new(0, 3.5, -44)
end

function HuntService:TryStartHunt(player: Player): boolean
	if sessions[player.UserId] ~= nil then
		return false
	end
	local now = os.clock()
	if now < (cooldownUntil[player.UserId] or 0) then
		return false
	end

	local profile = DataService:GetProfile(player)
	if not profile then
		return false
	end
	local weapon = WeaponsConfig.Get(profile.EquippedWeaponId)
	local character = player.Character
	if not character or not weapon or not profile.OwnedWeapons[weapon.Id] then
		return false
	end
	if character:GetAttribute("HeldItemKind") ~= "Weapon" then
		EconomyService:EquipWeaponTool(player, weapon.Id)
	end

	local sessionId = HttpService:GenerateGUID(false)
	local highestOrder = BiomesConfig.GetHighestUnlockedOrder(profile.Range)
	sessions[player.UserId] = {
		SessionId = sessionId,
		StartedAt = now,
		ReservedAnimalId = nil,
		PendingResult = nil,
		Completed = false,
		-- The intro may be skipped or braked in an earlier biome.
		LastValidatedPos = nil,
		LastPositionAt = now,
		TravelBudget = 12,
		LastBarrierWarnAt = 0,
	}
	cooldownUntil[player.UserId] = now + EventsConfig.HuntCooldownSeconds

	local waypointNames: { string } = {}
	for _, b in BiomesConfig.List do
		table.insert(waypointNames, b.WaypointName)
	end

	local reg = remotes
	if reg then
		local payload: Types.EnterHuntPayload = {
			SessionId = sessionId,
			PlayerRange = profile.Range,
			WeaponId = weapon.Id,
			HighestBiomeOrder = highestOrder,
			MinAllowedZ = BiomesConfig.GetMinAllowedZ(profile.Range),
			PortalReturnCFrame = getPortalReturnCFrame(),
			WaypointNames = waypointNames,
		}
		reg.Events.EnterHuntZone:FireClient(player, payload)

		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			reg.Unreliable.WorldVFX:FireAllClients({
				Kind = "PlatformSummon",
				Position = root.Position,
				Color = weapon.SlashColor,
				OriginUserId = player.UserId,
			})
		end
	end

	return true
end

local function grantApprovedHunt(player: Player, result: Types.HuntResultPayload)
	local profile = DataService:GetProfile(player)
	if profile then
		-- Consume Lucky Hunt charge once on approval.
		if result.UseLucky and profile.LuckyHunts.Charges > 0 then
			profile.LuckyHunts.Charges = math.max(0, profile.LuckyHunts.Charges - 1)
		end
		profile.Stats.TotalHunts += 1
		if result.IsBlizzardSpecial then
			-- Blizzard special animals shatter into Blizzard Gems: NO egg and NO animal added to inventory!
			local reward = result.BlizzardGemsReward or 0
			if reward > 0 then
				DataService:AddBlizzardGems(player, reward, true)
			end
			DataService:SyncPlayer(player)
		else
			local owned, isNew =
				DataService:GrantAnimal(player, result.SpeciesId, result.SizeId, result.MutationId, true)
			DataService:AddCash(player, result.CashBonus, true)
			DataService:AddEventCurrency(player, result.EventCoinsBonus, true)
			DataService:SyncPlayer(player)

			if questHuntHook then
				questHuntHook(player, result.Rarity, isNew)
			end

			if owned and not owned.OnPlot then
				local maxSlots = profile.PlotSlots or EventsConfig.StartingPlotSlots
				DataService:Toast(
					player,
					`Plot full ({maxSlots}/{maxSlots})! {result.SpeciesName} stored in Backpack.`,
					Color3.fromRGB(250, 204, 21)
				)
			end
		end
	end
end

local function onSelectAnimal(player: Player, payload: any)
	local reg = remotes
	if not reg or typeof(payload) ~= "table" then
		return
	end
	local session = sessions[player.UserId]
	if not session or session.SessionId ~= payload.SessionId or session.PendingResult ~= nil then
		return
	end

	local animalInstanceId = payload.AnimalInstanceId
	local wantLucky = payload.UseLucky == true
	if typeof(animalInstanceId) ~= "string" then
		reg.Events.HuntRejected:FireClient(player, { SessionId = session.SessionId, Reason = "Invalid target." })
		return
	end

	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	local rec = BiomeAnimalService:GetAnimal(animalInstanceId)
	if not rec then
		reg.Events.HuntRejected:FireClient(player, { SessionId = session.SessionId, Reason = "Animal already left!" })
		return
	end

	local pos = session.LastValidatedPos
	local currentBiomeId = pos and BiomesConfig.GetHuntBiomeId(pos)
	if not currentBiomeId or rec.Biome.Id ~= currentBiomeId or os.clock() - session.LastPositionAt > 1.5 then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = "Fly into the animal's biome before hunting it.",
		})
		return
	end

	-- Authoritative deterministic position evaluation (identical math to client!)
	local serverNow = Workspace:GetServerTimeNow()
	local evalPose = BiomeAnimalService:EvaluateAnimal(animalInstanceId, serverNow)
	if not evalPose or evalPose.Finished then
		reg.Events.HuntRejected:FireClient(player, { SessionId = session.SessionId, Reason = "Animal already exited!" })
		return
	end

	-- Validate client's clicked/claimed hit position against server deterministic position ± tolerance
	local HIT_POSITION_TOLERANCE = 24
	if typeof(payload.ClaimedPosition) == "Vector3" then
		local posErr = (payload.ClaimedPosition - evalPose.Position).Magnitude
		if posErr > HIT_POSITION_TOLERANCE then
			reg.Events.HuntRejected:FireClient(player, {
				SessionId = session.SessionId,
				Reason = "Target moved out of sync — click again!",
			})
			return
		end
	end

	-- Biome-only unlocking: Range >= biome.UnlockRange unlocks EVERY animal in that biome (no per-animal Range cap!)
	if profile.Range < rec.Biome.UnlockRange then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = `Locked biome! Requires {NumberFormat.Abbreviate(rec.Biome.UnlockRange)} Range`,
		})
		return
	end

	-- Gradual opening boundary check: animal must be inside the player's open accessible area
	local minAllowedZ = BiomesConfig.GetMinAllowedZ(profile.Range)
	if evalPose.Position.Z < minAllowedZ - 10 then
		local edge = BiomesConfig.GetSlidingEdgeState(profile.Range)
		local reqVal = if edge then edge.NextRange else rec.Biome.FullRange
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = `Requires {NumberFormat.Abbreviate(reqVal)} Range to open more`,
		})
		return
	end

	local okReserve, reserveErr =
		BiomeAnimalService:ReserveAnimal(animalInstanceId, player.UserId, currentBiomeId, serverNow)
	if not okReserve then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = reserveErr or "Already being hunted!",
		})
		return
	end

	session.ReservedAnimalId = animalInstanceId

	local isBlizzardSpecial = rec.IsBlizzardSpecial == true or BlizzardConfig.IsSpecialSpecies(rec.Species.Id)

	-- Validate Lucky Hunt availability before rolling.
	local useLucky = wantLucky
		and profile.LuckyHunts.Charges > 0
		and (not isBlizzardSpecial or BlizzardConfig.Rewards.ApplyLuckyHunt)

	local weapon = WeaponsConfig.GetOrDefault(profile.EquippedWeaponId)
	local mults = DataService:ComputeMultipliers(profile)
	local blizzardLuckBonus = 1 + (profile.BlizzardDiceUpgrades or 0) * 0.15

	-- 100% Server-Authoritative Dice, Size, and Mutation rolls
	local diceFaces, diceRolls, totalLuck = rollDiceForProfile(profile, useLucky, mults.Luck * blizzardLuckBonus)
	local diceTiers = weaponRow(weapon.Lucky, diceFaces, diceRolls, totalLuck)
	local sizeId, sizeSteps, oddsDisplay = rollSizeTier(totalLuck, useLucky)
	local mutationId = rollMutation(totalLuck, useLucky)
	local incomePerSec, sellValue =
		SizesConfig.ComputeStats(rec.Species.BaseIncome, rec.Species.SellValue, sizeId, mutationId)
	local cashBonus = if isBlizzardSpecial then 0 else math.max(25, math.floor(sellValue * 0.35 * mults.Cash + 0.5))
	local eventCoinsBonus = if isBlizzardSpecial then 0 else (10 + RaritiesConfig.Get(rec.Species.Rarity).Order * 5)
	local blizzardGemsReward = if isBlizzardSpecial then BlizzardConfig.ComputeGemReward(rec.Species.Id, sizeId) else 0
	local isNewIndex = (not isBlizzardSpecial) and (profile.Index.Unlocked[rec.Species.Id] == nil)

	local result: Types.HuntResultPayload = {
		SessionId = session.SessionId,
		AnimalInstanceId = animalInstanceId,
		SpeciesId = rec.Species.Id,
		SpeciesName = rec.Species.Name,
		BiomeId = rec.Biome.Id,
		Rarity = rec.Species.Rarity,
		SizeId = sizeId,
		MutationId = mutationId,
		OddsDisplay = oddsDisplay,
		SizeSteps = sizeSteps,
		DiceTiers = diceTiers,
		DiceFaces = diceFaces,
		DiceRolls = diceRolls,
		TotalLuck = totalLuck,
		IncomePerSec = incomePerSec,
		SellValue = sellValue,
		CashBonus = cashBonus,
		EventCoinsBonus = eventCoinsBonus,
		TargetPosition = evalPose.Position,
		WeaponId = weapon.Id,
		IsNewIndex = isNewIndex,
		UseLucky = useLucky,
		IsBlizzardSpecial = isBlizzardSpecial,
		BlizzardGemsReward = blizzardGemsReward,
	}

	session.PendingResult = result
	-- Lock in costs and rewards before exposing the roll, even if the player leaves.
	grantApprovedHunt(player, result)
	reg.Events.HuntApproved:FireClient(player, result)
end

local function onCompleteHunt(player: Player, payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local session = sessions[player.UserId]
	if not session or session.SessionId ~= payload.SessionId or session.Completed then
		return
	end
	local result = session.PendingResult
	if not result then
		clearSession(player)
		return
	end

	session.Completed = true
	sessions[player.UserId] = nil
	cooldownUntil[player.UserId] = os.clock() + EventsConfig.HuntCooldownSeconds

	-- Consume live world animal
	BiomeAnimalService:ConsumeAnimal(result.AnimalInstanceId)

	local reg = remotes
	if reg then
		local rarity = RaritiesConfig.Get(result.Rarity)
		reg.Unreliable.WorldVFX:FireAllClients({
			Kind = "AnimalDissolve",
			Position = result.TargetPosition,
			Color = rarity.PrimaryColor,
			OriginUserId = player.UserId,
		})
	end
end

local function onAbortHunt(player: Player, payload: any)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	if typeof(payload) == "table" and payload.SessionId ~= nil and payload.SessionId ~= session.SessionId then
		return
	end
	clearSession(player)
	cooldownUntil[player.UserId] = os.clock()
		+ (if session.PendingResult then EventsConfig.HuntCooldownSeconds else 1.5)
end

local function bindPortalTriggers()
	local function attach(inst: Instance)
		if not inst:IsA("BasePart") then
			return
		end
		serviceMaid:Connect(inst.Touched, function(hit: BasePart)
			local char = hit.Parent
			if not char then
				return
			end
			local plr = Players:GetPlayerFromCharacter(char)
			if plr then
				HuntService:TryStartHunt(plr)
			end
		end)
		local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			serviceMaid:Connect(prompt.Triggered, function(plr: Player)
				HuntService:TryStartHunt(plr)
			end)
		end
	end

	for _, inst in CollectionService:GetTagged("HuntZoneTrigger") do
		attach(inst)
	end
	serviceMaid:Connect(CollectionService:GetInstanceAddedSignal("HuntZoneTrigger"), attach)
end

local function onHuntPositionUpdate(player: Player, payload: any)
	local reg = remotes
	if not reg or typeof(payload) ~= "table" then
		return
	end
	local session = sessions[player.UserId]
	if not session or session.SessionId ~= payload.SessionId or session.PendingResult ~= nil then
		return
	end
	local pos = payload.Position
	if typeof(pos) ~= "Vector3" then
		return
	end
	-- Reject NaN/Inf positions
	if
		pos.X ~= pos.X
		or pos.Y ~= pos.Y
		or pos.Z ~= pos.Z
		or math.abs(pos.Y) > 5000
		or math.abs(pos.X) > 5000
		or math.abs(pos.Z) > 5000
	then
		return
	end

	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	local edge = BiomesConfig.GetSlidingEdgeState(profile.Range)
	local nextLocked = BiomesConfig.GetNextLocked(profile.Range)
	local minAllowedZ = BiomesConfig.GetMinAllowedZ(profile.Range)
	local hasBarrier = edge ~= nil or nextLocked ~= nil
	local safeZLimit = if hasBarrier then (minAllowedZ + 10) else BiomesConfig.MapMinZ
	local clampedX = math.clamp(pos.X, BiomesConfig.MapMinX, BiomesConfig.MapMaxX)
	local clampedZ = math.clamp(pos.Z, safeZLimit, BiomesConfig.MapMaxZ)
	local groundY = BiomesConfig.GetGroundYAtZ(clampedZ)
	local clampedY = math.clamp(pos.Y, groundY + 12, groundY + 64)

	-- Free flight runs at 68 studs/s. Carry a bounded allowance across reports
	-- so packet jitter is tolerated without granting extra distance per packet.
	if not BiomesConfig.GetHuntBiomeId(pos) then
		return
	end
	local previous = session.LastValidatedPos
	local receivedAt = os.clock()
	if not previous then
		-- The tour can stop anywhere from the valley entrance to the
		-- furthest unlocked waypoint, including a skip to that waypoint.
		local destination = BiomesConfig.GetByOrder(BiomesConfig.GetHighestUnlockedOrder(profile.Range))
		local destinationZ = math.max(safeZLimit, BiomesConfig.GetEntryZ(destination) - 56)
		if pos.Z < destinationZ - 24 then
			reg.Events.HuntPositionCorrect:FireClient(player, {
				SessionId = session.SessionId,
				Position = Vector3.new(clampedX, clampedY, destinationZ),
			})
			return
		end
	else
		local budget = math.min(100, session.TravelBudget + (receivedAt - session.LastPositionAt) * 70)
		local distance = Vector2.new(clampedX - previous.X, clampedZ - previous.Z).Magnitude
		if distance > budget then
			reg.Events.HuntPositionCorrect:FireClient(player, { SessionId = session.SessionId, Position = previous })
			return
		end
		session.TravelBudget = budget - distance
	end
	session.LastPositionAt = receivedAt

	-- Server-side gradual open-edge & locked biome barrier enforcement!
	if hasBarrier and pos.Z < minAllowedZ + 4 then
		local corrected = Vector3.new(clampedX, clampedY, minAllowedZ + 12)
		session.LastValidatedPos = corrected
		local now = os.clock()
		local reason: string? = nil
		if now - session.LastBarrierWarnAt >= 1.2 then
			session.LastBarrierWarnAt = now
			if edge then
				reason = `Requires {NumberFormat.Abbreviate(edge.NextRange)} Range to open more`
			elseif nextLocked then
				reason = `Requires {NumberFormat.Abbreviate(nextLocked.UnlockRange)} Range`
			end
		end
		reg.Events.HuntPositionCorrect:FireClient(player, {
			SessionId = session.SessionId,
			Position = corrected,
			Reason = reason,
		})
		return
	end

	-- Also clamp extreme out-of-bounds exploits
	if math.abs(pos.X - clampedX) > 12 or math.abs(pos.Z - clampedZ) > 12 or math.abs(pos.Y - clampedY) > 16 then
		local corrected = Vector3.new(clampedX, clampedY, clampedZ)
		session.LastValidatedPos = corrected
		reg.Events.HuntPositionCorrect:FireClient(player, {
			SessionId = session.SessionId,
			Position = corrected,
		})
		return
	end

	session.LastValidatedPos = Vector3.new(clampedX, clampedY, clampedZ)
end

function HuntService:Init()
	remotes = RemotesRegistry.Get()
	local reg = remotes :: RemotesRegistry.RemoteRegistry

	serviceMaid:Connect(reg.Events.SelectAnimal.OnServerEvent, onSelectAnimal)
	serviceMaid:Connect(reg.Events.CompleteHunt.OnServerEvent, onCompleteHunt)
	serviceMaid:Connect(reg.Events.AbortHunt.OnServerEvent, onAbortHunt)
	serviceMaid:Connect(reg.Unreliable.HuntPositionUpdate.OnServerEvent, onHuntPositionUpdate)
end

function HuntService:Start()
	bindPortalTriggers()

	serviceMaid:Connect(Players.PlayerRemoving, function(player: Player)
		clearSession(player)
		cooldownUntil[player.UserId] = nil
	end)

	-- Watchdog clears orphaned sessions after 180s
	task.spawn(function()
		while true do
			task.wait(10)
			local now = os.clock()
			for userId, s in pairs(sessions) do
				if
					(not s.PendingResult and now - s.StartedAt > 180)
					or (s.PendingResult and now - s.LastPositionAt > 40)
				then
					local plr = Players:GetPlayerByUserId(userId)
					if plr then
						clearSession(plr)
					else
						BiomeAnimalService:ReleaseAllForUser(userId)
						sessions[userId] = nil
					end
				end
			end
		end
	end)
end

return HuntService
