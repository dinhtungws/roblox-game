--!strict

-- MonsterAnimatorController:
--   Single RenderStepped procedural animation + roaming locomotion engine for ALL voxel monsters
--   (Workspace.ActiveMonsters hunting arena + PlotUIController client roaming pastures).
--   Implements the roblox-monster-animation specification:
--     - Motor6D joints (RootHip, Head, Jaw, Legs, multi-segment Tail chains, Ears/Antennae,
--       Wings/WingTips, Arms/Pincers, Trunks) via shared MonsterRig + 30 species profiles + DefaultProfile
--     - Distance-driven locomotion phase (phase += speed / stride * 2pi * dt) -> zero foot sliding
--     - Quadruped diagonal gait w/ swing foot-lift, Hexapod tripod gait, Biped stride,
--       Penguin waddle, asymmetric Hopper leap with squash & stretch + takeoff dust
--     - Smooth accel/decel, turn-rate clamping, lean into turns, pitch on accel/decel
--     - Damped springs for cascading tail chains, floppy ears, antennae, wingtips & trunks
--     - Idle breathing, head look-around, single-ear twitch, and random sniff/graze pauses
--     - Spawn pop-in ease-out + pooled dust puff at doorway; exit scale-out + fade
--     - Panic/flee (click, player proximity, or hunter platform swoop): faster gait + quick head darts
--     - Unified Plot Roaming: random targets, arrival braking, idle pauses, pairwise separation
--     - Distance & frustum LOD: near/on-screen full Motor6D+spring anim; far/off-screen move only
--     - Reusable Model + Dust VFX object pools

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Voxels = Shared:WaitForChild("Voxels")
local MonsterSmokeAura = require(script.Parent.Parent.Modules.VFX.MonsterSmokeAura)
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local MonsterPath = require(Shared:WaitForChild("MonsterPath"))
local Types = require(Shared:WaitForChild("Types"))
local MonsterRig = require(Voxels:WaitForChild("MonsterRig"))
local Motion = require(Voxels:WaitForChild("MonsterMotion"))
local MonsterFactory = require(Voxels:WaitForChild("MonsterFactory"))
local VoxelCore = require(Voxels:WaitForChild("VoxelCore"))
local Maid = require(Shared:WaitForChild("Maid"))

export type RigHandles = MonsterRig.RigHandles
export type MotorSlot = MonsterRig.MotorSlot

export type PlotRoamState = {
	PlotIndex: number,
	OriginCF: CFrame,
	InvOriginCF: CFrame,
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
	FloorY: number,
	HalfHeight: number,
	Radius: number,
	LocalX: number,
	LocalZ: number,
	GoalLocalX: number,
	GoalLocalZ: number,
	RoamState: "Idle" | "Walking",
	RoamTimer: number,
	WalkSpeed: number,
	SepLocalX: number,
	SepLocalZ: number,
	LastProximityPanicAt: number,
}

export type PlotRoamConfig = {
	PlotIndex: number,
	OriginCF: CFrame,
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
	FloorY: number,
	HalfHeight: number,
	Radius: number,
	StartLocalX: number,
	StartLocalZ: number,
	StartYaw: number,
	DoorWorldPos: Vector3?,
	Resume: PlotRoamState?,
}

type AnimActor = {
	Key: string,
	Source: "Hunt" | "Plot",
	PoolKey: string?,
	Model: Model,
	Handles: RigHandles,
	BaseTransparencies: { [BasePart]: number },

	-- Kinematics
	TargetPos: Vector3,
	TargetYaw: number,
	DesiredSpeed: number,
	CurrentPos: Vector3,
	Velocity: Vector3,
	CurrentYaw: number,
	PrevYaw: number,
	SmoothedAngVel: number,
	SmoothedAccel: number,
	LastSpeed: number,

	-- Locomotion & Secondary Springs
	GaitPhase: number,
	Recoil: number,
	LastPoseTick: number,
	PrevHopCycle: number,
	SquashDirty: boolean,
	TailYaw: number,
	TailYawVel: number,
	TailPitch: number,
	TailPitchVel: number,
	EarPitch: number,
	EarPitchVel: number,
	EarRoll: number,
	EarRollVel: number,
	TrunkPitch: number,
	TrunkPitchVel: number,
	PrevHopHeight: number,
	VertVel: number,

	-- Idle & Panic state
	Seed: number,
	IdleLookYaw: number,
	IdleLookPitch: number,
	CurrLookYaw: number,
	CurrLookPitch: number,
	NextLookAt: number,
	GrazeUntil: number,
	GrazeBlend: number,
	NextGrazeAt: number,
	NextTwitchAt: number,
	TwitchImpulse: number,
	LocalPanicUntil: number,
	NextFarUpdate: number?,
	PoseCulled: boolean,
	IsPaused: boolean,
	IsPanicked: boolean,

	-- Unified Plot Roaming State (Plot monsters only)
	PlotRoam: PlotRoamState?,

	-- Deterministic Spawn Record (Hunt monsters only — ZERO per-frame network replication!)
	SpawnMarker: Configuration?,
	SpawnRecord: Types.MonsterSpawnRecord?,
	LastStage: MonsterPath.PathStage?,
	DoorExitDustFired: boolean,

	-- Spawn / Exit lifecycle
	PopProgress: number,
	PopSizeDirty: boolean,
	Exiting: boolean,
	ExitProgress: number,
	ExitDone: boolean,
	DustSpawned: boolean,
	OnExitFinished: (() -> ())?,
}

local MonsterAnimatorController = {
	Name = "MonsterAnimatorController",
}

local localPlayer = Players.LocalPlayer
local fastMode = false
local maid = Maid.new()
local rng = Random.new()

local actorsByKey: { [string]: AnimActor } = {}
local actorsByModel: { [Model]: AnimActor } = {}
local actorsByMarker: { [Instance]: AnimActor } = {}
local plotActorsByIndex: { [number]: { AnimActor } } = {}
local exitingSeq = 0
local clientActiveMonstersFolder: Folder? = nil

-- Reusable Model Pool & Pool Storage Folder
local modelPool: { [string]: { Model } } = {}
local poolStorageFolder: Folder? = nil
local MAX_POOL_PER_KEY = 6

-- Reusable Dust Particle Emitter Pool
type DustNode = {
	Part: Part,
	Emitter: ParticleEmitter,
	BusyUntil: number,
}
local dustPool: { DustNode } = {}
local DUST_POOL_SIZE = 18

-- LOD Thresholds (animate only near/on-screen; far just move)
local TOUCH = game:GetService("UserInputService").TouchEnabled
local NEAR_ALWAYS_DIST = 34

-- Telemetry counters for live profiling / QA
local lastNearCount = 0
local lastFarCount = 0

local function getPoolStorage(): Folder
	if poolStorageFolder and poolStorageFolder.Parent then
		return poolStorageFolder
	end
	local existing = ReplicatedStorage:FindFirstChild("_MonsterPoolCache")
	if existing and existing:IsA("Folder") then
		poolStorageFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "_MonsterPoolCache"
	f.Parent = ReplicatedStorage
	poolStorageFolder = f
	return f
end

local function createDustNode(): DustNode
	local p = Instance.new("Part")
	p.Name = "PooledDustNode"
	p.Size = Vector3.new(0.4, 0.2, 0.4)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = Workspace

	local em = Instance.new("ParticleEmitter")
	em.Name = "DustBurst"
	em.Texture = VoxelCore.SMOKE_TEXTURE
	em.Enabled = false
	em.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 240, 224)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 202, 185)),
	})
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.4, 0.95),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	em.Lifetime = NumberRange.new(0.32, 0.55)
	em.Speed = NumberRange.new(4, 10)
	em.SpreadAngle = Vector2.new(65, 65)
	em.Acceleration = Vector3.new(0, -10, 0)
	em.Rate = 0
	em.Parent = p

	return {
		Part = p,
		Emitter = em,
		BusyUntil = 0,
	}
end

local function emitDustAt(worldPos: Vector3, scaleMult: number?, count: number?)
	local now = os.clock()
	local chosen: DustNode? = nil
	for _, node in dustPool do
		if now >= node.BusyUntil then
			chosen = node
			break
		end
	end
	if not chosen and #dustPool < DUST_POOL_SIZE + 8 then
		local fresh = createDustNode()
		table.insert(dustPool, fresh)
		chosen = fresh
	end
	if not chosen then
		chosen = dustPool[1]
	end
	if not chosen then
		return
	end

	local sc = math.clamp(scaleMult or 1, 0.5, 3.0)
	chosen.Part.Position = worldPos
	chosen.Emitter.Speed = NumberRange.new(3.2 * sc, 8.8 * sc)
	chosen.Emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.32 * sc),
		NumberSequenceKeypoint.new(0.4, 0.85 * sc),
		NumberSequenceKeypoint.new(1, 0),
	})
	chosen.BusyUntil = now + 0.6
	chosen.Emitter:Emit(if fastMode then math.ceil((count or 10) * 0.35) else count or 10)
end

local function shortestAngleDiff(fromAngle: number, toAngle: number): number
	return (toAngle - fromAngle + math.pi) % (math.pi * 2) - math.pi
end

