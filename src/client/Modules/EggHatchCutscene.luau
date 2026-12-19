--!strict

-- =============================================================================
-- EGG HATCH CUTSCENE CONFIG (All timings, scales, slow-mo & ray settings)
-- =============================================================================
local CONFIG = {
	TIER_STEP_TIME = 0.38,
	SLOW_MO_SCALE = 0.36, -- Shared timeScale applied to tweens, rays, and animation speed
	EGG_SCALE = {
		Normal = 0.72,
		Big = 0.96,
		Large = 1.24,
		Huge = 1.56,
		Gigantic = 1.94,
		Massive = 2.38,
	},
	RAY_SPEED = 42, -- Degrees/sec base rotation speed of sunburst behind egg
	BUILDUP_EXTRA = {
		Normal = 0.0,
		Big = 0.35,
		Large = 0.70,
		Huge = 1.15,
		Gigantic = 1.65,
		Massive = 2.20,
	},
	RARITY_BUILDUP_MULT = {
		Common = 1.0,
		Uncommon = 1.08,
		Rare = 1.18,
		Epic = 1.30,
		Legendary = 1.45,
		Mythic = 1.60,
		Secret = 1.78,
	},
	ALLOW_SCREEN_SHAKE = false, -- No screen shake unless this config flag allows it
	COLLAPSE_DURATION = 0.24,
	EGG_DROP_DURATION = 0.34,
	NORMAL_SHAKE_DURATION = 0.31,
	FINAL_BASE_SHAKE_DURATION = 0.22,
	HATCH_FLASH_DURATION = 0.52,
	HATCH_SETTLE_DELAY = 0.32,
	FADE_OUT_DURATION = 0.22,
	SUNBURST_RAY_COUNT = 16,
}

-- =============================================================================
-- EggHatchCutscene (Timeline-Driven 3D In-World Egg Hatch Cutscene)
--   Follows roblox-cutscene-timeline:
--     - Ordered list of timed steps ({ Name, Duration, Run, Cleanup })
--     - One timeline runner using task.delay + TweenService (no nested waits)
--     - Shared timeScale for slow motion (never alters game speed globally)
--     - Scriptable camera with lerp/tween only; restores CameraType & CameraSubject
--     - Skip jumps immediately to completion, guarantees server result delivery & cleanup
--     - Server owns species, mutation, size, odds, and luck; client only plays it
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ConfigFolder = ReplicatedStorage:WaitForChild("Config")
local SharedFolder = ReplicatedStorage:WaitForChild("Shared")
local AnimalsConfig = require(ConfigFolder:WaitForChild("Animals"))
local AssetsConfig = require(ConfigFolder:WaitForChild("Assets"))
local BiomesConfig = require(ConfigFolder:WaitForChild("Biomes"))
local RaritiesConfig = require(ConfigFolder:WaitForChild("Rarities"))
local SizesConfig = require(ConfigFolder:WaitForChild("Sizes"))
local Maid = require(SharedFolder:WaitForChild("Maid"))
local NumberFormat = require(SharedFolder:WaitForChild("NumberFormat"))
local Types = require(SharedFolder:WaitForChild("Types"))
local AnimalFactory = require(SharedFolder:WaitForChild("Voxels"):WaitForChild("AnimalFactory"))
local VoxelCore = require(SharedFolder:WaitForChild("Voxels"):WaitForChild("VoxelCore"))
local VoxelEggs = require(SharedFolder:WaitForChild("Voxels"):WaitForChild("VoxelEggs"))

local UITheme = require(script.Parent:WaitForChild("UITheme"))
local ControllersFolder = script.Parent.Parent:WaitForChild("Controllers")
local AudioController = require(ControllersFolder:WaitForChild("AudioController"))
local StateController = require(ControllersFolder:WaitForChild("StateController"))
local VFXController = require(ControllersFolder:WaitForChild("VFXController"))

export type PlayOptions = {
	Result: Types.HuntResultPayload,
	SpotPosition: Vector3,
	GroundY: number,
	InitialFacingYaw: number?,
	TargetModel: Model?,
	ParentGui: ScreenGui,
	OnCommitResult: () -> (),
	OnHideLuckBanner: (() -> ())?,
	SavedFOV: number?,
	RepeatScale: number?,
}

type TimelineStep = {
	Name: string,
	Duration: number, -- > 0 timed via task.delay; <= 0 waits for finishStep() callback
	Run: (ctx: CutsceneContext, finishStep: () -> ()) -> (),
	Cleanup: ((ctx: CutsceneContext) -> ())?,
}

type BurstCube = {
	Part: Part,
	Pos: Vector3,
	Vel: Vector3,
	RotVel: Vector3,
	Rot: Vector3,
	BaseSize: number,
	Age: number,
	Life: number,
}

type SunburstRig = {
	CenterPart: Part,
	CenterAtt: Attachment,
	OuterAtts: { Attachment },
	Beams: { Beam },
	CoreGlow: ParticleEmitter,
	Radius: number,
	Intensity: number,
	AngleDeg: number,
	Color: Color3,
	Visible: boolean,
}

type CutsceneContext = {
	Result: Types.HuntResultPayload,
	Species: Types.AnimalSpeciesConfig,
	Rarity: Types.RarityConfig,
	FinalSize: Types.SizeTierConfig,
	Mutation: Types.MutationConfig,
	Biome: Types.BiomeConfig?,
	Spot: Vector3,
	GroundY: number,
	BaseYaw: number,
	Maid: any,
	StepMaid: any,
	ActiveTweens: { Tween },
	RootLayer: Frame,
	WorldFolder: Folder,
	TimeScale: number,
	Skipped: boolean,
	Aborted: boolean,
	ContinueClicked: boolean,
	CommitResult: () -> (),
	HideLuckBanner: (() -> ())?,
	-- 3D entities
	CollapseModel: Model?,
	CollapseFlashSphere: Part?,
	CollapseLight: PointLight?,
	EggRig: VoxelEggs.CutsceneEggRig?,
	HatchedModel: Model?,
	HatchedBaseY: number,
	HatchedCenter: Vector3,
	HatchedSize: Vector3,
	HatchedBornAt: number,
	Sunburst: SunburstRig?,
	BurstCubes: { BurstCube },
	-- Egg animation state (driven cleanly in RenderStepped)
	EggScaleXZ: number,
	EggScaleY: number,
	EggOffsetY: number,
	EggShakeAmp: number,
	EggShakeFreq: number,
	EggShakePhase: number,
	EggGlowAlpha: number,
	EggCrackAlpha: number,
	-- Camera rig state
	CamMode: "Hold" | "Egg" | "Animal",
	CamOrbitYaw: number,
	CamDollyAlpha: number,
	CamTargetRadius: number,
	CamTargetHeight: number,
	CamTargetFOV: number,
	-- UI elements
	BiomePill: Frame,
	BiomeLabel: TextLabel,
	OddsLabel: TextLabel,
	OddsScale: UIScale,
	TierLabel: TextLabel,
	TierScale: UIScale,
	SideWordLeft: TextLabel,
	SideWordLeftScale: UIScale,
	SideWordRight: TextLabel,
	SideWordRightScale: UIScale,
	FlashOverlay: Frame,
	FadeOverlay: Frame,
	ResultContainer: Frame,
	ResultNameLabel: TextLabel,
	ResultRarityLabel: TextLabel,
	ResultNewBadge: Frame?,
	ResultIncomeLabel: TextLabel,
	ResultSizeLabel: TextLabel,
	ContinueLabel: TextLabel,
	ContinueButton: TextButton,
	SkipButton: TextButton,
	-- Rainbow clock
	HueClock: number,
	RequestSkip: () -> (),
}

local EggHatchCutscene = {
	Config = CONFIG,
}

local localPlayer = Players.LocalPlayer
local rng = Random.new()

-- Active cutscene handle for external Skip / Continue / Abort hooks
local activeCtx: CutsceneContext? = nil
local activeAdvanceFn: (() -> ())? = nil
local activeIsRunning = false

-- =============================================================================
-- HELPERS: Palette, Mutation Glow, Easing, Tweens
-- =============================================================================

local function getMutationGlowColor(mutId: Types.MutationId, rarity: Types.RarityConfig, hueClock: number): Color3
	if mutId == "Gold" then
		return Color3.fromRGB(255, 214, 48)
	elseif mutId == "Rainbow" then
		return Color3.fromHSV(hueClock % 1, 0.85, 1.0)
	elseif mutId == "Frost" then
		return Color3.fromRGB(108, 232, 255)
	elseif mutId == "Ruby" then
		return Color3.fromRGB(255, 68, 112)
	elseif mutId == "Luminous" then
		return Color3.fromRGB(255, 250, 198)
	elseif mutId == "Silver" then
		return Color3.fromRGB(224, 238, 255)
	end
	return rarity.RayColor:Lerp(Color3.new(1, 1, 1), 0.35)
end

local function getCleanTierName(sizeId: Types.SizeTierId): string
	return string.upper(sizeId)
end

local function getSidePopWord(sizeId: Types.SizeTierId): string
	local cfg = SizesConfig.Get(sizeId)
	return cfg.DisplayName
end

local function trackTween(ctx: CutsceneContext, tween: Tween): Tween
	table.insert(ctx.ActiveTweens, tween)
	tween:Play()
	return tween
end

local function cancelActiveTweens(ctx: CutsceneContext)
	for _, tw in ctx.ActiveTweens do
		pcall(function()
			tw:Cancel()
		end)
	end
	table.clear(ctx.ActiveTweens)
end

local function popUIScale(ctx: CutsceneContext, sc: UIScale, fromScale: number, toScale: number, dur: number)
	sc.Scale = fromScale
	trackTween(
		ctx,
		TweenService:Create(sc, TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = toScale,
		})
	)
end

-- =============================================================================
-- 3D SUNBURST RIG (Camera-Facing Radial Beams Behind Egg / Animal)
-- =============================================================================

