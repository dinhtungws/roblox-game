--!strict
-- The in-game score uses sounds shipped with Roblox. An approved upload can
-- replace a strike by its file stem from assets/audio/weapons.
local recordings: { [string]: string } = {}
local air = "action_falling.ogg"
local chime = "volume_slider.ogg"
local crack = "action_jump_land.mp3"
local rumble = "impact_explosion_03.mp3"
local spray = "impact_water.mp3"
local snap = "action_jump.mp3"

-- Even out the level of the source transients before the mix and player volume.
local trim = { [air] = 5.5, [crack] = 2, [snap] = 2.6, [rumble] = 0.36, [spray] = 0.65, [chime] = 0.74 }
local function note(sample: string, start: number, finish: number, gain: number, duration: number, delay: number)
	return {
		Asset = "rbxasset://sounds/" .. sample,
		Start = start,
		Finish = finish,
		Gain = gain * trim[sample],
		Duration = duration,
		Delay = delay,
	}
end

type Note = typeof(note("", 0, 0, 0, 0, 0))
-- Sweep into the strike during the weapon's draw. Start time follows its
-- animation, so these layer cleanly with either the score or an uploaded hit.
local draws: { [string]: Note } = {
	wooden_katana = note(air, 3.2, 0.81, 0.56, 0.17, 0),
	iron_kunai_blade = note(snap, 3.1, 1.32, 0.39, 0.095, 0),
	gale_wind_katana = note(air, 1.42, 3.74, 0.56, 0.15, 0),
	dusk_mace = note(chime, 0.42, 1.06, 0.25, 0.24, 0),
	sunstone_cleaver = note(air, 2.15, 0.5, 0.56, 0.235, 0),
	coral_fan = note(air, 1.61, 3.1, 0.56, 0.156, 0),
	frostbite_greatsword = note(chime, 0.77, 1.93, 0.25, 0.26, 0),
	twin_fang_blades = note(air, 2.56, 3.32, 0.56, 0.153, 0),
	stormbreaker_odachi = note(rumble, 0.62, 2.09, 0.33, 0.28, 0),
	void_rift_katana = note(chime, 0.32, 0.69, 0.25, 0.23, 0),
	dragon_halberd = note(rumble, 1.02, 0.46, 0.33, 0.23, 0),
	crimson_demon_blade = note(air, 0.72, 3.48, 0.56, 0.217, 0),
	astral_chakram = note(air, 0.94, 2.93, 0.56, 0.193, 0),
	celestial_rail_blade = note(chime, 1.01, 2.03, 0.25, 0.24, 0),
	glacial_sovereign = note(spray, 2.56, 0.64, 0.27, 0.323, 0),
}

