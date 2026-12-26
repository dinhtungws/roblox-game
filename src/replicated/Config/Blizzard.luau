--!strict
local Dice = require(script.Parent:WaitForChild("Dice"))

-- Central configuration for the Blizzard Live Event (Schedule, Weather, Special Monsters, Blizzard Gems, Exchange).

local Balance = require(script.Parent:WaitForChild("Balance"))

export type BlizzardExchangeItem = {
	Id: string,
	Name: string,
	Description: string,
	Cost: number,
	Kind: "BoostMoney" | "BoostTrain" | "DiceUpgrade" | "FrostWeapon" | "FrostTrail",
	Amount: number,
	WeaponId: string?,
	TrailId: string?,
	OneTime: boolean?,
	Order: number,
}

local BlizzardConfig = {
	-- Phase 1: Schedule (aligned to workspace:GetServerTimeNow())
	Schedule = {
		CYCLE = 900, -- 15 minutes
		DURATION = 180, -- LIVE for the first 3 minutes of each cycle
	},

	-- Phase 1: Weather, Lighting, Audio, Banner
	Weather = {
		TweenInSeconds = 2.5,
		TweenOutSeconds = 2.5,
		SnowBoxSize = Vector3.new(64, 2, 64),
		SnowHeightOffset = 22,
		SnowRate = 170,
		SnowSpeed = NumberRange.new(18, 28),
		SnowSize = NumberSequence.new(0.26, 0.48),
		SnowLifetime = NumberRange.new(2.2, 3.6),
		WindSoundId = "rbxassetid://9112765315",
		WindVolume = 0.24,
		BannerDuration = 3.8,
		BannerTitle = "BLIZZARD!",
		Atmosphere = {
			Density = 0.34,
			Offset = 0.22,
			Color = Color3.fromRGB(185, 222, 248),
			Decay = Color3.fromRGB(115, 162, 212),
			Glare = 0.12,
			Haze = 1.6,
		},
		Lighting = {
			Ambient = Color3.fromRGB(118, 148, 182),
			OutdoorAmbient = Color3.fromRGB(132, 168, 206),
			ColorShift_Top = Color3.fromRGB(190, 228, 255),
		},
		ColorCorrection = {
			TintColor = Color3.fromRGB(224, 242, 255),
			Saturation = -0.08,
			Contrast = 0.05,
		},
	},

	-- Phase 2: Special Event-Only Monsters
	SpecialMonsters = {
		BIOME_COUNT = 2,
		MIN_BIOME_INDEX_GAP = 2,
		MAX_SPECIAL_PER_BIOME = 2,
		SpeciesIds = {
			"blizzard_yeti",
			"aurora_stag",
		},
		SpeciesNames = {
			blizzard_yeti = "Blizzard Oni",
			aurora_stag = "Aurora Oracle",
		},
	},

	-- Phase 3: Blizzard Gems & Kill Reward
	Rewards = {
		ApplyLuckyHunt = false,
		BaseGemsBySpecies = {
			blizzard_yeti = 18,
			aurora_stag = 24,
		} :: { [string]: number },
		SizeTierMultiplier = {
			Normal = 1.0,
			Big = 1.35,
			Large = 1.75,
			Huge = 2.4,
			Gigantic = 3.5,
			Massive = 5.0,
			Colossal = 5.0,
			Titanic = 5.0,
		} :: { [string]: number },
		Cutscene = {
			TimeScale = 0.32,
			SlashSlowMoDuration = 0.55,
			ShatterDuration = 0.65,
			FlyToCounterDuration = 0.75,
			CountUpDuration = 0.65,
			AllowScreenShake = false,
		},
	},

	-- Phase 3: Blizzard Exchange Stall items (priced in Blizzard Gems)
	ExchangeItems = {
		{
			Id = "bz_money_2x",
			Name = "2X Money (3m)",
			Description = "Double all cash earnings for 3 minutes",
			Cost = 500,
			Kind = "BoostMoney",
			Amount = 180,
			Order = 1,
		},
		{
			Id = "bz_train_2x",
			Name = "2X Training (3m)",
			Description = "Double training range gain for 3 minutes",
			Cost = 500,
			Kind = "BoostTrain",
			Amount = 180,
			Order = 2,
		},
		{
			Id = "bz_dice_upgrade",
			Name = "Frost Dice Upgrade",
			Description = "+1% Dice Luck per level (max +15%)",
			Cost = 80,
			Kind = "DiceUpgrade",
			Amount = 1,
			Order = 5,
		},
		{
			Id = "bz_frost_sword",
			Name = Balance.Weapons.Blizzard.Name,
			Description = Dice.FormatLineupSummary(Dice.GetWeaponRow(Balance.Weapons.Blizzard.DiceRank)),
			Cost = 10000,
			Kind = "FrostWeapon",
			Amount = 1,
			WeaponId = "glacial_sovereign",
			OneTime = true,
			Order = 6,
		},
		{
			Id = "bz_frost_trail",
			Name = "Aurora Frost Trail",
			Description = "Cosmetic ice ribbon • No stat bonus",
			Cost = 120,
			Kind = "FrostTrail",
			Amount = 1,
			TrailId = "trail_blizzard_aurora",
			OneTime = true,
			Order = 7,
		},
	} :: { BlizzardExchangeItem },
}

local ExchangeById: { [string]: BlizzardExchangeItem } = {}
for _, item in BlizzardConfig.ExchangeItems do
	ExchangeById[item.Id] = item
end
BlizzardConfig.ExchangeById = ExchangeById

function BlizzardConfig.IsSpecialSpecies(speciesId: string): boolean
	for _, s in BlizzardConfig.SpecialMonsters.SpeciesIds do
		if s == speciesId then
			return true
		end
	end
	return false
end

function BlizzardConfig.ComputeGemReward(speciesId: string, sizeTier: string): number
	local base = BlizzardConfig.Rewards.BaseGemsBySpecies[speciesId] or 18
	local mult = BlizzardConfig.Rewards.SizeTierMultiplier[sizeTier] or 1.0
	return math.max(1, math.round(base * mult))
end

-- The position in this list is the success multiplier.
BlizzardConfig.RollCosts = table.freeze({ 1000, 2000, 5000 })
local baseChance: { [string]: number } = {
	Common = 80,
	Uncommon = 70,
	Rare = 60,
	Epic = 50,
	Legendary = 40,
	Mythic = 30,
	Secret = 20,
}
local sizeFactor: { [string]: number } = {
	Normal = 1,
	Big = 0.9,
	Large = 0.8,
	Huge = 0.7,
	Gigantic = 0.6,
	Massive = 0.5,
	Colossal = 0.5,
	Titanic = 0.5,
}

function BlizzardConfig.RollPercent(rarity: string, size: string, cost: number): number
	local multiplier = table.find(BlizzardConfig.RollCosts, cost)
	if not multiplier then
		return 0
	end
	local base = math.round((baseChance[rarity] or 0) * (sizeFactor[size] or 0))
	return math.min(100, base * multiplier)
end

return BlizzardConfig