local function createSunburstRig(parent: Folder, centerPos: Vector3): SunburstRig
	local centerPart = Instance.new("Part")
	centerPart.Name = "SunburstCenter"
	centerPart.Size = Vector3.new(0.4, 0.4, 0.4)
	centerPart.CFrame = CFrame.new(centerPos)
	centerPart.Transparency = 1
	centerPart.Anchored = true
	centerPart.CanCollide = false
	centerPart.CanQuery = false
	centerPart.CanTouch = false
	centerPart.CastShadow = false
	centerPart.Parent = parent

	local centerAtt = Instance.new("Attachment")
	centerAtt.Name = "CenterAtt"
	centerAtt.Parent = centerPart

	local outerAtts: { Attachment } = {}
	local beams: { Beam } = {}
	local rayCount = CONFIG.SUNBURST_RAY_COUNT

	for i = 1, rayCount do
		local outer = Instance.new("Attachment")
		outer.Name = `RayOuter_{i}`
		outer.Parent = centerPart
		table.insert(outerAtts, outer)

		local beam = Instance.new("Beam")
		beam.Name = `SunRay_{i}`
		beam.Attachment0 = centerAtt
		beam.Attachment1 = outer
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 1.6
		beam.Segments = 1
		beam.Width0 = 0.35
		beam.Width1 = 3.2
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(235, 245, 255))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.55, 0.28),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Enabled = false
		beam.Parent = centerPart
		table.insert(beams, beam)
	end

	-- Soft bright center glow behind the egg/animal
	local coreGlow = Instance.new("ParticleEmitter")
	coreGlow.Name = "SunburstCoreGlow"
	coreGlow.Texture = AssetsConfig.VFX.SoftGlow
	coreGlow.LightEmission = 1
	coreGlow.LightInfluence = 0
	coreGlow.LockedToPart = true
	coreGlow.ZOffset = -1.5
	coreGlow.Rate = 6
	coreGlow.Lifetime = NumberRange.new(0.5, 0.7)
	coreGlow.Speed = NumberRange.new(0, 0)
	coreGlow.Rotation = NumberRange.new(0, 360)
	coreGlow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 4.5),
		NumberSequenceKeypoint.new(0.5, 6.2),
		NumberSequenceKeypoint.new(1, 4.5),
	})
	coreGlow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	coreGlow.Enabled = false
	coreGlow.Parent = centerPart

	return {
		CenterPart = centerPart,
		CenterAtt = centerAtt,
		OuterAtts = outerAtts,
		Beams = beams,
		CoreGlow = coreGlow,
		Radius = 7.5,
		Intensity = 0.45,
		AngleDeg = 0,
		Color = Color3.new(1, 1, 1),
		Visible = false,
	}
end

local function updateSunburst(ctx: CutsceneContext, dt: number, cam: Camera)
	local sb = ctx.Sunburst
	if not sb or not sb.CenterPart.Parent then
		return
	end

	if not sb.Visible then
		for _, b in sb.Beams do
			b.Enabled = false
		end
		sb.CoreGlow.Enabled = false
		return
	end

	local speedBoost = 1.0 + sb.Intensity * 0.65
	sb.AngleDeg = (sb.AngleDeg + dt * CONFIG.RAY_SPEED * speedBoost * ctx.TimeScale) % 360

	-- Position sunburst directly behind the egg or hatched animal along camera look vector
	local subjectHeight = if ctx.CamMode == "Animal"
		then math.max(2.2, ctx.CamTargetHeight)
		else math.max(2.0, (if ctx.EggRig then ctx.EggRig.BaseHeight * ctx.EggScaleY else 3.5))
	local subjectRadius = if ctx.CamMode == "Animal"
		then math.max(1.8, ctx.CamTargetRadius)
		else math.max(1.4, (if ctx.EggRig then ctx.EggRig.BaseRadius * ctx.EggScaleXZ else 1.8))

	local subjectCenter = Vector3.new(ctx.Spot.X, ctx.GroundY + subjectHeight * 0.48 + ctx.EggOffsetY, ctx.Spot.Z)
	local toSubject = subjectCenter - cam.CFrame.Position
	local lookDir = if toSubject.Magnitude > 0.01 then toSubject.Unit else cam.CFrame.LookVector
	-- Push cleanly behind the model so depth-testing ALWAYS renders the egg & animal in front!
	local backOffset = math.max(1.4, subjectRadius * 0.95)
	local burstCenter = subjectCenter + lookDir * backOffset
	burstCenter = Vector3.new(burstCenter.X, math.max(burstCenter.Y, ctx.GroundY + 1.0), burstCenter.Z)

	sb.CenterPart.CFrame = CFrame.new(burstCenter)

	local rightVec = cam.CFrame.RightVector
	local upVec = cam.CFrame.UpVector
	local baseRad = math.rad(sb.AngleDeg)
	local count = #sb.Beams
	local radius = sb.Radius
	local intensity = math.clamp(sb.Intensity, 0.15, 1.5)

	local coreTrans = math.clamp(0.56 - intensity * 0.24, 0.22, 0.64)
	local midTrans = math.clamp(0.74 - intensity * 0.20, 0.44, 0.82)
	local innerW = 0.14 + radius * 0.022
	local outerW = radius * (0.18 + intensity * 0.045)
	local outerColor = Color3.new(1, 1, 1):Lerp(sb.Color, 0.48)
	local colSeq = ColorSequence.new(Color3.new(1, 1, 1), outerColor)
	local transSeq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, coreTrans),
		NumberSequenceKeypoint.new(0.55, midTrans),
		NumberSequenceKeypoint.new(1, 1),
	})

	for i = 1, count do
		local a = baseRad + (i - 1) * (math.pi * 2 / count)
		-- Alternating ray lengths give a crisp, readable comic sunburst silhouette
		local rayLen = radius * (if i % 2 == 1 then 1.05 else 0.80)
		local worldOffset = (rightVec * math.cos(a) + upVec * math.sin(a)) * rayLen
		local tipWorld = burstCenter + worldOffset
		-- Clamp rays above the floor plane so bottom rays sweep cleanly across the floor instead of clipping
		if tipWorld.Y < ctx.GroundY + 0.16 then
			tipWorld = Vector3.new(tipWorld.X, ctx.GroundY + 0.16, tipWorld.Z)
		end
		sb.OuterAtts[i].WorldPosition = tipWorld

		local beam = sb.Beams[i]
		beam.Enabled = true
		beam.Width0 = innerW
		beam.Width1 = if i % 2 == 1 then outerW else outerW * 0.74
		beam.Brightness = 0.95 + intensity * 0.35
		beam.Color = colSeq
		beam.Transparency = transSeq
	end

	sb.CoreGlow.Enabled = true
	local glowSz = radius * 0.38
	sb.CoreGlow.Color = ColorSequence.new(Color3.new(1, 1, 1), sb.Color)
	sb.CoreGlow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, glowSz * 0.7),
		NumberSequenceKeypoint.new(0.5, glowSz),
		NumberSequenceKeypoint.new(1, glowSz * 0.7),
	})
	sb.CoreGlow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- =============================================================================
-- 3D EGG BURST CUBES & DUST PUFF & CONFETTI
-- =============================================================================