-- Body, edge transient, metallic ring, then the elemental tail.
local scores: { [string]: { Note } } = {
	wooden_katana = {
		note(crack, 1.400, 0.574, 0.78, 0.220, 0.000),
		note(air, 1.652, 0.700, 0.53, 0.135, 0.000),
		note(chime, 1.480, 1.391, 0.41, 0.262, 0.012),
		note(chime, 2.210, 1.370, 0.34, 0.194, 0.042),
	},
	iron_kunai_blade = {
		note(crack, 2.510, 1.029, 0.78, 0.130, 0.000),
		note(air, 2.962, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.620, 2.463, 0.41, 0.155, 0.012),
		note(air, 3.700, 2.294, 0.34, 0.114, 0.017),
	},
	gale_wind_katana = {
		note(air, 3.220, 1.320, 0.78, 0.210, 0.000),
		note(crack, 3.800, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.060, 1.936, 0.41, 0.250, 0.012),
		note(spray, 3.510, 2.176, 0.34, 0.185, 0.056),
	},
	dusk_mace = {
		note(rumble, 1.390, 0.570, 0.78, 0.340, 0.000),
		note(crack, 1.640, 0.700, 0.53, 0.135, 0.000),
		note(chime, 0.680, 0.639, 0.41, 0.405, 0.012),
		note(chime, 1.020, 0.632, 0.34, 0.299, 0.083),
		note(chime, 0.510, 0.483, 0.27, 0.340, 0.151),
	},
	sunstone_cleaver = {
		note(rumble, 2.130, 0.873, 0.78, 0.190, 0.000),
		note(crack, 2.513, 0.700, 0.53, 0.135, 0.000),
		note(chime, 0.880, 0.827, 0.41, 0.226, 0.012),
		note(snap, 2.420, 1.500, 0.34, 0.167, 0.035),
	},
	coral_fan = {
		note(spray, 2.760, 1.132, 0.78, 0.230, 0.000),
		note(crack, 3.257, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.320, 2.181, 0.41, 0.274, 0.012),
		note(spray, 1.580, 0.980, 0.34, 0.202, 0.087),
	},
	frostbite_greatsword = {
		note(spray, 2.480, 1.017, 0.78, 0.290, 0.000),
		note(crack, 2.926, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.810, 2.641, 0.41, 0.345, 0.012),
		note(crack, 1.660, 1.029, 0.34, 0.255, 0.066),
		note(chime, 2.107, 1.995, 0.27, 0.290, 0.134),
	},
	twin_fang_blades = {
		note(crack, 2.680, 1.099, 0.78, 0.174, 0.000),
		note(air, 3.162, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.480, 2.331, 0.41, 0.207, 0.012),
		note(crack, 2.040, 1.265, 0.62, 0.153, 0.073),
		note(chime, 1.860, 1.761, 0.27, 0.174, 0.077),
	},
	stormbreaker_odachi = {
		note(rumble, 1.180, 0.484, 0.78, 0.350, 0.000),
		note(crack, 1.392, 0.700, 0.53, 0.135, 0.000),
		note(chime, 0.510, 0.479, 0.41, 0.416, 0.012),
		note(crack, 3.150, 1.953, 0.34, 0.308, 0.034),
		note(chime, 0.383, 0.362, 0.27, 0.350, 0.102),
	},
	void_rift_katana = {
		note(air, 0.810, 0.332, 0.78, 0.440, 0.000),
		note(crack, 0.956, 0.700, 0.53, 0.135, 0.000),
		note(chime, 0.460, 0.432, 0.41, 0.524, 0.012),
		note(rumble, 0.980, 0.608, 0.34, 0.387, 0.085),
		note(chime, 0.345, 0.327, 0.27, 0.440, 0.153),
	},
	dragon_halberd = {
		note(crack, 1.100, 0.451, 0.78, 0.280, 0.000),
		note(air, 1.298, 0.700, 0.53, 0.135, 0.000),
		note(chime, 0.720, 0.677, 0.41, 0.333, 0.012),
		note(rumble, 2.230, 1.383, 0.34, 0.246, 0.058),
	},
	crimson_demon_blade = {
		note(rumble, 2.460, 1.009, 0.78, 0.210, 0.000),
		note(crack, 2.903, 0.700, 0.53, 0.135, 0.000),
		note(chime, 1.130, 1.062, 0.41, 0.250, 0.012),
		note(air, 3.630, 2.251, 0.34, 0.185, 0.043),
	},
	astral_chakram = {
		note(air, 3.140, 1.287, 0.78, 0.260, 0.000),
		note(crack, 3.705, 0.700, 0.53, 0.135, 0.000),
		note(chime, 1.760, 1.654, 0.41, 0.309, 0.012),
		note(chime, 2.640, 1.637, 0.34, 0.229, 0.120),
		note(chime, 1.320, 1.250, 0.27, 0.260, 0.188),
	},
	celestial_rail_blade = {
		note(air, 2.690, 1.103, 0.78, 0.320, 0.000),
		note(crack, 3.174, 0.700, 0.53, 0.135, 0.000),
		note(chime, 1.490, 1.401, 0.41, 0.381, 0.012),
		note(chime, 2.230, 1.383, 0.34, 0.282, 0.072),
		note(chime, 1.117, 1.058, 0.27, 0.320, 0.140),
	},
	glacial_sovereign = {
		note(crack, 1.610, 0.660, 0.78, 0.380, 0.000),
		note(air, 1.900, 0.700, 0.53, 0.135, 0.000),
		note(chime, 2.280, 2.143, 0.41, 0.452, 0.012),
		note(spray, 1.130, 0.701, 0.34, 0.334, 0.091),
		note(chime, 1.710, 1.619, 0.27, 0.380, 0.159),
	},
}

return { Recordings = recordings, Scores = scores, Draws = draws }
