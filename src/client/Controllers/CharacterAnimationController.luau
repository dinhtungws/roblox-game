--!strict

-- CharacterAnimationController:
--   Single authoritative client owner of:
--     1. Emote Lock (hides CoreGui EmotesMenu w/ retry, disables TextChatService /e & /emote,
--        blocks legacy chat emotes & PlayEmote, enforces client AnimationGuard allowlist)
--     2. Mode & Humanoid State Ownership (Platform Ride mode w/ WeldConstraint grounding,
--        Freefall/Jumping/FallingDown/GettingUp disabled & guaranteed restore on exit/death/respawn/skip)
--     3. Procedural Upper-Body Hold Poses & Standing Ride Pose (AnimationConstraint + Motor6D dual support
--        on RunService.PreSimulation, layered cleanly on top of default idle/walk/run/jump locomotion)
--     4. Held Monster MonsterRig Idle Motion (breathing, head look, ear twitch, tail sway, equip tween)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterAnimConfig = require(Config:WaitForChild("CharacterAnimConfig"))
local WeaponMotion = require(Config:WaitForChild("WeaponMotion"))
local Maid = require(Shared:WaitForChild("Maid"))
local MonsterRig = require(Shared:WaitForChild("Voxels"):WaitForChild("MonsterRig"))

export type AnimMode = "Normal" | "Platform" | "Cutscene"
export type HeldKind = "None" | "Weapon" | "Monster"

type JointRef = {
	Name: string,
	Joint: Instance, -- AnimationConstraint or Motor6D
	IsConstraint: boolean,
}

type HeldMonsterRigState = {
	Model: Model,
	Handles: MonsterRig.RigHandles,
	Seed: number,
	NextLookAt: number,
	TargetLookYaw: number,
	TargetLookPitch: number,
	CurrLookYaw: number,
	CurrLookPitch: number,
	NextTwitchAt: number,
	TwitchImpulse: number,
	EquipTweenPlayed: boolean,
}

local CharacterAnimationController = {
	Name = "CharacterAnimationController",
}

local localPlayer = Players.LocalPlayer
local persistentMaid = Maid.new()
local charMaid = Maid.new()
local modeMaid = Maid.new()

local activeCharacter: Model? = nil
local activeHumanoid: Humanoid? = nil
local activeAnimator: Animator? = nil
local activeRoot: BasePart? = nil
local activeJoints: { [string]: JointRef } = {}

local currentMode: AnimMode = "Normal"
local platformWeld: WeldConstraint? = nil
local disabledStates: { [Enum.HumanoidStateType]: boolean } = {}
local savedWalkSpeed: number? = nil
local savedJumpPower: number? = nil
local savedAutoRotate: boolean? = nil

-- Smoothed platform velocity lean state
local rawPlatVel = Vector3.zero
local rawPlatForward = Vector3.new(0, 0, -1)
local rawPlatRight = Vector3.new(1, 0, 0)
local smoothLeanForward = 0
local smoothLeanRight = 0
local rideBlendAlpha = 0

-- Smooth upper-body hold pose blend state
local currentHeldKind: HeldKind = "None"
local currentHeldSizeId = "Normal"
local weaponBlendAlpha = 0
local monsterBlendAlpha = 0
local lastHeldKindForEquip: HeldKind = "None"
local heldMonsterStates: { [Model]: HeldMonsterRigState } = {}

-- Guard telemetry
local blockedTrackCount = 0
local emoteMenuDisabled = false
local rng = Random.new()

local DISABLED_PLATFORM_STATES: { Enum.HumanoidStateType } = {
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Climbing,
}

local JOINT_ALIASES: { [string]: { string } } = {
	Root = { "Root", "RootJoint" },
	Waist = { "Waist" },
	Neck = { "Neck" },
	RightShoulder = { "RightShoulder", "Right Shoulder" },
	RightElbow = { "RightElbow" },
	RightWrist = { "RightWrist" },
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

-- =============================================================================
-- JOINT HELPERS (AnimationConstraint + Motor6D dual support)
-- =============================================================================

local function collectCharacterJoints(character: Model): { [string]: JointRef }
	local found: { [string]: JointRef } = {}
	for _, desc in character:GetDescendants() do
		local isAC = desc:IsA("AnimationConstraint")
		local isM6D = desc:IsA("Motor6D")
		if isAC or isM6D then
			-- Skip weapon/monster grip motors and monster internal joints
			local p = desc.Parent
			local insideAttachedModel = false
			while p and p ~= character do
				if
					p.Name == "HeldMonsterModel"
					or p.Name == "EquippedWeaponModel"
					or p.Name == "EquippedOffhandWeaponModel"
				then
					insideAttachedModel = true
					break
				end
				p = p.Parent
			end
			if not insideAttachedModel then
				for canonical, aliases in pairs(JOINT_ALIASES) do
					if not found[canonical] then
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
	end
	return found
end

local function getJointTransform(ref: JointRef): CFrame
	if ref.IsConstraint then
		return (ref.Joint :: AnimationConstraint).Transform
	end
	return (ref.Joint :: Motor6D).Transform
end

local function setJointTransform(ref: JointRef, cf: CFrame)
	if ref.IsConstraint then
		(ref.Joint :: AnimationConstraint).Transform = cf
	else
		(ref.Joint :: Motor6D).Transform = cf
	end
end

local function blendJointToward(
	joints: { [string]: JointRef },
	name: string,
	target: CFrame,
	alpha: number,
	keepAnimFrac: number?
)
	local ref = joints[name]
	if not ref or not ref.Joint.Parent or alpha <= 0.001 then
		return
	end
	local animCF = getJointTransform(ref)
	local frac = keepAnimFrac or 0
	local goalCF = if frac > 0 then target:Lerp(animCF, frac) else target
	setJointTransform(ref, animCF:Lerp(goalCF, math.clamp(alpha, 0, 1)))
end

local function addJointOffset(joints: { [string]: JointRef }, name: string, offset: CFrame, alpha: number)
	local ref = joints[name]
	if not ref or not ref.Joint.Parent or alpha <= 0.001 then
		return
	end
	local animCF = getJointTransform(ref)
	local scaledOffset = CFrame.new():Lerp(offset, math.clamp(alpha, 0, 1))
	setJointTransform(ref, scaledOffset * animCF)
end

-- =============================================================================
-- PILLAR 3: EMOTE LOCK & CLIENT ANIMATION GUARD
-- =============================================================================

local function disableCoreGuiEmotesMenu()
	task.spawn(function()
		for _ = 1, 25 do
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
			end)
			if ok then
				emoteMenuDisabled = true
				break
			end
			task.wait(0.25)
		end
	end)
