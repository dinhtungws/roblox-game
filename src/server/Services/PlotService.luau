--!strict

-- PlotService:
--   - Assigns each player a dedicated free-roam pasture plot in Workspace.Lobby.Plots
--   - Server stores ownership & replicates lightweight PlotRosterJson attribute on Plot_N
--     (all 3D monster rendering & free-roam movement run smoothly on the client for performance!)
--   - Server-authoritative MonsterPlotAction RemoteFunction:
--       Equip | Pickup | PickupAll | Sell | EquipBest | SellAllBackpack

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FARM_MONSTERS_COLLISION_GROUP = "FarmMonsters"

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local EventsConfig = require(Config:WaitForChild("Events"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local Quests = require(Config:WaitForChild("Quests"))
local Monsters = require(Config:WaitForChild("Monsters"))
local eggRandom = Random.new()
local Board = require(script.Parent:WaitForChild("UpgradeBoard"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local PlotService = {
	Name = "PlotService",
}

local playerPlotIndex: { [number]: number } = {}
local plotOwnerByIndex: { [number]: number } = {}
local lastHomeTeleportAt: { [number]: number } = {}
local serviceMaid = Maid.new()

local function getPlotModel(plotIdx: number): Model?
	local lobby = Workspace:FindFirstChild("Lobby")
	local plots = lobby and lobby:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	local p = plots:FindFirstChild(`Plot_{plotIdx}`)
	return if p and p:IsA("Model") then p else nil
end

local function updateOwnerSign(plotIdx: number, text: string)
	local plot = getPlotModel(plotIdx)
	if not plot then
		return
	end
	local signPart = plot:FindFirstChild("OwnerSign")
	if signPart then
		local bb = signPart:FindFirstChild("WorldSign")
		local lbl = bb and bb:FindFirstChildOfClass("TextLabel")
		if lbl then
			lbl.Text = text
		end
	end
end

function PlotService:GetPlayerPlotIndex(player: Player): number?
	return playerPlotIndex[player.UserId]
end

function PlotService:GetPlayerPlotModel(player: Player): Model?
	local idx = playerPlotIndex[player.UserId]
	return if idx then getPlotModel(idx) else nil
end

function PlotService:GetTrainingStation(player: Player): Model?
	local plot = self:GetPlayerPlotModel(player)
	local station = plot and plot:FindFirstChild("TrainingStation")
	return if station and station:IsA("Model") then station else nil
end

function PlotService:GetHomeSpawnCFrame(player: Player): CFrame?
	local plot = PlotService:GetPlayerPlotModel(player)
	if not plot then
		return nil
	end
	local gate = plot:GetAttribute("GateCF")
	if typeof(gate) == "CFrame" then
		return gate * CFrame.new(0, 3.2, 4.5)
	end
	local signPart = plot:FindFirstChild("OwnerSign")
	if signPart and signPart:IsA("BasePart") then
		local fwd = signPart.CFrame.LookVector
		local spawnPos = Vector3.new(signPart.Position.X, 3.2, signPart.Position.Z) - fwd * 4.5
		local lookTarget = Vector3.new(signPart.Position.X, 3.2, signPart.Position.Z) + fwd * 8
		return CFrame.lookAt(spawnPos, lookTarget)
	end
	return plot:GetPivot() * CFrame.new(0, 3.2, 24.6)
end

local function getUnlockedSlots(profile: DataService.PlayerData): number
	return math.clamp(
		profile.PlotSlots or BalanceConfig.PlotSlots.STARTING_SLOTS,
		BalanceConfig.PlotSlots.STARTING_SLOTS,
		BalanceConfig.PlotSlots.MAX_SLOTS
	)
end

local function updatePlotSlotVisuals(plot: Model, unlockedSlots: number, occupied: number)
	local upgPad = plot:FindFirstChild("SlotUpgradePad")
	if upgPad and upgPad:IsA("BasePart") then
		local nextCost = BalanceConfig.GetSlotUpgradeCost(unlockedSlots)
		Board.update(upgPad, `{occupied} / {unlockedSlots}`, nextCost)
		local prompt = upgPad:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			if nextCost then
				prompt.ActionText =
					`Upgrade +{BalanceConfig.PlotSlots.SLOTS_PER_UPGRADE} Slots ({NumberFormat.Cash(nextCost)})`
				prompt.ObjectText = `Plot Slots {occupied}/{unlockedSlots}`
				prompt.Enabled = true
			else
				prompt.ActionText = "Max Slots!"
				prompt.ObjectText = `{occupied}/{unlockedSlots} MAX`
				prompt.Enabled = false
			end
		end
	end
end

-- Lobby Overhead Billboard above each player's Head: avatar headshot icon + player name + live $/s!
local function updatePlayerOverhead(player: Player, incomePerSec: number)
	local char = player.Character
	if not char then
		return
	end
	local head = char:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end

	local bb = head:FindFirstChild("PlayerLobbyOverhead") :: BillboardGui?
	if not bb then
		local created = Instance.new("BillboardGui")
		created.Name = "PlayerLobbyOverhead"
		created.Adornee = head
		created.Size = UDim2.fromOffset(188, 52)
		created.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
		created.MaxDistance = 120
		created.AlwaysOnTop = false
		created.LightInfluence = 0
		created.Parent = head

		local avatar = Instance.new("ImageLabel")
		avatar.Name = "HeadIcon"
		avatar.Size = UDim2.fromOffset(42, 42)
		avatar.Position = UDim2.new(0, 2, 0.5, 0)
		avatar.AnchorPoint = Vector2.new(0, 0.5)
		avatar.BackgroundColor3 = Color3.fromRGB(16, 22, 42)
		avatar.BorderSizePixel = 0
		avatar.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=100&h=100`
		avatar.Parent = created
		local ac = Instance.new("UICorner")
		ac.CornerRadius = UDim.new(0.5, 0)
		ac.Parent = avatar
		local ast = Instance.new("UIStroke")
		ast.Color = Color3.fromRGB(12, 14, 24)
		ast.Thickness = 2.5
		ast.Parent = avatar

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "PlayerName"
		nameLbl.Size = UDim2.new(1, -50, 0, 24)
		nameLbl.Position = UDim2.fromOffset(48, 3)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = player.DisplayName
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.TextScaled = true
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = created
		local nst = Instance.new("UIStroke")
		nst.Color = Color3.fromRGB(12, 14, 24)
		nst.Thickness = 2.5
		nst.Parent = nameLbl

		local incLbl = Instance.new("TextLabel")
		incLbl.Name = "IncomeLbl"
		incLbl.Size = UDim2.new(1, -50, 0, 22)
		incLbl.Position = UDim2.fromOffset(48, 27)
		incLbl.BackgroundTransparency = 1
		incLbl.Font = Enum.Font.FredokaOne
		incLbl.Text = "$0/s"
		incLbl.TextColor3 = Color3.fromRGB(92, 242, 108)
		incLbl.TextScaled = true
		incLbl.TextXAlignment = Enum.TextXAlignment.Left
		incLbl.Parent = created
		local ist = Instance.new("UIStroke")
		ist.Color = Color3.fromRGB(12, 14, 24)
		ist.Thickness = 2.5
		ist.Parent = incLbl

		bb = created
	end

	if bb then
		local incLbl = bb:FindFirstChild("IncomeLbl")
		if incLbl and incLbl:IsA("TextLabel") then
			incLbl.Text = NumberFormat.CashPerSec(incomePerSec)
		end
	end
end

local CANON_MUTATION_LOWER: { [string]: SizesConfig.MutationId } = {}
for mutId in SizesConfig.Mutations do
	CANON_MUTATION_LOWER[string.lower(mutId)] = mutId
end

local function normalizeMutationId(raw: any): SizesConfig.MutationId
	if typeof(raw) ~= "string" then
		return "Normal"
	end
	local trimmed = string.gsub(raw, "^%s*(.-)%s*$", "%1")
	return CANON_MUTATION_LOWER[string.lower(trimmed)] or SizesConfig.NormalizeMutation(trimmed)
end

-- Server only replicates ownership metadata; clients spawn & roam monsters locally!
function PlotService:RenderPlot(player: Player)
	local idx = playerPlotIndex[player.UserId]
	local profile = DataService:GetProfile(player)
	if not idx or not profile then
		return
	end

	local plot = getPlotModel(idx)
	if not plot then
		return
	end

	local mults = DataService:ComputeMultipliers(profile)
	local unlockedSlots = getUnlockedSlots(profile)
	local onPlotCount = 0
	local roster = {}
	for _, monster in profile.Monsters do
		local canonMut = normalizeMutationId(monster.MutationId)
		if monster.MutationId ~= canonMut then
			monster.MutationId = canonMut
		end
		if monster.OnPlot then
			onPlotCount += 1
			table.insert(roster, {
				UID = monster.UID,
				SpeciesId = monster.SpeciesId,
				SizeId = SizesConfig.Normalize(monster.SizeId),
				MutationId = canonMut,
				IncomePerSec = math.floor(monster.IncomePerSec * mults.Cash + 0.5),
				SlotIndex = monster.SlotIndex or 1,
			})
		end
	end

	local maxTag = if unlockedSlots >= EventsConfig.MaxPlotSlots
		then `{EventsConfig.MaxPlotSlots} MAX`
		else `{onPlotCount}/{unlockedSlots} ({EventsConfig.MaxPlotSlots} MAX)`
	updateOwnerSign(
		idx,
		`{string.upper(player.DisplayName)}'S PLOT  •  {maxTag}\n{NumberFormat.CashPerSec(mults.PlotIncomePerSec)}`
	)
	updatePlayerOverhead(player, mults.PlotIncomePerSec)

	plot:SetAttribute("OwnerUserId", player.UserId)
	plot:SetAttribute("OwnerName", player.DisplayName)
	plot:SetAttribute("PlotSlotsUnlocked", unlockedSlots)
	plot:SetAttribute("PlotMaxSlots", EventsConfig.MaxPlotSlots)
	plot:SetAttribute("PlotIncomePerSec", mults.PlotIncomePerSec)
	plot:SetAttribute("PlotRosterJson", HttpService:JSONEncode(roster))
	updatePlotSlotVisuals(plot, unlockedSlots, onPlotCount)
end

local function assignPlot(player: Player)
	if playerPlotIndex[player.UserId] then
		PlotService:RenderPlot(player)
		return
	end
	for i = 1, 6 do
		if plotOwnerByIndex[i] == nil then
			plotOwnerByIndex[i] = player.UserId
			playerPlotIndex[player.UserId] = i
			player:SetAttribute("PlotIndex", i)
			PlotService:RenderPlot(player)
			return
		end
	end
end

local function releasePlot(player: Player)
	local idx = playerPlotIndex[player.UserId]
	if idx then
		plotOwnerByIndex[idx] = nil
		playerPlotIndex[player.UserId] = nil
		updateOwnerSign(idx, `PLOT #{idx} • AVAILABLE`)
		local plot = getPlotModel(idx)
		if plot then
			plot:SetAttribute("OwnerUserId", 0)
			plot:SetAttribute("OwnerName", "")
			plot:SetAttribute("PlotIncomePerSec", 0)
			plot:SetAttribute("PlotRosterJson", "[]")
			updatePlotSlotVisuals(plot, BalanceConfig.PlotSlots.STARTING_SLOTS, 0)
		end
	end
end

local function findFreeSlot(profile: DataService.PlayerData): number?
	local maxSlots = getUnlockedSlots(profile)
	local used: { [number]: boolean } = {}
	for _, a in profile.Monsters do
		if a.OnPlot and a.SlotIndex then
			used[a.SlotIndex] = true
		end
	end
	for i = 1, maxSlots do
		if not used[i] then
			return i
		end
	end
	return nil
end

local function handleUpgradePlotSlots(player: Player): { Ok: boolean, Slots: number?, Message: string }
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	local maxSlots = BalanceConfig.PlotSlots.MAX_SLOTS
	local step = BalanceConfig.PlotSlots.SLOTS_PER_UPGRADE
	local currentSlots = getUnlockedSlots(profile)
	if currentSlots >= maxSlots then
		return { Ok = false, Slots = currentSlots, Message = `Plot already at {maxSlots} MAX slots!` }
	end
	local cost = BalanceConfig.GetSlotUpgradeCost(currentSlots)
	if not cost then
		return { Ok = false, Slots = currentSlots, Message = "Max plot slots reached!" }
	end
	local nextSlots = math.min(maxSlots, currentSlots + step)
	if profile.Currencies.Cash < cost then
		return {
			Ok = false,
			Slots = currentSlots,
			Message = `Need {NumberFormat.Cash(cost)} to expand to {nextSlots}/{maxSlots} slots!`,
		}
	end

	profile.Currencies.Cash -= cost
	profile.PlotSlots = nextSlots
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	PlotService:RenderPlot(player)
	DataService:Toast(
		player,
		`Plot expanded to {profile.PlotSlots}/{maxSlots} slots (+{nextSlots - currentSlots})!`,
		Color3.fromRGB(74, 222, 128)
	)
	return {
		Ok = true,
		Slots = profile.PlotSlots,
		Message = `Unlocked plot slots {profile.PlotSlots}/{maxSlots}!`,
	}
end

local nextPickupAll: { [Player]: number } = setmetatable({}, { __mode = "k" })

local function handlePlotAction(
	player: Player,
	action: any,
	monsterUID: any,
	tile: any,
	point: any
): { Spot: Vector3?, Result: any?, Ok: boolean, CashGained: number?, Message: string? }
	if typeof(action) ~= "string" then
		return { Ok = false, Message = "Invalid action." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end

	if action == "PickupAll" then
		if monsterUID ~= nil or tile ~= nil or point ~= nil then
			return { Ok = false, Message = "Invalid pickup request." }
		end
		local now = os.clock()
		if now < (nextPickupAll[player] or 0) then
			return { Ok = false, Message = "Please wait a moment." }
		end
		nextPickupAll[player] = now + 0.5
		local count = 0
		for _, monster in profile.Monsters do
			if monster.OnPlot then
				monster.OnPlot = false
				monster.SlotIndex = nil
				count += 1
			end
		end
		if count == 0 then
			return { Ok = false, Message = "No monsters on your plot." }
		end
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		PlotService:RenderPlot(player)
		return { Ok = true, Message = `Picked up all monsters ({count})!` }
	end

	local mults = DataService:ComputeMultipliers(profile)

	if action == "PlaceEgg" then
		local id = monsterUID
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local tool = char and char:FindFirstChildOfClass("Tool")
		local plot = getPlotModel(playerPlotIndex[player.UserId] or 0)
		if
			typeof(id) ~= "string"
			or not Quests.EggPools[id]
			or (profile.Eggs[id] or 0) < 1
			or not tool
			or tool:GetAttribute("InventoryKey") ~= "Egg:" .. id
		then
			return { Ok = false, Message = "Equip an egg first!" }
		end
		if
			not plot
			or plot:GetAttribute("OwnerUserId") ~= player.UserId
			or not root
			or not root:IsA("BasePart")
			or not hum
			or hum.Health <= 0
		then
			return { Ok = false, Message = "Return to your pen." }
		end
		if
			typeof(tile) ~= "Instance"
			or not tile:IsA("BasePart")
			or tile.Parent ~= plot
			or not tile.Name:match("^Grass_%d+_%d+$")
			or typeof(point) ~= "Vector3"
		then
			return { Ok = false, Message = "Tap the grass on your own farm!" }
		end
		local pos = tile.CFrame:PointToObjectSpace(point)
		local half = tile.Size * 0.5
		if
			not (
				math.abs(pos.X) <= half.X + 0.01
				and math.abs(pos.Z) <= half.Z + 0.01
				and math.abs(pos.Y - half.Y) <= 0.05
			)
		then
			return { Ok = false, Message = "Tap the grass on your own farm!" }
		end
		local spot = tile.CFrame * Vector3.new(pos.X, half.Y, pos.Z)
		local roll = eggRandom:NextInteger(1, 100)
		for _, drop in Quests.EggPools[id] do
			roll -= drop.Chance
			if roll <= 0 then
				local species = Monsters.Get(drop.Species)
				if not species then
					break
				end
				profile.Eggs[id] -= 1
				local pet, fresh = DataService:GrantMonster(
					player,
					drop.Species,
					"Normal",
					if id == "aurora_egg" then "Frost" else "Normal",
					false
				)
				if not pet then
					profile.Eggs[id] += 1
					break
				end
				return {
					Ok = true,
					Spot = spot,
					Result = {
						SpeciesId = pet.SpeciesId,
						SpeciesName = species.Name,
						BiomeId = species.BiomeId,
						Rarity = species.Rarity,
						MutationId = pet.MutationId,
						SizeId = pet.SizeId,
						IncomePerSec = pet.IncomePerSec,
						IsNewIndex = fresh,
						EggName = Quests.ShopById[id].Name,
						Chance = drop.Chance,
					},
				}
			end
		end
		return { Ok = false, Message = "Egg unavailable." }
	end
	if action == "EquipBest" then
		local maxSlots = getUnlockedSlots(profile)
		local ranked = table.clone(profile.Monsters)
		table.sort(ranked, function(a, b)
			if a.IncomePerSec == b.IncomePerSec then
				return a.UID < b.UID
			end
			return a.IncomePerSec > b.IncomePerSec
		end)
		for i, monster in ranked do
			if i <= maxSlots then
				monster.OnPlot = true
				monster.SlotIndex = i
			else
				monster.OnPlot = false
				monster.SlotIndex = nil
			end
		end
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		PlotService:RenderPlot(player)
		return { Ok = true, Message = `Released your top {math.min(maxSlots, #ranked)} monsters onto your plot!` }
	elseif action == "SellAllBackpack" then
		local kept = {}
		local totalCash = 0
		local soldCount = 0
		for _, monster in profile.Monsters do
			if monster.OnPlot then
				table.insert(kept, monster)
			else
				totalCash += math.floor(monster.SellValue * mults.Cash + 0.5)
				soldCount += 1
			end
		end
		if soldCount == 0 then
			return { Ok = false, Message = "No monsters in backpack to sell!" }
		end
		profile.Monsters = kept
		DataService:AddCash(player, totalCash, true)
		DataService:SyncPlayer(player)
		PlotService:RenderPlot(player)
		return {
			Ok = true,
			CashGained = totalCash,
			Message = `Sold {soldCount} backpack monsters for {NumberFormat.Cash(totalCash)}!`,
		}
	elseif typeof(monsterUID) == "string" then
		local foundIdx: number? = nil
		for i, a in profile.Monsters do
			if a.UID == monsterUID then
				foundIdx = i
				break
			end
		end
		if not foundIdx then
			return { Ok = false, Message = "Monster not found." }
		end
		local monster = profile.Monsters[foundIdx]

		if action == "Pickup" then
			if not monster.OnPlot then
				return { Ok = false, Message = "Already in backpack." }
			end
			monster.OnPlot = false
			monster.SlotIndex = nil
			DataService:MarkDirty(player)
			DataService:SyncPlayer(player)
			PlotService:RenderPlot(player)
			return { Ok = true, Message = "Picked up into backpack!" }
		elseif action == "Equip" then
			if monster.OnPlot then
				return { Ok = false, Message = "Already on plot." }
			end
			local freeSlot = findFreeSlot(profile)
			if not freeSlot then
				local curMax = getUnlockedSlots(profile)
				return {
					Ok = false,
					Message = `Plot is full ({curMax}/{EventsConfig.MaxPlotSlots})! Upgrade slots or pick up a monster.`,
				}
			end
			monster.OnPlot = true
			monster.SlotIndex = freeSlot
			DataService:MarkDirty(player)
			DataService:SyncPlayer(player)
			PlotService:RenderPlot(player)
			return { Ok = true, Message = "Released onto your plot!" }
		elseif action == "Sell" then
			local payout = math.floor(monster.SellValue * mults.Cash + 0.5)
			table.remove(profile.Monsters, foundIdx)
			DataService:AddCash(player, payout, true)
			DataService:SyncPlayer(player)
			PlotService:RenderPlot(player)
			return { Ok = true, CashGained = payout, Message = `Sold for {NumberFormat.Cash(payout)}!` }
		end
	end

	return { Ok = false, Message = "Unsupported plot action." }
end

local function setupFarmMonstersCollisionGroup()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(FARM_MONSTERS_COLLISION_GROUP)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(FARM_MONSTERS_COLLISION_GROUP, FARM_MONSTERS_COLLISION_GROUP, false)
	end)
end

local function handleTeleportHome(player: Player): {
	Ok: boolean,
	Message: string?,
	CooldownLeft: number?,
	OriginPos: Vector3?,
	DestPos: Vector3?,
}
	local now = os.clock()
	local cooldown = BalanceConfig.Navigation.HOME_COOLDOWN
	local prevAt = lastHomeTeleportAt[player.UserId] or 0
	local remaining = cooldown - (now - prevAt)
	if remaining > 0 then
		return {
			Ok = false,
			Message = `Home on cooldown ({string.format("%.1f", remaining)}s)`,
			CooldownLeft = remaining,
		}
	end

	-- Reject if player is currently in an active hunt/cutscene
	local huntMod = script.Parent and script.Parent:FindFirstChild("HuntService")
	if huntMod and huntMod:IsA("ModuleScript") then
		local HuntService = require(huntMod) :: any
		if type(HuntService.IsPlayerHunting) == "function" and HuntService:IsPlayerHunting(player) then
			return { Ok = false, Message = "Exit hunt first" }
		end
	end

	-- If player is training, stop training cleanly first
	local trainMod = script.Parent and script.Parent:FindFirstChild("TrainingService")
	if trainMod and trainMod:IsA("ModuleScript") then
		local TrainingService = require(trainMod) :: any
		if type(TrainingService.IsPlayerTraining) == "function" and TrainingService:IsPlayerTraining(player) then
			if type(TrainingService.StopTraining) == "function" then
				TrainingService:StopTraining(player)
			end
		end
	end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and hrp and hrp:IsA("BasePart") and hum and hum.Health > 0) then
		return { Ok = false, Message = "Character not ready." }
	end

	if not playerPlotIndex[player.UserId] then
		assignPlot(player)
	end
	local targetCF = PlotService:GetHomeSpawnCFrame(player)
	if not targetCF then
		return { Ok = false, Message = "Plot not assigned yet." }
	end

	local originPos = hrp.Position

	-- Restore character physics/states cleanly so teleport never leaves broken states
	hrp.Anchored = false
	hum.PlatformStand = false
	hum.Sit = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:SetAttribute("MovementLocked", nil)

	char:PivotTo(targetCF)
	lastHomeTeleportAt[player.UserId] = now

	return {
		Ok = true,
		OriginPos = originPos,
		DestPos = targetCF.Position,
		CooldownLeft = cooldown,
	}
end

function PlotService:Init()
	setupFarmMonstersCollisionGroup()
	local reg = RemotesRegistry.Get()
	reg.Functions.MonsterPlotAction.OnServerInvoke = handlePlotAction
	reg.Functions.UpgradePlotSlots.OnServerInvoke = handleUpgradePlotSlots
	reg.Functions.TeleportHome.OnServerInvoke = handleTeleportHome
end

local function bindPlayerOverhead(player: Player)
	local pMaid = DataService:GetPlayerMaid(player)
	local function onChar()
		task.defer(function()
			local profile = DataService:GetProfile(player)
			if profile then
				local mults = DataService:ComputeMultipliers(profile)
				updatePlayerOverhead(player, mults.PlotIncomePerSec)
			end
		end)
	end
	if player.Character then
		onChar()
	end
	if pMaid then
		pMaid:Connect(player.CharacterAdded, onChar)
	else
		serviceMaid:Connect(player.CharacterAdded, onChar)
	end
end

local function bindSlotUpgradeStations()
	local function handleTrigger(inst: Instance, player: Player)
		local plotIdx = inst:GetAttribute("PlotIndex")
		if PlotService:GetPlayerPlotIndex(player) ~= plotIdx then
			DataService:Toast(player, "Upgrade slots on your own plot!", Color3.fromRGB(255, 198, 72))
			return
		end
		local res = handleUpgradePlotSlots(player)
		if not res.Ok and res.Message then
			DataService:Toast(player, res.Message, Color3.fromRGB(255, 108, 112))
		end
	end

	local function attach(inst: Instance)
		local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			serviceMaid:Connect(prompt.Triggered, function(player: Player)
				handleTrigger(inst, player)
			end)
		end
		local click = inst:FindFirstChildWhichIsA("ClickDetector", true)
		if click then
			serviceMaid:Connect(click.MouseClick, function(player: Player)
				handleTrigger(inst, player)
			end)
		end
	end

	for _, inst in CollectionService:GetTagged("UpgradePlotSlotsStation") do
		attach(inst)
	end
	serviceMaid:Connect(CollectionService:GetInstanceAddedSignal("UpgradePlotSlotsStation"), attach)
end

function PlotService:Start()
	bindSlotUpgradeStations()
	serviceMaid:GiveTask(DataService.ProfileLoaded:Connect(function(player: Player)
		assignPlot(player)
		bindPlayerOverhead(player)
	end))
	serviceMaid:GiveTask(DataService.ProfileChanged:Connect(function(player: Player)
		if playerPlotIndex[player.UserId] then
			PlotService:RenderPlot(player)
		end
	end))
	serviceMaid:GiveTask(DataService.ProfileReleasing:Connect(function(player: Player)
		lastHomeTeleportAt[player.UserId] = nil
		releasePlot(player)
	end))

	for _, player in Players:GetPlayers() do
		if DataService:GetProfile(player) then
			assignPlot(player)
			bindPlayerOverhead(player)
		end
	end
end

return PlotService
