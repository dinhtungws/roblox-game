--!strict
-- Secondary performances layered over the distance-driven foot cycle.
-- A gesture has a soft attack/release. The actor seed staggers groups of the same monster.
type Performance = {
	Action: string,
	Period: number,
	Pitch: number,
	Yaw: number,
	Tilt: number,
	Nod: number,
	Swing: number,
	Beat: number,
}
local function act(
	action: string,
	period: number,
	pitch: number,
	yaw: number,
	tilt: number,
	nod: number,
	swing: number,
	beat: number?
): Performance
	return {
		Action = action,
		Period = period,
		Pitch = pitch,
		Yaw = yaw,
		Tilt = tilt,
		Nod = nod,
		Swing = swing,
		Beat = beat or 0,
	}
end

local performances: { [string]: Performance } = {
	chick = act("Peck", 3.1, -0.38, 0.09, 0.06, 0.1, 0.73, 4.55),
	wild_rabbit = act("Sniff", 3.5, 0.12, 0.18, 0.12, 0.08, 0.84, 5.10),
	red_fox = act("Sniff", 4.1, -0.14, 0.3, 0.09, 0.05, 0.95, 5.65),
	meadow_boar = act("Root", 4.7, -0.26, 0.2, 0.05, 0.08, 0.62, 6.20),
	forest_stag = act("Browse", 5.8, -0.21, 0.16, 0.04, 0.04, 0.73, 4.00),
	emerald_drake = act("Survey", 5.1, 0.15, 0.36, 0.08, 0.05, 0.84, 4.55),
	sand_viper = act("Survey", 3.9, 0.06, 0.45, 0.12, 0.03, 0.95, 5.10),
	dune_coyote = act("Howl", 6.1, 0.46, 0.09, 0.05, 0.06, 0.62, 5.65),
	canyon_ram = act("Butt", 4.8, -0.32, 0.08, 0.06, 0.08, 0.73, 6.20),
	obsidian_scorpion = act("Survey", 4.1, 0.08, 0.3, 0.06, 0.04, 0.84, 4.00),
	sunfire_condor = act("Scan", 4.6, 0.07, 0.38, 0.11, 0.03, 0.95, 4.55),
	pharaoh_sphinx = act("Survey", 6.4, 0.12, 0.28, 0.05, 0.04, 0.62, 5.10),
	frost_penguin = act("Survey", 3.8, 0.18, 0.27, 0.16, 0.11, 0.73, 5.65),
	arctic_wolf = act("Howl", 6.6, 0.51, 0.08, 0.04, 0.06, 0.84, 6.20),
	ice_grizzly = act("Sniff", 5.7, 0.17, 0.22, 0.06, 0.08, 0.95, 4.00),
	frost_mammoth = act("Browse", 7.2, -0.17, 0.14, 0.04, 0.04, 0.62, 4.55),
	celestial_kitsune = act("Survey", 5.5, 0.14, 0.38, 0.13, 0.05, 0.73, 5.10),
	crystal_wyrm = act("Display", 6.1, 0.28, 0.17, 0.09, 0.03, 0.84, 5.65),
	robo_pup = act("Scan", 3.2, 0.09, 0.32, 0.16, 0.08, 0.95, 6.20),
	drill_mole = act("Root", 3.6, -0.29, 0.16, 0.07, 0.09, 0.62, 4.00),
	neon_mantis = act("Snap", 4.2, -0.13, 0.16, 0.08, 0.04, 0.73, 4.55),
	mecha_gorilla = act("Drum", 5.7, 0.18, 0.1, 0.05, 0.09, 0.84, 5.10),
	mecha_rex = act("Scan", 5.4, 0.11, 0.27, 0.04, 0.06, 0.95, 5.65),
	overclock_dragon = act("Display", 5.9, 0.2, 0.18, 0.07, 0.04, 0.62, 6.20),
	star_hopper = act("Sniff", 3.3, 0.14, 0.17, 0.12, 0.1, 0.73, 4.00),
	void_panther = act("Survey", 5.7, -0.09, 0.38, 0.05, 0.04, 0.84, 4.55),
	cosmos_stag = act("Display", 6.3, 0.29, 0.16, 0.07, 0.04, 0.95, 5.10),
	crystal_golem = act("Drum", 7, 0.12, 0.09, 0.03, 0.06, 0.62, 5.65),
	cosmic_drake = act("Survey", 5.8, 0.19, 0.31, 0.09, 0.04, 0.73, 6.20),
	nebula_leviathan = act("Display", 7.8, 0.14, 0.18, 0.08, 0.03, 0.84, 4.00),
	blizzard_yeti = act("Drum", 5.1, 0.22, 0.12, 0.08, 0.1, 0.95, 4.55),
	aurora_stag = act("Browse", 6.5, -0.19, 0.17, 0.06, 0.04, 0.62, 5.10),
	coral_crawler = act("Scan", 3.8, -0.06, 0.22, 0.05, 0.04, 0.72),
	drowned_husk = act("Survey", 5.3, -0.12, 0.29, 0.08, 0.05, 0.74),
	abyss_watcher = act("Scan", 3.9, 0.11, 0.31, 0.06, 0.02, 0.55, 5.8),
	tidebreaker = act("Drum", 6.4, 0.06, 0.14, 0.03, 0.03, 0.47),
	leviathan_warden = act("Display", 6.1, 0.13, 0.14, 0.04, 0.03, 0.34),
	abyssal_devourer = act("Snap", 4.7, -0.05, 0.17, 0.06, 0.03, 0.72),
	magma_spawn = act("Snap", 3.3, -0.11, 0.23, 0.07, 0.07, 0.91),
	furnace_maw = act("Butt", 4.1, -0.18, 0.08, 0.03, 0.05, 0.53),
	chain_reaper = act("Survey", 5.7, -0.09, 0.33, 0.06, 0.05, 0.48),
	molten_juggernaut = act("Scan", 6.7, 0.06, 0.23, 0.02, 0.03, 0.36),
	bell_tyrant = act("Drum", 7.1, 0.13, 0.12, 0.05, 0.03, 0.34),
	ragnarok_inferno = act("Display", 6.3, 0.19, 0.15, 0.04, 0.04, 0.35),
	spore_imp = act("Snap", 3.7, 0.13, 0.19, 0.15, 0.08, 0.93),
	root_stalker = act("Survey", 4.4, -0.18, 0.36, 0.13, 0.07, 0.81),
	bloom_maw = act("Snap", 3.9, -0.14, 0.27, 0.14, 0.06, 0.83),
	fungal_abomination = act("Drum", 6.4, 0.1, 0.12, 0.07, 0.05, 0.54),
	moonlit_reaper = act("Survey", 6.2, 0.07, 0.32, 0.04, 0.03, 0.28),
	the_hollow_sovereign = act("Display", 7.3, 0.18, 0.18, 0.03, 0.03, 0.57),
	paper_fiend = act("Display", 3.4, 0.11, 0.27, 0.14, 0.08, 0.84, 7.3),
	masked_ronin = act("Scan", 5.5, -0.06, 0.29, 0.04, 0.04, 0.39),
	wind_puppeteer = act("Scan", 3.6, -0.07, 0.32, 0.18, 0.06, 0.12, 3.5),
	crimson_oni = act("Drum", 5.8, 0.16, 0.13, 0.04, 0.07, 0.42),
	tempest_shogun = act("Survey", 5.9, 0.08, 0.2, 0.03, 0.04, 0.28),
	celestial_calamity = act("Display", 6.8, 0.18, 0.16, 0.06, 0.03, 0.5, 3.7),
	voidling = act("Snap", 3.6, -0.19, 0.24, 0.08, 0.08, 0.94),
	obsidian_sentinel = act("Scan", 5.2, 0.04, 0.31, 0.02, 0.03, 0.36),
	eye_of_judgment = act("Scan", 4.6, 0.08, 0.3, 0.06, 0.02, 0.42, 4.65),
	abyss_executioner = act("Survey", 6.3, -0.12, 0.22, 0.04, 0.04, 0.36),
	fallen_seraph = act("Display", 6.6, 0.17, 0.19, 0.03, 0.03, 0.38, 4.1),
	the_eclipse_monarch = act("Display", 7.6, 0.14, 0.12, 0.03, 0.02, 0.27),
}
local Motion = { Performances = performances }

