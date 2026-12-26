--!strict

-- 60 Original Voxel Monsters across 10 Biomes (6 per biome).
-- World & Rules invariants enforced directly from Biome + Rarity configs:
--   1. NO per-monster Range requirements: RequiredRange == biome.UnlockRange (every monster in an unlocked biome is huntable!)
--   2. Each biome has 10,000 basis points of normal spawn weight.
--   3. Value formula: BaseIncome = biome.BaseValue * rarity.ValueMult (SellValue = BaseIncome * 60)
--      Guaranteed strictly monotonic across biomes: lowest(Biome N+1) > highest(Biome N) at any identical size/mutation.
--   4. Startup assertion `Monsters.AssertValueTable()` prints the full value table and errors if violated.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))

export type MonsterSpeciesConfig = Types.MonsterSpeciesConfig
export type RarityId = Types.RarityId
export type ArchetypeId = Types.ArchetypeId

-- One basis point is 0.01% of normal spawns in this biome.
local SPAWN_BPS: { [string]: number } = {
	-- starter_meadow
	["chick"] = 3200, -- Root Colossus
	["wild_rabbit"] = 3200, -- Bloom Golem
	["red_fox"] = 1900, -- Sprite Druid
	["meadow_boar"] = 1000, -- Fungal Spore
	["forest_stag"] = 500, -- Leaf Wyrm
	["emerald_drake"] = 200, -- Treant Guardian
	-- desert_canyon
	["sand_viper"] = 5500, -- Sand Sphinx
	["dune_coyote"] = 3300, -- Cactus Brute
	["canyon_ram"] = 450, -- Sand Scorpion
	["obsidian_scorpion"] = 450, -- Dune Wraith
	["sunfire_condor"] = 200, -- Pyramid Sentinel
	["pharaoh_sphinx"] = 100, -- Bone-Dust Titan
	-- snow_peak
	["frost_penguin"] = 5700, -- Frost King
	["arctic_wolf"] = 2800, -- Wendigo Frost
	["ice_grizzly"] = 1000, -- Ice Crystal
	["frost_mammoth"] = 350, -- Snow Yeti
	["celestial_kitsune"] = 100, -- Avalanche Golem
	["crystal_wyrm"] = 50, -- Glacier Wyrm
	-- robot_city
	["robo_pup"] = 3900, -- Forge Mech
	["drill_mole"] = 3900, -- Cyber Sentry
	["neon_mantis"] = 1600, -- Clockwork Titan
	["mecha_gorilla"] = 500, -- Tread Tanker
	["mecha_rex"] = 80, -- Drone Overlord
	["overclock_dragon"] = 20, -- Scrap Juggernaut
	-- alien_planet
	["star_hopper"] = 4200, -- Void Horror
	["void_panther"] = 4200, -- Xeno Behemoth
	["cosmos_stag"] = 775, -- Nebula Archon
	["crystal_golem"] = 775, -- Meteorite Golem
	["cosmic_drake"] = 45, -- Bio-Parasite
	["nebula_leviathan"] = 5, -- Abyssal Lord
	["coral_crawler"] = 4200,
	["drowned_husk"] = 4200,
	["abyss_watcher"] = 775,
	["tidebreaker"] = 775,
	["leviathan_warden"] = 45,
	["abyssal_devourer"] = 5,
	["magma_spawn"] = 6000,
	["furnace_maw"] = 1920,
	["chain_reaper"] = 1920,
	["molten_juggernaut"] = 78,
	["bell_tyrant"] = 77,
	["ragnarok_inferno"] = 5,
	["spore_imp"] = 4200,
	["root_stalker"] = 4200,
	["bloom_maw"] = 775,
	["fungal_abomination"] = 775,
	["moonlit_reaper"] = 45,
	["the_hollow_sovereign"] = 5,
	["paper_fiend"] = 6000,
	["masked_ronin"] = 1920,
	["wind_puppeteer"] = 1920,
	["crimson_oni"] = 78,
	["tempest_shogun"] = 77,
	["celestial_calamity"] = 5,
	["voidling"] = 4200,
	["obsidian_sentinel"] = 4200,
	["eye_of_judgment"] = 775,
	["abyss_executioner"] = 775,
	["fallen_seraph"] = 45,
	["the_eclipse_monarch"] = 5,
}

type RawSpecies = {
	Id: string,
	Name: string,
	BiomeId: string,
	Rarity: RarityId,
	Speed: number,
	Archetype: ArchetypeId,
	PrimaryColor: Color3,
	SecondaryColor: Color3,
	AccentColor: Color3,
	BaseScale: number,
}