end

local function isEmoteCommandAlias(alias: string): boolean
	local lower = string.lower(alias)
	return lower == "/e" or lower == "/emote"
end

local function disableTextChatEmoteCommands()
	local function inspectCmd(inst: Instance)
		if inst:IsA("TextChatCommand") then
			if
				inst.Name == "RBXEmoteCommand"
				or isEmoteCommandAlias(inst.PrimaryAlias)
				or isEmoteCommandAlias(inst.SecondaryAlias)
			then
				pcall(function()
					inst.Enabled = false
				end)
			end
		end
	end

	local commandsFolder = TextChatService:FindFirstChild("TextChatCommands")
	if commandsFolder then
		for _, child in commandsFolder:GetChildren() do
			inspectCmd(child)
		end
		persistentMaid:Connect(commandsFolder.ChildAdded, inspectCmd)
	else
		persistentMaid:Connect(TextChatService.ChildAdded, function(child: Instance)
			if child.Name == "TextChatCommands" then
				for _, c in child:GetChildren() do
					inspectCmd(c)
				end
				persistentMaid:Connect(child.ChildAdded, inspectCmd)
			end
		end)
	end
end

local function enforceTrackAllowed(track: AnimationTrack)
	local anim = track.Animation
	local animId = if anim then anim.AnimationId else ""
	if not CharacterAnimConfig.IsAllowedAnimation(animId, currentMode) then
		blockedTrackCount += 1
		pcall(function()
			track:AdjustWeight(0, 0)
			track:Stop(0)
		end)
	end
end

local function sweepPlayingTracks()
	local animator = activeAnimator
	if not animator or not animator.Parent then
		return
	end
	for _, track in animator:GetPlayingAnimationTracks() do
		enforceTrackAllowed(track)
	end
end

-- =============================================================================
-- PILLAR 1: HUMANOID STATE & PLATFORM WELD OWNERSHIP (GUARANTEED CLEANUP)
-- =============================================================================

local function setPlatformStatesDisabled(hum: Humanoid, disable: boolean)
	for _, st in DISABLED_PLATFORM_STATES do
		if disable then
			disabledStates[st] = true
			pcall(function()
				hum:SetStateEnabled(st, false)
			end)
		else
			disabledStates[st] = nil
			pcall(function()
				hum:SetStateEnabled(st, true)
			end)
		end
	end
end

local function restoreAllHumanoidStates(hum: Humanoid?)
	local targetHum = hum or activeHumanoid
	if targetHum and targetHum.Parent then
		for _, st in DISABLED_PLATFORM_STATES do
			pcall(function()
				targetHum:SetStateEnabled(st, true)
			end)
		end
	end
	table.clear(disabledStates)
end

local function destroyPlatformWeld()
	if platformWeld then
		if platformWeld.Parent then
			platformWeld:Destroy()
		end
		platformWeld = nil
	end
	local root = activeRoot
	if root and root.Parent then
		local stray = root:FindFirstChild("PlatformRideWeld")
		if stray then
			stray:Destroy()
		end
	end
end

local function computeStandingOffsetY(hum: Humanoid, root: BasePart): number
	-- Exact height so soles rest directly on PlatformPivot yTop = 0, minus subtle knee-bend drop (0.08 studs)
	local hipH = if hum.HipHeight > 0.2 then hum.HipHeight else 2.0
	return hipH + (root.Size.Y * 0.5) - 0.08
end

local function seatCharacterOnPlatform(platform: Model, yawOnlyCF: CFrame?)
	local char = activeCharacter
	local hum = activeHumanoid
	local root = activeRoot
	local pivot = platform.PrimaryPart
	if not (char and hum and root and pivot and root.Parent and pivot.Parent) then
		return
	end

	destroyPlatformWeld()

	local standY = computeStandingOffsetY(hum, root)
	-- Align hero cleanly upright on top of the platform facing forward (-Z of platform)
	local targetCF = if yawOnlyCF
		then CFrame.new(pivot.Position + Vector3.new(0, standY, 0)) * yawOnlyCF.Rotation
		else pivot.CFrame * CFrame.new(0, standY, 0)

	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = targetCF

	local weld = Instance.new("WeldConstraint")
	weld.Name = "PlatformRideWeld"
	weld.Part0 = pivot
	weld.Part1 = root
	weld.Parent = root
	platformWeld = weld
