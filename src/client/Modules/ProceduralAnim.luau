--!strict

-- R15/R6 weapon choreography. Solve weapon direction in the same simulation
-- step as the arm, including when the camera stretches time around contact.

local RunService = game:GetService("RunService")

local WeaponMotion = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"):WaitForChild("WeaponMotion"))
local ProceduralAnim = {}

export type JointPose = {
	Waist: CFrame?,
	Neck: CFrame?,
	RightShoulder: CFrame?,
	RightElbow: CFrame?,
	RightWrist: CFrame?,
	RightGrip: CFrame?,
	LeftGrip: CFrame?,
	LeftShoulder: CFrame?,
	LeftElbow: CFrame?,
	LeftWrist: CFrame?,
	RightHip: CFrame?,
	RightKnee: CFrame?,
	RightAnkle: CFrame?,
	LeftAnkle: CFrame?,
	LeftHip: CFrame?,
	LeftKnee: CFrame?,
}

export type AnimHandle = {
	SetSpeed: (self: AnimHandle, speed: number) -> (),
	Stop: (self: AnimHandle) -> (),
}

type JointRef = {
	Name: string,
	Joint: Instance, -- Motor6D or AnimationConstraint
	IsConstraint: boolean,
}

local JOINT_ALIASES: { [string]: { string } } = {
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
	LeftAnkle = { "LeftAnkle" },
	LeftHip = { "LeftHip", "Left Hip" },
	LeftKnee = { "LeftKnee" },
}

local function collectJoints(character: Model, includeFeet: boolean?): { [string]: JointRef }
	local found: { [string]: JointRef } = {}
	for _, desc in character:GetDescendants() do
		local isM6D = desc:IsA("Motor6D")
		local isAC = desc:IsA("AnimationConstraint")
		if isM6D or isAC then
			for canonical, aliases in pairs(JOINT_ALIASES) do
				if
					not found[canonical] and (includeFeet or (canonical ~= "RightAnkle" and canonical ~= "LeftAnkle"))
				then
					for _, alias in aliases do
						if desc.Name == alias then
							found[canonical] = {
								Name = canonical,
								Joint = desc,
								IsConstraint = isAC,
							}
							break
						end
					end
				end
			end
		end
	end
	return found
end

local function easePose(t: number): number
	return t * t * (3 - 2 * t)
end

local function lerpPose(a: JointPose, b: JointPose, alpha: number): JointPose
	local t = math.clamp(alpha, 0, 1)
	local out: JointPose = {}
	for key in pairs(JOINT_ALIASES) do
		local ca = (a :: { [string]: CFrame? })[key] or CFrame.identity
		local cb = (b :: { [string]: CFrame? })[key] or CFrame.identity;
		(out :: { [string]: CFrame? })[key] = ca:Lerp(cb, t)
	end
	return out
end

local function applyPose(joints: { [string]: JointRef }, pose: JointPose)
	for key, ref in pairs(joints) do
		local offset = (pose :: { [string]: CFrame? })[key]
		if offset then
			if ref.IsConstraint then
				(ref.Joint :: AnimationConstraint).Transform = offset
			else
				(ref.Joint :: Motor6D).Transform = offset
			end
		end
	end
end

local function clearPose(joints: { [string]: JointRef })
	for _, ref in pairs(joints) do
		if ref.Joint.Parent then
			if ref.IsConstraint then
				(ref.Joint :: AnimationConstraint).Transform = CFrame.identity
			else
				(ref.Joint :: Motor6D).Transform = CFrame.identity
			end
		end
	end
end

-- Base poses. The equipped weapon supplies shoulder, torso, grip and timing overrides.
local POSE_READY: JointPose = {
	Waist = CFrame.Angles(math.rad(-4), math.rad(14), 0),
	RightShoulder = CFrame.Angles(math.rad(42), math.rad(14), math.rad(16)),
	RightElbow = CFrame.Angles(math.rad(36), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(28), math.rad(-18), math.rad(-14)),
	LeftElbow = CFrame.Angles(math.rad(32), 0, 0),
	RightHip = CFrame.Angles(math.rad(-10), 0, math.rad(6)),
	LeftHip = CFrame.Angles(math.rad(12), 0, math.rad(-6)),
}