local function rawSp(
	id: string,
	name: string,
	biomeId: string,
	rarity: RarityId,
	speed: number,
	arch: ArchetypeId,
	c1: Color3,
	c2: Color3,
	c3: Color3,
	scale: number
): RawSpecies
	return {
		Id = id,
		Name = name,
		BiomeId = biomeId,
		Rarity = rarity,
		Speed = speed,
		Archetype = arch,
		PrimaryColor = c1,
		SecondaryColor = c2,
		AccentColor = c3,
		BaseScale = scale,
	}
end

local RAW_LIST: { RawSpecies } = {
	-- =========================================================================
	-- BIOME 1: STARTER MEADOW (BaseValue = 10, UnlockRange = 0)
	-- =========================================================================
	rawSp(
		"chick",
		"Root Colossus",
		"starter_meadow",
		"Common",
		10,
		"Tall",
		Color3.fromRGB(129, 83, 53),
		Color3.fromRGB(146, 196, 71),
		Color3.fromRGB(104, 255, 87),
		0.9
	),
	rawSp(
		"wild_rabbit",
		"Bloom Golem",
		"starter_meadow",
		"Common",
		14,
		"Heavy",
		Color3.fromRGB(120, 131, 91),
		Color3.fromRGB(255, 118, 172),
		Color3.fromRGB(255, 228, 113),
		0.95
	),
	rawSp(
		"red_fox",
		"Sprite Druid",
		"starter_meadow",
		"Uncommon",
		16,
		"Heavy",
		Color3.fromRGB(133, 201, 82),
		Color3.fromRGB(255, 167, 239),
		Color3.fromRGB(223, 255, 127),
		1.05
	),
	rawSp(
		"meadow_boar",
		"Fungal Spore",
		"starter_meadow",
		"Rare",
		13,
		"Tall",
		Color3.fromRGB(240, 77, 69),
		Color3.fromRGB(255, 241, 173),
		Color3.fromRGB(166, 255, 113),
		1.25
	),
	rawSp(
		"forest_stag",
		"Leaf Wyrm",
		"starter_meadow",
		"Epic",
		15,
		"Reptile",
		Color3.fromRGB(87, 169, 81),
		Color3.fromRGB(185, 219, 87),
		Color3.fromRGB(255, 228, 121),
		1.5
	),
	rawSp(
		"emerald_drake",
		"Treant Guardian",
		"starter_meadow",
		"Legendary",
		16,
		"Heavy",
		Color3.fromRGB(162, 107, 59),
		Color3.fromRGB(120, 183, 70),
		Color3.fromRGB(255, 186, 68),
		1.65
	),

	-- =========================================================================
	-- BIOME 2: DESERT CANYON (BaseValue = 500, UnlockRange = 120)
	-- =========================================================================
	rawSp(
		"sand_viper",
		"Sand Sphinx",
		"desert_canyon",
		"Common",
		15,
		"Tall",
		Color3.fromRGB(228, 167, 77),
		Color3.fromRGB(70, 179, 203),
		Color3.fromRGB(255, 233, 137),
		1.1
	),
	rawSp(
		"dune_coyote",
		"Cactus Brute",
		"desert_canyon",
		"Uncommon",
		18,
		"Heavy",
		Color3.fromRGB(114, 172, 66),
		Color3.fromRGB(242, 194, 91),
		Color3.fromRGB(255, 145, 64),
		1.15
	),
	rawSp(
		"canyon_ram",
		"Sand Scorpion",
		"desert_canyon",
		"Epic",
		14,
		"Heavy",
		Color3.fromRGB(181, 101, 53),
		Color3.fromRGB(232, 161, 76),
		Color3.fromRGB(255, 195, 74),
		1.4
	),
	rawSp(
		"obsidian_scorpion",
		"Dune Wraith",
		"desert_canyon",
		"Epic",
		15,
		"Tall",
		Color3.fromRGB(170, 117, 76),
		Color3.fromRGB(250, 216, 159),
		Color3.fromRGB(255, 246, 165),
		1.45
	),
	rawSp(
		"sunfire_condor",
		"Pyramid Sentinel",
		"desert_canyon",
		"Legendary",
		19,
		"Tall",
		Color3.fromRGB(237, 180, 82),
		Color3.fromRGB(255, 227, 161),
		Color3.fromRGB(64, 255, 244),
		1.6
	),
	rawSp(
		"pharaoh_sphinx",
		"Bone-Dust Titan",
		"desert_canyon",
		"Mythic",
		15,
		"Tall",
		Color3.fromRGB(223, 202, 161),
		Color3.fromRGB(251, 241, 205),
		Color3.fromRGB(255, 134, 58),
		1.85
	),

	-- =========================================================================
	-- BIOME 3: SNOW PEAK (BaseValue = 25,000, UnlockRange = 750)
	-- =========================================================================
	rawSp(
		"frost_penguin",
		"Frost King",
		"snow_peak",
		"Uncommon",
		12,
		"Tall",
		Color3.fromRGB(84, 141, 209),
		Color3.fromRGB(221, 251, 255),
		Color3.fromRGB(80, 252, 255),
		1.1
	),
	rawSp(
		"arctic_wolf",
		"Wendigo Frost",
		"snow_peak",
		"Rare",
		19,
		"Heavy",
		Color3.fromRGB(66, 102, 147),
		Color3.fromRGB(236, 224, 195),
		Color3.fromRGB(120, 251, 255),
		1.3
	),
	rawSp(
		"ice_grizzly",
		"Ice Crystal",
		"snow_peak",
		"Epic",
		13,
		"Tall",
		Color3.fromRGB(104, 207, 252),
		Color3.fromRGB(225, 253, 255),
		Color3.fromRGB(152, 255, 255),
		1.65
	),
	rawSp(
		"frost_mammoth",
		"Snow Yeti",
		"snow_peak",
		"Legendary",
		11,
		"Heavy",
		Color3.fromRGB(227, 246, 255),
		Color3.fromRGB(140, 210, 250),
		Color3.fromRGB(93, 246, 255),
		1.9
	),
	rawSp(
		"celestial_kitsune",
		"Avalanche Golem",
		"snow_peak",
		"Mythic",
		21,
		"Heavy",
		Color3.fromRGB(158, 199, 225),
		Color3.fromRGB(246, 250, 255),
		Color3.fromRGB(135, 255, 255),
		1.75
	),
	rawSp(
		"crystal_wyrm",
		"Glacier Wyrm",
		"snow_peak",
		"Secret",
		20,
		"Reptile",
		Color3.fromRGB(70, 158, 208),
		Color3.fromRGB(200, 245, 255),
		Color3.fromRGB(151, 255, 255),
		2.0
	),

	-- =========================================================================
	-- BIOME 4: ROBOT CITY (BaseValue = 1,250,000, UnlockRange = 4,500)
	-- =========================================================================
	rawSp(
		"robo_pup",
		"Forge Mech",
		"robot_city",
		"Rare",
		16,
		"Mecha",
		Color3.fromRGB(89, 97, 117),
		Color3.fromRGB(243, 141, 56),
		Color3.fromRGB(255, 224, 81),
		1.15
	),
	rawSp(
		"drill_mole",
		"Cyber Sentry",
		"robot_city",
		"Rare",
		15,
		"Mecha",
		Color3.fromRGB(54, 74, 136),
		Color3.fromRGB(228, 92, 255),
		Color3.fromRGB(71, 254, 255),
		1.3
	),
	rawSp(
		"neon_mantis",
		"Clockwork Titan",
		"robot_city",
		"Epic",
		20,
		"Mecha",
		Color3.fromRGB(194, 139, 66),
		Color3.fromRGB(246, 209, 117),
		Color3.fromRGB(106, 251, 255),
		1.5
	),
	rawSp(
		"mecha_gorilla",
		"Tread Tanker",
		"robot_city",
		"Legendary",
		14,
		"Mecha",
		Color3.fromRGB(89, 100, 121),
		Color3.fromRGB(230, 140, 60),
		Color3.fromRGB(255, 208, 77),
		1.8
	),
	rawSp(
		"mecha_rex",
		"Drone Overlord",
		"robot_city",
		"Mythic",
		16,
		"Mecha",
		Color3.fromRGB(140, 174, 196),
		Color3.fromRGB(78, 133, 181),
		Color3.fromRGB(58, 247, 255),
		2.0
	),
	rawSp(
		"overclock_dragon",
		"Scrap Juggernaut",
		"robot_city",
		"Secret",
		20,
		"Mecha",
		Color3.fromRGB(148, 89, 56),
		Color3.fromRGB(244, 180, 66),
		Color3.fromRGB(255, 129, 55),
		2.15
	),

	-- =========================================================================
	-- BIOME 5: ALIEN PLANET (BaseValue = 25,000,000, UnlockRange = 28,000)
	-- =========================================================================
	rawSp(
		"star_hopper",
		"Void Horror",
		"alien_planet",
		"Epic",
		18,
		"Alien",
		Color3.fromRGB(133, 66, 174),
		Color3.fromRGB(195, 118, 231),
		Color3.fromRGB(255, 98, 153),
		1.2
	),
	rawSp(
		"void_panther",
		"Xeno Behemoth",
		"alien_planet",
		"Epic",
		22,
		"Alien",
		Color3.fromRGB(80, 56, 103),
		Color3.fromRGB(183, 132, 211),
		Color3.fromRGB(182, 255, 89),
		1.45
	),
	rawSp(
		"cosmos_stag",
		"Nebula Archon",
		"alien_planet",
		"Legendary",
		17,
		"Alien",
		Color3.fromRGB(75, 84, 184),
		Color3.fromRGB(193, 83, 237),
		Color3.fromRGB(83, 251, 255),
		1.75
	),
	rawSp(
		"crystal_golem",
		"Meteorite Golem",
		"alien_planet",
		"Legendary",
		12,
		"Alien",
		Color3.fromRGB(89, 72, 103),
		Color3.fromRGB(183, 117, 165),
		Color3.fromRGB(255, 74, 201),
		1.95
	),
	rawSp(
		"cosmic_drake",
		"Bio-Parasite",
		"alien_planet",
		"Mythic",
		21,
		"Alien",
		Color3.fromRGB(174, 123, 226),
		Color3.fromRGB(253, 152, 230),
		Color3.fromRGB(155, 246, 255),
		2.1
	),
	rawSp(
		"nebula_leviathan",
		"Abyssal Lord",
		"alien_planet",
		"Secret",
		19,
		"Alien",
		Color3.fromRGB(72, 33, 128),
		Color3.fromRGB(162, 72, 240),
		Color3.fromRGB(246, 96, 255),
		2.25
	),
	rawSp(
		"coral_crawler",
		RaritiesConfig.Progression[6][1].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][1].Rarity,
		18,
		"Heavy",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		0.83
	),
	rawSp(
		"drowned_husk",
		RaritiesConfig.Progression[6][2].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][2].Rarity,
		16,
		"Tall",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		0.9
	),
	rawSp(
		"abyss_watcher",
		RaritiesConfig.Progression[6][3].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][3].Rarity,
		17,
		"Alien",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		0.91
	),
	rawSp(
		"tidebreaker",
		RaritiesConfig.Progression[6][4].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][4].Rarity,
		13,
		"Heavy",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		0.99
	),
	rawSp(
		"leviathan_warden",
		RaritiesConfig.Progression[6][5].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][5].Rarity,
		14,
		"Tall",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		1
	),
	rawSp(
		"abyssal_devourer",
		RaritiesConfig.Progression[6][6].Name,
		"pearlwake_reef",
		RaritiesConfig.Progression[6][6].Rarity,
		12,
		"Boss",
		Color3.fromHex("e6d6b6"),
		Color3.fromHex("234561"),
		Color3.fromHex("38f8ff"),
		1.03
	),
	rawSp(
		"magma_spawn",
		RaritiesConfig.Progression[7][1].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][1].Rarity,
		18,
		"Heavy",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		0.83
	),
	rawSp(
		"furnace_maw",
		RaritiesConfig.Progression[7][2].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][2].Rarity,
		16,
		"Mecha",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		0.9
	),
	rawSp(
		"chain_reaper",
		RaritiesConfig.Progression[7][3].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][3].Rarity,
		17,
		"Tall",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		0.91
	),
	rawSp(
		"molten_juggernaut",
		RaritiesConfig.Progression[7][4].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][4].Rarity,
		13,
		"Mecha",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		0.99
	),
	rawSp(
		"bell_tyrant",
		RaritiesConfig.Progression[7][5].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][5].Rarity,
		14,
		"Heavy",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		1
	),
	rawSp(
		"ragnarok_inferno",
		RaritiesConfig.Progression[7][6].Name,
		"emberbell_foundry",
		RaritiesConfig.Progression[7][6].Rarity,
		12,
		"Boss",
		Color3.fromHex("353342"),
		Color3.fromHex("b37646"),
		Color3.fromHex("ff701a"),
		1.03
	),
	rawSp(
		"spore_imp",
		RaritiesConfig.Progression[8][1].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][1].Rarity,
		18,
		"Tall",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		0.83
	),
	rawSp(
		"root_stalker",
		RaritiesConfig.Progression[8][2].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][2].Rarity,
		16,
		"Tall",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		0.9
	),
	rawSp(
		"bloom_maw",
		RaritiesConfig.Progression[8][3].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][3].Rarity,
		17,
		"Alien",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		0.91
	),
	rawSp(
		"fungal_abomination",
		RaritiesConfig.Progression[8][4].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][4].Rarity,
		13,
		"Heavy",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		0.99
	),
	rawSp(
		"moonlit_reaper",
		RaritiesConfig.Progression[8][5].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][5].Rarity,
		14,
		"Tall",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		1
	),
	rawSp(
		"the_hollow_sovereign",
		RaritiesConfig.Progression[8][6].Name,
		"mooncap_hollow",
		RaritiesConfig.Progression[8][6].Rarity,
		12,
		"Boss",
		Color3.fromHex("6f478f"),
		Color3.fromHex("684330"),
		Color3.fromHex("66ffda"),
		1.03
	),
	rawSp(
		"paper_fiend",
		RaritiesConfig.Progression[9][1].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][1].Rarity,
		18,
		"Tall",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		0.83
	),
	rawSp(
		"masked_ronin",
		RaritiesConfig.Progression[9][2].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][2].Rarity,
		16,
		"Tall",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		0.9
	),
	rawSp(
		"wind_puppeteer",
		RaritiesConfig.Progression[9][3].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][3].Rarity,
		17,
		"Mecha",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		0.91
	),
	rawSp(
		"crimson_oni",
		RaritiesConfig.Progression[9][4].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][4].Rarity,
		13,
		"Heavy",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		0.99
	),
	rawSp(
		"tempest_shogun",
		RaritiesConfig.Progression[9][5].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][5].Rarity,
		14,
		"Tall",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		1
	),
	rawSp(
		"celestial_calamity",
		RaritiesConfig.Progression[9][6].Name,
		"kitewind_heights",
		RaritiesConfig.Progression[9][6].Rarity,
		12,
		"Boss",
		Color3.fromHex("bd392d"),
		Color3.fromHex("f3e5be"),
		Color3.fromHex("ffce59"),
		1.03
	),
	rawSp(
		"voidling",
		RaritiesConfig.Progression[10][1].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][1].Rarity,
		18,
		"Alien",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		0.83
	),
	rawSp(
		"obsidian_sentinel",
		RaritiesConfig.Progression[10][2].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][2].Rarity,
		16,
		"Tall",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		0.9
	),
	rawSp(
		"eye_of_judgment",
		RaritiesConfig.Progression[10][3].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][3].Rarity,
		17,
		"Alien",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		0.91
	),
	rawSp(
		"abyss_executioner",
		RaritiesConfig.Progression[10][4].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][4].Rarity,
		13,
		"Heavy",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		0.99
	),
	rawSp(
		"fallen_seraph",
		RaritiesConfig.Progression[10][5].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][5].Rarity,
		14,
		"Tall",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		1
	),
	rawSp(
		"the_eclipse_monarch",
		RaritiesConfig.Progression[10][6].Name,
		"eclipse_court",
		RaritiesConfig.Progression[10][6].Rarity,
		12,
		"Boss",
		Color3.fromHex("25243c"),
		Color3.fromHex("c3905a"),
		Color3.fromHex("ffd063"),
		1.03
	),
}

