--!strict
-- Lôi Ấn · Vực Gương. Frame numbers are authored at 30 Hz. Only the Hunt controller commits the result.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local SecretCinematic = require(script.Parent.VFX.SecretCinematic)
local MonsterRig = require(game.ReplicatedStorage.Shared.Voxels.MonsterRig)
local FPS = 30
local DURATION = 18
local END_FRAME = DURATION * FPS
local HITS = { 54, 84, 180, 213, 270, 396 }
local BLAST = 443
local FIRST_INK = 438
local UP = Vector3.yAxis
local TAU = math.pi * 2
local rgb = Color3.fromRGB
local RED = rgb(255, 13, 34)
local WHITE = rgb(255, 236, 204)
local INK = rgb(8, 5, 15)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local Duel = { DURATION = DURATION }
local function saturate(x: number): number
	return math.clamp(x, 0, 1)
end
local function seg(t: number, a: number, b: number): number
	local x = saturate((t - a) / (b - a))
	return x * x * (3 - 2 * x)
end
local function bell(f: number, a: number, b: number): number
	return math.sin(math.pi * saturate((f - a) / (b - a)))
end
local function track(f: number, keys: { { number } }): number
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if f <= b[1] then
			return a[2] + (b[2] - a[2]) * seg(f, a[1], b[1])
		end
	end
	return keys[#keys][2]
end
local function rad(deg: number): number
	return math.rad(deg)
end

type JointRef = {
	Name: string,
	Joint: Instance,
	IsConstraint: boolean,
}

type BodyPose = { [string]: number }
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

-- Solve the right-hand chain in character space. Preserve the wrist translation while steering the edge.
local function steer(joints: { [string]: JointRef }, tr: { [string]: CFrame }, goal: Vector3, weight: number)
	local hand = joints.RightGrip
	if not hand or not hand.Joint:IsA("Motor6D") then
		return
	end
	local motor = hand.Joint
	local cf = CFrame.identity
	for _, key in { "Root", "Waist", "RightShoulder", "RightElbow", "RightWrist" } do
		local ref = joints[key]
		if not ref then
			continue
		end
		local j = ref.Joint
		if j:IsA("Motor6D") then
			cf = cf * j.C0 * tr[key] * j.C1:Inverse()
		elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
			cf = cf * j.Attachment0.CFrame * tr[key] * j.Attachment1.CFrame:Inverse()
		end
	end
	local pivot = cf * motor.C0
	local delta = goal - pivot.Position
	if delta.Magnitude < 0.1 then
		return
	end
	local along = delta.Unit
	local edge = (if math.abs(along.Y) > 0.93 then Vector3.zAxis else UP):Cross(along).Unit
	local target = CFrame.fromMatrix(Vector3.zero, edge, along)
	tr.RightGrip = tr.RightGrip:Lerp(pivot.Rotation:Inverse() * target * motor.C1.Rotation, weight)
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

	local function apply(p: BodyPose, breathe: number, goal: Vector3, weight: number)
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
		if weight > 0 then
			steer(joints, tr, goal, weight)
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
			character:SetAttribute("ProceduralAnimActive", prevAttr)
		end
	end

	return apply, release
end

-- =============================================================================
-- TƯ THẾ TRIỆU HỒI
-- =============================================================================

local function pose(values: { [string]: number }): BodyPose
	local base: { [string]: number } = {}
	for _, key in
		{
			"pelvisDrop",
			"rootPitch",
			"rootYaw",
			"rootRoll",
			"waistPitch",
			"waistYaw",
			"waistRoll",
			"neckPitch",
			"neckYaw",
			"neckRoll",
			"rShX",
			"rShY",
			"rShZ",
			"rElbX",
			"rWriX",
			"rWriY",
			"rWriZ",
			"lShX",
			"lShY",
			"lShZ",
			"lElbX",
			"lWriX",
			"lWriY",
			"lWriZ",
			"rHipX",
			"rHipY",
			"rHipZ",
			"rKneeX",
			"rAnkX",
			"lHipX",
			"lHipY",
			"lHipZ",
			"lKneeX",
			"lAnkX",
			"bladeBank",
			"bladeSweep",
		}
	do
		base[key] = values[key] or 0
	end
	return base
end

local IDLE = pose({ rShX = 12, rElbX = 20, lShZ = -6, bladeBank = -35 })
local POSE_SPRINT_COIL = pose({
	pelvisDrop = 0.72,
	rootPitch = -22,
	rootYaw = -34,
	rootRoll = -8,
	waistPitch = -28,
	waistYaw = -42,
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
})
local POSE_CLEAVE_R_HIT = pose({
	pelvisDrop = 0.56,
	rootPitch = -18,
	rootYaw = 42,
	rootRoll = 10,
	waistPitch = -24,
	waistYaw = 44,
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
})
local POSE_CLEAVE_L_COIL = pose({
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
})
local POSE_CLEAVE_L_HIT = pose({
	pelvisDrop = 0.44,
	rootPitch = -10,
	rootYaw = -42,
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
})
local POSE_PARRY_SKID = pose({
	pelvisDrop = 0.74,
	rootPitch = 10,
	rootYaw = 18,
	rootRoll = -6,
	waistPitch = 8,
	waistYaw = 24,
	waistRoll = -8,
	neckPitch = -6,
	neckYaw = -34,
	neckRoll = 6,
	rShX = 94,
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
})
local POSE_AERIAL_OVERHEAD = pose({
	pelvisDrop = 0.0,
	rootPitch = 24,
	rootYaw = -16,
	rootRoll = 0,
	waistPitch = 28,
	waistYaw = -22,
	waistRoll = -4,
	neckPitch = -22,
	neckYaw = 26,
	neckRoll = 4,
	rShX = 172,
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
})
local POSE_HELM_SPLITTER_HIT = pose({
	pelvisDrop = 0.84,
	rootPitch = -26,
	rootYaw = 24,
	rootRoll = 6,
	waistPitch = -36,
	waistYaw = 28,
	waistRoll = 8,
	neckPitch = 36,
	neckYaw = -36,
	neckRoll = -6,
	rShX = 12,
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
})
local POSE_DRAGON_UPPERCUT_HIT = pose({
	pelvisDrop = 0.04,
	rootPitch = 16,
	rootYaw = -38,
	rootRoll = -12,
	waistPitch = 20,
	waistYaw = -40,
	waistRoll = -14,
	neckPitch = -18,
	neckYaw = 58,
	neckRoll = 10,
	rShX = 152,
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
})
local POSE_IAIDO_COIL = pose({
	pelvisDrop = 0.90,
	rootPitch = -20,
	rootYaw = -36,
	rootRoll = -6,
	waistPitch = -36,
	waistYaw = -44,
	waistRoll = -10,
	neckPitch = 44,
	neckYaw = 64,
	neckRoll = 8,
	rShX = 10,
	rShY = -58,
	rShZ = 32,
	rElbX = 104,
	rWriX = 28,
	rWriY = -16,
	rWriZ = -16,
	lShX = 92,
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
})
local POSE_PASSTHROUGH_FLASH = pose({
	pelvisDrop = 0.62,
	rootPitch = -30,
	rootYaw = 46,
	rootRoll = 12,
	waistPitch = -32,
	waistYaw = 48,
	waistRoll = 14,
	neckPitch = 40,
	neckYaw = -70,
	neckRoll = -10,
	rShX = 76,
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
	lHipX = -64,
	lHipY = -8,
	lHipZ = -14,
	lKneeX = -8,
	lAnkX = 42,
	bladeBank = 14,
	bladeSweep = 64,
})
local POSE_EXIT_FREEZE = pose({
	pelvisDrop = 0.72,
	rootPitch = -16,
	rootYaw = 34,
	rootRoll = 6,
	waistPitch = -22,
	waistYaw = 38,
	waistRoll = 8,
	neckPitch = 24,
	neckYaw = -54,
	neckRoll = -6,
	rShX = -14,
	rShY = 66,
	rShZ = -62,
	rElbX = 14,
	rWriX = -28,
	rWriY = 14,
	rWriZ = 18,
	lShX = 52,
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
})
local POSE_CHIBURI_FLICK = pose({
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
	rShX = 44,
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
})
local POSE_VICTOR_STAND = pose({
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
})
local DODGE = pose({
	pelvisDrop = 1.22,
	rootPitch = -32,
	waistRoll = -23,
	rHipX = 62,
	rKneeX = -95,
	lHipX = 16,
	lKneeX = -72,
	neckPitch = 26,
	rShX = -46,
	rShZ = 36,
	lShX = 46,
	bladeBank = -15,
	bladeSweep = 125,
})
local GUARD = pose({
	pelvisDrop = 0.6,
	rootPitch = -8,
	waistYaw = 18,
	neckYaw = -22,
	rShX = 72,
	rShY = 16,
	rShZ = 22,
	rElbX = 42,
	lShX = 70,
	lElbX = 35,
	lShZ = -23,
	rHipX = 42,
	rKneeX = -60,
	lHipX = -22,
	lKneeX = -17,
	bladeBank = 89,
	bladeSweep = -76,
})
local LOW_READY = pose({
	pelvisDrop = 0.4,
	rootPitch = -7,
	rootYaw = -11,
	waistPitch = -7,
	waistYaw = -12,
	neckPitch = 12,
	neckYaw = 23,
	rShX = 14,
	rShZ = 21,
	rElbX = 26,
	rWriX = -16,
	lShX = 18,
	lShZ = -25,
	lElbX = 23,
	rHipX = 37,
	rHipZ = 11,
	rKneeX = -53,
	rAnkX = 22,
	lHipX = -12,
	lHipZ = -12,
	lKneeX = -23,
	lAnkX = 19,
})
local POSES: { { at: number, body: BodyPose } } = {
	{ at = 0, body = POSE_VICTOR_STAND },
	{ at = 22, body = LOW_READY },
	{ at = 34, body = DODGE },
	{ at = 41, body = DODGE },
	{ at = 48, body = POSE_SPRINT_COIL },
	{ at = 54, body = POSE_CLEAVE_R_HIT },
	{ at = 56, body = POSE_CLEAVE_R_HIT },
	{ at = 74, body = POSE_CLEAVE_L_COIL },
	{ at = 79, body = POSE_CLEAVE_L_COIL },
	{ at = 84, body = POSE_CLEAVE_L_HIT },
	{ at = 86, body = POSE_CLEAVE_L_HIT },
	{ at = 105, body = POSE_IAIDO_COIL },
	{ at = 120, body = GUARD },
	{ at = 124, body = GUARD },
	{ at = 132, body = POSE_PARRY_SKID },
	{ at = 145, body = POSE_PARRY_SKID },
	{ at = 153, body = DODGE },
	{ at = 162, body = POSE_SPRINT_COIL },
	{ at = 174, body = POSE_AERIAL_OVERHEAD },
	{ at = 180, body = POSE_HELM_SPLITTER_HIT },
	{ at = 182, body = POSE_HELM_SPLITTER_HIT },
	{ at = 201, body = POSE_CLEAVE_L_COIL },
	{ at = 207, body = POSE_CLEAVE_L_COIL },
	{ at = 213, body = POSE_DRAGON_UPPERCUT_HIT },
	{ at = 215, body = POSE_DRAGON_UPPERCUT_HIT },
	{ at = 231, body = POSE_IAIDO_COIL },
	{ at = 237, body = POSE_PARRY_SKID },
	{ at = 249, body = POSE_SPRINT_COIL },
	{ at = 257, body = POSE_AERIAL_OVERHEAD },
	{ at = 263, body = POSE_AERIAL_OVERHEAD },
	{ at = 270, body = POSE_HELM_SPLITTER_HIT },
	{ at = 273, body = POSE_HELM_SPLITTER_HIT },
	{ at = 284, body = POSE_PARRY_SKID },
	{ at = 304, body = LOW_READY },
	{ at = 319, body = LOW_READY },
	{ at = 343, body = POSE_VICTOR_STAND },
	{ at = 369, body = LOW_READY },
	{ at = 384, body = LOW_READY },
	{ at = 387, body = DODGE },
	{ at = 393, body = POSE_SPRINT_COIL },
	{ at = 396, body = POSE_PASSTHROUGH_FLASH },
	{ at = 400, body = POSE_PASSTHROUGH_FLASH },
	{ at = 412, body = POSE_EXIT_FREEZE },
	{ at = 430, body = POSE_EXIT_FREEZE },
	{ at = 438, body = POSE_CHIBURI_FLICK },
	{ at = 454, body = POSE_CHIBURI_FLICK },
	{ at = 487, body = POSE_VICTOR_STAND },
	{ at = 520, body = IDLE },
	{ at = 540, body = IDLE },
}
local function samplePose(t: number): BodyPose
	local from, to = POSES[1], POSES[#POSES]
	for i = 2, #POSES do
		if t <= POSES[i].at then
			from, to = POSES[i - 1], POSES[i]
			break
		end
	end
	local u = seg(t, from.at, math.max(to.at, from.at + 0.001))
	local a, b = from.body, to.body
	local result: BodyPose = {}
	for key, value in a do
		result[key] = value + (b[key] - value) * u
	end
	return result :: BodyPose
end

-- =============================================================================
-- BẢN SAO HÌNH HỌC (bóng phản chiếu, silhouette impact)
-- =============================================================================

type Copy = { source: BasePart, part: BasePart }

local function copyParts(model: Model, parent: Instance): { Copy }
	local list: { Copy } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 0.95 then
			local archivable = item.Archivable
			item.Archivable = true
			local clone = item:Clone()
			item.Archivable = archivable
			for _, child in clone:GetChildren() do
				if not child:IsA("DataModelMesh") then
					child:Destroy()
				end
			end
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanQuery = false
			clone.CanTouch = false
			clone.CastShadow = false
			clone.Material = Enum.Material.SmoothPlastic
			clone.Color = Color3.fromRGB(4, 1, 10)
			if clone:IsA("MeshPart") then
				clone.TextureID = ""
			end
			clone.Parent = parent
			table.insert(list, { source = item, part = clone })
		end
	end
	return list
end

local function mirrored(cf: CFrame, planeY: number): CFrame
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(x, 2 * planeY - y, z, a, -b, c, -d, e, -f, g, -h, i)
end

-- =============================================================================
-- NĂM KHUNG VA CHẠM (lớp đồ họa riêng)
-- =============================================================================

local function createImpact(gui: ScreenGui, heroModel: Model, enemy: Model?)
	local layer = Instance.new("Frame")
	layer.Name = "SecretImpact"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ZIndex = 30 -- dưới nút Skip (35)
	layer.Visible = false
	layer.Parent = gui

	local function frame(parent: Instance, color: Color3, z: number): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = z
		f.Parent = parent
		return f
	end

	local background = frame(layer, Color3.new(1, 1, 1), 30)
	background.Position = UDim2.fromScale(0.5, 0.5)
	background.Size = UDim2.fromScale(1, 1)
	local tint = Instance.new("UIGradient")
	tint.Parent = background

	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local unit = math.max(size.X, size.Y)
	local random = Random.new(585)

	-- mode 1: gai mực hội tụ; 2: gai sáng tỏa ra; 3: tia đen từ biên vào
	local function spikes(mode: number, color: Color3, count: number): Frame
		local group = frame(layer, color, 31)
		group.BackgroundTransparency = 1
		group.Position = UDim2.fromScale(0.5, 0.5)
		group.Size = UDim2.fromScale(1, 1)
		for i = 1, count do
			local angle = (i + random:NextNumber(-0.4, 0.4)) / count * math.pi * 2
			local length = unit * random:NextNumber(0.2, 0.68)
			local width = unit * random:NextNumber(0.002, if mode == 1 then 0.014 else 0.022)
			local inner = 0
			if mode == 1 then
				inner = unit * random:NextNumber(0.06, 0.14)
				length *= 0.6
			elseif mode == 2 then
				length = unit * (if i <= 3 then 0.32 else 0.18)
				angle = ({ -2.71, -1.36, 2.16, 0.36, -0.55 })[i]
			elseif mode == 3 then
				inner = unit * random:NextNumber(0.09, 0.2)
				length = unit * 0.75 - inner
			end
			local pieces = if UserInputService.TouchEnabled then 6 else 12
			for j = 1, pieces do
				local s = (j - 0.5) / pieces
				local thickness = width * (if mode == 3 then s else 1 - s)
				local distance = inner + length * s
				local piece = frame(group, color, 31)
				piece.Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance)
				piece.Size = UDim2.fromOffset(length / pieces + 3, math.max(1, thickness))
				piece.Rotation = math.deg(angle)
			end
		end
		return group
	end

	local inkA = spikes(1, Color3.fromRGB(6, 3, 14), 15)
	local lightB = spikes(2, Color3.fromRGB(255, 226, 244), 5)
	local inkC = spikes(3, Color3.fromRGB(12, 3, 20), 22)

	local function disc(diameter: number, color: Color3, z: number): Frame
		local f = frame(layer, color, z)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(diameter, diameter)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		return f
	end
	local glow = disc(unit * 0.13, Color3.fromRGB(255, 243, 226), 32)
	glow.BackgroundTransparency = 0.45
	local heart = disc(unit * 0.07, Color3.fromRGB(255, 250, 242), 32)

	local line = frame(layer, Color3.fromRGB(255, 214, 110), 32)
	line.Position = UDim2.fromScale(0.5, 0.62)
	line.Size = UDim2.new(1, 0, 0, 4)

	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.ImageColor3 = Color3.new()
	view.ZIndex = 33
	view.Parent = layer
	local viewCamera = Instance.new("Camera")
	viewCamera.Parent = view
	view.CurrentCamera = viewCamera
	local world = Instance.new("WorldModel")
	world.Parent = view
	local copies = copyParts(heroModel, world)

	local cut = frame(layer, WHITE, 34)
	cut.Rotation = -12
	local shadow = if enemy then copyParts(enemy, world) else {}
	local scars: { Frame } = {}
	for i = 1, 5 do
		local slash = frame(layer, RED, 34)
		slash.Rotation = ({ -47, 6, 42, -77, 68 })[i]
		scars[i] = slash
	end
	local function update(f: number, center: Vector3, reduced: boolean)
		local index = math.floor(f) - FIRST_INK
		local warm = index >= -30 and index < 0
		layer.Visible = (warm or (index >= 0 and index < 5)) and not reduced
		background.Visible = not warm
		view.ImageTransparency = if warm then 0.997 else 0
		if warm then
			index = 0
		end
		if not layer.Visible or not camera then
			return
		end
		local point = camera:WorldToViewportPoint(center)
		local anchor = UDim2.fromScale(point.X / camera.ViewportSize.X, point.Y / camera.ViewportSize.Y)
		local color = if index == 0 then rgb(254, 247, 226) elseif index == 3 then rgb(247, 20, 31) else INK
		tint.Color = ColorSequence.new(color)
		cut.Visible = not warm
		inkA.Visible = index == 0 and not warm
		lightB.Visible = index == 2
		inkC.Visible = index == 3
		for _, group in { inkA, lightB, inkC } do
			group.Position = anchor
		end
		heart.Visible = index == 2
		glow.Visible = index == 2
		heart.Position = anchor
		glow.Position = anchor
		line.Visible = index == 4
		if index == 4 then
			local boot = heroModel:FindFirstChild("RightFoot") or heroModel:FindFirstChild("Right Leg")
			if boot and boot:IsA("BasePart") then
				local pt = camera:WorldToViewportPoint(boot.Position - UP * boot.Size.Y * 0.48)
				line.Position = UDim2.fromScale(pt.X / camera.ViewportSize.X, pt.Y / camera.ViewportSize.Y)
				line.Size = UDim2.new(0.048, 0, 0, 2)
			else
				line.Visible = false
			end
		end
		cut.Position = anchor
		cut.Size = UDim2.new(2, 0, 0, ({ 25, 2, 4, 6, 1 })[index + 1])
		cut.BackgroundColor3 = if index == 0 or index == 3 then INK elseif index == 4 then rgb(255, 138, 72) else WHITE
		for i, slash in scars do
			slash.Visible = index == 1 or index == 2
			slash.Size =
				UDim2.fromScale(if index == 1 then 0.035 else 0.1 + i * 0.018, if index == 1 then 0.006 else 0.012)
			slash.Position = if index == 1
				then anchor + UDim2.fromScale(math.cos(i * 2.4) * 0.055, math.sin(i * 2.4) * 0.085)
				else anchor
		end
		view.Visible = index ~= 4
		view.ImageColor3 = if index == 1 or index == 2 then rgb(255, 42, 38) else Color3.new()
		view.Ambient = Color3.new(1, 1, 1)
		viewCamera.CFrame = camera.CFrame
		viewCamera.FieldOfView = camera.FieldOfView
		for _, list in { copies, shadow } do
			for _, copy in list do
				copy.part.Color = WHITE
				copy.part.CFrame = copy.source.CFrame
			end
		end
	end
	return update, function()
		layer:Destroy()
	end
end

-- Local x increases in the direction of the sword pass. z runs toward camera.
local function movement(f: number, reach: number, scale: number): (Vector3, Vector3, number, number)
	local start = 9 + reach
	local x = track(f, {
		{ 0, 0 },
		{ 24, 0.7 },
		{ 35, 1.1 },
		{ 48, 2.1 },
		{ 54, 4.8 },
		{ 66, 4.95 },
		{ 79, 5.6 },
		{ 84, 6.1 },
		{ 104, 6.3 },
		{ 124, 5.7 },
		{ 138, 0.2 },
		{ 148, -0.7 },
		{ 156, 0.15 },
		{ 174, 4.1 },
		{ 180, 5.8 },
		{ 197, 6.1 },
		{ 213, 6.4 },
		{ 226, 5.1 },
		{ 237, 3.6 },
		{ 252, 5.2 },
		{ 270, 7.5 },
		{ 280, 6.4 },
		{ 303, 1 },
		{ 351, 0.6 },
		{ 387, 0.9 },
		{ 391, 1.3 },
		{ 394, 5.7 },
		{ 396, 8.6 },
		{ 401, 14.4 },
		{ 411, 16.6 },
		{ 430, 16.95 },
		{ 540, 17 },
	})
	local y = bell(f, 237, 275) * 6.3 + bell(f, 210, 228) * 0.85 + bell(f, 391, 407) * 0.17
	local z = track(f, {
		{ 0, -0.5 },
		{ 25, 0 },
		{ 36, 2.1 },
		{ 51, 0.8 },
		{ 84, -0.55 },
		{ 125, 0 },
		{ 148, 0.5 },
		{ 157, 2.95 },
		{ 180, 0.8 },
		{ 210, 0.2 },
		{ 233, -1.2 },
		{ 271, 0.15 },
		{ 302, 0 },
		{ 391, 0 },
		{ 397, 0.52 },
		{ 419, 1.45 },
	})
	local mx = track(f, {
		{ 0, start + 4.5 },
		{ 22, start + 1.1 },
		{ 35, 4.9 + reach },
		{ 50, 5.2 + reach },
		{ 54, 4.98 + reach },
		{ 65, 6.5 + reach },
		{ 84, 6.25 + reach },
		{ 95, 7.7 + reach },
		{ 110, 8.6 + reach },
		{ 124, 5.8 + reach },
		{ 145, -0.25 + reach },
		{ 153, -0.8 + reach },
		{ 168, 4 + reach },
		{ 180, 6 + reach },
		{ 192, 6.5 + reach },
		{ 213, 6.6 + reach },
		{ 230, 8.3 + reach },
		{ 258, 7.5 + reach },
		{ 270, 7.7 + reach * 0.75 },
		{ 284, 9.4 + reach },
		{ 320, 9 + reach },
		{ 366, 10.6 + reach },
		{ 389, 8 + reach },
		{ 396, 8.6 },
		{ 412, 7.8 },
		{ 425, 7.2 },
		{ 441, 7.2 },
		{ 456, 5.4 },
	})
	local counter = bell(f, 19, 45) + bell(f, 109, 141) + bell(f, 143, 167) + bell(f, 247, 267) + bell(f, 369, 402)
	local hit = bell(f, 54, 71) + bell(f, 84, 106) + bell(f, 180, 200) + bell(f, 213, 232) + bell(f, 270, 288)
	local my = (
		0.92 * bell(f, 210, 240)
		+ 0.64 * bell(f, 246, 266)
		- 0.47 * bell(f, 180, 204)
		- 0.69 * seg(f, 270, 279) * (1 - seg(f, 317, 349))
	) * scale
	local mz = -1.5 * bell(f, 122, 170) + 0.75 * bell(f, 85, 120)
	return Vector3.new(x, y, z), Vector3.new(mx, my, mz), counter, hit
end

local function cameraShot(
	f: number,
	hero: Vector3,
	foe: Vector3,
	ground: Vector3,
	x: Vector3,
	z: Vector3,
	aspect: number,
	height: number,
	quiet: boolean
): (CFrame, Vector3, number)
	local mid = hero:Lerp(foe, 0.5)
	local aim = mid + UP * 0.18
	local eye = aim + z * 14
	local lens = 46
	local roll = 0
	local gap = (hero - foe).Magnitude
	local fit = math.max(1.12, 1.63 / aspect)
	local zoom = math.max(0, height - 7) * 0.5
	local function base(y: number): Vector3
		return Vector3.new(aim.X, ground.Y + y, aim.Z)
	end
	if f < 30 then
		local u = seg(f, 0, 30)
		aim = base(-4.95 + 7.4 * seg(f, 0, 22))
		eye = base(2.1 + 0.4 * u) + (z * 16 - x * 6.7) * fit
		lens = 48
	elseif f < 45 then
		aim = base(2.5)
		eye = aim + (z * 11.2 + x * (2 - 4 * seg(f, 30, 45))) * fit
		lens = 51
	elseif f < 72 then
		aim = base(3.15)
		eye = base(1.68) + (z * (11.6 - 1.25 * bell(f, 46, 64)) - x * 3.3) * fit
		lens = 45
		roll = -0.056 * bell(f, 47, 64)
	elseif f < 105 then
		aim = base(3)
		eye = aim + (z * 11.1 + x * (4.4 - 3.4 * seg(f, 72, 105))) * fit + UP * 1.65
		lens = 43
	elseif f < 168 then
		aim = base(2.85)
		eye = base(4.25 - 2.5 * seg(f, 120, 145)) + (z * (10.2 + 0.37 * gap) - x * 3.75) * fit
		lens = 52
		roll = 0.045 * bell(f, 124, 139)
	elseif f < 198 then
		aim = base(2.6)
		eye = base(1.15) + (z * 11.2 + x * 3.6) * fit
	elseif f < 234 then
		aim = base(2.8 + 1.1 * bell(f, 207, 231))
		eye = base(2.1) + (z * 11 - x * 2.7) * fit
		lens = 47
	elseif f < 264 then
		eye = aim + (z * 7.4 - x * 4.6 + UP * (13.5 - 3 * seg(f, 234, 264))) * fit
		lens = 54
		roll = 0.11 * bell(f, 234, 264)
	elseif f < 306 then
		aim = base(3.8 - 0.85 * seg(f, 264, 280))
		eye = base(1.36) + (z * (12 + gap * 0.44) + x * 2.4) * fit
		lens = 48
	elseif f < 351 then
		local u = seg(f, 306, 351)
		aim = hero + UP * (-0.4 + 0.95 * u) + x * (1.4 + 3.35 * u)
		eye = hero + (z * (5.3 + 4.7 * u) - x * (3.8 + 2.7 * u)) * fit + UP * 0.3
		lens = 37 + 7 * u
	elseif f < 412 then
		aim = ground + x * 8.45 + UP * 3
		eye = aim + z * (17.3 + zoom) * fit + UP * 0.6
		lens = 44
	elseif f < 507 then
		local s = seg(f, 443, 462)
		aim = ground + x * 11.94 + UP * (3 + 1.1 * s)
		eye = aim + (z * (12.7 + 3 * s) + x * (6.4 + 2.3 * s)) * fit + UP * (0.4 + 1.4 * s)
		lens = 41 + 8 * s - 3 * seg(f, 476, 507)
	else
		local u = seg(f, 507, 537)
		aim = hero + x * 2.15 - UP * (1.45 + 2.38 * u)
		eye = hero + (z * (7.5 - u * 1.5) + x * 1.65) * fit - UP * (0.7 + 1.05 * u)
		lens = 39
	end
	if f >= 30 and f < 351 then
		eye += (eye - aim).Unit * zoom
	end
	if not quiet then
		local kick = bell(f, 443, 447) * 0.105 + bell(f, 124, 127) * 0.051
		eye += UP * (math.cos(f * 3) * kick) + x * (math.sin(f * 5) * kick)
	end
	return CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, roll), aim, lens