local POSE_WINDUP: JointPose = {
	Waist = CFrame.Angles(math.rad(10), math.rad(-42), math.rad(-6)),
	Neck = CFrame.Angles(math.rad(-6), math.rad(32), 0),
	RightShoulder = CFrame.Angles(math.rad(148), math.rad(-26), math.rad(34)),
	RightElbow = CFrame.Angles(math.rad(42), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(82), math.rad(32), math.rad(-22)),
	LeftElbow = CFrame.Angles(math.rad(55), 0, 0),
	RightHip = CFrame.Angles(math.rad(-16), 0, math.rad(10)),
	LeftHip = CFrame.Angles(math.rad(18), 0, math.rad(-10)),
}

local POSE_SLASH_IMPACT: JointPose = {
	Waist = CFrame.Angles(math.rad(-18), math.rad(48), math.rad(10)),
	Neck = CFrame.Angles(math.rad(10), math.rad(-34), 0),
	RightShoulder = CFrame.Angles(math.rad(34), math.rad(54), math.rad(-44)),
	RightElbow = CFrame.Angles(math.rad(14), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(-28), math.rad(-24), math.rad(-26)),
	LeftElbow = CFrame.Angles(math.rad(24), 0, 0),
	RightHip = CFrame.Angles(math.rad(22), 0, math.rad(8)),
	RightKnee = CFrame.Angles(math.rad(-24), 0, 0),
	LeftHip = CFrame.Angles(math.rad(-24), 0, math.rad(-8)),
}

local POSE_FOLLOWTHROUGH: JointPose = {
	Waist = CFrame.Angles(math.rad(-12), math.rad(56), math.rad(8)),
	Neck = CFrame.Angles(math.rad(6), math.rad(-40), 0),
	RightShoulder = CFrame.Angles(math.rad(-18), math.rad(62), math.rad(-56)),
	RightElbow = CFrame.Angles(math.rad(22), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(-38), math.rad(-20), math.rad(-30)),
	LeftElbow = CFrame.Angles(math.rad(30), 0, 0),
	RightHip = CFrame.Angles(math.rad(16), 0, math.rad(6)),
	LeftHip = CFrame.Angles(math.rad(-16), 0, math.rad(-6)),
}

ProceduralAnim.POSE_FALL = {
	Waist = CFrame.Angles(math.rad(-14), math.rad(-10), 0),
	Neck = CFrame.Angles(math.rad(22), 0, 0),
	RightShoulder = CFrame.Angles(math.rad(128), math.rad(-18), math.rad(28)),
	RightElbow = CFrame.Angles(math.rad(26), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(65), math.rad(22), math.rad(-42)),
	LeftElbow = CFrame.Angles(math.rad(40), 0, 0),
	RightHip = CFrame.Angles(math.rad(36), 0, math.rad(10)),
	RightKnee = CFrame.Angles(math.rad(-64), 0, 0),
	LeftHip = CFrame.Angles(math.rad(-22), 0, math.rad(-10)),
	LeftKnee = CFrame.Angles(math.rad(-32), 0, 0),
} :: JointPose

ProceduralAnim.POSE_HERO_LAND = {
	Waist = CFrame.Angles(math.rad(-38), math.rad(16), 0),
	Neck = CFrame.Angles(math.rad(28), math.rad(-12), 0),
	RightShoulder = CFrame.Angles(math.rad(22), math.rad(-38), math.rad(48)),
	RightElbow = CFrame.Angles(math.rad(24), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(96), math.rad(18), math.rad(-12)),
	LeftElbow = CFrame.Angles(math.rad(18), 0, 0),
	RightHip = CFrame.Angles(math.rad(72), 0, math.rad(14)),
	RightKnee = CFrame.Angles(math.rad(-92), 0, 0),
	LeftHip = CFrame.Angles(math.rad(-28), 0, math.rad(-14)),
	LeftKnee = CFrame.Angles(math.rad(-82), 0, 0),
} :: JointPose