local List: { MonsterSpeciesConfig } = {}
local ById: { [string]: MonsterSpeciesConfig } = {}
local ByBiome: { [string]: { MonsterSpeciesConfig } } = {}

for _, raw in RAW_LIST do
	local biome = BiomesConfig.Get(raw.BiomeId)
	assert(biome, `[MonstersConfig] Unknown BiomeId '{raw.BiomeId}' on species '{raw.Id}'`)
	local rarity = RaritiesConfig.Get(raw.Rarity)
	local weight = SPAWN_BPS[raw.Id]
	assert(weight and weight > 0, `Invalid spawn weight for {raw.Id}`)
	-- Value formula: value = biome.BaseValue * rarity.ValueMult
	local baseIncome = math.floor(biome.BaseValue * rarity.ValueMult + 0.5)

	local item: MonsterSpeciesConfig = {
		Id = raw.Id,
		Name = raw.Name,
		BiomeId = raw.BiomeId,
		Rarity = raw.Rarity,
		-- No per-monster range gating: unlocking the biome unlocks every monster in it
		RequiredRange = biome.UnlockRange,
		BaseIncome = baseIncome,
		SellValue = baseIncome * 60,
		Weight = weight,
		Speed = raw.Speed,
		Archetype = raw.Archetype,
		PrimaryColor = raw.PrimaryColor,
		SecondaryColor = raw.SecondaryColor,
		AccentColor = raw.AccentColor,
		BaseScale = raw.BaseScale,
	}

	table.insert(List, item)
	assert(not ById[item.Id], `Duplicate species {item.Id}`)
	ById[item.Id] = item
	if not ByBiome[item.BiomeId] then
		ByBiome[item.BiomeId] = {}
	end
	table.insert(ByBiome[item.BiomeId], item)
