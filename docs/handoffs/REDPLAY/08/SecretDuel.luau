--!strict
-- Loi An / offline preview. Pose curves are sampled with a separate action clock.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MonsterRig = require(game.ReplicatedStorage.Shared.Voxels.MonsterRig)
local SecretCinematic = require(script.Parent.StormStage)

local Duel = {}

local DURATION = 10.0
local FRAME_30 = 1 / 30
local keys = {
	{ 0, 0 },
	{ 34, 0.52 },
	{ 47, 0.68 },
	{ 54, 0.85 },
	{ 57, 0.96 },
	{ 77, 1.24 },
	{ 84, 1.45 },
	{ 87, 1.57 },
	{ 124, 2.15 },
	{ 148, 2.65 },
	{ 165, 3.12 },
	{ 180, 3.55 },
	{ 183, 3.67 },
	{ 207, 3.98 },
	{ 213, 4.2 },
	{ 216, 4.31 },
	{ 257, 4.62 },
	{ 270, 4.85 },
	{ 273, 4.99 },
	{ 306, 5.65 },
	{ 387, 6.65 },
	{ 396, 6.92 },
	{ 402, 7.12 },
	{ 412, 7.36 },
	{ 438, 7.55 },
	{ 443, 7.62 },
	{ 494, 8.74 },
	{ 540, 10 },
}
local function sampleClock(f: number): number
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if f <= b[1] then
			return a[2] + (b[2] - a[2]) * (f - a[1]) / (b[1] - a[1])
		end
	end
	return 10
end
-- High-contrast Black Flash palette
local COLOR_INK = Color3.fromRGB(5, 0, 7)
local COLOR_CRIMSON_DARK = Color3.fromRGB(130, 4, 22)
local COLOR_CRIMSON_HOT = Color3.fromRGB(255, 22, 48)
local COLOR_CRIMSON_NEON = Color3.fromRGB(255, 58, 76)
local COLOR_WHITE_HOT = Color3.fromRGB(255, 244, 246)
local COLOR_PURE_WHITE = Color3.new(1, 1, 1)
local COLOR_GHOST_NEAR = Color3.fromRGB(245, 22, 52)
local COLOR_GHOST_FAR = Color3.fromRGB(98, 4, 20)

local UP = Vector3.yAxis
local TAU = math.pi * 2

-- =============================================================================
-- COMBAT BEAT & DETONATION TIMELINE (EXACT 10.00s)
--   Act 1 (0.00-2.85): Blitz Cross-Cleave (0.85s, 1.45s) + Monster Parry Clash (2.15s)
--   Act 2 (2.85-5.65): Aerial Helm-Splitter (3.55s) + Blink Cleave (4.20s) + Rising Uppercut (4.85s)
--   Act 3 (5.65-10.00): Deep Iaido Coil -> Pass-Through Slice (6.92s) -> Freeze ->
--                       3-Stage Black Flash Detonations (7.62s, 7.98s, 8.32s) -> Chiburi Recovery
-- =============================================================================

type StrikeBeat = {
	id: number,
	at: number,
	holdEnd: number,
	impactFrames: number, -- number of 30fps graphic impact frames (1..3)
	arcRadius: number,
	arcTilt: number, -- roll tilt (rad) of 3D blade slash crescent
	arcYaw: number, -- yaw tilt (rad) of 3D blade slash crescent
	arcSpan: number, -- angular span (deg)
	boltRadius: number,
	shakeAmp: number,
	sparkPC: number,
	sparkMob: number,
	passThrough: boolean,
}

local STRIKES: { StrikeBeat } = {
	{
		id = 1,
		at = 0.85,
		holdEnd = 0.96,
		impactFrames = 1,
		arcRadius = 6.2,
		arcTilt = 0.58,
		arcYaw = 0.12,
		arcSpan = 165,
		boltRadius = 7.5,
		shakeAmp = 0.34,
		sparkPC = 14,
		sparkMob = 8,
		passThrough = false,
	},
	{
		id = 2,
		at = 1.45,
		holdEnd = 1.57,
		impactFrames = 1,
		arcRadius = 6.8,
		arcTilt = -0.62,
		arcYaw = -0.14,
		arcSpan = 175,
		boltRadius = 8.2,
		shakeAmp = 0.38,
		sparkPC = 15,
		sparkMob = 8,
		passThrough = false,
	},
	{
		id = 3,
		at = 3.55,
		holdEnd = 3.67,
		impactFrames = 1,
		arcRadius = 7.6,
		arcTilt = 1.42, -- brutal vertical downward helm-splitter
		arcYaw = 0,
		arcSpan = 170,
		boltRadius = 9.0,
		shakeAmp = 0.44,
		sparkPC = 16,
		sparkMob = 9,
		passThrough = false,
	},
	{
		id = 4,
		at = 4.20,
		holdEnd = 4.31,
		impactFrames = 1,
		arcRadius = 7.4,
		arcTilt = 0.12, -- blistering horizontal gut-cleave
		arcYaw = 0.08,
		arcSpan = 185,
		boltRadius = 9.4,
		shakeAmp = 0.42,
		sparkPC = 16,
		sparkMob = 9,
		passThrough = false,
	},
	{
		id = 5,
		at = 4.85,
		holdEnd = 4.99,
		impactFrames = 3,
		arcRadius = 8.2,
		arcTilt = -1.18, -- rising dragon uppercut cleave
		arcYaw = -0.1,
		arcSpan = 175,
		boltRadius = 11.0,
		shakeAmp = 0.50,
		sparkPC = 18,
		sparkMob = 10,
		passThrough = false,
	},
	{
		id = 6,
		at = 6.92,
		holdEnd = 7.06,
		impactFrames = 3, -- full 3-frame anime pass-through bisect impact!
		arcRadius = 11.5,
		arcTilt = 0.24,
		arcYaw = 0,
		arcSpan = 200,
		boltRadius = 14.5,
		shakeAmp = 0.62,
		sparkPC = 20,
		sparkMob = 11,
		passThrough = true,
	},
}

type BlastStage = {
	id: number,
	at: number,
	dur: number,
	impactFrames: number,
	coreRadius: number,
	domeRadius: number,
	boltRadius: number,
	pillarHeight: number,
	shakeAmp: number,
	sparkPC: number,
	sparkMob: number,
	offsetLocal: Vector3, -- offset from monster blast anchor (axis, up, side)
}

local BLASTS: { BlastStage } = {
	{
		id = 3,
		at = 7.62,
		dur = 1.17,
		impactFrames = 0,
		coreRadius = 3.8,
		domeRadius = 12,
		boltRadius = 22,
		pillarHeight = 1,
		shakeAmp = 0.32,
		sparkPC = 20,
		sparkMob = 10,
		offsetLocal = Vector3.zero,
	},
}
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function smoothstep(x: number): number
	local u = clamp01(x)
	return u * u * (3 - 2 * u)
end

local function easeOutCubic(x: number): number
	local u = 1 - clamp01(x)
	return 1 - u * u * u
end

local function easeInCubic(x: number): number
	local u = clamp01(x)
	return u * u * u
end

local function easeInQuart(x: number): number
	local u = clamp01(x)
	return u * u * u * u
end

local function easeOutQuart(x: number): number
	local u = 1 - clamp01(x)
	return 1 - u * u * u * u
end

local function easeOutExpo(x: number): number
	local u = clamp01(x)
	if u >= 1 then
		return 1
	end
	return 1 - 2 ^ (-10 * u)
end

local function bell(t: number, t0: number, t1: number): number
	if t <= t0 or t >= t1 then
		return 0
	end
	return math.sin(((t - t0) / (t1 - t0)) * math.pi)
end

local function rad(deg: number): number
	return math.rad(deg)
end

