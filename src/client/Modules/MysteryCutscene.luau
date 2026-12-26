--!strict

-- MysteryCutscene (Role 08 + Role 05 — Dedicated 10-Second Normal-Speed Mystery Reveal):
-- Plays a full 10.00-second cinematic at 1.0x normal speed (independent of repeat-hunt speedup)
-- whenever the server rolls a 0.2% (1/500) Mystery monster (#71 ANTI-1222-MYS).
-- Markers & choreography follow assets/animations/MYSTERY_CUTSCENE_MARKERS.md.
-- Guarantees single-latch commit, Skip/Abort safety, and 100% camera/lighting/pose restoration via Maid.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ConfigFolder = ReplicatedStorage:WaitForChild("Config")
local SharedFolder = ReplicatedStorage:WaitForChild("Shared")
local MonstersConfig = require(ConfigFolder:WaitForChild("Monsters"))
local RaritiesConfig = require(ConfigFolder:WaitForChild("Rarities"))
local SizesConfig = require(ConfigFolder:WaitForChild("Sizes"))
local Maid = require(SharedFolder:WaitForChild("Maid"))
local NumberFormat = require(SharedFolder:WaitForChild("NumberFormat"))
local Types = require(SharedFolder:WaitForChild("Types"))
local MonsterFactory = require(SharedFolder:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))

local UITheme = require(script.Parent:WaitForChild("UITheme"))
local ProceduralAnim = require(script.Parent:WaitForChild("ProceduralAnim"))
local MysteryVFX = require(script.Parent:WaitForChild("VFX"):WaitForChild("MysteryVFX"))
local ControllersFolder = script.Parent.Parent:WaitForChild("Controllers")
local AudioController = require(ControllersFolder:WaitForChild("AudioController"))
local VFXController = require(ControllersFolder:WaitForChild("VFXController"))

export type MysteryCutsceneOptions = {
	Result: Types.HuntResultPayload,
	SpotPosition: Vector3,
	GroundY: number,
	TargetModel: Model?,
	Character: Model?,
	ParentGui: ScreenGui,
	OnCommitResult: () -> (),
	SavedFOV: number?,
}

export type LastRunInfo = {
	SpeciesId: string,
	Duration: number,
	TargetDuration: number,
	CompletedNormally: boolean,
	Skipped: boolean,
	PeakParticles: number,
	MarkersFired: { string },
}

type SavedPartLook = {
	Part: BasePart,
	Color: Color3,
	Material: Enum.Material,
	Reflectance: number,
}

type MotorRecord = {
	Motor: Motor6D,
	BaseC0: CFrame,
	Kind: "Root" | "Head" | "Wing" | "Arm" | "Leg" | "Tail" | "Other",
	Side: number, -- -1 left, +1 right, 0 center
}

local DURATION = 10.0 -- Exact 10.00 seconds at 1.0x normal speed

-- Custom procedural hunter stances for the 3 phases of the Mystery cutscene
local POSE_MYSTERY_GUARD: ProceduralAnim.JointPose = {
	Waist = CFrame.Angles(math.rad(10), math.rad(-16), 0),
	Neck = CFrame.Angles(math.rad(-26), math.rad(10), 0),
	RightShoulder = CFrame.Angles(math.rad(94), math.rad(24), math.rad(-18)),
	RightElbow = CFrame.Angles(math.rad(48), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(62), math.rad(-22), math.rad(16)),
	LeftElbow = CFrame.Angles(math.rad(40), 0, 0),
	RightHip = CFrame.Angles(math.rad(-12), 0, math.rad(8)),
	LeftHip = CFrame.Angles(math.rad(14), 0, math.rad(-8)),
}

local POSE_MYSTERY_BRACE: ProceduralAnim.JointPose = {
	Waist = CFrame.Angles(math.rad(-22), math.rad(12), 0),
	Neck = CFrame.Angles(math.rad(16), math.rad(-10), 0),
	RightShoulder = CFrame.Angles(math.rad(46), math.rad(-24), math.rad(34)),
	RightElbow = CFrame.Angles(math.rad(38), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(78), math.rad(28), math.rad(-20)),
	LeftElbow = CFrame.Angles(math.rad(44), 0, 0),
	RightHip = CFrame.Angles(math.rad(44), 0, math.rad(12)),
	RightKnee = CFrame.Angles(math.rad(-54), 0, 0),
	LeftHip = CFrame.Angles(math.rad(-20), 0, math.rad(-10)),
	LeftKnee = CFrame.Angles(math.rad(-36), 0, 0),
}

local POSE_MYSTERY_VICTORY: ProceduralAnim.JointPose = {
	Waist = CFrame.Angles(math.rad(8), math.rad(-12), 0),
	Neck = CFrame.Angles(math.rad(-8), math.rad(12), 0),
	RightShoulder = CFrame.Angles(math.rad(142), math.rad(-14), math.rad(22)),
	RightElbow = CFrame.Angles(math.rad(16), 0, 0),
	LeftShoulder = CFrame.Angles(math.rad(24), math.rad(-18), math.rad(-16)),
	LeftElbow = CFrame.Angles(math.rad(28), 0, 0),
	RightHip = CFrame.Angles(math.rad(-8), 0, math.rad(6)),
	LeftHip = CFrame.Angles(math.rad(10), 0, math.rad(-6)),
}

