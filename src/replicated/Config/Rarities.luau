--!strict

-- Rarity definitions (Common -> Sovereign).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

export type RarityId = Types.RarityId
export type RarityConfig = Types.RarityConfig

local List: { RarityConfig } = {
	{
		Id = "Common",
		DisplayName = "COMMON",
		Order = 1,
		ValueMult = 1,
		PrimaryColor = Color3.fromRGB(154, 163, 178),
		DarkColor = Color3.fromRGB(108, 120, 138),
		LightColor = Color3.fromRGB(224, 232, 242),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(210, 220, 235),
		OddsLabel = "Common",
	},
	{
		Id = "Uncommon",
		DisplayName = "UNCOMMON",
		Order = 2,
		ValueMult = 2.5,
		PrimaryColor = Color3.fromRGB(74, 222, 128),
		DarkColor = Color3.fromRGB(28, 158, 56),
		LightColor = Color3.fromRGB(154, 255, 168),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(110, 248, 132),
		OddsLabel = "Uncommon",
	},
	{
		Id = "Rare",
		DisplayName = "RARE",
		Order = 3,
		ValueMult = 6,
		PrimaryColor = Color3.fromRGB(56, 189, 248),
		DarkColor = Color3.fromRGB(22, 114, 214),
		LightColor = Color3.fromRGB(148, 226, 255),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(96, 206, 255),
		OddsLabel = "Rare",
	},
	{
		Id = "Epic",
		DisplayName = "EPIC",
		Order = 4,
		ValueMult = 15,
		PrimaryColor = Color3.fromRGB(168, 85, 247),
		DarkColor = Color3.fromRGB(118, 32, 196),
		LightColor = Color3.fromRGB(226, 168, 255),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(212, 130, 255),
		OddsLabel = "Epic",
	},
	{
		Id = "Legendary",
		DisplayName = "LEGENDARY",
		Order = 5,
		ValueMult = 40,
		PrimaryColor = Color3.fromRGB(250, 204, 21),
		DarkColor = Color3.fromRGB(214, 118, 14),
		LightColor = Color3.fromRGB(255, 238, 142),
		TextColor = Color3.fromRGB(255, 252, 232),
		RayColor = Color3.fromRGB(255, 218, 76),
		OddsLabel = "Legendary",
	},
	{
		Id = "Mythic",
		DisplayName = "MYTHIC",
		Order = 6,
		ValueMult = 100,
		PrimaryColor = Color3.fromRGB(244, 63, 94),
		DarkColor = Color3.fromRGB(172, 18, 52),
		LightColor = Color3.fromRGB(255, 146, 168),
		TextColor = Color3.fromRGB(255, 240, 244),
		RayColor = Color3.fromRGB(255, 96, 128),
		OddsLabel = "Mythic",
	},
	{
		Id = "Secret",
		DisplayName = "SECRET",
		Order = 7,
		ValueMult = 250,
		PrimaryColor = Color3.fromRGB(36, 32, 58),
		DarkColor = Color3.fromRGB(14, 12, 28),
		LightColor = Color3.fromRGB(255, 214, 62),
		TextColor = Color3.fromRGB(255, 224, 92),
		RayColor = Color3.fromRGB(56, 236, 224),
		OddsLabel = "Secret",
	},
	{
		Id = "Ascendant",
		DisplayName = "ASCENDANT",
		Order = 8,
		ValueMult = 625,
		PrimaryColor = Color3.fromRGB(14, 201, 164),
		DarkColor = Color3.fromRGB(4, 87, 89),
		LightColor = Color3.fromRGB(159, 255, 229),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(47, 255, 209),
		OddsLabel = "Ascendant",
	},
	{
		Id = "Divine",
		DisplayName = "DIVINE",
		Order = 9,
		ValueMult = 1560,
		PrimaryColor = Color3.fromRGB(255, 139, 46),
		DarkColor = Color3.fromRGB(166, 59, 6),
		LightColor = Color3.fromRGB(255, 230, 168),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(255, 189, 90),
		OddsLabel = "Divine",
	},
	{
		Id = "Celestial",
		DisplayName = "CELESTIAL",
		Order = 10,
		ValueMult = 3900,
		PrimaryColor = Color3.fromRGB(98, 121, 255),
		DarkColor = Color3.fromRGB(42, 36, 138),
		LightColor = Color3.fromRGB(186, 232, 255),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(113, 193, 255),
		OddsLabel = "Celestial",
	},
	{
		Id = "Eternal",
		DisplayName = "ETERNAL",
		Order = 11,
		ValueMult = 9750,
		PrimaryColor = Color3.fromRGB(230, 48, 205),
		DarkColor = Color3.fromRGB(108, 15, 123),
		LightColor = Color3.fromRGB(255, 186, 246),
		TextColor = Color3.fromRGB(255, 255, 255),
		RayColor = Color3.fromRGB(255, 119, 251),
		OddsLabel = "Eternal",
	},
	{
		Id = "Sovereign",
		DisplayName = "SOVEREIGN",
		Order = 12,
		ValueMult = 24400,
		PrimaryColor = Color3.fromRGB(99, 26, 50),
		DarkColor = Color3.fromRGB(30, 9, 32),
		LightColor = Color3.fromRGB(255, 222, 128),
		TextColor = Color3.fromRGB(255, 231, 158),
		RayColor = Color3.fromRGB(255, 187, 51),
		OddsLabel = "Sovereign",
	},
	{
		Id = "Mystery",
		DisplayName = "MYSTERY",
		Order = 13,
		ValueMult = 1, -- Per-species income outside World progression.
		PrimaryColor = Color3.fromRGB(133, 66, 226),
		DarkColor = Color3.fromRGB(31, 16, 64),
		LightColor = Color3.fromRGB(134, 240, 255),
		TextColor = Color3.fromRGB(230, 218, 255),
		RayColor = Color3.fromRGB(188, 136, 255),
		OddsLabel = "1/500",
	},
}