end

function CharacterAnimationController:EnterPlatformMode(platform: Model)
	local char = activeCharacter or localPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not (char and hum and root and root:IsA("BasePart")) then
		return
	end

	activeCharacter = char
	activeHumanoid = hum
	activeRoot = root
	currentMode = "Platform"
	rawPlatVel = Vector3.zero
	smoothLeanForward = 0
	smoothLeanRight = 0

	if savedWalkSpeed == nil then
		savedWalkSpeed = if hum.WalkSpeed > 0 then hum.WalkSpeed else 16
	end
	if savedJumpPower == nil then
		savedJumpPower = if hum.JumpPower > 0 then hum.JumpPower else 50
	end
	if savedAutoRotate == nil then
		savedAutoRotate = hum.AutoRotate
	end

	char:SetAttribute("PlatformRideActive", true)
	char:SetAttribute("CutsceneAnimActive", false)

	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.AutoRotate = false
	hum.PlatformStand = false

	-- Disable Freefall / FallingDown / Jumping / GettingUp so fall pose NEVER triggers!
	setPlatformStatesDisabled(hum, true)
	seatCharacterOnPlatform(platform)

	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Running)
	end)
	sweepPlayingTracks()
end

function CharacterAnimationController:ReanchorPlatformWeld(platform: Model)
	if currentMode ~= "Platform" then
		return
	end
	seatCharacterOnPlatform(platform)
	local hum = activeHumanoid
	if hum and hum.Parent then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end
	sweepPlayingTracks()
end

function CharacterAnimationController:UpdatePlatformVelocity(
	worldVelocity: Vector3,
	forwardVec: Vector3,
	rightVec: Vector3
)
	rawPlatVel = worldVelocity
	if forwardVec.Magnitude > 0.01 then
		rawPlatForward = forwardVec.Unit
	end
	if rightVec.Magnitude > 0.01 then
		rawPlatRight = rightVec.Unit
	end
end

function CharacterAnimationController:ExitPlatformMode(keepCutsceneLock: boolean?)
	destroyPlatformWeld()
	rawPlatVel = Vector3.zero

	local char = activeCharacter
	if char and char.Parent then
		char:SetAttribute("PlatformRideActive", false)
	end

	if keepCutsceneLock then
		self:EnterCutsceneMode()
		return
	end

	self:ExitAllModes()
end

function CharacterAnimationController:EnterCutsceneMode()
	destroyPlatformWeld()
	currentMode = "Cutscene"

	local char = activeCharacter or localPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if char and char.Parent then
		char:SetAttribute("PlatformRideActive", false)
		char:SetAttribute("CutsceneAnimActive", true)
	end
	if hum and hum.Parent then
		setPlatformStatesDisabled(hum, true)
	end
	sweepPlayingTracks()
end

function CharacterAnimationController:ExitAllModes()
	destroyPlatformWeld()
	modeMaid:DoCleaning()
	currentMode = "Normal"
	rawPlatVel = Vector3.zero
	smoothLeanForward = 0
	smoothLeanRight = 0
	rideBlendAlpha = 0

	local char = activeCharacter
	local hum = activeHumanoid
	local root = activeRoot

	if char and char.Parent then
		char:SetAttribute("PlatformRideActive", false)
		char:SetAttribute("CutsceneAnimActive", false)
	end

	restoreAllHumanoidStates(hum)

	if root and root.Parent then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end

	if hum and hum.Parent then
		if savedWalkSpeed then
			hum.WalkSpeed = savedWalkSpeed
		end
		if savedJumpPower then
			hum.JumpPower = savedJumpPower
		end
		if savedAutoRotate ~= nil then
			hum.AutoRotate = savedAutoRotate
		else
			hum.AutoRotate = true
		end
		hum.PlatformStand = false
		pcall(function()
			if hum.Health > 0 then
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end
		end)
	end

	savedWalkSpeed = nil
	savedJumpPower = nil
	savedAutoRotate = nil
end

function CharacterAnimationController:GetMode(): AnimMode
	return currentMode
end

function CharacterAnimationController:GetDiagnostics()
	local hum = activeHumanoid
	local animator = activeAnimator
	local tracks: { { Name: string, Id: string, Priority: string, Weight: number } } = {}
	if animator and animator.Parent then
		for _, tr in animator:GetPlayingAnimationTracks() do
			table.insert(tracks, {
				Name = tr.Name,
				Id = if tr.Animation then tr.Animation.AnimationId else "",
				Priority = tostring(tr.Priority),
				Weight = tr.WeightCurrent,
			})
		end
	end
	return {
		Mode = currentMode,
		HeldKind = currentHeldKind,
		HeldSizeId = currentHeldSizeId,
		HumanoidState = if hum then tostring(hum:GetState()) else "None",
		FloorMaterial = if hum then tostring(hum.FloorMaterial) else "None",
		PlatformWelded = platformWeld ~= nil and platformWeld.Parent ~= nil,
		EmoteMenuDisabled = emoteMenuDisabled,
		BlockedTrackCount = blockedTrackCount,
		PlayingTracks = tracks,
	}