local function lerpn(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- =============================================================================
-- SELF-CONTAINED FULL-BODY R15 / R6 PROCEDURAL POSE RIG
-- =============================================================================

type JointRef = {
	Name: string,
	Joint: Instance,
	IsConstraint: boolean,
}

type BodyPose = {
	pelvisDrop: number,
	rootPitch: number,
	rootYaw: number,
	rootRoll: number,
	waistPitch: number,
	waistYaw: number,
	waistRoll: number,
	neckPitch: number,
	neckYaw: number,
	neckRoll: number,
	rShX: number,
	rShY: number,
	rShZ: number,
	rElbX: number,
	rWriX: number,
	rWriY: number,
	rWriZ: number,
	lShX: number,
	lShY: number,
	lShZ: number,
	lElbX: number,
	lWriX: number,
	lWriY: number,
	lWriZ: number,
	rHipX: number,
	rHipY: number,
	rHipZ: number,
	rKneeX: number,
	rAnkX: number,
	lHipX: number,
	lHipY: number,
	lHipZ: number,
	lKneeX: number,
	lAnkX: number,
	bladeBank: number,
	bladeSweep: number,
}

local JOINT_ALIASES: { [string]: { string } } = {
	Root = { "Root" },
	Waist = { "Waist", "RootJoint" },
	Neck = { "Neck" },
	RightShoulder = { "RightShoulder", "Right Shoulder" },
	RightElbow = { "RightElbow" },
	RightWrist = { "RightWrist" },
	RightGrip = { "RightWeaponGripMotor" },
	LeftGrip = { "LeftWeaponGripMotor" },
	LeftShoulder = { "LeftShoulder", "Left Shoulder" },
	LeftElbow = { "LeftElbow" },
	LeftWrist = { "LeftWrist" },
	RightHip = { "RightHip", "Right Hip" },
	RightKnee = { "RightKnee" },
	RightAnkle = { "RightAnkle" },
	LeftHip = { "LeftHip", "Left Hip" },
	LeftKnee = { "LeftKnee" },
	LeftAnkle = { "LeftAnkle" },
}

local function collectHeroJoints(character: Model): { [string]: JointRef }
	local found: { [string]: JointRef } = {}
	for _, desc in character:GetDescendants() do
		local isM6D = desc:IsA("Motor6D")
		local isAC = desc:IsA("AnimationConstraint")
		if isM6D or isAC then
			for canonical, aliases in pairs(JOINT_ALIASES) do
				if not found[canonical] then
					for _, alias in aliases do
						if desc.Name == alias then
							found[canonical] = { Name = canonical, Joint = desc, IsConstraint = isAC }
							break
						end
					end
				end
			end
		end
	end
	return found
end

local function isDualWielding(character: Model): boolean
	return character:GetAttribute("DualWieldEquipped") == true
		or character:FindFirstChild("EquippedOffhandWeaponModel") ~= nil
end

local function lerpBodyPose(a: BodyPose, b: BodyPose, u: number): BodyPose
	local t = clamp01(u)
	return {
		pelvisDrop = lerpn(a.pelvisDrop, b.pelvisDrop, t),
		rootPitch = lerpn(a.rootPitch, b.rootPitch, t),
		rootYaw = lerpn(a.rootYaw, b.rootYaw, t),
		rootRoll = lerpn(a.rootRoll, b.rootRoll, t),
		waistPitch = lerpn(a.waistPitch, b.waistPitch, t),
		waistYaw = lerpn(a.waistYaw, b.waistYaw, t),
		waistRoll = lerpn(a.waistRoll, b.waistRoll, t),
		neckPitch = lerpn(a.neckPitch, b.neckPitch, t),
		neckYaw = lerpn(a.neckYaw, b.neckYaw, t),
		neckRoll = lerpn(a.neckRoll, b.neckRoll, t),
		rShX = lerpn(a.rShX, b.rShX, t),
		rShY = lerpn(a.rShY, b.rShY, t),
		rShZ = lerpn(a.rShZ, b.rShZ, t),
		rElbX = lerpn(a.rElbX, b.rElbX, t),
		rWriX = lerpn(a.rWriX, b.rWriX, t),
		rWriY = lerpn(a.rWriY, b.rWriY, t),
		rWriZ = lerpn(a.rWriZ, b.rWriZ, t),
		lShX = lerpn(a.lShX, b.lShX, t),
		lShY = lerpn(a.lShY, b.lShY, t),
		lShZ = lerpn(a.lShZ, b.lShZ, t),
		lElbX = lerpn(a.lElbX, b.lElbX, t),
		lWriX = lerpn(a.lWriX, b.lWriX, t),
		lWriY = lerpn(a.lWriY, b.lWriY, t),
		lWriZ = lerpn(a.lWriZ, b.lWriZ, t),
		rHipX = lerpn(a.rHipX, b.rHipX, t),
		rHipY = lerpn(a.rHipY, b.rHipY, t),
		rHipZ = lerpn(a.rHipZ, b.rHipZ, t),
		rKneeX = lerpn(a.rKneeX, b.rKneeX, t),
		rAnkX = lerpn(a.rAnkX, b.rAnkX, t),
		lHipX = lerpn(a.lHipX, b.lHipX, t),
		lHipY = lerpn(a.lHipY, b.lHipY, t),
		lHipZ = lerpn(a.lHipZ, b.lHipZ, t),
		lKneeX = lerpn(a.lKneeX, b.lKneeX, t),
		lAnkX = lerpn(a.lAnkX, b.lAnkX, t),
		bladeBank = lerpn(a.bladeBank, b.bladeBank, t),
		bladeSweep = lerpn(a.bladeSweep, b.bladeSweep, t),
	}
end

-- =============================================================================
-- EXAGGERATED, FEROCIOUS ANIME SWORD-COMBAT KEY POSES
-- Extreme coil-to-whip amplitude (>120° total body twist, deep lunges, full arm
-- extension, aggressive negative space so every cut reads violently even w/o VFX)
-- =============================================================================

local POSE_SPRINT_COIL: BodyPose = {
	pelvisDrop = 0.72,
	rootPitch = -22,
	rootYaw = -34,
	rootRoll = -8,
	waistPitch = -28,
	waistYaw = -42, -- 76 deg violent wind-up coil!
	waistRoll = -12,
	neckPitch = 34,
	neckYaw = 62,
	neckRoll = 8,
	rShX = 148,
	rShY = -44,
	rShZ = 56,
	rElbX = 64,
	rWriX = 24,
	rWriY = -16,
	rWriZ = -18,
	lShX = 88,
	lShY = 40,
	lShZ = -24,
	lElbX = 48,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 10,
	rHipX = -44,
	rHipY = 12,
	rHipZ = 16,
	rKneeX = -52,
	rAnkX = 36,
	lHipX = 66,
	lHipY = -8,
	lHipZ = -16,
	lKneeX = -86,
	lAnkX = 24,
	bladeBank = 34,
	bladeSweep = -92,
}

local POSE_CLEAVE_R_HIT: BodyPose = {
	pelvisDrop = 0.56,
	rootPitch = -18,
	rootYaw = 42, -- Violent +76 deg hip whip!
	rootRoll = 10,
	waistPitch = -24,
	waistYaw = 44, -- Total +86 deg follow-through slash!
	waistRoll = 14,
	neckPitch = 26,
	neckYaw = -66,
	neckRoll = -10,
	rShX = 42,
	rShY = 68,
	rShZ = -58,
	rElbX = 6,
	rWriX = -52,
	rWriY = 16,
	rWriZ = 22,
	lShX = -62,
	lShY = -36,
	lShZ = -54,
	lElbX = 22,
	lWriX = -12,
	lWriY = 0,
	lWriZ = -10,
	rHipX = 66,
	rHipY = 8,
	rHipZ = 16,
	rKneeX = -78,
	rAnkX = 18,
	lHipX = -54,
	lHipY = -8,
	lHipZ = -14,
	lKneeX = -10,
	lAnkX = 38,
	bladeBank = 34,
	bladeSweep = 48,
}

local POSE_CLEAVE_L_COIL: BodyPose = {
	pelvisDrop = 0.62,
	rootPitch = -14,
	rootYaw = 46,
	rootRoll = 12,
	waistPitch = -22,
	waistYaw = 48,
	waistRoll = 14,
	neckPitch = 24,
	neckYaw = -72,
	neckRoll = -10,
	rShX = -12,
	rShY = 74,
	rShZ = -64,
	rElbX = 76,
	rWriX = 22,
	rWriY = 20,
	rWriZ = 24,
	lShX = 56,
	lShY = -18,
	lShZ = -58,
	lElbX = 44,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 62,
	rHipY = 10,
	rHipZ = 16,
	rKneeX = -82,
	rAnkX = 22,
	lHipX = -46,
	lHipY = -8,
	lHipZ = -16,
	lKneeX = -38,
	lAnkX = 34,
	bladeBank = -36,
	bladeSweep = -88,
}

local POSE_CLEAVE_L_HIT: BodyPose = {
	pelvisDrop = 0.44,
	rootPitch = -10,
	rootYaw = -42, -- Explosive reverse whip!
	rootRoll = -12,
	waistPitch = -14,
	waistYaw = -44,
	waistRoll = -14,
	neckPitch = 16,
	neckYaw = 68,
	neckRoll = 10,
	rShX = 112,
	rShY = -52,
	rShZ = 56,
	rElbX = 6,
	rWriX = -48,
	rWriY = -18,
	rWriZ = -22,
	lShX = -48,
	lShY = -28,
	lShZ = -52,
	lElbX = 26,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 0,
	rHipX = -48,
	rHipY = 8,
	rHipZ = 14,
	rKneeX = -14,
	rAnkX = 34,
	lHipX = 64,
	lHipY = -8,
	lHipZ = -16,
	lKneeX = -76,
	lAnkX = 16,
	bladeBank = -36,
	bladeSweep = 46,
}

local POSE_PARRY_SKID: BodyPose = {
	pelvisDrop = 0.74,
	rootPitch = 10, -- Braced backward against monster slam!
	rootYaw = 18,
	rootRoll = -6,
	waistPitch = 8,
	waistYaw = 24,
	waistRoll = -8,
	neckPitch = -6,
	neckYaw = -34,
	neckRoll = 6,
	rShX = 94, -- Blade braced diagonally across chest to parry!
	rShY = 44,
	rShZ = -32,
	rElbX = 72,
	rWriX = -22,
	rWriY = 14,
	rWriZ = 24,
	lShX = 88,
	lShY = 42,
	lShZ = 18,
	lElbX = 68,
	lWriX = -14,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 72,
	rHipY = 8,
	rHipZ = 18,
	rKneeX = -94,
	rAnkX = 28,
	lHipX = -42,
	lHipY = -8,
	lHipZ = -16,
	lKneeX = -52,
	lAnkX = 40,
	bladeBank = 54,
	bladeSweep = -12,
}

local POSE_AERIAL_OVERHEAD: BodyPose = {
	pelvisDrop = 0.0,
	rootPitch = 24, -- Back arched like a coiled bow mid-air!
	rootYaw = -16,
	rootRoll = 0,
	waistPitch = 28,
	waistYaw = -22,
	waistRoll = -4,
	neckPitch = -22,
	neckYaw = 26,
	neckRoll = 4,
	rShX = 172, -- Sword raised straight overhead!
	rShY = -12,
	rShZ = 18,
	rElbX = 52,
	rWriX = 28,
	rWriY = 0,
	rWriZ = -8,
	lShX = 138,
	lShY = 18,
	lShZ = -28,
	lElbX = 44,
	lWriX = 0,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 48,
	rHipY = 6,
	rHipZ = 14,
	rKneeX = -104,
	rAnkX = -24,
	lHipX = -18,
	lHipY = -6,
	lHipZ = -14,
	lKneeX = -88,
	lAnkX = -20,
	bladeBank = 82,
	bladeSweep = -98,
}

local POSE_HELM_SPLITTER_HIT: BodyPose = {
	pelvisDrop = 0.84,
	rootPitch = -26, -- Crushing downward slam!
	rootYaw = 24,
	rootRoll = 6,
	waistPitch = -36,
	waistYaw = 28,
	waistRoll = 8,
	neckPitch = 36,
	neckYaw = -36,
	neckRoll = -6,
	rShX = 12, -- Blade slammed straight down through monster!
	rShY = 26,
	rShZ = -18,
	rElbX = 8,
	rWriX = -56,
	rWriY = 0,
	rWriZ = 8,
	lShX = -54,
	lShY = -22,
	lShZ = -58,
	lElbX = 28,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 78,
	rHipY = 8,
	rHipZ = 18,
	rKneeX = -98,
	rAnkX = 24,
	lHipX = -46,
	lHipY = -8,
	lHipZ = -16,
	lKneeX = -56,
	lAnkX = 38,
	bladeBank = 82,
	bladeSweep = 56,
}

local POSE_HORIZ_SLASH_HIT: BodyPose = {
	pelvisDrop = 0.50,
	rootPitch = -14,
	rootYaw = 48, -- Razor horizontal spin cleave!
	rootRoll = 12,
	waistPitch = -18,
	waistYaw = 50,
	waistRoll = 14,
	neckPitch = 20,
	neckYaw = -78,
	neckRoll = -10,
	rShX = 82,
	rShY = 72,
	rShZ = -48,
	rElbX = 6,
	rWriX = -48,
	rWriY = 18,
	rWriZ = 20,
	lShX = -46,
	lShY = -38,
	lShZ = -62,
	lElbX = 20,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 62,
	rHipY = 10,
	rHipZ = 16,
	rKneeX = -74,
	rAnkX = 16,
	lHipX = -56,
	lHipY = -10,
	lHipZ = -16,
	lKneeX = -12,
	lAnkX = 38,
	bladeBank = 6,
	bladeSweep = 54,
}

local POSE_DRAGON_UPPERCUT_HIT: BodyPose = {
	pelvisDrop = 0.04,
	rootPitch = 16, -- Exploding skyward!
	rootYaw = -38,
	rootRoll = -12,
	waistPitch = 20,
	waistYaw = -40,
	waistRoll = -14,
	neckPitch = -18,
	neckYaw = 58,
	neckRoll = 10,
	rShX = 152, -- Sword ripping straight upward into sky!
	rShY = -36,
	rShZ = 42,
	rElbX = 6,
	rWriX = -42,
	rWriY = -16,
	rWriZ = -20,
	lShX = -58,
	lShY = -28,
	lShZ = -56,
	lElbX = 22,
	lWriX = -10,
	lWriY = 0,
	lWriZ = 0,
	rHipX = -38,
	rHipY = 8,
	rHipZ = 14,
	rKneeX = -14,
	rAnkX = 28,
	lHipX = 52,
	lHipY = -8,
	lHipZ = -14,
	lKneeX = -44,
	lAnkX = 8,
	bladeBank = -64,
	bladeSweep = 42,
}

-- Act 3 Finisher: Deep Iaido Focus -> Lightning Pass-Through -> Cold Exit Crouch -> Chiburi Recovery
local POSE_IAIDO_COIL: BodyPose = {
	pelvisDrop = 0.90,
	rootPitch = -20,
	rootYaw = -36,
	rootRoll = -6,
	waistPitch = -36, -- Razor-low coiled sprinter torso!
	waistYaw = -44, -- 80 deg total shoulder coil!
	waistRoll = -10,
	neckPitch = 44,
	neckYaw = 64,
	neckRoll = 8,
	rShX = 10, -- Sword drawn tight & low near trailing right hip
	rShY = -58,
	rShZ = 32,
	rElbX = 104,
	rWriX = 28,
	rWriY = -16,
	rWriZ = -16,
	lShX = 92, -- Left hand braced forward near scabbard/guard
	lShY = 44,
	lShZ = -10,
	lElbX = 64,
	lWriX = -12,
	lWriY = 0,
	lWriZ = 12,
	rHipX = -44,
	rHipY = 12,
	rHipZ = 18,
	rKneeX = -78,
	rAnkX = 44,
	lHipX = 82,
	lHipY = -8,
	lHipZ = -18,
	lKneeX = -104,
	lAnkX = 26,
	bladeBank = 14,
	bladeSweep = -96,
}

local POSE_PASSTHROUGH_FLASH: BodyPose = {
	pelvisDrop = 0.62,
	rootPitch = -30, -- Hyper-aggressive forward bullet lean while slicing straight through!
	rootYaw = 46,
	rootRoll = 12,
	waistPitch = -32,
	waistYaw = 48,
	waistRoll = 14,
	neckPitch = 40,
	neckYaw = -70,
	neckRoll = -10,
	rShX = 76, -- Blade ripped all the way across in a wide razor arc!
	rShY = 74,
	rShZ = -58,
	rElbX = 4,
	rWriX = -56,
	rWriY = 16,
	rWriZ = 24,
	lShX = -68,
	lShY = -36,
	lShZ = -58,
	lElbX = 18,
	lWriX = -14,
	lWriY = 0,
	lWriZ = -10,
	rHipX = 72,
	rHipY = 8,
	rHipZ = 16,
	rKneeX = -82,
	rAnkX = 18,
	lHipX = -64, -- Trailing leg arrow-straight behind!
	lHipY = -8,
	lHipZ = -14,
	lKneeX = -8,
	lAnkX = 42,
	bladeBank = 14,
	bladeSweep = 64,
}

local POSE_EXIT_FREEZE: BodyPose = {
	pelvisDrop = 0.72,
	rootPitch = -16, -- Iconic cold low crouch behind monster (back turned!)
	rootYaw = 34,
	rootRoll = 6,
	waistPitch = -22,
	waistYaw = 38,
	waistRoll = 8,
	neckPitch = 24,
	neckYaw = -54,
	neckRoll = -6,
	rShX = -14, -- Blade held low & far behind right/left side dripping crimson lightning
	rShY = 66,
	rShZ = -62,
	rElbX = 14,
	rWriX = -28,
	rWriY = 14,
	rWriZ = 18,
	lShX = 52, -- Left hand balanced low near front knee
	lShY = 18,
	lShZ = -34,
	lElbX = 48,
	lWriX = -8,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 68,
	rHipY = 10,
	rHipZ = 18,
	rKneeX = -88,
	rAnkX = 24,
	lHipX = -46,
	lHipY = -10,
	lHipZ = -16,
	lKneeX = -32,
	lAnkX = 36,
	bladeBank = 18,
	bladeSweep = 72,
}

local POSE_CHIBURI_FLICK: BodyPose = {
	pelvisDrop = 0.16,
	rootPitch = -4,
	rootYaw = -18,
	rootRoll = -4,
	waistPitch = -6,
	waistYaw = -24,
	waistRoll = -4,
	neckPitch = 6,
	neckYaw = 32,
	neckRoll = 2,
	rShX = 44, -- Sharp wrist flick to shake off dark energy!
	rShY = -44,
	rShZ = 56,
	rElbX = 16,
	rWriX = -38,
	rWriY = -22,
	rWriZ = -26,
	lShX = 18,
	lShY = 8,
	lShZ = -22,
	lElbX = 42,
	lWriX = -6,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 18,
	rHipY = 6,
	rHipZ = 12,
	rKneeX = -22,
	rAnkX = 6,
	lHipX = -22,
	lHipY = -6,
	lHipZ = -12,
	lKneeX = -18,
	lAnkX = 16,
	bladeBank = 22,
	bladeSweep = 26,
}

local POSE_VICTOR_STAND: BodyPose = {
	pelvisDrop = 0.08,
	rootPitch = -2,
	rootYaw = -14,
	rootRoll = 0,
	waistPitch = -3,
	waistYaw = -12,
	waistRoll = 0,
	neckPitch = 4,
	neckYaw = 24,
	neckRoll = 0,
	rShX = 12,
	rShY = -18,
	rShZ = 24,
	rElbX = 20,
	rWriX = -16,
	rWriY = 0,
	rWriZ = -8,
	lShX = 10,
	lShY = -4,
	lShZ = -16,
	lElbX = 24,
	lWriX = -6,
	lWriY = 0,
	lWriZ = 0,
	rHipX = 14,
	rHipY = 6,
	rHipZ = 10,
	rKneeX = -14,
	rAnkX = 4,
	lHipX = -16,
	lHipY = -6,
	lHipZ = -10,
	lKneeX = -14,
	lAnkX = 12,
	bladeBank = 18,
	bladeSweep = -10,
}

-- =============================================================================
-- JOINT SOLVER & GRIP ALIGNMENT
-- =============================================================================

local function jointRotation(ref: JointRef?, transforms: { [string]: CFrame }): CFrame
	if not ref then
		return CFrame.identity
	end
	local tr = transforms[ref.Name] or CFrame.identity
	local joint = ref.Joint
	if joint:IsA("Motor6D") then
		return joint.C0.Rotation * tr * joint.C1.Rotation:Inverse()
	elseif joint:IsA("AnimationConstraint") then
		local a, b = joint.Attachment0, joint.Attachment1
		if a and b then
			return a.CFrame.Rotation * tr * b.CFrame.Rotation:Inverse()
		end
	end
	return tr
end

local function contactFrame(side: number, bankRad: number): CFrame
	local axis = Vector3.new(-side * 0.1, -0.06, -1).Unit
	local tangent = Vector3.new(-side * math.cos(bankRad), -math.sin(bankRad), 0)
	local edge = (tangent - axis * axis:Dot(tangent)).Unit
	return CFrame.fromMatrix(Vector3.zero, edge * side, axis)
end

local function alignWeaponGrip(
	joints: { [string]: JointRef },
	transforms: { [string]: CFrame },
	side: number,
	bankRad: number,
	sweepRad: number,
	hasR15Root: boolean
)
	local hand = if side > 0 then "Right" else "Left"
	local grip = joints[hand .. "Grip"]
	if not grip or not grip.Joint:IsA("Motor6D") then
		return
	end
	local motor = grip.Joint
	local chain = (if hasR15Root then jointRotation(joints.Root, transforms) else CFrame.identity)
		* jointRotation(joints.Waist, transforms)
		* jointRotation(joints[hand .. "Shoulder"], transforms)
		* jointRotation(joints[hand .. "Elbow"], transforms)
		* jointRotation(joints[hand .. "Wrist"], transforms)
	local target = contactFrame(side, bankRad) * CFrame.Angles(0, 0, -side * sweepRad)
	transforms[hand .. "Grip"] = (chain * motor.C0.Rotation):ToObjectSpace(target) * motor.C1.Rotation
end

local function createHeroPoseDriver(character: Model)
	local joints = collectHeroJoints(character)
	local dual = isDualWielding(character)
	local hasR15Root = joints.Root ~= nil and joints.Waist ~= nil and joints.Waist.Joint.Name == "Waist"
	local prevAttr = character:GetAttribute("ProceduralAnimActive")
	if character.Parent then
		character:SetAttribute("ProceduralAnimActive", true)
	end

	local pending: { [string]: CFrame }? = nil
	local conn = RunService.PreSimulation:Connect(function()
		if not pending or not character.Parent then
			return
		end
		for name, ref in pairs(joints) do
			local cf = pending[name]
			if cf and ref.Joint.Parent then
				if ref.IsConstraint then
					(ref.Joint :: AnimationConstraint).Transform = cf
				else
					(ref.Joint :: Motor6D).Transform = cf
				end
			end
		end
	end)

	local function apply(p: BodyPose, breathe: number)
		local tr: { [string]: CFrame } = {}
		local bp = p.waistPitch + breathe * 1.4
		if hasR15Root then
			tr.Root = CFrame.Angles(rad(p.rootPitch), rad(p.rootYaw), rad(p.rootRoll))
			tr.Waist = CFrame.Angles(rad(bp), rad(p.waistYaw), rad(p.waistRoll))
		else
			tr.Waist = CFrame.Angles(rad(bp * 0.65), rad((p.rootYaw + p.waistYaw) * 0.55), rad(p.waistRoll * 0.6))
		end
		tr.Neck = CFrame.Angles(rad(p.neckPitch - breathe * 0.8), rad(p.neckYaw), rad(p.neckRoll))
		tr.RightShoulder = CFrame.Angles(rad(p.rShX + breathe), rad(p.rShY), rad(p.rShZ))
		tr.RightElbow = CFrame.Angles(rad(p.rElbX), 0, 0)
		tr.RightWrist = CFrame.Angles(rad(p.rWriX), rad(p.rWriY), rad(p.rWriZ))
		if dual then
			tr.LeftShoulder = CFrame.Angles(rad(p.rShX - 10 + breathe), rad(-p.rShY), rad(-p.rShZ))
			tr.LeftElbow = CFrame.Angles(rad(p.rElbX), 0, 0)
			tr.LeftWrist = CFrame.Angles(rad(p.rWriX), rad(-p.rWriY), rad(-p.rWriZ))
		else
			tr.LeftShoulder = CFrame.Angles(rad(p.lShX - breathe), rad(p.lShY), rad(p.lShZ))
			tr.LeftElbow = CFrame.Angles(rad(p.lElbX), 0, 0)
			tr.LeftWrist = CFrame.Angles(rad(p.lWriX), rad(p.lWriY), rad(p.lWriZ))
		end
		tr.RightHip = CFrame.Angles(rad(p.rHipX), rad(p.rHipY), rad(p.rHipZ))
		tr.RightKnee = CFrame.Angles(rad(p.rKneeX), 0, 0)
		tr.RightAnkle = CFrame.Angles(rad(p.rAnkX), 0, 0)
		tr.LeftHip = CFrame.Angles(rad(p.lHipX), rad(p.lHipY), rad(p.lHipZ))
		tr.LeftKnee = CFrame.Angles(rad(p.lKneeX), 0, 0)
		tr.LeftAnkle = CFrame.Angles(rad(p.lAnkX), 0, 0)

		alignWeaponGrip(joints, tr, 1, rad(p.bladeBank), rad(p.bladeSweep), hasR15Root)
		if dual then
			alignWeaponGrip(joints, tr, -1, rad(p.bladeBank), rad(p.bladeSweep), hasR15Root)
		end
		pending = tr
	end

	local function release()
		conn:Disconnect()
		pending = nil
		for _, ref in pairs(joints) do
			if ref.Joint.Parent then
				if ref.IsConstraint then
					(ref.Joint :: AnimationConstraint).Transform = CFrame.identity
				else
					(ref.Joint :: Motor6D).Transform = CFrame.identity
				end
			end
		end
		if character.Parent then
			character:SetAttribute("ProceduralAnimActive", if prevAttr == true then true else false)
		end
	end

	return apply, release
end

-- =============================================================================
-- CHOREOGRAPHY SAMPLERS (FEROCIOUS 6-SLASH DUEL + PASS-THROUGH FINISHER)
-- =============================================================================

local function sampleHeroPose(t: number): BodyPose
	-- ACT 1: Instant Blitz -> Diagonal Cleave (0.85) -> Reverse Spin-Cleave (1.45) -> Parry Skid (2.15)
	if t < 0.62 then
		return lerpBodyPose(POSE_IAIDO_COIL, POSE_SPRINT_COIL, smoothstep(t / 0.62))
	elseif t < 0.85 then
		return lerpBodyPose(POSE_SPRINT_COIL, POSE_CLEAVE_R_HIT, easeInQuart((t - 0.62) / 0.23))
	elseif t < 0.96 then
		return POSE_CLEAVE_R_HIT -- Beat 1 Hit-Stop
	elseif t < 1.24 then
		return lerpBodyPose(POSE_CLEAVE_R_HIT, POSE_CLEAVE_L_COIL, smoothstep((t - 0.96) / 0.28))
	elseif t < 1.45 then
		return lerpBodyPose(POSE_CLEAVE_L_COIL, POSE_CLEAVE_L_HIT, easeInQuart((t - 1.24) / 0.21))
	elseif t < 1.57 then
		return POSE_CLEAVE_L_HIT -- Beat 2 Hit-Stop
	elseif t < 2.15 then
		return lerpBodyPose(POSE_CLEAVE_L_HIT, POSE_PARRY_SKID, easeOutCubic((t - 1.57) / 0.58))
	elseif t < 2.85 then
		return lerpBodyPose(POSE_PARRY_SKID, POSE_SPRINT_COIL, smoothstep((t - 2.15) / 0.70))
	-- ACT 2: Aerial Helm-Splitter (3.55) -> Blink Horizontal Cleave (4.20) -> Rising Dragon Uppercut (4.85)
	elseif t < 3.30 then
		return lerpBodyPose(POSE_SPRINT_COIL, POSE_AERIAL_OVERHEAD, easeOutCubic((t - 2.85) / 0.45))
	elseif t < 3.55 then
		return lerpBodyPose(POSE_AERIAL_OVERHEAD, POSE_HELM_SPLITTER_HIT, easeInQuart((t - 3.30) / 0.25))
	elseif t < 3.67 then
		return POSE_HELM_SPLITTER_HIT -- Beat 3 Hit-Stop
	elseif t < 3.98 then
		return lerpBodyPose(POSE_HELM_SPLITTER_HIT, POSE_SPRINT_COIL, smoothstep((t - 3.67) / 0.31))
	elseif t < 4.20 then
		return lerpBodyPose(POSE_SPRINT_COIL, POSE_HORIZ_SLASH_HIT, easeInQuart((t - 3.98) / 0.22))
	elseif t < 4.31 then
		return POSE_HORIZ_SLASH_HIT -- Beat 4 Hit-Stop
	elseif t < 4.62 then
		return lerpBodyPose(POSE_HORIZ_SLASH_HIT, POSE_CLEAVE_L_COIL, smoothstep((t - 4.31) / 0.31))
	elseif t < 4.85 then
		return lerpBodyPose(POSE_CLEAVE_L_COIL, POSE_DRAGON_UPPERCUT_HIT, easeInQuart((t - 4.62) / 0.23))
	elseif t < 4.99 then
		return POSE_DRAGON_UPPERCUT_HIT -- Beat 5 Hit-Stop
	elseif t < 5.65 then
		return lerpBodyPose(POSE_DRAGON_UPPERCUT_HIT, POSE_IAIDO_COIL, smoothstep((t - 4.99) / 0.66))
	-- ACT 3: Deep Iaido Focus (5.65-6.65) -> Lightning Pass-Through (6.65-7.12) -> Cold Exit Crouch -> Chiburi
	elseif t < 6.65 then
		local tension = smoothstep((t - 5.65) / 1.0)
		local p = table.clone(POSE_IAIDO_COIL)
		p.pelvisDrop += 0.06 * tension
		p.waistPitch -= 4 * tension
		p.waistYaw -= 6 * tension
		return p
	elseif t < 6.80 then
		-- Explosive hip-first whip right before entering monster!
		local p = lerpBodyPose(POSE_IAIDO_COIL, POSE_PASSTHROUGH_FLASH, easeInCubic((t - 6.65) / 0.15))
		p.rootYaw = lerpn(-36, 44, easeOutCubic((t - 6.65) / 0.15))
		p.waistYaw = lerpn(-44, -10, (t - 6.65) / 0.15)
		return p
	elseif t < 6.92 then
		return lerpBodyPose(POSE_IAIDO_COIL, POSE_PASSTHROUGH_FLASH, easeOutQuart((t - 6.72) / 0.20))
	elseif t < 7.06 then
		return POSE_PASSTHROUGH_FLASH -- Beat 6 Pass-Through Core Bisect!
	elseif t < 7.22 then
		return lerpBodyPose(POSE_PASSTHROUGH_FLASH, POSE_EXIT_FREEZE, easeOutCubic((t - 7.06) / 0.16))
	elseif t < 8.85 then
		-- Ice-cold exit crouch behind the monster while the 3-stage Black Flash explosions rip behind!
		local breath = math.sin((t - 7.22) * 3.5) * 0.02
		local p = table.clone(POSE_EXIT_FREEZE)
		p.pelvisDrop += breath
		return p
	elseif t < 9.32 then
		-- Sharp chiburi blade flick!
		return lerpBodyPose(POSE_EXIT_FREEZE, POSE_CHIBURI_FLICK, easeOutCubic((t - 8.85) / 0.47))
	else
		return lerpBodyPose(POSE_CHIBURI_FLICK, POSE_VICTOR_STAND, smoothstep((t - 9.32) / 0.68))
	end
end

-- Local hero offset: X = +axis (in front of monster, negative = BEHIND monster!), Y = height, Z = +side
local function sampleHeroOffset(t: number): Vector3
	if t < 0.85 then
		local u = easeInCubic(t / 0.85)
		return Vector3.new(lerpn(4.5, -0.5, u), 0.3 * math.sin(u * math.pi), lerpn(-1.8, -0.4, u))
	elseif t < 0.96 then
		return Vector3.new(-0.5, 0, -0.4)
	elseif t < 1.45 then
		local u = easeInCubic((t - 0.96) / 0.49)
		return Vector3.new(lerpn(-0.5, -0.8, u), 0.35 * math.sin(u * math.pi), lerpn(-0.4, 1.8, u))
	elseif t < 1.57 then
		return Vector3.new(-0.8, 0, 1.8)
	elseif t < 2.15 then
		-- Knocked back by monster counter-slam -> sliding parry skid!
		local u = easeOutCubic((t - 1.57) / 0.58)
		return Vector3.new(lerpn(-0.8, 7.2, u), 0.25 * math.sin(u * math.pi), lerpn(1.8, 0.4, u))
	elseif t < 2.85 then
		return Vector3.new(lerpn(7.2, 8.2, smoothstep((t - 2.15) / 0.70)), 0, 0.4)
	elseif t < 3.55 then
		-- High aerial leap into brutal downward helm-splitter!
		local u = (t - 2.85) / 0.70
		return Vector3.new(lerpn(8.2, -0.4, easeOutCubic(u)), 7.2 * math.sin(u * math.pi), lerpn(0.4, 0, u))
	elseif t < 3.67 then
		return Vector3.new(-0.4, 0, 0)
	elseif t < 4.20 then
		-- Blink-step around flank into horizontal cleave
		local u = easeOutQuart((t - 3.67) / 0.53)
		return Vector3.new(lerpn(-0.4, -0.8, u), 0.25 * math.sin(u * math.pi), lerpn(0, -3.2, u))
	elseif t < 4.31 then
		return Vector3.new(-0.8, 0, -3.2)
	elseif t < 4.85 then
		-- Rising dragon uppercut surge!
		local u = easeInCubic((t - 4.31) / 0.54)
		return Vector3.new(lerpn(-0.8, -0.6, u), 2.4 * easeOutCubic(u), lerpn(-3.2, 0.3, u))
	elseif t < 4.99 then
		return Vector3.new(-0.6, 2.4, 0.3)
	elseif t < 5.65 then
		-- Back-vault onto Act 3 iaido starting mark
		local u = (t - 4.99) / 0.66
		return Vector3.new(
			lerpn(-0.6, 8.6, smoothstep(u)),
			lerpn(2.4, 0, u) + 3.4 * math.sin(u * math.pi),
			lerpn(0.3, 0, u)
		)
	elseif t < 6.65 then
		-- Locked dead-still in deep iaido crouch!
		return Vector3.new(8.6, 0, 0)
	elseif t < 7.12 then
		-- LIGHTNING PASS-THROUGH BLITZ: slices STRAIGHT THROUGH monster (+8.6 -> -14.5 BEHIND monster!)
		local u = clamp01((t - 6.65) / 0.47)
		-- Hyper-snappy acceleration through center (t=6.92 => u=0.57 => right through monster!)
		local dash = if u < 0.574 then 0.70 * (u / 0.574) ^ 2 else 0.7 + 0.3 * easeOutCubic((u - 0.574) / 0.426)
		local flankArc = 1.15 * math.sin(u * math.pi)
		return Vector3.new(lerpn(8.6, -14.5, dash), 0.35 * math.sin(u * math.pi), flankArc)
	elseif t < 7.36 then
		-- High-speed skid brake behind monster!
		local u = easeOutCubic((t - 7.12) / 0.24)
		return Vector3.new(lerpn(-14.5, -16.2, u), 0, lerpn(0, 0.4, u))
	else
		-- Planted cold behind monster throughout the 3-stage Black Flash detonations & chiburi!
		return Vector3.new(-16.2, 0, 0.4)
	end
end

-- Local monster kinematics: X along +axis (positive = toward front, negative = behind), pitch, yaw, roll, counter
local function sampleMonsterKinematics(t: number): (Vector3, number, number, number, number)
	if t < 0.85 then
		local lunge = smoothstep(clamp01((t - 0.25) / 0.55))
		return Vector3.new(1.5 * lunge, 0, 0), -0.16 * lunge, 0.14 * lunge, 0, 0.65 * lunge
	elseif t < 1.45 then
		local recoil = bell(t, 0.85, 1.35)
		return Vector3.new(1.5 - 1.2 * recoil, 0.3 * recoil, -0.3 * recoil),
			0.28 * recoil,
			-0.32 * recoil,
			-0.14 * recoil,
			-0.3 * recoil
	elseif t < 2.25 then
		-- Ferocious counter-slam at hero (forces hero's parry skid!)
		local slam = bell(t, 1.55, 2.30)
		return Vector3.new(lerpn(0.3, 3.6, slam), 0.65 * slam, 0), -0.34 * slam, 0.28 * slam, 0.16 * slam, 1.0 * slam
	elseif t < 3.55 then
		local rec = smoothstep(clamp01((t - 2.25) / 0.8))
		local brace = bell(t, 2.95, 3.55)
		return Vector3.new(lerpn(2.0, 0.4, rec), 0, 0), -0.18 * brace, -0.16 * brace, 0, 0.7 * brace
	elseif t < 4.20 then
		-- Crushed down by Helm-Splitter!
		local squash = bell(t, 3.55, 4.05)
		return Vector3.new(-0.8 * squash, -0.45 * squash, 0), -0.38 * squash, 0.2 * squash, 0.15 * squash, -0.5 * squash
	elseif t < 4.85 then
		local hit4 = bell(t, 4.20, 4.70)
		return Vector3.new(-0.6 * hit4, 0.25 * hit4, 0.6 * hit4), 0.26 * hit4, -0.44 * hit4, -0.22 * hit4, -0.4 * hit4
	elseif t < 5.75 then
		-- Launched upward by Rising Dragon Uppercut & slams back down!
		local u = (t - 4.85) / 0.90
		local air = math.sin(clamp01(u / 0.78) * math.pi)
		return Vector3.new(lerpn(-0.4, 0, smoothstep(u)), 3.6 * air, 0), 0.52 * air, 0.32 * air, 0.24 * air, 0
	elseif t < 6.92 then
		-- Monster locks on & roars aggressively against hero's iaido stance
		local roar = bell(t, 5.85, 6.92)
		return Vector3.new(0.6 * roar, 0, 0), -0.22 * roar, 0.16 * math.sin(t * 9) * roar, 0, 0.95 * roar
	elseif t < 7.62 then
		-- EERIE BISECTED FREEZE! Monster stands frozen after pass-through cut, violently trembling!
		local tremble = (t - 6.92) / 0.70
		local jitter = (0.02 + 0.05 * tremble * tremble) * math.sin(t * 95)
		local jitterY = (0.05 + 0.18 * tremble) * math.cos(t * 112)
		return Vector3.new(0.4 + jitter, jitterY, jitter * 0.6),
			0.18 + 0.08 * tremble,
			-0.14 + 0.12 * math.sin(t * 70) * tremble,
			0.08 * math.cos(t * 80) * tremble,
			-0.9
	elseif t < 8.74 then
		-- ANNIHILATED BY 3-STAGE BLACK FLASH DETONATIONS: blasted upward & forward/back violently!
		local u = (t - 7.62) / 1.12
		local arcY = 7.4 * math.sin(u * math.pi)
		-- Blasted away from hero's exit side (+axis) so hero foreground & monster blast stay separated!
		local pushX = lerpn(0.4, 6.8, easeOutCubic(u))
		local pushZ = lerpn(0, -2.2, easeOutCubic(u))
		local pitch = 0.34 + u * 3.15 -- Full violent spin tumble!
		local yaw = -0.14 + u * 1.45
		local roll = math.sin(u * math.pi * 1.5) * 0.75
		return Vector3.new(pushX, arcY, pushZ), pitch, yaw, roll, 0
	else
		-- Slammed into floor crater, defeated & smoking
		local u = clamp01((t - 8.74) / 0.45)
		local bounce = math.sin(u * math.pi) * 0.65 * (1 - u)
		return Vector3.new(lerpn(6.8, 8.2, easeOutCubic(u)), bounce, -2.2), 1.52, 1.25, 0.28, 0
	end
end

-- =============================================================================
-- WORLD-SPACE & GRAPHIC IMPACT FRAME VFX SYSTEMS (ALL POOLED, ATOMIC CLEANUP)
-- =============================================================================

local function createAnchor(parent: Instance, name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	p.Parent = parent
	return p
end

-- Root Colossus (chick) special floor roots (VIS33 contract preserved)
local function createRootFan(folder: Folder, ground: Vector3, axis: Vector3, side: Vector3): (number) -> ()
	local hub = createAnchor(folder, "RootFanHub")
	hub.Position = ground
	local roots: { Beam } = {}
	for i = 1, 6 do
		local sign = if i % 2 == 0 then 1 else -1
		local row = math.floor((i - 1) / 2)
		local base = Instance.new("Attachment")
		base.Position = side * sign * (1.7 + row * 0.65) - axis * (2.4 - row)
		base.Axis = (UP + side * sign * 0.8).Unit
		base.Parent = hub
		local tip = Instance.new("Attachment")
		tip.Axis = (axis - side * sign + UP * 0.25).Unit
		tip.Parent = hub
		local vine = Instance.new("Beam")
		vine.Attachment0 = base
		vine.Attachment1 = tip
		vine.FaceCamera = true
		vine.Segments = 10
		vine.Width1 = 0.02
		vine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(87, 48, 22)),
			ColorSequenceKeypoint.new(0.58, Color3.fromRGB(170, 113, 47)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(174, 255, 49)),
		})
		vine.LightEmission = 0.22
		vine.Enabled = false
		vine.Parent = hub
		roots[i] = vine
	end
	return function(dt: number)
		for i, vine in roots do
			local row = math.floor((i - 1) / 2)
			local age = dt + 0.36 - row * 0.055
			local growth = smoothstep(age / 0.32) * (1 - smoothstep((age - 0.44) / 0.3))
			if growth > 0 then
				local base, tip = vine.Attachment0 :: Attachment, vine.Attachment1 :: Attachment
				tip.Position = base.Position + (axis * 2.9 + UP * (2.1 + row * 0.6)) * growth
				vine.CurveSize0 = 2.6 * growth
				vine.CurveSize1 = 1.8 * growth
				vine.Width0 = 0.56 * growth
				vine.Enabled = true
			elseif vine.Enabled then
				vine.Enabled = false
			end
		end
	end
