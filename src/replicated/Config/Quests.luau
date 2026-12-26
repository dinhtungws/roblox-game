--!strict

-- Event Pass (Winter Frostblade Pass): Hourly & Daily Quests, Pass Tier Rewards, and Limited Event Shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

export type QuestConfig = Types.QuestConfig
export type PassTierReward = Types.PassTierReward
export type EventShopItem = Types.EventShopItem

-- 30 hourly sets plus one daily set = 27,300 XP (tier 50).
local HourlyQuests: { QuestConfig } = {
	{
		Id = "hourly_train_25",
		Cadence = "Hourly",
		Title = "Land 25 Training Slashes",
		Action = "TrainHits",
		Target = 25,
		PassXP = 230,
		EventCoins = 35,
		GemsReward = 15,
	},
	{
		Id = "hourly_hunt_3",
		Cadence = "Hourly",
		Title = "Hunt 3 Wild Monsters",
		Action = "HuntMonsters",
		Target = 3,
		PassXP = 350,
		EventCoins = 60,
		GemsReward = 25,
	},
	{
		Id = "hourly_cash_2500",
		Cadence = "Hourly",
		Title = "Earn $2,500 Cash",
		Action = "EarnCash",
		Target = 2500,
		PassXP = 280,
		EventCoins = 45,
		GemsReward = 20,
	},
}

local DailyQuests: { QuestConfig } = {
	{
		Id = "daily_train_150",
		Cadence = "Daily",
		Title = "Land 150 Training Slashes",
		Action = "TrainHits",
		Target = 150,
		PassXP = 260,
		EventCoins = 120,
		GemsReward = 60,
	},
	{
		Id = "daily_hunt_12",
		Cadence = "Daily",
		Title = "Hunt 12 Wild Monsters",
		Action = "HuntMonsters",
		Target = 12,
		PassXP = 340,
		EventCoins = 180,
		GemsReward = 85,
	},
	{
		Id = "daily_rare_3",
		Cadence = "Daily",
		Title = "Catch 3 Rare+ Monsters",
		Action = "CatchRarePlus",
		Target = 3,
		PassXP = 420,
		EventCoins = 220,
		GemsReward = 110,
	},
	{
		Id = "daily_mutation",
		Cadence = "Daily",
		Title = "Catch 3 Gold Monsters",
		Action = "CatchMutation",
		Target = 3,
		PassXP = 480,
		EventCoins = 260,
		GemsReward = 140,
	},
}

local PassTiers: { PassTierReward } = {
	{
		Level = 1,
		XPRequired = 100,
		FreeType = "Cash",
		FreeAmount = 0,
		FreeLabel = "20% Earning/s",
		PremiumType = "Gems",
		PremiumAmount = 50,
		PremiumLabel = "50 Gems",
	},
	{
		Level = 2,
		XPRequired = 250,
		FreeType = "EventCurrency",
		FreeAmount = 75,
		FreeLabel = "75 Snowflakes",
		PremiumType = "LuckyHunt",
		PremiumAmount = 2,
		PremiumLabel = "+2 Lucky Hunts",
	},
	{
		Level = 3,
		XPRequired = 450,
		FreeType = "BoostRangeX2",
		FreeAmount = 180,
		FreeLabel = "3m 2X Range",
		PremiumType = "Cash",
		PremiumAmount = 0,
		PremiumLabel = "40% Earning/s",
	},
	{
		Level = 4,
		XPRequired = 700,
		FreeType = "Gems",
		FreeAmount = 45,
		FreeLabel = "45 Gems",
		PremiumType = "EventCurrency",
		PremiumAmount = 180,
		PremiumLabel = "180 Snowflakes",
	},
	{
		Level = 5,
		XPRequired = 1000,
		FreeType = "LuckyHunt",
		FreeAmount = 1,
		FreeLabel = "+1 Lucky Hunt",
		PremiumType = "BoostRangeX2",
		PremiumAmount = 600,
		PremiumLabel = "10m 2X Range",
	},
	{
		Level = 6,
		XPRequired = 1350,
		FreeType = "Cash",
		FreeAmount = 0,
		FreeLabel = "20% Earning/s",
		PremiumType = "Gems",
		PremiumAmount = 160,
		PremiumLabel = "160 Gems",
	},
	{
		Level = 7,
		XPRequired = 1750,
		FreeType = "EventCurrency",
		FreeAmount = 220,
		FreeLabel = "220 Snowflakes",
		PremiumType = "LuckyHunt",
		PremiumAmount = 3,
		PremiumLabel = "+3 Lucky Hunts",
	},
	{
		Level = 8,
		XPRequired = 2200,
		FreeType = "Gems",
		FreeAmount = 120,
		FreeLabel = "120 Gems",
		PremiumType = "Cash",
		PremiumAmount = 0,
		PremiumLabel = "40% Earning/s",
	},
	{
		Level = 9,
		XPRequired = 2700,
		FreeType = "BoostRangeX2",
		FreeAmount = 480,
		FreeLabel = "8m 2X Range",
		PremiumType = "EventCurrency",
		PremiumAmount = 400,
		PremiumLabel = "400 Snowflakes",
	},
	{
		Level = 10,
		XPRequired = 3300,
		FreeType = "LuckyHunt",
		FreeAmount = 5,
		FreeLabel = "+5 Lucky Hunts",
		PremiumType = "Gems",
		PremiumAmount = 500,
		PremiumLabel = "500 Gems",
	},
}