end

-- =============================================================================
-- PILLAR 2: HELD MONSTER RIG IDLE ANIMATION + EQUIP TWEEN
-- =============================================================================

local function playHeldMonsterEquipTween(model: Model)
	local rootPart = model.PrimaryPart or model:FindFirstChild("RootPart")
	if not (rootPart and rootPart:IsA("BasePart")) then
		return
	end
	local motor = rootPart:FindFirstChild("HeldMonsterGripMotor")
	if not (motor and motor:IsA("Motor6D")) then
		return
	end
	local targetC0 = motor:GetAttribute("TargetGripC0")
	if typeof(targetC0) ~= "CFrame" then
		targetC0 = motor.C0
		motor:SetAttribute("TargetGripC0", targetC0)
	end
	local startC0 = (targetC0 :: CFrame) * CFrame.new(0, -0.45, 0.35) * CFrame.Angles(math.rad(-14), 0, 0)
	motor.C0 = startC0
	TweenService:Create(
		motor,
		TweenInfo.new(CharacterAnimConfig.EQUIP_BLEND_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ C0 = targetC0 :: CFrame }
	):Play()
end

local function registerHeldMonsterModel(model: Model)
	if heldMonsterStates[model] then
		return
	end
	local sculpt = model:FindFirstChild("HeldSculpt")
	local handles = MonsterRig.ExtractHandles(if sculpt and sculpt:IsA("Model") then sculpt else model)
	if not handles then
		return
	end
	-- Keep RootPart unanchored (welded to UpperTorso via HeldMonsterGripMotor) so it rides smoothly with chest!
	handles.RootPart.Anchored = false
	handles.RootPart.Massless = true
	handles.RootPart.CanCollide = false
	handles.RootPart.CanQuery = false
	handles.RootPart.CanTouch = false

	local now = os.clock()
	heldMonsterStates[model] = {
		Model = model,
		Handles = handles,
		Seed = rng:NextNumber(0, 100),
		NextLookAt = now + rng:NextNumber(0.9, 2.2),
		TargetLookYaw = 0,
		TargetLookPitch = 0,
		CurrLookYaw = 0,
		CurrLookPitch = 0,
		NextTwitchAt = now + rng:NextNumber(1.2, 3.0),
		TwitchImpulse = 0,
		EquipTweenPlayed = false,
	}
	playHeldMonsterEquipTween(model)
	heldMonsterStates[model].EquipTweenPlayed = true
end

local function scanCharacterHeldMonster(char: Model)
	local held = char:FindFirstChild("HeldMonsterModel")
	if held and held:IsA("Model") then
		registerHeldMonsterModel(held)
	end
end

local function updateHeldMonstersIdle(dt: number, now: number)
	for model, st in pairs(heldMonsterStates) do
		if not model.Parent then
			heldMonsterStates[model] = nil
			continue
		end

		local h = st.Handles
		if h.RootPart == model.PrimaryPart then
			local sculpt = model:FindFirstChild("HeldSculpt")
			if sculpt and sculpt:IsA("Model") then
				h = MonsterRig.ExtractHandles(sculpt) or h
				st.Handles = h
			end
		end
		local t = now + st.Seed

		-- Gentle breathing on RootHip
		local breath = math.sin(t * 2.8)
		local floating = h.Profile.Gait == "Hover" or h.Profile.Gait == "Swim"
		local breathY = if floating then 0.09 + h.Profile.Bob * 0.29 * math.sin(t * 1.95) else breath * 0.035
		local breathPitch = breath * 0.032
		local gentleSwayRoll = math.sin(t * 1.45) * 0.028

		if h.RootHip then
			h.RootHip.C0 = h.RootHipBaseC0 * CFrame.new(0, breathY, 0) * CFrame.Angles(breathPitch, 0, gentleSwayRoll)
		end

		-- Curious head look-around
		if now >= st.NextLookAt then
			st.NextLookAt = now + rng:NextNumber(1.4, 3.4)
			st.TargetLookYaw = rng:NextNumber(-0.34, 0.34)
			st.TargetLookPitch = rng:NextNumber(-0.14, 0.18)
		end
		local lookLerp = 1 - math.exp(-dt * 4.5)
		st.CurrLookYaw += (st.TargetLookYaw - st.CurrLookYaw) * lookLerp
		st.CurrLookPitch += (st.TargetLookPitch - st.CurrLookPitch) * lookLerp

		if h.Head then
			h.Head.Motor.C0 = h.Head.BaseC0
				* CFrame.Angles(st.CurrLookPitch + breath * 0.025, st.CurrLookYaw, -st.CurrLookYaw * 0.18)
		end

		-- Ear twitch & gentle sway
		if now >= st.NextTwitchAt then
			st.NextTwitchAt = now + rng:NextNumber(1.6, 4.0)
			st.TwitchImpulse = rng:NextNumber(0.24, 0.42) * (if rng:NextNumber() > 0.5 then 1 else -1)
		end
		st.TwitchImpulse *= math.exp(-dt * 11)
		for idx, ear in h.Ears do
			local twitch = if idx == 1 then st.TwitchImpulse else 0
			local sway = math.sin(t * 2.6 + idx * 1.1) * 0.08
			ear.Motor.C0 = ear.BaseC0 * CFrame.Angles(sway + twitch * 0.5, 0, ear.SideX * (0.06 + math.abs(twitch)))
		end

		-- Happy cascading tail wag
		for _, tail in h.Tails do
			local depth = tail.ChainDepth
			local phaseLag = (depth - 1) * 0.55
			local wagYaw = math.sin(t * 4.4 - phaseLag) * (0.20 + depth * 0.08)
			local wagPitch = math.sin(t * 2.2 - phaseLag) * 0.08 + 0.06
			tail.Motor.C0 = tail.BaseC0 * CFrame.Angles(wagPitch, wagYaw, 0)
		end

		-- Soft wing flutter (birds / dragons)
		for _, wing in h.Wings do
			local flutter = math.sin(t * 3.6 - (wing.ChainDepth - 1) * 0.4) * 0.14
			wing.Motor.C0 = wing.BaseC0 * CFrame.Angles(0, 0, wing.SideX * (0.12 + flutter))
		end

		-- Cute relaxed/gently swaying legs while held
		for _, leg in h.Legs do
			local dangle = if floating then 0.04 * breath else math.sin(t * 2.4 + leg.Index * 1.2) * 0.10
			local tuck = if floating then 0 elseif leg.RowZ < 0 then 0.24 else -0.18
			leg.Motor.C0 = leg.BaseC0 * CFrame.Angles(tuck + dangle, 0, leg.SideX * 0.06)
		end

		-- Trunk sway (mammoth)
		for _, trunk in h.Trunks do
			local sway = math.sin(t * 2.5 - (trunk.ChainDepth - 1) * 0.5) * 0.12
			trunk.Motor.C0 = trunk.BaseC0 * CFrame.Angles(sway, 0, sway * 0.4)
		end
	end