end

for biomeId, species in ByBiome do
	local total = 0
	for _, item in species do
		total += item.Weight
	end
	assert(total == 10000, `Spawn weights for {biomeId} total {total}, expected 10000`)
end

-- Event-only Blizzard species: registered ONLY in ById (excluded from List/ByBiome so they never spawn outside Blizzard)
local EVENT_ONLY_SPECIES: { MonsterSpeciesConfig } = {
	{
		Id = "blizzard_yeti",
		Name = "Blizzard Oni",
		BiomeId = "blizzard_event",
		Rarity = "Mythic",
		RequiredRange = 0,
		BaseIncome = 0,
		SellValue = 0,
		Weight = 0,
		Speed = 13.5,
		Archetype = "Heavy",
		PrimaryColor = Color3.fromRGB(89, 118, 191),
		SecondaryColor = Color3.fromRGB(248, 249, 255),
		AccentColor = Color3.fromRGB(255, 78, 137),
		BaseScale = 1.25,
	},
	{
		Id = "aurora_stag",
		Name = "Aurora Oracle",
		BiomeId = "blizzard_event",
		Rarity = "Mythic",
		RequiredRange = 0,
		-- Only the premium tier 50 collectible pays income. Wild encounters still grant gems.
		BaseIncome = ById.celestial_kitsune.BaseIncome,
		SellValue = ById.celestial_kitsune.SellValue,
		Weight = 0,
		Speed = 15.5,
		Archetype = "Tall",
		PrimaryColor = Color3.fromRGB(57, 142, 170),
		SecondaryColor = Color3.fromRGB(179, 144, 255),
		AccentColor = Color3.fromRGB(103, 255, 189),
		BaseScale = 1.18,
	},
}

