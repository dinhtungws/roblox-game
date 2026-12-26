--!strict

-- Size tiers & Mutations config. Adding a size/mutation = adding one table row.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

export type SizeTierId = Types.SizeTierId
export type SizeTierConfig = Types.SizeTierConfig
export type MutationId = Types.MutationId
export type MutationConfig = Types.MutationConfig

-- Tunable size scale & footprint radius per tier (Single Source of Truth for MonsterFactory & Plot Roaming)
local SIZE_SCALE: { [SizeTierId]: number } = {
	Normal = 1.0,
	Big = 1.25,
	Large = 1.6,
	Huge = 2.2,
	Gigantic = 3.0,
	Massive = 4.0,
	Colossal = 4.2,
	Titanic = 4.4,
}

local FOOTPRINT_RADIUS: { [SizeTierId]: number } = {
	Normal = 1.8,
	Big = 2.25,
	Large = 2.9,
	Huge = 4.0,
	Gigantic = 5.4,
	Massive = 7.2,
	Colossal = 7.56,
	Titanic = 7.92,
}

local SizeList: { SizeTierConfig } = {
	{
		Id = "Normal",
		DisplayName = "NORMAL",
		Order = 1,
		ModelScale = SIZE_SCALE.Normal,
		FootprintRadius = FOOTPRINT_RADIUS.Normal,
		HasGlowRing = false,
		IncomeMult = 1.0,
		ValueMult = 1.0,
		BaseOddsDenom = 1,
		MinLuckScore = 0,
		Color = Color3.fromRGB(248, 250, 252),
		FlashColor = Color3.fromRGB(226, 232, 240),
	},
	{
		Id = "Big",
		DisplayName = "BIG!",
		Order = 2,
		ModelScale = SIZE_SCALE.Big,
		FootprintRadius = FOOTPRINT_RADIUS.Big,
		HasGlowRing = false,
		IncomeMult = 2.5,
		ValueMult = 2.5,
		BaseOddsDenom = 16,
		MinLuckScore = 18,
		Color = Color3.fromRGB(74, 222, 128),
		FlashColor = Color3.fromRGB(148, 255, 178),
	},
	{
		Id = "Large",
		DisplayName = "LARGE!",
		Order = 3,
		ModelScale = SIZE_SCALE.Large,
		FootprintRadius = FOOTPRINT_RADIUS.Large,
		HasGlowRing = false,
		IncomeMult = 6.0,
		ValueMult = 6.0,
		BaseOddsDenom = 120,
		MinLuckScore = 95,
		Color = Color3.fromRGB(56, 189, 248),
		FlashColor = Color3.fromRGB(136, 226, 255),
	},
	{
		Id = "Huge",
		DisplayName = "HUGE!",
		Order = 4,
		ModelScale = SIZE_SCALE.Huge,
		FootprintRadius = FOOTPRINT_RADIUS.Huge,
		HasGlowRing = false,
		IncomeMult = 10,
		ValueMult = 10,
		BaseOddsDenom = 560,
		MinLuckScore = 480,
		Color = Color3.fromRGB(192, 132, 252),
		FlashColor = Color3.fromRGB(236, 148, 255),
	},
	{
		Id = "Gigantic",
		DisplayName = "GIGANTIC!!",
		Order = 5,
		ModelScale = SIZE_SCALE.Gigantic,
		FootprintRadius = FOOTPRINT_RADIUS.Gigantic,
		HasGlowRing = false,
		IncomeMult = 20,
		ValueMult = 20,
		BaseOddsDenom = 2880,
		MinLuckScore = 2400,
		Color = Color3.fromRGB(250, 204, 21),
		FlashColor = Color3.fromRGB(255, 255, 255),
	},
	{
		Id = "Massive",
		DisplayName = "MASSIVE!!",
		Order = 6,
		ModelScale = SIZE_SCALE.Massive,
		FootprintRadius = FOOTPRINT_RADIUS.Massive,
		HasGlowRing = false,
		IncomeMult = 25,
		ValueMult = 25,
		BaseOddsDenom = 10000,
		MinLuckScore = 9000,
		Color = Color3.fromRGB(251, 113, 133),
		FlashColor = Color3.fromRGB(255, 255, 255),
	},
	{
		Id = "Colossal",
		DisplayName = "COLOSSAL!!!",
		Order = 7,
		ModelScale = SIZE_SCALE.Colossal,
		FootprintRadius = FOOTPRINT_RADIUS.Colossal,
		HasGlowRing = false,
		IncomeMult = 35,
		ValueMult = 35,
		BaseOddsDenom = 10000,
		MinLuckScore = 9000,
		Color = Color3.fromRGB(243, 250, 255),
		FlashColor = Color3.fromRGB(255, 255, 255),
	},
	{
		Id = "Titanic",
		DisplayName = "TITANIC!!!",
		Order = 8,
		ModelScale = SIZE_SCALE.Titanic,
		FootprintRadius = FOOTPRINT_RADIUS.Titanic,
		HasGlowRing = false,
		IncomeMult = 50,
		ValueMult = 50,
		BaseOddsDenom = 10000,
		MinLuckScore = 9000,
		Color = Color3.fromRGB(255, 75, 196),
		FlashColor = Color3.fromRGB(255, 255, 255),
	},
}