end

-- =============================================================================
-- PRE-SIMULATION PROCEDURAL POSE LAYER (Platform Ride + Held Monster + Weapon Idle)
-- =============================================================================

local function syncHeldAttributes(char: Model)
	local kindAttr = char:GetAttribute("HeldItemKind")
	local resolvedKind: HeldKind = "None"
	if kindAttr == "Monster" or char:FindFirstChild("HeldMonsterModel") ~= nil then
		resolvedKind = "Monster"
	elseif kindAttr == "Weapon" or char:FindFirstChild("EquippedWeaponModel") ~= nil then
		resolvedKind = "Weapon"
	end

	-- If a Tool is somehow equipped on the character, treat its pose via our controller (never default toolnone)
	local sizeAttr = char:GetAttribute("HeldMonsterSizeId")
	currentHeldSizeId = if typeof(sizeAttr) == "string" and sizeAttr ~= "" then sizeAttr else "Normal"
	currentHeldKind = resolvedKind

	if resolvedKind ~= lastHeldKindForEquip then
		lastHeldKindForEquip = resolvedKind
		if resolvedKind == "Monster" then
			scanCharacterHeldMonster(char)
		end
	end
end

local function isDualWield(char: Model): boolean
	return char:GetAttribute("DualWieldEquipped") == true or char:FindFirstChild("EquippedOffhandWeaponModel") ~= nil
end