local MysteryCutscene = {
	Duration = DURATION,
}

local playing = false
local skipRequested = false
local abortRequested = false
local studioPaused = false
local lastRunInfo: LastRunInfo? = nil

function MysteryCutscene.IsPlaying(): boolean
	return playing
end

function MysteryCutscene.RequestSkip()
	skipRequested = true
end

function MysteryCutscene.Abort()
	abortRequested = true
	skipRequested = true
end

function MysteryCutscene.SetStudioCapturePaused(paused: boolean)
	if RunService:IsStudio() then
		studioPaused = paused
	end
end

function MysteryCutscene.GetLastRunInfo(): LastRunInfo?
	return lastRunInfo
end

local function easeInOutSine(u: number): number
	local t = math.clamp(u, 0, 1)
	return -(math.cos(math.pi * t) - 1) * 0.5
end

local function easeOutCubic(u: number): number
	local t = math.clamp(u, 0, 1)
	return 1 - (1 - t) ^ 3
end

local function easeOutBack(u: number): number
	local t = math.clamp(u, 0, 1)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

local function collectMotors(model: Model): { MotorRecord }
	local out: { MotorRecord } = {}
	for _, desc in model:GetDescendants() do
		if desc:IsA("Motor6D") then
			local n = string.lower(desc.Name)
			local kind: "Root" | "Head" | "Wing" | "Arm" | "Leg" | "Tail" | "Other" = "Other"
			if n == "roothip" then
				kind = "Root"
			elseif string.find(n, "head") or string.find(n, "neck") then
				kind = "Head"
			elseif string.find(n, "wing") or string.find(n, "fin") then
				kind = "Wing"
			elseif string.find(n, "arm") or string.find(n, "claw") then
				kind = "Arm"
			elseif string.find(n, "leg") then
				kind = "Leg"
			elseif string.find(n, "tail") then
				kind = "Tail"
			end
			local side = 0
			if string.find(n, "_l") or string.find(n, "left") then
				side = -1
			elseif string.find(n, "_r") or string.find(n, "right") then
				side = 1
			end
			table.insert(out, {
				Motor = desc,
				BaseC0 = desc.C0,
				Kind = kind,
				Side = side,
			})
		end
	end
	return out
end

local function applyMonsterAnimPose(
	motors: { MotorRecord },
	phase: "Descent" | "Coil" | "Roar" | "Showcase",
	u: number,
	t: number
)
	for _, rec in motors do
		local m = rec.Motor
		if not m.Parent then
			continue
		end
		local offset = CFrame.identity
		if phase == "Descent" then
			local sway = math.sin(t * 2.8) * 0.08
			if rec.Kind == "Root" then
				offset = CFrame.Angles(math.rad(-8), 0, sway)
			elseif rec.Kind == "Head" then
				offset = CFrame.Angles(math.rad(-14), 0, 0)
			elseif rec.Kind == "Wing" or rec.Kind == "Arm" then
				offset = CFrame.Angles(0, 0, rec.Side * math.rad(-26 + math.sin(t * 3.5) * 6))
			elseif rec.Kind == "Tail" then
				offset = CFrame.Angles(math.rad(10), math.sin(t * 4.0) * 0.25, 0)
			end
		elseif phase == "Coil" then
			local c = easeInOutSine(u)
			local tremble = math.sin(t * 44) * 0.035 * c
			if rec.Kind == "Root" then
				offset = CFrame.new(0, -0.55 * c, 0) * CFrame.Angles(math.rad(14 * c), tremble, 0)
			elseif rec.Kind == "Head" then
				offset = CFrame.Angles(math.rad(-24 * c), tremble * 1.5, 0)
			elseif rec.Kind == "Wing" or rec.Kind == "Arm" then
				offset = CFrame.Angles(math.rad(18 * c), 0, rec.Side * math.rad(-42 * c))
			elseif rec.Kind == "Tail" then
				offset = CFrame.Angles(math.rad(-18 * c), math.sin(t * 14) * 0.14 * c, 0)
			end
		elseif phase == "Roar" then
			local burst = easeOutBack(math.clamp(u / 0.45, 0, 1))
			local settle = 1 - easeInOutSine(math.clamp((u - 0.45) / 0.55, 0, 1)) * 0.55
			local amp = burst * settle
			if rec.Kind == "Root" then
				offset = CFrame.new(0, 0.75 * amp, 0) * CFrame.Angles(math.rad(-14 * amp), 0, 0)
			elseif rec.Kind == "Head" then
				offset = CFrame.Angles(math.rad(26 * amp), 0, 0)
			elseif rec.Kind == "Wing" or rec.Kind == "Arm" then
				offset = CFrame.Angles(math.rad(-12 * amp), 0, rec.Side * math.rad(48 * amp))
			elseif rec.Kind == "Leg" then
				offset = CFrame.Angles(math.rad(-12 * amp), 0, 0)
			elseif rec.Kind == "Tail" then
				offset = CFrame.Angles(math.rad(16 * amp), math.sin(t * 9) * 0.35 * amp, 0)
			end
		else
			-- Showcase: smooth heroic breathing, gentle hover, wing/arm glide & tail wave
			local breath = math.sin(t * 2.6)
			local wingWave = math.sin(t * 3.1)
			local tailWave = math.sin(t * 3.6)
			if rec.Kind == "Root" then
				offset = CFrame.new(0, breath * 0.24, 0) * CFrame.Angles(breath * 0.04, 0, 0)
			elseif rec.Kind == "Head" then
				offset = CFrame.Angles(breath * 0.07, math.sin(t * 1.4) * 0.14, 0)
			elseif rec.Kind == "Wing" then
				offset = CFrame.Angles(0, 0, rec.Side * math.rad(16 + wingWave * 16))
			elseif rec.Kind == "Arm" then
				offset = CFrame.Angles(math.rad(6 + breath * 8), 0, rec.Side * math.rad(10 + wingWave * 8))
			elseif rec.Kind == "Tail" then
				offset = CFrame.Angles(math.rad(4), tailWave * 0.32, 0)
			end
		end
		m.C0 = rec.BaseC0 * offset
	end