end

-- ANIME IMPACT FRAME OVERLAY (2D edge-framed radial manga speed-lines + razor slash-bisect line)
-- Keeps center 45% open so hero & monster silhouettes stay razor-sharp and unobstructed!
local function createImpactOverlay(gui: ScreenGui, isTouch: boolean)
	local rootFrame = Instance.new("Frame")
	rootFrame.Name = "BFImpactOverlay"
	rootFrame.Size = UDim2.fromScale(1, 1)
	rootFrame.BackgroundTransparency = 1
	rootFrame.BorderSizePixel = 0
	rootFrame.ZIndex = 30
	rootFrame.Visible = false
	rootFrame.Parent = gui

	local lineCount = if isTouch then 18 else 32
	local speedLines: { { frame: Frame, angle: number, dist: number, w: number, h: number } } = {}
	for i = 1, lineCount do
		local a = TAU * (i - 1) / lineCount + ((i % 3) - 1) * 0.04
		local f = Instance.new("Frame")
		f.Name = `ImpactLine_{i}`
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = if i % 2 == 0 then COLOR_PURE_WHITE else COLOR_INK
		f.Rotation = math.deg(a)
		f.Parent = rootFrame
		speedLines[i] = {
			frame = f,
			angle = a,
			dist = 0.46 + (i % 4) * 0.04, -- strictly outside center 45% -> never covers fighters!
			w = 0.24 + (i % 3) * 0.08,
			h = if i % 5 == 0 then 0.011 else 0.0045,
		}
	end

	-- Razor-thin bisect line slicing through screen on pass-through / impact frame
	local bisectGlow = Instance.new("Frame")
	bisectGlow.Name = "ImpactBisectGlow"
	bisectGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	bisectGlow.Position = UDim2.fromScale(0.5, 0.5)
	bisectGlow.Size = UDim2.fromScale(1.45, 0.022)
	bisectGlow.BackgroundColor3 = COLOR_CRIMSON_HOT
	bisectGlow.BorderSizePixel = 0
	bisectGlow.ZIndex = 31
	bisectGlow.Parent = rootFrame

	local bisectCore = Instance.new("Frame")
	bisectCore.Name = "ImpactBisectCore"
	bisectCore.AnchorPoint = Vector2.new(0.5, 0.5)
	bisectCore.Position = UDim2.fromScale(0.5, 0.5)
	bisectCore.Size = UDim2.fromScale(1.45, 0.007)
	bisectCore.BackgroundColor3 = COLOR_PURE_WHITE
	bisectCore.BorderSizePixel = 0
	bisectCore.ZIndex = 32
	bisectCore.Parent = rootFrame

	local function update(active: boolean, frameIndex: number, slashAngleDeg: number, showBisect: boolean)
		rootFrame.Visible = active
		if not active then
			return
		end
		-- Frame 0: B&W manga invert (dark tint, stark white/black speed-lines)
		-- Frame 1: Crimson/Black invert (crimson flash tint, black/crimson lines)
		-- Frame 2: Stark bright release
		local isInvertB = frameIndex == 1 or frameIndex == 3
		rootFrame.BackgroundColor3 = if isInvertB then COLOR_CRIMSON_DARK else COLOR_INK
		rootFrame.BackgroundColor3 = if frameIndex == 0
			then COLOR_PURE_WHITE
			elseif frameIndex == 3 then COLOR_CRIMSON_HOT
			else COLOR_INK
		rootFrame.BackgroundTransparency = if frameIndex == 4 then 0.01 elseif frameIndex == 3 then 0.42 else 0.72

		for i, item in speedLines do
			local jitter = ((frameIndex * 7 + i * 3) % 5) * 0.012
			local r = item.dist + jitter
			item.frame.Position = UDim2.fromScale(0.5 + math.cos(item.angle) * r, 0.5 + math.sin(item.angle) * r)
			item.frame.Size = UDim2.fromScale(item.w, item.h)
			if isInvertB then
				item.frame.BackgroundColor3 = if i % 2 == 0 then COLOR_CRIMSON_NEON else COLOR_INK
			else
				item.frame.BackgroundColor3 = if i % 2 == 0 then COLOR_PURE_WHITE else COLOR_INK
			end
			item.frame.BackgroundTransparency = if frameIndex == 4 then 1 elseif frameIndex == 1 then 0.85 else 0.08
		end

		bisectGlow.Visible = showBisect
		bisectCore.Visible = showBisect
		if showBisect then
			bisectGlow.Size = UDim2.fromScale(1.45, if frameIndex == 2 then 0.005 else 0.016)
			bisectCore.Size = UDim2.fromScale(1.45, if frameIndex == 2 then 0.0018 else 0.004)
			bisectCore.Size = UDim2.fromScale(1.45, if frameIndex == 4 then 0.002 else 0.006)
			bisectGlow.Rotation = slashAngleDeg
			bisectCore.Rotation = slashAngleDeg
			bisectGlow.BackgroundColor3 = if isInvertB then COLOR_INK else COLOR_CRIMSON_HOT
			bisectCore.BackgroundColor3 = if frameIndex == 0
				then COLOR_INK
				elseif isInvertB then COLOR_CRIMSON_NEON
				else COLOR_PURE_WHITE
		end
	end

	local function destroy()
		rootFrame:Destroy()
	end

	return update, destroy