-- Continue the existing track without moving the first ten thresholds.
for level = 11, 50 do
	local base = PassTiers[(level - 1) % 10 + 1]
	local tier = table.clone(base)
	tier.Level = level
	tier.XPRequired = PassTiers[level - 1].XPRequired + 600
	if level == 50 then
		tier.PremiumType = "GrandPrize"
		tier.PremiumLabel = "Aurora Oracle"
		tier.PremiumAmount = 1
	end
	table.insert(PassTiers, tier)
end

export type EggDrop = { Species: string, Chance: number }
local EggPools: { [string]: { EggDrop } } = {
	aurora_egg = {
		{ Species = "frost_penguin", Chance = 50 },
		{ Species = "arctic_wolf", Chance = 30 },
		{ Species = "ice_grizzly", Chance = 15 },
		{ Species = "frost_mammoth", Chance = 4 },
		{ Species = "celestial_kitsune", Chance = 1 },
	},
}
EggPools.mystery_egg = EggPools.aurora_egg

local EventShop: { EventShopItem } = {
	{
		Id = "aurora_egg",
		Name = "Aurora Egg",
		Rarity = "Mythic",
		Cost = 3000,
		Limit = math.huge,
		Kind = "Egg",
		Amount = 1,
		Description = "Place in your pen to hatch a Frost monster!",
	},
	{
		Id = "mystery_egg",
		Name = "Mystery Egg",
		Rarity = "Epic",
		Cost = 2500,
		Limit = 1,
		Daily = true,
		Kind = "Egg",
		Amount = 1,
		Description = "Same monsters and odds as Aurora Egg. No mutations!",
	},
	{
		Id = "pass_xp",
		Name = "500 Pass XP",
		Rarity = "Legendary",
		Cost = 180,
		Limit = 1,
		Daily = true,
		Kind = "PassXP",
		Amount = 500,
		Description = "Advance your pass.",
	},
	{
		Id = "ev_range_pill",
		Name = "x2 Training",
		Rarity = "Rare",
		Cost = 500,
		Limit = 10,
		Kind = "BoostRangeX2",
		Amount = 180,
		Description = "Doubles your weapon training Range gains for 3 minutes.",
	},
	{
		Id = "ev_cash_pill",
		Name = "x2 Money",
		Rarity = "Epic",
		Cost = 500,
		Limit = 10,
		Kind = "BoostCashX2",
		Amount = 180,
		Description = "Doubles passive plot Cash/sec and sell payouts for 3 minutes.",
	},
	{
		Id = "range_pack",
		Name = "Range Pack",
		Rarity = "Rare",
		Cost = 90,
		Limit = 1,
		Daily = true,
		Kind = "RangePack",
		Amount = 100,
		Description = "+100 Range",
	},
	{
		Id = "money_pack",
		Name = "Money Pack",
		Rarity = "Uncommon",
		Cost = 90,
		Limit = 1,
		Daily = true,
		Kind = "MoneyPack",
		Amount = 25000,
		Description = "+$25K",
	},
	{
		Id = "ev_gem_chest",
		Name = "Winter Gem Chest",
		Rarity = "Epic",
		Cost = 180,
		Limit = 5,
		Kind = "GemsPack",
		Amount = 200,
		Description = "Grants 200 sparkling Winter Gems instantly.",
	},
	{
		Id = "ev_frostbite_blade",
		Name = "Frostfang",
		Rarity = "Epic",
		Cost = 450,
		Limit = 1,
		Kind = "ExclusiveWeapon",
		Amount = 1,
		WeaponId = "frostbite_greatsword",
		Description = "Unlock the Epic Frostfang ice-shard blade with event Snowflakes!",
	},
}

local AllQuests: { QuestConfig } = {}
local QuestById: { [string]: QuestConfig } = {}
for _, q in HourlyQuests do
	table.insert(AllQuests, q)
	QuestById[q.Id] = q
end
for _, q in DailyQuests do
	table.insert(AllQuests, q)
	QuestById[q.Id] = q
end

local ShopById: { [string]: EventShopItem } = {}
for _, item in EventShop do
	ShopById[item.Id] = item
end

local Quests = {
	SeasonId = "WinterFrostblade_S1",
	EndsAt = DateTime.fromUniversalTime(2027, 2, 1).UnixTimestamp,
	PremiumCost = 199,
	PlusCost = 399,
	WinterProducts = {
		Premium = 3748778556,
		Plus = 3748778800,
		Upgrade = 3748779050,
	},
	PlusSkip = 10,
	GrandPrize = "aurora_stag",
	EggPools = EggPools,
	SeasonName = "WINTER FROST PASS",
	CurrencyName = "Blizzard Gems",
	HourlyResetSeconds = 3600,
	DailyResetSeconds = 86400,
	Hourly = HourlyQuests,
	Daily = DailyQuests,
	All = AllQuests,
	ById = QuestById,
	PassTiers = PassTiers,
	-- Cash tiers use the live plot rate instead of a fixed amount.
	PassCash = function(earning: number, premium: boolean): number
		return math.floor(earning * (if premium then 0.4 else 0.2) + 0.5)
	end,
	EventShop = EventShop,
	ShopById = ShopById,
}

function Quests.Mutation(resetAt: number): string
	local pool = { "Silver", "Gold", "Frost" }
	return pool[math.floor(resetAt / 86400) % #pool + 1]
end
function Quests.Resolve(template: QuestConfig, resetAt: number): QuestConfig
	if template.Action ~= "CatchMutation" then
		return template
	end
	local q = table.clone(template)
	q.Target = 3 + math.floor(resetAt / 86400) % 4
	q.Title = string.format("Catch %d %s Monsters", q.Target, Quests.Mutation(resetAt))
	return q
end
return Quests