local ById: { [SizeTierId]: SizeTierConfig } = {} :: { [SizeTierId]: SizeTierConfig }
local CanonByLower: { [string]: SizeTierId } = {}
for _, s in SizeList do
	ById[s.Id] = s
	CanonByLower[string.lower(s.Id)] = s.Id
end

local Mutations: { [MutationId]: MutationConfig } = {
	Normal = {
		Id = "Normal",
		DisplayName = "",
		IncomeMult = 1.0,
		ValueMult = 1.0,
		Color = Color3.fromRGB(248, 250, 252),
	},
	Silver = {
		Id = "Silver",
		DisplayName = "SILVER",
		IncomeMult = 1.5,
		ValueMult = 1.5,
		Color = Color3.fromRGB(203, 213, 225),
		SecondaryColor = Color3.fromRGB(248, 250, 252),
	},
	Gold = {
		Id = "Gold",
		DisplayName = "GOLD",
		IncomeMult = 3.0,
		ValueMult = 3.0,
		Color = Color3.fromRGB(250, 204, 21),
		SecondaryColor = Color3.fromRGB(254, 240, 138),
	},
	Blizzard = {
		Id = "Blizzard",
		DisplayName = "BLIZZARD",
		IncomeMult = 5,
		ValueMult = 5,
		Color = Color3.fromRGB(91, 222, 255),
		SecondaryColor = Color3.fromRGB(230, 251, 255),
	},
	Frost = {
		Id = "Frost",
		DisplayName = "FROST",
		IncomeMult = 4.0,
		ValueMult = 4.0,
		Color = Color3.fromRGB(56, 189, 248),
		SecondaryColor = Color3.fromRGB(214, 244, 255),
	},
	Luminous = {
		Id = "Luminous",
		DisplayName = "LUMINOUS",
		IncomeMult = 6.0,
		ValueMult = 6.0,
		Color = Color3.fromRGB(254, 240, 138),
		SecondaryColor = Color3.fromRGB(255, 255, 255),
	},
	Rainbow = {
		Id = "Rainbow",
		DisplayName = "RAINBOW",
		IncomeMult = 10.0,
		ValueMult = 10.0,
		Color = Color3.fromRGB(232, 121, 249),
		SecondaryColor = Color3.fromRGB(45, 212, 191),
	},
	Ruby = {
		Id = "Ruby",
		DisplayName = "RUBY",
		IncomeMult = 15.0,
		ValueMult = 15.0,
		Color = Color3.fromRGB(244, 63, 94),
		SecondaryColor = Color3.fromRGB(255, 180, 196),
	},
}

local Sizes = {
	List = SizeList,
	ById = ById,
	Mutations = Mutations,
	SIZE_SCALE = SIZE_SCALE,
	FOOTPRINT_RADIUS = FOOTPRINT_RADIUS,
}

function Sizes.Normalize(id: any): SizeTierId
	if typeof(id) ~= "string" or id == "" then
		return "Normal"
	end
	return CanonByLower[string.lower(id)] or "Normal"
end

function Sizes.Get(id: any): SizeTierConfig
	local canon = Sizes.Normalize(id)
	return ById[canon] or ById.Normal
end

function Sizes.GetScale(id: any): number
	return Sizes.Get(id).ModelScale
end

function Sizes.GetFootprintRadius(id: any): number
	return Sizes.Get(id).FootprintRadius
end

function Sizes.NormalizeMutation(id: any): MutationId
	if typeof(id) == "string" and Mutations[id :: MutationId] ~= nil then
		return id :: MutationId
	end
	return "Normal"
end

function Sizes.GetMutation(id: any): MutationConfig
	local canon = Sizes.NormalizeMutation(id)
	return Mutations[canon] or Mutations.Normal
end

function Sizes.GetBestSize(): SizeTierConfig
	local best = SizeList[1]
	for _, s in SizeList do
		if s.Order > best.Order then
			best = s
		end
	end
	return best
end

function Sizes.GetBestMutation(): MutationConfig
	local best = Mutations.Normal
	for _, m in pairs(Mutations) do
		if m.IncomeMult > best.IncomeMult then
			best = m
		end
	end
	return best
end

function Sizes.ComputeStats(
	baseIncome: number,
	baseSell: number,
	sizeId: SizeTierId,
	mutationId: MutationId
): (number, number)
	local sz = Sizes.Get(sizeId)
	local mut = Sizes.GetMutation(mutationId)
	local income = math.max(1, math.floor(baseIncome * sz.IncomeMult * mut.IncomeMult + 0.5))
	local sell = math.max(5, math.floor(baseSell * sz.ValueMult * mut.ValueMult + 0.5))
	return income, sell
end

return Sizes