ProceduralAnim.POSE_SUMMON_RAISE = {
	Waist = CFrame.Angles(math.rad(8), math.rad(-14), 0),
	Neck = CFrame.Angles(math.rad(-18), 0, 0),
	RightShoulder = CFrame.Angles(math.rad(168), 0, math.rad(14)),
	RightElbow = CFrame.Angles(math.rad(10), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(18), 0, math.rad(-28)),
	LeftElbow = CFrame.Angles(math.rad(30), 0, 0),
	RightHip = CFrame.Angles(math.rad(10), 0, math.rad(12)),
	LeftHip = CFrame.Angles(math.rad(-10), 0, math.rad(-12)),
} :: JointPose

-- Dual-wield twin-blade poses (both hands hold & slash cleanly in tandem!)
local POSE_DUAL_READY: JointPose = {
	Waist = CFrame.Angles(math.rad(-6), 0, 0),
	RightShoulder = CFrame.Angles(math.rad(46), math.rad(12), math.rad(20)),
	RightElbow = CFrame.Angles(math.rad(38), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(46), math.rad(-12), math.rad(-20)),
	LeftElbow = CFrame.Angles(math.rad(38), 0, 0),
	RightHip = CFrame.Angles(math.rad(-10), 0, math.rad(7)),
	LeftHip = CFrame.Angles(math.rad(10), 0, math.rad(-7)),
}

local POSE_DUAL_WINDUP: JointPose = {
	Waist = CFrame.Angles(math.rad(12), math.rad(-16), 0),
	Neck = CFrame.Angles(math.rad(-6), math.rad(12), 0),
	RightShoulder = CFrame.Angles(math.rad(132), math.rad(-32), math.rad(48)),
	RightElbow = CFrame.Angles(math.rad(44), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(126), math.rad(32), math.rad(-48)),
	LeftElbow = CFrame.Angles(math.rad(44), 0, 0),
	RightHip = CFrame.Angles(math.rad(-14), 0, math.rad(10)),
	LeftHip = CFrame.Angles(math.rad(14), 0, math.rad(-10)),
}

local POSE_DUAL_SLASH_IMPACT: JointPose = {
	Waist = CFrame.Angles(math.rad(-20), math.rad(18), 0),
	Neck = CFrame.Angles(math.rad(10), math.rad(-14), 0),
	RightShoulder = CFrame.Angles(math.rad(38), math.rad(56), math.rad(-46)),
	RightElbow = CFrame.Angles(math.rad(16), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(38), math.rad(-56), math.rad(46)),
	LeftElbow = CFrame.Angles(math.rad(16), 0, 0),
	RightHip = CFrame.Angles(math.rad(20), 0, math.rad(8)),
	RightKnee = CFrame.Angles(math.rad(-22), 0, 0),
	LeftHip = CFrame.Angles(math.rad(-20), 0, math.rad(-8)),
}

local POSE_DUAL_FOLLOWTHROUGH: JointPose = {
	Waist = CFrame.Angles(math.rad(-12), math.rad(24), 0),
	Neck = CFrame.Angles(math.rad(6), math.rad(-18), 0),
	RightShoulder = CFrame.Angles(math.rad(-12), math.rad(62), math.rad(-54)),
	RightElbow = CFrame.Angles(math.rad(24), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(-12), math.rad(-62), math.rad(54)),
	LeftElbow = CFrame.Angles(math.rad(24), 0, 0),
	RightHip = CFrame.Angles(math.rad(14), 0, math.rad(6)),
	LeftHip = CFrame.Angles(math.rad(-14), 0, math.rad(-6)),
}

local activeAnimCounts: { [Model]: number } = {}

local function acquireProceduralOverride(character: Model)
	local nextCount = (activeAnimCounts[character] or 0) + 1
	activeAnimCounts[character] = nextCount
	if character.Parent then
		character:SetAttribute("ProceduralAnimActive", true)
	end
end

local function releaseProceduralOverride(character: Model)
	local prev = activeAnimCounts[character] or 0
	local nextCount = math.max(0, prev - 1)
	if nextCount == 0 then
		activeAnimCounts[character] = nil
		if character.Parent then
			character:SetAttribute("ProceduralAnimActive", false)
		end
	else
		activeAnimCounts[character] = nextCount
	end
end

local function isDualWielding(character: Model): boolean
	return character:GetAttribute("DualWieldEquipped") == true
		or character:FindFirstChild("EquippedOffhandWeaponModel") ~= nil