end
-- The red border is partially opaque even over moonlit water. Only the thin heart adds white.
local function pin(parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = "Origin"
	p.Size = Vector3.one * 0.05
	p.Transparency = 1
	p.Anchored = true
	p.CanQuery = false
	p.CanTouch = false
	p.CanCollide = false
	p.CastShadow = false
	p.Parent = parent
	return p
end
type Line = (Vector3, Vector3, number, number) -> ()
local function line(parent: BasePart, soft: boolean, cold: boolean?): Line
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent = parent
	b.Parent = parent
	local function layer(color: Color3, alpha: number, add: number): Beam
		local n = Instance.new("Beam")
		n.Attachment0 = a
		n.Attachment1 = b
		n.FaceCamera = true
		n.Segments = 1
		n.LightInfluence = 0
		n.LightEmission = add
		n.Color = ColorSequence.new(color)
		n.Transparency = NumberSequence.new(alpha)
		n.Enabled = false
		n.Parent = parent
		return n
	end
	local haze = if soft then layer(rgb(255, 4, 19), 0.92, 1) else nil
	local edge = layer(if cold then rgb(157, 222, 255) else rgb(255, 3, 20), if cold then 0.3 else 0.04, 0.26)
	local core = layer(if cold then WHITE else rgb(255, 224, 188), 0, 0.85)
	return function(p, q, u, v)
		local on = u + v > 0.002
		if edge.Enabled ~= on then
			edge.Enabled = on
			core.Enabled = on
			if haze then
				haze.Enabled = on
			end
		end
		if on then
			a.WorldPosition = p
			b.WorldPosition = q
			if haze then
				haze.Width0 = u * 5.1
				haze.Width1 = v * 5.1
			end
			edge.Width0 = u
			edge.Width1 = v
			core.Width0 = u * 0.39
			core.Width1 = v * 0.39
		end
	end
end
local function halo(folder: Folder, c: Color3): (Vector3, number, number) -> ()
	local p = pin(folder)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.Parent = p
	local glow = Instance.new("ImageLabel")
	glow.Image = SMOKE
	glow.Size = UDim2.fromScale(1, 1)
	glow.ImageColor3 = c
	glow.BackgroundTransparency = 1
	glow.Parent = gui
	return function(pos, size, opacity)
		gui.Enabled = opacity > 0.01
		if gui.Enabled then
			p.Position = pos
			gui.Size = UDim2.fromScale(size, size)
			glow.ImageTransparency = 1 - saturate(opacity)
		end
	end
end
local function electricity(folder: Folder, mobile: boolean)
	local p = pin(folder)
	local count = if mobile then 5 else 10
	local steps = if mobile then 10 else 23
	local paths: { { Line } } = {}
	for i = 1, count do
		local strokes: { Line } = {}
		for j = 1, steps + 6 do
			strokes[j] = line(p, j <= steps)
		end
		paths[i] = strokes
	end
	local lamp = Instance.new("PointLight")
	lamp.Color = RED
	lamp.Range = 19
	lamp.Brightness = 0
	lamp.Parent = p
	local glow = halo(folder, RED)
	local flame = halo(folder, rgb(255, 186, 109))
	local sparks: { Line } = {}
	for i = 1, if mobile then 12 else 32 do
		sparks[i] = line(p, false)
	end
	local visible = false
	local function hide()
		if not visible then
			return
		end
		for _, path in paths do
			for _, draw in path do
				draw(Vector3.zero, Vector3.zero, 0, 0)
			end
		end
		for _, draw in sparks do
			draw(Vector3.zero, Vector3.zero, 0, 0)
		end
		glow(Vector3.zero, 0, 0)
		flame(Vector3.zero, 0, 0)
		lamp.Brightness = 0
		visible = false
	end
	return function(id: number, age: number, origin: Vector3, cf: CFrame, scale: number, reduced: boolean)
		local blast = id == 7
		local life = if blast then 38 elseif id == 6 then 15 else 13
		if age < 0 or age >= life then
			hide()
			return
		end
		visible = true
		p.Position = origin
		local right, up, front = cf.RightVector, cf.UpVector, cf.LookVector
		local u = age / life
		local flash = 1 - seg(u, 0.1, 1)
		local power = flash * (if reduced then 0.5 else 1)
		lamp.Brightness = (if blast then 3 else 1.9) * power
		glow(origin - front * 0.3, if blast then 10 else 4, power * 0.65)
		flame(
			origin - front * (if blast then 6.3 else 0.38),
			if blast then 6 + 4 * bell(age, 10, 21) else 2.4,
			power * (if blast then 1 else 0.51)
		)
		local bias = ({ 1.06, 0.08, -1.5, 1.72, -0.91, 0.02, 0 })[id]
		for i, path in paths do
			local seed = id * 33.17 + i * 5.13
			local n = math.noise(seed, 2.3)
			local angle = if blast
				then TAU * (i - 1) / count + n * 0.42
				elseif id == 6 then (i % 2) * math.pi + n * 1.32
				else bias + (i % 2) * math.pi + math.sin(seed) * 0.94
			local dir = right * math.cos(angle) + up * math.sin(angle)
			local perp = up * math.cos(angle) - right * math.sin(angle)
			local delay = (i - 1) % 3 * 0.61
			local reach = scale
				* (if blast then 19 elseif id == 6 then 11 else 9.2)
				* (0.84 + 0.31 * math.sin(i * 3.7 + id))
				* seg(age - delay, -1.4, 3.3)
			local thick = power
				* (if blast then 0.39 else 0.235)
				* (0.89 + 0.19 * math.cos(age * 1.5 + i))
				* (if i < 4 then 1.25 else 0.62)
			if reach < 0.01 or (reduced and i > 4) then
				thick = 0
			end
			local prev = origin
			local prevW = thick * 0.6
			local branch = origin
			local tip = origin
			local branchStep = math.floor(steps * 0.47)
			for j = 1, steps do
				local v = j / steps
				local wobble = math.noise(seed, j * 0.72, age * 0.079)
					+ 0.17 * math.sin(j * 2.88 + seed * 8 + age * 0.36)
				local arc = math.sin(v * math.pi) * n * 0.33
				local q = origin
					+ reach
						* (dir * (v + 0.042 * wobble) + perp * (wobble * 0.174 + arc) * math.sqrt(v) + front * (0.18 * v * math.sin(
							seed
						) + 0.05 * wobble))
				local w = thick * (1 - v) ^ 0.83 * (1 + 0.98 * wobble)
				path[j](prev, q, prevW, w)
				if j == branchStep then
					branch = q
				end
				if j == branchStep + 2 then
					tip = q
				end
				prev = q
				prevW = w
			end
			for k = 1, 2 do
				prev = if k == 1 then branch else tip
				for j = 1, 3 do
					local sign = if k == 1 then 1 else -1
					local q = prev
						+ reach * (dir * 0.071 + perp * sign * (0.069 + 0.11 * math.noise(seed, j * 1.3, k * 0.7)))
					local w = thick * 0.14 * seg(age, 0.3, 2)
					path[steps + 3 * (k - 1) + j](prev, q, (4 - j) * w, (3 - j) * w)
					prev = q
				end
			end
		end
		for i, draw in sparks do
			local a = i * 2.4 + id
			local v = right * math.cos(a) + up * math.sin(a) + front * (0.6 * math.sin(9 * i))
			local r = (1 - (1 - u) ^ 3) * (0.64 + 0.35 * math.sin(i * 4)) * (if blast then 25 else 9) * scale
			local q = origin + v * r - UP * (u * u * 2.1)
			draw(q, q - v * (0.28 + 1.26 * flash), 0.045 * power, 0)
		end
	end
end

local function wave(folder: Folder, tint: Color3)
	local p = pin(folder)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.one * 768
	gui.Parent = p
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(0.96, 0.96)
	f.Position = UDim2.fromScale(0.02, 0.02)
	f.BackgroundTransparency = 1
	f.Parent = gui
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0.5, 0)
	r.Parent = f
	local outline = Instance.new("UIStroke")
	outline.Color = tint
	outline.Thickness = 4
	outline.Parent = f
	return function(pos: Vector3, progress: number, size: number)
		gui.Enabled = progress >= 0 and progress < 1
		if gui.Enabled then
			local d = 0.1 + size * (1 - (1 - progress) ^ 2)
			p.Position = pos
			p.Size = Vector3.new(d, 0.02, d)
			outline.Transparency = 0.13 + progress * 0.87
		end
	end