local function spawnEggDustPuff(ctx: CutsceneContext, scale: number)
	local anchor = Instance.new("Part")
	anchor.Name = "EggDropDust"
	anchor.Size = Vector3.new(2.2 * scale, 0.4, 2.2 * scale)
	anchor.CFrame = CFrame.new(ctx.Spot.X, ctx.GroundY + 0.25, ctx.Spot.Z)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = ctx.WorldFolder

	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = VoxelCore.SMOKE_TEXTURE
	smoke.Color = ColorSequence.new(Color3.fromRGB(246, 250, 255), Color3.fromRGB(215, 224, 238))
	smoke.LightEmission = 0.35
	smoke.Lifetime = NumberRange.new(0.45, 0.85)
	smoke.Speed = NumberRange.new(6 * scale, 13 * scale)
	smoke.Drag = 4.5
	smoke.SpreadAngle = Vector2.new(82, 82)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9 * scale),
		NumberSequenceKeypoint.new(0.4, 2.4 * scale),
		NumberSequenceKeypoint.new(1, 3.2 * scale),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.65, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Rate = 0
	smoke.Parent = anchor
	smoke:Emit(22)

	-- Crisp voxel white puff cubes on landing bounce (matching Frame 3!)
	local puffColors = {
		Color3.fromRGB(238, 246, 255),
		Color3.fromRGB(218, 232, 248),
		ctx.Species.SecondaryColor:Lerp(Color3.new(1, 1, 1), 0.65),
	}
	for i = 1, 14 do
		local ang = (i / 14) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local spd = rng:NextNumber(5.5, 11.5) * scale
		local p = Instance.new("Part")
		p.Name = "DustCube"
		local sz = rng:NextNumber(0.55, 1.05) * scale
		p.Size = Vector3.new(sz, sz, sz)
		p.Color = puffColors[(i % #puffColors) + 1]
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = ctx.WorldFolder

		table.insert(ctx.BurstCubes, {
			Part = p,
			Pos = Vector3.new(ctx.Spot.X + math.cos(ang) * 0.7, ctx.GroundY + 0.5, ctx.Spot.Z + math.sin(ang) * 0.7),
			Vel = Vector3.new(math.cos(ang) * spd, rng:NextNumber(4.5, 9.5) * scale, math.sin(ang) * spd),
			RotVel = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5)),
			Rot = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
			BaseSize = sz,
			Age = 0,
			Life = rng:NextNumber(0.45, 0.72),
		})
	end

	task.delay(1.2, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

local function spawnEggBurstCubes(ctx: CutsceneContext, eggScale: number)
	local mutGlow = getMutationGlowColor(ctx.Result.MutationId, ctx.Rarity, ctx.HueClock)
	local palette = {
		ctx.Species.PrimaryColor,
		ctx.Species.SecondaryColor,
		ctx.Species.AccentColor,
		mutGlow,
		Color3.new(1, 1, 1),
	}
	local centerY = ctx.GroundY + (if ctx.EggRig then ctx.EggRig.BaseHeight * eggScale * 0.5 else 2.2)
	local cubeCount = 34

	for i = 1, cubeCount do
		local theta = rng:NextNumber(0, math.pi * 2)
		local phi = rng:NextNumber(0.15, math.pi * 0.68)
		local dir = Vector3.new(math.sin(phi) * math.cos(theta), math.cos(phi), math.sin(phi) * math.sin(theta))
		local speed = rng:NextNumber(14, 30) * math.clamp(eggScale, 0.8, 1.8)
		local sz = rng:NextNumber(0.42, 0.92) * math.clamp(eggScale, 0.75, 1.55)

		local p = Instance.new("Part")
		p.Name = "EggShellCube"
		p.Size = Vector3.new(sz, sz, sz)
		p.Color = palette[(i % #palette) + 1]
		p.Material = if i % 5 == 0 then Enum.Material.Neon else Enum.Material.Plastic
		VoxelCore.ApplyStuds6(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = ctx.WorldFolder

		table.insert(ctx.BurstCubes, {
			Part = p,
			Pos = Vector3.new(ctx.Spot.X, centerY, ctx.Spot.Z) + dir * (1.2 * eggScale),
			Vel = dir * speed + Vector3.new(0, rng:NextNumber(7, 15), 0),
			RotVel = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10)),
			Rot = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
			BaseSize = sz,
			Age = 0,
			Life = rng:NextNumber(0.75, 1.25),
		})
	end
end

local function spawnHatchConfetti(ctx: CutsceneContext, heroHeight: number)
	local confettiCols = {
		Color3.fromRGB(255, 224, 62),
		Color3.fromRGB(74, 242, 128),
		Color3.fromRGB(56, 206, 255),
		Color3.fromRGB(255, 92, 138),
		Color3.fromRGB(206, 114, 255),
		Color3.fromRGB(255, 255, 255),
	}

	-- 1. 3D fluttering confetti cubes & sparkle shower in the world around the animal
	local anchor = Instance.new("Part")
	anchor.Name = "HatchConfettiAnchor"
	anchor.Size = Vector3.new(math.max(4, heroHeight * 1.4), 0.5, math.max(4, heroHeight * 1.4))
	anchor.CFrame = CFrame.new(ctx.Spot.X, ctx.GroundY + heroHeight * 0.9, ctx.Spot.Z)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = ctx.WorldFolder

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = VoxelCore.SPARKLE_TEXTURE
	sparkles.LightEmission = 1
	sparkles.LightInfluence = 0
	sparkles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 232, 92)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(116, 232, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 120, 210)),
	})
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.4, math.clamp(heroHeight * 0.22, 0.65, 1.8)),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = NumberRange.new(0.8, 1.6)
	sparkles.Speed = NumberRange.new(8, 22)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Acceleration = Vector3.new(0, -14, 0)
	sparkles.Drag = 2.2
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.RotSpeed = NumberRange.new(-180, 180)
	sparkles.Rate = 18
	sparkles.Parent = anchor
	sparkles:Emit(42)

	-- 2. Crisp 2D confetti pieces bursting across screen (matching Frame 7!)
	for i = 1, 36 do
		local piece = Instance.new("Frame")
		piece.Name = `Confetti_{i}`
		piece.Size = UDim2.fromOffset(rng:NextInteger(10, 20), rng:NextInteger(6, 13))
		piece.Position = UDim2.fromScale(0.5, 0.52)
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.BackgroundColor3 = confettiCols[(i % #confettiCols) + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = rng:NextNumber(0, 360)
		piece.ZIndex = 34
		piece.Parent = ctx.RootLayer
		UITheme.AddCorner(piece, 3)

		local angle = rng:NextNumber(0, math.pi * 2)
		local distX = rng:NextNumber(0.14, 0.48)
		local distY = rng:NextNumber(0.12, 0.44)
		local targetX = math.clamp(0.5 + math.cos(angle) * distX, 0.04, 0.96)
		local targetY = math.clamp(0.52 + math.sin(angle) * distY, 0.06, 0.94)
		local dur = rng:NextNumber(0.85, 1.35)
		local tw = TweenService:Create(piece, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(targetX, targetY),
			Rotation = piece.Rotation + rng:NextNumber(-360, 360),
			BackgroundTransparency = 1,
		})
		tw:Play()
		tw.Completed:Once(function()
			if piece.Parent then
				piece:Destroy()
			end
		end)
	end
end

local function updateBurstCubes(ctx: CutsceneContext, dt: number)
	local cubes = ctx.BurstCubes
	local i = #cubes
	while i >= 1 do
		local c = cubes[i]
		c.Age += dt
		if c.Age >= c.Life or not c.Part.Parent then
			if c.Part.Parent then
				c.Part:Destroy()
			end
			table.remove(cubes, i)
		else
			c.Vel += Vector3.new(0, -42 * dt, 0)
			c.Pos += c.Vel * dt
			local floorY = ctx.GroundY + c.BaseSize * 0.5
			if c.Pos.Y < floorY then
				c.Pos = Vector3.new(c.Pos.X, floorY, c.Pos.Z)
				c.Vel = Vector3.new(c.Vel.X * 0.65, math.abs(c.Vel.Y) * 0.38, c.Vel.Z * 0.65)
			end
			c.Rot += c.RotVel * dt
			local frac = c.Age / c.Life
			local shrink = math.max(0.05, 1 - frac * frac)
			local s = c.BaseSize * shrink
			c.Part.Size = Vector3.new(s, s, s)
			c.Part.CFrame = CFrame.new(c.Pos) * CFrame.Angles(c.Rot.X, c.Rot.Y, c.Rot.Z)
			c.Part.Transparency = math.clamp(frac * frac * 0.95, 0, 1)
		end
		i -= 1
	end
end

-- =============================================================================
-- BUILD CUTSCENE UI LAYER (Biome Top, Odds Top, Tier Bottom, Side Pops, Result)
-- =============================================================================

local function buildCutsceneOverlay(
	parentGui: ScreenGui,
	biome: Types.BiomeConfig?,
	onSkip: () -> ()
): { [string]: any }
	local rootLayer = Instance.new("Frame")
	rootLayer.Name = "EggHatchCutsceneLayer"
	rootLayer.Size = UDim2.fromScale(1, 1)
	rootLayer.BackgroundTransparency = 1
	rootLayer.BorderSizePixel = 0
	rootLayer.ZIndex = 30
	rootLayer.Parent = parentGui

	-- Biome Name pill staying cleanly at the top (starts below Luck banner in Collapse, glides to top in EggDrop!)
	local biomePill = Instance.new("Frame")
	biomePill.Name = "CutsceneBiomePill"
	biomePill.Size = UDim2.fromOffset(310, 38)
	biomePill.Position = UDim2.new(0.5, 0, 0, 78)
	biomePill.AnchorPoint = Vector2.new(0.5, 0)
	biomePill.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
	biomePill.BackgroundTransparency = 0.22
	biomePill.BorderSizePixel = 0
	biomePill.Visible = true
	biomePill.ZIndex = 35
	biomePill.Parent = rootLayer
	UITheme.AddCorner(biomePill, 14)
	UITheme.AddStroke(
		biomePill,
		if biome then biome.BannerColor else UITheme.Colors.GoldLight,
		2.8,
		Enum.ApplyStrokeMode.Border
	)

	local biomeLbl = UITheme.CreateChunkyLabel(
		biomePill,
		"BiomeName",
		if biome then string.upper(biome.Name) else "HUNTING ZONE",
		if biome then biome.BannerColor else UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		2.8
	)
	biomeLbl.Size = UDim2.fromScale(0.92, 0.78)
	biomeLbl.Position = UDim2.fromScale(0.5, 0.5)
	biomeLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	biomeLbl.ZIndex = 36

	-- Odds "[1 in X]" label above the egg (Frames 3-6)
	local oddsLbl = UITheme.CreateChunkyLabel(
		rootLayer,
		"EggOddsLabel",
		"",
		Color3.fromRGB(214, 244, 255),
		UITheme.Colors.DarkOutline,
		4.5
	)
	oddsLbl.Size = UDim2.fromOffset(480, 62)
	oddsLbl.Position = UDim2.fromScale(0.5, 0.22)
	oddsLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsLbl.Visible = false
	oddsLbl.ZIndex = 36
	local oddsScale = Instance.new("UIScale")
	oddsScale.Scale = 1
	oddsScale.Parent = oddsLbl

	-- Tier name at the bottom ("BIG", "LARGE", "HUGE"...) (Frames 4-6)
	local tierLbl = UITheme.CreateChunkyLabel(
		rootLayer,
		"EggTierLabel",
		"",
		UITheme.Colors.GreenLight,
		UITheme.Colors.DarkOutline,
		5
	)
	tierLbl.Size = UDim2.fromOffset(520, 64)
	tierLbl.Position = UDim2.fromScale(0.5, 0.81)
	tierLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	tierLbl.Visible = false
	tierLbl.ZIndex = 36
	local tierScale = Instance.new("UIScale")
	tierScale.Scale = 1
	tierScale.Parent = tierLbl

	-- Big outlined alternating side pop words (LEFT & RIGHT: BIG! / LARGE! / HUGE!)
	local sideLeft = UITheme.CreateChunkyLabel(
		rootLayer,
		"SidePopLeft",
		"BIG!",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		5.5
	)
	sideLeft.Size = UDim2.fromOffset(320, 82)
	sideLeft.Position = UDim2.fromScale(0.20, 0.49)
	sideLeft.AnchorPoint = Vector2.new(0.5, 0.5)
	sideLeft.Rotation = -11
	sideLeft.Visible = false
	sideLeft.ZIndex = 37
	local sideLeftScale = Instance.new("UIScale")
	sideLeftScale.Scale = 1
	sideLeftScale.Parent = sideLeft

	local sideRight = UITheme.CreateChunkyLabel(
		rootLayer,
		"SidePopRight",
		"LARGE!",
		UITheme.Colors.CyanLight,
		UITheme.Colors.DarkOutline,
		5.5
	)
	sideRight.Size = UDim2.fromOffset(320, 82)
	sideRight.Position = UDim2.fromScale(0.80, 0.49)
	sideRight.AnchorPoint = Vector2.new(0.5, 0.5)
	sideRight.Rotation = 11
	sideRight.Visible = false
	sideRight.ZIndex = 37
	local sideRightScale = Instance.new("UIScale")
	sideRightScale.Scale = 1
	sideRightScale.Parent = sideRight

	-- Hatch white flash overlay
	local flash = Instance.new("Frame")
	flash.Name = "HatchWhiteFlash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Visible = false
	flash.ZIndex = 42
	flash.Parent = rootLayer

	-- Fade-out overlay for smooth exit
	local fade = Instance.new("Frame")
	fade.Name = "CutsceneFadeOut"
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.Visible = false
	fade.ZIndex = 48
	fade.Parent = rootLayer

	-- Result Container (Frame 7 & Frame 8: Name w/ Mutation, Rarity, +$X/s, Size Tier, CLICK TO CONTINUE)
	local resContainer = Instance.new("Frame")
	resContainer.Name = "HatchResultHUD"
	resContainer.Size = UDim2.fromScale(1, 1)
	resContainer.BackgroundTransparency = 1
	resContainer.Visible = false
	resContainer.ZIndex = 38
	resContainer.Parent = rootLayer

	local resName = UITheme.CreateChunkyLabel(
		resContainer,
		"ResultAnimalName",
		"GOLD ACID REX",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		5.5
	)
	resName.Size = UDim2.fromOffset(760, 68)
	resName.Position = UDim2.fromScale(0.5, 0.13)
	resName.AnchorPoint = Vector2.new(0.5, 0.5)
	resName.ZIndex = 39

	local resRarity = UITheme.CreateChunkyLabel(
		resContainer,
		"ResultRarity",
		"Mythic",
		UITheme.Colors.PurpleLight,
		UITheme.Colors.DarkOutline,
		3.8
	)
	resRarity.Size = UDim2.fromOffset(420, 36)
	resRarity.Position = UDim2.fromScale(0.5, 0.205)
	resRarity.AnchorPoint = Vector2.new(0.5, 0.5)
	resRarity.ZIndex = 39

	local resIncome = UITheme.CreateChunkyLabel(
		resContainer,
		"ResultIncome",
		"+$100/s",
		Color3.fromRGB(98, 255, 118),
		UITheme.Colors.DarkOutline,
		4.5
	)
	resIncome.Size = UDim2.fromOffset(560, 52)
	resIncome.Position = UDim2.fromScale(0.5, 0.77)
	resIncome.AnchorPoint = Vector2.new(0.5, 0.5)
	resIncome.ZIndex = 39

	local resSize = UITheme.CreateChunkyLabel(
		resContainer,
		"ResultSizeTier",
		"HUGE",
		UITheme.Colors.PurpleLight,
		UITheme.Colors.DarkOutline,
		4.8
	)
	resSize.Size = UDim2.fromOffset(480, 50)
	resSize.Position = UDim2.fromScale(0.5, 0.84)
	resSize.AnchorPoint = Vector2.new(0.5, 0.5)
	resSize.ZIndex = 39

	local contLbl = UITheme.CreateChunkyLabel(
		resContainer,
		"ClickToContinue",
		"CLICK TO CONTINUE",
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		3.5
	)
	contLbl.Size = UDim2.fromOffset(420, 34)
	contLbl.Position = UDim2.fromScale(0.5, 0.925)
	contLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	contLbl.ZIndex = 39

	local contBtn = Instance.new("TextButton")
	contBtn.Name = "ClickContinueOverlay"
	contBtn.Size = UDim2.fromScale(1, 1)
	contBtn.BackgroundTransparency = 1
	contBtn.Text = ""
	contBtn.ZIndex = 41
	contBtn.Parent = resContainer

	-- Dedicated Skip button for the Egg Cutscene
	local skipBtn = UITheme.CreateGlossyButton(rootLayer, {
		Name = "EggSkipBtn",
		Text = ">> SKIP",
		Size = UDim2.fromOffset(154, 52),
		Position = UDim2.new(1, -24, 1, -28),
		AnchorPoint = Vector2.new(1, 1),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			onSkip()
		end,
	})
	skipBtn.Visible = true
	skipBtn.ZIndex = 46

	return {
		RootLayer = rootLayer,
		BiomePill = biomePill,
		BiomeLabel = biomeLbl,
		OddsLabel = oddsLbl,
		OddsScale = oddsScale,
		TierLabel = tierLbl,
		TierScale = tierScale,
		SideWordLeft = sideLeft,
		SideWordLeftScale = sideLeftScale,
		SideWordRight = sideRight,
		SideWordRightScale = sideRightScale,
		FlashOverlay = flash,
		FadeOverlay = fade,
		ResultContainer = resContainer,
		ResultNameLabel = resName,
		ResultRarityLabel = resRarity,
		ResultIncomeLabel = resIncome,
		ResultSizeLabel = resSize,
		ContinueLabel = contLbl,
		ContinueButton = contBtn,
		SkipButton = skipBtn,
	}
end

-- =============================================================================
-- TIMELINE STEP BUILDERS
-- =============================================================================

local function buildTimelineSteps(ctx: CutsceneContext, targetModel: Model?): { TimelineStep }
	local steps: { TimelineStep } = {}
	local result = ctx.Result
	local finalOrder = ctx.FinalSize.Order

	-- Resolve authoritative climb tiers (server SizeSteps -> fallback to SizesConfig)
	local oddsByTier: { [Types.SizeTierId]: number } = {}
	if result.SizeSteps then
		for _, entry in result.SizeSteps do
			oddsByTier[entry.SizeId] = entry.OddsDenom
		end
	end
	local function getTierOddsText(sizeId: Types.SizeTierId): string
		local denom = oddsByTier[sizeId] or SizesConfig.Get(sizeId).BaseOddsDenom
		if denom <= 0 then
			return "[0%]"
		end
		if denom < 100 and denom % 1 ~= 0 then
			return string.format("[1 in %.1f]", denom)
		end
		return "[1 in " .. NumberFormat.Commas(denom) .. "]"
	end

	-- =========================================================================
	-- STEP 1: SLASH "KILL" -> ANIMAL COLLAPSES INTO CRUMPLED FORM + WHITE FLASH
	-- =========================================================================
	table.insert(steps, {
		Name = "Collapse",
		Duration = CONFIG.COLLAPSE_DURATION,
		Run = function(c: CutsceneContext)
			c.TimeScale = CONFIG.SLOW_MO_SCALE
			c.CamMode = "Hold"

			-- Hide live world animal immediately so our local collapse clone animates cleanly
			if targetModel and targetModel.Parent then
				for _, d in targetModel:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 1
					end
				end
			end

			-- Commit server kill immediately (server already rolled result before cutscene)
			c.CommitResult()

			-- Local animal proxy built via AnimalFactory at Normal scale right at the kill spot
			local proxy = AnimalFactory.Create(result.SpeciesId, "Normal", "Normal", {
				AddOutline = true,
				IncludeMutationVFX = false,
				IncludeTierDetail = false,
			})
			local hip = (proxy:GetAttribute("HipHeight") :: number?) or 2.0
			local startCF = CFrame.new(c.Spot.X, c.GroundY + hip, c.Spot.Z) * CFrame.Angles(0, c.BaseYaw, 0)
			proxy:PivotTo(startCF)
			for _, desc in proxy:GetDescendants() do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
					desc.CanQuery = false
					desc.CanTouch = false
				end
			end
			proxy.Parent = c.WorldFolder
			c.CollapseModel = proxy

			-- Record original transforms so we can smoothly crumple every part inward to the ground!
			local partSnapshots: { { Part: BasePart, OrigCF: CFrame, OrigSize: Vector3, Offset: Vector3, RandRot: Vector3 } } =
				{}
			local crumpleCenter = Vector3.new(c.Spot.X, c.GroundY + 0.55, c.Spot.Z)
			for _, desc in proxy:GetDescendants() do
				if desc:IsA("BasePart") and desc.Name ~= "RootPart" then
					table.insert(partSnapshots, {
						Part = desc,
						OrigCF = desc.CFrame,
						OrigSize = desc.Size,
						Offset = desc.Position - crumpleCenter,
						RandRot = Vector3.new(
							rng:NextNumber(-1.4, 1.4),
							rng:NextNumber(-1.6, 1.6),
							rng:NextNumber(-1.4, 1.4)
						),
					})
				end
			end

			-- Bright white flash sphere right on the collapsing spot (Frame 2!)
			local flashSphere = Instance.new("Part")
			flashSphere.Name = "KillWhiteFlash"
			flashSphere.Shape = Enum.PartType.Ball
			flashSphere.Material = Enum.Material.Neon
			flashSphere.Color = Color3.new(1, 1, 1)
			flashSphere.Size = Vector3.new(1.5, 1.5, 1.5)
			flashSphere.CFrame = CFrame.new(c.Spot.X, c.GroundY + 1.8, c.Spot.Z)
			flashSphere.Transparency = 0.05
			flashSphere.Anchored = true
			flashSphere.CanCollide = false
			flashSphere.CanQuery = false
			flashSphere.CanTouch = false
			flashSphere.CastShadow = false
			flashSphere.Parent = c.WorldFolder
			c.CollapseFlashSphere = flashSphere

			local light = Instance.new("PointLight")
			light.Color = Color3.new(1, 1, 1)
			light.Brightness = 6
			light.Range = 28
			light.Shadows = false
			light.Parent = flashSphere
			c.CollapseLight = light

			-- Subtle screen flash pulse on Kill
			c.FlashOverlay.Visible = true
			c.FlashOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
			c.FlashOverlay.BackgroundTransparency = 0.42
			trackTween(
				c,
				TweenService:Create(
					c.FlashOverlay,
					TweenInfo.new(CONFIG.COLLAPSE_DURATION * 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				)
			)

			AudioController:Play2D("KillBurst", 0.92, 0.85)
			if CONFIG.ALLOW_SCREEN_SHAKE then
				VFXController:ShakeCamera(0.75, 0.22)
			end

			local elapsed = 0
			local dur = CONFIG.COLLAPSE_DURATION
			local collapseConn = RunService.RenderStepped:Connect(function(dt: number)
				elapsed += dt
				local u = math.clamp(elapsed / dur, 0, 1)
				local ease = u * u * (3 - 2 * u)
				-- Crumple animal inward and flat onto the floor
				local squashScale = math.max(0.18, 1 - ease * 0.72)
				local ySquash = math.max(0.14, 1 - ease * 0.84)
				for _, snap in partSnapshots do
					if snap.Part.Parent then
						local p = crumpleCenter
							+ Vector3.new(
								snap.Offset.X * squashScale,
								snap.Offset.Y * ySquash,
								snap.Offset.Z * squashScale
							)
						local r = snap.RandRot * ease
						snap.Part.CFrame = CFrame.new(p) * snap.OrigCF.Rotation * CFrame.Angles(r.X, r.Y, r.Z)
						snap.Part.Size = Vector3.new(
							math.max(0.15, snap.OrigSize.X * squashScale),
							math.max(0.12, snap.OrigSize.Y * ySquash),
							math.max(0.15, snap.OrigSize.Z * squashScale)
						)
						-- Brighten towards white just before morphing into egg
						if u > 0.55 then
							local w = (u - 0.55) / 0.45
							snap.Part.Color = snap.Part.Color:Lerp(Color3.new(1, 1, 1), w * 0.25)
						end
					end
				end

				-- Expand & pulse bright white flash orb right at the collapsing spot (Frame 2!)
				if flashSphere.Parent then
					local orbSz = 1.6 + math.sin(u * math.pi) * 3.4
					flashSphere.Size = Vector3.new(orbSz, orbSz, orbSz)
					flashSphere.Transparency = math.clamp(0.24 + (1 - math.sin(u * math.pi)) * 0.58, 0.22, 0.95)
					light.Brightness = 1.8 + math.sin(u * math.pi) * 4.2
				end
			end)
			c.StepMaid:GiveTask(collapseConn)
		end,
		Cleanup = function(c: CutsceneContext)
			if c.CollapseModel and c.CollapseModel.Parent then
				c.CollapseModel:Destroy()
			end
			c.CollapseModel = nil
			if c.CollapseFlashSphere and c.CollapseFlashSphere.Parent then
				c.CollapseFlashSphere:Destroy()
			end
			c.CollapseFlashSphere = nil
			c.CollapseLight = nil
			c.FlashOverlay.Visible = false
		end,
	})

	-- =========================================================================
	-- STEP 2: EGG DROPS WITH BOUNCE + DUST, LOW-ANGLE CAMERA + ROTATING SUNBURST
	-- =========================================================================
	table.insert(steps, {
		Name = "EggDrop",
		Duration = CONFIG.EGG_DROP_DURATION,
		Run = function(c: CutsceneContext)
			c.TimeScale = 1.0
			if c.HideLuckBanner then
				c.HideLuckBanner()
			end

			-- Move Biome Pill cleanly to the top center so it stays at the top
			c.BiomePill.Visible = true
			trackTween(
				c,
				TweenService:Create(
					c.BiomePill,
					TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.new(0.5, 0, 0, 14) }
				)
			)

			-- Create striped tapered voxel egg using animal's palette + mutation glow tint
			local eggRig = VoxelEggs.CreateStripedCutsceneEgg(
				c.Species.PrimaryColor,
				c.Species.SecondaryColor,
				c.Species.AccentColor,
				result.MutationId,
				1.0
			)
			eggRig.Model.Parent = c.WorldFolder
			c.EggRig = eggRig

			local startScale = CONFIG.EGG_SCALE.Normal
			c.EggScaleXZ = startScale
			c.EggScaleY = startScale
			c.EggOffsetY = 5.4
			c.EggShakeAmp = 0
			c.EggShakeFreq = 0
			c.EggGlowAlpha = if result.MutationId ~= "Normal" then 0.45 else 0.18
			c.EggCrackAlpha = 0

			-- Spawn 3D rotating sunburst behind the egg!
			local sb = createSunburstRig(c.WorldFolder, Vector3.new(c.Spot.X, c.GroundY + 2.2, c.Spot.Z))
			sb.Visible = true
			sb.Radius = 7.2
			sb.Intensity = 0.42
			sb.Color = getMutationGlowColor(result.MutationId, c.Rarity, c.HueClock)
			c.Sunburst = sb

			-- Switch camera to low angle close to the egg with slow dolly-in & orbit!
			c.CamMode = "Egg"
			c.CamDollyAlpha = 0
			c.CamTargetFOV = 58

			-- Show initial tier & odds on top/bottom
			c.OddsLabel.Visible = true
			c.OddsLabel.Text = getTierOddsText("Normal")
			popUIScale(c, c.OddsScale, 0.35, 1.0, 0.25)

			c.TierLabel.Visible = true
			c.TierLabel.Text = getCleanTierName("Normal")
			c.TierLabel.TextColor3 = SizesConfig.Get("Normal").Color
			popUIScale(c, c.TierScale, 0.5, 1.0, 0.25)

			-- Park anchored hero high outside camera frustum at the white-flash transition into EggDrop
			local heroChar = localPlayer.Character
			local heroRoot = heroChar and heroChar:FindFirstChild("HumanoidRootPart")
			if heroRoot and heroRoot:IsA("BasePart") then
				heroRoot.Anchored = true
				heroRoot.CFrame = CFrame.new(c.Spot + Vector3.new(0, 190, 0))
				heroRoot.AssemblyLinearVelocity = Vector3.zero
			end

			-- Parabolic drop + bounce + squash + dust puff!
			local elapsed = 0
			local dur = CONFIG.EGG_DROP_DURATION
			local landedOnce = false
			local bouncedOnce = false

			local dropConn = RunService.RenderStepped:Connect(function(dt: number)
				elapsed += dt
				local u = math.clamp(elapsed / dur, 0, 1)

				if u < 0.42 then
					-- Gravity fall from 5.4 -> 0
					local t = u / 0.42
					c.EggOffsetY = 5.4 * (1 - t * t)
					c.EggScaleXZ = startScale * (1 - 0.10 * t)
					c.EggScaleY = startScale * (1 + 0.14 * t)
				elseif u < 0.62 then
					-- First impact squash -> rebound up
					if not landedOnce then
						landedOnce = true
						AudioController:Play2D("HeroLand", 1.15, 0.65)
						spawnEggDustPuff(c, startScale * 1.15)
					end
					local t = (u - 0.42) / 0.20
					local sq = math.sin(t * math.pi)
					c.EggOffsetY = 0
					c.EggScaleXZ = startScale * (1 + 0.30 * sq)
					c.EggScaleY = startScale * (1 - 0.26 * sq)
				elseif u < 0.86 then
					-- Juicy second hop arc
					local t = (u - 0.62) / 0.24
					c.EggOffsetY = math.sin(t * math.pi) * 1.85
					c.EggScaleXZ = startScale * (1 - 0.06 * math.sin(t * math.pi))
					c.EggScaleY = startScale * (1 + 0.08 * math.sin(t * math.pi))
				else
					-- Settle squash on floor
					if not bouncedOnce then
						bouncedOnce = true
						AudioController:Play2D("EggCrack", 0.78, 0.45)
						spawnEggDustPuff(c, startScale * 0.65)
					end
					local t = (u - 0.86) / 0.14
					local sq = math.sin(t * math.pi)
					c.EggOffsetY = 0
					c.EggScaleXZ = startScale * (1 + 0.12 * sq)
					c.EggScaleY = startScale * (1 - 0.10 * sq)
				end
			end)
			c.StepMaid:GiveTask(dropConn)
		end,
		Cleanup = function(c: CutsceneContext)
			c.EggOffsetY = 0
			local s = CONFIG.EGG_SCALE.Normal
			c.EggScaleXZ = s
			c.EggScaleY = s
		end,
	})

	-- =========================================================================
	-- STEP 3: TIER CLIMB (Normal -> Big -> Large -> Huge -> Gigantic -> Massive)
	--   Skipped completely if final tier is Normal! (Requirement #7)
	-- =========================================================================
	if finalOrder > 1 then
		local prevScale = CONFIG.EGG_SCALE.Normal
		local stepIdx = 0
		for order = 2, finalOrder do
			local tierCfg = SizesConfig.List[order]
			if not tierCfg then
				break
			end
			stepIdx += 1
			local capturedStepIdx = stepIdx
			local capturedOrder = order
			local capturedPrevScale = prevScale
			local targetScale = (CONFIG.EGG_SCALE :: { [string]: number })[tierCfg.Id] or (prevScale + 0.3)
			prevScale = targetScale

			table.insert(steps, {
				Name = `TierClimb_{tierCfg.Id}`,
				Duration = CONFIG.TIER_STEP_TIME,
				Run = function(c: CutsceneContext)
					c.TimeScale = CONFIG.SLOW_MO_SCALE
					c.CamMode = "Egg"

					-- Update top odds "[1 in X]" from server/Lucky Hunt odds config + bottom tier name!
					c.OddsLabel.Visible = true
					c.OddsLabel.Text = getTierOddsText(tierCfg.Id)
					c.OddsLabel.TextColor3 = tierCfg.Color:Lerp(Color3.new(1, 1, 1), 0.55)
					popUIScale(c, c.OddsScale, 1.45, 1.0, 0.28)

					c.TierLabel.Visible = true
					c.TierLabel.Text = getCleanTierName(tierCfg.Id)
					c.TierLabel.TextColor3 = tierCfg.Color
					popUIScale(c, c.TierScale, 1.55, 1.0, 0.30)

					-- Alternating big outlined side pop word (BIG! / LARGE! / HUGE! left <-> right)
					local isLeft = (capturedStepIdx % 2 == 1)
					local sideLbl = if isLeft then c.SideWordLeft else c.SideWordRight
					local sideScale = if isLeft then c.SideWordLeftScale else c.SideWordRightScale
					local otherLbl = if isLeft then c.SideWordRight else c.SideWordLeft
					otherLbl.Visible = false

					sideLbl.Text = getSidePopWord(tierCfg.Id)
					sideLbl.TextColor3 = tierCfg.Color
					sideLbl.TextTransparency = 0
					local sideStroke = sideLbl:FindFirstChildOfClass("UIStroke")
					if sideStroke then
						sideStroke.Transparency = 0
					end
					sideLbl.Position = if isLeft then UDim2.fromScale(0.19, 0.50) else UDim2.fromScale(0.81, 0.50)
					sideLbl.Visible = true
					sideScale.Scale = 0.2
					trackTween(
						c,
						TweenService:Create(
							sideScale,
							TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Scale = 1.12 }
						)
					)
					-- Float slightly up & fade out in second half of the step
					local fadeDelay = CONFIG.TIER_STEP_TIME * 0.58
					local fadeThread = task.delay(fadeDelay, function()
						if sideLbl.Parent and not c.Skipped and not c.Aborted then
							local outDur = CONFIG.TIER_STEP_TIME * 0.36
							trackTween(
								c,
								TweenService:Create(
									sideLbl,
									TweenInfo.new(outDur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
									{
										Position = sideLbl.Position - UDim2.fromScale(0, 0.05),
										TextTransparency = 1,
									}
								)
							)
							if sideStroke then
								trackTween(
									c,
									TweenService:Create(
										sideStroke,
										TweenInfo.new(outDur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
										{ Transparency = 1 }
									)
								)
							end
						end
					end)
					c.StepMaid:GiveTask(function()
						pcall(task.cancel, fadeThread)
					end)

					-- Rising pitch sound on each tier climb!
					local pitch = 0.86 + capturedStepIdx * 0.16
					AudioController:Play2D("EggCrack", pitch, 0.85)
					AudioController:Play2D("CashRegister", 0.88 + capturedStepIdx * 0.15, 0.42)

					-- Intensify sunburst rays & glow + slight dust puff on tier jump
					local progressFrac = (capturedOrder - 1) / math.max(1, finalOrder - 1)
					if c.Sunburst then
						c.Sunburst.Radius = 7.5 + targetScale * 4.6
						c.Sunburst.Intensity = 0.55 + progressFrac * 0.72
					end
					c.EggGlowAlpha = math.clamp(0.32 + progressFrac * 0.65, 0.25, 1.0)
					c.EggShakeAmp = math.rad(3.5 + capturedStepIdx * 1.4)
					c.EggShakeFreq = 10 + capturedStepIdx * 2.5

					spawnEggDustPuff(c, targetScale * 0.75)

					-- Ease-out scale up + juicy squash & stretch!
					local elapsed = 0
					local growDur = 0.48
					local climbConn = RunService.RenderStepped:Connect(function(dt: number)
						elapsed += dt
						if elapsed <= 0.10 then
							-- Brief anticipation squash before popping up
							local t = elapsed / 0.10
							c.EggScaleXZ = capturedPrevScale * (1 + 0.16 * t)
							c.EggScaleY = capturedPrevScale * (1 - 0.18 * t)
						elseif elapsed <= growDur then
							local t = (elapsed - 0.10) / (growDur - 0.10)
							-- Back ease-out growth
							local inv = 1 - t
							local backOut = 1 - inv * inv * inv + math.sin(t * math.pi) * 0.18
							local baseS = capturedPrevScale + (targetScale - capturedPrevScale) * backOut
							-- Stretch on rise, squash on settle
							local squashWave = math.sin(t * math.pi * 2) * (1 - t) * 0.16
							c.EggScaleXZ = baseS * (1 - squashWave)
							c.EggScaleY = baseS * (1 + squashWave * 1.15)
						else
							-- Gentle breathing pulse in slow motion
							local breathe = math.sin((elapsed - growDur) * 4.5 * c.TimeScale) * 0.025
							c.EggScaleXZ = targetScale * (1 + breathe)
							c.EggScaleY = targetScale * (1 - breathe)
						end
					end)
					c.StepMaid:GiveTask(climbConn)
				end,
				Cleanup = function(c: CutsceneContext)
					c.EggScaleXZ = targetScale
					c.EggScaleY = targetScale
					c.SideWordLeft.Visible = false
					c.SideWordRight.Visible = false
				end,
			})
		end
	end

	-- =========================================================================
	-- STEP 4: FINAL TIER BUILDUP (Extra shaking, glowing bottom crack, grows w/ tier & rarity)
	--   If Normal: short shake + crack before hatch!
	-- =========================================================================
	local finalScale = (CONFIG.EGG_SCALE :: { [string]: number })[result.SizeId] or CONFIG.EGG_SCALE.Normal
	local extraTime = (CONFIG.BUILDUP_EXTRA :: { [string]: number })[result.SizeId] or 0
	local rarityMult = (CONFIG.RARITY_BUILDUP_MULT :: { [string]: number })[result.Rarity] or 1.0
	local buildupDuration = if finalOrder == 1
		then CONFIG.NORMAL_SHAKE_DURATION
		else (CONFIG.FINAL_BASE_SHAKE_DURATION + math.min(0.26, extraTime * rarityMult))

	table.insert(steps, {
		Name = "FinalBuildup",
		Duration = buildupDuration,
		Run = function(c: CutsceneContext)
			c.TimeScale = CONFIG.SLOW_MO_SCALE * 0.85
			c.CamMode = "Egg"
			c.OddsLabel.Visible = true
			c.OddsLabel.Text = getTierOddsText(result.SizeId)
			c.TierLabel.Visible = true
			c.TierLabel.Text = getCleanTierName(result.SizeId)
			c.TierLabel.TextColor3 = c.FinalSize.Color

			-- Schedule escalating crack sound pulses (no nested waits!)
			local pulseCount = math.clamp(math.floor(buildupDuration / 0.34), 2, 7)
			for pIdx = 1, pulseCount do
				local delayT = (pIdx - 1) * (buildupDuration / pulseCount)
				local th = task.delay(delayT, function()
					if not c.Skipped and not c.Aborted then
						local frac = pIdx / pulseCount
						AudioController:Play2D("EggCrack", 0.95 + finalOrder * 0.08 + frac * 0.45, 0.8 + frac * 0.2)
					end
				end)
				c.StepMaid:GiveTask(function()
					pcall(task.cancel, th)
				end)
			end

			local elapsed = 0
			local buildupConn = RunService.RenderStepped:Connect(function(dt: number)
				elapsed += dt
				local u = math.clamp(elapsed / buildupDuration, 0, 1)
				local easeIn = u * u

				-- Intensifying shake frequency & amplitude + subtle micro-squash tremor
				c.EggShakeAmp = math.rad(5 + (9 + finalOrder * 2.2) * easeIn)
				c.EggShakeFreq = 16 + (26 + finalOrder * 3.0) * easeIn

				local pulse = math.sin(elapsed * 28) * 0.045 * easeIn
				c.EggScaleXZ = finalScale * (1 + pulse + 0.05 * easeIn)
				c.EggScaleY = finalScale * (1 - pulse + 0.03 * easeIn)

				-- Glowing crack at the bottom ramps brightly to 100%
				c.EggCrackAlpha = math.clamp(0.15 + u * 0.95, 0, 1)
				c.EggGlowAlpha = math.clamp(0.60 + u * 0.40, 0, 1)

				-- Sunburst flares wide & radiant as egg nears burst!
				if c.Sunburst then
					c.Sunburst.Radius = (8.0 + finalScale * 4.8) * (1 + 0.38 * easeIn)
					c.Sunburst.Intensity = 0.85 + 0.65 * easeIn
				end
				c.CamTargetFOV = 58 - 7 * easeIn
			end)
			c.StepMaid:GiveTask(buildupConn)
		end,
		Cleanup = function(c: CutsceneContext)
			c.EggShakeAmp = 0
		end,
	})

	-- =========================================================================
	-- STEP 5: HATCH! (White flash, egg bursts into cubes, TRUE-scale animal + confetti)
	-- =========================================================================
	table.insert(steps, {
		Name = "Hatch",
		Duration = CONFIG.HATCH_SETTLE_DELAY,
		Run = function(c: CutsceneContext)
			c.TimeScale = 1.0
			c.SkipButton.Visible = false
			c.OddsLabel.Visible = false
			c.TierLabel.Visible = false
			c.SideWordLeft.Visible = false
			c.SideWordRight.Visible = false

			-- 1. White Flash!
			c.FlashOverlay.Visible = true
			c.FlashOverlay.BackgroundColor3 = c.FinalSize.FlashColor:Lerp(Color3.new(1, 1, 1), 0.7)
			c.FlashOverlay.BackgroundTransparency = 0.02
			trackTween(
				c,
				TweenService:Create(
					c.FlashOverlay,
					TweenInfo.new(CONFIG.HATCH_FLASH_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				)
			)

			-- 2. Egg bursts into voxel cubes & original egg removed
			spawnEggBurstCubes(c, finalScale)
			if c.EggRig and c.EggRig.Model.Parent then
				c.EggRig.Model:Destroy()
			end
			c.EggRig = nil

			-- 3. Spawn animal at its TRUE scale via AnimalFactory!
			local animal = AnimalFactory.Create(result.SpeciesId, result.SizeId, result.MutationId, {
				AddOutline = true,
				IncludeMutationVFX = true,
				IncludeTierDetail = true,
			})
			local hip = (animal:GetAttribute("HipHeight") :: number?) or 2.0
			local bounds, ext = animal:GetBoundingBox()
			c.HatchedCenter = animal:GetPivot():PointToObjectSpace(bounds.Position)
			local heroHeight = math.max(2.2, ext.Y)
			local heroRadius = math.max(1.8, math.max(ext.X, ext.Z) * 0.5)

			-- Face the animal's FRONT directly toward the low-angle camera (VoxelAnimals face -Z)!
			local faceYaw = c.CamOrbitYaw + math.pi
			local animalBaseY = c.GroundY + hip
			animal:PivotTo(CFrame.new(c.Spot.X, animalBaseY, c.Spot.Z) * CFrame.Angles(0, faceYaw, 0))
			for _, desc in animal:GetDescendants() do
				if desc:IsA("BasePart") then
					desc.CanCollide = false
					desc.CanQuery = false
					desc.CanTouch = false
				end
			end
			if animal.PrimaryPart then
				animal.PrimaryPart.Anchored = true
			end
			animal.Parent = c.WorldFolder
			c.HatchedModel = animal
			c.HatchedBaseY = animalBaseY
			c.HatchedSize = ext
			c.HatchedBornAt = os.clock()

			-- 4. Update camera framing & sunburst for the animal's TRUE scale!
			c.CamMode = "Animal"
			c.CamTargetHeight = heroHeight
			c.CamTargetRadius = heroRadius
			c.CamTargetFOV = 60

			if c.Sunburst then
				c.Sunburst.Visible = true
				c.Sunburst.Radius = math.max(9.5, math.max(heroHeight, heroRadius * 2) * 1.85)
				c.Sunburst.Intensity = 1.15
				c.Sunburst.Color = getMutationGlowColor(result.MutationId, c.Rarity, c.HueClock)
			end

			-- 5. Confetti burst + Fanfare!
			spawnHatchConfetti(c, heroHeight)
			AudioController:Play2D("RewardFanfare", 1.02, 0.92)
			AudioController:Play2D("KillBurst", 1.25, 0.55)
			if CONFIG.ALLOW_SCREEN_SHAKE then
				VFXController:ShakeCamera(0.9, 0.25)
			end
		end,
		Cleanup = function(c: CutsceneContext)
			c.FlashOverlay.Visible = false
		end,
	})

	-- =========================================================================
	-- STEP 6: RESULT DISPLAY + CLICK TO CONTINUE (Frame 8)
	-- =========================================================================
	table.insert(steps, {
		Name = "Result",
		Duration = 1.22,
		Run = function(c: CutsceneContext, finishStep: () -> ())
			c.TimeScale = 1.0
			c.SkipButton.Visible = false
			c.BiomePill.Visible = false -- Yields top space cleanly to Name + Rarity (like Frame 8!)

			-- Build Name with Mutation (e.g. "GOLD ACID REX")
			local mutDisp = c.Mutation.DisplayName
			local fullName = if mutDisp ~= ""
				then `{mutDisp} {string.upper(result.SpeciesName)}`
				else string.upper(result.SpeciesName)
			c.ResultNameLabel.Text = fullName
			c.ResultNameLabel.TextColor3 = if mutDisp ~= "" then c.Mutation.Color else c.Rarity.PrimaryColor

			-- Rarity directly under name
			c.ResultRarityLabel.Text = getTierOddsText(result.SizeId)
			c.ResultRarityLabel.TextColor3 = c.Rarity.LightColor

			-- Optional crisp NEW INDEX pill
			if result.IsNewIndex and not c.ResultNewBadge then
				local badge = Instance.new("Frame")
				badge.Name = "NewIndexBadge"
				badge.Size = UDim2.fromOffset(146, 26)
				badge.Position = UDim2.fromScale(0.5, 0.258)
				badge.AnchorPoint = Vector2.new(0.5, 0.5)
				badge.BackgroundColor3 = UITheme.Colors.GoldMain
				badge.BorderSizePixel = 0
				badge.ZIndex = 40
				badge.Parent = c.ResultContainer
				UITheme.AddCorner(badge, 12)
				UITheme.AddStroke(badge, UITheme.Colors.DarkOutline, 2.5, Enum.ApplyStrokeMode.Border)
				local bLbl = UITheme.CreateChunkyLabel(
					badge,
					"Txt",
					"NEW INDEX!",
					UITheme.Colors.White,
					UITheme.Colors.DarkOutline,
					2.2
				)
				bLbl.Size = UDim2.fromScale(0.9, 0.8)
				bLbl.Position = UDim2.fromScale(0.5, 0.5)
				bLbl.AnchorPoint = Vector2.new(0.5, 0.5)
				bLbl.ZIndex = 41
				c.ResultNewBadge = badge
			end

			-- Bottom: "+$X/s" + Size Tier + blinking "CLICK TO CONTINUE"
			c.ResultIncomeLabel.Text = `+{NumberFormat.CashPerSec(result.IncomePerSec)}`
			c.ResultSizeLabel.Text = getCleanTierName(result.SizeId) .. (if result.SizeId == "Normal" then "" else "!")
			c.ResultSizeLabel.TextColor3 = c.FinalSize.Color

			c.ResultContainer.Visible = true

			-- Pop-in juice on result labels
			local nameScale = Instance.new("UIScale")
			nameScale.Scale = 0.25
			nameScale.Parent = c.ResultNameLabel
			c.StepMaid:GiveTask(nameScale)
			popUIScale(c, nameScale, 0.25, 1.0, 0.34)

			local incScale = Instance.new("UIScale")
			incScale.Scale = 0.4
			incScale.Parent = c.ResultIncomeLabel
			c.StepMaid:GiveTask(incScale)
			popUIScale(c, incScale, 0.4, 1.0, 0.32)

			-- Click / Space / Return finishes result step
			local finished = false
			local function onContinue()
				if finished then
					return
				end
				finished = true
				c.ContinueClicked = true
				AudioController:Play2D("UIClick")
				finishStep()
			end

			c.StepMaid:Connect(c.ContinueButton.Activated, onContinue)
			c.StepMaid:Connect(UserInputService.InputBegan, function(inp: InputObject)
				if inp.KeyCode == Enum.KeyCode.Space or inp.KeyCode == Enum.KeyCode.Return then
					onContinue()
				end
			end)

			-- Blink "CLICK TO CONTINUE" & animate Rainbow name smoothly
			local blinkT = 0
			local blinkConn = RunService.RenderStepped:Connect(function(dt: number)
				blinkT += dt
				c.ContinueLabel.TextTransparency = 0.10 + 0.65 * (0.5 + 0.5 * math.sin(blinkT * 5.8))
				if result.MutationId == "Rainbow" then
					c.ResultNameLabel.TextColor3 = Color3.fromHSV((c.HueClock * 0.85) % 1, 0.85, 1)
				end
			end)
			c.StepMaid:GiveTask(blinkConn)
		end,
	})

	-- =========================================================================
	-- STEP 7: FADE OUT (Smooth exit back to lobby/plot)
	-- =========================================================================
	table.insert(steps, {
		Name = "FadeOut",
		Duration = CONFIG.FADE_OUT_DURATION,
		Run = function(c: CutsceneContext)
			c.ResultContainer.Visible = false
			c.FadeOverlay.Visible = true
			c.FadeOverlay.BackgroundTransparency = 1
			trackTween(
				c,
				TweenService:Create(
					c.FadeOverlay,
					TweenInfo.new(CONFIG.FADE_OUT_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					{ BackgroundTransparency = 0 }
				)
			)
		end,
	})

	return steps
end

-- =============================================================================
-- SINGLE TIMELINE RUNNER (task.delay + Tween, never nested waits)
-- =============================================================================

local function runTimeline(steps: { TimelineStep }, ctx: CutsceneContext)
	local doneEvent = Instance.new("BindableEvent")
	ctx.Maid:GiveTask(doneEvent)

	local stepIndex = 0
	local currentTimer: thread? = nil
	local currentCleanup: ((CutsceneContext) -> ())? = nil
	local finishedAll = false

	local function stopCurrentStep()
		if currentTimer then
			pcall(task.cancel, currentTimer)
			currentTimer = nil
		end
		cancelActiveTweens(ctx)
		if currentCleanup then
			local fn = currentCleanup
			currentCleanup = nil
			pcall(fn, ctx)
		end
		ctx.StepMaid:DoCleaning()
	end

	local function finishTimeline()
		if finishedAll then
			return
		end
		finishedAll = true
		activeAdvanceFn = nil
		stopCurrentStep()
		doneEvent:Fire()
	end

	local function advance()
		if finishedAll then
			return
		end
		stopCurrentStep()

		if ctx.Aborted or ctx.Skipped then
			finishTimeline()
			return
		end

		stepIndex += 1
		local step = steps[stepIndex]
		if not step then
			finishTimeline()
			return
		end

		localPlayer:SetAttribute("EggCutscenePhase", step.Name)
		currentCleanup = step.Cleanup

		local stepDone = false
		local function finishThisStep()
			if stepDone or finishedAll then
				return
			end
			stepDone = true
			advance()
		end

		activeAdvanceFn = finishThisStep

		local ok, err = pcall(step.Run, ctx, finishThisStep)
		if not ok then
			warn(`[EggHatchCutscene] Step '{step.Name}' error: {tostring(err)}`)
			ctx.Aborted = true
			finishTimeline()
			return
		end

		if not stepDone and not finishedAll and step.Duration > 0 then
			currentTimer = task.delay(step.Duration, finishThisStep)
		end
	end

	ctx.RequestSkip = function()
		if finishedAll then
			return
		end
		ctx.Skipped = true
		-- Guarantee server result delivery on Skip!
		ctx.CommitResult()
		finishTimeline()
	end

	advance()
	if not finishedAll then
		doneEvent.Event:Wait()
	end
end

-- =============================================================================
-- MASTER RENDER LOOP (Egg scale/shake/glow + Low-angle Camera + Sunburst + Cubes)
-- =============================================================================

local function startMasterRenderLoop(ctx: CutsceneContext)
	local conn = RunService.RenderStepped:Connect(function(dt: number)
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end

		ctx.HueClock += dt * 0.65 * math.clamp(ctx.TimeScale, 0.2, 2.0)

		-- 1. Update 3D Egg transform, scale/squash, shake, mutation glow, and bottom crack
		local eggRig = ctx.EggRig
		if eggRig and eggRig.Model.Parent then
			eggRig:SetScale(ctx.EggScaleXZ, ctx.EggScaleY)

			ctx.EggShakePhase += dt * ctx.EggShakeFreq
			local rockZ = math.sin(ctx.EggShakePhase) * ctx.EggShakeAmp
			local rockX = math.cos(ctx.EggShakePhase * 0.73) * ctx.EggShakeAmp * 0.45
			local jitterX = if ctx.EggCrackAlpha > 0.2 then (rng:NextNumber(-1, 1) * 0.08 * ctx.EggCrackAlpha) else 0
			local jitterZ = if ctx.EggCrackAlpha > 0.2 then (rng:NextNumber(-1, 1) * 0.08 * ctx.EggCrackAlpha) else 0

			local pivotPos = Vector3.new(ctx.Spot.X + jitterX, ctx.GroundY + ctx.EggOffsetY, ctx.Spot.Z + jitterZ)
			eggRig.Pivot.CFrame = CFrame.new(pivotPos)
				* CFrame.Angles(0, ctx.BaseYaw, 0)
				* CFrame.Angles(rockX, 0, rockZ)

			local glowColor = getMutationGlowColor(ctx.Result.MutationId, ctx.Rarity, ctx.HueClock)
			eggRig:SetGlow(ctx.EggGlowAlpha, glowColor)

			local crackColor = if ctx.Result.MutationId == "Normal"
				then ctx.FinalSize.Color:Lerp(Color3.new(1, 1, 1), 0.55)
				else glowColor:Lerp(Color3.new(1, 1, 1), 0.45)
			eggRig:SetCrack(ctx.EggCrackAlpha, crackColor)
		end

		-- Keep the orbit inside the arena walls.
		local hatched = ctx.HatchedModel
		local safeMinX = BiomesConfig.MapMinX + 6
		local safeMaxX = BiomesConfig.MapMaxX - 6
		if ctx.CamMode == "Egg" then
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			ctx.CamOrbitYaw += dt * 0.16 * ctx.TimeScale
			ctx.CamDollyAlpha = math.min(1, ctx.CamDollyAlpha + dt * 0.045)

			local eggH = if eggRig then eggRig.BaseHeight * ctx.EggScaleY else 3.8
			local eggR = if eggRig then eggRig.BaseRadius * ctx.EggScaleXZ else 1.8
			local dollyMult = 1.06 - 0.14 * ctx.CamDollyAlpha
			local camDist = math.clamp((eggH * 1.95 + eggR * 1.15 + 2.2) * dollyMult, 6.0, 22.0)
			local camHeight = math.max(2.1, eggH * 0.56)

			local orbitOffset =
				Vector3.new(math.sin(ctx.CamOrbitYaw) * camDist, camHeight, math.cos(ctx.CamOrbitYaw) * camDist)
			local rawPos = Vector3.new(ctx.Spot.X, ctx.GroundY, ctx.Spot.Z) + orbitOffset
			local desiredPos = Vector3.new(math.clamp(rawPos.X, safeMinX, safeMaxX), rawPos.Y, rawPos.Z)
			local lookTarget = Vector3.new(ctx.Spot.X, ctx.GroundY + eggH * 0.46 + ctx.EggOffsetY * 0.35, ctx.Spot.Z)

			local lerpAlpha = 1 - math.exp(-dt * 6.5)
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(desiredPos, lookTarget), lerpAlpha)
			cam.FieldOfView += (ctx.CamTargetFOV - cam.FieldOfView) * (1 - math.exp(-dt * 6))
		elseif ctx.CamMode == "Animal" and hatched and hatched.Parent and hatched.PrimaryPart then
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			ctx.CamOrbitYaw += dt * 0.11

			cam.FieldOfView += (ctx.CamTargetFOV - cam.FieldOfView) * (1 - math.exp(-dt * 6))
			local viewport = cam.ViewportSize
			local height = math.max(1, viewport.Y)
			local tanHalf = math.tan(math.rad(cam.FieldOfView * 0.5))
			-- Leave room above for the badge at 25.8% and below for income at 77%.
			local vertical = math.max(0.05, math.min(0.484 - 40 / height, 0.54 - 72 / height))
			local horizontal = 0.9 * math.max(1, viewport.X) / height
			local half = ctx.HatchedSize * 0.5
			local hop, bob = 1.4, 0.14
			-- Fit the nearest face, including the full animation, without following each bounce.
			local distance = half.Z + math.max(half.X / horizontal, (half.Y + hop * 0.5 + bob) / vertical) / tanHalf

			-- Limit the orbit angle instead of shortening the fitted camera distance at a wall.
			local center = ctx.HatchedCenter
			local offset = Vector3.new(-center.X, 0, distance - center.Z)
			local radius = math.max(0.01, offset.Magnitude)
			local angle = math.atan2(offset.X, offset.Z)
			local yaw = ctx.CamOrbitYaw + angle
			local x = math.clamp(ctx.Spot.X + radius * math.sin(yaw), safeMinX, safeMaxX)
			local sinYaw = math.clamp((x - ctx.Spot.X) / radius, -1, 1)
			local orbit = (if math.cos(yaw) < 0 then math.pi - math.asin(sinYaw) else math.asin(sinYaw)) - angle

			local age = os.clock() - ctx.HatchedBornAt
			local popHop = if age < 0.35 then math.sin((age / 0.35) * math.pi) * hop else 0
			local idleBob = math.sin(age * 3.2) * bob
			local base = CFrame.new(ctx.Spot.X, ctx.HatchedBaseY, ctx.Spot.Z) * CFrame.Angles(0, orbit, 0)
			hatched:PivotTo(base * CFrame.new(0, popHop + idleBob, 0) * CFrame.Angles(0, math.pi, 0))
			cam.CFrame = base * CFrame.new(offset.X, center.Y + hop * 0.5, offset.Z)
		end

		-- 4. Update 3D sunburst rays behind egg / animal (with mutation tint!)
		if ctx.Sunburst then
			ctx.Sunburst.Color = getMutationGlowColor(ctx.Result.MutationId, ctx.Rarity, ctx.HueClock)
			updateSunburst(ctx, dt, cam)
		end

		-- 5. Update 3D bursting egg cubes & dust cubes
		updateBurstCubes(ctx, dt)
	end)
	ctx.Maid:GiveTask(conn)
end

-- =============================================================================
-- PUBLIC API
-- =============================================================================

function EggHatchCutscene.IsPlaying(): boolean
	return activeIsRunning
end

function EggHatchCutscene.RequestSkip()
	if activeCtx then
		activeCtx.RequestSkip()
	end
end

function EggHatchCutscene.ForceContinue()
	if activeCtx and activeAdvanceFn and localPlayer:GetAttribute("EggCutscenePhase") == "Result" then
		activeCtx.ContinueClicked = true
		activeAdvanceFn()
	end
end

function EggHatchCutscene.Abort()
	if activeCtx then
		activeCtx.Aborted = true
		if activeAdvanceFn then
			activeAdvanceFn()
		end
	end
end

-- Plays the full Egg Hatch Cutscene synchronously (yields until finished, skipped, or aborted).
-- Returns true if completed normally, false if skipped or aborted.
function EggHatchCutscene.Play(options: PlayOptions): boolean
	if activeIsRunning then
		EggHatchCutscene.Abort()
	end
	activeIsRunning = true

	local result = options.Result
	local species = AnimalsConfig.Get(result.SpeciesId) or AnimalsConfig.List[1]
	local rarity = RaritiesConfig.Get(result.Rarity)
	local finalSize = SizesConfig.Get(result.SizeId)
	local mutation = SizesConfig.GetMutation(result.MutationId)
	local biome = BiomesConfig.Get(result.BiomeId)

	local masterMaid = Maid.new()
	local stepMaid = Maid.new()

	-- Dedicated 3D container cleaned up unconditionally on finish/skip/death/leave/error
	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "EggHatchCutsceneWorld"
	worldFolder.Parent = Workspace
	masterMaid:GiveTask(worldFolder)

	-- Save camera subject & FOV so we can ALWAYS restore cleanly if standalone or aborted
	local cam = Workspace.CurrentCamera
	local prevCamSubject = if cam then cam.CameraSubject else nil
	local prevFOV = options.SavedFOV or (if cam then cam.FieldOfView else 70)

	-- Move hero safely out of camera framing during close-up egg reveal (restored by caller/cleanup)
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local savedHeroCF = if root and root:IsA("BasePart") then root.CFrame else nil

	local committed = false
	local function commitOnce()
		if committed then
			return
		end
		committed = true
		pcall(options.OnCommitResult)
	end

	-- Calculate initial orbit yaw matching camera's direction from spot so transition is butter-smooth!
	local initialOrbitYaw = options.InitialFacingYaw or 0
	if cam then
		local fromSpot = cam.CFrame.Position - options.SpotPosition
		if Vector3.new(fromSpot.X, 0, fromSpot.Z).Magnitude > 0.5 then
			initialOrbitYaw = math.atan2(fromSpot.X, fromSpot.Z)
		end
	end

	local ui = buildCutsceneOverlay(options.ParentGui, biome, function()
		EggHatchCutscene.RequestSkip()
	end)
	masterMaid:GiveTask(ui.RootLayer)

	local ctx: CutsceneContext = {
		Result = result,
		Species = species,
		Rarity = rarity,
		FinalSize = finalSize,
		Mutation = mutation,
		Biome = biome,
		Spot = options.SpotPosition,
		GroundY = options.GroundY,
		BaseYaw = initialOrbitYaw,
		Maid = masterMaid,
		StepMaid = stepMaid,
		ActiveTweens = {},
		RootLayer = ui.RootLayer,
		WorldFolder = worldFolder,
		TimeScale = 1.0,
		Skipped = false,
		Aborted = false,
		ContinueClicked = false,
		CommitResult = commitOnce,
		HideLuckBanner = options.OnHideLuckBanner,
		CollapseModel = nil,
		CollapseFlashSphere = nil,
		CollapseLight = nil,
		EggRig = nil,
		HatchedModel = nil,
		HatchedBaseY = options.GroundY,
		HatchedCenter = Vector3.zero,
		HatchedSize = Vector3.zero,
		HatchedBornAt = 0,
		Sunburst = nil,
		BurstCubes = {},
		EggScaleXZ = CONFIG.EGG_SCALE.Normal,
		EggScaleY = CONFIG.EGG_SCALE.Normal,
		EggOffsetY = 0,
		EggShakeAmp = 0,
		EggShakeFreq = 0,
		EggShakePhase = 0,
		EggGlowAlpha = 0.2,
		EggCrackAlpha = 0,
		CamMode = "Hold",
		CamOrbitYaw = initialOrbitYaw,
		CamDollyAlpha = 0,
		CamTargetRadius = 2.0,
		CamTargetHeight = 3.0,
		CamTargetFOV = 58,
		BiomePill = ui.BiomePill,
		BiomeLabel = ui.BiomeLabel,
		OddsLabel = ui.OddsLabel,
		OddsScale = ui.OddsScale,
		TierLabel = ui.TierLabel,
		TierScale = ui.TierScale,
		SideWordLeft = ui.SideWordLeft,
		SideWordLeftScale = ui.SideWordLeftScale,
		SideWordRight = ui.SideWordRight,
		SideWordRightScale = ui.SideWordRightScale,
		FlashOverlay = ui.FlashOverlay,
		FadeOverlay = ui.FadeOverlay,
		ResultContainer = ui.ResultContainer,
		ResultNameLabel = ui.ResultNameLabel,
		ResultRarityLabel = ui.ResultRarityLabel,
		ResultNewBadge = nil,
		ResultIncomeLabel = ui.ResultIncomeLabel,
		ResultSizeLabel = ui.ResultSizeLabel,
		ContinueLabel = ui.ContinueLabel,
		ContinueButton = ui.ContinueButton,
		SkipButton = ui.SkipButton,
		HueClock = 0,
		RequestSkip = function() end,
	}
	activeCtx = ctx

	-- Temporarily hide local hero overhead BillboardGuis (name/$/s badge) during close-up reveal; always restore!
	if char then
		for _, desc in char:GetDescendants() do
			if desc:IsA("BillboardGui") and desc.Enabled then
				desc.Enabled = false
				masterMaid:GiveTask(function()
					if desc.Parent then
						desc.Enabled = true
					end
				end)
			end
		end
	end

	-- Guarantee restoration on death, character removal, or player leaving mid-cutscene
	if hum then
		masterMaid:Connect(hum.Died, function()
			EggHatchCutscene.Abort()
		end)
	end
	if char then
		masterMaid:Connect(char.AncestryChanged, function()
			if not char:IsDescendantOf(Workspace) then
				EggHatchCutscene.Abort()
			end
		end)
	end
	masterMaid:Connect(Players.PlayerRemoving, function(plr: Player)
		if plr == localPlayer then
			EggHatchCutscene.Abort()
		end
	end)

	local steps = buildTimelineSteps(ctx, options.TargetModel)
	if options.RepeatScale and options.RepeatScale < 1 then
		for _, step in steps do
			step.Duration *= if step.Name == "Result" then 0.72 else 0.58
		end
	end
	startMasterRenderLoop(ctx)

	local ok, err = pcall(runTimeline, steps, ctx)
	if not ok then
		warn(`[EggHatchCutscene] Timeline error: {tostring(err)}`)
		ctx.Aborted = true
	end

	-- Always guarantee server result delivery before cleaning up!
	commitOnce()

	-- If skipped, show a clear toast so the player immediately sees what they got!
	if ctx.Skipped and not ctx.Aborted then
		local mutDisp = mutation.DisplayName
		local label = if mutDisp ~= ""
			then `{getCleanTierName(result.SizeId)} {mutDisp} {string.upper(result.SpeciesName)}`
			else `{getCleanTierName(result.SizeId)} {string.upper(result.SpeciesName)}`
		StateController.ToastReceived:Fire(
			`HATCHED {label}! (+{NumberFormat.CashPerSec(result.IncomePerSec)})`,
			finalSize.Color
		)
	end

	-- Guaranteed cleanup of all tweens, models, sunburst, particles, UI, and state
	cancelActiveTweens(ctx)
	stepMaid:DoCleaning()
	masterMaid:DoCleaning()

	-- Restore camera subject & FOV cleanly on abort (HuntCutsceneController also restores on Outro)
	if ctx.Aborted then
		local curCam = Workspace.CurrentCamera
		if curCam then
			curCam.CameraType = Enum.CameraType.Custom
			curCam.FieldOfView = prevFOV
			if prevCamSubject and prevCamSubject.Parent then
				curCam.CameraSubject = prevCamSubject
			elseif hum and hum.Parent then
				curCam.CameraSubject = hum
			end
		end
		if root and root:IsA("BasePart") and savedHeroCF and root.Parent then
			root.CFrame = savedHeroCF
		end
	end

	localPlayer:SetAttribute("EggCutscenePhase", "")
	local wasNormalComplete = not ctx.Skipped and not ctx.Aborted
	activeCtx = nil
	activeAdvanceFn = nil
	activeIsRunning = false
	return wasNormalComplete
end

return EggHatchCutscene
