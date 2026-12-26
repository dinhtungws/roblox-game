--!strict

-- Global Event Timers (Blizzard), rotating Deals, and Boost Pill constants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))
local BalanceConfig = require(script.Parent:WaitForChild("Balance"))
local BlizzardConfig = require(script.Parent:WaitForChild("Blizzard"))

export type DealConfig = Types.DealConfig

local DealsList: { DealConfig } = {
	{
		Id = "deal_winter_boost",
		Title = "WINTER TRAIN PACK!",
		Subtitle = "10m 2X Range + 10m 2X Cash",
		PriceGems = 75,
		OriginalGems = 150,
		RewardKind = "BoostBundle",
		RewardAmount = 600,
	},
	{
		Id = "deal_holiday_vault",
		Title = "HOLIDAY CASH VAULT!",
		Subtitle = "Instant +5m Plot Earnings (min $5,000)",
		PriceGems = 60,
		OriginalGems = 120,
		RewardKind = "CashBundle",
		RewardAmount = 5000,
	},
}

local DealById: { [string]: DealConfig } = {}
for _, d in DealsList do
	DealById[d.Id] = d
end

local Events = {
	BlizzardCycleSeconds = BlizzardConfig.Schedule.CYCLE,
	BlizzardDurationSeconds = BlizzardConfig.Schedule.DURATION,

	DealRotationSeconds = 600,

	-- Boost pills & x2 Tap (sourced from Balance.luau)
	BoostPillCostBlizzard = 500,
	BoostPillDurationSeconds = 180,
	TapBoostDurationSeconds = BalanceConfig.Training.BOOST_DURATION,
	TapBoostReappearSeconds = BalanceConfig.Training.BOOST_REAPPEAR,

	-- Plot & Hunt constants (sourced from Balance.luau)
	MaxPlotSlots = BalanceConfig.PlotSlots.MAX_SLOTS,
	StartingPlotSlots = BalanceConfig.PlotSlots.STARTING_SLOTS,
	PlotSlotsPerUpgrade = BalanceConfig.PlotSlots.SLOTS_PER_UPGRADE,
	PlotSlotUpgradeCosts = BalanceConfig.SlotUpgradeCosts,
	HuntCooldownSeconds = 2.0,
	MaxOfflineHours = BalanceConfig.Offline.MaxHours,

	Deals = DealsList,
	DealById = DealById,
}

return Events