for _, evSp in EVENT_ONLY_SPECIES do
	assert(not ById[evSp.Id], `Duplicate event species {evSp.Id}`)
	ById[evSp.Id] = evSp
end

-- 30 Original Mystery-Only Species (#71 ANTI-1222-MYS):
-- Registered in MysteryList, MysteryById, and ById (excluded from World List/ByBiome so they
-- NEVER spawn normally in hunting biomes and can ONLY be obtained via the 0.2% Mystery server roll).
local MYSTERY_BASE_VALUE = 150000
-- Keep the original economy independent of collectible rarity.
local mysteryRewardOrders: { [string]: number } = {}
local function mysterySp(
	id: string,
	name: string,
	incomeTier: RarityId,
	speed: number,
	arch: ArchetypeId,
	c1: string,
	c2: string,
	c3: string,
	scale: number
): MonsterSpeciesConfig
	local rCfg = RaritiesConfig.Get(incomeTier)
	mysteryRewardOrders[id] = rCfg.Order
	local baseIncome = math.max(1000, math.floor(MYSTERY_BASE_VALUE * rCfg.ValueMult + 0.5))
	return {
		Id = id,
		Name = name,
		BiomeId = "mystery",
		Rarity = "Mystery",
		RequiredRange = 0,
		BaseIncome = baseIncome,
		SellValue = baseIncome * 60,
		Weight = 0,
		Speed = speed,
		Archetype = arch,
		PrimaryColor = Color3.fromHex(c1),
		SecondaryColor = Color3.fromHex(c2),
		AccentColor = Color3.fromHex(c3),
		BaseScale = scale,
	}
end

local MysteryList: { MonsterSpeciesConfig } = {
	mysterySp("mys_astral_seraph", "Astral Seraph", "Celestial", 15, "Tall", "2E2664", "FFD464", "7CF4FF", 1.35),
	mysterySp("mys_chronos_owl", "Chronos Owl", "Mythic", 14, "Bird", "4A3B6E", "F6BD41", "68F0FF", 1.18),
	mysterySp("mys_nebula_jelly", "Nebula Drifter", "Secret", 13, "Alien", "7C3AED", "38BDF8", "F472B6", 1.22),
	mysterySp("mys_solaris_griffin", "Solaris Griffin", "Divine", 16, "Quadruped", "D97706", "FDE047", "FFF7AE", 1.28),
	mysterySp("mys_comet_fox", "Comet Kitsune", "Ascendant", 17, "Quadruped", "1E3A8A", "38BDF8", "A855F7", 1.20),
	mysterySp("mys_eclipse_sphinx", "Eclipse Oracle", "Celestial", 14, "Tall", "27213C", "F5B942", "FFDF7A", 1.32),
	mysterySp("mys_rift_stalker", "Rift Stalker", "Secret", 18, "Quadruped", "1E1B38", "A855F7", "FF3B8D", 1.20),
	mysterySp("mys_prism_mantis", "Prism Mantis", "Mythic", 16, "Mecha", "0D9488", "67E8F9", "F0ABFC", 1.22),
	mysterySp("mys_void_lantern", "Void Lantern", "Secret", 13, "Tall", "1F1938", "CBD5E1", "4ADE80", 1.26),
	mysterySp("mys_shatter_knight", "Shatter Knight", "Ascendant", 14, "Heavy", "334155", "94A3B8", "38BDF8", 1.30),
	mysterySp("mys_mirror_hydra", "Mirror Hydra", "Divine", 15, "Reptile", "3B82F6", "C4B5FD", "67E8F9", 1.34),
	mysterySp("mys_paradox_cube", "Paradox Monolith", "Eternal", 14, "Alien", "1E1B4B", "FACC15", "2DD4BF", 1.32),
	mysterySp("mys_abyss_nautilus", "Abyss Nautilus", "Mythic", 12, "Heavy", "155E75", "F59E0B", "5EEAD4", 1.20),
	mysterySp("mys_tide_seraphim", "Tide Seraphim", "Ascendant", 16, "Reptile", "0284C7", "7DD3FC", "34D399", 1.28),
	mysterySp("mys_sunken_bell", "Sunken Chime", "Secret", 11, "Heavy", "5C4033", "D97706", "38BDF8", 1.26),
	mysterySp("mys_pearl_siren", "Pearl Sovereign", "Divine", 14, "Tall", "0F766E", "FDA4AF", "FEF08A", 1.28),
	mysterySp("mys_trench_angler", "Trench Phantom", "Mythic", 13, "Heavy", "1E293B", "38BDF8", "FACC15", 1.22),
	mysterySp("mys_vortex_crab", "Vortex Hermit", "Secret", 12, "Heavy", "B91C1C", "F97316", "22D3EE", 1.24),
	mysterySp("mys_jade_kirin", "Jade Kirin", "Divine", 17, "Quadruped", "059669", "FDE047", "6EE7B7", 1.28),
	mysterySp("mys_obsidian_shogun", "Obsidian Shogun", "Eternal", 15, "Boss", "1C1917", "F59E0B", "FF4D6D", 1.36),
	mysterySp("mys_gilded_scarab", "Gilded Scarab", "Ascendant", 14, "Mecha", "047857", "FACC15", "FEF08A", 1.22),
	mysterySp("mys_rune_gargoyle", "Rune Gargoyle", "Mythic", 13, "Heavy", "475569", "94A3B8", "22D3EE", 1.24),
	mysterySp("mys_origami_crane", "Origami Phoenix", "Ascendant", 16, "Bird", "F8FAFC", "F59E0B", "FB7185", 1.26),
	mysterySp("mys_amber_colossus", "Amber Colossus", "Secret", 11, "Heavy", "B45309", "FBBF24", "FEF08A", 1.30),
	mysterySp("mys_tempest_djinn", "Tempest Djinn", "Divine", 16, "Tall", "1D4ED8", "FACC15", "67E8F9", 1.32),
	mysterySp("mys_cinder_moth", "Cinder Moth", "Mythic", 15, "Bird", "9A3412", "FB923C", "FDE047", 1.24),
	mysterySp("mys_frost_valkyrie", "Frost Valkyrie", "Celestial", 16, "Tall", "0369A1", "BAE6FD", "67E8F9", 1.32),
	mysterySp("mys_sakura_dryad", "Sakura Dryad", "Ascendant", 15, "Tall", "5C3A21", "F472B6", "FBCFE8", 1.25),
	mysterySp("mys_thunder_raiju", "Thunder Raiju", "Celestial", 18, "Quadruped", "1E3A8A", "FACC15", "38BDF8", 1.28),
	mysterySp("mys_dream_weaver", "Dream Weaver", "Sovereign", 15, "Boss", "4C1D95", "F59E0B", "F0ABFC", 1.38),
}

local MysteryById: { [string]: MonsterSpeciesConfig } = {}
for _, mysSp in MysteryList do
	assert(not ById[mysSp.Id], `Duplicate mystery species {mysSp.Id}`)
	ById[mysSp.Id] = mysSp
	MysteryById[mysSp.Id] = mysSp
end
assert(#MysteryList == 30, `Expected 30 Mystery species, got {#MysteryList}`)

local Monsters = {
	List = List,
	ById = ById,
	ByBiome = ByBiome,
	TotalCount = #List,
	MysteryList = MysteryList,
	MysteryById = MysteryById,
	MysteryCount = #MysteryList,
}

function Monsters.GetRewardOrder(species: MonsterSpeciesConfig): number
	return mysteryRewardOrders[species.Id] or RaritiesConfig.Get(species.Rarity).Order
end

function Monsters.IsMystery(id: string): boolean
	return MysteryById[id] ~= nil
end

function Monsters.RollMystery(rng: Random): MonsterSpeciesConfig
	return MysteryList[rng:NextInteger(1, #MysteryList)]
end

function Monsters.Get(id: string): MonsterSpeciesConfig?
	return ById[id]
end

function Monsters.GetForBiome(biomeId: string): { MonsterSpeciesConfig }
	return ByBiome[biomeId] or {}
end

-- Select only the next available native rarity. Event-only species are excluded from ByBiome.
function Monsters.RollUpgrade(source: MonsterSpeciesConfig, chance: number, rng: Random): MonsterSpeciesConfig
	if source.Weight <= 0 or rng:NextNumber() >= chance then
		return source
	end
	local current = RaritiesConfig.Get(source.Rarity).Order
	local nextOrder = math.huge
	local choices: { MonsterSpeciesConfig } = {}
	for _, candidate in Monsters.GetForBiome(source.BiomeId) do
		local order = RaritiesConfig.Get(candidate.Rarity).Order
		if candidate.Weight > 0 and order > current and order <= nextOrder then
			if order < nextOrder then
				table.clear(choices)
				nextOrder = order
			end
			table.insert(choices, candidate)
		end
	end
	return if #choices > 0 then choices[rng:NextInteger(1, #choices)] else source
end

function Monsters.ComputeValue(biomeId: string, rarityId: RarityId): number
	local biome = BiomesConfig.Get(biomeId)
	local rarity = RaritiesConfig.Get(rarityId)
	if not biome then
		return 0
	end
	return math.floor(biome.BaseValue * rarity.ValueMult + 0.5)
end

-- Startup assertion: prints the full value & spawn-weight table and errors if lowest(Biome N+1) <= highest(Biome N).
function Monsters.AssertValueTable(): string
	local lines: { string } = {}
	table.insert(lines, "================ BIOME MONSTER VALUE & WEIGHT TABLE ================")
	table.insert(
		lines,
		string.format(
			"%-16s | %-12s | %-22s | %-9s | %-6s | %-14s | %-8s",
			"BIOME",
			"BASE VALUE",
			"SPECIES",
			"RARITY",
			"MULT",
			"VALUE ($/s)",
			"WEIGHT"
		)
	)
	table.insert(lines, string.rep("-", 104))

	local prevBiomeName: string? = nil
	local prevMaxVal = -1
	local prevMaxSpecies = ""
	local violationMsg: string? = nil

	for _, biome in BiomesConfig.List do
		local spList = ByBiome[biome.Id] or {}
		local minVal = math.huge
		local maxVal = -1
		local minSpName = ""
		local maxSpName = ""

		local totalW = 0
		for _, sp in spList do
			totalW += sp.Weight
		end

		for _, sp in spList do
			local rar = RaritiesConfig.Get(sp.Rarity)
			local val = sp.BaseIncome
			if val < minVal then
				minVal = val
				minSpName = sp.Name
			end
			if val > maxVal then
				maxVal = val
				maxSpName = sp.Name
			end
			local pct = if totalW > 0 then (sp.Weight / totalW) * 100 else 0
			table.insert(
				lines,
				string.format(
					"%-16s | %12d | %-22s | %-9s | %5.1fx | %14d | %5.1f (%.1f%%)",
					biome.Name,
					biome.BaseValue,
					sp.Name,
					sp.Rarity,
					rar.ValueMult,
					val,
					sp.Weight,
					pct
				)
			)
		end

		local checkStr = if prevBiomeName
			then string.format(
				"CHECK: min(%d) > prevMax(%d) -> %s",
				minVal,
				prevMaxVal,
				if minVal > prevMaxVal then "PASS" else "FAIL"
			)
			else "CHECK: BASELINE BIOME"
		table.insert(
			lines,
			string.format(
				"  >> %s SUMMARY: min=%d (%s) | max=%d (%s) | %s",
				biome.Name,
				minVal,
				minSpName,
				maxVal,
				maxSpName,
				checkStr
			)
		)
		table.insert(lines, string.rep("-", 104))

		if prevBiomeName and minVal <= prevMaxVal and not violationMsg then
			violationMsg = string.format(
				"[MonstersConfig] VALUE PROGRESSION VIOLATION: Biome '%s' lowest monster (%s = %d) is NOT strictly greater than Biome '%s' highest monster (%s = %d)!",
				biome.Name,
				minSpName,
				minVal,
				prevBiomeName,
				prevMaxSpecies,
				prevMaxVal
			)
		end

		prevBiomeName = biome.Name
		prevMaxVal = maxVal
		prevMaxSpecies = maxSpName
	end

	local report = table.concat(lines, "\n")
	print(report)

	if violationMsg then
		error(violationMsg)
	end

	return report
end

-- Alternating Cash (odd) and Train Range (even) bonuses across all 10 biomes (+30% each at full Index).
local BalanceConfig = require(Config:WaitForChild("Balance"))

function Monsters.IndexBonuses(unlocked: { [string]: any }): (number, number)
	local cash, train = 0, 0
	for _, biome in BiomesConfig.List do
		local full = true
		for _, species in Monsters.GetForBiome(biome.Id) do
			if not unlocked[species.Id] then
				full = false
				break
			end
		end
		if full then
			cash += biome.TrailCashBonus
			train += BalanceConfig.IndexTrainBonuses[biome.Order] or 0
		end
	end
	return math.min(BalanceConfig.Caps.MaxIndexBonus, cash), math.min(BalanceConfig.Caps.MaxIndexBonus, train)
end
return Monsters