local function easeOutBack(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	local x = t - 1
	return 1 + c3 * x * x * x + c1 * x * x
end

-- Test the whole segment so a clear destination behind a neighbor isn't
-- mistaken for a clear route. Overlapping monsters can always move apart.
local function plotStepBlocked(pr: PlotRoamState, x: number, z: number): boolean
	local list = plotActorsByIndex[pr.PlotIndex]
	if not list then
		return false
	end
	local vx, vz = x - pr.LocalX, z - pr.LocalZ
	local lengthSq = vx * vx + vz * vz
	if lengthSq == 0 then
		return false
	end
	for _, other in list do
		local peer = other.PlotRoam
		if peer and peer ~= pr and not other.Exiting then
			local dx, dz = peer.LocalX - pr.LocalX, peer.LocalZ - pr.LocalZ
			local dot = dx * vx + dz * vz
			if dot > 0 then
				local t = math.min(1, dot / lengthSq)
				local gap = pr.Radius + peer.Radius + 0.25
				if (dx - vx * t) ^ 2 + (dz - vz * t) ^ 2 < gap * gap then
					return true
				end
			end
		end
	end
	return false
end

local function pickPlotGoal(pr: PlotRoamState, avoidX: number?, avoidZ: number?): (number, number)
	local minX = math.min(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
	local maxX = math.max(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
	local minZ = math.min(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)
	local maxZ = math.max(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)

	local bestX = rng:NextNumber(minX, maxX)
	local bestZ = rng:NextNumber(minZ, maxZ)
	if not (avoidX and avoidZ) then
		return bestX, bestZ
	end

	bestX, bestZ = avoidX, avoidZ
	local bestDistSq = 0
	for _ = 1, 12 do
		local cx = rng:NextNumber(minX, maxX)
		local cz = rng:NextNumber(minZ, maxZ)
		for _ = 1, 3 do
			if not plotStepBlocked(pr, cx, cz) then
				break
			end
			cx, cz = (cx + avoidX) / 2, (cz + avoidZ) / 2
		end
		if plotStepBlocked(pr, cx, cz) then
			continue
		end
		local d2 = (cx - avoidX) ^ 2 + (cz - avoidZ) ^ 2
		if d2 >= 64 then
			return cx, cz
		end
		if d2 > bestDistSq then
			bestDistSq = d2
			bestX, bestZ = cx, cz
		end
	end
	return bestX, bestZ
end

local function pickFleeGoal(pr: PlotRoamState, threatLocalX: number, threatLocalZ: number): (number, number)
	local minX = math.min(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
	local maxX = math.max(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
	local minZ = math.min(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)
	local maxZ = math.max(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)

	local dx = pr.LocalX - threatLocalX
	local dz = pr.LocalZ - threatLocalZ
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.1 then
		local ang = rng:NextNumber(0, math.pi * 2)
		dx, dz = math.cos(ang), math.sin(ang)
	else
		dx /= len
		dz /= len
	end

	local fleeDist = rng:NextNumber(11, 18)
	local jitter = rng:NextNumber(-0.45, 0.45)
	local ca, sa = math.cos(jitter), math.sin(jitter)
	local fx = pr.LocalX + (dx * ca - dz * sa) * fleeDist
	local fz = pr.LocalZ + (dx * sa + dz * ca) * fleeDist
	return math.clamp(fx, minX, maxX), math.clamp(fz, minZ, maxZ)
end

local function captureBaseTransparencies(model: Model): { [BasePart]: number }
	local map: { [BasePart]: number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			map[d] = d.Transparency
		end
	end
	return map
end

local function restoreModelVisuals(model: Model, baseTrans: { [BasePart]: number }?)
	if baseTrans then
		for p, tr in pairs(baseTrans) do
			if p.Parent then
				p.Transparency = tr
				local origCol = p:GetAttribute("_OrigColor")
				if typeof(origCol) == "Color3" then
					p.Color = origCol
				end
			end
		end
	else
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "RootPart" then
				local baseTr = d:GetAttribute("_BaseTransparency")
				d.Transparency = if typeof(baseTr) == "number" then baseTr else 0
				local origCol = d:GetAttribute("_OrigColor")
				if typeof(origCol) == "Color3" then
					d.Color = origCol
				end
			end
		end
	end
	model:SetAttribute("IsLockedVisual", false)
end

local function scaleCFramePos(cf: CFrame, s: number): CFrame
	local rot = cf - cf.Position
	return CFrame.new(cf.Position * s) * rot
end

local function applyPopRigScale(handles: RigHandles, popScale: number)
	for _, pr in handles.AllParts do
		if pr.Part.Parent then
			pr.Part.Size = pr.BaseSize * popScale
		end
	end
	for _, ws in handles.AllWelds do
		if ws.Weld.Parent then
			ws.Weld.C0 = scaleCFramePos(ws.BaseC0, popScale)
			ws.Weld.C1 = scaleCFramePos(ws.BaseC1, popScale)
		end
	end
	for _, slot in handles.AllMotors do
		slot.Motor.C1 = scaleCFramePos(slot.BaseC1, popScale)
	end
	if handles.RootHip then
		handles.RootHip.C1 = scaleCFramePos(handles.RootHipBaseC1, popScale)
	end
end

local function restorePopRigScale(handles: RigHandles)
	for _, pr in handles.AllParts do
		if pr.Part.Parent then
			pr.Part.Size = pr.BaseSize
		end
	end
	for _, ws in handles.AllWelds do
		if ws.Weld.Parent then
			ws.Weld.C0 = ws.BaseC0
			ws.Weld.C1 = ws.BaseC1
		end
	end
	for _, slot in handles.AllMotors do
		slot.Motor.C1 = slot.BaseC1
	end
	if handles.RootHip then
		handles.RootHip.C1 = handles.RootHipBaseC1
	end
end

local function removeFromPlotList(actor: AnimActor)
	local pr = actor.PlotRoam
	if not pr then
		return
	end
	local list = plotActorsByIndex[pr.PlotIndex]
	if not list then
		return
	end
	local idx = table.find(list, actor)
	if idx then
		table.remove(list, idx)
	end
end

-- Resolve expansion motion once per pooled actor, using the rig's private profile copy.
local function configureExpansion(handles: RigHandles)
	local species = handles.Species
	local profile = handles.Profile
	if
		species == "abyss_watcher"
		or species == "eye_of_judgment"
		or species == "celestial_calamity"
		or species == "fallen_seraph"
	then
		profile.Gait = if species == "abyss_watcher" then "Swim" else "Hover"
		profile.Bob = if species == "eye_of_judgment" then 0.14 else 0.23
		return
	end
	if species == "abyssal_devourer" or species == "bloom_maw" or species == "the_hollow_sovereign" then
		for _, slot in handles.Legs do
			local part = slot.Motor.Part1
			slot.RowZ = if part and part.Name:sub(1, 4) == "Rear" then 1 else -1
		end
		profile.Gait = "Quadruped"
		profile.Bob = 0.10
	elseif species == "coral_crawler" then
		profile.Gait = "Biped"
		profile.Bob = 0.09
	else
		return
	end
end

local function createActor(
	key: string,
	source: "Hunt" | "Plot",
	model: Model,
	poolKey: string?,
	doorPos: Vector3?,
	skipSpawnPop: boolean?
): AnimActor?
	local handles = MonsterRig.ExtractHandles(model)
	if not handles then
		return nil
	end
	configureExpansion(handles)

	-- RootPart anchored + non-queryable; Body & limbs unanchored/Massless so Motor6Ds swing freely
	handles.RootPart.Anchored = true
	handles.RootPart.CanCollide = false
	handles.RootPart.CanQuery = false
	if source == "Plot" then
		pcall(function()
			handles.RootPart.CollisionGroup = "FarmMonsters"
		end)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= handles.RootPart then
			local isTierDetail = d:GetAttribute("IsTierDetail") == true
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = not isTierDetail
			if source == "Plot" then
				pcall(function()
					d.CollisionGroup = "FarmMonsters"
				end)
			end
		end
	end

	local startCF = handles.RootPart.CFrame
	local rx, ry, rz = startCF:ToOrientation()
	local _ = rx + rz
	local now = os.clock()

	local actor: AnimActor = {
		Key = key,
		Source = source,
		PoolKey = poolKey,
		Model = model,
		Handles = handles,
		BaseTransparencies = captureBaseTransparencies(model),

		TargetPos = startCF.Position,
		TargetYaw = tonumber(model:GetAttribute("ServerYaw")) or ry,
		DesiredSpeed = 0,
		CurrentPos = startCF.Position,
		Velocity = Vector3.zero,
		CurrentYaw = ry,
		PrevYaw = ry,
		SmoothedAngVel = 0,
		SmoothedAccel = 0,
		LastSpeed = 0,

		GaitPhase = rng:NextNumber(0, math.pi * 2),
		Recoil = 0,
		LastPoseTick = -1,
		PrevHopCycle = 0,
		SquashDirty = false,
		TailYaw = 0,
		TailYawVel = 0,
		TailPitch = 0,
		TailPitchVel = 0,
		EarPitch = 0,
		EarPitchVel = 0,
		EarRoll = 0,
		EarRollVel = 0,
		TrunkPitch = 0,
		TrunkPitchVel = 0,
		PrevHopHeight = 0,
		VertVel = 0,

		Seed = rng:NextNumber(0, 100),
		IdleLookYaw = 0,
		IdleLookPitch = 0,
		CurrLookYaw = 0,
		CurrLookPitch = 0,
		NextLookAt = now + rng:NextNumber(0.8, 2.6),
		GrazeUntil = 0,
		GrazeBlend = 0,
		NextGrazeAt = now + rng:NextNumber(3.5, 8.5),
		NextTwitchAt = now + rng:NextNumber(1.4, 3.8),
		TwitchImpulse = 0,
		LocalPanicUntil = 0,
		PoseCulled = false,
		IsPaused = false,
		IsPanicked = false,

		PlotRoam = nil,

		SpawnMarker = nil,
		SpawnRecord = nil,
		LastStage = nil,
		DoorExitDustFired = false,

		PopProgress = if skipSpawnPop then 1 else 0,
		PopSizeDirty = not skipSpawnPop,
		Exiting = false,
		ExitProgress = 0,
		ExitDone = false,
		DustSpawned = skipSpawnPop == true,
		OnExitFinished = nil,
	}

	if not skipSpawnPop then
		applyPopRigScale(handles, 0.05)
		local dustPt = doorPos or (startCF.Position - Vector3.new(0, handles.HipHeight * 0.85, 0))
		emitDustAt(dustPt, handles.BaseScale, 10)
		actor.DustSpawned = true
	end

	actorsByKey[key] = actor
	actorsByModel[model] = actor
	return actor
end

local function returnModelToPool(poolKey: string, model: Model, handles: RigHandles, baseTrans: { [BasePart]: number })
	MonsterSmokeAura.untrack(model)
	MonsterRig.ResetPose(handles)
	for _, effect in model:GetDescendants() do
		if effect:IsA("Trail") or effect:IsA("ParticleEmitter") then
			effect:Clear()
		end
	end
	if model:GetAttribute("PlotFit") then
		model:ScaleTo(1)
		model:SetAttribute("PlotFit", nil)
	end
	restoreModelVisuals(model, baseTrans)

	local bucket = modelPool[poolKey]
	if not bucket then
		bucket = {}
		modelPool[poolKey] = bucket
	end
	if #bucket >= MAX_POOL_PER_KEY then
		model:Destroy()
		return
	end

	-- Remove temporary UI tags before storing cleanly in ReplicatedStorage cache
	for _, d in model:GetDescendants() do
		if d:IsA("BillboardGui") or (d:IsA("Highlight") and d.Name ~= "CartoonOutline") then
			d:Destroy()
		end
	end
	model.Parent = getPoolStorage()
	table.insert(bucket, model)
end

-- =============================================================================
-- PUBLIC POOL + UNIFIED PLOT AGENT + PANIC API
-- =============================================================================

function MonsterAnimatorController:AcquireModel(poolKey: string, factoryFn: () -> Model): Model
	local bucket = modelPool[poolKey]
	if bucket then
		while #bucket > 0 do
			local recycled = table.remove(bucket) :: Model
			if recycled then
				local handles = MonsterRig.ExtractHandles(recycled)
				if handles then
					MonsterRig.ResetPose(handles)
					restoreModelVisuals(recycled, nil)
					return recycled
				end
				recycled:Destroy()
			end
		end
	end

	local fresh = factoryFn()
	MonsterRig.SetupRig(fresh)
	return fresh
end

function MonsterAnimatorController:ReleaseModel(
	poolKey: string,
	model: Model,
	exitDustPos: Vector3?,
	doExitAnim: boolean?
)
	local existingActor = actorsByModel[model]
	if doExitAnim and existingActor and model.Parent then
		if existingActor.Exiting then
			return
		end
		-- Free the active slot key immediately so re-registering the same UID never collides during exit fade.
		removeFromPlotList(existingActor)
		actorsByKey[existingActor.Key] = nil
		exitingSeq += 1
		local exitKey = `__Exiting_{exitingSeq}`
		existingActor.Key = exitKey
		actorsByKey[exitKey] = existingActor
		existingActor.PoolKey = poolKey
		existingActor.Exiting = true
		existingActor.ExitProgress = 0
		existingActor.OnExitFinished = function()
			actorsByKey[exitKey] = nil
			actorsByModel[model] = nil
			returnModelToPool(poolKey, model, existingActor.Handles, existingActor.BaseTransparencies)
		end
		local dustPt = exitDustPos
			or (existingActor.CurrentPos - Vector3.new(0, existingActor.Handles.HipHeight * 0.85, 0))
		emitDustAt(dustPt, existingActor.Handles.BaseScale, 10)
		return
	end

	if existingActor then
		removeFromPlotList(existingActor)
		actorsByKey[existingActor.Key] = nil
		actorsByModel[model] = nil
		returnModelToPool(poolKey, model, existingActor.Handles, existingActor.BaseTransparencies)
	else
		local handles = MonsterRig.ExtractHandles(model)
		if handles then
			returnModelToPool(poolKey, model, handles, {})
		else
			MonsterSmokeAura.untrack(model)
			model:Destroy()
		end
	end
end

-- Registers a plot monster directly into the unified RenderStepped roaming + procedural rig engine.
function MonsterAnimatorController:GetPlotPose(model: Model): (PlotRoamState?, number)
	local actor = actorsByModel[model]
	if actor and not actor.Exiting then
		return actor.PlotRoam, actor.CurrentYaw
	end
	return nil, 0
end

function MonsterAnimatorController:RegisterPlotAgent(uid: string, model: Model, poolKey: string, cfg: PlotRoamConfig)
	local key = `Plot_{uid}`
	if actorsByKey[key] then
		return
	end

	local spawnWorldCF = cfg.OriginCF * CFrame.new(cfg.StartLocalX, cfg.FloorY + cfg.HalfHeight, cfg.StartLocalZ)
	local spawnWorldPos = spawnWorldCF.Position
	model:PivotTo(CFrame.new(spawnWorldPos) * CFrame.Angles(0, cfg.StartYaw, 0))

	local actor = createActor(key, "Plot", model, poolKey, cfg.DoorWorldPos, cfg.Resume ~= nil)
	if not actor then
		return
	end

	-- PlotUIController uses species|size|mutation as its pool key.
	local speciesId = string.match(poolKey, "^([^|]+)")
	local species = if speciesId then MonstersConfig.Get(speciesId) else nil
	if species then
		model:SetAttribute("SpeciesId", species.Id)
		model:SetAttribute("Rarity", species.Rarity)
		model:SetAttribute("IsBlizzardSpecial", species.BiomeId == "blizzard_event")
		MonsterSmokeAura.track(model)
	end

	local profile = actor.Handles.Profile
	local fit = tonumber(model:GetAttribute("PlotFit")) or 1
	actor.Handles.SizeScale *= fit
	actor.Handles.HipHeight = cfg.HalfHeight
	local tierSpeedMult = math.clamp(math.pow(actor.Handles.SizeScale, 0.35), 0.9, 1.65)
	local walkSpd = profile.WalkSpeed * tierSpeedMult * rng:NextNumber(0.88, 1.15)
	local startsWalking = rng:NextNumber() < 0.72
	local pr: PlotRoamState = {
		PlotIndex = cfg.PlotIndex,
		OriginCF = cfg.OriginCF,
		InvOriginCF = cfg.OriginCF:Inverse(),
		MinX = cfg.MinX,
		MaxX = cfg.MaxX,
		MinZ = cfg.MinZ,
		MaxZ = cfg.MaxZ,
		FloorY = cfg.FloorY,
		HalfHeight = cfg.HalfHeight,
		Radius = cfg.Radius,
		LocalX = cfg.StartLocalX,
		LocalZ = cfg.StartLocalZ,
		GoalLocalX = cfg.StartLocalX,
		GoalLocalZ = cfg.StartLocalZ,
		RoamState = if startsWalking then "Walking" else "Idle",
		RoamTimer = if startsWalking then rng:NextNumber(2.8, 5.8) else rng:NextNumber(1.4, 3.4),
		WalkSpeed = walkSpd,
		SepLocalX = 0,
		SepLocalZ = 0,
		LastProximityPanicAt = 0,
	}
	local previous = cfg.Resume
	if previous then
		pr.GoalLocalX, pr.GoalLocalZ = previous.GoalLocalX, previous.GoalLocalZ
		pr.RoamTimer, pr.RoamState = previous.RoamTimer, previous.RoamState
		pr.WalkSpeed = previous.WalkSpeed
	elseif startsWalking then
		pr.GoalLocalX, pr.GoalLocalZ = pickPlotGoal(pr, pr.LocalX, pr.LocalZ)
	end

	actor.PlotRoam = pr
	actor.CurrentPos = spawnWorldPos
	actor.TargetPos = spawnWorldPos
	actor.CurrentYaw = cfg.StartYaw
	actor.TargetYaw = cfg.StartYaw
	actor.PrevYaw = cfg.StartYaw

	local bucket = plotActorsByIndex[cfg.PlotIndex]
	if not bucket then
		bucket = {}
		plotActorsByIndex[cfg.PlotIndex] = bucket
	end
	table.insert(bucket, actor)
end

function MonsterAnimatorController:UnregisterPlotAgent(uid: string, poolKey: string, doExitAnim: boolean?)
	local key = `Plot_{uid}`
	local actor = actorsByKey[key]
	if not actor then
		return
	end
	self:ReleaseModel(poolKey, actor.Model, nil, doExitAnim ~= false)
end

function MonsterAnimatorController:ReactToHit(model: Model)
	local actor = actorsByModel[model]
	if actor then
		actor.Recoil = 1
	end
end

function MonsterAnimatorController:TriggerPanic(target: Model | string, duration: number?, fleeFromWorldPos: Vector3?)
	local actor: AnimActor? = nil
	if typeof(target) == "Instance" and target:IsA("Model") then
		actor = actorsByModel[target]
	elseif type(target) == "string" then
		actor = actorsByKey[`Plot_{target}`] or actorsByKey[target]
	end
	if not actor then
		return
	end
	local dur = duration or 2.0
	if actor.Source == "Hunt" and os.clock() < actor.LocalPanicUntil then
		return
	end
	actor.LocalPanicUntil = os.clock() + dur
	actor.IsPanicked = true
	actor.GrazeUntil = 0
	actor.TwitchImpulse = 0.42 * (if rng:NextNumber() > 0.5 then 1 else -1)

	-- If this is a roaming plot monster, immediately pick a flee waypoint away from the threat!
	local pr = actor.PlotRoam
	if pr then
		if fleeFromWorldPos then
			local threatLocal = pr.OriginCF:PointToObjectSpace(fleeFromWorldPos)
			pr.GoalLocalX, pr.GoalLocalZ = pickFleeGoal(pr, threatLocal.X, threatLocal.Z)
		else
			pr.GoalLocalX, pr.GoalLocalZ = pickPlotGoal(pr, pr.LocalX, pr.LocalZ)
		end
		pr.RoamState = "Walking"
		pr.RoamTimer = math.max(dur, 2.2)
	end

	emitDustAt(actor.CurrentPos - Vector3.new(0, actor.Handles.HipHeight * 0.85, 0), actor.Handles.BaseScale * 0.72, 7)
end

function MonsterAnimatorController:GetTelemetry()
	local totalActors = 0
	local plotActors = 0
	local huntActors = 0
	for _, act in pairs(actorsByKey) do
		totalActors += 1
		if act.Source == "Plot" then
			plotActors += 1
		else
			huntActors += 1
		end
	end
	local pooledModels = 0
	for _, list in pairs(modelPool) do
		pooledModels += #list
	end
	return {
		TotalActors = totalActors,
		PlotActors = plotActors,
		HuntActors = huntActors,
		NearAnimated = lastNearCount,
		FarCulled = lastFarCount,
		PooledModels = pooledModels,
		DustPoolSize = #dustPool,
	}
end

-- =============================================================================
-- UNIFIED PLOT PROXIMITY STEERING (Footprint-radius spacing, clamped inside plot)
-- =============================================================================

local function computePlotSeparationForces(now: number, playerWorldPos: Vector3?, playerSpeed: number)
	for _, list in pairs(plotActorsByIndex) do
		local count = #list
		for i = 1, count do
			local a = list[i]
			local prA = a.PlotRoam
			if prA and not a.Exiting then
				prA.SepLocalX = 0
				prA.SepLocalZ = 0
			end
		end

		for i = 1, count do
			local a = list[i]
			local prA = a.PlotRoam
			if prA and not a.Exiting then
				for j = i + 1, count do
					local b = list[j]
					local prB = b.PlotRoam
					if prB and not b.Exiting then
						local dx = prA.LocalX - prB.LocalX
						local dz = prA.LocalZ - prB.LocalZ
						local distSq = dx * dx + dz * dz
						local desiredDist = prA.Radius + prB.Radius + 1.8
						if distSq < desiredDist * desiredDist then
							local dist = math.sqrt(distSq)
							local nx, nz
							if dist < 0.05 then
								local ang = (i * 1.618 + j * 2.399) % (math.pi * 2)
								nx, nz = math.cos(ang), math.sin(ang)
							else
								nx, nz = dx / dist, dz / dist
							end
							local overlap = (desiredDist - dist) / math.max(desiredDist, 0.5)
							local push = math.min(overlap * 4.8, 3.2)
							-- Heavier/bigger monsters yield slightly less than smaller ones
							local totalR = math.max(prA.Radius + prB.Radius, 0.5)
							local weightA = prB.Radius / totalR
							local weightB = prA.Radius / totalR
							prA.SepLocalX += nx * push * weightA * 1.4
							prA.SepLocalZ += nz * push * weightA * 1.4
							prB.SepLocalX -= nx * push * weightB * 1.4
							prB.SepLocalZ -= nz * push * weightB * 1.4
						end
					end
				end

				-- Cap total separation vector so crowded plots never jitter
				local sepMag = math.sqrt(prA.SepLocalX * prA.SepLocalX + prA.SepLocalZ * prA.SepLocalZ)
				if sepMag > 3.6 then
					local scale = 3.6 / sepMag
					prA.SepLocalX *= scale
					prA.SepLocalZ *= scale
				end

				-- Gentle flee if player sprints right up next to a plot monster
				if playerWorldPos and playerSpeed > 4.0 and (now - prA.LastProximityPanicAt) > 4.5 then
					local dPlayer = (a.CurrentPos - playerWorldPos).Magnitude
					if dPlayer < (prA.Radius + 4.4) then
						prA.LastProximityPanicAt = now
						MonsterAnimatorController:TriggerPanic(a.Model, 1.9, playerWorldPos)
					end
				end
			end
		end
	end
end

-- =============================================================================
-- SPRING + JOINT SOLVERS
-- =============================================================================

local function stepSpring(
	val: number,
	vel: number,
	target: number,
	stiffness: number,
	damping: number,
	dt: number
): (number, number)
	local force = stiffness * (target - val) - damping * vel
	local newVel = vel + force * dt
	local newVal = val + newVel * dt
	return newVal, newVel
end

local function setMotorOffset(slot: MotorSlot, offsetCF: CFrame, popScale: number)
	-- Sculpted rigs need seam-safe amplitudes while still reading clearly at hunting distances.
	if slot.Sculpted then
		local name = slot.Motor.Part1 and slot.Motor.Part1.Name or ""
		if name:sub(1, 3) ~= "Leg" then
			local weight = if name:sub(1, 3) == "Arm"
				then 0.82
				elseif name:sub(1, 4) == "Wing" then 0.75
				elseif name == "Head" or name == "HeadUpper" then 0.72
				elseif name:sub(1, 4) == "Tail" then 0.68
				else 0.50
			offsetCF = offsetCF:Lerp(CFrame.identity, 1 - weight)
		end
	end
	if popScale < 0.999 then
		local basePos = slot.BaseC0.Position * popScale
		local baseRot = slot.BaseC0 - slot.BaseC0.Position
		slot.Motor.C0 = CFrame.new(basePos) * baseRot * offsetCF
	else
		slot.Motor.C0 = slot.BaseC0 * offsetCF
	end
end

local function tailWave(idle: number, stride: number, blend: number, lag: number): number
	if blend <= 0 then
		return math.sin(idle - lag)
	elseif blend >= 1 then
		return math.sin(stride - lag)
	end
	return math.sin(idle - lag) * (1 - blend) + math.sin(stride - lag) * blend
end

local function stepSingleActor(
	actor: AnimActor,
	dt: number,
	now: number,
	nowServer: number,
	camPos: Vector3,
	camera: Camera?,
	playerWorldPos: Vector3?,
	inHuntSelecting: boolean
): boolean
	local model = actor.Model
	if not model.Parent then
		MonsterSmokeAura.untrack(model)
		return false
	end

	local handles = actor.Handles
	local profile = handles.Profile

	-- 1. Evaluate desired velocity & steering target (Hunt deterministic path OR Plot unified roam)
	local desiredVel = Vector3.zero
	local useDirectVelocity = false

	if actor.Source == "Hunt" then
		local marker = actor.SpawnMarker
		local record = actor.SpawnRecord
		if not marker or not marker.Parent or not record then
			if actor.PoolKey then
				returnModelToPool(actor.PoolKey, model, handles, actor.BaseTransparencies)
			else
				MonsterSmokeAura.untrack(model)
				model:Destroy()
			end
			return false
		end

		-- In Fast Mode, resample offscreen distant server paths at 8 Hz and resume every frame on approach.
		-- In Normal Mode, animate smoothly at all distances.
		if
			fastMode
			and actor.PopProgress >= 1
			and not actor.Exiting
			and (actor.CurrentPos - camPos).Magnitude > 90
			and not inHuntSelecting
			and record.ReservedByUserId == 0
			and model:GetAttribute("DuelFrame") == nil
		then
			local visible = camera and select(2, camera:WorldToViewportPoint(actor.CurrentPos))
			local interval = if visible then 0 else 1 / 8
			if not visible and now < (actor.NextFarUpdate or 0) then
				lastFarCount += 1
				return true
			end
			actor.NextFarUpdate = now + interval
			dt = math.max(dt, interval)
		end
		local startTimeAttr = marker:GetAttribute("StartTime")
		if type(startTimeAttr) == "number" then
			record.StartTime = startTimeAttr
		end
		local frozenAttr = marker:GetAttribute("FrozenAtTime")
		record.FrozenAtTime = if type(frozenAttr) == "number" and frozenAttr > 0 then frozenAttr else nil
		local reservedAttr = tonumber(marker:GetAttribute("ReservedByUserId")) or 0
		if record.ReservedByUserId ~= reservedAttr then
			record.ReservedByUserId = reservedAttr
			model:SetAttribute("ReservedByUserId", reservedAttr)
		end

		local consumed = marker:GetAttribute("Consumed") == true
		local pose = MonsterPath.Evaluate(record, nowServer)

		-- Trigger doorway entry dust as monster steps out of the dark archway into the arena
		if actor.LastStage == "Entering" and pose.Stage == "Crossing" then
			local biome = BiomesConfig.Get(record.BiomeId)
			local doorIn = biome and biome.Doors[record.DoorIn]
			if doorIn then
				emitDustAt(doorIn.WorldPosition + Vector3.new(0, 0.5, 0), handles.BaseScale, 11)
			end
		end
		actor.LastStage = pose.Stage

		if (pose.Stage == "Exiting" or pose.Finished or consumed) and not actor.Exiting then
			actor.Exiting = true
			actor.ExitProgress = 0
			if not actor.DoorExitDustFired then
				actor.DoorExitDustFired = true
				local biome = BiomesConfig.Get(record.BiomeId)
				local doorOut = biome and biome.Doors[record.DoorOut]
				local dustPt = if doorOut
					then (doorOut.WorldPosition + Vector3.new(0, 0.5, 0))
					else (actor.CurrentPos - Vector3.new(0, handles.HipHeight * 0.85, 0))
				emitDustAt(dustPt, handles.BaseScale, 9)
			end
		end

		-- Client-side proximity flee reaction when hunter's platform swoops close (keeps deterministic sync!)
		if inHuntSelecting and playerWorldPos and pose.Stage == "Crossing" and not actor.Exiting then
			local flatDist =
				Vector3.new(actor.CurrentPos.X - playerWorldPos.X, 0, actor.CurrentPos.Z - playerWorldPos.Z).Magnitude
			local totalDist = (actor.CurrentPos - playerWorldPos).Magnitude
			if flatDist < 22 and totalDist < 34 then
				if now >= actor.LocalPanicUntil then
					emitDustAt(
						actor.CurrentPos - Vector3.new(0, handles.HipHeight * 0.82, 0),
						handles.BaseScale * 0.7,
						5
					)
				end
				actor.LocalPanicUntil = math.max(actor.LocalPanicUntil, now + 0.9)
			end
		end

		actor.TargetPos = pose.Position
		actor.TargetYaw = pose.Yaw
		actor.DesiredSpeed = pose.Speed
		actor.IsPaused = pose.Speed < 0.1
		actor.IsPanicked = now < actor.LocalPanicUntil
	elseif actor.PlotRoam then
		-- UNIFIED PLOT ROAMING KINEMATICS (real MaxAccel/MaxDecel, braking, pauses, separation!)
		local pr = actor.PlotRoam
		useDirectVelocity = true
		actor.IsPanicked = now < actor.LocalPanicUntil
		pr.RoamTimer -= dt

		if actor.IsPanicked then
			pr.RoamState = "Walking"
		end

		local localDesVx = pr.SepLocalX
		local localDesVz = pr.SepLocalZ

		if pr.RoamState == "Walking" then
			local toX = pr.GoalLocalX - pr.LocalX
			local toZ = pr.GoalLocalZ - pr.LocalZ
			local dist = math.sqrt(toX * toX + toZ * toZ)

			if (dist <= 1.05 and not actor.IsPanicked) or pr.RoamTimer <= 0 then
				pr.RoamState = "Idle"
				pr.RoamTimer = rng:NextNumber(1.7, 4.4)
				actor.IsPaused = true
			else
				local maxSpd = pr.WalkSpeed * (if actor.IsPanicked then 1.62 else 1.0)
				-- Smooth arrival braking over the final 4.0 studs so accel/decel pitch reads naturally!
				local arrivalFactor = math.clamp(dist / 4.0, 0.25, 1.0)
				local spd = if actor.IsPanicked then maxSpd else maxSpd * arrivalFactor
				if dist > 0.05 then
					localDesVx += (toX / dist) * spd
					localDesVz += (toZ / dist) * spd
				end
				actor.IsPaused = false
			end
		else
			-- If a neighbor nudges us while idle, step calmly away instead of sliding stiffly in place!
			local sepMag = math.sqrt(pr.SepLocalX * pr.SepLocalX + pr.SepLocalZ * pr.SepLocalZ)
			if sepMag > 0.85 then
				pr.GoalLocalX, pr.GoalLocalZ = pickPlotGoal(pr, pr.LocalX, pr.LocalZ)
				pr.RoamState = "Walking"
				pr.RoamTimer = rng:NextNumber(2.4, 5.0)
				actor.IsPaused = false
			else
				-- Damp micro-jitter while resting calmly
				localDesVx = 0
				localDesVz = 0
				actor.IsPaused = true
				if pr.RoamTimer <= 0 then
					pr.GoalLocalX, pr.GoalLocalZ = pickPlotGoal(pr, pr.LocalX, pr.LocalZ)
					pr.RoamState = "Walking"
					pr.RoamTimer = rng:NextNumber(3.2, 6.8)
					actor.IsPaused = false
				end
			end
		end

		local worldDesDir = pr.OriginCF:VectorToWorldSpace(Vector3.new(localDesVx, 0, localDesVz))
		desiredVel = Vector3.new(worldDesDir.X, 0, worldDesDir.Z)
		actor.DesiredSpeed = desiredVel.Magnitude
	end

	-- 2. Spawn Pop-In & Exit Fade Lifecycles (scales parts & joints directly, keeping BillboardGuis untouched!)
	local popScale = 1.0
	if actor.Exiting then
		actor.ExitProgress = math.min(1, actor.ExitProgress + dt / 0.34)
		local p = actor.ExitProgress
		popScale = math.max(0.04, 1 - p * p)
		actor.PopSizeDirty = true
		applyPopRigScale(handles, popScale)
		local fadeAlpha = math.clamp(p * 1.15, 0, 1)
		for part, baseTr in pairs(actor.BaseTransparencies) do
			if part.Parent and part ~= handles.RootPart then
				part.Transparency = baseTr + (1 - baseTr) * fadeAlpha
			end
		end
		if actor.ExitProgress >= 1 and not actor.ExitDone then
			actor.ExitDone = true
			if actor.OnExitFinished then
				actor.OnExitFinished()
			end
			return true
		end
	elseif actor.PopProgress < 1 then
		actor.PopProgress = math.min(1, actor.PopProgress + dt / 0.36)
		popScale = math.max(0.04, easeOutBack(actor.PopProgress))
		actor.PopSizeDirty = true
		applyPopRigScale(handles, popScale)
	elseif actor.PopSizeDirty then
		actor.PopSizeDirty = false
		restorePopRigScale(handles)
	end

	-- 3. Smooth Horizontal Accel/Decel & Turn-Rate Limited Yaw
	local panicMult = if actor.IsPanicked then 1.5 else 1.0
	local previousPosition = actor.CurrentPos
	local maxTurn = profile.TurnRate * (if actor.IsPanicked then 1.55 else 1.0) * dt
	if useDirectVelocity and actor.PlotRoam then
		local pr = actor.PlotRoam
		-- Turn toward the route before accelerating, even from a standstill.
		if desiredVel.Magnitude > 0.05 then
			local heading = math.atan2(-desiredVel.X, -desiredVel.Z)
			local turn = shortestAngleDiff(actor.CurrentYaw, heading)
			actor.CurrentYaw += math.clamp(turn, -maxTurn, maxTurn)
			desiredVel *= math.max(0, math.cos(heading - actor.CurrentYaw))
		end
		local velDelta = desiredVel - actor.Velocity
		local accelerating = desiredVel.Magnitude >= actor.Velocity.Magnitude
		local maxDv = (if accelerating then profile.MaxAccel else profile.MaxDecel) * panicMult * dt
		if velDelta.Magnitude > maxDv and maxDv > 0 then
			actor.Velocity += velDelta.Unit * maxDv
		else
			actor.Velocity = desiredVel
		end

		-- Integrate in plot-local space and clamp cleanly inside fenced pasture bounds
		local localVel = pr.OriginCF:VectorToObjectSpace(actor.Velocity)
		local oldX, oldZ = pr.LocalX, pr.LocalZ
		local nextX = oldX + localVel.X * dt
		local nextZ = oldZ + localVel.Z * dt

		local minX = math.min(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
		local maxX = math.max(pr.MinX + pr.Radius, pr.MaxX - pr.Radius)
		local minZ = math.min(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)
		local maxZ = math.max(pr.MinZ + pr.Radius, pr.MaxZ - pr.Radius)
		local clampedX = math.clamp(nextX, minX, maxX)
		local clampedZ = math.clamp(nextZ, minZ, maxZ)
		if not actor.Exiting and plotStepBlocked(pr, clampedX, clampedZ) then
			-- Slide along a free axis; if boxed in, pause briefly and reroute.
			if not plotStepBlocked(pr, clampedX, oldZ) and math.abs(clampedX - oldX) > 0.001 then
				clampedZ = oldZ
			elseif not plotStepBlocked(pr, oldX, clampedZ) and math.abs(clampedZ - oldZ) > 0.001 then
				clampedX = oldX
			else
				clampedX, clampedZ = oldX, oldZ
				pr.RoamState = "Idle"
				pr.RoamTimer = rng:NextNumber(0.35, 1.1)
			end
		end
		pr.LocalX, pr.LocalZ = clampedX, clampedZ
		if clampedX ~= nextX or clampedZ ~= nextZ then
			local blockedX = clampedX ~= nextX
			local blockedZ = clampedZ ~= nextZ
			-- Zero out velocity into the fence so the monster never runs/hops in place against a border
			local clippedLocalVel =
				Vector3.new(if blockedX then 0 else localVel.X, 0, if blockedZ then 0 else localVel.Z)
			local clippedWorldVel = pr.OriginCF:VectorToWorldSpace(clippedLocalVel)
			actor.Velocity = Vector3.new(clippedWorldVel.X, 0, clippedWorldVel.Z)
			-- Gently pick a fresh interior target if we bumped the fence
			if pr.RoamState == "Walking" then
				pr.GoalLocalX, pr.GoalLocalZ = pickPlotGoal(pr, pr.LocalX, pr.LocalZ)
			end
		end

		local worldGroundCF = pr.OriginCF * CFrame.new(pr.LocalX, pr.FloorY + pr.HalfHeight, pr.LocalZ)
		actor.CurrentPos = worldGroundCF.Position
		actor.TargetPos = actor.CurrentPos
	else
		-- Hunt deterministic tracking with smooth accel/decel & tight server sync
		local toTarget = Vector3.new(actor.TargetPos.X - actor.CurrentPos.X, 0, actor.TargetPos.Z - actor.CurrentPos.Z)
		local distToTarget = toTarget.Magnitude
		if distToTarget > 28 or (fastMode and (actor.CurrentPos - camPos).Magnitude > 90) then
			actor.CurrentPos = actor.TargetPos
			actor.CurrentYaw = actor.TargetYaw
			-- Preserve forward velocity along TargetYaw so gait phase & moveBlend stay alive after snap
			if actor.DesiredSpeed > 0.1 then
				actor.Velocity = Vector3.new(
					-math.sin(actor.TargetYaw) * actor.DesiredSpeed,
					0,
					-math.cos(actor.TargetYaw) * actor.DesiredSpeed
				)
			else
				actor.Velocity = Vector3.zero
			end
		else
			local trackVel = Vector3.zero
			if distToTarget > 0.04 then
				local speedCap = if actor.DesiredSpeed > 0.1
					then math.max(actor.DesiredSpeed, distToTarget * 5.5)
					else math.min(distToTarget * 6.0, 22)
				trackVel = toTarget.Unit * math.min(distToTarget * 7.5, speedCap * 1.15)
			end
			local velDelta = trackVel - actor.Velocity
			local maxDv = (
				if trackVel.Magnitude >= actor.Velocity.Magnitude then profile.MaxAccel else profile.MaxDecel
			)
				* 1.35
				* dt
			if velDelta.Magnitude > maxDv and maxDv > 0 then
				actor.Velocity += velDelta.Unit * maxDv
			else
				actor.Velocity = trackVel
			end
			actor.CurrentPos = Vector3.new(
				actor.CurrentPos.X + actor.Velocity.X * dt,
				actor.TargetPos.Y,
				actor.CurrentPos.Z + actor.Velocity.Z * dt
			)
		end
	end

	local flatSpeed = Vector3.new(actor.Velocity.X, 0, actor.Velocity.Z).Magnitude
	local desiredYaw = actor.CurrentYaw
	if flatSpeed > 0.45 then
		desiredYaw = math.atan2(-actor.Velocity.X, -actor.Velocity.Z)
	elseif actor.Source == "Hunt" then
		desiredYaw = actor.TargetYaw
	end
	local yawDiff = shortestAngleDiff(actor.CurrentYaw, desiredYaw)
	if not actor.PlotRoam then
		actor.CurrentYaw += math.clamp(yawDiff, -maxTurn, maxTurn)
	end

	local rawAngVel = if dt > 0.0005 then shortestAngleDiff(actor.PrevYaw, actor.CurrentYaw) / dt else 0
	actor.PrevYaw = actor.CurrentYaw
	actor.SmoothedAngVel += (rawAngVel - actor.SmoothedAngVel) * math.min(1, dt * 11)

	local rawAccel = if dt > 0.0005 then (flatSpeed - actor.LastSpeed) / dt else 0
	actor.LastSpeed = flatSpeed
	actor.SmoothedAccel += (rawAccel - actor.SmoothedAccel) * math.min(1, dt * 9)

	-- Advance even outside the camera. Ignore large server position corrections.
	local delta = actor.CurrentPos - previousPosition
	local distance = math.min(Vector3.new(delta.X, 0, delta.Z).Magnitude, flatSpeed * dt)
	local tierScale = math.max(0.62, handles.SizeScale)
	local effStride = math.max(1.15, profile.Stride * tierScale)
	actor.GaitPhase += distance * (math.pi * 2 / effStride)
	local moveBlend = math.clamp(flatSpeed / 2.6, 0, 1)
	moveBlend = moveBlend * moveBlend * (3 - 2 * moveBlend)

	-- Animate visible rigs across all biomes.
	local camDist = (actor.CurrentPos - camPos).Magnitude
	local onScreen = true
	if camera and camDist > NEAR_ALWAYS_DIST then
		local _, vis = camera:WorldToViewportPoint(actor.CurrentPos)
		onScreen = vis
	end
	local floating = profile.Gait == "Hover" or profile.Gait == "Swim"
	local clock = now + actor.Seed
	local performance = Motion.Performances[handles.Species] or Motion.Performances.red_fox
	local tide = clock * performance.Beat * (if profile.Gait == "Hover" then 0.46 else 0.33)
	local altitude = if floating
		then (0.65 + profile.Bob * math.sin(tide) + 0.18 * moveBlend) * tierScale * popScale
		else 0
	local duelFrame = model:GetAttribute("DuelFrame")
	local shouldAnimate = duelFrame ~= nil or onScreen or (actor.PopProgress < 1) or actor.Exiting
	actor.Recoil = math.max(0, actor.Recoil - dt * 3.4)

	if not shouldAnimate then
		lastFarCount += 1
		handles.RootPart.CFrame = CFrame.new(actor.CurrentPos + Vector3.yAxis * altitude)
			* CFrame.Angles(0, actor.CurrentYaw, 0)
		if not actor.PoseCulled then
			actor.PoseCulled = true
			MonsterRig.ResetPose(handles)
		end
		if actor.SquashDirty then
			actor.SquashDirty = false
			for _, sp in handles.SquashParts do
				if sp.Part.Parent then
					sp.Part.Size = sp.BaseSize
				end
			end
		end
		return true
	end
	actor.PoseCulled = false

	lastNearCount += 1

	local phase = actor.GaitPhase
	local pitch, yaw, tilt, gesture = Motion.gesture(performance, clock, if actor.IsPanicked then 1 else moveBlend)
	local recoil = math.sin(math.pi * actor.Recoil) * actor.Recoil
	local action = performance.Action
	local display = if action == "Display" then gesture else 0
	local slide = 0
	local hopHeight = 0
	local squashY = 1.0
	local waddleRoll = 0
	local hopCyclePitch = 0
	local torsoYawSway = 0

	if profile.Gait == "Hop" then
		-- 4-stage expressive bunny/chick hop cycle: Crouch(0..0.14) -> Leap(0.14..0.82) -> Land(0.82..1.0)
		local cycle = (phase % (math.pi * 2)) / (math.pi * 2)
		if cycle < 0.14 then
			local prepT = cycle / 0.14
			squashY = 1 - profile.SquashAmount * 0.78 * math.sin(prepT * math.pi) * moveBlend
			hopCyclePitch = (-0.10 * math.sin(prepT * math.pi) + 0.32 * prepT ^ 3) * moveBlend
		elseif cycle < 0.82 then
			local airT = (cycle - 0.14) / 0.68
			local arc = math.sin(airT * math.pi)
			hopHeight = arc * profile.Bob * math.max(0.7, tierScale) * 2.35 * moveBlend
			squashY = 1 + profile.SquashAmount * 0.85 * arc * moveBlend
			-- Pitch nose UP during ascent (airT < 0.5), level at apex, nose DOWN during descent (airT > 0.5)
			hopCyclePitch = math.cos(airT * math.pi) * 0.32 * moveBlend
			-- Tiny takeoff dust puff when launching fast or panicked
			if actor.PrevHopCycle < 0.14 and moveBlend > 0.65 and camDist < 65 then
				emitDustAt(
					actor.CurrentPos - Vector3.new(0, handles.HipHeight * 0.85, 0),
					handles.BaseScale * 0.42,
					if actor.IsPanicked then 5 else 3
				)
			end
		else
			local landT = (cycle - 0.82) / 0.18
			squashY = 1 - profile.SquashAmount * 1.05 * math.sin(landT * math.pi) * moveBlend
			hopCyclePitch = -0.32 * (1 - landT ^ 2 * (3 - 2 * landT)) * moveBlend
		end
		actor.PrevHopCycle = cycle
	elseif profile.Gait == "Tread" then
		-- Heavy mechanical/juggernaut footfall: double-step impact dip + forward momentum surge
		local stomp = math.abs(math.sin(phase))
		hopCyclePitch = (-0.06 - 0.045 * math.cos(phase * 2)) * moveBlend
		hopHeight = profile.Bob * tierScale * moveBlend * stomp * stomp * 1.4
		waddleRoll = math.sin(phase) * 0.055 * moveBlend
		squashY = 1 - (1 - stomp) * 0.06 * moveBlend
	elseif profile.Gait == "Glide" then
		hopCyclePitch = (-0.065 + 0.03 * math.sin(clock * 2.2)) * moveBlend
		waddleRoll = (profile.Bob * 0.14 + 0.06) * math.sin(phase * 2) * moveBlend
		slide = 0.08 * tierScale * math.sin(phase) * moveBlend
	elseif profile.Gait == "Crawl" then
		local step = math.sin(phase) * moveBlend
		slide = 0.085 * tierScale * step
		torsoYawSway = 0.11 * step
		waddleRoll = 0.058 * step
		hopHeight = profile.Bob * tierScale * step * step * 1.25
	elseif profile.Gait == "Slither" then
		slide = math.sin(phase) * profile.Bob * 1.25 * moveBlend * tierScale
		torsoYawSway = math.cos(phase) * 0.34 * moveBlend
		waddleRoll = 0.055 * math.sin(phase + 0.5) * moveBlend + 0.03 * math.sin(clock * 3)
	elseif profile.Gait == "Hover" then
		-- Lissajous hover drift + aerodynamic forward pitch when moving
		hopHeight = altitude
		hopCyclePitch = -0.20 * moveBlend + 0.065 * math.cos(tide)
		slide = (0.14 * math.sin(tide * 0.5) + 0.05 * math.sin(tide * 1.5)) * tierScale
		waddleRoll = 0.065 * math.cos(tide * 0.5)
		torsoYawSway = 0.055 * math.sin(tide * 0.5)
	elseif profile.Gait == "Swim" then
		-- Hydrodynamic undulation: nose pitches with vertical wave, body rolls & yaws smoothly
		hopHeight = altitude
		slide = profile.Bob * 1.2 * tierScale * math.sin(tide - 0.8)
		hopCyclePitch = -0.10 * moveBlend + 0.11 * math.cos(tide)
		torsoYawSway = 0.13 * math.sin(tide)
		waddleRoll = 0.11 * math.cos(tide * 0.5)
	elseif profile.Gait == "Waddle" then
		hopHeight = math.abs(math.sin(phase)) * profile.Bob * math.max(0.68, tierScale) * 0.65 * moveBlend
		waddleRoll = math.sin(phase) * (profile.Bob * 1.22) * moveBlend
		torsoYawSway = math.cos(phase) * 0.11 * moveBlend
		squashY = 1 + math.sin(phase * 2) * 0.075 * moveBlend
	elseif profile.Gait == "Quadruped" then
		-- Diagonal pairs touch down at cos(phase) = 0. Absorb weight
		-- just after contact, then rise smoothly through the next swing.
		local load = math.cos(phase * 2 - 0.38)
		hopHeight = (0.5 + 0.5 * load) * profile.Bob * 1.18 * tierScale * moveBlend
		hopCyclePitch = math.sin(phase * 2 - 0.38) * 0.052 * moveBlend
		waddleRoll = math.sin(phase) * 0.072 * moveBlend
		torsoYawSway = math.sin(phase) * 0.068 * moveBlend
		squashY = 1 + load * (profile.SquashAmount * 0.72) * moveBlend
	else
		-- Biped / Hexapod vertical stride bob + weighty shoulder counter-sway
		local strideWave = math.cos(phase)
		hopHeight = strideWave * strideWave * profile.Bob * 1.15 * tierScale * 0.65 * moveBlend
		hopCyclePitch = -0.05 * moveBlend + math.sin(phase * 2) * 0.032 * moveBlend
		waddleRoll = math.sin(phase) * (if profile.Gait == "Biped" then 0.068 else 0.055) * moveBlend
		torsoYawSway = math.sin(phase) * 0.085 * moveBlend
		squashY = 1 + math.sin(phase * 2) * (profile.SquashAmount * 0.78) * moveBlend
	end

	actor.VertVel = if dt > 0.0005 then (hopHeight - actor.PrevHopHeight) / dt else 0
	actor.PrevHopHeight = hopHeight

	-- Place RootPart cleanly at smoothed XY + ground + hop height
	local rootPos = Vector3.new(actor.CurrentPos.X, actor.CurrentPos.Y + hopHeight, actor.CurrentPos.Z)
	handles.RootPart.CFrame = duelFrame or CFrame.new(rootPos) * CFrame.Angles(0, actor.CurrentYaw, 0)

	-- 6. Idle Behaviors (Breathing, Head Look-Around, Ear Twitch, Sniff/Graze Pauses)
	local breathe = math.sin(now * (2.25 + 0.32 * math.sin(actor.Seed)) + actor.Seed)
	local isIdle = flatSpeed < 0.75 and not actor.IsPanicked
	if isIdle and popScale > 0.98 then
		squashY *= (1 + breathe * 0.022)
	end

	if actor.IsPanicked then
		actor.GrazeUntil = 0
		-- Rapid panicked head darts glancing left, right & back!
		actor.IdleLookYaw = math.sin(now * 10.5 + actor.Seed) * 0.48
		actor.IdleLookPitch = 0.14 + math.sin(now * 24.0) * 0.08
	elseif isIdle then
		if now >= actor.NextLookAt then
			actor.NextLookAt = now + rng:NextNumber(1.3, 3.2)
			actor.IdleLookYaw = rng:NextNumber(-0.52, 0.52)
			actor.IdleLookPitch = rng:NextNumber(-0.16, 0.20)
		end
		if now >= actor.NextGrazeAt then
			actor.GrazeUntil = now + rng:NextNumber(1.4, 2.6)
			actor.NextGrazeAt = actor.GrazeUntil + rng:NextNumber(3.6, 8.2)
		end
		if now >= actor.NextTwitchAt then
			actor.NextTwitchAt = now + rng:NextNumber(1.6, 4.6)
			actor.TwitchImpulse = rng:NextNumber(0.34, 0.64) * (if rng:NextNumber() > 0.5 then 1 else -1)
		end
	else
		-- While trotting/hopping calmly, anticipate into the turn
		actor.IdleLookYaw = math.clamp(actor.SmoothedAngVel * 0.11, -0.36, 0.36)
		actor.IdleLookPitch = 0.04
	end

	local lookRate = if actor.IsPanicked then 20 else 6.5
	local lookAlpha = 1 - math.exp(-dt * lookRate)
	local targetLookPitch = actor.IdleLookPitch
	local targetLookYaw = actor.IdleLookYaw
	local isGrazing = isIdle and now < actor.GrazeUntil and (action == "Browse" or action == "Root")
	-- Let the head lead the chest down, then lift promptly on a startle.
	local grazeRate = if actor.IsPanicked then 20 elseif isGrazing then 5 else 9
	actor.GrazeBlend += ((if isGrazing then 1 else 0) - actor.GrazeBlend) * (1 - math.exp(-dt * grazeRate))
	pitch *= 1 - actor.GrazeBlend * 0.76
	if isGrazing then
		-- Sniff / graze nose down toward grass with fast little sniff bobs
		targetLookPitch = -0.42 + math.sin(now * 17.5) * 0.08
		targetLookYaw *= 0.35
	end
	actor.CurrLookYaw += (targetLookYaw - actor.CurrLookYaw) * lookAlpha
	actor.CurrLookPitch += (targetLookPitch - actor.CurrLookPitch) * lookAlpha

	-- 7. RootHip Body Lean into Turns + Accel/Decel Pitch + Torso Sway + Graze Lean + Panic Sprint Lean
	local turnBankMult = if floating then 1.45 else 1.0
	local leanRoll = math.clamp(-actor.SmoothedAngVel * profile.LeanAmount * turnBankMult * moveBlend, -0.24, 0.24)
		+ waddleRoll
	local panicPitch = if actor.IsPanicked then -0.14 * moveBlend else 0
	local accelPitch = math.clamp(actor.SmoothedAccel * profile.PitchAmount * 0.048, -0.28, 0.28) + panicPitch
	local grazeBodyPitch = -0.14 * actor.GrazeBlend
	local breathePitch = if isIdle then breathe * 0.036 else 0
	local gestureLift = display * 0.14 * tierScale

	if handles.RootHip then
		local squashLiftY = (squashY - 1) * handles.Body.Size.Y * 0.30
		handles.RootHip.C0 = handles.RootHipBaseC0
			* CFrame.new(slide, squashLiftY + gestureLift + recoil * 0.23 * tierScale, recoil * 0.32 * tierScale)
			* CFrame.Angles(0.24 * recoil + pitch * 0.22, yaw * 0.14, tilt * 0.22)
			* CFrame.Angles(accelPitch + hopCyclePitch + grazeBodyPitch + breathePitch, torsoYawSway, leanRoll)
	end

	-- Apply volume-preserving Squash & Stretch on Body ONLY when not mid-pop-in/exit scale
	if popScale >= 0.999 and math.abs(squashY - 1) > 0.004 then
		actor.SquashDirty = true
		local xz = 1 / math.sqrt(math.clamp(squashY, 0.70, 1.38))
		for _, sp in handles.SquashParts do
			if sp.Part.Parent then
				sp.Part.Size = Vector3.new(sp.BaseSize.X * xz, sp.BaseSize.Y * squashY, sp.BaseSize.Z * xz)
			end
		end
	elseif actor.SquashDirty then
		actor.SquashDirty = false
		for _, sp in handles.SquashParts do
			if sp.Part.Parent then
				sp.Part.Size = sp.BaseSize
			end
		end
	end

	-- 8. Damped Secondary Springs (Tail chains, Ears, Antennae, Trunks)
	local tailWagAmp = if actor.IsPanicked then 0.58 else 0.20 + 0.22 * moveBlend
	local idleTailPhase = now * 3.4 + actor.Seed
	local tailTargetYaw = tailWave(
		if actor.IsPanicked then now * 13.5 + actor.Seed else idleTailPhase,
		phase,
		moveBlend,
		0
	) * tailWagAmp - math.clamp(actor.SmoothedAngVel * 0.15, -0.52, 0.52)
	local tailTargetPitch = math.clamp(-actor.VertVel * 0.055 - flatSpeed * 0.018, -0.46, 0.46)
	if profile.TailType == "Stinger" then
		tailTargetPitch += math.sin(now * 3.0 + actor.Seed) * 0.10
	end

	actor.TailYaw, actor.TailYawVel =
		stepSpring(actor.TailYaw, actor.TailYawVel, tailTargetYaw, profile.SpringStiffness, profile.SpringDamping, dt)
	actor.TailPitch, actor.TailPitchVel = stepSpring(
		actor.TailPitch,
		actor.TailPitchVel,
		tailTargetPitch,
		profile.SpringStiffness * 0.9,
		profile.SpringDamping,
		dt
	)

	local earTargetPitch = math.clamp(-actor.VertVel * 0.075 - actor.SmoothedAccel * 0.022, -0.62, 0.62)
	if actor.IsPanicked then
		earTargetPitch -= 0.46
	elseif isGrazing then
		earTargetPitch += 0.16
	end
	local earTargetRoll = actor.TwitchImpulse + math.clamp(actor.SmoothedAngVel * 0.08, -0.32, 0.32)
	actor.TwitchImpulse *= math.exp(-dt * 11)

	actor.EarPitch, actor.EarPitchVel = stepSpring(
		actor.EarPitch,
		actor.EarPitchVel,
		earTargetPitch,
		profile.SpringStiffness,
		profile.SpringDamping,
		dt
	)
	actor.EarRoll, actor.EarRollVel = stepSpring(
		actor.EarRoll,
		actor.EarRollVel,
		earTargetRoll,
		profile.SpringStiffness * 1.15,
		profile.SpringDamping * 0.85,
		dt
	)

	if #handles.Trunks > 0 then
		local trunkTarget = math.sin(now * 2.2 + actor.Seed) * 0.18 + math.sin(phase) * 0.14 * moveBlend
		actor.TrunkPitch, actor.TrunkPitchVel =
			stepSpring(actor.TrunkPitch, actor.TrunkPitchVel, trunkTarget, 26, 4.2, dt)
	end

	-- 9. Articulate All Limb Motor6Ds
	-- Only stagger distant touch limb updates in Fast Mode; Normal Mode stays full rate at all distances.
	if
		fastMode
		and TOUCH
		and camDist > 50
		and duelFrame == nil
		and actor.PopProgress >= 1
		and not actor.Exiting
		and not actor.IsPanicked
		and actor.Recoil <= 0
	then
		local tickIndex = math.floor(clock * (if camDist > 76 then 18 else 30))
		if tickIndex == actor.LastPoseTick then
			return true
		end
		actor.LastPoseTick = tickIndex
	end
	for _, slot in handles.Details do
		local part = slot.Motor.Part1
		if part then
			local cf =
				Motion.detail(part.Name, slot.SideX, clock, phase, moveBlend, gesture, handles.BaseScale * popScale)
			if part.Name == "Neck" and profile.Gait == "Slither" then
				cf = CFrame.Angles(
					0.07 * math.sin(clock * 4),
					0.23 * math.sin(phase - 0.7) * moveBlend,
					0.17 * math.sin(clock * 3 + phase)
				)
			end
			setMotorOffset(slot, cf, popScale)
		end
	end
	-- Wind back before a counter, then drive the jaw forward.
	local counter = actor.Model:GetAttribute("DuelCounter") or 0
	-- Head & Jaw
	if handles.Head then
		local strideNod = if floating
			then -hopCyclePitch * 0.55
			else -math.abs(math.sin(phase)) * performance.Nod * moveBlend + breathe * 0.03
		setMotorOffset(
			handles.Head,
			CFrame.Angles(
				actor.CurrLookPitch + strideNod + pitch + recoil * 0.45 - counter * 0.46,
				actor.CurrLookYaw + yaw - torsoYawSway * 0.56,
				-leanRoll * 0.42 + tilt
			),
			popScale
		)
	end
	if handles.Jaw then
		local breathJaw = (if actor.IsPanicked then 0.26 else math.max(0, math.sin(now * 2.4 + actor.Seed)) * 0.10)
		local gape = if action == "Howl" then 0.48 elseif action == "Snap" or action == "Drum" then 0.32 else 0.08
		breathJaw += gape * gesture + 0.17 * recoil + math.abs(counter) * 0.55
		setMotorOffset(handles.Jaw, CFrame.Angles(-breathJaw, 0, 0), popScale)
	end

	-- Legs (Distance-driven, non-sliding gaits with upward foot lift!)
	for _, slot in handles.Legs do
		local legSwing = 0
		local legRoll = 0
		local footLiftY = 0

		if floating then
			legSwing = -0.18 * moveBlend + 0.05 * math.sin(tide - 0.8)
		elseif profile.Gait == "Hop" then
			-- Asymmetric bunny/chick hop: hind legs kick strongly BACK on takeoff & tuck forward on landing;
			-- front paws fold in during takeoff & reach forward to catch landing!
			local cycle = (phase % (math.pi * 2)) / (math.pi * 2)
			local isHind = slot.RowZ > 0
			if #handles.Legs <= 2 then
				-- 2-legged hopper (Chick): kick back during launch, reach down before landing
				legSwing = -math.sin(cycle * math.pi * 2) * 0.68 * moveBlend
				footLiftY = math.max(0, math.sin(cycle * math.pi)) * 0.12 * handles.BaseScale * moveBlend
			elseif isHind then
				if cycle < 0.14 then
					legSwing = 0.36 * (cycle / 0.14) ^ 2 * moveBlend
				elseif cycle < 0.56 then
					local t = (cycle - 0.14) / 0.42
					legSwing = (0.36 - 1.18 * math.sin(t * math.pi * 0.5)) * moveBlend
				elseif cycle < 0.86 then
					local t = (cycle - 0.56) / 0.30
					legSwing = (-0.82 + 1.24 * t) * moveBlend
				else
					local t = (cycle - 0.86) / 0.14
					legSwing = (0.42 * (1 - t)) * moveBlend
				end
			else
				-- Front paws fold cleanly on ascent, reach forward on descent
				if cycle < 0.45 then
					local t = cycle / 0.45
					legSwing = -0.34 * math.sin(t * math.pi) * moveBlend
					footLiftY = 0.10 * math.sin(t * math.pi) * handles.BaseScale * moveBlend
				elseif cycle < 0.85 then
					local t = (cycle - 0.45) / 0.40
					legSwing = 0.68 * math.sin(t * math.pi * 0.85) * moveBlend
				else
					local t = (cycle - 0.85) / 0.15
					legSwing = 0.30 * (1 - t) * moveBlend
				end
			end
		elseif profile.Gait == "Hexapod" then
			-- Alternating tripod gait: Group A = (SideX < 0 and RowZ ~= 0) or (SideX > 0 and RowZ == 0)
			local inGroupA = (slot.SideX < 0 and slot.RowZ ~= 0) or (slot.SideX > 0 and slot.RowZ == 0)
			local p = if inGroupA then phase else (phase + math.pi)
			local sweep = math.sin(p) * 0.46 * moveBlend * slot.SideX
			local lift = math.max(0, math.cos(p)) * 0.36 * moveBlend
			setMotorOffset(slot, CFrame.Angles(0, sweep, slot.SideX * lift), popScale)
			continue
		elseif
			slot.Sculpted
			and (profile.Gait == "Biped" or (profile.Gait == "Quadruped" and handles.Species ~= "neon_mantis"))
		then
			-- Local -Z is forward. Sweep back during stance and tuck on recovery.
			local paired = if profile.Gait == "Biped" then slot.SideX < 0 else slot.SideX * slot.RowZ > 0
			local p = if paired then phase else phase + math.pi
			local reach = math.max(0.1, slot.BaseC1.Y + (slot.Motor.Part1 :: BasePart).Size.Y * 0.5 / popScale)
			local clearance = if actor.IsPanicked then 0.26 elseif slot.RowZ < 0 then 0.20 else 0.16
			local swing, lift = Motion.step(p, effStride, reach, moveBlend, clearance)
			local y = lift - math.min(reach * 0.14, hopHeight + reach * (1 - math.cos(swing)))
			setMotorOffset(slot, CFrame.new(0, y * popScale, 0) * CFrame.Angles(swing, 0, 0), popScale)
			continue
		elseif handles.Species == "neon_mantis" then
			local p = phase + (if slot.SideX * slot.RowZ > 0 then 0 else math.pi)
			local sweep = 0.31 * math.sin(p) * moveBlend
			local lift = 0.25 * math.max(0, math.cos(p)) * moveBlend
			setMotorOffset(slot, CFrame.Angles(0, slot.SideX * sweep, slot.SideX * lift), popScale)
			continue
		elseif profile.Gait == "Quadruped" then
			-- Expressive diagonal gait: (FL + BR) vs (FR + BL) with visible swing-phase paw lift!
			local isDiagA = (slot.SideX * slot.RowZ) > 0
			local p = if isDiagA then phase else (phase + math.pi)
			local amp = if actor.IsPanicked then 0.88 else 0.74
			legSwing = math.sin(p) * amp * moveBlend
			local swing = math.max(0, math.cos(p))
			footLiftY = swing * swing * 0.16 * handles.BaseScale * moveBlend
		else
			-- Biped / Waddle alternating legs with knee-lift arc
			local p = if slot.SideX < 0 then phase else (phase + math.pi)
			local amp = if profile.Gait == "Waddle" then 0.56 elseif actor.IsPanicked then 0.84 else 0.68
			legSwing = math.sin(p) * amp * moveBlend
			legRoll = if profile.Gait == "Waddle" then math.sin(p) * 0.14 * moveBlend else 0
			footLiftY = math.max(0, math.cos(p)) * 0.14 * handles.BaseScale * moveBlend
		end

		setMotorOffset(
			slot,
			CFrame.new(0, footLiftY * popScale, 0) * CFrame.Angles(legSwing * performance.Swing, 0, legRoll),
			popScale
		)
	end

	-- Arms / Pincers
	for _, slot in handles.Arms do
		local p = if slot.SideX < 0 then (phase + math.pi) else phase
		local armSwing = if floating
			then -0.32 * moveBlend + 0.14 * math.cos(tide - 0.65)
			else math.sin(p) * (if slot.Sculpted then -0.50 else 0.50) * moveBlend + breathe * 0.05
		local pincerYaw = if profile.Gait == "Hexapod" then math.sin(now * 3.5 + slot.SideX) * 0.12 else 0
		if action == "Drum" then
			armSwing += gesture * (0.84 + slot.SideX * 0.47 * math.sin(clock * 14))
			pincerYaw = slot.SideX * 0.46 * gesture
		elseif action == "Snap" then
			armSwing += gesture * 0.58
			pincerYaw += slot.SideX * 0.32 * gesture
		end
		local punch = if slot.SideX * counter >= 0 then math.abs(counter) else -0.24 * math.abs(counter)
		setMotorOffset(
			slot,
			CFrame.Angles(
				armSwing * performance.Swing + recoil * 0.5 + punch * 1.56,
				pincerYaw - counter * 0.36,
				-slot.SideX * punch * 0.42
			),
			popScale
		)
	end

	-- Wings & WingTips (cascading flap lag on WingTip chain links!)
	for _, slot in handles.Wings do
		local depthLag = (slot.ChainDepth - 1) * 0.65
		-- Mirror one beat across both wings and delay the outer feathers.
		local beat = clock * performance.Beat - depthLag
		local effort = if actor.IsPanicked
			then 1
			elseif floating then 0.78 + 0.18 * moveBlend
			else 0.14 + 0.66 * moveBlend + display * 0.73 + 0.27 * gesture
		-- The puppet's two wing joints form a single tethered kite.
		if handles.Species == "wind_puppeteer" then
			effort *= 0.035
		elseif handles.Species == "celestial_calamity" or handles.Species == "fallen_seraph" then
			effort *= 0.38
		end
		local twist, fold, flap = Motion.wing(beat, effort, slot.ChainDepth)
		local dir = if slot.SideX ~= 0 then slot.SideX else 1
		setMotorOffset(
			slot,
			CFrame.Angles(twist, -dir * fold, -dir * (0.12 + flap + math.abs(counter) * 0.62)),
			popScale
		)
	end

	-- Multi-Segment Tail Chains + Kitsune Fan (traveling phase wave down Tail1 -> Tail2 -> TailTip!)
	local numTails = #handles.Tails
	for i, slot in handles.Tails do
		local depth = slot.ChainDepth
		if profile.Gait == "Swim" or profile.Gait == "Slither" then
			local swim = profile.Gait == "Swim"
			local wave = math.sin(phase + clock * (if swim then 1.8 else 2.7) - depth * 0.87)
			local flick = if swim then 0 else math.sin(clock * 27) * gesture * 0.23
			setMotorOffset(
				slot,
				CFrame.Angles(if swim then wave * 0.29 else flick, if swim then wave * 0.09 else wave * 0.44, 0),
				popScale
			)
			continue
		end
		local depthScale = if depth == 1 then 1.0 elseif depth == 2 then 0.85 else 0.72
		local chainWave = if depth >= 2
			then tailWave(idleTailPhase, phase, moveBlend, (depth - 1) * 0.85) * (0.24 + (depth - 1) * 0.08)
			else 0
		local fanLag = if numTails > 3 and depth == 1 then math.sin(now * 3.8 + i * 0.55) * 0.18 else 0
		local stingerCurve = if profile.TailType == "Stinger" and depth >= 2
			then math.sin(now * 4.5 + actor.Seed - depth * 0.6) * 0.14
			else 0
		setMotorOffset(
			slot,
			CFrame.Angles(
				actor.TailPitch * depthScale + fanLag * 0.4 + stingerCurve,
				actor.TailYaw * depthScale + chainWave + fanLag + display * slot.SideX * 0.19,
				0
			),
			popScale
		)
	end

	-- Ears & Antennae (side-aware twitch + damped vertical/turn spring)
	for _, slot in handles.Ears do
		local dir = if slot.SideX ~= 0 then slot.SideX else 1
		local isTwitchingSide = (dir > 0 and actor.TwitchImpulse > 0) or (dir < 0 and actor.TwitchImpulse < 0)
		local rollOffset = actor.EarRoll * (if isTwitchingSide then 1.0 else 0.38)
		local antennaBounce = if profile.EarType == "Antenna" then math.sin(now * 6.5 + actor.Seed + dir) * 0.12 else 0
		setMotorOffset(slot, CFrame.Angles(actor.EarPitch + antennaBounce, 0, rollOffset), popScale)
	end

	-- Mammoth Trunks (gentle multi-segment curl sway)
	for _, slot in handles.Trunks do
		local depth = slot.ChainDepth
		local lag = math.sin(now * 2.4 + actor.Seed - depth * 0.55) * 0.14
		setMotorOffset(slot, CFrame.Angles(actor.TrunkPitch * 0.7 + lag + gesture * 0.56, 0, lag * 0.35), popScale)
	end

	return true
end

local function getClientActiveMonstersFolder(): Folder
	if clientActiveMonstersFolder and clientActiveMonstersFolder.Parent then
		return clientActiveMonstersFolder
	end
	local existing = Workspace:FindFirstChild("ActiveMonsters")
	if existing and existing:IsA("Folder") then
		clientActiveMonstersFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "ActiveMonsters"
	f.Parent = Workspace
	clientActiveMonstersFolder = f
	return f
end

local function trackSpawnMarker(inst: Instance)
	if not inst:IsA("Configuration") or actorsByMarker[inst] then
		return
	end
	local monsterId = inst:GetAttribute("MonsterId")
	local speciesId = inst:GetAttribute("SpeciesId")
	local biomeId = inst:GetAttribute("BiomeId")
	local doorIn = inst:GetAttribute("DoorIn")
	local doorOut = inst:GetAttribute("DoorOut")
	local startTime = inst:GetAttribute("StartTime")
	local speed = inst:GetAttribute("Speed")
	local seed = inst:GetAttribute("Seed")
	if
		typeof(monsterId) ~= "string"
		or typeof(speciesId) ~= "string"
		or typeof(biomeId) ~= "string"
		or typeof(doorIn) ~= "number"
		or typeof(doorOut) ~= "number"
		or typeof(startTime) ~= "number"
		or typeof(speed) ~= "number"
		or typeof(seed) ~= "number"
	then
		return
	end

	local hipHeight = tonumber(inst:GetAttribute("HipHeight")) or 1.4
	local reserved = tonumber(inst:GetAttribute("ReservedByUserId")) or 0
	local frozen = tonumber(inst:GetAttribute("FrozenAtTime")) or 0

	local record: Types.MonsterSpawnRecord = {
		MonsterId = monsterId,
		SpeciesId = speciesId,
		BiomeId = biomeId,
		DoorIn = doorIn,
		DoorOut = doorOut,
		StartTime = startTime,
		Speed = speed,
		Seed = seed,
		HipHeight = hipHeight,
		ReservedByUserId = reserved,
		FrozenAtTime = if frozen > 0 then frozen else nil,
	}

	local nowServer = Workspace:GetServerTimeNow()
	local pose0 = MonsterPath.Evaluate(record, nowServer)
	if pose0.Finished then
		return
	end

	local sizeTier = MonsterFactory.NormalizeSizeTier(inst:GetAttribute("SizeTier"))
	local isBlizzardSpecial = inst:GetAttribute("IsBlizzardSpecial") == true
	local poolKey = `Hunt|{speciesId}|{sizeTier}|{isBlizzardSpecial}`
	local model = MonsterAnimatorController:AcquireModel(poolKey, function()
		return MonsterFactory.Create(speciesId, sizeTier, "Normal", {
			VisualScale = BiomesConfig.WildMonsterScale,
			AddOutline = true,
			IncludeMutationVFX = false,
			IncludeTierDetail = true,
		})
	end)
	model.Name = `Wild_{speciesId}_{string.sub(monsterId, 1, 6)}`
	model:SetAttribute("MonsterInstanceId", monsterId)
	model:SetAttribute("SpeciesId", speciesId)
	model:SetAttribute("SpeciesName", (inst:GetAttribute("SpeciesName") :: string?) or speciesId)
	model:SetAttribute("BiomeId", biomeId)
	model:SetAttribute("Rarity", (inst:GetAttribute("Rarity") :: string?) or "Common")
	model:SetAttribute("ReservedByUserId", reserved)
	model:SetAttribute("IsBlizzardSpecial", isBlizzardSpecial)
	-- Pool keys distinguish specials. Reuse the normal outline so hover still takes priority.
	if isBlizzardSpecial then
		local outline = model:FindFirstChild("CartoonOutline")
		if not outline or not outline:IsA("Highlight") then
			local glow = Instance.new("Highlight")
			glow.Name = "CartoonOutline"
			glow.Adornee = model
			glow.Parent = model
			outline = glow
		end
		local glow = outline :: Highlight
		glow.Enabled = true
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.OutlineColor = Color3.fromRGB(80, 244, 255)
		glow.OutlineTransparency = 0
		glow.FillColor = Color3.fromRGB(112, 205, 255)
		glow.FillTransparency = 0.68
	end
	model:PivotTo(CFrame.new(pose0.Position) * CFrame.Angles(0, pose0.Yaw, 0))
	model.Parent = getClientActiveMonstersFolder()

	local biome = BiomesConfig.Get(biomeId)
	local doorInCfg = biome and biome.Doors[doorIn]
	local doorDustPos = if doorInCfg then (doorInCfg.WorldPosition + Vector3.new(0, 0.5, 0)) else nil
	local skipPop = pose0.Stage ~= "Entering"

	local key = `Hunt_{monsterId}`
	local actor = createActor(key, "Hunt", model, poolKey, doorDustPos, skipPop)
	if actor then
		actor.SpawnMarker = inst
		actor.SpawnRecord = record
		actor.LastStage = pose0.Stage
		actor.CurrentPos = pose0.Position
		actor.TargetPos = pose0.Position
		actor.CurrentYaw = pose0.Yaw
		actor.TargetYaw = pose0.Yaw
		actor.PrevYaw = pose0.Yaw
		actor.DesiredSpeed = pose0.Speed
		actorsByMarker[inst] = actor
		MonsterSmokeAura.track(model)
	end
end

local function untrackSpawnMarker(inst: Instance)
	local actor = actorsByMarker[inst]
	if not actor then
		return
	end
	actorsByMarker[inst] = nil
	actorsByKey[actor.Key] = nil
	actorsByModel[actor.Model] = nil
	if actor.PoolKey then
		returnModelToPool(actor.PoolKey, actor.Model, actor.Handles, actor.BaseTransparencies)
	else
		MonsterSmokeAura.untrack(actor.Model)
		if actor.Model.Parent then
			actor.Model:Destroy()
		end
	end
end

function MonsterAnimatorController:Init()
	-- Ensure client ActiveMonsters folder exists for hover/click raycasts
	getClientActiveMonstersFolder()
	-- Pre-warm reusable Dust VFX pool
	for _ = 1, 10 do
		table.insert(dustPool, createDustNode())
	end
end

function MonsterAnimatorController:Start()
	local function applyMode()
		fastMode = localPlayer:GetAttribute("FastMode") == true
		for _, actor in actorsByKey do
			actor.NextFarUpdate = nil
			actor.LastPoseTick = -1
			actor.PoseCulled = false
		end
	end
	maid:Connect(localPlayer:GetAttributeChangedSignal("FastMode"), applyMode)
	applyMode()
	local pending: { [Instance]: boolean } = {}
	local function enqueue(child: Instance)
		if child:IsA("Configuration") and not actorsByMarker[child] then
			pending[child] = true
		end
	end
	local spawnsFolder: Folder? = nil
	local function bindSpawnsFolder(f: Folder)
		spawnsFolder = f
		for _, child in f:GetChildren() do
			enqueue(child)
		end
		maid:Connect(f.ChildAdded, enqueue)
		maid:Connect(f.ChildRemoved, function(child: Instance)
			pending[child] = nil
			untrackSpawnMarker(child)
		end)
	end

	local existing = Workspace:FindFirstChild("ActiveMonsterSpawns")
	if existing and existing:IsA("Folder") then
		bindSpawnsFolder(existing)
	else
		maid:Connect(Workspace.ChildAdded, function(c)
			if c.Name == "ActiveMonsterSpawns" and c:IsA("Folder") then
				bindSpawnsFolder(c)
			end
		end)
	end

	-- ONE unified RenderStepped loop driving ALL hunting-corridor + plot monsters cleanly
	local nextSweepAt = 0
	maid:Connect(RunService.RenderStepped, function(dt: number)
		local safeDt = math.min(dt, 0.05)
		local now = os.clock()
		local nowServer = Workspace:GetServerTimeNow()
		local camera = Workspace.CurrentCamera
		local camPos = if camera then camera.CFrame.Position else Vector3.zero

		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local playerPos: Vector3? = if hrp and hrp:IsA("BasePart") then hrp.Position else nil
		local playerSpeed = if hrp and hrp:IsA("BasePart") then hrp.AssemblyLinearVelocity.Magnitude else 0
		local huntState = localPlayer:GetAttribute("HuntState")
		local inHuntSelecting = (huntState == "Selecting" or huntState == "Flying")

		if now >= nextSweepAt then
			nextSweepAt = now + 0.25
			local folder = spawnsFolder
			if folder then
				for _, child in folder:GetChildren() do
					enqueue(child)
				end
			end
		end
		-- Build one per frame, prioritizing nearby biomes without hiding distant spawns.
		local closest: Instance? = nil
		local best = math.huge
		for marker in pending do
			local id = marker:GetAttribute("BiomeId")
			local biome = if typeof(id) == "string" then BiomesConfig.Get(id) else nil
			local distance = if biome then (biome.CenterPosition - camPos).Magnitude else math.huge
			if not closest or distance < best then
				closest = marker
				best = distance
			end
		end
		if closest then
			pending[closest] = nil
			if closest.Parent == spawnsFolder then
				trackSpawnMarker(closest)
			end
		end
		-- Compute pairwise non-overlapping separation & player-proximity flee for all plot pastures
		computePlotSeparationForces(now, playerPos, playerSpeed)

		lastNearCount = 0
		lastFarCount = 0

		for key, actor in pairs(actorsByKey) do
			if not stepSingleActor(actor, safeDt, now, nowServer, camPos, camera, playerPos, inHuntSelecting) then
				removeFromPlotList(actor)
				if actor.SpawnMarker then
					actorsByMarker[actor.SpawnMarker] = nil
				end
				actorsByKey[key] = nil
				actorsByModel[actor.Model] = nil
			end
		end
	end)
end

return MonsterAnimatorController
