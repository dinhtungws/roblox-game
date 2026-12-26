--!strict

-- Fourteen shop weapons and one Blizzard reward. Persistent IDs also key the
-- geometry, WeaponAudio, WeaponMotion and WeaponAuras registries.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))
local BalanceConfig = require(script.Parent:WaitForChild("Balance"))

export type WeaponConfig = Types.WeaponConfig
export type WeaponVfxConfig = Types.WeaponVfxConfig
export type WeaponVfxEffectId = Types.WeaponVfxEffectId

type VfxSpecInput = {
	EffectId: WeaponVfxEffectId,
	Tagline: string,
	Color3Accent: Color3?,
	TrailLifetime: number,
	TrailStyle: Types.WeaponTrailStyleId,
	VignettePulse: boolean?,
	KillBurstStyle: Types.WeaponKillBurstId?,
}

local function buildWeaponVfx(
	order: number,
	powerTier: number,
	c1: Color3,
	c2: Color3,
	idleStyle: Types.VfxIdleStyleId,
	spec: VfxSpecInput
): WeaponVfxConfig
	local t01 = (order - 1) / BalanceConfig.Weapons.Count
	local sparkCount = math.round(12 + 18 * t01)
	local hitStop = tonumber(string.format("%.3f", 0.052 + t01 * 0.045)) or 0.08 -- 0.052s -> 0.097s
	local arcScale = tonumber(string.format("%.2f", 0.89 + (powerTier - 1) * 0.104 + t01 * 0.27)) or 1.0
	local auraRate = if idleStyle == "None" then 0 else math.floor(18 + powerTier * 3.2 + t01 * 8)

	return {
		EffectId = spec.EffectId,
		Tagline = spec.Tagline,
		Color = c1,
		Color2 = c2,
		Color3Accent = spec.Color3Accent,
		Trail = {
			Lifetime = spec.TrailLifetime,
			WidthBase = 0.76 + powerTier * 0.068 + t01 * 0.1,
			MinLength = 0.05,
			Style = spec.TrailStyle,
		},
		Arc = {
			Scale = arcScale,
			FadeDuration = 0.155 + t01 * 0.08,
			SegmentCount = 6 + powerTier,
			GlowBrightness = 1.25 + powerTier * 0.65,
			SweepDeg = 38 + powerTier * 4,
		},
		Impact = {
			SparkCount = sparkCount,
			ShockwaveScale = 0.83 + powerTier * 0.11 + t01 * 0.30,
			ShockwaveDuration = 0.20 + t01 * 0.09,
			HitStop = hitStop,
			ShakeAmp = 0.18 + powerTier * 0.13 + t01 * 0.22,
			ShakeDuration = 0.12 + powerTier * 0.022,
			VignettePulse = spec.VignettePulse == true,
			KillBurstStyle = spec.KillBurstStyle or "Standard",
		},
		Aura = {
			Enabled = idleStyle ~= "None",
			Style = idleStyle,
			Rate = auraRate,
			LightBrightness = 0.20 + powerTier * 0.34 + t01 * 0.36,
			LightRange = 4.5 + powerTier * 1.65 + t01 * 2.2,
			ParticleSize = 0.22 + powerTier * 0.055,
		},
	}
end

type Art = VfxSpecInput & {
	Rarity: Types.RarityId,
	Power: number,
	Key: Types.SlashColorKey,
	Shape: Types.VfxShapeId,
	Idle: Types.VfxIdleStyleId,
	Color: Color3,
	Accent: Color3,
	Description: string,
}