-- Radius in studs, phase in radians. A linear stance follows the moving
-- hip. Cubic recovery matches the stance velocity at toe-off and contact.
function Motion.step(phase: number, stride: number, radius: number, move: number, clearance: number): (number, number)
	local u = (phase / math.pi + 0.5) % 2
	local sweep = 2 * u - 1
	local lift = 0
	if u > 1 then
		local t = u - 1
		sweep -= 4 * t * t * (3 - 2 * t)
		lift = 16 * (t * (1 - t)) ^ 2
	end
	local reach = math.min(0.57, stride / (4 * radius))
	return -math.asin(sweep * reach * move), lift * radius * clearance * move
end

-- A quicker power stroke, then a folded return. Sweep follows elevation
-- with a quarter-cycle delay so the tip traces an ellipse.
function Motion.wing(beat: number, effort: number, depth: number): (number, number, number)
	local wave = math.sin(beat)
	local follow = math.cos(beat)
	local lift = wave * (1 + 0.36 * follow) * effort
	local fold = (1 - follow) * 0.5 * effort
	return 0.15 * follow * effort, 0.34 * fold, lift * (0.88 + 0.13 * math.min(depth - 1, 2))
end

function Motion.gesture(p: Performance, time: number, move: number): (number, number, number, number)
	local cycle = time / p.Period
	local u = math.min(1, cycle % 1 * 2.55)
	if u >= 1 or move >= 1 then
		return 0, 0, 0, 0
	end
	-- Settle into the pose, hold briefly, then ease out more slowly.
	local ramp = math.min(u / 0.32, (1 - u) / 0.46, 1)
	local weight = ramp * ramp * (3 - 2 * ramp) * (1 - move)
	local direction = if math.floor(cycle) % 2 == 0 then 1 else -1
	local pitch, yaw = p.Pitch, p.Yaw
	local action = p.Action
	if action == "Peck" then
		pitch *= math.sin(u * math.pi * 3) ^ 4
	elseif action == "Survey" then
		yaw *= math.cos(u * math.pi * 1.4 - 0.72)
		pitch += 0.09 * math.sin(u * math.pi * 2)
	elseif action == "Root" then
		yaw *= math.sin(u * math.pi * 2)
	elseif action == "Sniff" or action == "Howl" then
		pitch += math.sin(10 * math.pi * u) * (if action == "Sniff" then 0.12 else 0.04)
	elseif action == "Scan" then
		yaw *= math.tanh(6 * math.sin(u * math.pi * 2))
	elseif action == "Butt" then
		pitch *= math.cos((u - 0.6) * math.pi * 2)
	end
	return pitch * weight, yaw * weight * direction, p.Tilt * weight * direction, weight
