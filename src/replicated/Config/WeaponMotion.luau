--!strict
-- Keep the original inventory keys. Angles are in degrees, Draw is a fraction of
-- a full swing, and the camera offsets are (side, height, approach) in studs.
export type Action = "Slice" | "Thrust" | "Chop" | "Crush" | "Cross" | "Sweep" | "Rise" | "Flick" | "Spin"

local function cut(
	lift: number,
	spread: number,
	twist: number,
	contact: number,
	finish: number,
	bank: number,
	draw: number
)
	return { Lift = lift, Spread = spread, Twist = twist, Contact = contact, Finish = finish, Bank = bank, Draw = draw }
end

type Cut = typeof(cut(0, 0, 0, 0, 0, 0, 0))
export type Style = {
	Action: Action,
	Idle: Vector3, -- shoulder pitch, outward shoulder angle, elbow bend
	Train: Cut,
	Hunt: Cut,
	Duration: number,
	Opening: Vector3,
	Impact: Vector3,
	Roll: number,
	Span: number,
	Curve: number,
}

local function scene(
	action: Action,
	idle: Vector3,
	train: Cut,
	hunt: Cut,
	duration: number,
	opening: Vector3,
	impact: Vector3,
	roll: number,
	span: number,
	curve: number
): Style
	return {
		Action = action,
		Idle = idle,
		Train = train,
		Hunt = hunt,
		Duration = duration,
		Opening = opening,
		Impact = impact,
		Roll = roll,
		Span = span,
		Curve = curve,
	}
end

local v = Vector3.new
local styles: { [string]: Style } = {
	-- Dawn Katana
	wooden_katana = scene(
		"Slice",
		v(19, 25, 19),
		cut(117, 47, 36, 89, 45, 32, 0.16),
		cut(147, 58, 49, 81, 23, 41, 0.21),
		0.8,
		v(10, 4, 6),
		v(7, 1.3, 0),
		-5,
		145,
		0.42
	),
	-- Moonfang Dagger
	iron_kunai_blade = scene(
		"Thrust",
		v(6, 18, 51),
		cut(27, 23, 20, 93, 49, 11, 0.12),
		cut(19, 32, 31, 95, 58, 16, 0.14),
		0.64,
		v(-7, 2, 6),
		v(-6, 0.6, -2),
		4,
		48,
		0.24
	),
	-- Gale Rapier
	gale_wind_katana = scene(
		"Thrust",
		v(12, 20, 39),
		cut(58, 21, 28, 93, 62, -9, 0.14),
		cut(47, 22, 48, 88, 61, -18, 0.17),
		0.71,
		v(8, 2, 8),
		v(7, 1, -5),
		-4,
		52,
		0.35
	),
	-- Dusk Claymore
	dusk_mace = scene(
		"Chop",
		v(23, 23, 20),
		cut(136, 18, 24, 82, 46, 64, 0.24),
		cut(154, 16, 37, 78, 25, 76, 0.26),
		0.96,
		v(-8, 8, 5),
		v(-7, 1, -1),
		-3,
		128,
		0.41
	),
	-- Sunfire Axe
	sunstone_cleaver = scene(
		"Chop",
		v(19, 29, 32),
		cut(122, 32, 34, 86, 46, 48, 0.22),
		cut(149, 39, 42, 79, 34, 55, 0.25),
		0.92,
		v(9, 7, -3),
		v(7, 1.5, 4),
		6,
		126,
		0.73
	),
	-- Tidal Cutlass
	coral_fan = scene(
		"Flick",
		v(10, 21, 38),
		cut(67, 57, 22, 94, 103, -14, 0.15),
		cut(52, 69, 37, 89, 122, -23, 0.19),
		0.77,
		v(-8, 1, -6),
		v(-7, 4, 4),
		5,
		146,
		0.7
	),
	-- Frostfang
	frostbite_greatsword = scene(
		"Chop",
		v(27, 22, 24),
		cut(139, 17, 20, 83, 33, 59, 0.23),
		cut(161, 15, 26, 77, 28, 69, 0.28),
		1.03,
		v(7, 10, 6),
		v(9, 1.4, -2),
		4,
		141,
		0.51
	),
	-- Rime Fangs
	twin_fang_blades = scene(
		"Cross",
		v(17, 34, 32),
		cut(110, 62, 19, 90, 58, 31, 0.16),
		cut(132, 73, 29, 84, 46, 41, 0.21),
		0.84,
		v(-10, 5, -5),
		v(-7, 1.5, 4),
		7,
		154,
		1.1
	),
	-- Storm Maul
	stormbreaker_odachi = scene(
		"Crush",
		v(19, 27, 35),
		cut(142, 16, 19, 84, 40, 79, 0.25),
		cut(166, 15, 26, 76, 32, 86, 0.28),
		1.08,
		v(6, 11, 5),
		v(7, 0.9, -1),
		-4,
		104,
		0.85
	),
	-- Rift Reaver
	void_rift_katana = scene(
		"Sweep",
		v(13, 32, 23),
		cut(87, 54, 44, 85, 76, 6, 0.22),
		cut(69, 70, 57, 84, 95, -6, 0.26),
		0.97,
		v(-10, 5, 5),
		v(-7, 8, -5),
		7,
		174,
		1.1
	),
	-- Dragon Cleaver
	dragon_halberd = scene(
		"Sweep",
		v(24, 26, 26),
		cut(115, 47, 34, 86, 57, 22, 0.21),
		cut(137, 53, 51, 81, 44, 35, 0.25),
		0.99,
		v(10, 8, -5),
		v(8, 1.3, 3),
		-7,
		157,
		0.91
	),
	-- Phoenix Flamberge
	crimson_demon_blade = scene(
		"Rise",
		v(10, 29, 21),
		cut(27, 53, 38, 86, 119, -33, 0.22),
		cut(12, 58, 51, 83, 148, -49, 0.24),
		0.94,
		v(-9, 0.7, 5),
		v(-7, 7, -4),
		-7,
		163,
		1.2
	),
	-- Astral Chakram
	astral_chakram = scene(
		"Spin",
		v(18, 43, 38),
		cut(94, 62, 39, 89, 112, -19, 0.18),
		cut(82, 76, 49, 85, 121, -26, 0.22),
		0.88,
		v(7, 3, 7),
		v(5, 8, -6),
		9,
		178,
		1.68
	),
	-- Emerald Seraph
	celestial_rail_blade = scene(
		"Slice",
		v(21, 25, 26),
		cut(106, 46, 38, 89, 57, 12, 0.22),
		cut(128, 61, 49, 84, 36, 24, 0.25),
		0.98,
		v(9, 1, -6),
		v(11, 5, 4),
		6,
		169,
		1.14
	),
	-- Glacial Sovereign
	glacial_sovereign = scene(
		"Chop",
		v(26, 28, 21),
		cut(146, 27, 28, 85, 38, 54, 0.26),
		cut(168, 21, 31, 80, 31, 66, 0.31),
		1.12,
		v(-8, 12, -5),
		v(-9, 1.1, 4),
		-6,
		149,
		1.04
	),
}

local WeaponMotion = {
	TrainHit = 0.52,
	HuntHit = 0.48,
	HuntRelease = 0.66,
}

function WeaponMotion.Get(id: string): Style
	return styles[id] or styles.wooden_katana
end

function WeaponMotion.EquippedId(character: Model): string
	local id = character:GetAttribute("EquippedWeaponId")
	return if typeof(id) == "string" then id else ""
end

return WeaponMotion