end

-- Evaluate the same joint rotations that will be applied in PreSimulation.
-- Reading Hand.CFrame here would use the previous frame, especially visible on fast cuts.
local function jointRotation(ref: JointRef?, pose: JointPose): CFrame
	if not ref then
		return CFrame.identity
	end
	local transform = (pose :: { [string]: CFrame? })[ref.Name] or CFrame.identity
	local joint = ref.Joint
	if joint:IsA("Motor6D") then
		return joint.C0.Rotation * transform * joint.C1.Rotation:Inverse()
	elseif joint:IsA("AnimationConstraint") then
		local a, b = joint.Attachment0, joint.Attachment1
		if a and b then
			return a.CFrame.Rotation * transform * b.CFrame.Rotation:Inverse()
		end
	end
	return transform
end

-- The tangent to the swing is the cutting edge, +X on the right and -X on
-- the mirrored blade. Rotate the edge and blade axis together through the arc.
local function alignGrip(joints: { [string]: JointRef }, pose: JointPose, side: number, contact: CFrame, angle: number)
	local hand = if side > 0 then "Right" else "Left"
	local grip = joints[hand .. "Grip"]
	if not grip or not grip.Joint:IsA("Motor6D") then
		return
	end
	local motor = grip.Joint
	local chain = jointRotation(joints.Waist, pose)
		* jointRotation(joints[hand .. "Shoulder"], pose)
		* jointRotation(joints[hand .. "Elbow"], pose)
		* jointRotation(joints[hand .. "Wrist"], pose)
	local target = contact * CFrame.Angles(0, 0, -side * angle)
	local offset = (chain * motor.C0.Rotation):ToObjectSpace(target) * motor.C1.Rotation
	if side > 0 then
		pose.RightGrip = offset
	else
		pose.LeftGrip = offset
	end
end

local function contactFrame(side: number, bank: number, hunting: boolean): CFrame
	local axis = Vector3.new(-side * 0.125, if hunting then -0.1 else 0, -1).Unit
	local tangent = Vector3.new(-side * math.cos(bank), -math.sin(bank), 0)
	local edge = (tangent - axis * axis:Dot(tangent)).Unit
	return CFrame.fromMatrix(Vector3.zero, edge * side, axis)
end

