--!strict
-- Colour ramp, cycles per second, plume radius and optional orbit about the head.
-- Orbit coordinates are in grip space, with Z used as the orbit radius.
local function palette(
	tier: number,
	effect: string,
	speed: number,
	radius: number,
	shadow: string,
	lower: string,
	middle: string,
	upper: string,
	hot: string,
	orbit: Vector3?
)
	return {
		Tier = tier,
		Effect = effect,
		Speed = speed,
		Radius = radius,
		Orbit = orbit,
		Shadow = Color3.fromHex(shadow),
		Hot = Color3.fromHex(hot),
		Tints = { Color3.fromHex(lower), Color3.fromHex(middle), Color3.fromHex(upper) },
	}
end
export type WeaponAuraProfile = typeof(palette(0, "", 0, 0, "000000", "000000", "000000", "000000", "000000"))
local profiles: { [string]: WeaponAuraProfile } = {
	wooden_katana = palette(1, "Embers", 0.58, 0.38, "992904", "FF4011", "FF9407", "FFCE38", "FFF8B8"),
	iron_kunai_blade = palette(2, "Steel", 0.74, 0.33, "241450", "5845FF", "6594FF", "84E7FF", "DFFFFF"),
	gale_wind_katana = palette(3, "Gust", 0.86, 0.48, "004868", "06F389", "00FFCE", "21AAFF", "B6FFF9"),
	dusk_mace = palette(
		4,
		"Dusk",
		0.36,
		0.52,
		"220443",
		"5011DC",
		"AD17FE",
		"DE68FF",
		"FFE1FF",
		Vector3.new(0, 1.20, 0.76)
	),
	sunstone_cleaver = palette(5, "Flame", 0.72, 0.59, "950E16", "FF1D02", "FF6102", "FFB807", "FFF3A4"),
	coral_fan = palette(6, "Tide", 0.52, 0.44, "122FA9", "00B3F8", "0AFDD0", "FF5796", "C0FFFC"),
	frostbite_greatsword = palette(7, "Frost", 0.49, 0.57, "071978", "1933DC", "136CFF", "2FE4FF", "B5FAFF"),
	twin_fang_blades = palette(8, "Rime", 0.70, 0.38, "0B1C78", "1549F6", "00A8FF", "39ECFF", "D7FEFF"),
	stormbreaker_odachi = palette(9, "Bolt", 1.24, 0.52, "131278", "2185FF", "FFB009", "FFEA10", "FFFFCF"),
	void_rift_katana = palette(
		10,
		"Void",
		0.57,
		0.56,
		"140329",
		"5F12ED",
		"AC16FF",
		"F626CD",
		"FFBAFF",
		Vector3.new(0, 2.88, 1.04)
	),
	dragon_halberd = palette(11, "Dragon", 0.67, 0.56, "4B0612", "FF1405", "FF3C0D", "FF8A04", "FFE986"),
	crimson_demon_blade = palette(12, "Phoenix", 0.78, 0.65, "330513", "B9001D", "FF031C", "FF2002", "FFCA96"),
	astral_chakram = palette(
		13,
		"Astral",
		0.61,
		0.44,
		"160C6B",
		"622AFF",
		"00AAFF",
		"FFC534",
		"DEFFF6",
		Vector3.new(0, 0.63, 1.70)
	),
	celestial_rail_blade = palette(14, "Seraph", 0.44, 0.54, "035422", "06E068", "08FF33", "6CFF10", "FFFFAD"),
	glacial_sovereign = palette(15, "Blizzard", 0.43, 0.61, "051C96", "0A56FF", "00D0FF", "5FFFFF", "DDFFFF"),
}
local WeaponAuras = {
	Profiles = profiles,
	ChargeResponse = 19,
	ReleaseResponse = 7,
	RemoteAuraDistance = 94,
}
function WeaponAuras.GetForWeaponId(id: string): WeaponAuraProfile
	return profiles[id] or profiles.wooden_katana
end
return WeaponAuras