local function applyPlatformRidePose(char: Model, joints: { [string]: JointRef }, alpha: number, now: number)
	local dual = isDualWield(char)
	local hasWeapon = char:FindFirstChild("EquippedWeaponModel") ~= nil
	local breath = math.sin(now * 2.4)

	-- Dynamic torso lean driven by platform velocity (clamped cleanly for readability)
	-- Moving forward -> lean slightly forward (-X pitch); braking -> lean back (+X pitch)
	-- Strafing/banking right -> roll into turn
	local pitchLean = math.clamp(-smoothLeanForward * math.rad(13), math.rad(-14), math.rad(10))
	local rollLean = math.clamp(-smoothLeanRight * math.rad(11), math.rad(-12), math.rad(12))
	local yawTwist = math.clamp(smoothLeanRight * math.rad(8), math.rad(-10), math.rad(10))

	-- Athletic surfing/riding stance: slightly bent knees, flat planted feet, balanced arms
	blendJointToward(
		joints,
		"Waist",
		CFrame.Angles(math.rad(-8) + pitchLean + breath * math.rad(1.2), math.rad(10) + yawTwist, rollLean),
		alpha
	)
	blendJointToward(
		joints,
		"Neck",
		CFrame.Angles(math.rad(6) - pitchLean * 0.5, math.rad(-8) - yawTwist * 0.5, -rollLean * 0.4),
		alpha
	)

	-- Lower body: bent knees + compensated ankles so boots stay flat on the grass platform!
	blendJointToward(joints, "RightHip", CFrame.Angles(math.rad(14), math.rad(-6), math.rad(8)), alpha)
	blendJointToward(joints, "RightKnee", CFrame.Angles(math.rad(-26), 0, 0), alpha)
	blendJointToward(joints, "RightAnkle", CFrame.Angles(math.rad(12), 0, math.rad(-6)), alpha)

	blendJointToward(joints, "LeftHip", CFrame.Angles(math.rad(20), math.rad(8), math.rad(-9)), alpha)
	blendJointToward(joints, "LeftKnee", CFrame.Angles(math.rad(-30), 0, 0), alpha)
	blendJointToward(joints, "LeftAnkle", CFrame.Angles(math.rad(10), 0, math.rad(7)), alpha)

	-- Arms: relaxed weapon-ready hold on right hand, balanced relaxed left arm (or twin-blade ready if dual)
	if dual then
		blendJointToward(
			joints,
			"RightShoulder",
			CFrame.Angles(math.rad(14) + breath * math.rad(1.5), math.rad(10), math.rad(18) - rollLean * 0.4),
			alpha
		)
		blendJointToward(joints, "RightElbow", CFrame.Angles(math.rad(28), 0, 0), alpha)
		blendJointToward(joints, "RightWrist", CFrame.Angles(math.rad(-8), 0, math.rad(-6)), alpha)

		blendJointToward(
			joints,
			"LeftShoulder",
			CFrame.Angles(math.rad(14) + breath * math.rad(1.5), math.rad(-10), math.rad(-18) - rollLean * 0.4),
			alpha
		)
		blendJointToward(joints, "LeftElbow", CFrame.Angles(math.rad(28), 0, 0), alpha)
		blendJointToward(joints, "LeftWrist", CFrame.Angles(math.rad(-8), 0, math.rad(6)), alpha)
	elseif hasWeapon then
		local idle = WeaponMotion.Get(WeaponMotion.EquippedId(char)).Idle
		blendJointToward(
			joints,
			"RightShoulder",
			CFrame.Angles(math.rad(idle.X + breath * 1.5), math.rad(8), math.rad(idle.Y) - rollLean * 0.35),
			alpha
		)
		blendJointToward(joints, "RightElbow", CFrame.Angles(math.rad(idle.Z), 0, 0), alpha)
		blendJointToward(joints, "RightWrist", CFrame.Angles(math.rad(-10), 0, math.rad(-5)), alpha)

		-- Left arm relaxed out slightly for aerial balance
		blendJointToward(
			joints,
			"LeftShoulder",
			CFrame.Angles(math.rad(6) - pitchLean * 0.3, math.rad(-6), math.rad(-20) - rollLean * 0.5),
			alpha
		)
		blendJointToward(joints, "LeftElbow", CFrame.Angles(math.rad(22), 0, 0), alpha)
		blendJointToward(joints, "LeftWrist", CFrame.identity, alpha)
	else
		-- Relaxed balanced arms (no weapon)
		blendJointToward(joints, "RightShoulder", CFrame.Angles(math.rad(6), 0, math.rad(18) - rollLean * 0.45), alpha)
		blendJointToward(joints, "RightElbow", CFrame.Angles(math.rad(20), 0, 0), alpha)
		blendJointToward(joints, "LeftShoulder", CFrame.Angles(math.rad(6), 0, math.rad(-18) - rollLean * 0.45), alpha)
		blendJointToward(joints, "LeftElbow", CFrame.Angles(math.rad(20), 0, 0), alpha)
	end
end

local function applyMonsterCradlePose(joints: { [string]: JointRef }, alpha: number, now: number, moveSpeed: number)
	local spec = CharacterAnimConfig.GetHeldTierSpec(currentHeldSizeId)
	local breath = math.sin(now * 2.6)
	local walkBob = math.clamp(moveSpeed / 16, 0, 1) * math.sin(now * 9.5) * math.rad(2.5)

	local shPitch = math.rad(spec.ShoulderPitchDeg) + breath * math.rad(1.4) + walkBob
	local shIn = math.rad(spec.ShoulderInwardDeg)
	local elBend = math.rad(spec.ElbowBendDeg) + breath * math.rad(1.0)

	-- Upper-body cradle layer ONLY (lower body 100% untouched so idle/walk/run/jump play natively!)
	-- Preserve 8% of locomotion arm bounce so holding feels alive while walking/running/jumping
	blendJointToward(joints, "RightShoulder", CFrame.Angles(shPitch, shIn * 0.55, -shIn * 0.85), alpha, 0.08)
	blendJointToward(joints, "RightElbow", CFrame.Angles(elBend, 0, math.rad(-14)), alpha, 0.06)
	blendJointToward(joints, "RightWrist", CFrame.Angles(math.rad(8), math.rad(16), math.rad(-10)), alpha, 0.04)

	blendJointToward(joints, "LeftShoulder", CFrame.Angles(shPitch, -shIn * 0.55, shIn * 0.85), alpha, 0.08)
	blendJointToward(joints, "LeftElbow", CFrame.Angles(elBend, 0, math.rad(14)), alpha, 0.06)
	blendJointToward(joints, "LeftWrist", CFrame.Angles(math.rad(8), math.rad(-16), math.rad(10)), alpha, 0.04)

	-- Subtle additive chest & head lean toward the cradled monster (blends smoothly with locomotion)
	addJointOffset(joints, "Waist", CFrame.Angles(math.rad(3), 0, 0), alpha)
	addJointOffset(
		joints,
		"Neck",
		CFrame.Angles(math.rad(6 + 2 * math.sin(now * 1.7)), math.rad(3 * math.sin(now * 1.15)), 0),
		alpha
	)
end