-- Pose tracks are baked once on equip. The joint offsets never move the root.
local function bakeSlash(joints: { [string]: JointRef }, style: WeaponMotion.Style, dual: boolean, hunting: boolean)
	local cut = if hunting then style.Hunt else style.Train
	local ready = table.clone(if dual then POSE_DUAL_READY else POSE_READY)
	local chamber = table.clone(if dual then POSE_DUAL_WINDUP else POSE_WINDUP)
	local strike = table.clone(if dual then POSE_DUAL_SLASH_IMPACT else POSE_SLASH_IMPACT)
	local finish = table.clone(if dual then POSE_DUAL_FOLLOWTHROUGH else POSE_FOLLOWTHROUGH)
	local rad = math.rad
	local action = style.Action
	local thrust = action == "Thrust"
	local heavy = action == "Chop" or action == "Crush"
	local turn = if dual then 0 else cut.Twist
	local straight = heavy or thrust
	local across = if straight then 8 elseif dual then 33 else 47
	ready.RightShoulder = CFrame.Angles(rad(style.Idle.X + 16), rad(9), rad(style.Idle.Y))
	ready.RightElbow = CFrame.Angles(rad(style.Idle.Z + 10), 0, 0)
	ready.RightWrist = CFrame.Angles(rad(-12), 0, rad(-6))
	chamber.Waist = CFrame.Angles(rad(if hunting then 10 else 4), rad(-turn), rad(-cut.Bank * 0.09))
	chamber.Neck = CFrame.Angles(0, rad(turn * 0.68), 0)
	chamber.RightShoulder = CFrame.Angles(rad(cut.Lift), rad(-turn * 0.4), rad(cut.Spread))
	chamber.RightElbow = CFrame.Angles(rad(if cut.Draw < 0.15 then 68 else 39), 0, 0)
	chamber.RightWrist = CFrame.Angles(rad(15), 0, rad(-cut.Bank * 0.2))
	strike.Waist = CFrame.Angles(rad(if hunting then -16 else -6), rad(turn * 0.18), 0)
	strike.Neck = CFrame.Angles(rad(6), rad(-turn * 0.16), 0)
	strike.RightShoulder = CFrame.Angles(rad(cut.Contact), rad(8), rad(-7))
	strike.RightElbow = CFrame.Angles(rad(8), 0, 0)
	strike.RightWrist = CFrame.Angles(rad(if hunting then -42 else -39), 0, rad(cut.Bank * 0.08))
	finish.Waist = CFrame.Angles(rad(if hunting then -11 else -5), rad(turn * 0.91), rad(cut.Bank * 0.09))
	finish.Neck = CFrame.Angles(rad(6), rad(-turn * 0.62), 0)
	finish.RightShoulder = CFrame.Angles(rad(cut.Finish), rad(across), rad(-across))
	finish.RightWrist = CFrame.Angles(rad(-17), 0, rad(cut.Bank * 0.32))
	if thrust then
		-- Fold the elbow to draw the point back. The hand straightens and
		-- recoils along the shaft without swinging it across the target.
		chamber.RightElbow = CFrame.Angles(rad(94), 0, 0)
		chamber.LeftShoulder = CFrame.Angles(rad(61), rad(14), rad(-33))
		strike.Waist = CFrame.Angles(rad(if hunting then -21 else -10), rad(13), 0)
		strike.RightElbow = CFrame.Angles(rad(3), 0, 0)
		strike.LeftShoulder = CFrame.Angles(rad(-43), 0, rad(-28))
		finish.Waist = CFrame.Angles(rad(-6), rad(-9), 0)
		finish.RightElbow = CFrame.Angles(rad(57), 0, 0)
	elseif heavy then
		chamber.LeftShoulder = CFrame.Angles(rad(62), rad(19), rad(-31))
		chamber.LeftElbow = CFrame.Angles(rad(62), 0, 0)
		strike.RightKnee = CFrame.Angles(rad(-34), 0, 0)
		finish.RightElbow = CFrame.Angles(rad(37), 0, 0)
		finish.Waist = CFrame.Angles(rad(-14), rad(turn * 0.45), 0)
	elseif action == "Flick" or action == "Spin" then
		chamber.RightWrist = CFrame.Angles(rad(24), rad(48), rad(-15))
		finish.RightWrist = CFrame.Angles(rad(-16), rad(-44), rad(18))
		finish.LeftShoulder = CFrame.Angles(rad(8), rad(-16), rad(-56))
	elseif action == "Sweep" then
		chamber.LeftShoulder = CFrame.Angles(rad(60), rad(19), rad(-32))
		strike.LeftShoulder = CFrame.Angles(rad(-20), rad(-27), rad(-52))
	end
	if dual then
		-- Keep the wrists at different heights as the hooks cross.
		chamber.LeftShoulder = CFrame.Angles(rad(cut.Lift - 17), 0, rad(-cut.Spread))
		strike.LeftShoulder = CFrame.Angles(rad(cut.Contact - 12), rad(-8), rad(7))
		strike.LeftElbow = strike.RightElbow
		strike.LeftWrist = CFrame.Angles(rad(if hunting then -42 else -39), 0, rad(-cut.Bank * 0.08))
		finish.LeftShoulder = CFrame.Angles(rad(cut.Finish - 14), rad(-across), rad(across))
		finish.LeftWrist = CFrame.Angles(rad(-17), 0, rad(-cut.Bank * 0.32))
	end
	if not hunting then
		chamber = lerpPose(ready, chamber, 0.82)
		finish = lerpPose(ready, finish, 0.76)
	end
	local right = contactFrame(1, rad(cut.Bank), hunting)
	local left = if dual then contactFrame(-1, rad(cut.Bank), hunting) else nil
	-- Keep descending and rising tips out of the floor. Narrow thrusts
	-- travel mostly by extending the elbow rather than swinging the tip.
	local sweep = style.Span * (if hunting then 1 else 0.78)
	local windup = rad(if thrust then 8 elseif action == "Rise" then 25 else sweep * 0.54)
	local follow = rad(if thrust then -12 elseif heavy then 15 elseif cut.Bank > 25 then 35 else sweep * 0.42)
	local wristRoll = rad(if action == "Flick" then 37 elseif action == "Spin" then 92 else 0)
	local function orient(pose: JointPose, angle: number): JointPose
		local frame = right
		if wristRoll > 0 then
			local roll = wristRoll * angle / (if angle < 0 then windup else follow)
			frame = right * CFrame.Angles(0, 0, -angle) * CFrame.Angles(0, roll, 0)
			angle = 0
		end
		alignGrip(joints, pose, 1, frame, angle)
		if left then
			alignGrip(joints, pose, -1, left, angle)
		end
		return pose
	end
	return {
		Ready = ready,
		Chamber = orient(chamber, -windup),
		Strike = orient(strike, 0),
		Finish = orient(finish, follow),
		Draw = cut.Draw,
		Action = action,
		Windup = windup,
		Follow = follow,
		Orient = orient,
	}