end

local function smokeBurst(folder: Folder, mobile: boolean)
	local rays: { Line } = {}
	local p = pin(folder)
	local haze: { (Vector3, number, number) -> () } = {}
	local chunks: { Part } = {}
	for i = 1, if mobile then 12 else 24 do
		haze[i] = halo(folder, if i % 4 == 0 then rgb(255, 94, 32) elseif i % 3 == 0 then RED else rgb(40, 14, 30))
		local shard = pin(folder)
		shard.Material = if i % 4 == 0 then Enum.Material.Neon else Enum.Material.Slate
		shard.Color = if i % 4 == 0 then RED else rgb(33, 20, 35)
		chunks[i] = shard
		rays[i] = line(p, true)
	end
	local star = halo(folder, WHITE)
	local blastLight = halo(folder, rgb(255, 249, 218))
	local blastCore = halo(folder, rgb(255, 245, 220))
	local lamp = Instance.new("PointLight")
	lamp.Color = rgb(255, 84, 38)
	lamp.Range = 24
	lamp.Brightness = 0
	lamp.Parent = p
	local was = false
	return function(age: number, center: Vector3, cf: CFrame, reduced: boolean)
		if (age < 0 or age > 70) and not was then
			return
		end
		was = true
		p.Position = center
		local t = saturate(age / 70)
		local expand = 1 - (1 - t) ^ 5
		local gain = if age < 0 then 0 elseif reduced then 0.3 else 1
		local bright = (1 - seg(age, 0, 17)) * gain
		lamp.Brightness = bright * 5
		local heat = gain * (1 - seg(age, 2, 8))
		blastLight(center - cf.LookVector * 4.45, 6 + expand * 8, heat)
		blastCore(center - cf.LookVector * 4.9, 3.7 + expand * 6, heat)
		star(center - cf.LookVector * (3.6 + expand * 5), 8 + 6 * expand, bright)
		for i, draw in rays do
			local a = i * 2.4
			local dir = cf.RightVector * math.cos(a)
				+ cf.UpVector * math.sin(a)
				+ cf.LookVector * (0.35 * math.cos(11 * i))
			local radius = 1.1 + 0.42 * math.sin(7 * i)
			local endPos = center + dir * (radius * (2.8 + expand * 12))
			draw(center + dir * expand * 3, endPos, bright * (if i % 2 == 0 then 0.21 else 0.065), 0)
			local drift = dir * (expand * radius * 7) + UP * (t * 5)
			local hot = i % 4 == 0 or i % 3 == 0
			local opacity = if hot then (1 - seg(age, 5, 40)) else seg(age, 1, 14) * (1 - seg(age, 25, 68))
			haze[i](center + drift, 7 + expand * (14 + 3 * math.sin(i)), opacity * gain * 0.91)
			local shard = chunks[i]
			shard.Transparency = if age < 0 then 1 else seg(age, 25, 65)
			shard.Size = Vector3.new(0.25, 0.5, 0.22) * radius
			shard.CFrame = CFrame.new(center + dir * (radius * 14 * expand) + UP * (14 * t - 23 * t * t))
				* CFrame.Angles(t * 17, i + t * 7, i)
		end
	end