local ById: { [RarityId]: RarityConfig } = {} :: { [RarityId]: RarityConfig }
for _, r in List do
	ById[r.Id] = r
end

-- Planned roster by biome order, then left to right across the two reference rows.
export type ProgressionEntry = { Name: string, Rarity: RarityId }
local progression: { [number]: { ProgressionEntry } } = {
	[6] = {
		{ Name = "Coral Crawler", Rarity = "Legendary" },
		{ Name = "Drowned Husk", Rarity = "Legendary" },
		{ Name = "Abyss Watcher", Rarity = "Mythic" },
		{ Name = "Tidebreaker", Rarity = "Mythic" },
		{ Name = "Leviathan Warden", Rarity = "Secret" },
		{ Name = "Abyssal Devourer", Rarity = "Ascendant" },
	},
	[7] = {
		{ Name = "Magma Spawn", Rarity = "Legendary" },
		{ Name = "Furnace Maw", Rarity = "Mythic" },
		{ Name = "Chain Reaper", Rarity = "Mythic" },
		{ Name = "Molten Juggernaut", Rarity = "Secret" },
		{ Name = "Bell Tyrant", Rarity = "Secret" },
		{ Name = "Ragnarok Inferno", Rarity = "Ascendant" },
	},
	[8] = {
		{ Name = "Spore Imp", Rarity = "Mythic" },
		{ Name = "Root Stalker", Rarity = "Mythic" },
		{ Name = "Bloom Maw", Rarity = "Secret" },
		{ Name = "Fungal Abomination", Rarity = "Secret" },
		{ Name = "Moonlit Reaper", Rarity = "Ascendant" },
		{ Name = "The Hollow Sovereign", Rarity = "Divine" },
	},
	[9] = {
		{ Name = "Paper Fiend", Rarity = "Mythic" },
		{ Name = "Masked Ronin", Rarity = "Secret" },
		{ Name = "Wind Puppeteer", Rarity = "Secret" },
		{ Name = "Crimson Oni", Rarity = "Ascendant" },
		{ Name = "Tempest Shogun", Rarity = "Ascendant" },
		{ Name = "Celestial Calamity", Rarity = "Divine" },
	},
	[10] = {
		{ Name = "Voidling", Rarity = "Secret" },
		{ Name = "Obsidian Sentinel", Rarity = "Secret" },
		{ Name = "Eye of Judgment", Rarity = "Ascendant" },
		{ Name = "Abyss Executioner", Rarity = "Ascendant" },
		{ Name = "Fallen Seraph", Rarity = "Divine" },
		{ Name = "The Eclipse Monarch", Rarity = "Celestial" },
	},
}

local Rarities = {
	Progression = progression,
	List = List,
	ById = ById,
}

function Rarities.Get(id: RarityId): RarityConfig
	return ById[id] or ById.Common
end

return Rarities