end

type ReturnTrack = typeof(bakeSlash({}, WeaponMotion.Get(""), false, false))
local function sampleSlash(t: number, track: ReturnTrack, hit: number, recovery: number): JointPose
	local start = hit - track.Draw
	if t < start then
		return lerpPose(track.Ready, track.Chamber, easePose(t / start))
	elseif t < hit then
		local drive = (t - start) / track.Draw
		local action = track.Action
		local power = if action == "Crush"
			then 2.85
			elseif action == "Chop" then 2.32
			elseif action == "Thrust" or action == "Flick" then 1.42
			elseif action == "Sweep" or action == "Spin" then 1.68
			else 1.92
		local torque = drive ^ power
		local alpha = torque * (1 + torque - torque * torque)
		-- The arm extends first. Let its sideways velocity fall to zero as the
		-- cutting edge reaches the target, including on the rising cuts.
		local reach = if track.Action == "Thrust" then alpha else alpha * (2 - alpha)
		return track.Orient(lerpPose(track.Chamber, track.Strike, reach), -track.Windup * (1 - alpha))
	elseif t < hit + 0.035 then
		return track.Strike
	elseif t < recovery then
		local carry = (t - hit - 0.035) / (recovery - hit - 0.035)
		local alpha = carry * carry * (3 - 2 * carry)
		-- Rebound off a heavy hit. Both wrists carry through on the crosscut.
		local rebound = if track.Action == "Crush"
			then 14
			elseif track.Action == "Chop" then 8
			elseif track.Action == "Cross" then 6
			elseif track.Action == "Thrust" then -5
			else 0
		local angle = track.Follow * alpha + math.rad(rebound) * math.sin(math.pi * alpha)
		return track.Orient(lerpPose(track.Strike, track.Finish, easePose(alpha)), angle)
	end
	local settle = (t - recovery) / (1 - recovery)
	local heavy = track.Action == "Chop" or track.Action == "Crush"
	return lerpPose(track.Finish, track.Ready, easePose(if heavy then settle ^ 1.45 else settle))
end

