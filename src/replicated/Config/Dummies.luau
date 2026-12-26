--!strict

-- Appearance progression for the fifteen training stations' tiers.
-- Animation speed scales directly with AnimSpeedMult; server validates hit cadence against it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))
local BalanceConfig = require(script.Parent:WaitForChild("Balance"))

export type DummyTierConfig = Types.DummyTierConfig

local List: { DummyTierConfig } = {
	{
		Tier = 1,
		Name = "CARDBOARD DUMMY",
		Price = 0,
		RangePerHit = 4,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("AE794A"),
		PedestalColor = Color3.fromHex("D9AA6F"),
		GlowColor = Color3.fromHex("FFF25B"),
	},
	{
		Tier = 2,
		Name = "WOOD DUMMY",
		Price = 300,
		RangePerHit = 16,
		AnimSpeedMult = 1.12,
		BaseColor = Color3.fromHex("80452A"),
		PedestalColor = Color3.fromHex("BA793F"),
		GlowColor = Color3.fromHex("FFCC18"),
	},
	{
		Tier = 3,
		Name = "STEEL DUMMY",
		Price = 2200,
		RangePerHit = 65,
		AnimSpeedMult = 1.25,
		BaseColor = Color3.fromHex("737E94"),
		PedestalColor = Color3.fromHex("BDC9DB"),
		GlowColor = Color3.fromHex("8DFFFF"),
	},
	{
		Tier = 4,
		Name = "TITANIUM DUMMY",
		Price = 16000,
		RangePerHit = 260,
		AnimSpeedMult = 1.40,
		BaseColor = Color3.fromHex("475773"),
		PedestalColor = Color3.fromHex("A8C2E3"),
		GlowColor = Color3.fromHex("42FFE6"),
	},
	{
		Tier = 5,
		Name = "GOLD DUMMY",
		Price = 120000,
		RangePerHit = 1100,
		AnimSpeedMult = 1.56,
		BaseColor = Color3.fromHex("C27B18"),
		PedestalColor = Color3.fromHex("FFCE45"),
		GlowColor = Color3.fromHex("FFFF90"),
	},
	{
		Tier = 6,
		Name = "DIAMOND DUMMY",
		Price = 1100000,
		RangePerHit = 4800,
		AnimSpeedMult = 1.74,
		BaseColor = Color3.fromHex("42C1EF"),
		PedestalColor = Color3.fromHex("B8EEFF"),
		GlowColor = Color3.fromHex("55FFFF"),
	},
	{
		Tier = 7,
		Name = "COSMIC DUMMY",
		Price = 14000000,
		RangePerHit = 21000,
		AnimSpeedMult = 1.92,
		BaseColor = Color3.fromHex("30115E"),
		PedestalColor = Color3.fromHex("CA21FF"),
		GlowColor = Color3.fromHex("FF68FF"),
	},
	{
		Tier = 8,
		Name = "MAGMA DUMMY",
		Price = 220000000,
		RangePerHit = 95000,
		AnimSpeedMult = 2.15,
		BaseColor = Color3.fromHex("FFAC16"),
		PedestalColor = Color3.fromHex("FF5414"),
		GlowColor = Color3.fromHex("FF270B"),
	},
	{
		Tier = 9,
		Name = "INFINITY DUMMY",
		Price = 4500000000,
		RangePerHit = 450000,
		AnimSpeedMult = 2.40,
		BaseColor = Color3.fromHex("121323"),
		PedestalColor = Color3.fromHex("FFFEDC"),
		GlowColor = Color3.fromHex("FFFFFF"),
	},
	{
		Tier = 10,
		Name = "CORAL GUARDIAN DUMMY",
		Price = 800000000000000,
		RangePerHit = 5200,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("1D7F8C"),
		PedestalColor = Color3.fromHex("F2E2B8"),
		GlowColor = Color3.fromHex("42EFD9"),
	},
	{
		Tier = 11,
		Name = "EMBERFORGE DUMMY",
		Price = 35000000000000000,
		RangePerHit = 10500,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("3A343E"),
		PedestalColor = Color3.fromHex("D96426"),
		GlowColor = Color3.fromHex("FF9429"),
	},
	{
		Tier = 12,
		Name = "MOONCAP SENTINEL DUMMY",
		Price = 700000000000000000,
		RangePerHit = 21000,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("5E4585"),
		PedestalColor = Color3.fromHex("B89EE8"),
		GlowColor = Color3.fromHex("70FFDC"),
	},
	{
		Tier = 13,
		Name = "TEMPEST SHOGUN DUMMY",
		Price = 18000000000000000000,
		RangePerHit = 42000,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("9E2620"),
		PedestalColor = Color3.fromHex("F5C954"),
		GlowColor = Color3.fromHex("FF5940"),
	},
	{
		Tier = 14,
		Name = "ECLIPSE MONARCH DUMMY",
		Price = 180000000000000000000,
		RangePerHit = 82000,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("2B243D"),
		PedestalColor = Color3.fromHex("F6C05B"),
		GlowColor = Color3.fromHex("FFCC4D"),
	},
	{
		Tier = 15,
		Name = "CELESTIAL SOVEREIGN DUMMY",
		Price = 1200000000000000000000,
		RangePerHit = 150000,
		AnimSpeedMult = 1.0,
		BaseColor = Color3.fromHex("151936"),
		PedestalColor = Color3.fromHex("7DF9FF"),
		GlowColor = Color3.fromHex("FFF2A6"),
	},
}

for _, cfg in List do
	cfg.Price = BalanceConfig.GetDummyCost(cfg.Tier)
	cfg.RangePerHit = BalanceConfig.GetDummyRangePerHit(cfg.Tier)
	cfg.AnimSpeedMult = 1.0
end

local Dummies = {
	List = List,
	BaseSlashPeriod = BalanceConfig.Training.SLASH_INTERVAL, -- 1 slash per second (from Balance.luau)
}

function Dummies.Get(tier: number): DummyTierConfig
	local idx = math.clamp(math.floor(tier), 1, #List)
	return List[idx]
end

function Dummies.GetNext(tier: number): DummyTierConfig?
	return List[math.floor(tier) + 1]
end

return Dummies