local rgb = Color3.fromHex
local art: { [string]: Art } = {
	wooden_katana = {
		Rarity = "Common",
		Power = 1,
		Key = "Gold",
		Shape = "Crescent",
		Idle = "Embers",
		Color = rgb("FF9B18"),
		Accent = rgb("FFF5BF"),
		Color3Accent = rgb("FF6A22"),
		EffectId = "WoodenDust",
		TrailLifetime = 0.24,
		TrailStyle = "Clean",
		Tagline = "Dawn • Falling Sparks",
		Description = "A gold edge scatters motes of light with every draw.",
	},
	iron_kunai_blade = {
		Rarity = "Uncommon",
		Power = 2,
		Key = "White",
		Shape = "Crescent",
		Idle = "ElectricSparks",
		Color = rgb("98BEFF"),
		Accent = rgb("F5FCFF"),
		Color3Accent = rgb("7092F8"),
		EffectId = "IronSparks",
		TrailLifetime = 0.19,
		TrailStyle = "Metallic",
		Tagline = "Lunar Flash",
		Description = "A quick stab leaves a sliver of moonlight and silver sparks.",
	},
	gale_wind_katana = {
		Rarity = "Rare",
		Power = 3,
		Key = "Cyan",
		Shape = "Wind",
		Idle = "WindSwirls",
		Color = rgb("1CEEC7"),
		Accent = rgb("C6FAFF"),
		Color3Accent = rgb("0A99FF"),
		EffectId = "GaleWind",
		TrailLifetime = 0.4,
		TrailStyle = "Airy",
		Tagline = "Cyclone Thrust",
		Description = "Twin streams of wind spiral around the point of this rapier.",
	},
	dusk_mace = {
		Rarity = "Rare",
		Power = 3,
		Key = "Void",
		Shape = "Void",
		Idle = "VoidSmoke",
		Color = rgb("B143FF"),
		Accent = rgb("EAD6FF"),
		Color3Accent = rgb("F399FF"),
		EffectId = "DuskPulse",
		TrailLifetime = 0.29,
		TrailStyle = "Metallic",
		Tagline = "Amethyst Pulse",
		Description = "A split silver blade releases a violet pulse on impact.",
	},
	sunstone_cleaver = {
		Rarity = "Rare",
		Power = 3,
		Key = "Fire",
		Shape = "Fire",
		Idle = "Embers",
		Color = rgb("FF5D0F"),
		Accent = rgb("FFE054"),
		Color3Accent = rgb("FF3810"),
		EffectId = "SunfireFlame",
		TrailLifetime = 0.33,
		TrailStyle = "Heat",
		Tagline = "Solar Cleave",
		Description = "The axe sweeps a fan of embers across the ground.",
	},
	coral_fan = {
		Rarity = "Epic",
		Power = 4,
		Key = "Cyan",
		Shape = "Wind",
		Idle = "WindSwirls",
		Color = rgb("12FBDC"),
		Accent = rgb("FF90BD"),
		Color3Accent = rgb("B8FFFC"),
		EffectId = "TidalBloom",
		TrailLifetime = 0.36,
		TrailStyle = "FrostRibbon",
		Tagline = "Coral Bloom",
		Description = "A flick of the wrist sends out a wave of seafoam and pink spray.",
	},
	frostbite_greatsword = {
		Rarity = "Epic",
		Power = 4,
		Key = "Cyan",
		Shape = "Ice",
		Idle = "IceCrystals",
		Color = rgb("3EC7FF"),
		Accent = rgb("EEFCFF"),
		Color3Accent = rgb("9FAFFF"),
		EffectId = "FrostShard",
		TrailLifetime = 0.32,
		TrailStyle = "Ice",
		Tagline = "Glacier Fracture",
		Description = "This greatsword splinters the air into shards of ice.",
	},
	twin_fang_blades = {
		Rarity = "Epic",
		Power = 4,
		Key = "Cyan",
		Shape = "Ice",
		Idle = "IceCrystals",
		Color = rgb("1F88FF"),
		Accent = rgb("9CEFFF"),
		Color3Accent = rgb("C8FFFF"),
		EffectId = "RimeCross",
		TrailLifetime = 0.31,
		TrailStyle = "Ice",
		Tagline = "Rime Crosscut",
		Description = "Twin ice knives cross in a spray of blue ice.",
	},
	stormbreaker_odachi = {
		Rarity = "Legendary",
		Power = 5,
		Key = "Gold",
		Shape = "Lightning",
		Idle = "ElectricSparks",
		Color = rgb("FFE524"),
		Accent = rgb("FFFECC"),
		Color3Accent = rgb("52C7FF"),
		EffectId = "VoltageBolt",
		TrailLifetime = 0.27,
		TrailStyle = "Lightning",
		KillBurstStyle = "VoltFlash",
		Tagline = "Thunderclap",
		Description = "A heavy overhead blow grounds the lightning in the hammerhead.",
	},
	void_rift_katana = {
		Rarity = "Legendary",
		Power = 5,
		Key = "Void",
		Shape = "Void",
		Idle = "VoidSmoke",
		Color = rgb("7014BE"),
		Accent = rgb("FF58DC"),
		Color3Accent = rgb("A144FF"),
		EffectId = "VoidTear",
		TrailLifetime = 0.41,
		TrailStyle = "Void",
		VignettePulse = true,
		KillBurstStyle = "VoidImplosion",
		Tagline = "Rift • Implosion",
		Description = "A forked blade tears a pink seam through violet smoke.",
	},
	dragon_halberd = {
		Rarity = "Legendary",
		Power = 5,
		Key = "Fire",
		Shape = "Fire",
		Idle = "Embers",
		Color = rgb("FF361D"),
		Accent = rgb("FFD46D"),
		Color3Accent = rgb("FF6945"),
		EffectId = "DragonFlare",
		TrailLifetime = 0.39,
		TrailStyle = "Metallic",
		KillBurstStyle = "PhoenixFlame",
		Tagline = "Dragon Flare",
		Description = "A scarlet flare runs along the serrated spine of the cleaver.",
	},
	crimson_demon_blade = {
		Rarity = "Mythic",
		Power = 6,
		Key = "Fire",
		Shape = "Fire",
		Idle = "PhoenixFeathers",
		Color = rgb("FF0A24"),
		Accent = rgb("FF8559"),
		Color3Accent = rgb("9D0033"),
		EffectId = "PhoenixFeather",
		TrailLifetime = 0.38,
		TrailStyle = "Phoenix",
		KillBurstStyle = "PhoenixFlame",
		Tagline = "Phoenix Feathers",
		Description = "A wave of black steel sheds burning feathers that burst into flame.",
	},
	astral_chakram = {
		Rarity = "Mythic",
		Power = 6,
		Key = "Cyan",
		Shape = "Wind",
		Idle = "ElectricSparks",
		Color = rgb("5741FF"),
		Accent = rgb("4AF9FF"),
		Color3Accent = rgb("FFCF67"),
		EffectId = "AstralOrbit",
		TrailLifetime = 0.43,
		TrailStyle = "FrostRibbon",
		KillBurstStyle = "VoltFlash",
		Tagline = "Stellar Orbit",
		Description = "A spinning ring blade pulls blue stars into a golden orbit.",
	},
	celestial_rail_blade = {
		Rarity = "Secret",
		Power = 7,
		Key = "Gold",
		Shape = "Crescent",
		Idle = "SunGlints",
		Color = rgb("0BFF73"),
		Accent = rgb("FFCD42"),
		Color3Accent = rgb("DCFF8A"),
		EffectId = "SeraphLight",
		TrailLifetime = 0.45,
		TrailStyle = "Clean",
		KillBurstStyle = "SeraphNova",
		Tagline = "Seraph Nova",
		Description = "Golden wings release three waves of emerald light.",
	},
	glacial_sovereign = {
		Rarity = "Mythic",
		Power = 6,
		Key = "Cyan",
		Shape = "Ice",
		Idle = "IceCrystals",
		Color = rgb("33DAFF"),
		Accent = rgb("DCFAFF"),
		Color3Accent = rgb("FFFFFF"),
		EffectId = "Glacier",
		TrailLifetime = 0.44,
		TrailStyle = "FrostRibbon",
		VignettePulse = true,
		KillBurstStyle = "IceShatter",
		Tagline = "Crown of Winter",
		Description = "Floating ice blades call down a crown of falling ice.",
	},
}