local TRAIN_HIT = WeaponMotion.TrainHit
local HUNT_HIT = WeaponMotion.HuntHit
-- Sample the director's clock without swapping the equipped blade or its grips.
function ProceduralAnim.DuelPose(character: Model)
	local joints = collectJoints(character, true)
	local dual = isDualWielding(character)
	local tracks: { [string]: ReturnTrack } = {}
	acquireProceduralOverride(character)
	local pending: JointPose? = nil
	local previous: JointPose? = nil
	local lastStyle = ""
	local changedAt = 0
	-- Apply after Animator sampling so walk and idle tracks cannot overwrite the duel.
	local connection = RunService.PreSimulation:Connect(function()
		if pending and character.Parent then
			applyPose(joints, pending)
		end
	end)
	return function(style: string, phase: number, t: number, body: JointPose, guard: number)
		local track = tracks[style]
		if not track then
			track = bakeSlash(joints, WeaponMotion.Get(style), dual, true)
			tracks[style] = track
		end
		if lastStyle ~= style then
			previous = pending
			changedAt = t
			lastStyle = style
		end
		local frame = table.clone(sampleSlash(math.clamp(phase, 0, 1), track, HUNT_HIT, WeaponMotion.HuntRelease))
		frame.RightHip = body.RightHip
		frame.LeftHip = body.LeftHip
		frame.RightKnee = body.RightKnee
		frame.LeftKnee = body.LeftKnee
		frame.RightAnkle = body.RightAnkle
		frame.LeftAnkle = body.LeftAnkle
		frame.Waist = (frame.Waist or CFrame.identity) * (body.Waist or CFrame.identity)
		frame.Neck = (frame.Neck or CFrame.identity) * (body.Neck or CFrame.identity)
		if not dual then
			frame.LeftShoulder = (frame.LeftShoulder or CFrame.identity):Lerp(
				body.LeftShoulder or CFrame.identity,
				guard
			)
			frame.LeftElbow = (frame.LeftElbow or CFrame.identity):Lerp(body.LeftElbow or CFrame.identity, guard)
			frame.LeftWrist = body.LeftWrist
		end
		if previous and t - changedAt < 0.14 then
			-- Crossfade the grip and shoulders only. Foot timing must stay continuous.
			local blend = lerpPose(previous, frame, easePose((t - changedAt) / 0.14))
			frame.RightShoulder = blend.RightShoulder
			frame.RightElbow = blend.RightElbow
			frame.RightWrist = blend.RightWrist
			frame.RightGrip = blend.RightGrip
			frame.LeftGrip = blend.LeftGrip
			frame.LeftShoulder = blend.LeftShoulder
			frame.LeftElbow = blend.LeftElbow
			frame.LeftWrist = blend.LeftWrist
		end
		pending = frame
	end, function()
		connection:Disconnect()
		clearPose(joints)
		releaseProceduralOverride(character)
	end
end

function ProceduralAnim.PlayLoopingSlash(
	character: Model,
	basePeriod: number,
	initialSpeed: number,
	onHit: () -> (),
	onDraw: (() -> ())?
): AnimHandle
	local joints = collectJoints(character)
	local speed = math.max(0.2, initialSpeed)
	local phase = 0
	local firedThisCycle = false
	local drew = false
	local id = WeaponMotion.EquippedId(character)
	local dual = isDualWielding(character)
	local track = bakeSlash(joints, WeaponMotion.Get(id), dual, false)
	local active = true
	acquireProceduralOverride(character)

	local conn: RBXScriptConnection? = nil
	conn = RunService.PreSimulation:Connect(function(dt: number)
		if not active or not character.Parent then
			return
		end
		phase += (dt * speed) / math.max(0.15, basePeriod)
		if phase >= 1 then
			phase %= 1
			drew = false
			firedThisCycle = false
		end

		if onDraw and not drew and phase >= TRAIN_HIT - track.Draw then
			drew = true
			onDraw()
		end
		local equipped = WeaponMotion.EquippedId(character)
		local paired = isDualWielding(character)
		local right: JointRef? = joints.RightGrip
		local left: JointRef? = joints.LeftGrip
		if
			equipped ~= id
			or paired ~= dual
			or not right
			or not right.Joint.Parent
			or (paired and (not left or not left.Joint.Parent))
		then
			joints = collectJoints(character)
			id, dual = equipped, paired
			track = bakeSlash(joints, WeaponMotion.Get(id), dual, false)
		end
		applyPose(
			joints,
			if not firedThisCycle and phase >= TRAIN_HIT
				then track.Strike
				else sampleSlash(phase, track, TRAIN_HIT, 0.70)
		)
		if not firedThisCycle and phase >= TRAIN_HIT then
			firedThisCycle = true
			task.spawn(onHit)
		end
	end)

	return {
		SetSpeed = function(_self: AnimHandle, newSpeed: number)
			speed = math.max(0.2, newSpeed)
		end,
		Stop = function(_self: AnimHandle)
			if not active then
				return
			end
			active = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
			clearPose(joints)
			releaseProceduralOverride(character)
		end,
	}
end