end

-- 3D CURVED CRESCENT BLADE SLASH RIBBON (makes every sword swing look razor-sharp & lethal!)
local function createBladeSlashArc(folder: Folder)
	local segs = 12
	local outerSegs: { Part } = {}
	local innerSegs: { Part } = {}
	local edgeSegs: { Part } = {}
	for i = 1, segs do
		local outer = createAnchor(folder, `SlashOuter_{i}`)
		outer.Material = Enum.Material.Neon
		outer.Color = COLOR_CRIMSON_HOT
		outerSegs[i] = outer

		local inner = createAnchor(folder, `SlashInner_{i}`)
		inner.Material = Enum.Material.SmoothPlastic
		inner.Color = COLOR_INK
		innerSegs[i] = inner

		local edge = createAnchor(folder, `SlashEdge_{i}`)
		edge.Material = Enum.Material.Neon
		edge.Color = COLOR_WHITE_HOT
		edgeSegs[i] = edge
	end

	local visible = false
	local function hideAll()
		if not visible then
			return
		end
		visible = false
		for i = 1, segs do
			outerSegs[i].Transparency = 1
			innerSegs[i].Transparency = 1
			edgeSegs[i].Transparency = 1
		end
	end

	local function update(planeCF: CFrame, age: number, dur: number, radius: number, spanDeg: number, reduced: boolean)
		if age < 0 or age >= dur then
			hideAll()
			return
		end
		visible = true
		local u = age / dur
		local sweepProgress = easeOutExpo(math.min(u * 2.2, 1))
		local fade = 1 - easeInCubic(u)
		local r = radius * (0.72 + 0.38 * easeOutCubic(u))
		local spanRad = rad(spanDeg)
		local startA = -spanRad * 0.5
		local curSpan = spanRad * sweepProgress

		for i = 1, segs do
			local f0 = (i - 1) / segs
			local f1 = i / segs
			local a0 = startA + curSpan * f0
			local a1 = startA + curSpan * f1
			local p0 = (planeCF * CFrame.new(math.cos(a0) * r, 0, math.sin(a0) * r)).Position
			local p1 = (planeCF * CFrame.new(math.cos(a1) * r, 0, math.sin(a1) * r)).Position
			local segLen = math.max(0.1, (p1 - p0).Magnitude)
			local mid = (p0 + p1) * 0.5
			local look = CFrame.lookAt(mid, p1, planeCF.UpVector)

			-- Taper crescent thickest in middle, razor-sharp tips!
			local taper = math.sin(((f0 + f1) * 0.5) * math.pi)
			local ribbonW = (0.09 + 0.51 * taper) * (0.5 + 0.5 * fade) * (radius / 7.0)
			local thick = 0.028 + 0.06 * taper * fade

			outerSegs[i].Size = Vector3.new(ribbonW, thick, segLen * 1.15)
			outerSegs[i].CFrame = look
			outerSegs[i].Transparency = 1 - fade * (if reduced then 0.55 else 0.92)

			innerSegs[i].Size = Vector3.new(ribbonW * 0.58, thick * 1.25, segLen * 1.08)
			innerSegs[i].CFrame = look * CFrame.new(-ribbonW * 0.14, 0, 0)
			innerSegs[i].Transparency = 1 - fade * 0.94

			edgeSegs[i].Size = Vector3.new(ribbonW * 0.22, thick * 1.35, segLen * 1.12)
			edgeSegs[i].CFrame = look * CFrame.new(ribbonW * 0.36, 0, 0)
			edgeSegs[i].Transparency = 1 - fade * (if reduced then 0.45 else 0.98)
		end
	end

	return update, hideAll