local List: { WeaponConfig } = {}
local ById: { [string]: WeaponConfig } = {}
local function register(item: typeof(BalanceConfig.Weapons.Blizzard), order: number): WeaponConfig
	local spec = art[item.Id]
	local sw: WeaponConfig = {
		Id = item.Id,
		Order = order,
		Name = item.Name,
		Rarity = spec.Rarity,
		Price = item.Cost,
		Currency = "Cash",
		RequiredRange = item.Range,
		Lucky = item.Lucky,
		DiceRank = item.DiceRank,
		SlashColorKey = spec.Key,
		SlashColor = spec.Color,
		SlashAccent = spec.Accent,
		VfxShape = spec.Shape,
		VfxIdleStyle = spec.Idle,
		VfxPowerTier = spec.Power,
		Vfx = buildWeaponVfx(order, spec.Power, spec.Color, spec.Accent, spec.Idle, spec),
		BladeColor = spec.Color,
		AccentColor = spec.Accent,
		GlowColor = spec.Color3Accent or spec.Accent,
		HandleColor = spec.Color:Lerp(Color3.new(0, 0, 0), 0.8),
		IconKey = item.Id,
		VoxelStyleId = item.Id,
		Description = spec.Description,
	}
	ById[item.Id] = sw
	return sw
end
for order, item in BalanceConfig.Weapons.Shop do
	table.insert(List, register(item, order))
end
-- Only entries in List may be purchased for cash. The event reward can still be equipped.
local blizzardReward = register(BalanceConfig.Weapons.Blizzard, #List + 1)

local Weapons = {
	DefaultWeaponId = List[1].Id,
	BlizzardReward = blizzardReward,
	List = List,
	ById = ById,
}

function Weapons.Get(id: string): WeaponConfig?
	return ById[id]
end

function Weapons.GetOrDefault(id: string): WeaponConfig
	return ById[id] or ById[Weapons.DefaultWeaponId]
end

return Weapons