end
local function animateMonster(m: Model, restore: { () -> () })
	local rig = MonsterRig.ExtractHandles(m)
	if not rig then
		return function(_f: number, _counter: number, _hit: number) end
	end
	local previous: { [Motor6D]: CFrame } = {}
	for _, slot in rig.AllMotors do
		previous[slot.Motor] = slot.Motor.Transform
	end
	table.insert(restore, function()
		for motor, value in previous do
			if motor.Parent then
				motor.Transform = value
			end
		end
	end)
	return function(f: number, counter: number, hit: number)
		local load = bell(f, 8, 29) + bell(f, 94, 118) + bell(f, 333, 378)
		local down = seg(f, 269, 281) * (1 - seg(f, 317, 350))
		local pace = bell(f, 2, 36) + bell(f, 108, 149) + bell(f, 366, 395)
		local breath = 0.055 * math.sin(f * 0.12)
		if rig.Head then
			rig.Head.Motor.Transform =
				CFrame.Angles(0.39 * load - 0.52 * counter + 0.45 * hit + breath - 0.4 * down, hit * 0.36, 0.13 * hit)
		end
		if rig.Jaw then
			rig.Jaw.Motor.Transform = CFrame.Angles(-0.71 * counter, 0, 0)
		end
		for _, slot in rig.Legs do
			local a = slot.SideX
			slot.Motor.Transform =
				CFrame.Angles(0.47 * a * pace * math.sin(f * 0.36) + 0.25 * hit - 0.31 * down, 0, a * 0.17 * down)
		end
		for _, slot in rig.Arms do
			local a = slot.SideX
			slot.Motor.Transform = CFrame.Angles(
				0.25 + counter * 1.15 + 0.45 * hit + load * 0.6,
				-a * 0.36 * counter,
				-a * (0.28 + 0.56 * load + hit * 0.65 + breath)
			)
		end
		for _, slot in rig.Wings do
			slot.Motor.Transform =
				CFrame.Angles(-counter * 0.32, 0, slot.SideX * (0.32 * math.sin(f * 0.21) + hit * 0.65))
		end
		for _, slot in rig.Tails do
			slot.Motor.Transform = CFrame.Angles(0, 0.4 * math.sin(f * 0.13 - slot.ChainDepth * 0.55), 0)
		end
	end