end

-- A shared pair of endpoints keeps the incandescent filament inside its corona.
local function filament(parent: Part, a: Attachment, b: Attachment)
	local function layer(color: Color3, opacity: number): Beam
		local beam = Instance.new("Beam")
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Segments = 1
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(1 - opacity)
		beam.Enabled = false
		beam.Parent = parent
		return beam
	end
	local haze = layer(COLOR_CRIMSON_HOT, 0.13)
	local rim = layer(Color3.fromRGB(255, 9, 26), 0.74)
	local core = layer(Color3.fromRGB(255, 197, 157), 0.94)
	return function(w0: number, w1: number)
		local enabled = w0 + w1 > 0.002
		if haze.Enabled ~= enabled then
			haze.Enabled = enabled
			rim.Enabled = enabled
			core.Enabled = enabled
		end
		if enabled then
			haze.Width0 = w0 * 6
			haze.Width1 = w1 * 6
			rim.Width0 = w0 * 1.65
			rim.Width1 = w1 * 1.65
			core.Width0 = w0 * 0.44
			core.Width1 = w1 * 0.44
		end
	end
end

local function createSpatialTear(folder: Folder)
	local anchor = createAnchor(folder, "SpatialTear")
	local ends = { Instance.new("Attachment"), Instance.new("Attachment") }
	local mid = Instance.new("Attachment")
	mid.Parent = anchor
	local rays: { (number, number) -> () } = {}
	for i, node in ends do
		node.Parent = anchor
		rays[i] = filament(anchor, mid, node)
	end
	local function hide()
		for _, ray in rays do
			ray(0, 0)
		end
	end
	local function update(center: Vector3, dir: Vector3, strength: number, len: number, width: number)
		anchor.Position = center
		for i, node in ends do
			node.Position = dir * ((i - 1.5) * len * math.sqrt(strength))
			rays[i](width * strength * 0.57, 0)
		end
	end
	return update, hide
end

local function createForkedBlackFlashLightning(folder: Folder, isTouch: boolean)
	local anchor = createAnchor(folder, "CrimsonDischarge")
	local light = Instance.new("PointLight")
	light.Color = COLOR_CRIMSON_HOT
	light.Range = 23
	light.Brightness = 0
	light.Parent = anchor
	local count = if isTouch then 4 else 7
	local steps = if isTouch then 6 else 9
	local bolts: { (Vector3, Vector3, Vector3, number, number, number, number, boolean) -> () } = {}
	for i = 1, count do
		local nodes: { Attachment } = {}
		local segments: { (number, number) -> () } = {}
		local fork = math.floor(steps * 0.5)
		for j = 1, steps + 4 do
			local node = Instance.new("Attachment")
			node.Parent = anchor
			nodes[j] = node
			if j > 1 then
				segments[j] = filament(anchor, nodes[if j == steps + 2 then fork else j - 1], node)
			end
		end
		local seed = i * 13.37
		bolts[i] = function(right, up, forward, t, power, inner, outer, inward)
			if power <= 0 then
				for _, segment in segments do
					segment(0, 0)
				end
				return
			end
			local phase = t * (if inward then 3.6 else 5.8) + seed
			local cycle = math.floor(phase)
			local age = phase - cycle
			local angle = i * 2.39996 + math.noise(seed, cycle) * 1.5 + t * 0.32
			local dir = right * math.cos(angle) + up * math.sin(angle)
			local normal = up * math.cos(angle) - right * math.sin(angle)
			local reach = math.max(0, outer - inner) * (0.78 + 0.26 * math.sin(seed + cycle))
			local width = power * (0.149 + 0.042 * math.sin(seed)) * (1 - age ^ 2) * (if inward then 0.6 else 1)
			local prev = width
			for j = 1, steps + 1 do
				local u = (j - 1) / steps
				local f = if inward then 1 - u else u
				local jitter = math.noise(seed, j * 0.67, cycle + age * 0.32)
				local radial = inner + reach * f
				nodes[j].Position = dir * radial
					+ normal * (reach * jitter * 0.28 * f ^ 0.4)
					+ forward * (radial * math.sin(seed) * 0.38)
				local w = width * (1 - u) ^ 0.72 * (1 + jitter * 0.65)
				if j > 1 then
					segments[j](prev, w)
				end
				prev = w
			end
			for k = 1, 3 do
				local j = steps + 1 + k
				nodes[j].Position = nodes[fork].Position
					+ (
							dir * (if inward then -1 else 1) * k
							+ normal * ((if i % 2 == 0 then -1 else 1) * k + math.noise(seed, k, cycle) * 1.8)
						)
						* reach
						* 0.087
				segments[j](width * (4 - k) * 0.12, width * (3 - k) * 0.12)
			end
		end
	end
	local visible = false
	local function hide()
		if not visible then
			return
		end
		visible = false
		light.Brightness = 0
		for _, bolt in bolts do
			bolt(UP, UP, UP, 0, 0, 0, 0, false)
		end
	end
	local function update(
		origin: Vector3,
		cam: CFrame,
		forceDir: Vector3,
		t: number,
		strength: number,
		inner: number,
		outer: number,
		reduced: boolean,
		inward: boolean
	)
		if strength < 0.015 or outer <= inner then
			hide()
			return
		end
		visible = true
		anchor.Position = origin
		light.Brightness = strength * (if reduced then 0.25 else 1.65)
		for i, bolt in bolts do
			local power = if reduced and i > 2 then 0 else strength
			bolt(cam.RightVector, cam.UpVector, cam.LookVector + forceDir * 0.45, t, power, inner, outer, inward)
		end
	end
	return update, hide
end

-- REALISTIC MULTI-LAYER BLACK FLASH EXPLOSION DOME + VOID CORE + ENERGY PILLAR + RAZOR SHARDS
type ShardItem = {
	part: Part,
	dir: Vector3,
	speed: number,
	spin: Vector3,
	isInk: boolean,
}

local function createBlackFlashExplosion(folder: Folder, isTouch: boolean)
	-- Layer 1: Pitch-black obsidian void core (implodes/expands cleanly)
	local voidCore = createAnchor(folder, "BFVoidCore")
	voidCore.Shape = Enum.PartType.Ball
	voidCore.Material = Enum.Material.SmoothPlastic
	voidCore.Color = COLOR_INK

	-- Layer 2: Blazing scarlet ForceField spatial distortion dome (Fresnel rim glow, transparent center!)
	local crimsonDome = createAnchor(folder, "BFCrimsonDome")
	crimsonDome.Shape = Enum.PartType.Ball
	crimsonDome.Material = Enum.Material.ForceField
	crimsonDome.Color = COLOR_CRIMSON_HOT

	-- Layer 3: Outer white-hot ForceField pressure wave sphere
	local whiteDome = createAnchor(folder, "BFWhiteDome")
	whiteDome.Shape = Enum.PartType.Ball
	whiteDome.Material = Enum.Material.ForceField
	whiteDome.Color = COLOR_WHITE_HOT

	-- Layer 4: Vertical crimson-black spatial rupture pillar erupting skyward out of the bisected monster
	local pillarRim = createAnchor(folder, "BFPillarRim")
	pillarRim.Shape = Enum.PartType.Cylinder
	pillarRim.Material = Enum.Material.Neon
	pillarRim.Color = COLOR_CRIMSON_HOT

	local pillarCore = createAnchor(folder, "BFPillarCore")
	pillarCore.Shape = Enum.PartType.Cylinder
	pillarCore.Material = Enum.Material.SmoothPlastic
	pillarCore.Color = COLOR_INK

	-- Layer 5: Razor-sharp flying crimson & pitch-black energy shards (zero blocky studs!)
	local shardCount = if isTouch then 14 else 26
	local shards: { ShardItem } = {}
	for i = 1, shardCount do
		local theta = TAU * i / shardCount + 0.3 * math.sin(i * 9)
		local elev = 0.25 + 0.72 * ((i * 7) % 10) / 10
		local dir = Vector3.new(math.cos(theta) * (1 - elev * 0.5), elev, math.sin(theta) * (1 - elev * 0.5)).Unit
		local isInk = (i % 2 == 0)
		local p = createAnchor(folder, `BFShard_{i}`)
		p.Material = if isInk then Enum.Material.SmoothPlastic else Enum.Material.Neon
		p.Color = if isInk then COLOR_INK elseif i % 3 == 0 then COLOR_WHITE_HOT else COLOR_CRIMSON_HOT
		shards[i] = {
			part = p,
			dir = dir,
			speed = 18 + (i % 5) * 6.5,
			spin = Vector3.new((i % 3) - 1, (i % 5) - 2, 1) * 5,
			isInk = isInk,
		}
	end

	local visible = false
	local function hideAll()
		if not visible then
			return
		end
		visible = false
		voidCore.Transparency = 1
		crimsonDome.Transparency = 1
		whiteDome.Transparency = 1
		pillarRim.Transparency = 1
		pillarCore.Transparency = 1
		for _, sh in shards do
			sh.part.Transparency = 1
		end
	end

	local function update(
		center: Vector3,
		age: number,
		dur: number,
		coreR: number,
		domeR: number,
		pillarH: number,
		reduced: boolean
	)
		if age < 0 or age >= dur then
			hideAll()
			return
		end
		visible = true
		local u = age / dur
		local pop = easeOutExpo(math.min(u * 2.6, 1))
		local fade = 1 - easeInCubic(u)

		-- Obsidian void core snaps big then collapses sharply inward
		local coreScale = if u < 0.22 then easeOutCubic(u / 0.22) else (1 - easeInCubic((u - 0.22) / 0.78))
		local cD = math.max(0.2, coreR * 2 * coreScale)
		voidCore.Size = Vector3.new(cD, cD, cD)
		voidCore.CFrame = CFrame.new(center)
		voidCore.Transparency = if coreScale < 0.05 then 1 else (1 - coreScale * 0.96)

		-- Blazing crimson ForceField distortion dome
		local d1 = math.max(0.5, domeR * 2 * (0.15 + 0.85 * pop))
		crimsonDome.Size = Vector3.new(d1, d1, d1)
		crimsonDome.CFrame = CFrame.new(center) * CFrame.Angles(u * 2.2, u * 3.1, 0)
		crimsonDome.Transparency = 1 - fade * (if reduced then 0.12 else 0.23)

		-- Faster outer white-hot shock sphere
		local uWhite = math.min(u * 1.45, 1)
		local d2 = math.max(0.5, domeR * 2.35 * easeOutCubic(uWhite))
		whiteDome.Size = Vector3.new(d2, d2, d2)
		whiteDome.CFrame = CFrame.new(center)
		whiteDome.Transparency = 1 - (1 - uWhite) * (1 - uWhite) * (if reduced then 0.06 else 0.15)

		-- Upward crimson-black spatial rupture pillar (Roblox Cylinder axis is X -> rotate Z by 90 deg)
		local pFade = 1 - easeInCubic(math.min(u * 1.35, 1))
		local h = math.max(0.5, pillarH * easeOutQuart(math.min(u * 2.2, 1)))
		local pw = (0.6 + coreR * 0.72) * pFade
		local pCF = CFrame.new(center + UP * (h * 0.42)) * CFrame.Angles(0, 0, math.pi * 0.5)
		pillarRim.Size = Vector3.new(h, pw * 1.9, pw * 1.9)
		pillarRim.CFrame = pCF
		pillarRim.Transparency = 1

		pillarCore.Size = Vector3.new(h * 1.02, pw * 0.92, pw * 0.92)
		pillarCore.CFrame = pCF
		pillarCore.Transparency = 1

		-- Ballistic razor shards ripping radially outward
		local drag = 1 - math.exp(-age * 2.6)
		for _, sh in shards do
			local dist = sh.speed * drag * 0.58
			local pos = center + sh.dir * dist - UP * (14 * age * age)
			local sLen = (0.85 + 1.45 * fade) * (if sh.isInk then 1.1 else 0.9)
			local sW = 0.14 + 0.14 * fade
			sh.part.Size = Vector3.new(sW, sW, sLen)
			sh.part.CFrame = CFrame.lookAt(pos, pos + sh.dir - UP * (age * 1.8))
			sh.part.Transparency = 1 - fade * (if reduced then 0.55 else 0.95)
		end
	end

	return update, hideAll