-- Plays a single cinematic melee Slash (Wind-Up -> Impact -> Kill -> Recovery)
-- supporting live speed adjustment (for 0.1s Hit-Stop slow-mo!) and emitting exact
-- onHit and onKill callbacks matching Animation Markers "Hit" and "Kill".
function ProceduralAnim.PlayOneShotSlash(
	character: Model,
	duration: number,
	onHit: () -> (),
	onKill: () -> (),
	onFinished: (() -> ())?,
	weaponId: string
): AnimHandle
	local joints = collectJoints(character)
	local speed = 1.0
	local elapsed = 0
	local hitFired = false
	local killFired = false
	local track = bakeSlash(joints, WeaponMotion.Get(weaponId), isDualWielding(character), true)
	local active = true
	acquireProceduralOverride(character)

	local conn: RBXScriptConnection? = nil
	conn = RunService.PreSimulation:Connect(function(dt: number)
		if not active or not character.Parent then
			return
		end
		elapsed += dt * speed
		local p = math.clamp(elapsed / math.max(0.2, duration), 0, 1)

		applyPose(
			joints,
			if not hitFired and p >= HUNT_HIT
				then track.Strike
				else sampleSlash(p, track, HUNT_HIT, WeaponMotion.HuntRelease)
		)
		if not hitFired and p >= HUNT_HIT then
			hitFired = true
			task.spawn(onHit)
		end
		if not killFired and p >= WeaponMotion.HuntRelease then
			killFired = true
			task.spawn(onKill)
		end

		if p >= 1 then
			active = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
			clearPose(joints)
			releaseProceduralOverride(character)
			if onFinished then
				task.spawn(onFinished)
			end
		end
	end)

	return {
		SetSpeed = function(_self: AnimHandle, newSpeed: number)
			speed = math.clamp(newSpeed, 0.02, 4.0)
		end,
		Stop = function(_self: AnimHandle)
			if not active then
				return
			end
			active = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
			clearPose(joints)
			releaseProceduralOverride(character)
		end,
	}
end

-- Holds a static procedural pose smoothly (used for Summon Raise, Parabolic Falling, Hero Landing Crouch).
function ProceduralAnim.HoldPose(
	character: Model,
	targetPose: JointPose,
	blendTime: number?,
	samplePose: (() -> JointPose)?
): AnimHandle
	local joints = collectJoints(character)
	local blend = math.max(0.05, blendTime or 0.16)
	local elapsed = 0
	local active = true
	acquireProceduralOverride(character)

	local conn: RBXScriptConnection? = nil
	conn = RunService.PreSimulation:Connect(function(dt: number)
		if not active or not character.Parent then
			return
		end
		elapsed += dt
		local alpha = math.clamp(elapsed / blend, 0, 1)
		local pose = if samplePose then samplePose() else targetPose
		applyPose(joints, lerpPose({}, pose, alpha))
	end)

	return {
		SetSpeed = function() end,
		Stop = function()
			if not active then
				return
			end
			active = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
			clearPose(joints)
			releaseProceduralOverride(character)
		end,
	}
end

function ProceduralAnim.Dive(character: Model, progress: () -> number, scale: number): AnimHandle
	local drawn = {
		Waist = CFrame.Angles(math.rad(-26), math.rad(-32), math.rad(8)),
		Neck = CFrame.Angles(math.rad(32), math.rad(19), 0),
		RightShoulder = CFrame.Angles(math.rad(169), math.rad(-38), math.rad(48)),
		RightElbow = CFrame.Angles(math.rad(72), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(18), math.rad(26), math.rad(-70)),
		LeftElbow = CFrame.Angles(math.rad(16), 0, 0),
		RightHip = CFrame.Angles(math.rad(64), 0, math.rad(8)),
		RightKnee = CFrame.Angles(math.rad(-95), 0, 0),
		LeftHip = CFrame.Angles(math.rad(-38), 0, math.rad(-12)),
		LeftKnee = CFrame.Angles(math.rad(-12), 0, 0),
	}
	return ProceduralAnim.HoldPose(character, ProceduralAnim.POSE_FALL, 0.15 * scale, function()
		local t = progress()
		if t < 0.83 then
			return lerpPose(ProceduralAnim.POSE_FALL, drawn, (t - 0.42) / 0.41)
		end
		return lerpPose(drawn, ProceduralAnim.POSE_HERO_LAND, (t - 0.83) / 0.17)
	end)
end

return ProceduralAnim