end
local function reflection(model: Model, folder: Folder, water: number)
	local copies = copyParts(model, folder)
	for _, item in copies do
		item.part.Color = item.source.Color:Lerp(rgb(10, 24, 51), 0.55)
		item.part.Transparency = 0.29
		item.part.Material = Enum.Material.Neon
	end
	return function(f: number, visible: boolean)
		for _, item in copies do
			local cf = mirrored(item.source.CFrame, water)
			item.part.CFrame = cf + Vector3.new(0.018 * math.sin(cf.Y * 4 + f * 0.26), 0, 0)
			item.part.Transparency = if visible then 0.34 else 1
		end
	end
end
local cues = {
	{ frame = 28, key = "WindWhoosh" },
	{ frame = 124, key = "HeroLand" },
	{ frame = 148, key = "WindWhoosh" },
	{ frame = 235, key = "WindWhoosh" },
	{ frame = 278, key = "HeroLand" },
	{ frame = 391, key = "WindWhoosh" },
	{ frame = 443, key = "LandRumble" },
	{ frame = 525, key = "EggCrack" },
}
type Context = {
	gui: ScreenGui,
	char: Model,
	root: BasePart,
	enemy: Model?,
	camera: Camera,
	weapon: { Id: string },
	target: Vector3,
	contact: Vector3,
	land: Vector3,
	axis: Vector3,
	side: Vector3,
	maid: typeof(require(game.ReplicatedStorage.Shared.Maid).new()),
	audio: typeof(require(script.Parent.Parent.Controllers.AudioController)),
	fx: unknown,
	monsters: unknown,
	alive: () -> boolean,
}