end

-- Hollow translucent Beam shockwave ring
local function createShockwaveRing(folder: Folder, color: Color3)
	local hub = createAnchor(folder, "ShockwaveHub")
	local nodes: { Attachment } = {}
	local arcs: { Beam } = {}
	for i = 1, 4 do
		local node = Instance.new("Attachment")
		node.Parent = hub
		nodes[i] = node
	end
	for i = 1, 4 do
		local arc = Instance.new("Beam")
		arc.Attachment0 = nodes[i]
		arc.Attachment1 = nodes[i % 4 + 1]
		arc.FaceCamera = true
		arc.Segments = 14
		arc.LightEmission = 0.75
		arc.Color = ColorSequence.new(color)
		arc.Enabled = false
		arc.Parent = hub
		arcs[i] = arc
	end
	return function(planeCF: CFrame, progress: number, maxRadius: number, maxWidth: number)
		local x = math.clamp(progress, 0, 1)
		local active = x > 0 and x < 1
		if active then
			hub.CFrame = planeCF
		end
		local radius = 0.8 + maxRadius * easeOutCubic(x)
		for i, arc in arcs do
			arc.Enabled = active
			if active then
				local a = TAU * i / 4
				nodes[i].CFrame = CFrame.Angles(0, -a, 0)
					* CFrame.new(radius, 0, 0)
					* CFrame.Angles(0, -math.pi * 0.5, 0)
				arc.CurveSize0 = radius * 0.552285
				arc.CurveSize1 = arc.CurveSize0
				local w = maxWidth * (1 - x) ^ 1.6
				arc.Width0 = w
				arc.Width1 = w
				arc.Transparency = NumberSequence.new(0.08 + 0.92 * x * x)
			end
		end
	end
end

-- Force-vector directional motion streaks (tapered light)
type StreakPair = {
	anchor: Part,
	tail: Attachment,
	tip: Attachment,
	draw: (number, number) -> (),
	offsetRight: number,
	offsetUp: number,
	speedMult: number,
	lenMult: number,
}

local function createForceStreaks(folder: Folder, isTouch: boolean)
	local count = if isTouch then 8 else 12
	local list: { StreakPair } = {}
	for i = 1, count do
		local angle = TAU * (i - 0.5) / count
		local ringR = 1.0 + (i % 3) * 0.85
		local anchor = createAnchor(folder, "Slipstream")
		local tail = Instance.new("Attachment")
		local tip = Instance.new("Attachment")
		tail.Parent = anchor
		tip.Parent = anchor
		list[i] = {
			anchor = anchor,
			tail = tail,
			tip = tip,
			draw = filament(anchor, tail, tip),
			offsetRight = math.cos(angle) * ringR,
			offsetUp = math.sin(angle) * ringR * 0.82,
			speedMult = 0.72 + (i % 4) * 0.22,
			lenMult = 0.65 + (i % 3) * 0.30,
		}
	end

	local visible = false
	local function hideAll()
		if not visible then
			return
		end
		visible = false
		for _, s in list do
			s.draw(0, 0)
		end
	end

	local function update(
		origin: Vector3,
		forceDir: Vector3,
		sideAxis: Vector3,
		_camLook: Vector3,
		age: number,
		dur: number,
		length: number,
		reduced: boolean
	)
		if age < 0 or age >= dur then
			hideAll()
			return
		end
		visible = true
		local u = age / dur
		local fade = (1 - easeInCubic(u)) * (if reduced then 0.55 else 0.96)
		local travel = easeOutCubic(u)
		for _, s in list do
			local segLen = math.max(0.6, length * s.lenMult * (1 - 0.4 * u))
			local dist = 0.8 + length * 1.2 * travel * s.speedMult
			local center = origin
				+ forceDir * dist
				+ sideAxis * (s.offsetRight * (0.7 + 0.95 * travel))
				+ UP * (s.offsetUp * (0.7 + 0.90 * travel))
			s.anchor.Position = center
			s.tail.Position = forceDir * (-segLen * 0.5)
			s.tip.Position = forceDir * (segLen * 0.5) + UP * (s.offsetUp * 0.14 * travel)
			s.draw(0, fade * (0.035 + 0.045 * s.speedMult))
		end
	end

	return update, hideAll
end

-- Pose-accurate crimson/ink Hero Afterimages stamped strictly behind hero along lunge/pass-through vector
local GHOST_PART_NAMES: { [string]: boolean } = {
	Head = true,
	UpperTorso = true,
	LowerTorso = true,
	Torso = true,
	RightUpperArm = true,
	RightLowerArm = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	["Right Arm"] = true,
	["Left Arm"] = true,
	["Right Leg"] = true,
	["Left Leg"] = true,
}

type GhostRig = {
	parts: { { src: BasePart, proxy: Part } },
	stampedAt: number,
	duration: number,
	active: boolean,
}

local function createHeroAfterimages(folder: Folder, character: Model, isTouch: boolean)
	local ghostCount = if isTouch then 3 else 5
	local sources: { BasePart } = {}
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and GHOST_PART_NAMES[child.Name] then
			table.insert(sources, child)
		end
	end

	local ghosts: { GhostRig } = {}
	for g = 1, ghostCount do
		local parts: { { src: BasePart, proxy: Part } } = {}
		local tint = if g % 2 == 1 then COLOR_GHOST_NEAR else COLOR_GHOST_FAR
		for _, src in sources do
			local p = createAnchor(folder, `Ghost_{g}_{src.Name}`)
			p.Size = src.Size * 0.96
			p.Material = Enum.Material.Neon
			p.Color = tint
			p.Transparency = 1
			table.insert(parts, { src = src, proxy = p })
		end
		ghosts[g] = { parts = parts, stampedAt = -10, duration = 0.28, active = false }
	end

	local nextIdx = 1
	local function stamp(nowT: number, shift: Vector3, dur: number?)
		local g = ghosts[nextIdx]
		nextIdx = (nextIdx % ghostCount) + 1
		g.stampedAt = nowT
		g.duration = dur or 0.28
		g.active = true
		for _, item in g.parts do
			if item.src.Parent then
				item.proxy.CFrame = item.src.CFrame + shift
			end
		end
	end

	local function update(nowT: number, noVfx: boolean, reduced: boolean)
		for _, g in ghosts do
			if not g.active then
				continue
			end
			local age = nowT - g.stampedAt
			if noVfx or age < 0 or age >= g.duration then
				g.active = false
				for _, item in g.parts do
					item.proxy.Transparency = 1
				end
			else
				local u = age / g.duration
				local alpha = (1 - u) * (1 - u) * (if reduced then 0.35 else 0.62)
				local tr = 1 - alpha
				for _, item in g.parts do
					item.proxy.Transparency = tr
				end
			end
		end
	end

	return stamp, update
end

-- =============================================================================
-- MAIN ENTRYPOINT (EXACT CONTEXT CONTRACT PRESERVED)
-- =============================================================================

type Context = {
	gui: ScreenGui,
	char: Model,
	root: BasePart,
	enemy: Model?,
	camera: Camera,
	weapon: any,
	target: Vector3,
	contact: Vector3,
	land: Vector3,
	axis: Vector3,
	side: Vector3,
	maid: any,
	audio: any,
	fx: any,
	monsters: any,
	alive: () -> boolean,
}

