--!strict

-- HuntService (Phase 4 — Server-Authoritative Hunting Zone Orchestrator):
--   1. Validates HuntZone trigger (cooldown, equipped weapon, Range, not already hunting)
--      and fires EnterHuntZone to client
--   2. Validates SelectMonster (exists, not already reserved, within player Range)
--   3. Authoritatively rolls Dice Luck, Size Tier (with exact [1 in X] odds), and Mutation
--      then fires HuntApproved to client
--   4. Grants rewards before approval and retires the target on CompleteHunt; cleans up reservation on AbortHunt / death / leave

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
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
local BiomeMonsterService = require(script.Parent:WaitForChild("BiomeMonsterService"))

type HuntSession = {
	SessionId: string,
	StartedAt: number,
	ReservedMonsterId: string?,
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
local questHuntHook: ((Player, Types.RarityId, Types.MutationId) -> ())? = nil

-- Mystery Monster total roll rate across ANY hunt (0.2% = 1/500, 100% server-authoritative).
local MYSTERY_CHANCE = 0.002
type MysteryTestMode = "Normal" | "ForceHit" | "ForceMiss"
local mysteryTestMode: MysteryTestMode = "Normal"
local forcedMysterySpeciesId: string? = nil

function HuntService:GetMysteryChance(): number
	return MYSTERY_CHANCE
end

function HuntService:SetMysteryTestMode(mode: MysteryTestMode, speciesId: string?)
	if not RunService:IsStudio() then
		return
	end
	mysteryTestMode = mode
	forcedMysterySpeciesId = if speciesId and MonstersConfig.IsMystery(speciesId) then speciesId else nil
end

local function rollMysteryTrigger(): boolean
	if RunService:IsStudio() then
		if mysteryTestMode == "ForceHit" then
			return true
		elseif mysteryTestMode == "ForceMiss" then
			return false
		end
	end
	return rng:NextNumber() < MYSTERY_CHANCE
end

function HuntService:TestRollMystery(): boolean
	if not RunService:IsStudio() then
		return false
	end
	return rollMysteryTrigger()
end

function HuntService:SetQuestHuntHook(fn: (Player, Types.RarityId, Types.MutationId) -> ())
	questHuntHook = fn
end

function HuntService:IsPlayerHunting(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

local function rollDiceForProfile(
	profile: DataService.PlayerData,
	useLucky: boolean,
	luckMult: number,
	isBlizzardSpecial: boolean
): ({ number }, { number }, number, number, number, number, number)
	-- Lucky Hunt rolls both top-three pools independently, bypassing dice.
	if useLucky then
		return {}, {}, 0, 1, DiceConfig.UpgradeChance(1, 0, 1, true), 0, 1
	end

	local lineup = DiceConfig.GetPlayerDiceLineup(profile)
	if isBlizzardSpecial then
		-- Size probabilities blend linearly, so mean quality preserves gem odds without rolling dice.
		local mean, best = DiceConfig.QualityStats(lineup, luckMult)
		return {}, {}, 0, mean, 0, mean, best
	end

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
	local quality = DiceConfig.RollQuality(lineup, rolls, luckMult)
	local mean, best = DiceConfig.QualityStats(lineup, luckMult)
	return faces, rolls, total, quality, DiceConfig.UpgradeChance(quality, mean, best, false), mean, best
end

local function rollSizeTier(
	quality: number,
	useLucky: boolean,
	meanQuality: number,
	bestQuality: number
): (Types.SizeTierId, { Types.SizeStepEntry }, string)
	local sizeId, steps = DiceConfig.RollSize(quality, useLucky, rng, meanQuality, bestQuality)
	return sizeId, steps, NumberFormat.Odds(steps[#steps].OddsDenom)
end

local function rollMutation(
	quality: number,
	useLucky: boolean,
	meanQuality: number,
	bestQuality: number
): Types.MutationId
	local blizzard = EventService:IsBlizzardActive()
	return DiceConfig.RollMutation(quality, blizzard, useLucky, rng, meanQuality, bestQuality)
end

local function clearSession(player: Player)
	local s = sessions[player.UserId]
	if s then
		if s.PendingResult then
			BiomeMonsterService:ConsumeMonster(s.PendingResult.MonsterInstanceId)
		elseif s.ReservedMonsterId then
			BiomeMonsterService:ReleaseMonster(s.ReservedMonsterId, player.UserId)
		end
		sessions[player.UserId] = nil
	end
	BiomeMonsterService:ReleaseAllForUser(player.UserId)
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
		ReservedMonsterId = nil,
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

local function isRareCatchSpecies(result: Types.HuntResultPayload): boolean
	local biome = BiomesConfig.Get(result.BiomeId)
	if not biome or biome.Order <= 5 then
		return result.Rarity == "Secret" or result.Rarity == "Mythic"
	end
	-- Expansion rarity floors rise, so rank the final Luck reward within its roster.
	local roster = MonstersConfig.GetForBiome(biome.Id)
	for i = math.max(1, #roster - 1), #roster do
		if roster[i].Id == result.SpeciesId then
			return true
		end
	end
	return false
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
			-- Blizzard special monsters shatter into Blizzard Gems: NO egg and NO monster added to inventory!
			local reward = result.BlizzardGemsReward or 0
			if reward > 0 then
				DataService:AddBlizzardGems(player, reward, true)
			end
			DataService:SyncPlayer(player)
		else
			local owned = DataService:GrantMonster(player, result.SpeciesId, result.SizeId, result.MutationId, true)
			if result.IsMystery then
				DataService:Toast(
					player,
					`★ MYSTERY DISCOVERED! {result.SpeciesName} • {result.Rarity} [1/500]`,
					Color3.fromRGB(196, 118, 255)
				)
			elseif result.OriginalSpeciesId and result.OriginalSpeciesId ~= result.SpeciesId then
				DataService:Toast(
					player,
					`LUCK UPGRADE! {result.SpeciesName} • {result.Rarity}`,
					Color3.fromRGB(255, 215, 68)
				)
			end
			DataService:AddCash(player, result.CashBonus, true)
			DataService:AddBlizzardGems(player, result.EventCoinsBonus, true)
			DataService:SyncPlayer(player)

			local registry = remotes
			local rareSpecies = isRareCatchSpecies(result)
			local largeSize = SizesConfig.Get(result.SizeId).Order >= SizesConfig.Get("Massive").Order
			-- Match the mutation ranking used by Sizes.GetBestMutation.
			local rareMutation = SizesConfig.GetMutation(result.MutationId).IncomeMult
				>= SizesConfig.GetMutation("Rainbow").IncomeMult
			if owned and registry and (result.IsMystery or (rareSpecies and (largeSize or rareMutation))) then
				registry.Events.RareCatchBroadcast:FireAllClients(
					player.UserId,
					player.Name,
					result.Rarity,
					result.SpeciesName,
					result.SizeId,
					result.SizeSteps[#result.SizeSteps].OddsDenom,
					result.MutationId
				)
			end
			if owned and questHuntHook then
				questHuntHook(player, result.Rarity, result.MutationId)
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

local function onSelectMonster(player: Player, payload: any)
	local reg = remotes
	if not reg or typeof(payload) ~= "table" then
		return
	end
	local session = sessions[player.UserId]
	if not session or session.SessionId ~= payload.SessionId or session.PendingResult ~= nil then
		return
	end

	local monsterInstanceId = payload.MonsterInstanceId
	local wantLucky = payload.UseLucky == true
	if typeof(monsterInstanceId) ~= "string" then
		reg.Events.HuntRejected:FireClient(player, { SessionId = session.SessionId, Reason = "Invalid target." })
		return
	end

	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	local rec = BiomeMonsterService:GetMonster(monsterInstanceId)
	if not rec then
		reg.Events.HuntRejected:FireClient(player, { SessionId = session.SessionId, Reason = "Monster already left!" })
		return
	end

	local pos = session.LastValidatedPos
	local currentBiomeId = pos and BiomesConfig.GetHuntBiomeId(pos)
	if not currentBiomeId or rec.Biome.Id ~= currentBiomeId or os.clock() - session.LastPositionAt > 1.5 then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = "Fly into the monster's biome before hunting it.",
		})
		return
	end

	-- Authoritative deterministic position evaluation (identical math to client!)
	local serverNow = Workspace:GetServerTimeNow()
	local evalPose = BiomeMonsterService:EvaluateMonster(monsterInstanceId, serverNow)
	if not evalPose or evalPose.Finished then
		reg.Events.HuntRejected:FireClient(
			player,
			{ SessionId = session.SessionId, Reason = "Monster already exited!" }
		)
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

	-- Biome-only unlocking: Range >= biome.UnlockRange unlocks EVERY monster in that biome (no per-monster Range cap!)
	if profile.Range < rec.Biome.UnlockRange then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = `Locked biome! Requires {NumberFormat.Abbreviate(rec.Biome.UnlockRange)} Range`,
		})
		return
	end

	-- Gradual opening boundary check: monster must be inside the player's open accessible area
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
		BiomeMonsterService:ReserveMonster(monsterInstanceId, player.UserId, currentBiomeId, serverNow)
	if not okReserve then
		reg.Events.HuntRejected:FireClient(player, {
			SessionId = session.SessionId,
			Reason = reserveErr or "Already being hunted!",
		})
		return
	end

	session.ReservedMonsterId = monsterInstanceId

	local mode = player:GetAttribute("AdminMystery")
	local isMystery = mode == "MysteryOnce" or mode == "MysteryOn" or rollMysteryTrigger()
	local isBlizzardSpecial = not isMystery
		and (rec.IsBlizzardSpecial == true or BlizzardConfig.IsSpecialSpecies(rec.Species.Id))

	-- Validate Lucky Hunt availability before rolling.
	local useLucky = wantLucky
		and profile.LuckyHunts.Charges > 0
		and (not isBlizzardSpecial or BlizzardConfig.Rewards.ApplyLuckyHunt)

	local weapon = WeaponsConfig.GetOrDefault(profile.EquippedWeaponId)
	local mults = DataService:ComputeMultipliers(profile)
	local blizzardLuckBonus = 1 + math.clamp(profile.BlizzardDiceUpgrades or 0, 0, 15) * 0.01

	-- 100% Server-Authoritative Dice, Size, Mutation, and Mystery (0.2% = 1/500) rolls
	local diceFaces, diceRolls, totalLuck, quality, upgradeChance, meanQuality, bestQuality =
		rollDiceForProfile(profile, useLucky, mults.Luck * blizzardLuckBonus, isBlizzardSpecial)
	local diceTiers = if useLucky or isBlizzardSpecial then {} else DiceConfig.GetPlayerDiceLineup(profile)
	local rewardSpecies: MonstersConfig.MonsterSpeciesConfig
	if isMystery then
		local forced = if RunService:IsStudio() and forcedMysterySpeciesId
			then MonstersConfig.Get(forcedMysterySpeciesId)
			else nil
		rewardSpecies = forced or MonstersConfig.RollMystery(rng)
	elseif isBlizzardSpecial then
		rewardSpecies = rec.Species
	else
		rewardSpecies = MonstersConfig.RollUpgrade(rec.Species, upgradeChance, rng)
	end
	local sizeId, sizeSteps, oddsDisplay = rollSizeTier(quality, useLucky, meanQuality, bestQuality)
	local mutationId = rollMutation(quality, useLucky, meanQuality, bestQuality)
	local incomePerSec, sellValue =
		SizesConfig.ComputeStats(rewardSpecies.BaseIncome, rewardSpecies.SellValue, sizeId, mutationId)
	local cashBonus = if isBlizzardSpecial then 0 else math.max(25, math.floor(sellValue * 0.35 * mults.Cash + 0.5))
	local eventCoinsBonus = if isBlizzardSpecial then 0 else (10 + MonstersConfig.GetRewardOrder(rewardSpecies) * 5)
	local blizzardGemsReward = if isBlizzardSpecial then BlizzardConfig.ComputeGemReward(rec.Species.Id, sizeId) else 0
	local isNewIndex = (not isBlizzardSpecial) and (profile.Index.Unlocked[rewardSpecies.Id] == nil)

	local result: Types.HuntResultPayload = {
		SessionId = session.SessionId,
		MonsterInstanceId = monsterInstanceId,
		SpeciesId = rewardSpecies.Id,
		OriginalSpeciesId = rec.Species.Id,
		SpeciesName = rewardSpecies.Name,
		BiomeId = rec.Biome.Id,
		Rarity = rewardSpecies.Rarity,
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
		IsMystery = isMystery,
	}

	session.PendingResult = result
	-- Lock in costs and rewards before exposing the roll, even if the player leaves.
	grantApprovedHunt(player, result)
	if mode == "MysteryOnce" then
		player:SetAttribute("AdminMystery", nil)
	end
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

	-- Consume live world monster
	BiomeMonsterService:ConsumeMonster(result.MonsterInstanceId)

	local reg = remotes
	if reg then
		local rarity = RaritiesConfig.Get(result.Rarity)
		reg.Unreliable.WorldVFX:FireAllClients({
			Kind = "MonsterDissolve",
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

	serviceMaid:Connect(reg.Events.SelectMonster.OnServerEvent, onSelectMonster)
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
					or (s.PendingResult and now - s.LastPositionAt > 60)
				then
					local plr = Players:GetPlayerByUserId(userId)
					if plr then
						clearSession(plr)
					else
						BiomeMonsterService:ReleaseAllForUser(userId)
						sessions[userId] = nil
					end
				end
			end
		end
	end)
end

return HuntService