function Duel.play(c: Context)
	local cam, root, enemy = c.camera, c.root, c.enemy
	local savedRootCF = root.CFrame
	local savedCamCF, savedFov, savedFocus, savedType = cam.CFrame, cam.FieldOfView, cam.Focus, cam.CameraType
	local savedHome = if enemy then enemy:GetPivot() else CFrame.new(c.target)
	local isTouch = UserInputService.TouchEnabled

	local savedDuelFrame = if enemy then enemy:GetAttribute("DuelFrame") else nil
	local closed = false
	local restores: { () -> () } = {}
	local function cleanup()
		if closed then
			return
		end
		closed = true
		for i = #restores, 1, -1 do
			local ok, message = pcall(restores[i])
			if not ok then
				warn("SecretDuel cleanup:", message)
			end
		end
	end
	c.maid:GiveTask(cleanup)

	local function run()
		table.insert(restores, function()
			if root.Parent then
				root.CFrame = savedRootCF
			end
			if enemy and enemy.Parent then
				enemy:SetAttribute("DuelFrame", savedDuelFrame)
				enemy:PivotTo(savedHome)
			end
			cam.CameraType = savedType
			cam.CFrame = savedCamCF
			cam.FieldOfView = savedFov
			cam.Focus = savedFocus
		end)

		local savedLighting = {
			ClockTime = Lighting.ClockTime,
			Exposure = Lighting.ExposureCompensation,
			Brightness = Lighting.Brightness,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
			FogEnd = Lighting.FogEnd,
			FogStart = Lighting.FogStart,
		}
		local atmospheres: { Instance } = {}
		local grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "SecretGrade"
		grade.Parent = cam
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "SecretBloom"
		bloom.Size = 30
		bloom.Threshold = 1.15
		bloom.Parent = cam
		local function setAtmosphere(hidden: boolean)
			if hidden then
				for _, child in Lighting:GetChildren() do
					if child:IsA("Atmosphere") then
						table.insert(atmospheres, child)
						child.Parent = nil
					end
				end
			else
				for _, child in atmospheres do
					child.Parent = Lighting
				end
				table.clear(atmospheres)
			end
		end
		table.insert(restores, function()
			grade:Destroy()
			bloom:Destroy()
			setAtmosphere(false)
			Lighting.ClockTime = savedLighting.ClockTime
			Lighting.ExposureCompensation = savedLighting.Exposure
			Lighting.Brightness = savedLighting.Brightness
			Lighting.Ambient = savedLighting.Ambient
			Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient
			Lighting.FogEnd = savedLighting.FogEnd
			Lighting.FogStart = savedLighting.FogStart
		end)

		local folder = Instance.new("Folder")
		folder.Name = "SecretDuel"
		folder.Parent = workspace
		table.insert(restores, function()
			folder:Destroy()
		end)

		local guide = if c.gui.Parent then c.gui.Parent:FindFirstChild("FirstHuntGuide") else nil
		local card = if guide then guide:FindFirstChild("Frame") else nil
		if card and card:IsA("Frame") and card.Visible then
			card.Visible = false
			table.insert(restores, function()
				card.Visible = true
			end)
		end

		-- Keep the silhouette clean without suppressing weapon effects.
		for _, badge in c.char:GetDescendants() do
			if badge:IsA("BillboardGui") and badge.Enabled and badge.Name ~= "WeaponFlow" then
				badge.Enabled = false
				table.insert(restores, function()
					if badge.Parent then
						badge.Enabled = true
					end
				end)
			end
		end
		local applyPose, releasePose = createHeroPoseDriver(c.char)
		table.insert(restores, releasePose)

		local ground = c.land + UP * 897
		local axis = Vector3.new(c.axis.X, 0, c.axis.Z).Unit
		local x = -axis
		local z = x:Cross(UP)
		local savedCounter = if enemy then enemy:GetAttribute("DuelCounter") else nil
		local savedSubject = cam.CameraSubject
		table.insert(restores, function()
			if enemy and enemy.Parent then
				enemy:SetAttribute("DuelCounter", savedCounter)
			end
			if savedSubject and savedSubject.Parent then
				cam.CameraSubject = savedSubject
			end
		end)
		local restoreVisibility: { [BasePart]: number } = {}
		local function mute(model: Model)
			for _, v in model:GetDescendants() do
				if
					v:IsA("ParticleEmitter")
					or v:IsA("Trail")
					or v:IsA("Beam")
					or v:IsA("BillboardGui")
					or v:IsA("Light")
				then
					if v.Enabled then
						v.Enabled = false
						table.insert(restores, function()
							if v.Parent then
								v.Enabled = true
							end
						end)
					end
					if v:IsA("ParticleEmitter") or v:IsA("Trail") then
						v:Clear()
					end
				end
			end
		end
		mute(c.char)
		local foeHeight = 6
		local pivotHeight = 3
		local bodyDepth = 1.2
		local drive: (number, number, number) -> () = function(_frame, _counter, _hit) end
		if enemy then
			mute(enemy)
			local box, extent = enemy:GetBoundingBox()
			foeHeight = math.max(1, extent.Y)
			pivotHeight = enemy:GetPivot().Position.Y - box.Position.Y + extent.Y * 0.5
			bodyDepth = math.clamp((c.contact - c.target):Dot(axis), 0.55, math.max(0.8, extent.Z * 0.45))
			drive = animateMonster(enemy, restores)
			for _, v in enemy:GetDescendants() do
				if v:IsA("BasePart") then
					restoreVisibility[v] = v.LocalTransparencyModifier
				end
			end
			table.insert(restores, function()
				for v, value in restoreVisibility do
					if v.Parent then
						v.LocalTransparencyModifier = value
					end
				end
			end)
		end
		local scale = math.clamp(foeHeight / 6, 0.68, 1.8)
		local reach = 3.38 + math.clamp(bodyDepth - 0.85, 0, 3)
		local heroHeight = math.clamp(savedRootCF.Y - c.land.Y + 3, 2, 4.4)
		local scene = SecretCinematic.new(folder, ground, axis, z)
		local updateImpact, destroyImpact = createImpact(c.gui, c.char, enemy)
		table.insert(restores, destroyImpact)
		local shadow = reflection(c.char, folder, ground.Y)
		local beastShadow = if enemy then reflection(enemy, folder, ground.Y) else nil
		local electric = electricity(folder, isTouch)
		local burst = smokeBurst(folder, isTouch)
		local host = pin(folder)
		host.Position = ground + x * 7
		local cuts: { Line } = {}
		local arcs: { Line } = {}
		for i = 1, 10 do
			cuts[i] = line(host, true)
		end
		for i = 1, 16 do
			arcs[i] = line(host, true)
		end
		local spray: { Line } = {}
		for i = 1, if isTouch then 14 else 31 do
			spray[i] = line(host, false, true)
		end
		local slash = line(host, true)
		local trace = line(host, true)
		local ripple = line(host, true)
		local tip = c.char:FindFirstChild("EquippedWeaponModel")
		local point = if tip then tip:FindFirstChild("TipAttachment", true) else nil
		local hilt = if tip then tip:FindFirstChild("HiltAttachment", true) else nil
		local dew = pin(folder)
		dew.Color = rgb(181, 234, 255)
		dew.Shape = Enum.PartType.Ball
		dew.Material = Enum.Material.Neon
		dew.Size = Vector3.one * 0.116
		local glint = halo(folder, rgb(170, 228, 255))
		local catchlight = line(host, false, true)
		local dewring = wave(folder, rgb(160, 224, 255))
		local beadOrigin = ground
		local wake1 = wave(folder, WHITE)
		local wake2 = wave(folder, RED)
		local endingRing = wave(folder, rgb(255, 170, 64))
		local haloDrop = halo(folder, rgb(255, 144, 36))
		local seed = pin(folder)
		seed.Material = Enum.Material.Neon
		seed.Color = rgb(255, 183, 58)
		seed.Shape = Enum.PartType.Ball
		local egg = pin(folder)
		egg.Material = Enum.Material.Neon
		egg.Color = rgb(255, 135, 39)
		local aureole = halo(folder, rgb(255, 156, 53))
		local eggShape = Instance.new("SpecialMesh")
		eggShape.MeshType = Enum.MeshType.Sphere
		eggShape.Parent = egg
		local footLight = Instance.new("PointLight")
		footLight.Color = rgb(255, 148, 41)
		footLight.Range = 7
		footLight.Brightness = 0
		footLight.Parent = seed
		local key = pin(folder)
		local fill = Instance.new("PointLight")
		fill.Color = rgb(183, 211, 255)
		fill.Range = 25
		fill.Brightness = 0.55
		fill.Parent = key
		local rim = pin(folder)
		local back = Instance.new("PointLight")
		back.Color = rgb(123, 187, 255)
		back.Range = 23
		back.Brightness = 1.12
		back.Parent = rim
		setAtmosphere(true)
		Lighting.Ambient = rgb(103, 118, 158)
		Lighting.OutdoorAmbient = rgb(96, 114, 149)
		Lighting.Brightness = 0.8
		Lighting.ClockTime = 2
		Lighting.ExposureCompensation = -0.83
		Lighting.FogEnd = 2200
		Lighting.FogStart = 500
		for _, owner in { Lighting, cam } do
			for _, v in owner:GetChildren() do
				if v:IsA("PostEffect") and v ~= grade and v ~= bloom and v.Enabled then
					v.Enabled = false
					table.insert(restores, function()
						if v.Parent then
							v.Enabled = true
						end
					end)
				end
			end
		end
		bloom.Size = 22
		bloom.Threshold = 1.09
		bloom.Intensity = 0.45
		local elapsed = 0
		local prev = -1
		local ink = FIRST_INK
		local lastDrop = ground
		local disappeared = false
		local impactPos = ground
		cam.CameraType = Enum.CameraType.Scriptable
		while not closed and c.alive() and root.Parent do
			local dt = RunService.RenderStepped:Wait()
			if closed or not c.alive() or not root.Parent or (enemy and not enemy.Parent) then
				break
			end
			local seek = if RunService:IsStudio() then c.gui:GetAttribute("SecretSeekFrame") else nil
			local reduced = c.gui:GetAttribute("ReduceFlash") == true
			local off = c.gui:GetAttribute("SecretDuelNoVFX") == true
			local f: number
			if type(seek) == "number" then
				f = math.clamp(seek, 0, END_FRAME)
				elapsed = f / FPS
				ink = math.clamp(math.floor(f) + 1, FIRST_INK, BLAST)
			else
				elapsed += math.min(dt, 0.1)
				f = math.min(END_FRAME, elapsed * FPS)
				if f >= ink and ink < BLAST then
					f = ink
					ink += 1
				end
			end
			local id = 0
			for i, h in HITS do
				if f >= h then
					id = i
					if h > prev and type(seek) ~= "number" then
						c.audio:PlayBlade(c.weapon.Id, "Hunt")
					end
				end
			end
			for _, cue in cues do
				if f >= cue.frame and prev < cue.frame and type(seek) ~= "number" then
					c.audio:Play2D(cue.key, 1, 0.8)
				end
			end
			prev = f
			local age = if id > 0 then f - HITS[id] else 1000
			local localHero, localFoe, counter, hit = movement(f, reach, scale)
			local poseNow = samplePose(f)
			local tighten = bell(f, 313, 333)
			poseNow.rElbX += tighten * 7
			poseNow.rWriX -= tighten * 12
			poseNow.rShZ += tighten * 4
			local hero = ground
				+ x * localHero.X
				+ z * localHero.Z
				+ UP * (heroHeight + localHero.Y - poseNow.pelvisDrop)
			local foe = ground + x * localFoe.X + z * localFoe.Z + UP * (pivotHeight + localFoe.Y)
			local chest = foe + UP * (foeHeight * 0.54 - pivotHeight)
			local body = chest + z * (bodyDepth * 1.05 + 0.25)
			local direction = if f < 391 then (x * 6 - z * localHero.Z).Unit else x
			root.CFrame = CFrame.lookAt(hero, hero + direction)
			local bladeGoal = Vector3.zero
			local align = 0
			for i, hitFrame in HITS do
				local lag = f - hitFrame
				if lag >= -9 and lag < 10 then
					local slope = ({ 1.9, -0.56, -1.8, 1.65, -2.6, 0.4 })[i]
					bladeGoal = chest
						+ z * (0.83 * bodyDepth)
						+ UP * (({ 0.83, 0, -1.23, 0.32, 1.08, 0 })[i] * scale + slope * math.clamp(lag / 5, -1, 1))
					if i == 6 then
						bladeGoal = hero + x * 5 + UP * 0.7
					end
					align = seg(lag, -9, -2) * (1 - seg(lag, 3, 10))
				end
			end
			if f < 32 then
				bladeGoal = hero + x * 3.9 - UP * 2.4 + z * 1.6
				align = 1 - seg(f, 19, 32)
			elseif f >= 284 and f < 389 then
				bladeGoal = hero + x * 4 + z * 1.4 - UP * (2.5 - 2.1 * seg(f, 317, 344))
				align = seg(f, 284, 300) * (1 - seg(f, 377, 389))
			elseif f >= 405 and f < 438 then
				bladeGoal = hero + x * 5 - UP * 1.6 + z * 1.75
				align = seg(f, 405, 418) * (1 - seg(f, 431, 438))
			elseif f >= 105 and f < 143 then
				bladeGoal = hero + x * 1.8 + UP * 4.3 - z
				align = seg(f, 105, 117) * (1 - seg(f, 130, 143))
			elseif f >= 504 then
				bladeGoal = hero + x * 5 - UP * 2.2
				align = seg(f, 504, 515)
			end
			applyPose(poseNow, math.sin(f * 0.09), root.CFrame:PointToObjectSpace(bladeGoal), align)
			local foeCF = CFrame.lookAt(foe, foe + axis)
				* CFrame.Angles(
					0.19 * hit - 0.24 * counter - 0.17 * seg(f, 271, 286) * (1 - seg(f, 317, 349)),
					0.25 * math.sin(f * 0.12) * hit,
					0.14 * hit
				)
			if enemy then
				enemy:SetAttribute("DuelCounter", counter)
				enemy:SetAttribute("DuelFrame", foeCF)
				enemy:PivotTo(foeCF)
				drive(f, counter, hit)
				if (f >= 447) ~= disappeared then
					disappeared = f >= 447
					for v, value in restoreVisibility do
						if v.Parent then
							v.LocalTransparencyModifier = if disappeared then 1 else value
						end
					end
				end
			end
			local cf, aim, fov = cameraShot(
				f,
				hero,
				chest,
				ground,
				x,
				z,
				cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y),
				foeHeight,
				reduced or off
			)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = cf
			cam.Focus = CFrame.new(aim)
			cam.FieldOfView = fov
			key.Position = hero + z * 4 + UP * 5
			rim.Position = chest - z * 5 + UP * 5
			shadow(f, true)
			if beastShadow then
				beastShadow(f, f < 447)
			end
			scene(f / FPS, hero, chest, reduced or off)
			local bladeTip = if point and point:IsA("Attachment") then point.WorldPosition else hero + x * 2
			local grip = if hilt and hilt:IsA("Attachment") then hilt.WorldPosition else hero + x
			local bead = seg(f, 306, 311) * (1 - seg(f, 328, 330))
			if f <= 322 and f >= 306 then
				beadOrigin = grip:Lerp(bladeTip, 0.32 + 0.66 * seg(f, 307, 322)) - cf.LookVector * 0.21
			end
			local pool = Vector3.new(beadOrigin.X, ground.Y + 0.095, beadOrigin.Z)
			local dropAt = beadOrigin:Lerp(pool, saturate((f - 322) / 7) ^ 2)
			local dewGlow = if off then 0 else bead
			dew.Position = dropAt
			dew.Transparency = 1 - dewGlow
			glint(dropAt, 0.94, dewGlow * 0.7)
			catchlight(dropAt - cf.RightVector * 0.28, dropAt + cf.RightVector * 0.28, dewGlow * 0.036, 0)
			dewring(pool, (f - 329) / 20, if off then 0 else 3.5)
			local charge = seg(f, 350, 390) * (1 - seg(f, 398, 411))
			trace(grip, bladeTip, if off then 0 else 0.017 + charge * 0.08, 0)
			local target = body - x * bodyDepth * 0.5
			local impact = if id == 6 then body else target + UP * ((({ 0.83, 0, -1.23, 0.32, 1.08 })[id] or 0) * scale)
			if age < 4 or (age < 16 and id > 0 and (impactPos - impact).Magnitude > 6) then
				impactPos = impact
			end
			if f >= BLAST then
				electric(7, if off then -1 else f - BLAST, chest, cf, scale, reduced)
			elseif f >= 368 and f < 391 then
				electric(4, if off then -1 else (f - 368) % 11, bladeTip, cf, 0.23, true)
			else
				electric(id, if off or id == 0 then -1 else age - 1, impactPos, cf, scale, reduced)
			end
			local endFlash = seg(f, 424, 438) * (1 - seg(f, 443, 447))
			local glow = if off then 0 else (if reduced then 0.21 else 1)
			for i = 1, 5 do
				local angle = ({ 0.9, 2.95, 3.94, 1.57, 5.47 })[i]
				local d = x * math.cos(angle) + UP * math.sin(angle)
				local scarCenter = chest - cf.LookVector * (bodyDepth * 1.08 + 0.38)
				local p = scarCenter + d * (0.33 * scale) * (1 - endFlash)
				local q = scarCenter + d * (1.69 * scale) * (1 - endFlash * 0.77)
				local k = p:Lerp(q, 0.53) + UP * (0.19 * math.sin(i * 4)) * scale
				local w = if f >= HITS[i] + 1 and f < 447
					then glow * (0.104 + 0.217 * endFlash + 0.17 * bell(f, 329, 342) + 0.05 * bell(
						f,
						HITS[i],
						HITS[i] + 15
					))
					else 0
				cuts[i * 2 - 1](p, k, w, w * 0.53)
				cuts[i * 2](k, q, w * 0.53, 0)
			end
			local slicing = age >= 0 and age < 9 and id < 6 and id > 0 and not off
			local theta = ({ 0.81, 0.06, -0.95, 1.35, -1.22 })[id] or 0
			local tangent = x * math.cos(theta) + UP * math.sin(theta)
			local normal = UP * math.cos(theta) - x * math.sin(theta)
			local function arcPoint(u: number): Vector3
				return impact + scale * (tangent * (u - 0.5) * 6.8 + normal * (0.42 - 4 * (u - 0.5) ^ 2))
			end
			for j, draw in arcs do
				local a, b = (j - 1) / 16, j / 16
				local width = if slicing then (0.16 + id * 0.013) * glow * (1 - seg(age, 1, 9)) else 0
				draw(arcPoint(a), arcPoint(b), math.sin(a * math.pi) * width, math.sin(b * math.pi) * width)
			end
			local tear = glow * seg(f, 394, 397) * (1 - seg(f, 443, 453))
			slash(
				body - x * 7 - UP * 1.3,
				body + x * 8 + UP * 1.5,
				tear * (0.22 - 0.17 * seg(f, 397, 411)),
				0.015 * tear
			)
			local surface = ground + x * localFoe.X + UP * 0.12
			local sprayAge = -1
			local spark = false
			local emission = surface
			for _, event in { 14, 34, 124, 148, 180, 235, 271, 402, 445, 525 } do
				if f >= event then
					spark = event == 124
					sprayAge = (f - event) / (if spark then 9 elseif event == 445 then 20 else 13)
					if spark then
						emission = hero + x * 1.48 + UP * 0.8 + z * 0.71
					elseif event == 34 or event == 148 or event == 235 or event == 402 then
						emission = ground + x * localHero.X + z * localHero.Z
					elseif event == 525 then
						emission = ground + x * (localHero.X + 2.15) + z * localHero.Z
					else
						emission = surface
					end
				end
			end
			for i, draw in spray do
				local a = i * 2.4
				local u = sprayAge - 0.08 * (i % 4)
				if u >= 0 and u < 1 and not off then
					local r = 0.72 + 0.35 * math.cos(i * 5)
					local push = if spark
						then 5
						elseif f > 524 then 1.2
						elseif f >= 443 then 13
						elseif f >= 271 and f < 300 then 7
						else 3.5
					local vel = (x * math.cos(a) + z * math.sin(a) * 0.51) * push * r
						+ UP * (if spark then 6 * math.sin(a) else (0.95 + 0.43 * math.sin(7.6 * i)) * push)
					local q = emission + vel * u - UP * (u * u * push * 1.33)
					draw(q, q - vel * (if spark then 0.14 else 0.036) + UP * (u * push * 0.09), (1 - u) * 0.065, 0)
				else
					draw(Vector3.zero, Vector3.zero, 0, 0)
				end
			end
			ripple(surface - x * 7, surface + x * 6, glow * (0.08 * endFlash + 0.18 * bell(f, 443, 466)), 0)
			wake1(surface, (f - 443) / 26, if off then 0 else 37)
			wake2(surface + UP * 0.03, (f - 447) / 30, if off then 0 else 34)
			updateImpact(f, body, reduced or off)
			burst(if off then -1 else f - BLAST, chest, cf, reduced)
			grade.Brightness = glow * (0.38 * bell(f, 442, 448) - 0.14 * bell(f, 413, 443))
			grade.Contrast = 0.085 + glow * 0.16 * bell(f, 442, 455)
			grade.Saturation = 0.08
			if f < 514 then
				lastDrop = bladeTip
			end
			local landing = ground + x * (localHero.X + 2.15) + z * localHero.Z
			endingRing(landing + UP * 0.09, (f - 525) / 18, 5.4)
			local drop = lastDrop:Lerp(landing, saturate((f - 514) / 11) ^ 2)
			local ember = seg(f, 507, 514) * (1 - seg(f, 525, 529))
			seed.Position = drop
			seed.Size = Vector3.one * 0.125
			seed.Transparency = 1 - ember
			haloDrop(drop, 1.2, ember * 0.9)
			local ending = seg(f, 525, 536)
			footLight.Brightness = ember + ending * 1.5
			egg.Position = landing - UP * 0.91
			egg.Size = Vector3.new(0.9, 1.55, 0.9) * (0.1 + ending * 0.9)
			egg.Transparency = 1 - 0.72 * ending
			aureole(landing - UP * 0.7, 3.1, ending * 0.83)
			if f >= END_FRAME and type(seek) ~= "number" then
				break
			end
		end
	end
	local ok, err = pcall(run)
	cleanup()
	if not ok then
		warn("SecretDuel:", err)
	end
end
return Duel