local function applyWeaponIdleHoldPose(
	char: Model,
	joints: { [string]: JointRef },
	alpha: number,
	now: number,
	moveSpeed: number
)
	local dual = isDualWield(char)
	local breath = math.sin(now * 2.2)
	local isMoving = moveSpeed > 1.5
	local runFactor = math.clamp(moveSpeed / 16, 0, 1)

	-- Wide heads need extra clearance. Keep the lower body on locomotion tracks.
	local stance = WeaponMotion.Get(WeaponMotion.EquippedId(char))
	local idle = stance.Idle
	local braced = stance.Action == "Chop" or stance.Action == "Crush"
	local pitchDeg = idle.X - runFactor * (if braced then 13 else 22)
	local outDeg = idle.Y + runFactor * 6 + math.sin(now * 2.2 - 0.7) * 1.2
	local elbowDeg = idle.Z + runFactor * 6 - breath * 2
	local wrist = if stance.Action == "Flick" then 28 elseif stance.Action == "Spin" then 19 else 0

	blendJointToward(
		joints,
		"RightShoulder",
		CFrame.Angles(math.rad(pitchDeg) + breath * math.rad(1.4), math.rad(8), math.rad(outDeg)),
		alpha,
		if isMoving then 0.22 else 0.08
	)
	blendJointToward(joints, "RightElbow", CFrame.Angles(math.rad(elbowDeg), 0, 0), alpha, 0.10)
	blendJointToward(joints, "RightWrist", CFrame.Angles(math.rad(-12), math.rad(wrist), math.rad(-6)), alpha, 0.05)

	if dual then
		blendJointToward(
			joints,
			"LeftShoulder",
			CFrame.Angles(math.rad(pitchDeg) + breath * math.rad(1.4), math.rad(-8), math.rad(-outDeg)),
			alpha,
			if isMoving then 0.22 else 0.08
		)
		blendJointToward(joints, "LeftElbow", CFrame.Angles(math.rad(elbowDeg), 0, 0), alpha, 0.10)
		blendJointToward(joints, "LeftWrist", CFrame.Angles(math.rad(-12), 0, math.rad(6)), alpha, 0.05)
	end
end

local function onPreSimulation(dt: number)
	local char = activeCharacter
	local hum = activeHumanoid
	local root = activeRoot
	local animator = activeAnimator
	if not (char and char.Parent and hum and hum.Health > 0 and root and root.Parent) then
		return
	end

	-- Respect Roblox Avatar Joint Upgrade throttling guidance
	if animator and animator.Parent then
		local okThrottled, throttled = pcall(function()
			return (animator :: any).EvaluationThrottled
		end)
		if okThrottled and throttled == true then
			return
		end
	end

	-- Yield cleanly when ProceduralAnim is actively driving a slash / fall / hero-land / summon pose
	if char:GetAttribute("ProceduralAnimActive") == true then
		return
	end

	syncHeldAttributes(char)

	-- Smooth platform velocity lean
	local velLerp = 1 - math.exp(-dt * CharacterAnimConfig.LEAN_RESPONSE)
	local targetFwd = math.clamp(rawPlatVel:Dot(rawPlatForward) / 68, -1.2, 1.2)
	local targetRight = math.clamp(rawPlatVel:Dot(rawPlatRight) / 68, -1.2, 1.2)
	smoothLeanForward += (targetFwd - smoothLeanForward) * velLerp
	smoothLeanRight += (targetRight - smoothLeanRight) * velLerp

	-- Smooth mode & equip blend alphas
	local rideTarget = if currentMode == "Platform" then 1 else 0
	local rideStep = dt / math.max(0.05, CharacterAnimConfig.RIDE_BLEND_TIME)
	if rideBlendAlpha < rideTarget then
		rideBlendAlpha = math.min(rideTarget, rideBlendAlpha + rideStep)
	elseif rideBlendAlpha > rideTarget then
		rideBlendAlpha = math.max(rideTarget, rideBlendAlpha - rideStep)
	end

	local allowHold = currentMode == "Normal"
	local equipStep = dt / math.max(0.05, CharacterAnimConfig.EQUIP_BLEND_TIME)
	local targetMonster = if allowHold and currentHeldKind == "Monster" then 1 else 0
	local targetWeapon = if allowHold and currentHeldKind == "Weapon" then 1 else 0

	if monsterBlendAlpha < targetMonster then
		monsterBlendAlpha = math.min(targetMonster, monsterBlendAlpha + equipStep)
	elseif monsterBlendAlpha > targetMonster then
		monsterBlendAlpha = math.max(targetMonster, monsterBlendAlpha - equipStep)
	end

	if weaponBlendAlpha < targetWeapon then
		weaponBlendAlpha = math.min(targetWeapon, weaponBlendAlpha + equipStep)
	elseif weaponBlendAlpha > targetWeapon then
		weaponBlendAlpha = math.max(targetWeapon, weaponBlendAlpha - equipStep)
	end

	local now = os.clock()
	local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude

	if rideBlendAlpha > 0.005 then
		applyPlatformRidePose(char, activeJoints, CharacterAnimConfig.EasePose(rideBlendAlpha), now)
	else
		if monsterBlendAlpha > 0.005 then
			applyMonsterCradlePose(activeJoints, CharacterAnimConfig.EasePose(monsterBlendAlpha), now, horizSpeed)
		end
		if weaponBlendAlpha > 0.005 then
			applyWeaponIdleHoldPose(char, activeJoints, CharacterAnimConfig.EasePose(weaponBlendAlpha), now, horizSpeed)
		end
	end