function Duel.play(c: Context)
	local cam, root, enemy = c.camera, c.root, c.enemy
	local savedRootCF = root.CFrame
	local savedCamCF, baseFov, baseFocus, baseCamType = cam.CFrame, cam.FieldOfView, cam.Focus, cam.CameraType
	local savedHome = if enemy then enemy:GetPivot() else CFrame.new(c.target)
	local stageLift = Vector3.new(0, 420, 0)
	local entryCF = savedCamCF + stageLift
	local landPos = c.land + stageLift
	local targetPos = c.target + stageLift
	local contactPos = c.contact + stageLift
	local home = savedHome + stageLift
	local foeFacing = CFrame.lookAt(Vector3.zero, c.axis)
	local heroFacing = CFrame.lookAt(Vector3.zero, -c.axis)
	local passDir = -c.axis
	local depth = math.max(0, (contactPos - targetPos):Dot(c.axis))
	local groundY = landPos.Y - 2.85
	local isTouch = UserInputService.TouchEnabled

	local folder = Instance.new("Folder")
	folder.Name = "SecretDuel"
	folder.Parent = workspace

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "BlackFlashGrade"
	grade.Parent = cam

	local updateImpactUI, destroyImpactUI = createImpactOverlay(c.gui, isTouch)
	local applyPose, releasePose = createHeroPoseDriver(c.char)

	local rig = if enemy then MonsterRig.ExtractHandles(enemy) else nil
	local savedMotors: { [Motor6D]: CFrame } = {}
	if rig then
		for _, slot in rig.AllMotors do
			savedMotors[slot.Motor] = slot.Motor.Transform
		end
	end
	local function driveMonsterMotor(slot: MonsterRig.MotorSlot, cf: CFrame)
		local motor = slot.Motor
		motor.Transform = (savedMotors[motor] or CFrame.identity) * cf
	end

	local closed = false
	local function cleanup()
		if closed then
			return
		end
		closed = true
		destroyImpactUI()
		grade:Destroy()
		folder:Destroy()
		for motor, cf in savedMotors do
			if motor.Parent then
				motor.Transform = cf
			end
		end
		releasePose()
		c.fx:SetWeaponTrailEnabled(c.char, false)
		if root.Parent then
			root.CFrame = savedRootCF
		end
		if enemy and enemy.Parent then
			enemy:SetAttribute("DuelCounter", nil)
			enemy:SetAttribute("DuelFrame", nil)
			enemy:PivotTo(savedHome)
		end
		cam.CameraType = baseCamType
		cam.CFrame = savedCamCF
		cam.FieldOfView = baseFov
		cam.Focus = baseFocus
	end
	c.maid:GiveTask(cleanup)
	c.maid:GiveTask(grade)
	local cinematic = SecretCinematic.new(folder, Vector3.new(landPos.X, groundY, landPos.Z), c.axis, c.side)
	local anchor = createAnchor(folder, "Seals")
	local marks: { (Vector3, number) -> () } = {}
	for i = 1, 5 do
		local start = Instance.new("Attachment")
		start.Parent = anchor
		local tip = Instance.new("Attachment")
		tip.Parent = anchor
		local draw = filament(anchor, start, tip)
		local theta = i * 2.399
		local delta = UP * math.sin(theta) + c.axis * math.cos(theta)
		marks[i] = function(pos, power)
			start.Position = pos + delta * 0.07
			tip.Position = pos + delta * (1.3 + i * 0.17) + UP * 0.18
			draw(power * 0.11, 0)
		end
	end
	-- World-space VFX systems
	local updateLightning, hideLightning = createForkedBlackFlashLightning(folder, isTouch)
	local updateSlashArc, hideSlashArc = createBladeSlashArc(folder)
	local updateSpatialTear, hideSpatialTear = createSpatialTear(folder)
	local updateExplosion, hideExplosion = createBlackFlashExplosion(folder, isTouch)
	local updateStreaks, hideStreaks = createForceStreaks(folder, isTouch)
	local stampGhost, updateGhosts = createHeroAfterimages(folder, c.char, isTouch)
	local impactRing = createShockwaveRing(folder, COLOR_WHITE_HOT)
	local floorRing = createShockwaveRing(folder, COLOR_CRIMSON_HOT)
	local crossRing = createShockwaveRing(folder, COLOR_CRIMSON_NEON)

	-- Root Colossus (chick) special floor roots
	local isColossus = enemy ~= nil
		and (enemy:GetAttribute("SpeciesId") == "chick" or enemy.Name == "VoxelMonster_chick")
	local updateRoots = if isColossus
		then createRootFan(folder, Vector3.new(landPos.X, groundY, landPos.Z), c.axis, c.side)
		else nil

	-- Rim/Silhouette Highlights for graphic Impact Frames & rim-lit combat readability
	local silhouettes: { Highlight } = {}
	local function addSilhouette(actor: Model)
		local hl = Instance.new("Highlight")
		hl.Enabled = false
		hl.Adornee = actor
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = COLOR_INK
		hl.FillTransparency = 1
		hl.OutlineColor = COLOR_CRIMSON_HOT
		hl.OutlineTransparency = 0
		hl.Parent = folder
		table.insert(silhouettes, hl)
	end
	addSilhouette(c.char)
	if enemy then
		addSilhouette(enemy)
	end

	-- Afterimage stamp schedule (Act 1/2 blitzes + 5-ghost Pass-Through blitz!)
	local ghostStamps: { { at: number, shift: number, dur: number } } = {
		{ at = 0.65, shift = 0.6, dur = 0.22 },
		{ at = 3.20, shift = 0.5, dur = 0.24 },
		{ at = 3.92, shift = 0.6, dur = 0.22 },
		{ at = 6.70, shift = 0.8, dur = 0.34 },
		{ at = 6.78, shift = 0.8, dur = 0.34 },
		{ at = 6.86, shift = 0.8, dur = 0.36 },
		{ at = 6.96, shift = 0.8, dur = 0.36 },
		{ at = 7.05, shift = 0.7, dur = 0.32 },
	}
	local nextGhostIdx = 1
	local nextStrikeIdx = 1
	local nextBlastIdx = 1

	local drawCues: { { at: number, whoosh: boolean } } = {
		{ at = 0.52, whoosh = true },
		{ at = 1.22, whoosh = false },
		{ at = 3.15, whoosh = true },
		{ at = 3.95, whoosh = false },
		{ at = 4.60, whoosh = false },
		{ at = 6.65, whoosh = true },
		{ at = 9.05, whoosh = false }, -- chiburi blade flick
	}
	local nextDrawIdx = 1
	local parryFired = false
	local monsterSlammed = false
	local trailOn = false

	local function toWorldOffset(v: Vector3): Vector3
		return c.axis * v.X + UP * v.Y + c.side * v.Z
	end

	local playhead = 0
	local lastStrike: StrikeBeat? = nil
	local lastStrikeAt = -math.huge
	local lastStrikePos = contactPos + UP * 1.2

	local lastBlast: BlastStage? = nil
	local lastBlastAt = -math.huge
	local lastBlastPos = targetPos + UP * 2.0

	-- Unified active Impact Frame state (hitch-proof: frame 0 always fires on exact trigger frame!)
	local impactStartAt = -math.huge
	local impactTotalFrames = 0
	local impactSlashDeg = -18
	local impactShowBisect = false
	local lastShakeAt = -math.huge
	local lastShakeAmp = 0
	local lastShakeDur = 0.16

	while c.alive() do
		local dt = RunService.RenderStepped:Wait()
		if not c.alive() or not root.Parent then
			break
		end

		playhead += math.min(dt, 1 / 30)
		local frame = math.min(540, playhead * 30)
		local t = sampleClock(frame)
		local reduced = c.gui:GetAttribute("ReduceFlash") == true
		local noVfx = c.gui:GetAttribute("SecretDuelNoVFX") == true
		local impactTriggeredNow = false

		-- 1. Hero full-body pose & world placement
		local pose = sampleHeroPose(t)
		if frame >= 230 and frame < 306 then
			if frame < 255 then
				pose =
					lerpBodyPose(sampleHeroPose(sampleClock(230)), POSE_AERIAL_OVERHEAD, smoothstep((frame - 230) / 25))
			elseif frame < 270 then
				pose = lerpBodyPose(POSE_AERIAL_OVERHEAD, POSE_HELM_SPLITTER_HIT, easeInQuart((frame - 255) / 15))
			else
				pose = lerpBodyPose(POSE_HELM_SPLITTER_HIT, POSE_IAIDO_COIL, smoothstep((frame - 273) / 33))
			end
		end
		local breathe = math.sin(t * 2.8) * (if t > 8.8 then 1 else 0.25)
		applyPose(pose, breathe)

		local heroLocal = sampleHeroOffset(t)
		if frame < 54 then
			heroLocal += Vector3.new(0, -0.52, 1.9) * bell(frame, 18, 51)
		end
		if frame >= 148 and frame < 306 then
			local jump = if frame >= 235 and frame <= 270 then 6 * math.sin((frame - 235) / 35 * math.pi) else 0
			heroLocal = Vector3.new(heroLocal.X, jump + math.max(0, heroLocal.Y * 0.10), heroLocal.Z)
			if frame >= 270 then
				heroLocal = Vector3.new(heroLocal.X, 0.24 * (306 - frame) / 36, heroLocal.Z)
			end
		end
		local heroPos = landPos + toWorldOffset(heroLocal) - UP * pose.pelvisDrop
		local dashPitch = -0.18 * bell(t, 0.35, 0.85) - 0.28 * bell(t, 6.65, 7.12)
		local leapPitch = 0.25 * bell(t, 2.85, 3.45) - 0.22 * bell(t, 5.00, 5.60)
		local spinYaw = TAU * smoothstep(clamp01((t - 0.96) / 0.42)) -- fiery 360° pivot into Beat 2!
		root.CFrame = CFrame.new(heroPos) * heroFacing * CFrame.Angles(dashPitch + leapPitch, spinYaw, 0)

		-- 2. Monster kinematics & articulated rig reaction
		local foeLocal, foePitch, foeYaw, foeRoll, counter = sampleMonsterKinematics(t)
		local foePos = home.Position + toWorldOffset(foeLocal)
		if frame < 54 then
			foePos += c.axis * 3.6 * bell(frame, 14, 53)
		end
		if frame >= 270 and frame < 306 then
			foePos = home.Position - UP * 0.8 * bell(frame, 270, 305)
		end
		if frame >= 365 and frame < 396 then
			foePos += c.axis * 2.5 * bell(frame, 365, 396)
		end
		local foeCF = CFrame.new(foePos)
			* home.Rotation:Lerp(foeFacing, smoothstep(t / 0.35))
			* CFrame.Angles(foePitch, foeYaw, foeRoll)

		if enemy and enemy.Parent then
			if frame > 448 then
				foeCF = CFrame.new(home.Position - UP * 120)
			end
			enemy:SetAttribute("DuelCounter", counter)
			enemy:SetAttribute("DuelFrame", foeCF)
			enemy:PivotTo(foeCF)
		end

		if rig then
			local fade = smoothstep(t / 0.16) * smoothstep((DURATION - t) / 0.40)
			local blastAir = bell(t, 7.62, 8.74)
			local stun = smoothstep(clamp01((t - 8.70) / 0.35))
			for _, slot in rig.Legs do
				local s = slot.SideX
				local flail = math.sin(t * 20 + s) * 0.52 * blastAir
				local step = math.sin(t * 11) * 0.30 * math.abs(counter) * s
				driveMonsterMotor(
					slot,
					CFrame.Angles(
						(step + flail - 0.38 * stun) * fade,
						0,
						s * fade * (0.16 * math.abs(counter) + 0.22 * stun)
					)
				)
			end
			for _, slot in rig.Arms do
				local s = slot.SideX
				local pitch = 0.24 + 0.65 * counter - 0.95 * blastAir - 0.68 * stun
				driveMonsterMotor(
					slot,
					CFrame.Angles(
						pitch * fade,
						-0.25 * s * counter * fade,
						-s * fade * (0.20 + 0.55 * blastAir + 0.38 * stun)
					)
				)
			end
			for _, slot in rig.Wings do
				local flap = math.sin(t * 9.5 - slot.ChainDepth * 0.5)
				driveMonsterMotor(
					slot,
					CFrame.Angles(
						-0.24 * math.abs(counter) * fade,
						0,
						slot.SideX * fade * (0.40 * flap + 0.62 * blastAir)
					)
				)
			end
			for _, slot in rig.Tails do
				local lag = t - 0.10 * slot.ChainDepth
				driveMonsterMotor(
					slot,
					CFrame.Angles(0.28 * blastAir * fade, fade * (0.36 * math.sin(lag * 6.5) - 0.48 * counter), 0)
				)
			end
		end

		-- Root Colossus (chick) floor roots on clashes & pass-through
		if updateRoots then
			local rootDt = -1
			if enemy and enemy.Parent then
				if t >= 0.55 and t <= 1.55 then
					rootDt = t - 0.85
				elseif t >= 1.80 and t <= 2.75 then
					rootDt = t - 2.15
				elseif t >= 3.85 and t <= 4.75 then
					rootDt = t - 4.20
				elseif t >= 6.55 and t <= 7.55 then
					rootDt = t - 6.92
				end
			end
			updateRoots(rootDt)
		end

		-- 3. Weapon trail synced to all active slash windows
		local cutting = not noVfx
			and (
				(t >= 0.55 and t <= 1.65)
				or (t >= 3.15 and t <= 5.08)
				or (t >= 6.65 and t <= 7.35)
				or (t >= 9.02 and t <= 9.34)
			)
		if cutting ~= trailOn then
			trailOn = cutting
			c.fx:SetWeaponTrailEnabled(c.char, trailOn)
		end

		-- 4. Pose-accurate hero afterimages
		while nextGhostIdx <= #ghostStamps and t >= ghostStamps[nextGhostIdx].at do
			local gs = ghostStamps[nextGhostIdx]
			nextGhostIdx += 1
			if not noVfx then
				stampGhost(t, c.axis * gs.shift, gs.dur)
			end
		end
		updateGhosts(t, noVfx, reduced)

		-- 5. Blade draw & whoosh audio cues
		while nextDrawIdx <= #drawCues and t >= drawCues[nextDrawIdx].at do
			local dc = drawCues[nextDrawIdx]
			nextDrawIdx += 1
			c.audio:PlayBlade(c.weapon.Id, "Draw")
			if dc.whoosh then
				c.audio:Play2D("WindWhoosh", 1.22, 0.56)
			end
		end

		-- Guard parry clash sparks at 2.15s
		if not parryFired and t >= 2.15 then
			parryFired = true
			c.audio:PlayBlade(c.weapon.Id, "Hunt")
			c.audio:Play2D("EggCrack", 1.25, 0.65)
			if not noVfx then
				c.fx:SpawnHitSparks(heroPos + passDir * 1.4 + UP * 1.1, COLOR_WHITE_HOT, if isTouch then 8 else 14)
				c.fx:SpawnDustRockBurst(Vector3.new(heroPos.X, groundY, heroPos.Z), 0.95)
			end
		end

		-- 6. Trigger Sword Strike Beats (1..6, including Pass-Through Bisect at 6.92s!)
		local midContact = heroPos:Lerp(foePos + UP * 1.4, 0.56)
		local liveContact = Vector3.new(midContact.X, math.max(groundY + 1.8, midContact.Y), midContact.Z)

		if nextStrikeIdx <= #STRIKES and t >= STRIKES[nextStrikeIdx].at then
			local st = STRIKES[nextStrikeIdx]
			nextStrikeIdx += 1
			lastStrike = st
			lastStrikeAt = t
			lastStrikePos = if st.passThrough then (foePos + UP * 1.8) else liveContact

			impactStartAt = t
			impactTotalFrames = 0
			impactSlashDeg = math.deg(st.arcTilt) * 0.45
			impactShowBisect = st.passThrough or st.id == 5
			impactTriggeredNow = true

			lastShakeAt = t
			lastShakeAmp = st.shakeAmp
			lastShakeDur = if st.passThrough then 0.14 else 0.09

			c.audio:PlayBlade(c.weapon.Id, "Hunt")
			if st.passThrough then
				c.audio:Play2D("EggCrack", 0.62, 0.95)
				c.audio:Play2D("WindWhoosh", 1.38, 0.72)
			elseif st.id == 3 or st.id == 5 then
				c.audio:Play2D("HeroLand", 0.85, 0.72)
			end

			if enemy and enemy.Parent then
				c.monsters:ReactToHit(enemy)
			end

			if not noVfx then
				local sparks = if isTouch then st.sparkMob else st.sparkPC
				c.fx:SpawnHitSparks(lastStrikePos, COLOR_CRIMSON_HOT, sparks)
				c.fx:SpawnSlashArc(
					CFrame.new(lastStrikePos) * heroFacing * CFrame.Angles(0, 0, st.arcTilt),
					COLOR_CRIMSON_DARK,
					COLOR_CRIMSON_HOT,
					if st.passThrough then 2.4 else 1.55,
					false
				)
				if st.id == 3 then
					c.fx:SpawnDustRockBurst(Vector3.new(lastStrikePos.X, groundY, lastStrikePos.Z), 1.15)
				elseif st.passThrough then
					c.fx:PlayVoidVignettePulse(if reduced then 0.22 else 0.58)
				end
			end
		end

		-- 7. Trigger 3-Stage Realistic Black Flash Detonations (7.62s, 7.98s, 8.32s)
		if nextBlastIdx <= #BLASTS and t >= BLASTS[nextBlastIdx].at then
			local bl = BLASTS[nextBlastIdx]
			nextBlastIdx += 1
			lastBlast = bl
			lastBlastAt = t
			lastBlastPos = home.Position + toWorldOffset(bl.offsetLocal) + UP * 1.4

			impactStartAt = t
			impactTotalFrames = bl.impactFrames
			impactSlashDeg = if bl.id == 2 then 18 else -14
			impactShowBisect = true
			impactTriggeredNow = true

			lastShakeAt = t
			lastShakeAmp = bl.shakeAmp
			lastShakeDur = 0.14

			c.audio:Play2D("HeroLand", 0.56 + bl.id * 0.06, 1.0)
			c.audio:Play2D("EggCrack", 0.68, 0.88)
			if bl.id == 3 then
				c.audio:Play2D("LandRumble", 0.62, 0.92)
			end
			if enemy and enemy.Parent then
				c.monsters:ReactToHit(enemy)
			end
			if not noVfx then
				local sparks = if isTouch then bl.sparkMob else bl.sparkPC
				c.fx:SpawnHitSparks(lastBlastPos, if bl.id == 2 then COLOR_WHITE_HOT else COLOR_CRIMSON_HOT, sparks)
				c.fx:SpawnDustRockBurst(Vector3.new(lastBlastPos.X, groundY, lastBlastPos.Z), 1.15)
				c.fx:PlayVoidVignettePulse(if reduced then 0.25 else 0.72)
			end
		end

		if not monsterSlammed and t >= 8.74 then
			monsterSlammed = true
			c.audio:Play2D("LandRumble", 0.75, 0.72)
			if not noVfx then
				c.fx:SpawnDustRockBurst(Vector3.new(foePos.X, groundY, foePos.Z), 1.2)
			end
		end

		-- 8. Dynamic Anime Camera Choreography (tight visceral combat -> dramatic iaido push -> iconic exit framing!)
		local framing = math.max(1, cam.ViewportSize.Y / math.max(1, cam.ViewportSize.X) * 1.18)
		local aim: Vector3
		local eye: Vector3
		local camRoll = 0.038 * math.sin(t * 2)
		local targetFov = 46
		local focus = heroPos:Lerp(foePos, 0.5) + UP * 0.35
		local distance = 10.8 + depth * 0.28 + (heroPos - foePos).Magnitude * 0.48
		local orbit = 0.58 * math.cos(t * 1.71)
		aim = focus
		eye = aim
			+ (c.side * math.cos(orbit) + c.axis * math.sin(orbit)) * distance * framing
			+ UP * (1.45 + 3 * bell(frame, 95, 166) + 6 * bell(frame, 230, 271))
		if frame >= 306 and frame < 369 then
			local u = smoothstep((frame - 306) / 63)
			aim = heroPos + UP * 0.45 + c.axis * 0.26
			eye = aim + (c.side * 5.8 - c.axis * (4.8 - 3 * u)) * framing + UP * (1.7 - 1.85 * u)
			targetFov = 50 - 8 * u
		elseif frame >= 369 and frame < 408 then
			aim = home.Position + c.axis * 3
			eye = aim + c.side * (22 - 0.06 * (frame - 369)) * framing + UP * 1.2
			targetFov = 43
		elseif frame >= 408 then
			local u = smoothstep((frame - 408) / 85)
			local finish = smoothstep((frame - 491) / 49)
			aim = home.Position:Lerp(heroPos, 0.57 + finish * 0.4) + UP * 0.5
			eye = aim + (c.side * (13 + 3 * u - 8 * finish) - c.axis * (8 + u * 2)) * framing + UP * (1.1 + 1.8 * u)
			targetFov = 44 + 5 * bell(frame, 443, 475) - 6 * finish
			camRoll = 0
		end
		-- Micro-shake (bounded & strictly off when ReduceFlash or NoVFX is active)
		local shakeVec = Vector3.zero
		local shakeRoll = 0
		if not reduced and not noVfx then
			local sAge = t - lastShakeAt
			if sAge >= 0 and sAge < lastShakeDur then
				local decay = (1 - sAge / lastShakeDur) ^ 2 * lastShakeAmp
				shakeVec = (c.side * math.sin(t * 165) + UP * math.cos(t * 195)) * decay
				shakeRoll = math.sin(t * 138) * 0.055 * decay
			end
		end

		local entryBlend = 1
		local goalCamCF = CFrame.lookAt(eye + shakeVec, aim) * CFrame.Angles(0, 0, camRoll + shakeRoll)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = entryCF:Lerp(goalCamCF, entryBlend)
		cam.Focus = CFrame.new(aim)
		cam.FieldOfView = lerpn(baseFov, targetFov, entryBlend)
		cinematic(frame / 30, heroPos, foePos, reduced)
		anchor.Position = foePos + c.side * 1.65
		for i, draw in marks do
			local power = if t >= STRIKES[i].at
					and frame < 446
					and not noVfx
				then 0.5 + bell(frame, 426, 444) * 1.65
				else 0
			draw(Vector3.zero, power)
		end
		-- 9. Synchronized Impact Frames + 3D Blade Arcs + Spatial Tear + 3-Stage Black Flash Explosions
		if noVfx then
			hideLightning()
			hideSlashArc()
			hideSpatialTear()
			hideExplosion()
			hideStreaks()
			updateImpactUI(false, 0, 0, false)
			impactRing(CFrame.identity, 0, 1, 0)
			floorRing(CFrame.identity, 0, 1, 0)
			crossRing(CFrame.identity, 0, 1, 0)
			grade.Contrast = 0
			grade.Saturation = 0
			grade.Brightness = 0
			grade.TintColor = COLOR_PURE_WHITE
			for _, hl in silhouettes do
				hl.Enabled = false
			end
		else
			-- A. Multi-frame Graphic Impact Frame evaluation (hitch-proof!)
			local impAge = t - impactStartAt
			local impDur = impactTotalFrames * FRAME_30
			local isImpactFrame = not reduced
				and impactTotalFrames > 0
				and (impactTriggeredNow or (impAge >= 0 and impAge < impDur))
			local impFrameIdx = if impactTriggeredNow then 0 else math.floor(math.max(0, impAge) / FRAME_30)
			if frame >= 438 and frame < 443 and not reduced then
				isImpactFrame = true
				impFrameIdx = math.floor(frame) - 438
				impactShowBisect = true
			end
			updateImpactUI(isImpactFrame, impFrameIdx, impactSlashDeg, impactShowBisect)

			-- B. 3D Curved Blade Slash Arc on every sword strike
			if lastStrike then
				local stAge = t - lastStrikeAt
				local stDur = if lastStrike.passThrough then 0.34 else 0.24
				local arcPlane = CFrame.new(lastStrikePos)
					* heroFacing
					* CFrame.Angles(0, lastStrike.arcYaw, lastStrike.arcTilt)
				updateSlashArc(arcPlane, stAge, stDur, lastStrike.arcRadius, lastStrike.arcSpan, reduced)
			else
				hideSlashArc()
			end

			-- C. Spatial Cut-Line Fissure slicing through monster from Pass-Through (6.88s) -> Detonation (7.95s)
			if t >= 6.88 and t <= 8.10 then
				local tearFade = if t < 7.62 then smoothstep((t - 6.88) / 0.14) else (1 - smoothstep((t - 7.62) / 0.48))
				local pulseW = 0.055 + 0.06 * math.abs(math.sin(t * 36)) + (if t >= 7.62 then 0.55 * tearFade else 0)
				updateSpatialTear(foePos + UP * 1.7, passDir, tearFade, 26, pulseW)
			else
				hideSpatialTear()
			end

			-- D. Multi-Stage Realistic Black Flash Explosions (7.62s, 7.98s, 8.32s)
			local blastEnergy = 0
			if lastBlast then
				local bAge = t - lastBlastAt
				updateExplosion(
					lastBlastPos,
					bAge,
					lastBlast.dur,
					lastBlast.coreRadius,
					lastBlast.domeRadius,
					lastBlast.pillarHeight,
					reduced
				)
				if bAge >= 0 and bAge < lastBlast.dur then
					blastEnergy = 1 - easeInCubic(bAge / lastBlast.dur)
				end
			else
				hideExplosion()
			end

			-- E. Forked 3D Black Flash Lightning (strikes, iaido focus convergence, and 3-stage detonations!)
			local boltStrength = 0
			local boltOrigin = lastStrikePos
			local boltInner = 1.2
			local boltOuter = 8.0
			local convergeMode = false

			if lastBlast and (t - lastBlastAt) < lastBlast.dur then
				local bAge = t - lastBlastAt
				boltStrength = 1 - easeInCubic(bAge / lastBlast.dur)
				boltOrigin = lastBlastPos
				boltInner = 1.4
				boltOuter = lastBlast.boltRadius * (0.40 + 0.60 * easeOutCubic(math.min(bAge / 0.16, 1)))
			elseif lastStrike and (t - lastStrikeAt) < (if lastStrike.passThrough then 0.72 else 0.34) then
				local sAge = t - lastStrikeAt
				local sDur = if lastStrike.passThrough then 0.72 else 0.34
				boltStrength = 1 - easeInCubic(sAge / sDur)
				boltOrigin = lastStrikePos
				boltInner = if lastStrike.passThrough then 1.5 else 1.15
				boltOuter = lastStrike.boltRadius * (0.45 + 0.55 * easeOutCubic(math.min(sAge / 0.12, 1)))
			elseif t >= 5.72 and t < 6.68 then
				-- Fierce Iaido blade-charge convergence crackle
				local ch = bell(t, 5.72, 6.68) * 0.78
				boltStrength = ch
				boltOrigin = heroPos + c.side * -0.8 + UP * 0.45
				boltInner = 0.25
				boltOuter = 3.6 * ch
				convergeMode = true
			elseif t >= 7.12 and t < 7.62 then
				-- Crackling spatial tension tearing out of the bisected monster before detonation!
				local tension = (t - 7.12) / 0.50
				boltStrength = 0.45 + 0.55 * tension
				boltOrigin = foePos + UP * 1.7
				boltInner = 0.8
				boltOuter = 5.5 + 6.5 * tension
			end

			if lastStrike and not lastBlast and frame < 412 then
				local age = (frame - ({ 54, 84, 180, 213, 270, 396 })[lastStrike.id])
				if age >= 0 and age < 16 then
					boltStrength = if age < 1 then 0 else 1.35 * (1 - smoothstep((age - 6) / 10))
					boltOuter = lastStrike.boltRadius * easeOutCubic(age / 5)
				end
			end
			if frame >= 412 and frame < 430 then
				boltStrength = 0.05
			end
			updateLightning(
				boltOrigin,
				cam.CFrame,
				passDir,
				t,
				boltStrength,
				boltInner,
				boltOuter,
				reduced,
				convergeMode
			)

			-- F. Force-vector streaks & hollow shockwave rings
			if lastBlast and (t - lastBlastAt) < 0.85 then
				local bAge = t - lastBlastAt
				local streakDir = (c.axis * 0.82 + UP * 0.57).Unit
				updateStreaks(lastBlastPos, streakDir, c.side, cam.CFrame.LookVector, bAge, 0.85, 20, reduced)
				local ringP = CFrame.lookAt(lastBlastPos, lastBlastPos + streakDir) * CFrame.Angles(math.pi * 0.5, 0, 0)
				impactRing(ringP, bAge / 0.55, lastBlast.domeRadius * 1.05, 1.05)
				floorRing(
					CFrame.new(lastBlastPos.X, groundY + 0.18, lastBlastPos.Z),
					bAge / 0.72,
					lastBlast.domeRadius * 1.25,
					1.1
				)
				crossRing(
					CFrame.new(lastBlastPos) * heroFacing * CFrame.Angles(0.52, 0, 0.74),
					(bAge - 0.04) / 0.65,
					lastBlast.domeRadius,
					0.85
				)
			elseif lastStrike and (t - lastStrikeAt) < (if lastStrike.passThrough then 0.52 else 0.30) then
				local sAge = t - lastStrikeAt
				local sDur = if lastStrike.passThrough then 0.52 else 0.30
				local sDir = if lastStrike.id == 5 then (passDir * 0.6 + UP * 0.8).Unit else passDir
				updateStreaks(
					lastStrikePos,
					sDir,
					c.side,
					cam.CFrame.LookVector,
					sAge,
					sDur,
					if lastStrike.passThrough then 22 else 11,
					reduced
				)
				local ringP = CFrame.lookAt(lastStrikePos, lastStrikePos + sDir) * CFrame.Angles(math.pi * 0.5, 0, 0)
				impactRing(
					ringP,
					sAge / sDur,
					if lastStrike.passThrough then 15 else 8.5,
					if lastStrike.passThrough then 0.95 else 0.55
				)
				floorRing(CFrame.identity, 0, 1, 0)
				crossRing(CFrame.identity, 0, 1, 0)
			else
				hideStreaks()
				impactRing(CFrame.identity, 0, 1, 0)
				floorRing(CFrame.identity, 0, 1, 0)
				crossRing(CFrame.identity, 0, 1, 0)
			end

			-- G. Multi-Frame ColorCorrection Impact Frames & Silhouette Rim Highlights
			local mood = math.max(boltStrength * 0.85, blastEnergy)
			if isImpactFrame then
				if impFrameIdx == 2 then
					grade.Contrast = 0.48
					grade.Saturation = -0.62
					grade.Brightness = -0.13
					grade.TintColor = Color3.fromRGB(255, 207, 192)
				elseif impFrameIdx == 0 then
					-- Frame A: Stark Pitch-Black & Pure-White Manga Impact Frame!
					grade.Contrast = 2.2
					grade.Saturation = -1.0
					grade.Brightness = 0.22
					grade.TintColor = COLOR_PURE_WHITE
				else
					-- Frame B: Blood-Crimson & Obsidian Negative Impact Frame!
					grade.Contrast = 1.85
					grade.Saturation = -0.35
					grade.Brightness = -0.14
					grade.TintColor = Color3.fromRGB(255, 58, 72)
				end
			else
				grade.Contrast = 0.22 * mood
				grade.Saturation = -0.45 * mood
				grade.Brightness = if reduced then -0.04 * mood else (0.06 * blastEnergy - 0.10 * bell(t, 5.65, 6.65))
				grade.TintColor = Color3.new(1, 1 - 0.26 * mood, 1 - 0.22 * mood)
			end

			local rimOn = isImpactFrame or (boltStrength > 0.20 and not convergeMode)
			for _, hl in silhouettes do
				hl.Enabled = rimOn
				if rimOn then
					if isImpactFrame then
						-- True graphic manga silhouette on the 1-3 impact frames ONLY!
						hl.FillColor = if impFrameIdx % 2 == 0 then COLOR_INK else COLOR_CRIMSON_DARK
						hl.FillTransparency = 0.08
						hl.OutlineColor = COLOR_PURE_WHITE
						hl.OutlineTransparency = 0
					else
						-- Rim-only highlight during normal frames -> character art 100% readable!
						hl.FillTransparency = 1
						hl.OutlineColor = COLOR_CRIMSON_HOT
						hl.OutlineTransparency = 1 - math.min(1, boltStrength * 1.25)
					end
				end
			end
		end

		if t >= DURATION then
			break
		end
	end

	cleanup()
end

return Duel