end

function MysteryCutscene.Play(opts: MysteryCutsceneOptions): boolean
	if playing then
		return false
	end
	playing = true
	skipRequested = false
	abortRequested = false

	local maid = Maid.new()
	local committed = false
	local function commitOnce()
		if committed then
			return
		end
		committed = true
		pcall(opts.OnCommitResult)
	end

	local result = opts.Result
	local species = MonstersConfig.Get(result.SpeciesId) or MonstersConfig.MysteryList[1]
	local rarity = RaritiesConfig.Get(result.Rarity)
	local mutCfg = SizesConfig.GetMutation(result.MutationId)
	local szCfg = SizesConfig.Get(result.SizeId)

	local cam = Workspace.CurrentCamera
	local savedCamType = if cam then cam.CameraType else Enum.CameraType.Custom
	local savedCamCF = if cam then cam.CFrame else CFrame.identity
	local savedCamFocus = if cam then cam.Focus else CFrame.identity
	local savedFOV = opts.SavedFOV or (if cam then cam.FieldOfView else 70)

	local clampedX = math.clamp(opts.SpotPosition.X, -22, 22)
	local spot = Vector3.new(clampedX, opts.GroundY, opts.SpotPosition.Z)
	local markersFired: { string } = {}
	local markerSet: { [string]: boolean } = {}
	local function fireMarker(name: string)
		if not markerSet[name] then
			markerSet[name] = true
			table.insert(markersFired, name)
		end
	end

	-- Hide the slain wild world monster during the Mystery reveal so the stage is clean
	local hiddenTargetParts: { { Part: BasePart, Trans: number } } = {}
	local hiddenTargetHighlights: { { HL: Highlight, Enabled: boolean } } = {}
	if opts.TargetModel and opts.TargetModel.Parent then
		for _, desc in opts.TargetModel:GetDescendants() do
			if desc:IsA("BasePart") and desc.Transparency < 1 then
				table.insert(hiddenTargetParts, { Part = desc, Trans = desc.Transparency })
				desc.Transparency = 1
			elseif desc:IsA("Highlight") and desc.Enabled then
				table.insert(hiddenTargetHighlights, { HL = desc, Enabled = desc.Enabled })
				desc.Enabled = false
			elseif desc:IsA("BillboardGui") then
				desc.Enabled = false
			end
		end
	end
	maid:GiveTask(function()
		for _, rec in hiddenTargetParts do
			if rec.Part.Parent then
				rec.Part.Transparency = rec.Trans
			end
		end
		for _, rec in hiddenTargetHighlights do
			if rec.HL.Parent then
				rec.HL.Enabled = rec.Enabled
			end
		end
	end)

	-- Temporary atmospheric cosmic Lighting effects (guaranteed cleaned up via Maid)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "MysteryCutsceneCC"
	cc.TintColor = Color3.fromRGB(255, 255, 255)
	cc.Saturation = 0
	cc.Contrast = 0
	cc.Brightness = 0
	cc.Parent = Lighting
	maid:GiveTask(cc)

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "MysteryCutsceneBloom"
	bloom.Intensity = 0.2
	bloom.Size = 24
	bloom.Threshold = 1.15
	bloom.Parent = Lighting
	maid:GiveTask(bloom)

	-- Spawn the real 3D Mystery Monster (lazy-loaded Blender mesh + rig + mutation visuals!)
	local mysteryModel = MonsterFactory.Create(result.SpeciesId, result.SizeId, result.MutationId, {
		AddOutline = true,
		IncludeMutationVFX = true,
		IncludeTierDetail = true,
	})
	mysteryModel.Name = `MysteryReveal_{result.SpeciesId}`
	mysteryModel.Parent = Workspace
	maid:GiveTask(mysteryModel)

	local hipHeight = (mysteryModel:GetAttribute("HipHeight") :: number?) or 3.0
	local _, extents = mysteryModel:GetBoundingBox()
	local modelRadius = math.max(extents.X, extents.Y, extents.Z) * 0.55
	local motors = collectMotors(mysteryModel)

	-- Save original look of every part so Act 2-3 can cloak the creature in a cosmic silhouette and reveal it at 5.85s
	local savedLooks: { SavedPartLook } = {}
	local savedMutationEmitters: { { Emitter: ParticleEmitter, Enabled: boolean } } = {}
	for _, desc in mysteryModel:GetDescendants() do
		if desc:IsA("BasePart") and desc.Transparency < 0.95 then
			table.insert(savedLooks, {
				Part = desc,
				Color = desc.Color,
				Material = desc.Material,
				Reflectance = desc.Reflectance,
			})
			desc.Color = Color3.fromRGB(20, 12, 42)
			desc.Material = Enum.Material.SmoothPlastic
			desc.Reflectance = 0
		elseif desc:IsA("ParticleEmitter") then
			table.insert(savedMutationEmitters, { Emitter = desc, Enabled = desc.Enabled })
			desc.Enabled = false
		end
	end

	local silhouetteHL = Instance.new("Highlight")
	silhouetteHL.Name = "MysterySilhouetteHL"
	silhouetteHL.Adornee = mysteryModel
	silhouetteHL.FillColor = Color3.fromRGB(28, 12, 62)
	silhouetteHL.FillTransparency = 0.08
	silhouetteHL.OutlineColor = Color3.fromRGB(140, 244, 255)
	silhouetteHL.OutlineTransparency = 0
	silhouetteHL.DepthMode = Enum.HighlightDepthMode.Occluded
	silhouetteHL.Parent = mysteryModel

	local function setMonsterVisible(visible: boolean)
		for _, rec in savedLooks do
			if rec.Part.Parent then
				rec.Part.LocalTransparencyModifier = if visible then 0 else 1
			end
		end
		silhouetteHL.Enabled = visible
	end
	setMonsterVisible(false)

	local revealedTrueForm = false
	local function revealTrueMonster()
		if revealedTrueForm then
			return
		end
		revealedTrueForm = true
		if silhouetteHL.Parent then
			silhouetteHL:Destroy()
		end
		for _, rec in savedLooks do
			if rec.Part.Parent then
				rec.Part.Color = rec.Color
				rec.Part.Material = rec.Material
				rec.Part.Reflectance = rec.Reflectance
				rec.Part.LocalTransparencyModifier = 0
			end
		end
		for _, em in savedMutationEmitters do
			if em.Emitter.Parent then
				em.Emitter.Enabled = em.Enabled
			end
		end
	end

	-- Position player hunter heroically facing the Mystery spawn spot
	local baseYaw = 0
	local char = opts.Character
	local charRoot = char and char:FindFirstChild("HumanoidRootPart")
	local hunterSpot = spot + Vector3.new(0, 3.0, 12.5)
	if charRoot and charRoot:IsA("BasePart") then
		local delta = Vector3.new(charRoot.Position.X - spot.X, 0, charRoot.Position.Z - spot.Z)
		local dir = if delta.Magnitude > 0.2 then delta.Unit else Vector3.new(0, 0, 1)
		baseYaw = math.atan2(dir.X, dir.Z)
		-- Place hunter off-axis on left third so they stay heroically framed without blocking front camera passes
		local hunterAngle = baseYaw - math.rad(38)
		local hunterDir = Vector3.new(math.sin(hunterAngle), 0, math.cos(hunterAngle))
		hunterSpot = spot + hunterDir * math.max(11.5, modelRadius + 8.5) + Vector3.new(0, 3.0, 0)
		charRoot.CFrame = CFrame.lookAt(hunterSpot, Vector3.new(spot.X, hunterSpot.Y, spot.Z))
	end
	local facingDir = Vector3.new(math.sin(baseYaw), 0, math.cos(baseYaw))
	local rightDir = Vector3.new(math.cos(baseYaw), 0, -math.sin(baseYaw))
	local monsterFacingCF = CFrame.lookAt(Vector3.zero, facingDir)

	-- Track active hunter pose handle via Maid
	local currentPose: ProceduralAnim.AnimHandle? = nil
	local function setHunterPose(pose: ProceduralAnim.JointPose, blendDur: number)
		if currentPose then
			currentPose:Stop()
			currentPose = nil
		end
		if char then
			currentPose = ProceduralAnim.HoldPose(char, pose, blendDur)
		end
	end
	maid:GiveTask(function()
		if currentPose then
			currentPose:Stop()
			currentPose = nil
		end
	end)

	-- Create Cosmic VFX Stage (budgeted & registered with maid)
	local vfxStage = MysteryVFX.CreateStage(spot, opts.GroundY, rarity.PrimaryColor, species.AccentColor, maid)

	-- Build Cutscene Overlay UI (Letterbox, Anomaly Banner, Impact Flash, Title Slam, Fade, SKIP >> button)
	local overlay = Instance.new("Frame")
	overlay.Name = "MysteryCutsceneOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.ZIndex = 30
	overlay.Parent = opts.ParentGui
	maid:GiveTask(overlay)

	local topBar = Instance.new("Frame")
	topBar.Name = "MysteryLetterboxTop"
	topBar.Size = UDim2.fromScale(1, 0.085)
	topBar.Position = UDim2.fromScale(0, 0)
	topBar.BackgroundColor3 = Color3.fromRGB(8, 6, 18)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 31
	topBar.Parent = overlay

	local botBar = Instance.new("Frame")
	botBar.Name = "MysteryLetterboxBot"
	botBar.Size = UDim2.fromScale(1, 0.085)
	botBar.Position = UDim2.fromScale(0, 1)
	botBar.AnchorPoint = Vector2.new(0, 1)
	botBar.BackgroundColor3 = Color3.fromRGB(8, 6, 18)
	botBar.BorderSizePixel = 0
	botBar.ZIndex = 31
	botBar.Parent = overlay

	-- Act 1-3 Top Warning Banner: ??? ANOMALY DETECTED ???
	local anomalyBanner = Instance.new("Frame")
	anomalyBanner.Name = "AnomalyBanner"
	anomalyBanner.Size = UDim2.fromOffset(470, 58)
	anomalyBanner.Position = UDim2.new(0.5, 0, 0.115, -30)
	anomalyBanner.AnchorPoint = Vector2.new(0.5, 0)
	anomalyBanner.BackgroundColor3 = Color3.fromRGB(22, 12, 46)
	anomalyBanner.BackgroundTransparency = 0.12
	anomalyBanner.Visible = false
	anomalyBanner.ZIndex = 34
	anomalyBanner.Parent = overlay
	UITheme.AddCorner(anomalyBanner, 16)
	UITheme.AddStroke(anomalyBanner, Color3.fromRGB(192, 112, 255), 3.2, Enum.ApplyStrokeMode.Border)

	local anomalyLbl = UITheme.CreateChunkyLabel(
		anomalyBanner,
		"AnomalyText",
		"???  DIMENSIONAL ANOMALY DETECTED  ???",
		Color3.fromRGB(232, 182, 255),
		Color3.fromRGB(10, 6, 22),
		2.8
	)
	anomalyLbl.Size = UDim2.fromScale(0.94, 0.78)
	anomalyLbl.Position = UDim2.fromScale(0.5, 0.5)
	anomalyLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	anomalyLbl.ZIndex = 35

	-- Act 4 3-Frame Graphic Impact Flash Layer
	local flashLayer = Instance.new("Frame")
	flashLayer.Name = "ImpactFlash"
	flashLayer.Size = UDim2.fromScale(1, 1)
	flashLayer.BackgroundColor3 = Color3.new(1, 1, 1)
	flashLayer.BackgroundTransparency = 1
	flashLayer.BorderSizePixel = 0
	flashLayer.ZIndex = 38
	flashLayer.Parent = overlay

	-- Act 4-5 Heroic Title Slam Card (bottom-center above letterbox)
	local titleCard = Instance.new("Frame")
	titleCard.Name = "MysteryTitleCard"
	titleCard.Size = UDim2.fromOffset(560, 146)
	titleCard.Position = UDim2.fromScale(0.5, 0.89)
	titleCard.AnchorPoint = Vector2.new(0.5, 1)
	titleCard.BackgroundColor3 = Color3.fromRGB(18, 12, 38)
	titleCard.BackgroundTransparency = 0.14
	titleCard.Visible = false
	titleCard.ZIndex = 35
	titleCard.Parent = overlay
	UITheme.AddCorner(titleCard, 18)
	UITheme.AddStroke(titleCard, Color3.fromRGB(255, 214, 92), 3.6, Enum.ApplyStrokeMode.Border)
	UITheme.AddGradient(titleCard, Color3.fromRGB(48, 22, 92), Color3.fromRGB(14, 10, 32), 90)

	local titleScale = Instance.new("UIScale")
	titleScale.Scale = 0.25
	titleScale.Parent = titleCard

	local eyebrowLbl = UITheme.CreateChunkyLabel(
		titleCard,
		"Eyebrow",
		"★  MYSTERY DISCOVERED  •  1 IN 500  ★",
		Color3.fromRGB(255, 224, 108),
		Color3.fromRGB(12, 6, 26),
		2.5
	)
	eyebrowLbl.Size = UDim2.new(0.94, 0, 0, 26)
	eyebrowLbl.Position = UDim2.new(0.5, 0, 0, 10)
	eyebrowLbl.AnchorPoint = Vector2.new(0.5, 0)
	eyebrowLbl.ZIndex = 36

	local nameLbl = UITheme.CreateChunkyLabel(
		titleCard,
		"SpeciesName",
		string.upper(species.Name),
		Color3.new(1, 1, 1),
		Color3.fromRGB(10, 6, 24),
		3.6
	)
	nameLbl.Size = UDim2.new(0.94, 0, 0, 52)
	nameLbl.Position = UDim2.new(0.5, 0, 0, 38)
	nameLbl.AnchorPoint = Vector2.new(0.5, 0)
	nameLbl.ZIndex = 36

	local mutPrefix = if mutCfg.DisplayName ~= "" then `{string.upper(mutCfg.DisplayName)} • ` else ""
	local newTag = if result.IsNewIndex then " • NEW INDEX!" else ""
	local metaText =
		`{string.upper(rarity.DisplayName)}  •  {string.upper(szCfg.DisplayName)}  •  {mutPrefix}+{NumberFormat.CashPerSec(
			result.IncomePerSec
		)}{newTag}`
	local metaLbl =
		UITheme.CreateChunkyLabel(titleCard, "MetaLine", metaText, rarity.LightColor, Color3.fromRGB(10, 6, 24), 2.2)
	metaLbl.Size = UDim2.new(0.94, 0, 0, 30)
	metaLbl.Position = UDim2.new(0.5, 0, 1, -14)
	metaLbl.AnchorPoint = Vector2.new(0.5, 1)
	metaLbl.ZIndex = 36

	-- Smooth dark outro fade layer
	local fadeOverlay = Instance.new("Frame")
	fadeOverlay.Name = "MysteryFadeOverlay"
	fadeOverlay.Size = UDim2.fromScale(1, 1)
	fadeOverlay.BackgroundColor3 = Color3.fromRGB(10, 14, 30)
	fadeOverlay.BackgroundTransparency = 1
	fadeOverlay.BorderSizePixel = 0
	fadeOverlay.ZIndex = 42
	fadeOverlay.Parent = overlay

	-- Always-accessible SKIP >> button (>= 44x44 touch target)
	local skipButton = UITheme.CreateGlossyButton(overlay, {
		Name = "SkipMysteryBtn",
		Text = "SKIP >>",
		Size = UDim2.fromOffset(146, 48),
		Position = UDim2.new(1, -24, 1, -24),
		AnchorPoint = Vector2.new(1, 1),
		TopColor = Color3.fromRGB(196, 118, 255),
		BottomColor = Color3.fromRGB(98, 42, 186),
		StrokeColor = Color3.fromRGB(255, 220, 108),
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			MysteryCutscene.RequestSkip()
		end,
	})
	skipButton.ZIndex = 45

	-- =========================================================================
	-- MAIN 10.00-SECOND TIMELINE RUNNER (Strict 1.0x normal speed!)
	-- =========================================================================
	local startedAt = os.clock()
	local elapsed = 0
	local lastChimeAt = 0
	studioPaused = false
	local activeTweens: { Tween } = {}
	local function trackTween(tw: Tween)
		table.insert(activeTweens, tw)
		tw:Play()
	end
	maid:GiveTask(function()
		for _, tw in activeTweens do
			pcall(function()
				tw:Cancel()
			end)
		end
		table.clear(activeTweens)
	end)

	-- Marker 0.00s: RiftOpen
	fireMarker("RiftOpen")
	setHunterPose(POSE_MYSTERY_GUARD, 0.22)
	AudioController:Play2D("LandRumble", 0.72, 0.7)
	AudioController:Play2D("WindWhoosh", 0.85, 0.55)
	trackTween(TweenService:Create(cc, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TintColor = Color3.fromRGB(218, 198, 255),
		Saturation = 0.22,
		Contrast = 0.14,
		Brightness = -0.05,
	}))
	trackTween(TweenService:Create(bloom, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Intensity = 0.72,
		Size = 32,
		Threshold = 0.92,
	}))

	while elapsed < DURATION and not skipRequested and not abortRequested do
		local dt = RunService.RenderStepped:Wait()
		if skipRequested or abortRequested then
			break
		end
		if RunService:IsStudio() and studioPaused then
			startedAt += dt
			continue
		end
		elapsed = math.min(DURATION, os.clock() - startedAt)

		-- Marker 0.60s: AnomalyBanner
		if elapsed >= 0.60 and not markerSet["AnomalyBanner"] then
			fireMarker("AnomalyBanner")
			anomalyBanner.Visible = true
			trackTween(
				TweenService:Create(
					anomalyBanner,
					TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{
						Position = UDim2.fromScale(0.5, 0.115),
					}
				)
			)
			AudioController:Play2D("DiceRoll", 0.75, 0.65)
		end

		-- Marker 2.60s: PortalDescent
		if elapsed >= 2.60 and not markerSet["PortalDescent"] then
			fireMarker("PortalDescent")
			setMonsterVisible(true)
			setHunterPose(POSE_MYSTERY_BRACE, 0.35)
			AudioController:Play2D("WindWhoosh", 1.1, 0.6)
		end

		-- Marker 4.60s: AwakenCoil
		if elapsed >= 4.60 and not markerSet["AwakenCoil"] then
			fireMarker("AwakenCoil")
			AudioController:Play2D("EggCrack", 0.85, 0.6)
			lastChimeAt = elapsed
		end

		-- Marker 5.85s: AwakenRoar (3-Frame Impact Flash + Dimensional Shatter + True Form Reveal)
		if elapsed >= 5.85 and not markerSet["AwakenRoar"] then
			fireMarker("AwakenRoar")
			anomalyBanner.Visible = false
			revealTrueMonster()
			setHunterPose(POSE_MYSTERY_VICTORY, 0.28)
			vfxStage:TriggerShatter(spot + Vector3.new(0, hipHeight + 0.8, 0))
			AudioController:Play2D("HeroLand", 0.92, 0.95)
			AudioController:Play2D("RewardFanfare", 1.05, 0.92)
			VFXController:ShakeCamera(0.45, 0.14)
			trackTween(TweenService:Create(cc, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TintColor = Color3.fromRGB(246, 238, 255),
				Saturation = 0.14,
				Contrast = 0.08,
				Brightness = 0.02,
			}))
		end

		-- Marker 6.20s: TitleSlam
		if elapsed >= 6.20 and not markerSet["TitleSlam"] then
			fireMarker("TitleSlam")
			titleCard.Visible = true
			titleScale.Scale = 0.28
			trackTween(
				TweenService:Create(titleScale, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Scale = 1.0,
				})
			)
		end

		-- Marker 7.60s: ShowcaseOrbit
		if elapsed >= 7.60 and not markerSet["ShowcaseOrbit"] then
			fireMarker("ShowcaseOrbit")
		end

		-- =====================================================================
		-- FRAME-BY-FRAME VFX, MONSTER ANIMATION & CAMERA CHOREOGRAPHY
		-- =====================================================================
		local groundY = opts.GroundY
		local monsterTargetY = groundY + hipHeight

		if elapsed < 2.60 then
			-- ACT 1: Dimensional Rift Opens Overhead (0.00s -> 2.60s)
			local u = elapsed / 2.60
			local riftInt = easeOutCubic(math.clamp(elapsed / 1.15, 0, 1))
			vfxStage:UpdateRift(elapsed, riftInt)

			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				local camPos = hunterSpot
					+ facingDir * (6.5 - 2.2 * u)
					+ rightDir * (4.6 - 1.4 * u)
					+ Vector3.new(0, 1.2 + u * 2.0, 0)
				local lookPt = spot + Vector3.new(0, 12.0 + 7.2 * easeInOutSine(u), 0)
				local dutch = math.rad(-8 * (1 - u * 0.45))
				cam.CFrame = CFrame.lookAt(camPos, lookPt) * CFrame.Angles(0, 0, dutch)
				cam.Focus = CFrame.new(lookPt)
				cam.FieldOfView = 62 - 6 * easeInOutSine(u)
			end
		elseif elapsed < 4.60 then
			-- ACT 2: Astral Cocoon Descent (2.60s -> 4.60s)
			local u = (elapsed - 2.60) / 2.00
			local descEase = easeInOutSine(u)
			local curY = (groundY + 18.0) + (monsterTargetY - (groundY + 18.0)) * descEase
			local mPos = Vector3.new(spot.X, curY, spot.Z)

			mysteryModel:PivotTo(CFrame.new(mPos) * monsterFacingCF)
			applyMonsterAnimPose(motors, "Descent", u, elapsed)
			vfxStage:UpdateRift(elapsed, 1.0)
			vfxStage:UpdateDescent(mPos, math.clamp(u * 2.2, 0.25, 1.0), 0, elapsed)

			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				local orbitAng = baseYaw - math.rad(28) + math.rad(145) * descEase
				local radius = math.max(15.5, modelRadius * 2.6 + 8.5)
				local camH = 5.5 + (1 - descEase) * 8.5
				local camPos = Vector3.new(
					spot.X + math.sin(orbitAng) * radius,
					groundY + camH,
					spot.Z + math.cos(orbitAng) * radius
				)
				cam.CFrame = CFrame.lookAt(camPos, mPos + Vector3.new(0, 0.6, 0))
				cam.Focus = CFrame.new(mPos)
				cam.FieldOfView = 56
			end
		elseif elapsed < 5.85 then
			-- ACT 3: Awaken Coil & Tight Dramatic Push-In (4.60s -> 5.85s)
			local u = (elapsed - 4.60) / 1.25
			local coilEase = easeInOutSine(u)
			local mPos = Vector3.new(spot.X, monsterTargetY, spot.Z)

			mysteryModel:PivotTo(CFrame.new(mPos) * monsterFacingCF)
			applyMonsterAnimPose(motors, "Coil", u, elapsed)
			vfxStage:UpdateRift(elapsed, 1.0 + coilEase * 0.2)
			vfxStage:UpdateDescent(mPos, 1.0, coilEase, elapsed)

			if elapsed - lastChimeAt >= 0.34 then
				lastChimeAt = elapsed
				AudioController:Play2D("DiceRoll", 1.0 + u * 0.65, 0.45)
			end

			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				local radius = math.max(11.0, modelRadius * 2.1 + 4.5) * (1 - coilEase * 0.34)
				local ang = baseYaw + math.rad(117) - math.rad(92) * coilEase
				local shake = Vector3.new(math.sin(elapsed * 48), math.cos(elapsed * 53), 0) * (0.12 * coilEase)
				local camPos = Vector3.new(
					spot.X + math.sin(ang) * radius,
					monsterTargetY + 1.8 - 0.6 * coilEase,
					spot.Z + math.cos(ang) * radius
				) + shake
				local lookPt = mPos + Vector3.new(0, 0.8, 0)
				cam.CFrame = CFrame.lookAt(camPos, lookPt)
				cam.Focus = CFrame.new(lookPt)
				cam.FieldOfView = 56 - 18 * coilEase
			end
		elseif elapsed < 7.60 then
			-- ACT 4: Impact Flash + Shatter + Awakening Roar + Title Slam (5.85s -> 7.60s)
			local u = (elapsed - 5.85) / 1.75
			local sinceHit = elapsed - 5.85

			-- 3-Frame Graphic Impact Flash (0.00-0.10s) -> fast smooth glow decay (0.10-0.36s)
			if sinceHit < 0.033 then
				flashLayer.BackgroundColor3 = Color3.fromRGB(16, 8, 36)
				flashLayer.BackgroundTransparency = 0.08
			elseif sinceHit < 0.068 then
				flashLayer.BackgroundColor3 = Color3.new(1, 1, 1)
				flashLayer.BackgroundTransparency = 0.05
			elseif sinceHit < 0.105 then
				flashLayer.BackgroundColor3 = Color3.fromRGB(186, 112, 255)
				flashLayer.BackgroundTransparency = 0.22
			else
				local decay = math.clamp((sinceHit - 0.105) / 0.28, 0, 1)
				flashLayer.BackgroundColor3 = Color3.new(1, 1, 1)
				flashLayer.BackgroundTransparency = math.clamp(0.22 + decay * 0.78, 0.22, 1)
			end

			local mPos = Vector3.new(spot.X, monsterTargetY, spot.Z)
			mysteryModel:PivotTo(CFrame.new(mPos) * monsterFacingCF)
			applyMonsterAnimPose(motors, "Roar", u, elapsed)
			vfxStage:UpdateRift(elapsed, math.max(0.25, 1.0 - u * 0.75))
			vfxStage:UpdateShowcase(mPos + Vector3.new(0, 0.8, 0), elapsed, dt)

			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				local pullEase = easeOutCubic(math.clamp(u / 0.55, 0, 1))
				local radius = math.max(12.0, modelRadius * 2.3 + 5.8) * (0.72 + 0.32 * pullEase)
				local ang = baseYaw + math.rad(25 - 40 * easeInOutSine(u))
				local camPos = Vector3.new(
					spot.X + math.sin(ang) * radius,
					monsterTargetY + 1.4 + 2.2 * pullEase,
					spot.Z + math.cos(ang) * radius
				)
				local lookPt = mPos + Vector3.new(0, 1.1, 0)
				cam.CFrame = CFrame.lookAt(camPos, lookPt)
				cam.Focus = CFrame.new(lookPt)
				cam.FieldOfView = 38 + 14 * pullEase
			end
		else
			-- ACT 5: Heroic 360° Showcase Orbit & Smooth Fade Out (7.60s -> 10.00s)
			flashLayer.BackgroundTransparency = 1
			local u = (elapsed - 7.60) / 2.40
			local mPos = Vector3.new(spot.X, monsterTargetY, spot.Z)
			mysteryModel:PivotTo(CFrame.new(mPos) * monsterFacingCF)
			applyMonsterAnimPose(motors, "Showcase", u, elapsed)
			vfxStage:UpdateRift(elapsed, math.max(0.05, 0.25 * (1 - u)))
			vfxStage:UpdateShowcase(mPos + Vector3.new(0, 0.8, 0), elapsed, dt)

			if cam then
				cam.CameraType = Enum.CameraType.Scriptable
				local startAng = baseYaw - math.rad(15)
				local orbitAng = startAng + u * math.pi * 2
				local radius = math.max(13.0, modelRadius * 2.45 + 6.4)
				local camPos = Vector3.new(
					spot.X + math.sin(orbitAng) * radius,
					monsterTargetY + 3.2 + math.sin(u * math.pi) * 1.4,
					spot.Z + math.cos(orbitAng) * radius
				)
				local lookPt = mPos + Vector3.new(0, 0.9, 0)
				cam.CFrame = CFrame.lookAt(camPos, lookPt)
				cam.Focus = CFrame.new(lookPt)
				cam.FieldOfView = 52 - 2 * u
			end

			-- Smooth dark fade at 9.55s -> 10.00s for seamless handoff to runOutro
			if elapsed >= 9.55 then
				local f = math.clamp((elapsed - 9.55) / 0.45, 0, 1)
				fadeOverlay.BackgroundTransparency = 1 - f
			end
		end
	end

	fireMarker("Recover")
	local totalElapsed = os.clock() - startedAt
	local completedNormally = not skipRequested and not abortRequested
	local peakParticles = vfxStage:GetEstimatedPeakParticles()

	-- Restore camera & clean up all temporary Lighting, VFX, Monster, Hunter Pose, and UI
	maid:DoCleaning()
	if cam then
		cam.CameraType = savedCamType
		cam.FieldOfView = savedFOV
		cam.Focus = savedCamFocus
		if savedCamType == Enum.CameraType.Scriptable then
			cam.CFrame = savedCamCF
		end
	end

	-- Single idempotent commit latch (fires once whether natural finish, Skip, or Abort)
	commitOnce()

	lastRunInfo = {
		SpeciesId = result.SpeciesId,
		Duration = totalElapsed,
		TargetDuration = DURATION,
		CompletedNormally = completedNormally,
		Skipped = skipRequested,
		PeakParticles = peakParticles,
		MarkersFired = markersFired,
	}

	playing = false
	skipRequested = false
	abortRequested = false

	return completedNormally
end

return MysteryCutscene