end

-- =============================================================================
-- CHARACTER LIFECYCLE BINDING (Local Player + Other Players' Held Monsters)
-- =============================================================================

local function watchCharacterForHeldMonsters(char: Model, m: any)
	scanCharacterHeldMonster(char)
	m:Connect(char.ChildAdded, function(child: Instance)
		if child.Name == "HeldMonsterModel" and child:IsA("Model") then
			task.defer(function()
				if child.Parent then
					registerHeldMonsterModel(child)
				end
			end)
		end
	end)
end

local function bindLocalCharacter(char: Model)
	charMaid:DoCleaning()
	if currentMode ~= "Normal" then
		CharacterAnimationController:ExitAllModes()
	end

	activeCharacter = char
	activeHumanoid = nil
	activeAnimator = nil
	activeRoot = nil
	activeJoints = {}
	monsterBlendAlpha = 0
	weaponBlendAlpha = 0
	rideBlendAlpha = 0
	lastHeldKindForEquip = "None"

	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and hum:IsA("Humanoid") and root and root:IsA("BasePart")) then
		return
	end
	if activeCharacter ~= char then
		return
	end

	activeHumanoid = hum
	activeRoot = root
	activeJoints = collectCharacterJoints(char)

	-- Re-collect joints if rig finishes assembling asynchronously
	task.delay(0.35, function()
		if activeCharacter == char and char.Parent then
			activeJoints = collectCharacterJoints(char)
		end
	end)

	-- Remove any legacy PlayEmote BindableFunction if one ever appears
	for _, desc in char:GetDescendants() do
		if desc.Name == "PlayEmote" and desc:IsA("BindableFunction") then
			pcall(function()
				desc:Destroy()
			end)
		end
	end
	charMaid:Connect(char.DescendantAdded, function(desc: Instance)
		if desc.Name == "PlayEmote" and desc:IsA("BindableFunction") then
			task.defer(function()
				if desc.Parent then
					pcall(function()
						desc:Destroy()
					end)
				end
			end)
		end
	end)

	-- Bind Animator & AnimationGuard immediately
	local animator = hum:WaitForChild("Animator", 10)
	if animator and animator:IsA("Animator") and activeCharacter == char then
		activeAnimator = animator
		sweepPlayingTracks()
		charMaid:Connect(animator.AnimationPlayed, function(track: AnimationTrack)
			enforceTrackAllowed(track)
		end)
	end

	-- Guard against Freefall/Jumping ever activating during Platform mode
	charMaid:Connect(hum.StateChanged, function(_oldState: Enum.HumanoidStateType, newState: Enum.HumanoidStateType)
		if currentMode == "Platform" then
			if
				newState == Enum.HumanoidStateType.Freefall
				or newState == Enum.HumanoidStateType.FallingDown
				or newState == Enum.HumanoidStateType.Jumping
				or newState == Enum.HumanoidStateType.GettingUp
			then
				setPlatformStatesDisabled(hum, true)
				pcall(function()
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end)
				sweepPlayingTracks()
			end
		end
	end)

	-- Guaranteed cleanup on death or removal
	charMaid:Connect(hum.Died, function()
		CharacterAnimationController:ExitAllModes()
	end)
	charMaid:Connect(char.AncestryChanged, function()
		if not char:IsDescendantOf(Workspace) then
			CharacterAnimationController:ExitAllModes()
		end
	end)

	watchCharacterForHeldMonsters(char, charMaid)
	syncHeldAttributes(char)
end

local function bindOtherPlayerHeldMonsters(plr: Player)
	if plr == localPlayer then
		return
	end
	local function onChar(char: Model)
		scanCharacterHeldMonster(char)
		persistentMaid:Connect(char.ChildAdded, function(child: Instance)
			if child.Name == "HeldMonsterModel" and child:IsA("Model") then
				task.defer(function()
					if child.Parent then
						registerHeldMonsterModel(child)
					end
				end)
			end
		end)
	end
	if plr.Character then
		onChar(plr.Character)
	end
	persistentMaid:Connect(plr.CharacterAdded, onChar)
end

function CharacterAnimationController:Init()
	disableCoreGuiEmotesMenu()
	disableTextChatEmoteCommands()
end

function CharacterAnimationController:Start()
	if localPlayer.Character then
		task.spawn(bindLocalCharacter, localPlayer.Character)
	end
	persistentMaid:Connect(localPlayer.CharacterAdded, function(char: Model)
		task.spawn(bindLocalCharacter, char)
	end)

	for _, plr in Players:GetPlayers() do
		bindOtherPlayerHeldMonsters(plr)
	end
	persistentMaid:Connect(Players.PlayerAdded, bindOtherPlayerHeldMonsters)

	-- PreSimulation drives procedural AnimationConstraint / Motor6D .Transform layers
	persistentMaid:Connect(RunService.PreSimulation, onPreSimulation)

	-- RenderStepped drives MonsterRig breathing/sway on all held monsters
	persistentMaid:Connect(RunService.RenderStepped, function(dt: number)
		updateHeldMonstersIdle(math.min(dt, 0.05), os.clock())
	end)
end

return CharacterAnimationController
