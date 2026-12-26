--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local Maid = require(Shared.Maid)
local Grip = require(Shared.WeaponGrip)
local Blades = require(Shared.Voxels.VoxelWeapons)
local Factory = require(Shared.Voxels.MonsterFactory)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Sizes = require(ReplicatedStorage.Config.Sizes)
local Monsters = require(ReplicatedStorage.Config.Monsters)
local Biomes = require(ReplicatedStorage.Config.Biomes)
local Rarities = require(ReplicatedStorage.Config.Rarities)
local Aura = require(script.Parent.Parent.Controllers.WeaponAuraController)
local Stage = {}

-- Rank by the same value as Sizes.GetBestMutation, independent of table order.
local multipliers: { number } = {}
for _, mutation in Sizes.Mutations do
	table.insert(multipliers, mutation.IncomeMult)
end
table.sort(multipliers)
local threshold = multipliers[#multipliers - 1]
local minOrder = Sizes.GetBestSize().Order - 1

function Stage.shouldDuel(result: Types.HuntResultPayload): boolean
	if Sizes.Get(result.SizeId).Order >= minOrder or Sizes.GetMutation(result.MutationId).IncomeMult >= threshold then
		return true
	end
	local biome = Biomes.Get(result.BiomeId)
	if not biome or biome.Order < 5 then
		return false
	end
	-- Compare the final reward after Luck upgrades with the biome's native species.
	local highestOrder = 0
	local rewardOrder = 0
	for _, species in Monsters.GetForBiome(biome.Id) do
		local order = Rarities.Get(species.Rarity).Order
		highestOrder = math.max(highestOrder, order)
		if species.Id == result.SpeciesId then
			rewardOrder = order
		end
	end
	return rewardOrder > 0 and rewardOrder == highestOrder
end

-- ActiveMonsters contains local render models. Keep their spawn records,
-- animation owners and server reservations intact. A pooled model may leave
-- this folder before cleanup, so restore only those still parked here.
local function isolate(result: Types.HuntResultPayload, maid: Maid.Maid): Model
	local folder = workspace:FindFirstChild("ActiveMonsters")
	local target: Model? = nil
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("MonsterInstanceId") == result.MonsterInstanceId then
				target = m
				break
			end
		end
	end
	if not target then
		local standIn = Factory.Create(result.OriginalSpeciesId or result.SpeciesId, "Normal", "Normal")
		standIn:SetAttribute("MonsterInstanceId", result.MonsterInstanceId)
		standIn:PivotTo(CFrame.new(result.TargetPosition))
		maid:GiveTask(standIn)
		standIn.Parent = workspace
		target = standIn
	end
	local active = true
	local parked = Instance.new("Folder")
	local function watch(container: Instance)
		local function park(m: Instance)
			if active and m:IsA("Model") and m ~= target and m.Parent == container then
				m.Parent = parked
			end
		end
		-- On immediate signals Roblox is still committing Parent here.
		maid:Connect(container.ChildAdded, function(child: Instance)
			task.defer(park, child)
		end)
		for _, m in container:GetChildren() do
			park(m)
		end
	end
	maid:Connect(workspace.ChildAdded, function(child: Instance)
		if active and child.Name == "ActiveMonsters" then
			folder = child
			watch(child)
		end
	end)
	maid:GiveTask(function()
		active = false
		local current = folder
		if current and current.Parent == workspace then
			for _, m in parked:GetChildren() do
				m.Parent = current
			end
		end
		parked:Destroy()
	end)
	if folder then
		watch(folder)
	end
	return target
end

local function equip(char: Model, weapon: Weapons.WeaponConfig, maid: Maid.Maid)
	local dual = Blades.IsDualWield(weapon.VoxelStyleId)
	local function mount(side: "Right" | "Left", name: string)
		local hand = Grip.hand(char, side)
		if not hand then
			return
		end
		local model = char:FindFirstChild(name)
		if
			model
			and model:IsA("Model")
			and model:GetAttribute("WeaponId") == weapon.Id
			and model:FindFirstChild(side .. "WeaponGripMotor", true)
		then
			return
		end
		local blade = Blades.CreateWeaponModel(weapon.VoxelStyleId, false, {
			SingleBlade = true,
			MirrorOffhand = side == "Left",
			HandleOnly = true,
		})
		maid:GiveTask(blade)
		Grip.mount(char, hand, blade, name, weapon, side)
	end
	-- A carried pet or a stale grip from the hotbar must not cover the blade.
	local hidden = Instance.new("Folder")
	maid:GiveTask(function()
		if char.Parent then
			for _, item in hidden:GetChildren() do
				item.Parent = char
			end
		end
		hidden:Destroy()
	end)
	for _, item in char:GetChildren() do
		local right = item.Name == "EquippedWeaponModel"
		local left = item.Name == "EquippedOffhandWeaponModel"
		if
			item.Name == "HeldMonsterModel"
			or (
				(right or left)
				and (
					item:GetAttribute("WeaponId") ~= weapon.Id
					or (left and not dual)
					or not item:FindFirstChild(if left then "LeftWeaponGripMotor" else "RightWeaponGripMotor", true)
				)
			)
		then
			item.Parent = hidden
		end
	end
	mount("Right", "EquippedWeaponModel")
	if dual then
		mount("Left", "EquippedOffhandWeaponModel")
	end
	Aura:RefreshCharacter(char)
end

function Stage.prepare(
	char: Model,
	result: Types.HuntResultPayload,
	weapon: Weapons.WeaponConfig,
	maid: Maid.Maid
): Model
	local target = isolate(result, maid)
	equip(char, weapon, maid)
	return target
end
return Stage