end

function Motion.detail(
	name: string,
	side: number,
	time: number,
	phase: number,
	move: number,
	gesture: number,
	scale: number
): CFrame
	local wave = math.sin(phase) * move
	local tier = tonumber(name:match("^Orbit(%d)$") or "")
	if tier then
		return CFrame.Angles(time * (2 + tier * 0.71) + tier * 2 + phase * 0.4, 0, 0)
	elseif name:match("^Rotor") then
		return CFrame.Angles(0, time * 18 + phase, 0)
	elseif name:match("^Tendril") then
		local delay = tonumber(name:sub(8, 8)) or 0
		return CFrame.Angles(
			0.24 * math.cos(time * 3 + delay) + move * 0.32,
			0,
			side * 0.28 * math.sin(time * 2.4 + delay)
		)
	elseif name:match("^Satellite") then
		return CFrame.new(0, scale * 0.52 * math.sin(time * 2.7 + side), 0) * CFrame.Angles(0, time * 1.4, 0)
	elseif name == "Pulse" then
		return CFrame.Angles(0, 0, time * 0.82 + gesture * math.pi)
	elseif name == "Neck" then
		return CFrame.Angles(0.06 * wave, 0.08 * wave, 0.045 * math.sin(time * 2))
	elseif name == "Chuck" then
		return CFrame.Angles(0, 0, time * 2.3 + phase * 1.8)
	elseif name == "Tongue" then
		return CFrame.new(0, 0, 0.19 * math.sin(time * 24) * gesture * scale)
	elseif name == "Star" then
		return CFrame.new(0, 0.15 * math.sin(time * 2.5) * scale, 0) * CFrame.Angles(0, 0, time * 0.65)
	elseif name == "Sprout" then
		return CFrame.Angles(0.32 * wave, 0, 0.11 * math.sin(time * 4))
	elseif name == "Pennant" then
		return CFrame.Angles(-0.23 * move + 0.12 * wave, 0.17 * math.sin(time * 5), 0)
	elseif name == "Knot" then
		return CFrame.Angles(0.17 * move + 0.09 * wave, 0, 0.26 * wave + 0.06 * math.sin(time * 3))
	elseif string.sub(name, 1, 5) == "Fluke" then
		return CFrame.Angles(0.26 * math.sin(time * 2 + phase - 1.7), 0, 0)
	elseif string.sub(name, 1, 5) == "Inner" then
		return CFrame.Angles(0, side * (0.15 + 0.24 * math.sin(time * 12) * gesture), 0)
	end
	-- Folding scythes
	return CFrame.Angles(0.18 * wave - 0.74 * gesture, 0, side * 0.12 * gesture)
end
return Motion
