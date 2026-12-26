--!strict

-- Server-Authoritative Economy, Weapon Equipment & Visual Blade Attachment,
-- Weapon Shop purchases, Deal purchases, Boost Pills, and passive Plot Cash/sec payout.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Eggs = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelEggs"))
local Quests = require(Config:WaitForChild("Quests"))
local BackpackIcons = require(Config:WaitForChild("BackpackIcons"))
local DiceConfig = require(Config:WaitForChild("Dice"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local CharacterAnimConfig = require(Config:WaitForChild("CharacterAnimConfig"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local Grip = require(Shared:WaitForChild("WeaponGrip"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local WinterPass = require(script.Parent:WaitForChild("WinterPass"))
local RobuxShopConfig = require(Config:WaitForChild("RobuxShop"))
local EventsConfig = require(Config:WaitForChild("Events"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local MonsterFactory = require(Shared:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))
local VoxelWeapons = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))
local Maid = require(Shared:WaitForChild("Maid"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local TrainingService = require(script.Parent:WaitForChild("TrainingService"))

local WEAPON_SHOP_MAX_DISTANCE = 28

local EconomyService = {
	Name = "EconomyService",
}

local remotes: RemotesRegistry.RemoteRegistry? = nil
local serviceMaid = Maid.new()
local questCashHook: ((Player, number) -> ())? = nil

-- Pending Gift routing table (BuyerUserId -> { TargetUserId, ItemId, ExpiresAt })
local pendingGifts: { [number]: { TargetUserId: number, ItemId: string, ExpiresAt: number } } = {}

-- Server-side Promo Codes table (validated once per player & saved in PlayerData.RedeemedCodes)
type CodeReward = {
	Lucky: number?,
	Blizzard: number?,
	Cash: number?,
	Gems: number?,
	BonusDice: { [string]: number }?,
	CashBoostSeconds: number?,
	RangeBoostSeconds: number?,
	Message: string,
}

local SERVER_CODES: { [string]: CodeReward } = {
	DOUBLE30 = { CashBoostSeconds = 1800, RangeBoostSeconds = 1800, Message = "2x Cash & Range for 30 minutes!" },
	LUCKY2 = { Lucky = 2, Message = "+2 Lucky Hunts!" },
	BLIZZARD300 = { Blizzard = 300, Message = "+300 Blizzard Gems!" },
	WELCOME = {
		Cash = 1000,
		Gems = 150,
		Message = "Redeemed WELCOME: +$1K Cash & +150 Gems!",
	},
	FROSTBLADE = {
		Gems = 250,
		CashBoostSeconds = 300,
		Message = "Redeemed FROSTBLADE: +250 Gems & 5m x2 Money!",
	},
	VOIDDICE = {
		BonusDice = { Void = 1 },
		Gems = 100,
		Message = "Redeemed VOIDDICE: +1 Void Dice & +100 Gems!",
	},
	GLITCHDICE = {
		BonusDice = { Glitch = 1 },
		Message = "Redeemed GLITCHDICE: +1 Glitch Dice!",
	},
}

function EconomyService:SetQuestCashHook(fn: (Player, number) -> ())
	questCashHook = fn
end

function EconomyService:UnequipMonster(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local existing = char:FindFirstChild("HeldMonsterModel")
	if existing then
		existing:Destroy()
	end
	for _, partName in { "UpperTorso", "Torso", "RightHand", "Right Arm" } do
		local host = char:FindFirstChild(partName)
		if host then
			for _, child in host:GetChildren() do
				if child.Name == "HeldMonsterGripMotor" then
					child:Destroy()
				end
			end
		end
	end
	char:SetAttribute("HeldMonsterUID", nil)
	char:SetAttribute("HeldMonsterSpeciesId", nil)
	char:SetAttribute("HeldMonsterSizeId", nil)
	char:SetAttribute("HeldMonsterMutationId", nil)
	char:SetAttribute("HeldMonsterName", nil)
	char:SetAttribute("HeldMonsterRarity", nil)
	char:SetAttribute("HeldMonsterIncome", nil)
	if char:GetAttribute("HeldItemKind") == "Monster" then
		char:SetAttribute("HeldItemKind", if char:FindFirstChild("EquippedWeaponModel") then "Weapon" else "None")
	end
end

function EconomyService:UnequipWeapon(player: Player)
	local char = player.Character
	if not char then
		return
	end
	for _, modelName in { "EquippedWeaponModel", "EquippedOffhandWeaponModel" } do
		local existing = char:FindFirstChild(modelName)
		if existing then
			existing:Destroy()
		end
	end
	-- Sweep hands for any stray grip motors/welds from prior equips
	for _, partName in { "RightHand", "LeftHand", "Right Arm", "Left Arm" } do
		local hand = char:FindFirstChild(partName)
		if hand then
			for _, child in hand:GetChildren() do
				if
					child.Name == "RightWeaponGripMotor"
					or child.Name == "LeftWeaponGripMotor"
					or child.Name == "WeaponGripWeld"
				then
					child:Destroy()
				end
			end
		end
	end
	char:SetAttribute("DualWieldEquipped", false)
	char:SetAttribute("EquippedWeaponId", nil)
	if char:GetAttribute("HeldItemKind") == "Weapon" then
		char:SetAttribute("HeldItemKind", "None")
	end
end

function EconomyService:AttachEquippedWeapon(player: Player, weaponId: string)
	local char = player.Character
	if not char then
		return
	end
	self:UnequipMonster(player)
	self:UnequipWeapon(player)

	local rightHand = Grip.hand(char, "Right")
	if not rightHand then
		return
	end

	local swCfg = WeaponsConfig.GetOrDefault(weaponId)
	local isDual = VoxelWeapons.IsDualWield(swCfg.VoxelStyleId)

	-- Only replicate the grip and attachment points. Clients mount the matching ornamentation.
	local primaryModel = VoxelWeapons.CreateWeaponModel(swCfg.VoxelStyleId, false, {
		SingleBlade = isDual,
		MirrorOffhand = false,
		HandleOnly = true,
	})
	local okPrimary = Grip.mount(char, rightHand, primaryModel, "EquippedWeaponModel", swCfg, "Right")
	if not okPrimary then
		return
	end

	-- Mirror the second sickle into the left hand.
	local attachedOffhand = false
	if isDual then
		local leftHand = Grip.hand(char, "Left")
		if leftHand then
			local offhandModel = VoxelWeapons.CreateOffhandWeaponModel(swCfg.VoxelStyleId, false, {
				HandleOnly = true,
			})
			attachedOffhand = Grip.mount(char, leftHand, offhandModel, "EquippedOffhandWeaponModel", swCfg, "Left")
		end
	end

	char:SetAttribute("EquippedWeaponId", swCfg.Id)
	char:SetAttribute("DualWieldEquipped", attachedOffhand)
	char:SetAttribute("HeldItemKind", "Weapon")
end

function EconomyService:AttachHeldMonster(player: Player, monsterUID: string): (boolean, string?)
	local profile = DataService:GetProfile(player)
	if not profile then
		return false, "Profile not loaded."
	end
	local char = player.Character
	if not char then
		return false, "Character not spawned."
	end

	local foundMonster: DataService.OwnedMonster? = nil
	for _, a in profile.Monsters do
		if a.UID == monsterUID then
			foundMonster = a
			break
		end
	end
	if not foundMonster then
		return false, "Monster not found in your collection."
	end

	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then
		return false, "Missing torso anchor."
	end

	self:UnequipWeapon(player)
	self:UnequipMonster(player)

	local sizeTier = SizesConfig.Normalize(foundMonster.SizeId)
	local mutId = SizesConfig.NormalizeMutation(foundMonster.MutationId)
	local tierSpec = CharacterAnimConfig.GetHeldTierSpec(sizeTier)

	-- Build at Normal geometry scale (keeps crisp proportions & properly sized mutation VFX),
	-- then scale-fit cleanly to tierSpec.MaxExtent (capped at ~2.0 studs for Huge/Gigantic/Massive!)
	local model = MonsterFactory.Create(foundMonster.SpeciesId, "Normal", mutId, {
		AddOutline = true,
		IncludeMutationVFX = true,
		IncludeTierDetail = false,
	})
	model.Name = "HeldMonsterModel"

	local rootPart = model.PrimaryPart or model:FindFirstChild("RootPart")
	if not (rootPart and rootPart:IsA("BasePart")) then
		model:Destroy()
		return false, "Failed to rig held monster."
	end

	local _, rawSize = model:GetBoundingBox()
	local maxDim = math.max(rawSize.X, rawSize.Y, rawSize.Z, 0.25)
	local fitScale = math.clamp(tierSpec.MaxExtent / maxDim, 0.12, 2.2)
	model:ScaleTo(fitScale)

	-- Re-measure scaled bounding box to center cleanly in front of chest with guaranteed zero clipping
	local scaledBBCF, scaledSize = model:GetBoundingBox()
	local rootToCenter = rootPart.CFrame:ToObjectSpace(scaledBBCF).Position

	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.Massless = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
		end
	end

	local torsoHalfZ = torso.Size.Z * 0.5
	local monsterClearRadius = math.max(scaledSize.X, scaledSize.Z) * 0.48
	local forwardZ = -(torsoHalfZ + monsterClearRadius + tierSpec.ExtraClearanceZ)

	local gripC0 = CFrame.new(0, tierSpec.VerticalOffset, forwardZ)
		* CFrame.Angles(math.rad(tierSpec.PitchDeg), math.rad(tierSpec.YawDeg), 0)
		* CFrame.new(-rootToCenter)

	local speciesCfg = MonstersConfig.Get(foundMonster.SpeciesId)
	local mults = DataService:ComputeMultipliers(profile)
	local authoritativeIncome = math.floor(foundMonster.IncomePerSec * mults.Cash + 0.5)
	local displayName = if speciesCfg then speciesCfg.Name else foundMonster.SpeciesId
	local rarityId = if speciesCfg then speciesCfg.Rarity else "Common"

	model:SetAttribute("HeldMonsterUID", foundMonster.UID)
	model:SetAttribute("SizeTier", sizeTier)
	model:SetAttribute("Mutation", mutId)
	model:SetAttribute("HeldMonsterName", displayName)
	model:SetAttribute("HeldMonsterRarity", rarityId)
	model:SetAttribute("HeldMonsterIncome", authoritativeIncome)
	model:SetAttribute("HeldCenterOffset", rootToCenter)
	model:SetAttribute("HeldVisualMaxExtent", math.max(scaledSize.X, scaledSize.Y, scaledSize.Z))
	model.Parent = char
	model:PivotTo(torso.CFrame * gripC0)

	local motor = Instance.new("Motor6D")
	motor.Name = "HeldMonsterGripMotor"
	motor.Part0 = torso
	motor.Part1 = rootPart
	motor.C0 = gripC0
	motor.C1 = CFrame.identity
	motor:SetAttribute("TargetGripC0", gripC0)
	motor.Parent = rootPart

	char:SetAttribute("HeldItemKind", "Monster")
	char:SetAttribute("HeldMonsterUID", foundMonster.UID)
	char:SetAttribute("HeldMonsterSpeciesId", foundMonster.SpeciesId)
	char:SetAttribute("HeldMonsterSizeId", sizeTier)
	char:SetAttribute("HeldMonsterMutationId", mutId)
	char:SetAttribute("HeldMonsterName", displayName)
	char:SetAttribute("HeldMonsterRarity", rarityId)
	char:SetAttribute("HeldMonsterIncome", authoritativeIncome)

	return true, nil
end

function EconomyService:AttachBiomeTrail(player: Player, biomeId: string?)
	player:SetAttribute("EquippedTrail", biomeId or "")
	local char = player.Character
	if not char then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	for _, n in { "BiomeRewardTrail", "TrailTopAtt", "TrailBotAtt" } do
		local old = root:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	if not biomeId or biomeId == "" then
		return
	end
	local biome = if biomeId == "trail_blizzard_aurora"
		then { TrailColor = Color3.fromRGB(64, 255, 246) }
		else BiomesConfig.Get(biomeId)
	if not biome then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailTopAtt"
	a0.Position = Vector3.new(0, 1.4, 0.4)
	a0.Parent = root

	local a1 = Instance.new("Attachment")
	a1.Name = "TrailBotAtt"
	a1.Position = Vector3.new(0, -1.4, 0.4)
	a1.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = "BiomeRewardTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(
		biome.TrailColor,
		if biomeId == "trail_blizzard_aurora" then Color3.fromRGB(173, 104, 255) else Color3.new(1, 1, 1)
	)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Lifetime = 0.65
	trail.LightEmission = 0.75
	trail.Parent = root
end

local backpackCashMultiplier: { [Player]: number } = {}

local function syncBackpack(player: Player, profile: DataService.PlayerData)
	local char = player.Character
	local bag = player:FindFirstChildOfClass("Backpack")
	if not char or not bag then
		return
	end
	local existing: { [string]: Tool } = {}
	for _, container in { bag, char } do
		for _, child in container:GetChildren() do
			local key = child:GetAttribute("InventoryKey")
			if child:IsA("Tool") and typeof(key) == "string" then
				existing[key] = child
			end
		end
	end

	local function provide(kind: string, id: string, name: string, tip: string, iconKey: string): Tool
		local texture = BackpackIcons[iconKey] or ""
		local key = if kind == "Weapon" then "Weapon:Selected" else kind .. ":" .. id
		local tool = existing[key]
		existing[key] = nil
		if tool then
			tool.Name = name
			tool.ToolTip = tip
			tool.TextureId = texture
			return tool
		end
		local item = Instance.new("Tool")
		item.Name = name
		item.ToolTip = tip
		item.TextureId = texture
		item.RequiresHandle = false
		item.CanBeDropped = false
		item:SetAttribute("InventoryKey", key)
		if kind == "Egg" then
			local shell = Eggs.CreateShopEgg(id)
			shell:ScaleTo(1.8 / shell:GetExtentsSize().Y)
			local handle = shell.PrimaryPart :: BasePart
			handle.Name = "Handle"
			for _, part in shell:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = false
					part.Massless = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
					if part ~= handle then
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = handle
						weld.Part1 = part
						weld.Parent = part
					end
				end
			end
			handle.Parent = item
			shell.Parent = item
			item.RequiresHandle = true
			item.Grip = CFrame.new(0, -0.45, 0.8)
		end
		item.Equipped:Connect(function()
			if player.Character ~= char or item.Parent ~= char then
				return
			end
			local data = DataService:GetProfile(player)
			if not data then
				return
			end
			if kind == "Egg" then
				EconomyService:UnequipWeapon(player)
				EconomyService:UnequipMonster(player)
			elseif kind == "Weapon" then
				local selected = data.EquippedWeaponId
				if data.OwnedWeapons[selected] then
					EconomyService:AttachEquippedWeapon(player, selected)
				end
			else
				EconomyService:AttachHeldMonster(player, id)
			end
		end)
		item.Unequipped:Connect(function()
			if player.Character ~= char or item.Parent == char then
				return
			end
			local active = char:FindFirstChildOfClass("Tool")
			if active and active:GetAttribute("InventoryKey") then
				return
			end
			EconomyService:UnequipMonster(player)
			EconomyService:UnequipWeapon(player)
		end)
		item.Parent = bag
		return item
	end

	local function weapon(id: string): Tool?
		local cfg = WeaponsConfig.Get(id)
		if cfg and profile.OwnedWeapons[id] then
			return provide(
				"Weapon",
				id,
				cfg.Name,
				`{cfg.Name} • {DiceConfig.FormatLineupSummary(DiceConfig.GetWeaponRow(cfg.DiceRank))}`,
				cfg.IconKey
			)
		end
		return nil
	end
	local selected = weapon(profile.EquippedWeaponId)
	for id, count in profile.Eggs do
		if count > 0 and Quests.EggPools[id] then
			local egg = provide("Egg", id, Quests.ShopById[id].Name, "Tap grass on your farm to hatch", "capture_egg")
			egg:SetAttribute("Count", count)
		end
	end
	local cashMultiplier = DataService:ComputeMultipliers(profile).Cash
	backpackCashMultiplier[player] = cashMultiplier
	local heldUID = char:GetAttribute("HeldMonsterUID")
	for _, monster in profile.Monsters do
		local cfg = MonstersConfig.Get(monster.SpeciesId)
		local label = if cfg then cfg.Name else monster.SpeciesId
		local name = label
		local mutation = SizesConfig.NormalizeMutation(monster.MutationId)
		if mutation ~= "Normal" then
			name = mutation .. " " .. name
		end
		local income = math.floor(monster.IncomePerSec * cashMultiplier + 0.5)
		local location = if monster.OnPlot then "On plot" else "In bag"
		local tip = `{label} • {mutation} • {NumberFormat.CashPerSec(income)} • {location}`
		local pet = provide("Monster", monster.UID, name, tip, monster.SpeciesId)
		pet:SetAttribute("SpeciesId", monster.SpeciesId)
		pet:SetAttribute("MutationId", mutation)
		pet:SetAttribute("SizeId", monster.SizeId)
		if heldUID == monster.UID then
			char:SetAttribute("HeldMonsterIncome", income)
		end
	end
	for _, tool in existing do
		if tool.Parent == char then
			EconomyService:UnequipMonster(player)
			EconomyService:UnequipWeapon(player)
		end
		tool:Destroy()
	end
	return selected
end

function EconomyService:SelectWeapon(player: Player, weaponId: string)
	local profile = DataService:GetProfile(player)
	if not profile or not profile.OwnedWeapons[weaponId] then
		return
	end
	profile.EquippedWeaponId = weaponId
	profile.HotbarSlots = { weaponId }
	local tool = syncBackpack(player, profile)
	if tool and tool.Parent == player.Character then
		self:AttachEquippedWeapon(player, weaponId)
	end
end

function EconomyService:EquipWeaponTool(player: Player, weaponId: string)
	local profile = DataService:GetProfile(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if profile and profile.EquippedWeaponId == weaponId and humanoid then
		local tool = syncBackpack(player, profile)
		if tool and tool.Parent ~= player.Character then
			humanoid:EquipTool(tool)
		end
	end
end

local function isNearWeaponShopStall(player: Player): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	local lobby = Workspace:FindFirstChild("Lobby")
	local stalls = lobby and lobby:FindFirstChild("MarketStalls")
	local stall = stalls and stalls:FindFirstChild("WeaponShopStall")
	if not (stall and stall:IsA("Model")) then
		return false
	end
	local stallCF = stall:GetPivot()
	return (root.Position - stallCF.Position).Magnitude <= WEAPON_SHOP_MAX_DISTANCE
end

local function handleBuyWeapon(player: Player, weaponId: any): { Ok: boolean, Message: string? }
	if typeof(weaponId) ~= "string" then
		return { Ok = false, Message = "Invalid weapon." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	local sw = WeaponsConfig.Get(weaponId)
	if not sw then
		return { Ok = false, Message = "Unknown weapon." }
	end

	if profile.OwnedWeapons[sw.Id] then
		EconomyService:SelectWeapon(player, sw.Id)
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		return { Ok = true, Message = `Equipped {sw.Name}!` }
	end

	if not table.find(WeaponsConfig.List, sw) then
		return { Ok = false, Message = "Available at the Blizzard Exchange." }
	end

	-- Server-authoritative proximity validation: must be physically at the Weapon Shop stall!
	if not isNearWeaponShopStall(player) then
		return { Ok = false, Message = "Walk up to the Weapon Shop stall to buy weapons!" }
	end

	-- Server-authoritative Range requirement validation
	local reqRange = sw.RequiredRange or 0
	if reqRange > 0 and profile.Range < reqRange then
		return { Ok = false, Message = `Requires {NumberFormat.Range(reqRange)} Range to unlock!` }
	end

	if sw.Currency == "Gems" then
		if profile.Currencies.Gems < sw.Price then
			return { Ok = false, Message = `Need {NumberFormat.Abbreviate(sw.Price)} Gems!` }
		end
		profile.Currencies.Gems -= sw.Price
	else
		if profile.Currencies.Cash < sw.Price then
			return { Ok = false, Message = `Need {NumberFormat.Cash(sw.Price)}!` }
		end
		profile.Currencies.Cash -= sw.Price
	end

	profile.OwnedWeapons[sw.Id] = true
	EconomyService:SelectWeapon(player, sw.Id)
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(player, `Unlocked {sw.Name}!`, sw.SlashColor)
	return { Ok = true, Message = `Bought & equipped {sw.Name}!` }
end

local function handlePurchaseDeal(player: Player, dealId: any): { Ok: boolean, Message: string? }
	if typeof(dealId) ~= "string" then
		return { Ok = false, Message = "Invalid deal." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	local deal = EventsConfig.DealById[dealId]
	if not deal then
		return { Ok = false, Message = "Deal expired." }
	end
	if profile.Currencies.Gems < deal.PriceGems then
		return { Ok = false, Message = `Need {deal.PriceGems} Gems!` }
	end

	profile.Currencies.Gems -= deal.PriceGems
	local now = os.time()
	if deal.RewardKind == "BoostBundle" then
		profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until) + deal.RewardAmount
		profile.Boosts.CashX2Until = math.max(now, profile.Boosts.CashX2Until) + deal.RewardAmount
	elseif deal.RewardKind == "CashBundle" then
		local mults = DataService:ComputeMultipliers(profile)
		local payout = math.max(deal.RewardAmount, mults.PlotIncomePerSec * 300)
		profile.Currencies.Cash += payout
		profile.Stats.TotalCashEarned += payout
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(player, `Claimed {deal.Title}`, Color3.fromRGB(250, 204, 21))
	return { Ok = true, Message = `Claimed {deal.Title}` }
end

local function handleActivateBoost(player: Player, payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local boostId = payload.BoostId
	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end
	local now = os.time()

	if boostId == "TapX2" then
		-- Delegated to TrainingService which owns BOOST_DURATION (2s) & BOOST_REAPPEAR (5s) timers
		TrainingService:HandleTapBoost(player)
		return
	end

	if boostId == "RangeX2" or boostId == "CashX2" then
		if not DataService:SpendBlizzardGems(player, EventsConfig.BoostPillCostBlizzard, true) then
			DataService:Toast(
				player,
				`Need {EventsConfig.BoostPillCostBlizzard} Blizzard Gems for 2X Pill!`,
				Color3.fromRGB(248, 88, 88)
			)
			return
		end

		if boostId == "RangeX2" then
			profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until)
				+ EventsConfig.BoostPillDurationSeconds
			DataService:Toast(player, "Activated 2X RANGE Pill (3m)!", Color3.fromRGB(168, 85, 247))
		else
			profile.Boosts.CashX2Until = math.max(now, profile.Boosts.CashX2Until)
				+ EventsConfig.BoostPillDurationSeconds
			DataService:Toast(player, "Activated 2X CASH Pill (3m)!", Color3.fromRGB(74, 222, 128))
		end
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
	end
end

local function bindCharacter(player: Player)
	local pMaid = DataService:GetPlayerMaid(player)
	local function onChar(_char: Model)
		task.defer(function()
			local bag = player:WaitForChild("Backpack", 10)
			if not bag or player.Character ~= _char then
				return
			end
			local profile = DataService:GetProfile(player)
			if profile then
				syncBackpack(player, profile)
				EconomyService:AttachBiomeTrail(player, profile.Index.EquippedTrail)
			end
		end)
	end
	if player.Character then
		onChar(player.Character)
	end
	if pMaid then
		pMaid:Connect(player.CharacterAdded, onChar)
	else
		serviceMaid:Connect(player.CharacterAdded, onChar)
	end
end

local settingsLimits: { [Player]: { start: number, count: number } } = setmetatable({}, { __mode = "k" })

local function handleUpdateSettings(player: Player, raw: unknown): { Ok: boolean, Message: string? }
	if typeof(raw) ~= "table" then
		return { Ok = false, Message = "Invalid settings." }
	end
	local payload = raw :: { [string]: unknown }
	for _, key in { "MusicVolume", "SfxVolume", "Brightness" } do
		local value = payload[key]
		if typeof(value) == "number" and (value ~= value or math.abs(value) == math.huge) then
			return { Ok = false, Message = "Invalid settings." }
		end
	end
	local now = os.clock()
	local limit = settingsLimits[player]
	if not limit or now - limit.start >= 1 then
		limit = { start = now, count = 0 }
		settingsLimits[player] = limit
	end
	if limit.count >= 12 then
		return { Ok = false, Message = "Please slow down." }
	end
	limit.count += 1
	if
		(payload.FastMode ~= nil and typeof(payload.FastMode) ~= "boolean")
		or (payload.HidePlayerAuras ~= nil and typeof(payload.HidePlayerAuras) ~= "boolean")
	then
		return { Ok = false, Message = "Invalid settings." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	if not profile.Settings then
		profile.Settings = {
			MusicVolume = 0.45,
			SfxVolume = 0.85,
			Brightness = 1.0,
			ViewMyMonsters = true,
			ViewOthersMonsters = true,
			AllNormalSize = false,
			FastMode = false,
			HidePlayerAuras = false,
		}
	end
	local s = assert(profile.Settings, "Settings initialization failed")
	if typeof(payload.FastMode) == "boolean" then
		s.FastMode = payload.FastMode
	end
	if typeof(payload.HidePlayerAuras) == "boolean" then
		s.HidePlayerAuras = payload.HidePlayerAuras
	end
	if typeof(payload.MusicVolume) == "number" and payload.MusicVolume == payload.MusicVolume then
		s.MusicVolume = math.clamp(math.floor(payload.MusicVolume * 100 + 0.5) / 100, 0, 1)
	end
	if typeof(payload.SfxVolume) == "number" and payload.SfxVolume == payload.SfxVolume then
		s.SfxVolume = math.clamp(math.floor(payload.SfxVolume * 100 + 0.5) / 100, 0, 1)
	end
	if typeof(payload.Brightness) == "number" and payload.Brightness == payload.Brightness then
		s.Brightness = math.clamp(math.floor(payload.Brightness * 100 + 0.5) / 100, 0.5, 1.5)
	end
	if typeof(payload.ViewMyMonsters) == "boolean" then
		s.ViewMyMonsters = payload.ViewMyMonsters
	end
	if typeof(payload.ViewOthersMonsters) == "boolean" then
		s.ViewOthersMonsters = payload.ViewOthersMonsters
	end
	if typeof(payload.AllNormalSize) == "boolean" then
		s.AllNormalSize = payload.AllNormalSize
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	return { Ok = true }
end

local function handleRedeemCode(player: Player, rawCode: any): { Ok: boolean, Message: string }
	if typeof(rawCode) ~= "string" then
		return { Ok = false, Message = "Enter a valid code!" }
	end
	local code = string.upper(string.match(rawCode, "^%s*(.-)%s*$") or "")
	if code == "" or #code > 32 then
		return { Ok = false, Message = "Invalid code!" }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	local reward = SERVER_CODES[code]
	if not reward then
		return { Ok = false, Message = `Code "{code}" is invalid or expired!` }
	end
	if not profile.RedeemedCodes then
		profile.RedeemedCodes = {}
	end
	local redeemed = profile.RedeemedCodes :: { [string]: boolean }
	if redeemed[code] then
		return { Ok = false, Message = `Code "{code}" was already redeemed!` }
	end

	redeemed[code] = true
	if reward.Lucky then
		profile.LuckyHunts.Charges += reward.Lucky
	end
	if reward.Blizzard then
		DataService:AddBlizzardGems(player, reward.Blizzard, true)
	end
	local now = os.time()
	if reward.Cash and reward.Cash > 0 then
		profile.Currencies.Cash += reward.Cash
		profile.Stats.TotalCashEarned += reward.Cash
	end
	if reward.Gems and reward.Gems > 0 then
		profile.Currencies.Gems += reward.Gems
	end
	if reward.CashBoostSeconds and reward.CashBoostSeconds > 0 then
		profile.Boosts.CashX2Until = math.max(now, profile.Boosts.CashX2Until) + reward.CashBoostSeconds
	end
	if reward.RangeBoostSeconds and reward.RangeBoostSeconds > 0 then
		profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until) + reward.RangeBoostSeconds
	end
	if reward.BonusDice then
		if not profile.BonusDice then
			profile.BonusDice = {}
		end
		local diceMap = profile.BonusDice :: { [string]: number }
		for tier, qty in pairs(reward.BonusDice) do
			diceMap[tier] = (diceMap[tier] or 0) + qty
		end
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(player, reward.Message, Color3.fromRGB(74, 222, 128))
	return { Ok = true, Message = reward.Message }
end

-- Never offer a cheaper regional purchase for transfer to a higher price level.
local function canGiftAtPriceLevel(sender: Player, recipient: Player): boolean
	local ok, levels = pcall(function()
		return MarketplaceService:GetUsersPriceLevelsAsync({ sender.UserId, recipient.UserId })
	end)
	if not ok then
		return false
	end
	local prices: { [number]: number } = {}
	for _, entry in levels do
		prices[entry.UserId] = entry.PriceLevel
	end
	local from, to = prices[sender.UserId], prices[recipient.UserId]
	return from ~= nil and to ~= nil and from >= to
end

local function handleRequestShopGift(
	player: Player,
	itemId: any,
	targetUserId: any
): { Ok: boolean, MarketplaceId: number?, Kind: string?, Message: string }
	if typeof(itemId) ~= "string" then
		return { Ok = false, Message = "Invalid shop item." }
	end
	local item = RobuxShopConfig.ById[itemId]
	if not item then
		return { Ok = false, Message = "Unknown shop item." }
	end
	if item.Kind == "GamePass" then
		return { Ok = false, Message = "Passes can only be purchased for yourself." }
	end
	if typeof(targetUserId) ~= "number" then
		return { Ok = false, Message = "Pick a player to gift!" }
	end
	local recipient = Players:GetPlayerByUserId(targetUserId)
	if not recipient or recipient == player then
		return { Ok = false, Message = "Select another online player in this server to gift!" }
	end
	if item.MarketplaceId <= 0 then
		return {
			Ok = false,
			MarketplaceId = 0,
			Kind = item.Kind,
			Message = `Gift ready for {recipient.DisplayName} — configure DevProduct ID for {item.Title} in Creator Dashboard before live gifting.`,
		}
	end

	if not canGiftAtPriceLevel(player, recipient) or recipient.Parent ~= Players or player.Parent ~= Players then
		return { Ok = false, Message = "Gift unavailable for these regional price levels." }
	end
	if item.DiceTier then
		local ok, allowed = pcall(function()
			local policy = game:GetService("PolicyService")
			return not policy:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted
				and not policy:GetPolicyInfoForPlayerAsync(recipient).ArePaidRandomItemsRestricted
		end)
		if not ok or not allowed then
			return { Ok = false, Message = "Dice gifting unavailable." }
		end
		local profile = DataService:GetProfile(recipient)
		if not profile or not DiceConfig.CanImprove(DiceConfig.GetPlayerDiceLineup(profile), item.DiceTier) then
			return { Ok = false, Message = "This die cannot improve their active lineup." }
		end
	end
	pendingGifts[player.UserId] = {
		TargetUserId = recipient.UserId,
		ItemId = item.Id,
		ExpiresAt = os.clock() + 180,
	}
	return {
		Ok = true,
		MarketplaceId = item.MarketplaceId,
		Kind = item.Kind,
		Message = `Opening Roblox purchase to gift {item.Title} to {recipient.DisplayName}!`,
	}
end

local Blizzard = require(Config:WaitForChild("Blizzard"))
local nextRoll: { [Player]: number } = {}
local function rollBlizzard(player: Player, uid: unknown, prompt: unknown, cost: unknown)
	if os.clock() < (nextRoll[player] or 0) then
		return { Error = "Please wait." }
	end
	nextRoll[player] = os.clock() + 0.35
	if typeof(cost) ~= "number" or not table.find(Blizzard.RollCosts, cost) then
		return { Error = "Choose a valid Freeze price." }
	end
	if
		typeof(uid) ~= "string"
		or #uid == 0
		or #uid > 128
		or typeof(prompt) ~= "Instance"
		or not prompt:IsA("ProximityPrompt")
		or prompt.Name ~= "RollBlizzard"
		or not prompt.Enabled
		or not prompt:IsDescendantOf(Workspace)
	then
		return { Error = "Use the Frost Machine." }
	end
	local pad = prompt.Parent
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local profile = DataService:GetProfile(player)
	if
		not profile
		or not char
		or not hum
		or hum.Health <= 0
		or not root
		or not root:IsA("BasePart")
		or not pad
		or not pad:IsA("BasePart")
		or pad.Name ~= "FrostPad"
		or not ((root.Position - pad.Position).Magnitude <= prompt.MaxActivationDistance + 1)
	then
		return { Error = "Move closer to the Frost Machine." }
	end
	for _, pet in profile.Monsters do
		if pet.UID ~= uid then
			continue
		end
		local species = MonstersConfig.Get(pet.SpeciesId)
		if not species or SizesConfig.NormalizeMutation(pet.MutationId) == "Blizzard" then
			return { Error = "Choose another monster." }
		end
		local odds = Blizzard.RollPercent(species.Rarity, pet.SizeId, cost)
		if odds <= 0 then
			return { Error = "Monster unavailable." }
		end
		if not DataService:SpendBlizzardGems(player, cost, true) then
			return { Error = "Not enough Blizzard Gems." }
		end
		nextRoll[player] = os.clock() + 1.6
		local success = math.random(1, 100) <= odds
		if success then
			pet.MutationId = "Blizzard"
			pet.IncomePerSec, pet.SellValue =
				SizesConfig.ComputeStats(species.BaseIncome, species.SellValue, pet.SizeId, "Blizzard")
		end
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		if success and char:GetAttribute("HeldMonsterUID") == uid then
			EconomyService:AttachHeldMonster(player, uid)
		end
		return { Success = success, MutationId = pet.MutationId }
	end
	return { Error = "Monster no longer available." }
end

function EconomyService:Init()
	serviceMaid:Connect(Players.PlayerRemoving, function(player: Player)
		backpackCashMultiplier[player] = nil
		nextRoll[player] = nil
	end)
	remotes = RemotesRegistry.Get()
	local reg = remotes :: RemotesRegistry.RemoteRegistry

	reg.Functions.RollBlizzard.OnServerInvoke = rollBlizzard
	reg.Functions.GetInitialState.OnServerInvoke = function(player: Player)
		local deadline = os.clock() + 12
		while not DataService:GetProfile(player) and os.clock() < deadline do
			task.wait(0.05)
		end
		local profile = DataService:GetProfile(player)
		if not profile then
			return nil
		end
		return {
			Data = profile,
			Multipliers = DataService:ComputeMultipliers(profile),
			Timers = EventService:GetTimersState(),
		}
	end

	reg.Functions.BuyWeapon.OnServerInvoke = handleBuyWeapon
	reg.Functions.PurchaseDeal.OnServerInvoke = handlePurchaseDeal
	reg.Functions.UpdateSettings.OnServerInvoke = handleUpdateSettings
	reg.Functions.RedeemCode.OnServerInvoke = handleRedeemCode
	reg.Functions.RequestShopGift.OnServerInvoke = handleRequestShopGift
	serviceMaid:Connect(reg.Events.ActivateBoost.OnServerEvent, handleActivateBoost)
end

local function grantRobuxItem(player: Player, item: RobuxShopConfig.RobuxShopItem, fromGifter: Player?): boolean
	local profile = DataService:GetProfile(player)
	if not profile then
		return false
	end
	if not profile.Gamepasses then
		profile.Gamepasses = {}
	end
	local passes = profile.Gamepasses :: { [string]: boolean }
	local now = os.time()
	local giftPrefix = if fromGifter then `GIFT FROM {fromGifter.DisplayName}: ` else ""

	if item.RewardKind == "Gamepass" then
		if passes[item.Id] then
			return true
		end
		passes[item.Id] = true
		if item.Id == "pass_vip" and not player:GetAttribute("VIPStatus") then
			player:SetAttribute("VIPStatus", "Purchased")
		end
		DataService:Toast(player, `{giftPrefix}Unlocked {item.Title}!`, Color3.fromRGB(250, 204, 21))
	elseif item.RewardKind == "DicePack" and item.DiceTier then
		if not profile.BonusDice then
			profile.BonusDice = {}
		end
		local diceMap = profile.BonusDice :: { [string]: number }
		diceMap[item.DiceTier] = (diceMap[item.DiceTier] or 0) + item.RewardAmount
		DataService:Toast(player, `{giftPrefix}+{item.RewardAmount} {item.Title}!`, Color3.fromRGB(232, 121, 249))
	elseif item.RewardKind == "BoostCash" then
		profile.Boosts.CashX2Until = math.max(now, profile.Boosts.CashX2Until) + item.RewardAmount
		DataService:Toast(player, `{giftPrefix}Activated {item.Title}!`, Color3.fromRGB(74, 222, 128))
	elseif item.RewardKind == "BoostRange" then
		profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until) + item.RewardAmount
		DataService:Toast(player, `{giftPrefix}Activated {item.Title}!`, Color3.fromRGB(56, 189, 248))
	elseif item.RewardKind == "GemsPack" then
		profile.Currencies.Gems += item.RewardAmount
		DataService:Toast(
			player,
			`{giftPrefix}+{NumberFormat.Commas(item.RewardAmount)} Gems added!`,
			Color3.fromRGB(56, 216, 255)
		)
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	return true
end

function EconomyService:GrantPass(target: Player, itemId: string, sender: Player): boolean
	local item = RobuxShopConfig.ById[itemId]
	if not item or item.Kind ~= "GamePass" or item.RewardKind ~= "Gamepass" then
		return false
	end
	return grantRobuxItem(target, item, sender)
end

local function checkOwnedGamepasses(player: Player)
	task.spawn(function()
		local profile = DataService:GetProfile(player)
		if not profile then
			return
		end
		if not profile.Gamepasses then
			profile.Gamepasses = {}
		end
		local passes = profile.Gamepasses :: { [string]: boolean }
		local function markVIPArrival()
			if player.Parent == Players and not player:GetAttribute("VIPStatus") then
				player:SetAttribute("VIPStatus", "Joined")
			end
		end
		if passes.vip or passes.pass_vip then
			markVIPArrival()
		end
		local changed = false
		for _, item in RobuxShopConfig.List do
			if item.Kind == "GamePass" and item.MarketplaceId > 0 and not passes[item.Id] then
				local ok, owns = pcall(
					MarketplaceService.UserOwnsGamePassAsync,
					MarketplaceService,
					player.UserId,
					item.MarketplaceId
				)
				if ok and owns then
					if item.Id == "pass_vip" then
						markVIPArrival()
					end
					passes[item.Id] = true
					changed = true
				end
			end
		end
		if changed and player.Parent then
			DataService:MarkDirty(player)
			DataService:SyncPlayer(player)
		end
	end)
end

local function setupMarketplaceHandlers()
	serviceMaid:Connect(
		MarketplaceService.PromptGamePassPurchaseFinished,
		function(player: Player, gamePassId: number, wasPurchased: boolean)
			if not wasPurchased then
				return
			end
			local item = RobuxShopConfig.ByMarketplaceId[gamePassId]
			if item and item.Kind == "GamePass" then
				grantRobuxItem(player, item)
			end
		end
	)

	Players.PlayerRemoving:Connect(function(player)
		pendingGifts[player.UserId] = nil
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local pending = pendingGifts[userId]
		if pending and not purchased and RobuxShopConfig.ById[pending.ItemId].MarketplaceId == productId then
			pendingGifts[userId] = nil
		end
	end)
	MarketplaceService.ProcessReceipt = function(receiptInfo): Enum.ProductPurchaseDecision
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local profile = DataService:GetProfile(player)
		if not profile then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not profile.ProcessedReceipts then
			profile.ProcessedReceipts = {}
		end
		local receipts = profile.ProcessedReceipts :: { [string]: boolean }
		local receiptKey = tostring(receiptInfo.PurchaseId)
		if WinterPass.isProduct(receiptInfo.ProductId) then
			WinterPass.clearPrompt(player, receiptInfo.ProductId)
			if not receipts[receiptKey] then
				if not WinterPass.grant(profile, receiptInfo.ProductId) then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				receipts[receiptKey] = true
				DataService:MarkDirty(player)
				DataService:SyncPlayer(player)
				DataService:Toast(
					player,
					if profile.EventPass.PlusUsed then "Winter Pass Plus unlocked!" else "Winter Pass Premium unlocked!",
					Color3.fromRGB(250, 204, 21)
				)
			end
			return if DataService:SavePurchase(player)
				then Enum.ProductPurchaseDecision.PurchaseGranted
				else Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if receiptInfo.ProductId == RobuxShopConfig.OfflineDouble.Id then
			if not receipts[receiptKey] then
				local bonus = profile.OfflineBonusDue
				if not bonus or bonus <= 0 then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				profile.OfflineBonusDue = nil
				receipts[receiptKey] = true
				DataService:AddCash(player, bonus, false)
				DataService:Toast(player, "2X offline cash received!", Color3.fromRGB(118, 255, 97))
			end
			-- Retry persistence without granting the same receipt a second time.
			return if DataService:SavePurchase(player)
				then Enum.ProductPurchaseDecision.PurchaseGranted
				else Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if receipts[receiptKey] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		for _, offer in RobuxShopConfig.LuckyOffers do
			if offer.Id > 0 and offer.Id == receiptInfo.ProductId then
				profile.LuckyHunts.Charges += 1
				profile.LuckyHunts.Purchases = (profile.LuckyHunts.Purchases or 0) + 1
				receipts[receiptKey] = true
				DataService:MarkDirty(player)
				DataService:SyncPlayer(player)
				DataService:Toast(player, "+1 Lucky Hunt!", Color3.fromRGB(74, 222, 128))
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		local item = RobuxShopConfig.ByMarketplaceId[receiptInfo.ProductId]
		if not item then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local targetPlayer = player
		local gifter: Player? = nil
		local pending = pendingGifts[player.UserId]
		if pending and pending.ItemId == item.Id and os.clock() <= pending.ExpiresAt then
			local recipient = Players:GetPlayerByUserId(pending.TargetUserId)
			if recipient then
				targetPlayer = recipient
				gifter = player
			end
			pendingGifts[player.UserId] = nil
		end

		local ok = grantRobuxItem(targetPlayer, item, gifter)
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		receipts[receiptKey] = true
		DataService:MarkDirty(player)
		if gifter then
			DataService:Toast(
				gifter,
				`Gifted {item.Title} to {targetPlayer.DisplayName}!`,
				Color3.fromRGB(74, 222, 128)
			)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

function EconomyService:Start()
	setupMarketplaceHandlers()

	DataService.ProfileLoaded:Connect(function(player: Player, _profile: DataService.PlayerData)
		bindCharacter(player)
		checkOwnedGamepasses(player)
	end)
	DataService.ProfileChanged:Connect(function(player: Player, profile: DataService.PlayerData)
		syncBackpack(player, profile)
	end)
	for _, p in Players:GetPlayers() do
		if DataService:GetProfile(p) then
			bindCharacter(p)
			checkOwnedGamepasses(p)
		end
	end

	-- Passive 1-second Plot Cash/sec ticker
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local profile = DataService:GetProfile(player)
				if profile then
					local mults = DataService:ComputeMultipliers(profile)
					-- A timed cash boost can expire without a profile change.
					if backpackCashMultiplier[player] and backpackCashMultiplier[player] ~= mults.Cash then
						syncBackpack(player, profile)
					end
					if mults.PlotIncomePerSec > 0 then
						DataService:AddCash(player, mults.PlotIncomePerSec, false)
						if questCashHook then
							questCashHook(player, mults.PlotIncomePerSec)
						end
					end
				end
			end
		end
	end)
end

return EconomyService
