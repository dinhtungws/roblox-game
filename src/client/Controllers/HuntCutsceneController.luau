--!strict

-- =============================================================================
-- PHASE 4 CUTSCENE TUNING CONSTANTS (Edit these directly to tune feel!)
-- =============================================================================
local DIRECT_FLIGHT_SPEED = 135 -- Studs/sec along direct spline to furthest unlocked biome
local CAMERA_OFFSET = Vector3.new(0, 26, 30) -- High downward angle behind & above summoned land platform
local SLASH_ANIM_ID = "" -- Paste rbxassetid://... (markers "Hit", "Kill"); "" uses Motor6D/AnimationConstraint fallback

local LAND_DURATION = 0.22
local SLASH_FRONT_BIAS = 0.58
local SLASH_CLEARANCE = 1.9

-- Project each visible oriented box onto the approach axis. Ignore high horns and
-- off-axis tails so the blade still reaches the near surface of the body.
local function slashSurface(model: Model?, center: Vector3, approach: Vector3, ground: number): Vector3
	local side = approach:Cross(Vector3.yAxis)
	local depth = 0
	if model then
		for _, part in model:GetDescendants() do
			if not part:IsA("BasePart") or part.Transparency >= 0.95 then
				continue
			end
			local cf, half = part.CFrame, part.Size * 0.5
			local function extent(axis: Vector3): number
				local d = cf:VectorToObjectSpace(axis)
				return math.abs(d.X) * half.X + math.abs(d.Y) * half.Y + math.abs(d.Z) * half.Z
			end
			local delta = part.Position - center
			local height = extent(Vector3.yAxis)
			if
				part.Position.Y - height <= ground + 6
				and part.Position.Y + height >= ground + 0.5
				and math.abs(delta:Dot(side)) <= extent(side) + SLASH_CLEARANCE
			then
				depth = math.max(depth, delta:Dot(approach) + extent(approach))
			end
		end
	end
	return Vector3.new(center.X, math.clamp(center.Y, ground + 1.6, ground + 3.5), center.Z) + approach * depth
end
local BIOME_WAYPOINTS_FOLDER = workspace:WaitForChild("BiomeWaypoints")
local SHOW_REWARD_REVEAL = true -- Toggle Egg Hatch Cutscene reveal

-- =============================================================================
-- HuntCutsceneController (Phase 4 — 8-State Hunting Zone Cutscene Machine)
--   States: Idle -> Summoning -> Flying -> Selecting -> JumpDown -> Slash -> Reward -> Outro
--   Always restores camera, character movement, HUD, and server reservation on death/leave/skip!
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local ShopConfig = require(Config:WaitForChild("RobuxShop"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local CutsceneTimings = require(Config:WaitForChild("CutsceneTimings"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Spline = require(Shared:WaitForChild("Spline"))
local Types = require(Shared:WaitForChild("Types"))
local Maid = require(Shared:WaitForChild("Maid"))
local VoxelPlatform = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelPlatform"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local WeaponMotion = require(Config:WaitForChild("WeaponMotion"))
local ProceduralAnim = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("ProceduralAnim"))
local DiceRush = require(script.Parent.Parent.Modules.DiceRush)
local diceOptions: Frame? = nil
local savedHUD = true
local EggHatchCutscene = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("EggHatchCutscene"))
local BlizzardShatterCutscene =
	require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("BlizzardShatterCutscene"))
local MysteryCutscene = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("MysteryCutscene"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local CharacterAnimationController = require(script.Parent:WaitForChild("CharacterAnimationController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local MonsterAnimatorController = require(script.Parent:WaitForChild("MonsterAnimatorController"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))
local TrainingController = require(script.Parent:WaitForChild("TrainingController"))

export type CutsceneState = "Idle" | "Summoning" | "Flying" | "Selecting" | "JumpDown" | "Slash" | "Reward" | "Outro"

local HuntCutsceneController = {
	Name = "HuntCutsceneController",
}

local localPlayer = Players.LocalPlayer
local persistentMaid = Maid.new()
local cutsceneMaid = Maid.new()

local state: CutsceneState = "Idle"
local sessionToken = 0
local activeSessionId: string? = nil
local activeEnterPayload: Types.EnterHuntPayload? = nil
local activePlatform: Model? = nil
local activeBiomeOrder = 1
local waitingServerApproval = false
local skipTourRequested = false
local skipRevealRequested = false

-- Selecting free-flight camera/hover controls
local lookYaw = 0
local lookPitch = math.rad(-42)
local currentFreePlatPos: Vector3? = nil
local lastServerSyncAt = 0
local lastBarrierBuzzAt = 0
local hoverTargetModel: Model? = nil
local hoverHighlight: Highlight? = nil
local hoverDisabledOutline: Highlight? = nil
local hoverLabel: TextLabel? = nil
local hoverLabelStroke: UIStroke? = nil
local hoverLabelBaseY = 2.6
local hoverLabelStartedAt = 0
local savedWalkSpeed = 16
local savedJumpPower = 50
local savedFOV = 70
local savedCameraType = Enum.CameraType.Custom
local savedSubject: (Humanoid | BasePart)? = nil
local savedCameraFrame = CFrame.identity
local savedFocus = CFrame.identity

-- Client-side locked biome energy wall + fog models (keyed by BiomeId) + sliding gradual open edge wall
local lockedWallModels: { [string]: Model } = {}
local lockedWallFolder: Folder? = nil
local slidingEdgeWallModel: Model? = nil
local slidingEdgeReqLabel: TextLabel? = nil
local slidingEdgeSubLabel: TextLabel? = nil
local slidingEdgeZ: number? = nil

-- UI References
local cutsceneGui: ScreenGui? = nil
local topLetterbox: Frame? = nil
local botLetterbox: Frame? = nil
local biomeBanner: Frame? = nil
local biomeBannerTitle: TextLabel? = nil
local biomeBannerSub: TextLabel? = nil
local skipBtn: TextButton? = nil
local flightExitBtn: TextButton? = nil
local flightHintPill: Frame? = nil
local flightHintLbl: TextLabel? = nil
local lockedCursorFrame: Frame? = nil
local lockedCursorActive = false
local selectHud: Frame? = nil
local selectBiomeTitle: TextLabel? = nil
local luckyToggleLbl: TextLabel? = nil
local snowFadeOverlay: Frame? = nil
local snowFlakes: { Frame } = {}
local altHoldDir = 0
local shiftLocked = false
local function releaseFlightLock()
	cutsceneMaid:Set("FlightLock", nil)
end

local function setState(nextState: CutsceneState)
	if nextState ~= "Selecting" then
		releaseFlightLock()
	end
	state = nextState
	localPlayer:SetAttribute("HuntState", nextState)
end

function HuntCutsceneController:GetState(): CutsceneState
	return state
end

local function isTokenAlive(token: number): boolean
	return token == sessionToken and state ~= "Idle"
end

local function setLetterbox(open: boolean)
	if not topLetterbox or not botLetterbox then
		return
	end
	local ti = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(topLetterbox, ti, {
		Size = if open then UDim2.fromScale(1, 0.095) else UDim2.fromScale(1, 0),
	}):Play()
	TweenService:Create(botLetterbox, ti, {
		Size = if open then UDim2.fromScale(1, 0.095) else UDim2.fromScale(1, 0),
	}):Play()
end

local function showBiomeBanner(biome: BiomesConfig.BiomeConfig, playerRange: number)
	if not biomeBanner or not biomeBannerTitle or not biomeBannerSub then
		return
	end
	biomeBannerTitle.Text = string.upper(biome.Name)
	biomeBannerTitle.TextColor3 = biome.BannerColor
	if playerRange >= biome.RequiredRange then
		biomeBannerSub.Text = "UNLOCKED • READY TO HUNT"
		biomeBannerSub.TextColor3 = UITheme.Colors.GreenLight
	else
		biomeBannerSub.Text = `MAX RANGE • REQUIRES {NumberFormat.Range(biome.RequiredRange)}`
		biomeBannerSub.TextColor3 = UITheme.Colors.RedLight
	end

	biomeBanner.Visible = true
	biomeBanner.Position = UDim2.new(0.5, 0, 0.14, -36)
	biomeBanner.BackgroundTransparency = 0.12
	TweenService:Create(biomeBanner, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.14),
	}):Play()

	local capturedToken = sessionToken
	task.delay(1.85, function()
		if capturedToken == sessionToken and biomeBanner and state == "Flying" then
			TweenService:Create(biomeBanner, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0.14, -44),
			}):Play()
		end
	end)
end

local function isMonsterLockedForPlayer(monsterModel: Model, playerRange: number): boolean
	local biomeId = monsterModel:GetAttribute("BiomeId") :: string?
	local biomeCfg = if biomeId then BiomesConfig.Get(biomeId) else nil
	if biomeCfg and playerRange < biomeCfg.UnlockRange then
		return true
	end
	local primary = monsterModel.PrimaryPart
	local monsterZ = if primary then primary.Position.Z else monsterModel:GetPivot().Position.Z
	return monsterZ < BiomesConfig.GetMinAllowedZ(playerRange) - 2
end

local function setLockedCursorVisible(visible: boolean, screenPos: Vector2?)
	if lockedCursorFrame then
		lockedCursorFrame.Visible = visible
		if visible and screenPos then
			lockedCursorFrame.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
		end
	end
	if lockedCursorActive ~= visible then
		lockedCursorActive = visible
		UserInputService.MouseIconEnabled = not (visible or shiftLocked)
	end
end

local function clearHoverDecor()
	if hoverHighlight then
		hoverHighlight:Destroy()
		hoverHighlight = nil
	end
	if hoverDisabledOutline then
		if hoverDisabledOutline.Parent then
			hoverDisabledOutline.Enabled = true
		end
		hoverDisabledOutline = nil
	end
	if hoverLabel then
		hoverLabel.Visible = false
	end
	hoverTargetModel = nil
	setLockedCursorVisible(false, nil)
end

local function updateHoverLabelPosition()
	local target = hoverTargetModel
	local lbl = hoverLabel
	if not (target and target.Parent and lbl and lbl.Visible) then
		return
	end
	local primary = target.PrimaryPart
	local cam = Workspace.CurrentCamera
	if not (primary and cam) then
		lbl.Visible = false
		return
	end
	local worldPos = primary.Position + Vector3.new(0, hoverLabelBaseY, 0)
	local vp, onScreen = cam:WorldToViewportPoint(worldPos)
	if not onScreen or vp.Z <= 0 then
		lbl.Visible = false
		return
	end
	local vpSize = cam.ViewportSize
	if vpSize.X <= 0 or vpSize.Y <= 0 then
		return
	end
	local t = math.clamp((os.clock() - hoverLabelStartedAt) / 0.15, 0, 1)
	local liftPx = 13 + 10 * (1 - (1 - t) * (1 - t))
	lbl.Position = UDim2.new(vp.X / vpSize.X, 0, vp.Y / vpSize.Y, -liftPx)
end

local function applyHoverDecor(monsterModel: Model, playerRange: number, screenPos: Vector2?)
	-- Monsters in not-yet-open areas cannot be highlighted or labeled: show locked cursor only!
	if isMonsterLockedForPlayer(monsterModel, playerRange) then
		clearHoverDecor()
		setLockedCursorVisible(true, screenPos)
		return
	end
	setLockedCursorVisible(false, nil)

	if hoverTargetModel == monsterModel then
		updateHoverLabelPosition()
		return
	end
	clearHoverDecor()
	hoverTargetModel = monsterModel
	MonsterAnimatorController:TriggerPanic(monsterModel, 0.78)

	local speciesName = (monsterModel:GetAttribute("SpeciesName") :: string?) or "Wild Monster"
	local rarityId = ((monsterModel:GetAttribute("Rarity") :: string?) or "Common") :: RaritiesConfig.RarityId
	local reservedBy = (monsterModel:GetAttribute("ReservedByUserId") :: number?) or 0

	local rarity = RaritiesConfig.Get(rarityId)
	local taken = reservedBy ~= 0 and reservedBy ~= localPlayer.UserId
	local accentColor = if taken then UITheme.Colors.RedLight else rarity.PrimaryColor

	-- Temporarily mute the default black cartoon outline so the rarity hover outline renders deterministically
	local existingOutline = monsterModel:FindFirstChild("CartoonOutline")
	if existingOutline and existingOutline:IsA("Highlight") and existingOutline.Enabled then
		existingOutline.Enabled = false
		hoverDisabledOutline = existingOutline
	end

	-- Clean outline-only Highlight (nothing covers or obscures the monster)
	local hl = Instance.new("Highlight")
	hl.Name = "HuntHoverHighlight"
	hl.Adornee = monsterModel
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.FillTransparency = 1
	hl.OutlineColor = accentColor
	hl.OutlineTransparency = 0
	hl.Parent = monsterModel
	hoverHighlight = hl

	local tag = monsterModel:FindFirstChild("HuntRarity")
	hoverLabelBaseY = if tag and tag:IsA("BillboardGui")
		then tag.StudsOffsetWorldSpace.Y
		else monsterModel:GetExtentsSize().Y * 0.5 + 2.1
	hoverLabelStartedAt = os.clock()

	if hoverLabel and hoverLabelStroke then
		hoverLabel.Text = speciesName
		hoverLabel.TextColor3 = accentColor
		hoverLabel.TextTransparency = 1
		hoverLabelStroke.Transparency = 1
		hoverLabel.Visible = true
		updateHoverLabelPosition()

		local fadeTi = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(hoverLabel, fadeTi, { TextTransparency = 0 }):Play()
		TweenService:Create(hoverLabelStroke, fadeTi, { Transparency = 0 }):Play()
	end
end

-- Character rides rigidly via CharacterAnimationController's PlatformRideWeld (WeldConstraint -> PlatformPivot),
-- so platform:PivotTo() moves the hero atomically with zero air-fall state or foot sliding.
local function updateHeroPlatformVelocity(worldVel: Vector3, forwardVec: Vector3, rightVec: Vector3)
	CharacterAnimationController:UpdatePlatformVelocity(worldVel, forwardVec, rightVec)
end

local function setPlatformFlightFX(platform: Model, enabled: boolean)
	for _, desc in platform:GetDescendants() do
		if desc:IsA("ParticleEmitter") or desc:IsA("Trail") then
			desc.Enabled = enabled
		end
	end
end

local function getLivePlayerRange(): number
	local data = StateController:GetData()
	if data then
		return data.Range
	end
	if activeEnterPayload then
		return activeEnterPayload.PlayerRange
	end
	return 0
end

local function ensureLockedWallFolder(): Folder
	if lockedWallFolder and lockedWallFolder.Parent then
		return lockedWallFolder
	end
	local existing = Workspace:FindFirstChild("LockedBiomeBarriers")
	if existing and existing:IsA("Folder") then
		existing:ClearAllChildren()
		lockedWallFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "LockedBiomeBarriers"
	f.Parent = Workspace
	lockedWallFolder = f
	return f
end

local function buildLockedBiomeWall(biome: BiomesConfig.BiomeConfig): Model
	local folder = ensureLockedWallFolder()
	local wallModel = Instance.new("Model")
	wallModel.Name = `LockedWall_{biome.Id}`
	wallModel:SetAttribute("BiomeId", biome.Id)
	wallModel.Parent = folder

	local barrierZ = BiomesConfig.GetBarrierZ(biome)
	local groundY = biome.CenterPosition.Y
	local wallW = biome.BoundsSize.X + 16
	local wallH = 76
	local wallCenter = Vector3.new(0, groundY + wallH * 0.5 - 2, barrierZ)
	local barrierCol = Color3.fromRGB(255, 64, 96):Lerp(biome.BannerColor, 0.35)

	-- 1. Main glowing ForceField energy curtain spanning the corridor
	local curtain = Instance.new("Part")
	curtain.Name = "EnergyCurtain"
	curtain.Size = Vector3.new(wallW, wallH, 2.4)
	curtain.CFrame = CFrame.new(wallCenter)
	curtain.Color = barrierCol
	curtain.Material = Enum.Material.ForceField
	curtain.Transparency = 0.22
	curtain.Anchored = true
	curtain.CanCollide = false
	curtain.CanQuery = false
	curtain.CanTouch = false
	curtain.CastShadow = false
	curtain.Parent = wallModel
	wallModel.PrimaryPart = curtain

	-- 2. Horizontal neon energy beams across the wall for readability
	for i = 1, 3 do
		local beamY = groundY + i * 20
		local beam = Instance.new("Part")
		beam.Name = `EnergyBeam_{i}`
		beam.Size = Vector3.new(wallW, 1.4, 3.0)
		beam.CFrame = CFrame.new(0, beamY, barrierZ)
		beam.Color = Color3.fromRGB(255, 118, 138)
		beam.Material = Enum.Material.Neon
		beam.Transparency = 0.28
		beam.Anchored = true
		beam.CanCollide = false
		beam.CanQuery = false
		beam.CanTouch = false
		beam.CastShadow = false
		beam.Parent = wallModel
	end

	-- 3. Flanking glowing barrier pylons on East/West walls
	for _, side in { -1, 1 } do
		local pylon = Instance.new("Part")
		pylon.Name = `WallPylon_{side}`
		pylon.Size = Vector3.new(6, wallH + 6, 6)
		pylon.CFrame = CFrame.new(side * (wallW * 0.5), wallCenter.Y, barrierZ)
		pylon.Color = Color3.fromRGB(255, 76, 102)
		pylon.Material = Enum.Material.Neon
		pylon.Transparency = 0.15
		pylon.Anchored = true
		pylon.CanCollide = false
		pylon.CanQuery = false
		pylon.CanTouch = false
		pylon.Parent = wallModel
	end

	-- 4. Volumetric fog slabs + swirling mist behind the energy wall obscuring locked biome
	local fogSlab = Instance.new("Part")
	fogSlab.Name = "LockedFogBank"
	fogSlab.Size = Vector3.new(wallW + 12, wallH * 0.9, 24)
	fogSlab.CFrame = CFrame.new(0, groundY + wallH * 0.42, barrierZ - 14)
	fogSlab.Color = biome.AtmosphereColor:Lerp(Color3.fromRGB(26, 22, 48), 0.55)
	fogSlab.Material = Enum.Material.SmoothPlastic
	fogSlab.Transparency = 0.34
	fogSlab.Anchored = true
	fogSlab.CanCollide = false
	fogSlab.CanQuery = false
	fogSlab.CanTouch = false
	fogSlab.CastShadow = false
	fogSlab.Parent = wallModel

	local mist = Instance.new("ParticleEmitter")
	mist.Name = "BarrierFog"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(barrierCol, Color3.fromRGB(36, 28, 62))
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 10),
		NumberSequenceKeypoint.new(0.5, 20),
		NumberSequenceKeypoint.new(1, 24),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.52),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(2.2, 3.8)
	mist.Rate = 28
	mist.Speed = NumberRange.new(2, 5)
	mist.SpreadAngle = Vector2.new(35, 35)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Parent = fogSlab

	-- 5. Crisp Lock Sign + "Requires <Range> Range" label facing the player (elevated cleanly above sliding open-edge sign)
	local signAnchor = Instance.new("Part")
	signAnchor.Name = "LockSignAnchor"
	signAnchor.Size = Vector3.new(2, 2, 2)
	signAnchor.CFrame = CFrame.new(0, groundY + 32, barrierZ + 3.0)
	signAnchor.Transparency = 1
	signAnchor.Anchored = true
	signAnchor.CanCollide = false
	signAnchor.CanQuery = false
	signAnchor.CanTouch = false
	signAnchor.Parent = wallModel

	local bb = Instance.new("BillboardGui")
	bb.Name = "LockBanner"
	bb.Adornee = signAnchor
	bb.Size = UDim2.fromScale(44, 18)
	bb.MaxDistance = 360
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = signAnchor

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
	panel.BackgroundTransparency = 0.14
	panel.BorderSizePixel = 0
	panel.Parent = bb
	UITheme.AddCorner(panel, 16)
	UITheme.AddStroke(panel, Color3.fromRGB(255, 86, 108), 4, Enum.ApplyStrokeMode.Border)

	-- Vector padlock badge drawn cleanly in UI (never relies on emoji font fallback!)
	local lockBadge = Instance.new("Frame")
	lockBadge.Name = "LockIcon"
	lockBadge.Size = UDim2.fromScale(0.14, 0.44)
	lockBadge.Position = UDim2.fromScale(0.5, 0.08)
	lockBadge.AnchorPoint = Vector2.new(0.5, 0)
	lockBadge.BackgroundTransparency = 1
	lockBadge.Parent = panel

	local shackle = Instance.new("Frame")
	shackle.Size = UDim2.fromScale(0.62, 0.52)
	shackle.Position = UDim2.fromScale(0.5, 0.04)
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.BackgroundTransparency = 1
	shackle.Parent = lockBadge
	UITheme.AddCorner(shackle, 999)
	UITheme.AddStroke(shackle, UITheme.Colors.GoldLight, 4, Enum.ApplyStrokeMode.Border)

	local lockBody = Instance.new("Frame")
	lockBody.Size = UDim2.fromScale(0.86, 0.58)
	lockBody.Position = UDim2.fromScale(0.5, 0.42)
	lockBody.AnchorPoint = Vector2.new(0.5, 0)
	lockBody.BackgroundColor3 = UITheme.Colors.GoldMain
	lockBody.BorderSizePixel = 0
	lockBody.ZIndex = 3
	lockBody.Parent = lockBadge
	UITheme.AddCorner(lockBody, 6)
	UITheme.AddStroke(lockBody, UITheme.Colors.DarkOutline, 2.5, Enum.ApplyStrokeMode.Border)

	local keyhole = Instance.new("Frame")
	keyhole.Size = UDim2.fromScale(0.24, 0.44)
	keyhole.Position = UDim2.fromScale(0.5, 0.5)
	keyhole.AnchorPoint = Vector2.new(0.5, 0.5)
	keyhole.BackgroundColor3 = UITheme.Colors.DarkOutline
	keyhole.BorderSizePixel = 0
	keyhole.ZIndex = 4
	keyhole.Parent = lockBody
	UITheme.AddCorner(keyhole, 999)

	local biomeLbl = UITheme.CreateChunkyLabel(
		panel,
		"BiomeName",
		string.upper(biome.Name),
		biome.BannerColor,
		UITheme.Colors.DarkOutline,
		3
	)
	biomeLbl.Size = UDim2.fromScale(0.92, 0.22)
	biomeLbl.Position = UDim2.fromScale(0.5, 0.54)
	biomeLbl.AnchorPoint = Vector2.new(0.5, 0)

	local reqText = `Requires {NumberFormat.Abbreviate(biome.RequiredRange)} Range`
	local reqLbl =
		UITheme.CreateChunkyLabel(panel, "ReqText", reqText, UITheme.Colors.White, UITheme.Colors.DarkOutline, 3)
	reqLbl.Size = UDim2.fromScale(0.92, 0.22)
	reqLbl.Position = UDim2.fromScale(0.5, 0.76)
	reqLbl.AnchorPoint = Vector2.new(0.5, 0)

	return wallModel
end

local function animateWallUnlock(wallModel: Model, biome: BiomesConfig.BiomeConfig)
	local primary = wallModel.PrimaryPart
	if primary then
		VFXController:SpawnHitSparks(primary.Position, UITheme.Colors.GoldLight, 32)
	end
	AudioController:Play2D("RewardFanfare", 1.15)
	StateController.ToastReceived:Fire(`UNLOCKED {string.upper(biome.Name)}!`, biome.BannerColor)

	for _, desc in wallModel:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Color = UITheme.Colors.GoldLight
			TweenService:Create(desc, TweenInfo.new(0.65, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
				Transparency = 1,
				CFrame = desc.CFrame * CFrame.new(0, 26, 0),
			}):Play()
		elseif desc:IsA("ParticleEmitter") or desc:IsA("BillboardGui") then
			desc.Enabled = false
		end
	end

	task.delay(0.72, function()
		if wallModel.Parent then
			wallModel:Destroy()
		end
	end)
end

local function flashLockedWall(biomeId: string)
	local wallModel = lockedWallModels[biomeId]
	if not wallModel then
		return
	end
	local curtain = wallModel:FindFirstChild("EnergyCurtain")
	if curtain and curtain:IsA("BasePart") then
		curtain.Transparency = 0.04
		TweenService:Create(curtain, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 0.22,
		}):Play()
	end
end

local function buildSlidingOpenEdgeWall(edge: BiomesConfig.SlidingEdgeState): Model
	local folder = ensureLockedWallFolder()
	local wallModel = Instance.new("Model")
	wallModel.Name = "SlidingOpenEdgeWall"
	wallModel.Parent = folder

	local biome = edge.Biome
	local edgeZ = edge.EdgeZ
	local groundY = BiomesConfig.GetGroundYAtZ(edgeZ)
	local wallW = biome.BoundsSize.X + 8
	local wallH = 62
	local centerY = groundY + wallH * 0.5 - 2
	local softCol = biome.AccentColor:Lerp(Color3.fromRGB(116, 232, 255), 0.5)

	-- Soft translucent energy curtain sliding outward as Range grows
	local curtain = Instance.new("Part")
	curtain.Name = "EdgeCurtain"
	curtain.Size = Vector3.new(wallW, wallH, 1.8)
	curtain.CFrame = CFrame.new(0, centerY, edgeZ)
	curtain.Color = softCol
	curtain.Material = Enum.Material.ForceField
	curtain.Transparency = 0.36
	curtain.Anchored = true
	curtain.CanCollide = false
	curtain.CanQuery = false
	curtain.CanTouch = false
	curtain.CastShadow = false
	curtain.Parent = wallModel
	wallModel.PrimaryPart = curtain

	-- Soft volumetric mist bank immediately behind the open edge
	local fogBank = Instance.new("Part")
	fogBank.Name = "EdgeFogBank"
	fogBank.Size = Vector3.new(wallW, wallH * 0.85, 16)
	fogBank.CFrame = CFrame.new(0, groundY + wallH * 0.40, edgeZ - 9)
	fogBank.Color = biome.AtmosphereColor:Lerp(Color3.fromRGB(190, 234, 255), 0.35)
	fogBank.Material = Enum.Material.SmoothPlastic
	fogBank.Transparency = 0.56
	fogBank.Anchored = true
	fogBank.CanCollide = false
	fogBank.CanQuery = false
	fogBank.CanTouch = false
	fogBank.CastShadow = false
	fogBank.Parent = wallModel

	local mist = Instance.new("ParticleEmitter")
	mist.Name = "EdgeMist"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(softCol, Color3.fromRGB(220, 245, 255))
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 8),
		NumberSequenceKeypoint.new(0.5, 16),
		NumberSequenceKeypoint.new(1, 20),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(2.0, 3.4)
	mist.Rate = 22
	mist.Speed = NumberRange.new(1.5, 4.0)
	mist.SpreadAngle = Vector2.new(30, 30)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Parent = fogBank

	-- Soft glowing floor + mid guide bars
	for i = 1, 2 do
		local bar = Instance.new("Part")
		bar.Name = `EdgeGuide_{i}`
		bar.Size = Vector3.new(wallW, 1.0, 2.2)
		bar.CFrame = CFrame.new(0, groundY + (if i == 1 then 1.2 else 22), edgeZ)
		bar.Color = softCol
		bar.Material = Enum.Material.Neon
		bar.Transparency = 0.35
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.Parent = wallModel
	end

	-- Sign labeled "Requires X Range to open more"
	local signAnchor = Instance.new("Part")
	signAnchor.Name = "EdgeSignAnchor"
	signAnchor.Size = Vector3.new(2, 2, 2)
	signAnchor.CFrame = CFrame.new(0, groundY + 12.5, edgeZ + 2.5)
	signAnchor.Transparency = 1
	signAnchor.Anchored = true
	signAnchor.CanCollide = false
	signAnchor.CanQuery = false
	signAnchor.CanTouch = false
	signAnchor.Parent = wallModel

	local bb = Instance.new("BillboardGui")
	bb.Name = "EdgeOpenBanner"
	bb.Adornee = signAnchor
	bb.Size = UDim2.fromScale(46, 13.5)
	bb.MaxDistance = 320
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = signAnchor

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(16, 28, 54)
	panel.BackgroundTransparency = 0.16
	panel.BorderSizePixel = 0
	panel.Parent = bb
	UITheme.AddCorner(panel, 14)
	UITheme.AddStroke(panel, softCol, 3.5, Enum.ApplyStrokeMode.Border)

	local subLbl = UITheme.CreateChunkyLabel(
		panel,
		"EdgeSub",
		`{string.upper(biome.Name)}  •  {math.floor(edge.OpenFraction * 100 + 0.5)}% OPEN`,
		softCol,
		UITheme.Colors.DarkOutline,
		2.5
	)
	subLbl.Size = UDim2.fromScale(0.92, 0.36)
	subLbl.Position = UDim2.fromScale(0.5, 0.12)
	subLbl.AnchorPoint = Vector2.new(0.5, 0)
	slidingEdgeSubLabel = subLbl

	local reqLbl = UITheme.CreateChunkyLabel(
		panel,
		"EdgeReq",
		`Requires {NumberFormat.Abbreviate(edge.NextRange)} Range to open more`,
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		3
	)
	reqLbl.Size = UDim2.fromScale(0.94, 0.44)
	reqLbl.Position = UDim2.fromScale(0.5, 0.50)
	reqLbl.AnchorPoint = Vector2.new(0.5, 0)
	slidingEdgeReqLabel = reqLbl

	slidingEdgeZ = edgeZ
	return wallModel
end

local function flashSlidingEdgeWall()
	local wallModel = slidingEdgeWallModel
	if not wallModel then
		return
	end
	local curtain = wallModel:FindFirstChild("EdgeCurtain")
	if curtain and curtain:IsA("BasePart") then
		curtain.Transparency = 0.12
		TweenService:Create(curtain, TweenInfo.new(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 0.36,
		}):Play()
	end
end

local function syncSlidingEdgeWall(playerRange: number, animateSlide: boolean)
	local edge = BiomesConfig.GetSlidingEdgeState(playerRange)
	if not edge then
		if slidingEdgeWallModel then
			local old = slidingEdgeWallModel
			slidingEdgeWallModel = nil
			slidingEdgeReqLabel = nil
			slidingEdgeSubLabel = nil
			slidingEdgeZ = nil
			if old.Parent then
				old:Destroy()
			end
		end
		return
	end

	-- Don't overlap identically with the locked next biome border when openFraction is ~1.0
	local wall = slidingEdgeWallModel
	if not wall or not wall.Parent then
		slidingEdgeWallModel = buildSlidingOpenEdgeWall(edge)
		return
	end

	local biome = edge.Biome
	local softCol = biome.AccentColor:Lerp(Color3.fromRGB(116, 232, 255), 0.5)
	if slidingEdgeSubLabel then
		slidingEdgeSubLabel.Text = `{string.upper(biome.Name)}  •  {math.floor(edge.OpenFraction * 100 + 0.5)}% OPEN`
		slidingEdgeSubLabel.TextColor3 = softCol
	end
	if slidingEdgeReqLabel then
		slidingEdgeReqLabel.Text = `Requires {NumberFormat.Abbreviate(edge.NextRange)} Range to open more`
	end

	local prevZ = slidingEdgeZ or edge.EdgeZ
	local deltaZ = edge.EdgeZ - prevZ
	if math.abs(deltaZ) > 0.25 then
		slidingEdgeZ = edge.EdgeZ
		local targetGroundY = BiomesConfig.GetGroundYAtZ(edge.EdgeZ)
		local oldGroundY = BiomesConfig.GetGroundYAtZ(prevZ)
		local deltaY = targetGroundY - oldGroundY
		for _, desc in wall:GetDescendants() do
			if desc:IsA("BasePart") then
				local targetCF = desc.CFrame + Vector3.new(0, deltaY, deltaZ)
				if animateSlide and math.abs(deltaZ) < 180 then
					TweenService:Create(desc, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						CFrame = targetCF,
					}):Play()
				else
					desc.CFrame = targetCF
				end
			end
		end
	end
end

local function syncRarityTag(model: Model, unlocked: boolean)
	local visible = unlocked and (state == "Idle" or state == "Flying" or state == "Selecting")
	local existing = model:FindFirstChild("HuntRarity")
	if existing and existing:IsA("BillboardGui") then
		existing.Enabled = visible
		return
	end
	local root = model.PrimaryPart
	if not visible or not root then
		return
	end

	local rarity = RaritiesConfig.Get(model:GetAttribute("Rarity") :: RaritiesConfig.RarityId)
	local bounds, size = model:GetBoundingBox()
	local tag = Instance.new("BillboardGui")
	tag.Name = "HuntRarity"
	tag.Adornee = root
	tag.StudsOffsetWorldSpace = Vector3.new(0, bounds.Position.Y - root.Position.Y + size.Y * 0.5 + 2.1, 0)
	tag.Size = UDim2.fromOffset(120, 20)
	tag.MaxDistance = 360
	tag.AlwaysOnTop = true

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = UITheme.FontBold
	label.TextSize = 15
	label.Text = rarity.DisplayName
	label.TextColor3 = rarity.PrimaryColor
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(22, 26, 40)
	stroke.Thickness = 2
	stroke.Parent = label
	label.Parent = tag
	-- MonsterAnimatorController removes billboards when returning a model to the pool.
	tag.Parent = model
end

local function updateMonsterOutlineForLock(monsterModel: Instance, playerRange: number)
	if not monsterModel:IsA("Model") then
		return
	end
	local isLocked = isMonsterLockedForPlayer(monsterModel, playerRange)
	syncRarityTag(monsterModel, not isLocked)
	local outline = monsterModel:FindFirstChild("CartoonOutline")
	if outline and outline:IsA("Highlight") then
		if hoverTargetModel ~= monsterModel then
			outline.Enabled = not isLocked
		end
	end
end

local function syncLockedMonsterOutlines(playerRange: number)
	local folder = Workspace:FindFirstChild("ActiveMonsters")
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		updateMonsterOutlineForLock(child, playerRange)
	end
end

local function syncLockedBiomeWalls(playerRange: number, animateUnlock: boolean)
	for _, biome in BiomesConfig.List do
		if biome.UnlockRange > 0 then
			local isLocked = playerRange < biome.UnlockRange
			local existing = lockedWallModels[biome.Id]
			if isLocked then
				if not existing or not existing.Parent then
					lockedWallModels[biome.Id] = buildLockedBiomeWall(biome)
				end
			else
				if existing then
					lockedWallModels[biome.Id] = nil
					if animateUnlock and existing.Parent then
						animateWallUnlock(existing, biome)
					elseif existing.Parent then
						existing:Destroy()
					end
				end
			end
		end
	end
	syncSlidingEdgeWall(playerRange, animateUnlock)
	syncLockedMonsterOutlines(playerRange)
end

local function updateSelectBiomeBanner()
	local payload = activeEnterPayload
	if not payload or not selectBiomeTitle then
		return
	end
	local liveRange = getLivePlayerRange()
	local biome = BiomesConfig.GetByOrder(activeBiomeOrder)
	local openPct = math.floor(BiomesConfig.GetOpenFraction(biome, liveRange) * 100 + 0.5)
	local lockNote = if liveRange >= biome.UnlockRange
		then (if openPct < 100 then `{openPct}% OPEN` else "UNLOCKED")
		else `Requires {NumberFormat.Abbreviate(biome.UnlockRange)} Range`
	selectBiomeTitle.Text = `{string.upper(biome.Name)}  •  {lockNote}`
	selectBiomeTitle.TextColor3 = if liveRange >= biome.UnlockRange then biome.BannerColor else UITheme.Colors.RedLight

	local data = StateController:GetData()
	local charges = if data then data.LuckyHunts.Charges else 0
	if luckyToggleLbl then
		local offer = ShopConfig.NextLucky(if data then data.LuckyHunts.Purchases else nil)
		luckyToggleLbl.Text = if charges <= 0 and offer.Id > 0
			then "LUCKY HUNT • DETAILS"
			elseif StateController:IsLuckySelected() then `LUCKY HUNT: ON ({charges})`
			else `LUCKY HUNT: OFF ({charges})`
	end
end

-- =============================================================================
-- IRONCLAD CLEANUP & RESTORATION (Step 17: Death / Leave / Skip / Outro)
-- =============================================================================
function HuntCutsceneController:CleanupAndRestore(notifyServerAbort: boolean, teleportToPortal: boolean)
	if diceOptions then
		diceOptions.Visible = false
	end
	local prevSessionId = activeSessionId
	sessionToken += 1
	setState("Idle")
	activeSessionId = nil
	localPlayer:SetAttribute("HuntSessionId", "")
	waitingServerApproval = false
	skipTourRequested = false
	skipRevealRequested = false
	altHoldDir = 0
	currentFreePlatPos = nil

	if EggHatchCutscene.IsPlaying() then
		EggHatchCutscene.Abort()
	end
	if BlizzardShatterCutscene.IsPlaying() then
		BlizzardShatterCutscene.Abort()
	end
	if MysteryCutscene.IsPlaying() then
		MysteryCutscene.Abort()
	end
	clearHoverDecor()
	cutsceneMaid:DoCleaning()

	if activePlatform then
		if activePlatform.Parent then
			activePlatform:Destroy()
		end
		activePlatform = nil
	end

	setLetterbox(false)
	if biomeBanner then
		biomeBanner.Visible = false
	end
	if skipBtn then
		skipBtn.Visible = false
	end
	if flightExitBtn then
		flightExitBtn.Visible = false
	end
	if flightHintPill then
		flightHintPill.Visible = false
	end
	if selectHud then
		selectHud.Visible = false
	end
	if snowFadeOverlay then
		snowFadeOverlay.Visible = false
		snowFadeOverlay.BackgroundTransparency = 1
	end

	-- Restore character animation modes, Humanoid states, platform weld, movement & return to portal entrance
	CharacterAnimationController:ExitAllModes()
	local char = localPlayer.Character
	VFXController:SetWeaponTrailEnabled(char, false)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") then
		root.Anchored = false
		if teleportToPortal and activeEnterPayload then
			root.CFrame = activeEnterPayload.PortalReturnCFrame
		end
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if hum then
		hum.WalkSpeed = savedWalkSpeed
		hum.JumpPower = savedJumpPower
		hum.AutoRotate = true
	end

	-- Restore camera cleanly (CameraType + CameraSubject + FOV)
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = savedCameraType
		cam.FieldOfView = savedFOV
		cam.Focus = savedFocus
		if savedCameraType == Enum.CameraType.Scriptable then
			cam.CFrame = savedCameraFrame
		end
		if savedSubject and savedSubject.Parent then
			cam.CameraSubject = savedSubject
		elseif hum and hum.Parent then
			cam.CameraSubject = hum
		end
	end
	savedSubject = nil

	activeEnterPayload = nil
	StateController:SetHUDVisible(savedHUD)

	if notifyServerAbort and prevSessionId then
		RemotesRegistry.Get().Events.AbortHunt:FireServer({
			SessionId = prevSessionId,
			Reason = "ClientCleanup",
		})
	end
end

-- =============================================================================
-- STEP 16: OUTRO (Fade to dark with falling snow, lower platform, return hero)
-- =============================================================================
local function runOutro(token: number, notifyAbort: boolean, alreadyFadedToDark: boolean?)
	if not isTokenAlive(token) then
		return
	end
	setState("Outro")
	clearHoverDecor()
	if selectHud then
		selectHud.Visible = false
	end
	if skipBtn then
		skipBtn.Visible = false
	end
	if flightExitBtn then
		flightExitBtn.Visible = false
	end
	if flightHintPill then
		flightHintPill.Visible = false
	end
	if biomeBanner then
		biomeBanner.Visible = false
	end

	if not alreadyFadedToDark then
		-- Fade to dark with falling snow dots
		if snowFadeOverlay then
			snowFadeOverlay.Visible = true
			snowFadeOverlay.BackgroundTransparency = 1
			TweenService
				:Create(snowFadeOverlay, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
					BackgroundTransparency = 0,
				})
				:Play()
		end

		-- Lower platform gently while snow falls diagonally across the dark outro fade
		local startCF = if activePlatform and activePlatform.PrimaryPart then activePlatform:GetPivot() else nil
		local elapsed = 0
		while elapsed < 0.48 and isTokenAlive(token) do
			local dt = RunService.RenderStepped:Wait()
			if not isTokenAlive(token) then
				break
			end
			elapsed += dt
			local u = math.clamp(elapsed / 0.48, 0, 1)
			if activePlatform and startCF then
				activePlatform:PivotTo(startCF * CFrame.new(0, -14 * u, 0))
			end
			for idx, flake in snowFlakes do
				local speedY = 0.42 + (idx % 4) * 0.14
				local nx = (flake.Position.X.Scale - dt * 0.08) % 1
				local ny = (flake.Position.Y.Scale + dt * speedY) % 1
				flake.Position = UDim2.fromScale(nx, ny)
			end
		end
	end

	if not isTokenAlive(token) then
		return
	end

	local fadeRef = snowFadeOverlay
	HuntCutsceneController:CleanupAndRestore(notifyAbort, true)

	-- Smoothly fade back into the bright lobby where the new monster awaits on your plot/backpack!
	if fadeRef then
		fadeRef.Visible = true
		fadeRef.BackgroundTransparency = 0
		local fadeIn =
			TweenService:Create(fadeRef, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			})
		fadeIn:Play()
		fadeIn.Completed:Once(function()
			if fadeRef.BackgroundTransparency >= 0.98 then
				fadeRef.Visible = false
			end
		end)
	end
end

local function waitSkippable(seconds: number, token: number): boolean
	local elapsed = 0
	while elapsed < seconds and not skipRevealRequested and isTokenAlive(token) do
		elapsed += RunService.RenderStepped:Wait()
	end
	return isTokenAlive(token) and not skipRevealRequested
end

-- =============================================================================
-- STEPS 9-12: JUMP DOWN (PARABOLA BEZIER) -> MELEE SLASH ("Hit" & "Kill" MARKERS)
-- =============================================================================
local HuntStage = require(script.Parent.Parent.Modules.HuntStage)
local SecretDuel = require(script.Parent.Parent.Modules.SecretDuel)
local function runJumpDownAndSlash(token: number, result: Types.HuntResultPayload)
	if not isTokenAlive(token) then
		return
	end
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local cam = Workspace.CurrentCamera
	if not (char and root and root:IsA("BasePart") and hum and cam) then
		HuntCutsceneController:CleanupAndRestore(true, true)
		return
	end

	-- Detach platform weld cleanly and keep Cutscene animation lock active for JumpDown -> Slash -> Reward
	CharacterAnimationController:ExitPlatformMode(true)
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero

	setState("JumpDown")
	skipRevealRequested = false
	setLetterbox(false)
	clearHoverDecor()
	if selectHud then
		selectHud.Visible = false
	end
	if skipBtn then
		skipBtn.Visible = true
	end
	if flightExitBtn then
		flightExitBtn.Visible = false
	end
	if flightHintPill then
		flightHintPill.Visible = false
	end
	if biomeBanner then
		biomeBanner.Visible = false
	end

	local biome = BiomesConfig.Get(result.BiomeId)
	if diceOptions then
		diceOptions.Visible = false
	end
	local rush =
		DiceRush.begin(assert(cutsceneGui, "Missing hunt UI"), result, cutsceneMaid, AudioController, NumberFormat)
	skipRevealRequested = rush.auto
	local dive = CutsceneTimings.DIVE
	local ESTABLISH_DURATION = 0.17 * rush.scale
	local killCommitted = false
	local function ensureKillCommitted()
		if killCommitted then
			return
		end
		killCommitted = true
		RemotesRegistry.Get().Events.CompleteHunt:FireServer({
			SessionId = result.SessionId,
		})
	end

	local swCfg = WeaponsConfig.GetOrDefault(result.WeaponId)
	local targetModel = HuntStage.prepare(char, result, swCfg, cutsceneMaid)
	local targetPos = if targetModel and targetModel.PrimaryPart
		then targetModel.PrimaryPart.Position
		else result.TargetPosition
	local startPos = root.Position

	-- Stage the lunge at the reach of the equipped blade.
	-- The server has already decided the result. This distance only stages the pose.
	local horiz = Vector3.new(startPos.X - targetPos.X, 0, startPos.Z - targetPos.Z)
	local approachDir = if horiz.Magnitude > 0.1 then horiz.Unit else Vector3.new(0, 0, 1)
	local groundY = if biome then biome.CenterPosition.Y else (targetPos.Y - 2)
	local shot = WeaponMotion.Get(swCfg.Id)
	local equipped = char:FindFirstChild("EquippedWeaponModel")
	local tip = equipped and equipped:FindFirstChild("TipAttachment", true)
	local reach = if tip and tip:IsA("Attachment") then tip.Position.Y else 4
	local separation = math.clamp(reach + (if shot.Action == "Thrust" then 1.45 else 0.95), 3.6, 6.7)
	local contact = slashSurface(targetModel, targetPos, approachDir, groundY)
	local landPos = Vector3.new(contact.X, groundY + 3, contact.Z) + approachDir * separation
	local closeSide = approachDir:Cross(Vector3.yAxis).Unit
	local apexPos = Spline.BuildJumpApex(startPos, landPos, 11 + shot.Opening.Y * 0.55)

	-- Step 9a: Brief dramatic wide establishing shot from platform looking down at monster (0.35s)
	local wideCamPos = startPos + approachDir * 12 + closeSide * shot.Opening.X + Vector3.yAxis * (6 + shot.Opening.Y)
	local wideStart = cam.CFrame
	local wideGoal = CFrame.lookAt(wideCamPos, targetPos)
	local wT = 0
	while wT < ESTABLISH_DURATION and not skipRevealRequested and isTokenAlive(token) do
		wT += RunService.RenderStepped:Wait()
		if not isTokenAlive(token) then
			break
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local blend = math.min(wT / ESTABLISH_DURATION, 1)
		cam.CFrame = wideStart:Lerp(wideGoal, blend * blend * (3 - 2 * blend))
		cam.Focus = CFrame.new(targetPos)
	end
	if not isTokenAlive(token) then
		return
	end

	-- Step 10: Parabolic Bezier JumpDown with Falling Pose + Wind Trail + Tracking Camera
	if not skipRevealRequested then
		AudioController:Play2D("WindWhoosh")
		VFXController:SetWeaponTrailEnabled(char, true)
		local track = if rush.duration > 0 then CutsceneTimings.DiveTrack(rush.scale, rush.duration) else nil
		local t = 0
		local fallAnim = ProceduralAnim.Dive(char, function()
			return t
		end, rush.scale)
		cutsceneMaid:GiveTask(function()
			fallAnim:Stop()
		end)

		local finishAt = if track then track.finish else dive.Duration * rush.scale
		local resumeAt = if track then track.resume else finishAt * dive.RollCue
		local launched = false
		local elapsed = 0
		while elapsed < finishAt and not skipRevealRequested and isTokenAlive(token) do
			local dt = RunService.RenderStepped:Wait()
			if not isTokenAlive(token) or skipRevealRequested then
				break
			end
			elapsed = math.min(finishAt, elapsed + dt)
			t = if track then track.sample(elapsed) else elapsed / finishAt
			if track and elapsed >= track.roll then
				rush.update(elapsed - track.roll)
			end
			if elapsed >= resumeAt and not launched then
				launched = true
				AudioController:Play2D("WindWhoosh", 1.17, 0.48)
				VFXController:LaunchBlade(root.Position, contact, swCfg, finishAt - resumeAt)
			end
			local easedT = t * t * (3 - 2 * t) * 0.25 + t * 0.75 -- Snappy gravity acceleration
			local pos = Spline.QuadBezier(startPos, apexPos, landPos, easedT)
			-- Keep heading stable when dropping almost vertically onto the target.
			root.CFrame = CFrame.lookAt(pos, pos - approachDir)
				* CFrame.Angles(math.rad(-22) * math.sin(math.pi * t), 0, 0)

			-- Follow camera sweeps dynamically alongside the diving hero
			local sideOffset = closeSide * (shot.Opening.X + math.sin(t * math.pi) * shot.Roll * 0.4)
			local slow, rollProgress = 0, 0
			if track then
				slow = math.clamp((elapsed - track.brake) / (track.roll - track.brake), 0, 1)
					* math.clamp((finishAt - elapsed) / (finishAt - resumeAt), 0, 1)
				rollProgress = math.clamp((elapsed - track.roll) / rush.duration, 0, 1)
			end
			local followFocus = pos:Lerp(contact, 0.45 * (1 - slow)) - Vector3.yAxis * (slow * 1.5)
			sideOffset += closeSide * slow * (2 + dive.Orbit * rollProgress)
			local desiredCam = CFrame.lookAt(
				pos
					+ approachDir * (11 + (math.max(shot.Opening.Z, 3) - 11) * easedT)
					+ sideOffset
					+ Vector3.yAxis * (6 + (shot.Opening.Y - 6) * easedT),
				followFocus
			)
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			cam.CFrame = cam.CFrame:Lerp(desiredCam, 1 - math.exp(-dt * 10))
			cam.Focus = CFrame.new(followFocus)
			cam.FieldOfView = 70 + math.sin(t * math.pi) * 10 - slow * 16
		end
		fallAnim:Stop()
		VFXController:SetWeaponTrailEnabled(char, false)
		if skipRevealRequested then
			rush.close()
		end
	end
	if not isTokenAlive(token) then
		return
	end

	-- Superhero landing impact: crouch pose + dust/rock burst + landing shake!
	local faceMonsterCF = CFrame.lookAt(landPos, Vector3.new(targetPos.X, landPos.Y, targetPos.Z))
	root.CFrame = faceMonsterCF
	if not skipRevealRequested then
		local landPose = ProceduralAnim.HoldPose(char, ProceduralAnim.POSE_HERO_LAND, 0.08)
		AudioController:Play2D("HeroLand")
		VFXController:SpawnDustRockBurst(Vector3.new(landPos.X, groundY, landPos.Z), 1.15)
		if EggHatchCutscene.Config.ALLOW_SCREEN_SHAKE then
			VFXController:ShakeCamera(0.7, LAND_DURATION)
		end
		waitSkippable(0.08 * rush.scale, token)
		landPose:Stop()
	end
	if not isTokenAlive(token) then
		return
	end

	if not result.IsMystery and HuntStage.shouldDuel(result) and not skipRevealRequested then
		rush.close()
		setState("Slash")
		SecretDuel.play({
			gui = assert(cutsceneGui, "Missing hunt UI"),
			char = char,
			root = root,
			enemy = targetModel,
			camera = cam,
			weapon = swCfg,
			target = targetPos,
			contact = contact,
			land = landPos,
			axis = approachDir,
			side = closeSide,
			maid = cutsceneMaid,
			audio = AudioController,
			fx = VFXController,
			monsters = MonsterAnimatorController,
			alive = function()
				return isTokenAlive(token) and not skipRevealRequested
			end,
		})
	else
		-- Step 11: Close-up Melee Weapon Slash with Tweened Slow-Mo on Hit Frame + Camera Push-In!
		setState("Slash")
		local slashCfg = CutsceneTimings.SLASH_SLOW
		local midPoint = landPos:Lerp(contact, 0.42)
		local impactFocus = contact + Vector3.new(0, 1.0, 0)
		local function shotPosition(offset: Vector3): Vector3
			return midPoint
				+ closeSide * offset.X
				+ Vector3.yAxis * offset.Y
				+ approachDir * math.max(offset.Z, math.abs(offset.X) * SLASH_FRONT_BIAS + separation * 0.58)
		end
		local bladeMid = equipped and equipped:FindFirstChild("BladeMidAttachment", true)
		local shotElapsed = 0
		local duration = shot.Duration * math.max(0.6, rush.scale)
		local drawStarted = false
		local drawAt = duration * (WeaponMotion.HuntHit - shot.Hunt.Draw)
		local heavy = shot.Action == "Crush" or shot.Action == "Chop"

		local slashTimeScale = Instance.new("NumberValue")
		slashTimeScale.Name = "SlashTimeScale"
		slashTimeScale.Value = 1.0
		cutsceneMaid:GiveTask(slashTimeScale)

		local slashPushAlpha = Instance.new("NumberValue")
		slashPushAlpha.Name = "SlashPushAlpha"
		slashPushAlpha.Value = 0.0
		cutsceneMaid:GiveTask(slashPushAlpha)

		local animControl: { SetSpeed: (number) -> () } = { SetSpeed = function() end }

		local slashCamConn = RunService.RenderStepped:Connect(function(dt: number)
			if not isTokenAlive(token) then
				return
			end
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			local push = math.clamp(slashPushAlpha.Value, 0, 1)
			shotElapsed += dt * slashTimeScale.Value
			if not drawStarted and shotElapsed >= drawAt and not skipRevealRequested then
				drawStarted = true
				VFXController:SetWeaponTrailEnabled(char, true)
				AudioController:PlayBlade(swCfg.Id, "Draw")
			end
			local progress = math.clamp(shotElapsed / (duration * WeaponMotion.HuntRelease), 0, 1)
			local orbit = progress * progress * (3 - 2 * progress)
			local offset = shot.Opening:Lerp(shot.Impact, orbit)
			local arc = math.sin(math.pi * orbit)
			local goalPos = shotPosition(offset) + Vector3.yAxis * (shot.Curve * arc)
			-- Bow out around wide sweeps. Long thrusts stay on the shaft's axis.
			goalPos += closeSide * math.sign(offset.X) * arc * (shot.Span / 180) ^ 2 * 1.6
			local lift = if heavy then 1.25 else 0.6
			-- Frame the bevel at the apex of the draw, then hand the focus to the hit.
			-- Sample only before contact to keep the camera off the fast moving tip.
			local focus = midPoint + Vector3.yAxis * lift
			local draw = math.min(shotElapsed / drawAt, 1)
			local rack = math.sin(math.pi * draw * 0.66)
				* math.clamp((duration * WeaponMotion.HuntHit - shotElapsed) / (duration * shot.Hunt.Draw), 0, 1)
			if bladeMid and bladeMid:IsA("Attachment") and bladeMid.Parent and rack > 0 then
				local delta = bladeMid.WorldPosition - focus
				focus += delta * math.min(0.56, 1.9 / math.max(0.01, delta.Magnitude)) * rack
			end
			local goalLook = focus:Lerp(impactFocus, push * 0.28)
			local view = goalPos - goalLook
			local aspect = cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1)
			local goalFOV = slashCfg.BaseFOV + (slashCfg.PushInFOV - slashCfg.BaseFOV) * push - rack * 5
			local halfFov = math.tan(math.rad(goalFOV * 0.5))
			local heroOffset = landPos - goalLook
			local heroDepth = heroOffset:Dot(view.Unit)
			local minimum = math.max(
				5.5,
				heroDepth
					+ math.max(
							3.6,
							(math.abs(heroOffset:Dot(Vector3.yAxis)) + 3.1),
							(math.abs(heroOffset:Dot(approachDir)) + 1.65) / math.max(aspect, 0.4)
						)
						/ halfFov
			)
			goalPos = goalLook
				+ view.Unit * math.max(minimum, view.Magnitude - slashCfg.PushInDistance * push - rack * 1.3)
			local goalCF = CFrame.lookAt(goalPos, goalLook)
				* CFrame.Angles(0, 0, math.rad(shot.Roll) * math.sin(progress * math.pi))

			cam.CFrame = cam.CFrame:Lerp(goalCF, 1 - math.exp(-dt * 14))
			cam.Focus = CFrame.new(goalLook)
			cam.FieldOfView = cam.FieldOfView + (goalFOV - cam.FieldOfView) * (1 - math.exp(-dt * 12))
			animControl.SetSpeed(slashTimeScale.Value)
		end)
		cutsceneMaid:GiveTask(slashCamConn)

		local slashDone = false
		local hitHandled = false

		local function handleHitMarker()
			if slashDone or hitHandled or not isTokenAlive(token) or skipRevealRequested then
				return
			end
			hitHandled = true
			local vfx = swCfg.Vfx
			VFXController:SetWeaponTrailEnabled(char, true)
			rush.close()
			if targetModel then
				MonsterAnimatorController:ReactToHit(targetModel)
			end
			if rush.shake then
				VFXController:ShakeCamera(0.85, 0.19)
			end
			AudioController:PlayBlade(swCfg.Id, "Hunt")

			-- Tweened slow-motion on hit frame + dramatic camera push-in
			local holdDur = slashCfg.SlowHoldDuration + (if vfx then vfx.Impact.HitStop else 0)
			TweenService:Create(
				slashTimeScale,
				TweenInfo.new(slashCfg.SlowInDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Value = slashCfg.HitTimeScale }
			):Play()
			TweenService
				:Create(
					slashPushAlpha,
					TweenInfo.new(
						slashCfg.SlowInDuration + holdDur * 0.45,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out
					),
					{ Value = 1.0 }
				)
				:Play()

			task.delay(slashCfg.SlowInDuration + holdDur, function()
				if isTokenAlive(token) and state == "Slash" and not skipRevealRequested then
					TweenService:Create(
						slashTimeScale,
						TweenInfo.new(slashCfg.SlowOutDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
						{ Value = 1.0 }
					):Play()
					TweenService:Create(
						slashPushAlpha,
						TweenInfo.new(slashCfg.SlowOutDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Value = 0.0 }
					):Play()
				end
			end)
		end

		local function handleKillMarker()
			if not isTokenAlive(token) or skipRevealRequested then
				return
			end
			-- "Kill" marker: immediately hand off to EggHatchCutscene (monster collapses into crumpled form + white flash!)
			VFXController:SpawnWeaponKillBurst(contact + Vector3.new(0, 1.2, 0), swCfg, false)
			slashDone = true
		end

		if not skipRevealRequested then
			local animator = hum:FindFirstChildOfClass("Animator")
			if SLASH_ANIM_ID ~= "" and SLASH_ANIM_ID ~= "rbxassetid://0" and animator then
				local anim = Instance.new("Animation")
				anim.AnimationId = SLASH_ANIM_ID
				local track = animator:LoadAnimation(anim)
				track.Looped = false
				track.Priority = Enum.AnimationPriority.Action4
				animControl.SetSpeed = function(spd: number)
					track:AdjustSpeed(spd)
				end
				cutsceneMaid:Connect(track:GetMarkerReachedSignal("Hit"), handleHitMarker)
				cutsceneMaid:Connect(track:GetMarkerReachedSignal("Kill"), handleKillMarker)
				cutsceneMaid:Connect(track.Stopped, function()
					slashDone = true
				end)
				cutsceneMaid:GiveTask(anim)
				cutsceneMaid:GiveTask(function()
					track:Stop(0)
					track:Destroy()
				end)
				track:Play(0.08)
			else
				local proc = ProceduralAnim.PlayOneShotSlash(
					char,
					duration,
					handleHitMarker,
					handleKillMarker,
					function()
						slashDone = true
					end,
					swCfg.Id
				)
				animControl.SetSpeed = function(spd: number)
					proc:SetSpeed(spd)
				end
				cutsceneMaid:GiveTask(function()
					proc:Stop()
				end)
			end

			local slashGuard = os.clock() + 4.0
			while not slashDone and not skipRevealRequested and os.clock() < slashGuard and isTokenAlive(token) do
				RunService.RenderStepped:Wait()
			end
		end

		slashDone = true
		slashCamConn:Disconnect()
	end
	VFXController:SetWeaponTrailEnabled(char, false)
	if not isTokenAlive(token) then
		return
	end

	rush.close()
	-- Hide controller's Skip button & biome pill during EggHatchCutscene (cutscene module owns its own Skip + Biome pill)
	if skipBtn then
		skipBtn.Visible = false
	end

	local testOverride = localPlayer:GetAttribute("TestOverrideShowReward")
	local showReward = if typeof(testOverride) == "boolean" then testOverride else SHOW_REWARD_REVEAL
	local alreadyFaded = false

	if skipRevealRequested or not showReward then
		-- Skip skips everything and still delivers the result!
		ensureKillCommitted()
		if skipRevealRequested then
			if result.IsBlizzardSpecial then
				StateController.ToastReceived:Fire(
					`❄ +{NumberFormat.Abbreviate(result.BlizzardGemsReward or 0)} Blizzard Gems!`,
					Color3.fromRGB(115, 236, 255)
				)
			elseif result.IsMystery then
				StateController.ToastReceived:Fire(
					`★ MYSTERY CAUGHT! {string.upper(result.SpeciesName)} [1/500] (+{NumberFormat.CashPerSec(
						result.IncomePerSec
					)})`,
					Color3.fromRGB(196, 118, 255)
				)
			else
				local mutCfg = SizesConfig.GetMutation(result.MutationId)
				local szCfg = SizesConfig.Get(result.SizeId)
				local label = if mutCfg.DisplayName ~= ""
					then `{string.upper(result.SizeId)} {mutCfg.DisplayName} {string.upper(result.SpeciesName)}`
					else `{string.upper(result.SizeId)} {string.upper(result.SpeciesName)}`
				StateController.ToastReceived:Fire(
					`HATCHED {label}! (+{NumberFormat.CashPerSec(result.IncomePerSec)})`,
					szCfg.Color
				)
			end
		end
	elseif cutsceneGui and result.IsMystery then
		setState("Reward")
		local spotPos = Vector3.new(targetPos.X, groundY, targetPos.Z)
		local normalComplete = MysteryCutscene.Play({
			Result = result,
			SpotPosition = spotPos,
			GroundY = groundY,
			TargetModel = targetModel,
			Character = char,
			ParentGui = cutsceneGui,
			OnCommitResult = ensureKillCommitted,
			SavedFOV = savedFOV,
		})
		alreadyFaded = normalComplete
	elseif cutsceneGui and result.IsBlizzardSpecial then
		setState("Reward")
		local spotPos = Vector3.new(targetPos.X, groundY, targetPos.Z)
		local normalComplete = BlizzardShatterCutscene.Play({
			Result = result,
			SpotPosition = spotPos,
			TargetModel = targetModel,
			ParentGui = cutsceneGui,
			OnCommitResult = ensureKillCommitted,
		})
		alreadyFaded = normalComplete
	elseif cutsceneGui then
		setState("Reward")
		local spotPos = Vector3.new(targetPos.X, groundY, targetPos.Z)
		local normalComplete = EggHatchCutscene.Play({
			Result = result,
			SpotPosition = spotPos,
			GroundY = groundY,
			TargetModel = targetModel,
			ParentGui = cutsceneGui,
			OnCommitResult = ensureKillCommitted,
			SavedFOV = savedFOV,
		})
		alreadyFaded = normalComplete
	else
		ensureKillCommitted()
	end

	ensureKillCommitted()
	if not isTokenAlive(token) then
		return
	end

	-- Step 16: Outro & return to lobby entrance (monster awaits on plot/backpack!)
	runOutro(token, false, alreadyFaded)
	if not result.IsBlizzardSpecial and StateController:IsHUDVisible() then
		StateController.CatchReceived:Fire(result)
	end
end

-- =============================================================================
-- STEPS 6-8: SELECTING (Free Flight over Connected Unlocked Biomes: WASD, Mouse Look, Space/Ctrl, Click Monster)
-- =============================================================================
local FREE_FLY_SPEED = 68
local ALT_FLY_SPEED = 28

local function enterSelectingState(token: number, startOrder: number, snapToStart: boolean?)
	if not isTokenAlive(token) then
		return
	end
	local platform = activePlatform
	local payload = activeEnterPayload
	local char = localPlayer.Character
	local cam = Workspace.CurrentCamera
	if not (platform and payload and char and cam) then
		HuntCutsceneController:CleanupAndRestore(true, true)
		return
	end

	setState("Selecting")
	if diceOptions then
		diceOptions.Visible = true
	end
	setLetterbox(false)
	setPlatformFlightFX(platform, false)
	if skipBtn then
		skipBtn.Visible = false
	end
	if flightExitBtn then
		flightExitBtn.Visible = false
	end
	if flightHintPill then
		flightHintPill.Visible = false
	end
	if biomeBanner then
		biomeBanner.Visible = false
	end
	if selectHud then
		selectHud.Visible = true
	end

	activeBiomeOrder = math.clamp(startOrder, 1, #BiomesConfig.List)
	lookYaw = 0
	lookPitch = math.rad(-42)
	lastServerSyncAt = -math.huge
	lastBarrierBuzzAt = 0
	updateSelectBiomeBanner()

	local function getBiomeHoverPos(order: number): Vector3
		local biome = BiomesConfig.GetByOrder(order)
		local wp = BIOME_WAYPOINTS_FOLDER:FindFirstChild(biome.WaypointName)
		if wp and wp:IsA("BasePart") then
			return wp.Position
		end
		return biome.CenterPosition + Vector3.new(0, BiomesConfig.HoverAltitudeOffset, 28)
	end

	local startPos = if snapToStart then getBiomeHoverPos(activeBiomeOrder) else platform:GetPivot().Position
	local liveRangeInit = getLivePlayerRange()
	local edgeInit = BiomesConfig.GetSlidingEdgeState(liveRangeInit)
	local nextLockedInit = BiomesConfig.GetNextLocked(liveRangeInit)
	local initMinZ = if (edgeInit or nextLockedInit)
		then (BiomesConfig.GetMinAllowedZ(liveRangeInit) + 12)
		else BiomesConfig.MapMinZ
	startPos = Vector3.new(
		math.clamp(startPos.X, BiomesConfig.MapMinX, BiomesConfig.MapMaxX),
		math.max(startPos.Y, BiomesConfig.GetGroundYAtZ(startPos.Z) + 22),
		math.clamp(startPos.Z, initMinZ, BiomesConfig.MapMaxZ)
	)
	currentFreePlatPos = startPos
	local velocity = Vector3.zero
	local draggingLook = false
	local lastMousePos = UserInputService:GetMouseLocation()
	local function aimPoint(): Vector2
		return if shiftLocked then cam.ViewportSize * 0.5 else UserInputService:GetMouseLocation()
	end
	local touchLock = false
	local lookFinger: InputObject? = nil
	local lastTouch = Vector2.zero
	local swiping = false
	local lockLabel: TextLabel? = nil
	local function toggleFlightLock(fromTouch: boolean)
		draggingLook = false
		if shiftLocked then
			releaseFlightLock()
			return
		end
		local previous = UserInputService.MouseBehavior
		local showIcon = UserInputService.MouseIconEnabled or lockedCursorActive
		shiftLocked = true
		touchLock = fromTouch
		if lockLabel then
			lockLabel.Text = "LOCK ON"
		end
		if not fromTouch then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		end
		cutsceneMaid:Set("FlightLock", function()
			shiftLocked = false
			touchLock = false
			if lockLabel then
				lockLabel.Text = "LOCK OFF"
			end
			if not fromTouch then
				UserInputService.MouseBehavior = previous
				UserInputService.MouseIconEnabled = showIcon and not lockedCursorActive
			end
		end)
	end
	if UserInputService.TouchEnabled and selectHud then
		local button, label = UITheme.CreateGlossyButton(selectHud, {
			Name = "FlightShiftLock",
			Text = "LOCK OFF",
			Size = UDim2.fromOffset(96, 44),
			Position = UDim2.new(1, -20, 0.5, 74),
			AnchorPoint = Vector2.new(1, 0.5),
			TopColor = UITheme.Colors.CyanLight,
			BottomColor = UITheme.Colors.CyanDark,
			CornerRadius = 12,
		})
		lockLabel = label
		cutsceneMaid:GiveTask(button)
		cutsceneMaid:Connect(button.Activated, function()
			if state == "Selecting" and isTokenAlive(token) then
				toggleFlightLock(true)
			end
		end)
	end
	cutsceneMaid:Connect(UserInputService.WindowFocusReleased, function()
		lookFinger = nil
		draggingLook = false
		releaseFlightLock()
	end)
	local reticle = Instance.new("Frame")
	reticle.Name = "FlightReticle"
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.Position = UDim2.fromScale(0.5, 0.5)
	reticle.Size = UDim2.fromOffset(8, 8)
	reticle.BackgroundColor3 = Color3.new(1, 1, 1)
	reticle.ZIndex = 50
	reticle.Visible = false
	UITheme.AddCorner(reticle, 8)
	UITheme.AddStroke(reticle, UITheme.Colors.NearBlack, 2)
	reticle.Parent = selectHud
	cutsceneMaid:GiveTask(reticle)
	local reg = RemotesRegistry.Get()

	local function isCurrentTarget(model: Model): boolean
		local pos = currentFreePlatPos
		local id = pos and BiomesConfig.GetHuntBiomeId(pos)
		return id ~= nil and model:GetAttribute("BiomeId") == id
	end

	local function raycastMonsterAtScreen(screenPos: Vector2): Model?
		local activeFolder = Workspace:FindFirstChild("ActiveMonsters")
		if not activeFolder then
			return nil
		end
		local unitRay = cam:ViewportPointToRay(screenPos.X, screenPos.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { activeFolder }
		local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 420, params)
		if hit and hit.Instance then
			local cur: Instance? = hit.Instance
			while cur and cur.Parent ~= activeFolder do
				cur = cur.Parent
			end
			if cur and cur:IsA("Model") then
				return if isCurrentTarget(cur) then cur else nil
			end
		end

		-- Generous 56px screen-space proximity snap so roaming monsters are effortless to hover & click
		local bestModel: Model? = nil
		local bestPxDist = 56
		for _, child in activeFolder:GetChildren() do
			if child:IsA("Model") and child.PrimaryPart and isCurrentTarget(child) then
				local vpPos, onScreen = cam:WorldToViewportPoint(child.PrimaryPart.Position)
				if onScreen and vpPos.Z > 0 and vpPos.Z < 320 then
					local d = (Vector2.new(vpPos.X, vpPos.Y) - screenPos).Magnitude
					if d < bestPxDist then
						bestPxDist = d
						bestModel = child
					end
				end
			end
		end
		return bestModel
	end

	local function tryClickMonster(monsterModel: Model?)
		if waitingServerApproval or not monsterModel or not activeSessionId or not isCurrentTarget(monsterModel) then
			return
		end
		local liveRange = getLivePlayerRange()
		local biomeId = monsterModel:GetAttribute("BiomeId") :: string?
		local biomeCfg = if biomeId then BiomesConfig.Get(biomeId) else nil
		if biomeCfg and liveRange < biomeCfg.UnlockRange then
			AudioController:Play2D("ErrorBuzz")
			VFXController:ShakeCamera(0.35, 0.16)
			StateController.ToastReceived:Fire(
				`Requires {NumberFormat.Abbreviate(biomeCfg.UnlockRange)} Range!`,
				UITheme.Colors.RedLight
			)
			return
		end
		local primary = monsterModel.PrimaryPart
		local monsterPos = if primary then primary.Position else monsterModel:GetPivot().Position
		local minAllowedZ = BiomesConfig.GetMinAllowedZ(liveRange)
		if monsterPos.Z < minAllowedZ - 6 then
			local edge = BiomesConfig.GetSlidingEdgeState(liveRange)
			local reqNext = if edge then edge.NextRange else (if biomeCfg then biomeCfg.FullRange else 0)
			AudioController:Play2D("ErrorBuzz")
			VFXController:ShakeCamera(0.30, 0.14)
			flashSlidingEdgeWall()
			StateController.ToastReceived:Fire(
				`Requires {NumberFormat.Abbreviate(reqNext)} Range to open more`,
				UITheme.Colors.RedLight
			)
			return
		end
		local monsterInstanceId = monsterModel:GetAttribute("MonsterInstanceId")
		if typeof(monsterInstanceId) ~= "string" then
			return
		end

		AudioController:Play2D("UIClick")
		waitingServerApproval = true
		reg.Events.SelectMonster:FireServer({
			SessionId = activeSessionId,
			MonsterInstanceId = monsterInstanceId,
			ClaimedPosition = monsterPos,
			UseLucky = StateController:IsLuckySelected(),
		})
	end

	-- Input bindings for Free-Flight Selecting state (mouse look + click monster)
	cutsceneMaid:Connect(UserInputService.InputBegan, function(inp: InputObject, gameProcessed: boolean)
		if state ~= "Selecting" or not isTokenAlive(token) or UserInputService:GetFocusedTextBox() then
			return
		end
		if
			UserInputService.MouseEnabled
			and (inp.KeyCode == Enum.KeyCode.LeftShift or inp.KeyCode == Enum.KeyCode.RightShift)
		then
			toggleFlightLock(false)
			return
		end
		if gameProcessed then
			return
		end
		if inp.KeyCode == Enum.KeyCode.L and not StateController:GetActiveModal() then
			StateController:ToggleLucky()
			updateSelectBiomeBanner()
		elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
			draggingLook = true
			lastMousePos = UserInputService:GetMouseLocation()
		elseif inp.UserInputType == Enum.UserInputType.Touch and not lookFinger then
			lookFinger = inp
			lastTouch = Vector2.new(inp.Position.X, inp.Position.Y)
			swiping = false
		elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
			local clickPos = aimPoint()
			local target = raycastMonsterAtScreen(clickPos)
			if target then
				tryClickMonster(target)
			end
		end
	end)

	cutsceneMaid:Connect(UserInputService.TouchMoved, function(inp: InputObject)
		if inp ~= lookFinger or state ~= "Selecting" or not isTokenAlive(token) then
			return
		end
		local point = Vector2.new(inp.Position.X, inp.Position.Y)
		local delta = point - lastTouch
		if not swiping and delta.Magnitude < 10 then
			return
		end
		swiping = true
		lastTouch = point
		local sensitivity = math.pi / math.max(320, cam.ViewportSize.X * 0.55)
		lookYaw -= delta.X * sensitivity
		lookPitch = math.clamp(lookPitch - delta.Y * sensitivity, math.rad(-75), math.rad(-22))
	end)
	cutsceneMaid:Connect(UserInputService.InputEnded, function(inp: InputObject)
		if inp == lookFinger then
			lookFinger = nil
			local point = Vector2.new(inp.Position.X, inp.Position.Y)
			if
				state == "Selecting"
				and isTokenAlive(token)
				and inp.UserInputState == Enum.UserInputState.End
				and not swiping
				and (point - lastTouch).Magnitude < 10
			then
				local target = raycastMonsterAtScreen(if shiftLocked then aimPoint() else point)
				if target then
					tryClickMonster(target)
				end
			end
		end
		if inp.UserInputType == Enum.UserInputType.MouseButton2 then
			draggingLook = false
		end
	end)

	local flightHumanoid = char:FindFirstChildOfClass("Humanoid")
	-- Free-flight movement, Space/Ctrl altitude, mouse look, energy-wall barrier, smooth camera follow & hover
	local prompt = selectHud and selectHud:FindFirstChild("SlashPrompt")
	local floatTime = 0
	local selectConn = RunService.RenderStepped:Connect(function(dt: number)
		if state ~= "Selecting" or not isTokenAlive(token) then
			return
		end

		if prompt and prompt:IsA("TextLabel") then
			floatTime += dt
			local offset = 5 * (1 - math.cos(math.pi * floatTime))
			prompt.Position = UDim2.new(0.5, 0, 0, 74 + offset)
		end

		local platPos = currentFreePlatPos or startPos

		-- Smooth 360-degree mouse-look via right-drag (plus optional Q/E yaw keys)
		if shiftLocked and not touchLock then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
		local mousePos = aimPoint()
		if (shiftLocked and not touchLock) or draggingLook then
			local delta = if shiftLocked then UserInputService:GetMouseDelta() else mousePos - lastMousePos
			lookYaw -= delta.X * 0.0045
			lookPitch = math.clamp(lookPitch - delta.Y * 0.0045, math.rad(-75), math.rad(-22))
			lastMousePos = mousePos
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
			lookYaw += dt * 1.65
		elseif UserInputService:IsKeyDown(Enum.KeyCode.E) then
			lookYaw -= dt * 1.65
		end

		-- WASD / Arrow keys horizontal flight relative to camera yaw
		local moveForward = 0
		local moveRight = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
			moveForward += 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
			moveForward -= 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			moveRight += 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			moveRight -= 1
		end

		-- Space / Ctrl (or on-screen ALT+ / ALT-) for smooth altitude control
		local altInput = altHoldDir
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			altInput = 1
		elseif
			UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
			or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		then
			altInput = -1
		end

		local forwardVec = Vector3.new(-math.sin(lookYaw), 0, -math.cos(lookYaw))
		local rightVec = Vector3.new(math.cos(lookYaw), 0, -math.sin(lookYaw))
		local horizDir = forwardVec * moveForward + rightVec * moveRight
		if moveForward ~= 0 or moveRight ~= 0 then
			horizDir = horizDir.Unit
		elseif UserInputService.TouchEnabled and flightHumanoid then
			-- The Roblox thumbstick already supplies a world-space direction.
			local move = flightHumanoid.MoveDirection
			horizDir = Vector3.new(move.X, 0, move.Z)
			if horizDir.Magnitude > 1 then
				horizDir = horizDir.Unit
			end
		end

		local desiredVel = horizDir * FREE_FLY_SPEED + Vector3.new(0, altInput * ALT_FLY_SPEED, 0)
		velocity = velocity:Lerp(desiredVel, 1 - math.exp(-dt * 8.5))
		platPos += velocity * dt

		-- Enforce continuous map bounds, gradual sliding open edge & locked biome wall (also validated server-side!)
		local liveRange = getLivePlayerRange()
		local edgeState = BiomesConfig.GetSlidingEdgeState(liveRange)
		local nextLocked = BiomesConfig.GetNextLocked(liveRange)
		local hasBarrier = edgeState ~= nil or nextLocked ~= nil
		local safeMinZ = if hasBarrier then (BiomesConfig.GetMinAllowedZ(liveRange) + 11) else BiomesConfig.MapMinZ

		if hasBarrier and platPos.Z < safeMinZ then
			platPos = Vector3.new(platPos.X, platPos.Y, safeMinZ)
			if velocity.Z < 0 then
				velocity = Vector3.new(velocity.X, velocity.Y, 6)
			end
			local now = os.clock()
			if now - lastBarrierBuzzAt > 1.35 then
				lastBarrierBuzzAt = now
				if edgeState then
					flashSlidingEdgeWall()
				elseif nextLocked then
					flashLockedWall(nextLocked.Id)
				end
				AudioController:Play2D("ErrorBuzz", 0.9, 0.35)
				VFXController:ShakeCamera(0.25, 0.14)
				local msg = if edgeState
					then `Requires {NumberFormat.Abbreviate(edgeState.NextRange)} Range to open more`
					elseif nextLocked then `Locked! Requires {NumberFormat.Abbreviate(nextLocked.UnlockRange)} Range`
					else "Boundary reached!"
				StateController.ToastReceived:Fire(msg, UITheme.Colors.RedLight)
			end
		end

		local clampedX = math.clamp(platPos.X, BiomesConfig.MapMinX, BiomesConfig.MapMaxX)
		local clampedZ = math.clamp(platPos.Z, safeMinZ, BiomesConfig.MapMaxZ)
		local groundY = BiomesConfig.GetGroundYAtZ(clampedZ)
		local clampedY = math.clamp(platPos.Y, groundY + 18, groundY + 58)
		platPos = Vector3.new(clampedX, clampedY, clampedZ)
		currentFreePlatPos = platPos

		-- Update dynamic biome banner as player flies across connected unlocked biomes
		local curBiome = BiomesConfig.GetBiomeAtZ(platPos.Z)
		if curBiome.Order ~= activeBiomeOrder then
			lastServerSyncAt = -math.huge
			clearHoverDecor()
			activeBiomeOrder = curBiome.Order
			updateSelectBiomeBanner()
		end

		-- Periodically report platform position to server for authoritative locked-wall enforcement
		local nowClock = os.clock()
		if activeSessionId and nowClock - lastServerSyncAt >= 0.25 then
			lastServerSyncAt = nowClock
			reg.Unreliable.HuntPositionUpdate:FireServer({
				SessionId = activeSessionId,
				Position = platPos,
			})
		end

		-- Platform gentle hover bob + dynamic bank/pitch tilt while flying
		local horizSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		setPlatformFlightFX(platform, horizSpeed > 12)
		local bobY = math.sin(nowClock * 2.4) * 0.55
		local localForwardSpeed = velocity:Dot(forwardVec) / FREE_FLY_SPEED
		local localRightSpeed = velocity:Dot(rightVec) / FREE_FLY_SPEED
		local tiltPitch = math.rad(-5.5) * math.clamp(localForwardSpeed, -1, 1)
		local tiltRoll = math.rad(-7.5) * math.clamp(localRightSpeed, -1, 1)

		local baseYawCF = CFrame.new(platPos + Vector3.new(0, bobY, 0)) * CFrame.Angles(0, lookYaw, 0)
		local platCF = baseYawCF * CFrame.Angles(tiltPitch, 0, tiltRoll)
		platform:PivotTo(platCF)
		updateHeroPlatformVelocity(velocity, forwardVec, rightVec)

		-- High downward-angle camera behind & above platform in Selection mode
		local rotCF = CFrame.Angles(0, lookYaw, 0) * CFrame.Angles(lookPitch, 0, 0)
		-- Keep the reticle clear of the rider while the camera eases over the shoulder.
		local camPos = platCF.Position
			+ (CFrame.Angles(0, lookYaw, 0) * Vector3.new(if shiftLocked then 10 else 0, 26, 26))
		local lookTarget = platCF.Position + (rotCF.LookVector * 78)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, lookTarget), 1 - math.exp(-dt * 8.5))
		local targetFOV = 70 + math.clamp(horizSpeed / FREE_FLY_SPEED, 0, 1) * 7
		cam.FieldOfView = cam.FieldOfView + (targetFOV - cam.FieldOfView) * (1 - math.exp(-dt * 6))

		-- Live Hover Highlight + minimal name label on open monsters; locked cursor only on locked monsters
		local hovered = raycastMonsterAtScreen(mousePos)
		if hovered then
			applyHoverDecor(hovered, liveRange, mousePos)
		else
			clearHoverDecor()
		end
		reticle.Visible = shiftLocked and not lockedCursorActive
	end)
	cutsceneMaid:GiveTask(selectConn)
end

-- =============================================================================
-- STEPS 1-5: SHORT SKIPPABLE INTRO (4-6s) — SUMMON PLATFORM & FLY DIRECT TO FURTHEST UNLOCKED BIOME
-- =============================================================================
local function startHuntSequence(payload: Types.EnterHuntPayload)
	if state ~= "Idle" then
		return
	end
	if TrainingController:IsTraining() then
		TrainingController:StopTraining()
	end

	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local cam = Workspace.CurrentCamera
	if not (char and root and root:IsA("BasePart") and hum and hum.Health > 0 and cam) then
		RemotesRegistry.Get().Events.AbortHunt
			:FireServer({ SessionId = payload.SessionId, Reason = "InvalidCharacter" })
		return
	end

	sessionToken += 1
	local token = sessionToken
	activeSessionId = payload.SessionId
	localPlayer:SetAttribute("HuntSessionId", payload.SessionId)
	activeEnterPayload = payload
	waitingServerApproval = false
	skipTourRequested = false

	syncLockedBiomeWalls(getLivePlayerRange(), false)

	-- Save player state & lock controls
	savedWalkSpeed = if hum.WalkSpeed > 0 then hum.WalkSpeed else 16
	savedJumpPower = if hum.JumpPower > 0 then hum.JumpPower else 50
	savedHUD = StateController:IsHUDVisible()
	local starter = game:GetService("StarterGui")
	for _, kind in
		{ Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Chat }
	do
		pcall(function()
			local enabled = starter:GetCoreGuiEnabled(kind)
			starter:SetCoreGuiEnabled(kind, false)
			cutsceneMaid:GiveTask(function()
				pcall(function()
					starter:SetCoreGuiEnabled(kind, enabled)
				end)
			end)
		end)
	end
	savedFOV = cam.FieldOfView
	savedCameraType = if cam.CameraType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else cam.CameraType
	savedSubject = cam.CameraSubject
	savedCameraFrame = cam.CFrame
	savedFocus = cam.Focus

	StateController:SetHUDVisible(false)
	setLetterbox(true)
	cam.CameraType = Enum.CameraType.Scriptable

	-- Step 17: Always restore on death or character removal mid-cutscene!
	cutsceneMaid:Connect(hum.Died, function()
		HuntCutsceneController:CleanupAndRestore(true, false)
	end)
	cutsceneMaid:Connect(char.AncestryChanged, function()
		if not char:IsDescendantOf(Workspace) then
			HuntCutsceneController:CleanupAndRestore(true, false)
		end
	end)

	-- =========================================================================
	-- STATE A: SUMMONING (~1.2s — High mountain-top valley establishing camera!)
	-- =========================================================================
	setState("Summoning")
	if skipBtn then
		skipBtn.Visible = true
	end
	if flightExitBtn then
		flightExitBtn.Visible = true
	end
	if flightHintPill then
		flightHintPill.Visible = true
		if flightHintLbl then
			flightHintLbl.Text = "Hold [S] during flight to Brake / Stop"
			flightHintLbl.TextColor3 = Color3.fromRGB(224, 236, 252)
		end
	end

	local basePos = root.Position - Vector3.new(0, 3.0, 0)
	local platform = VoxelPlatform.CreateLandChunk()
	platform.Parent = Workspace
	activePlatform = platform

	local startPlatPos = basePos + Vector3.new(0, -8, 0)
	local risenPlatPos = Vector3.new(
		math.clamp(basePos.X, BiomesConfig.MapMinX * 0.5, BiomesConfig.MapMaxX * 0.5),
		BiomesConfig.ValleyFloorY + BiomesConfig.HoverAltitudeOffset + 6,
		BiomesConfig.CliffEdgeZ - 16
	)
	platform:ScaleTo(0.18)
	platform:PivotTo(CFrame.new(startPlatPos))

	-- Enter Platform Mode: welds character to PlatformPivot on solid StandingDeck & disables Freefall/Jumping!
	CharacterAnimationController:EnterPlatformMode(platform)

	AudioController:Play2D("LandRumble")
	VFXController:SpawnDustRockBurst(basePos, 1.4)
	VFXController:ShakeCamera(0.75, 1.0)
	local summonPose = ProceduralAnim.HoldPose(char, ProceduralAnim.POSE_SUMMON_RAISE, 0.2)
	cutsceneMaid:GiveTask(function()
		summonPose:Stop()
	end)

	-- Mountain-top vantage looking steeply down along the full valley canyon!
	local mountCamStart = Vector3.new(basePos.X * 0.35, BiomesConfig.LobbyFloorY + 34, BiomesConfig.CliffEdgeZ + 36)
	local mountLookStart = Vector3.new(0, BiomesConfig.ValleyFloorY + 2, BiomesConfig.CliffEdgeZ - 145)

	local summonDur = 1.2
	local tSum = 0
	local prevSumPos = startPlatPos
	while tSum < summonDur and not skipTourRequested and isTokenAlive(token) do
		local dt = RunService.RenderStepped:Wait()
		if not isTokenAlive(token) then
			break
		end
		tSum += dt
		local u = math.clamp(tSum / summonDur, 0, 1)
		local ease = 1 - (1 - u) ^ 3
		local curScale = 0.18 + 0.82 * ease
		platform:ScaleTo(curScale)
		local curPos = startPlatPos:Lerp(risenPlatPos, ease)
		platform:PivotTo(CFrame.new(curPos))
		updateHeroPlatformVelocity(
			(curPos - prevSumPos) / math.max(dt, 0.008),
			Vector3.new(0, 0, -1),
			Vector3.new(1, 0, 0)
		)
		prevSumPos = curPos

		-- High mountain-top establishing view looking down the valley, gliding into high follow angle
		local followCamGoal = curPos + Vector3.new(0, CAMERA_OFFSET.Y, CAMERA_OFFSET.Z)
		local followLookGoal = curPos + Vector3.new(0, -16, -42)
		local camPos = mountCamStart:Lerp(followCamGoal, ease * 0.65)
		local camLook = mountLookStart:Lerp(followLookGoal, ease * 0.55)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = CFrame.lookAt(camPos, camLook)
	end
	summonPose:Stop()
	platform:ScaleTo(1.0)
	platform:PivotTo(CFrame.new(risenPlatPos))
	CharacterAnimationController:ReanchorPlatformWeld(platform)
	if not isTokenAlive(token) then
		return
	end

	-- =========================================================================
	-- STATE B: DIRECT FLIGHT (~3.2-4.2s — press/hold S to brake & stop smoothly!)
	-- =========================================================================
	local targetBiome = BiomesConfig.GetByOrder(payload.HighestBiomeOrder)
	local targetWP = BIOME_WAYPOINTS_FOLDER:FindFirstChild(targetBiome.WaypointName)
	local destPos = if targetWP and targetWP:IsA("BasePart")
		then targetWP.Position
		else targetBiome.CenterPosition + Vector3.new(0, BiomesConfig.HoverAltitudeOffset, 28)

	local brakedToStop = false
	if not skipTourRequested then
		setState("Flying")
		setPlatformFlightFX(platform, true)

		local midPos = risenPlatPos:Lerp(destPos, 0.5) + Vector3.new(0, 10, 0)
		local path = Spline.BuildPath({ risenPlatPos, midPos, destPos })
		local flightDuration = math.clamp(path.TotalLength / DIRECT_FLIGHT_SPEED, 3.0, 4.2)
		local baseCruiseSpeed = path.TotalLength / flightDuration
		local traveledDist = 0
		local brakeSpeedMult = 1.0
		local bannerShown = false
		local lastForward = Vector3.new(0, 0, -1)

		AudioController:Play2D("WindWhoosh", 0.9, 0.38)

		while traveledDist < path.TotalLength and not skipTourRequested and isTokenAlive(token) do
			local dt = RunService.RenderStepped:Wait()
			if not isTokenAlive(token) then
				break
			end

			-- Hold S (or Down) to brake/stop the platform smoothly so you never fly too far!
			local isBraking = UserInputService:IsKeyDown(Enum.KeyCode.S)
				or UserInputService:IsKeyDown(Enum.KeyCode.Down)
			if isBraking then
				brakeSpeedMult = math.max(0, brakeSpeedMult - dt * 2.3)
				if flightHintLbl then
					flightHintLbl.Text = "BRAKING... (Releasing stops here)"
					flightHintLbl.TextColor3 = UITheme.Colors.GoldLight
				end
				if brakeSpeedMult <= 0.03 then
					brakedToStop = true
					break
				end
			else
				brakeSpeedMult = math.min(1, brakeSpeedMult + dt * 1.8)
				if flightHintLbl then
					flightHintLbl.Text = "Hold [S] to Brake / Stop"
					flightHintLbl.TextColor3 = Color3.fromRGB(224, 236, 252)
				end
			end

			local rawT = math.clamp(traveledDist / math.max(1, path.TotalLength), 0, 1)
			-- Smooth ease-in-out speed profile along the valley
			local profileSpeed = 0.45 + 1.15 * math.sin(rawT * math.pi)
			local stepDist = baseCruiseSpeed * profileSpeed * brakeSpeedMult * dt
			traveledDist = math.min(path.TotalLength, traveledDist + stepDist)

			local pos, forward, bankRad = path:SampleAtDistance(traveledDist)
			-- Enforce open-area barrier during flight as well
			local liveRange = getLivePlayerRange()
			local edgeState = BiomesConfig.GetSlidingEdgeState(liveRange)
			local nextLocked = BiomesConfig.GetNextLocked(liveRange)
			local safeMinZ = if (edgeState or nextLocked)
				then (BiomesConfig.GetMinAllowedZ(liveRange) + 12)
				else BiomesConfig.MapMinZ
			if pos.Z < safeMinZ then
				pos = Vector3.new(pos.X, pos.Y, safeMinZ)
				platform:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
				updateHeroPlatformVelocity(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(1, 0, 0))
				break
			end

			lastForward = forward

			if not bannerShown and rawT >= 0.72 then
				bannerShown = true
				showBiomeBanner(targetBiome, liveRange)
			end

			local speedFactor = math.clamp(profileSpeed * brakeSpeedMult, 0, 1.2)
			local bobY = math.sin(os.clock() * 3.4) * 0.55
			local pitchTilt = math.rad(-5) * speedFactor
			local lookCF = CFrame.lookAt(pos + Vector3.new(0, bobY, 0), pos + Vector3.new(0, bobY, 0) + forward)
			local tiltedCF = lookCF * CFrame.Angles(pitchTilt, 0, bankRad)

			platform:PivotTo(tiltedCF)
			-- Feed platform velocity into CharacterAnimationController for dynamic torso lean
			local flatFwd = Vector3.new(forward.X, 0, forward.Z)
			if flatFwd.Magnitude < 0.01 then
				flatFwd = Vector3.new(0, 0, -1)
			else
				flatFwd = flatFwd.Unit
			end
			local flatRight = flatFwd:Cross(Vector3.yAxis)
			if flatRight.Magnitude < 0.01 then
				flatRight = Vector3.new(1, 0, 0)
			else
				flatRight = flatRight.Unit
			end
			local flightVel = flatFwd * (baseCruiseSpeed * profileSpeed * brakeSpeedMult) + flatRight * (-bankRad * 180)
			updateHeroPlatformVelocity(flightVel, flatFwd, flatRight)

			-- High-angle downward follow camera looking down into the valley ahead!
			local behindCF = CFrame.lookAt(pos, pos + lastForward)
			local desiredCamPos = (behindCF * CFrame.new(CAMERA_OFFSET.X, CAMERA_OFFSET.Y, CAMERA_OFFSET.Z)).Position
			local desiredCamCF = CFrame.lookAt(desiredCamPos, pos + lastForward * 36 + Vector3.new(0, -16, 0))
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			cam.CFrame = cam.CFrame:Lerp(desiredCamCF, 1 - math.exp(-dt * 7))

			local targetFOV = 70 + speedFactor * 8
			cam.FieldOfView = cam.FieldOfView + (targetFOV - cam.FieldOfView) * (1 - math.exp(-dt * 5))
		end
	end

	if not isTokenAlive(token) then
		return
	end

	-- Transition into Free-Flight Selecting state (right where we braked, or at target biome if skipped/completed!)
	local arrivalBiome = BiomesConfig.GetBiomeAtZ(platform:GetPivot().Position.Z)
	local startOrder = if brakedToStop then arrivalBiome.Order else payload.HighestBiomeOrder
	enterSelectingState(token, startOrder, skipTourRequested and not brakedToStop)
end

-- =============================================================================
-- BUILD CUTSCENE UI OVERLAYS (Letterbox, Biome Banner, Skip, Selecting HUD, Reward, Snow Fade)
-- =============================================================================
local function buildCutsceneUI(gui: ScreenGui)
	-- Black Letterbox Bars
	local topB = Instance.new("Frame")
	topB.Name = "TopLetterbox"
	topB.Size = UDim2.fromScale(1, 0)
	topB.Position = UDim2.fromScale(0, 0)
	topB.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	topB.BorderSizePixel = 0
	topB.ZIndex = 20
	topB.Parent = gui
	topLetterbox = topB

	local botB = Instance.new("Frame")
	botB.Name = "BotLetterbox"
	botB.Size = UDim2.fromScale(1, 0)
	botB.Position = UDim2.fromScale(0, 1)
	botB.AnchorPoint = Vector2.new(0, 1)
	botB.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	botB.BorderSizePixel = 0
	botB.ZIndex = 20
	botB.Parent = gui
	botLetterbox = botB

	-- Flyover Biome Name Banner
	local bBanner = Instance.new("Frame")
	bBanner.Name = "BiomeBanner"
	bBanner.Size = UDim2.fromOffset(440, 82)
	bBanner.Position = UDim2.fromScale(0.5, 0.14)
	bBanner.AnchorPoint = Vector2.new(0.5, 0)
	bBanner.BackgroundColor3 = Color3.fromRGB(16, 30, 52)
	bBanner.BackgroundTransparency = 0.12
	bBanner.BorderSizePixel = 0
	bBanner.Visible = false
	bBanner.ZIndex = 22
	bBanner.Parent = gui
	UITheme.AddCorner(bBanner, 18)
	UITheme.AddStroke(bBanner, UITheme.Colors.GoldLight, 3.5, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(bBanner, 8)
	biomeBanner = bBanner

	local bTitle = UITheme.CreateChunkyLabel(
		bBanner,
		"BiomeName",
		"STARTER MEADOW",
		UITheme.Colors.GreenLight,
		UITheme.Colors.DarkOutline,
		3.5
	)
	bTitle.Size = UDim2.new(0.92, 0, 0, 42)
	bTitle.Position = UDim2.new(0.5, 0, 0, 10)
	bTitle.AnchorPoint = Vector2.new(0.5, 0)
	bTitle.ZIndex = 23
	biomeBannerTitle = bTitle

	local bSub = UITheme.CreateChunkyLabel(
		bBanner,
		"BiomeSub",
		"UNLOCKED",
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		2.2
	)
	bSub.Size = UDim2.new(0.92, 0, 0, 22)
	bSub.Position = UDim2.new(0.5, 0, 1, -8)
	bSub.AnchorPoint = Vector2.new(0.5, 1)
	bSub.ZIndex = 23
	biomeBannerSub = bSub

	-- Golden >> SKIP Button (Ref Image 4 — skips flight tour AND jump/slash/reveal suspense!)
	local sBtn = UITheme.CreateGlossyButton(gui, {
		Name = "SkipTourBtn",
		Text = ">> SKIP",
		Size = UDim2.fromOffset(154, 52),
		Position = UDim2.new(1, -24, 1, -76),
		AnchorPoint = Vector2.new(1, 1),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			if state == "Summoning" or state == "Flying" then
				skipTourRequested = true
			elseif state == "JumpDown" or state == "Slash" then
				skipRevealRequested = true
			elseif state == "Reward" then
				EggHatchCutscene.RequestSkip()
				MysteryCutscene.RequestSkip()
			end
		end,
	})
	sBtn.Visible = false
	sBtn.ZIndex = 35
	skipBtn = sBtn
	diceOptions = DiceRush.controls(gui)

	-- EXIT HUNT Button available during Flight as well!
	local fExit = UITheme.CreateGlossyButton(gui, {
		Name = "FlightExitHuntBtn",
		Text = "EXIT HUNT",
		Size = UDim2.fromOffset(152, 52),
		Position = UDim2.new(0, 24, 1, -76),
		AnchorPoint = Vector2.new(0, 1),
		TopColor = UITheme.Colors.RedLight,
		BottomColor = UITheme.Colors.RedDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			task.spawn(runOutro, sessionToken, true)
		end,
	})
	fExit.Visible = false
	fExit.ZIndex = 25
	flightExitBtn = fExit

	-- Small compact S-brake hint pill shown during flight
	local fHint = Instance.new("Frame")
	fHint.Name = "FlightBrakeHintPill"
	fHint.Size = UDim2.fromOffset(290, 30)
	fHint.Position = UDim2.new(0.5, 0, 1, -82)
	fHint.AnchorPoint = Vector2.new(0.5, 1)
	fHint.BackgroundColor3 = Color3.fromRGB(14, 18, 34)
	fHint.BackgroundTransparency = 0.28
	fHint.BorderSizePixel = 0
	fHint.Visible = false
	fHint.ZIndex = 25
	fHint.Parent = gui
	UITheme.AddCorner(fHint, 14)
	UITheme.AddStroke(fHint, UITheme.Colors.GoldLight, 2, Enum.ApplyStrokeMode.Border)
	flightHintPill = fHint

	local fHintTxt = UITheme.CreateChunkyLabel(
		fHint,
		"FlightHintTxt",
		"Hold [S] to Brake / Stop",
		Color3.fromRGB(224, 236, 252),
		UITheme.Colors.DarkOutline,
		2
	)
	fHintTxt.Size = UDim2.fromScale(0.94, 0.78)
	fHintTxt.Position = UDim2.fromScale(0.5, 0.5)
	fHintTxt.AnchorPoint = Vector2.new(0.5, 0.5)
	fHintTxt.ZIndex = 26
	flightHintLbl = fHintTxt

	-- Custom Locked Cursor (mini vector padlock + red ring shown when hovering monsters in locked areas)
	local lCur = Instance.new("Frame")
	lCur.Name = "LockedCursor"
	lCur.Size = UDim2.fromOffset(30, 30)
	lCur.AnchorPoint = Vector2.new(0.5, 0.5)
	lCur.BackgroundColor3 = Color3.fromRGB(22, 16, 28)
	lCur.BackgroundTransparency = 0.25
	lCur.BorderSizePixel = 0
	lCur.Visible = false
	lCur.ZIndex = 50
	lCur.Parent = gui
	UITheme.AddCorner(lCur, 999)
	UITheme.AddStroke(lCur, UITheme.Colors.RedLight, 2.5, Enum.ApplyStrokeMode.Border)

	local lcShackle = Instance.new("Frame")
	lcShackle.Size = UDim2.fromOffset(10, 10)
	lcShackle.Position = UDim2.fromScale(0.5, 0.22)
	lcShackle.AnchorPoint = Vector2.new(0.5, 0)
	lcShackle.BackgroundTransparency = 1
	lcShackle.ZIndex = 51
	lcShackle.Parent = lCur
	UITheme.AddCorner(lcShackle, 999)
	UITheme.AddStroke(lcShackle, UITheme.Colors.RedLight, 2.2, Enum.ApplyStrokeMode.Border)

	local lcBody = Instance.new("Frame")
	lcBody.Size = UDim2.fromOffset(14, 11)
	lcBody.Position = UDim2.fromScale(0.5, 0.48)
	lcBody.AnchorPoint = Vector2.new(0.5, 0)
	lcBody.BackgroundColor3 = UITheme.Colors.RedLight
	lcBody.BorderSizePixel = 0
	lcBody.ZIndex = 52
	lcBody.Parent = lCur
	UITheme.AddCorner(lcBody, 3)
	lockedCursorFrame = lCur

	-- Selecting State HUD (Biome Banner, Altitude buttons, Lucky Hunt toggle, Exit, compact hint)
	local sel = Instance.new("Frame")
	sel.Name = "SelectingHUD"
	sel.Size = UDim2.fromScale(1, 1)
	sel.BackgroundTransparency = 1
	sel.Visible = false
	sel.ZIndex = 24
	sel.Parent = gui
	selectHud = sel

	local topCard = Instance.new("Frame")
	topCard.Name = "BiomeBannerCard"
	topCard.Size = UDim2.fromOffset(420, 48)
	topCard.Position = UDim2.new(0.5, 0, 0, 16)
	topCard.AnchorPoint = Vector2.new(0.5, 0)
	topCard.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
	topCard.BackgroundTransparency = 0.08
	topCard.BorderSizePixel = 0
	topCard.ZIndex = 25
	topCard.Parent = sel
	UITheme.AddCorner(topCard, 16)
	UITheme.AddStroke(topCard, UITheme.Colors.GoldLight, 3.5, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(topCard, 5)

	local selTitle = UITheme.CreateChunkyLabel(
		topCard,
		"SelTitle",
		"STARTER MEADOW",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		3
	)
	selTitle.Size = UDim2.fromScale(0.92, 0.72)
	selTitle.Position = UDim2.fromScale(0.5, 0.52)
	selTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	selTitle.ZIndex = 26
	selectBiomeTitle = selTitle

	local prompt =
		UITheme.CreateChunkyLabel(sel, "SlashPrompt", "SLASH A MONSTER!", UITheme.Colors.White, Color3.new(), 3)
	prompt.AnchorPoint = Vector2.new(0.5, 0)
	prompt.Position = UDim2.new(0.5, 0, 0, 74)
	prompt.Size = UDim2.fromScale(0.86, 0.08)
	prompt.ZIndex = 26
	local promptLimit = Instance.new("UISizeConstraint")
	promptLimit.MaxSize = Vector2.new(440, 42)
	promptLimit.Parent = prompt

	-- Touch / Mouse Altitude controls on right edge (Space / Ctrl also supported on desktop)
	local altUpBtn = UITheme.CreateGlossyButton(sel, {
		Name = "AltUpBtn",
		Text = "ALT +",
		Size = UDim2.fromOffset(82, 38),
		Position = UDim2.new(1, -20, 0.5, -24),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = UITheme.Colors.CyanLight,
		BottomColor = UITheme.Colors.CyanDark,
		CornerRadius = 12,
	})
	altUpBtn.MouseButton1Down:Connect(function()
		altHoldDir = 1
	end)
	altUpBtn.MouseButton1Up:Connect(function()
		altHoldDir = 0
	end)
	altUpBtn.MouseLeave:Connect(function()
		if altHoldDir == 1 then
			altHoldDir = 0
		end
	end)

	local altDnBtn = UITheme.CreateGlossyButton(sel, {
		Name = "AltDownBtn",
		Text = "ALT -",
		Size = UDim2.fromOffset(82, 38),
		Position = UDim2.new(1, -20, 0.5, 24),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = UITheme.Colors.CyanLight,
		BottomColor = UITheme.Colors.CyanDark,
		CornerRadius = 12,
	})
	altDnBtn.MouseButton1Down:Connect(function()
		altHoldDir = -1
	end)
	altDnBtn.MouseButton1Up:Connect(function()
		altHoldDir = 0
	end)
	altDnBtn.MouseLeave:Connect(function()
		if altHoldDir == -1 then
			altHoldDir = 0
		end
	end)

	-- Bottom Selecting Controls Bar (Exit Hunt + Lucky Hunt)
	local botBar = Instance.new("Frame")
	botBar.Name = "BottomControlsBar"
	botBar.Size = UDim2.new(1, -16, 0, 50)
	local barLimit = Instance.new("UISizeConstraint")
	barLimit.MaxSize = Vector2.new(388, 50)
	barLimit.Parent = botBar
	botBar.Position = UDim2.new(0.5, 0, 1, -42)
	botBar.AnchorPoint = Vector2.new(0.5, 1)
	botBar.BackgroundTransparency = 1
	botBar.ZIndex = 25
	botBar.Parent = sel

	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 12)
	bl.Parent = botBar

	UITheme.CreateGlossyButton(botBar, {
		Name = "ExitHuntBtn",
		Text = "EXIT HUNT",
		Size = UDim2.new(0.4, -6, 0, 46),
		TopColor = UITheme.Colors.RedLight,
		BottomColor = UITheme.Colors.RedDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			task.spawn(runOutro, sessionToken, true)
		end,
	})

	local _, lLbl = UITheme.CreateGlossyButton(botBar, {
		Name = "LuckyToggleBtn",
		IconKey = "lucky_hunt",
		Text = "LUCKY HUNT: OFF (0)",
		Size = UDim2.new(0.6, -6, 0, 46),
		TopColor = UITheme.Colors.PurpleLight,
		BottomColor = UITheme.Colors.PurpleDark,
		StrokeColor = UITheme.Colors.GoldLight,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			local data = StateController:GetData()
			if data and data.LuckyHunts.Charges > 0 then
				StateController:ToggleLucky()
				updateSelectBiomeBanner()
			else
				local offer = ShopConfig.NextLucky(if data then data.LuckyHunts.Purchases else nil)
				if data and offer.Id > 0 then
					StateController:OpenModal("LuckyDetails")
					return
				end
				AudioController:Play2D("ErrorBuzz")
				StateController.ToastReceived:Fire("Earn Lucky Hunts from the Event Pass!", UITheme.Colors.RedLight)
			end
		end,
	})
	luckyToggleLbl = lLbl

	-- Compact, smaller hint pill cleanly tucked below bottom buttons
	local hintPill = Instance.new("Frame")
	hintPill.Name = "ControlHintPill"
	hintPill.Size = UDim2.fromOffset(436, 22)
	hintPill.Position = UDim2.new(0.5, 0, 1, -12)
	hintPill.AnchorPoint = Vector2.new(0.5, 1)
	hintPill.BackgroundColor3 = Color3.fromRGB(14, 18, 34)
	hintPill.BackgroundTransparency = 0.35
	hintPill.BorderSizePixel = 0
	hintPill.ZIndex = 25
	hintPill.Parent = sel
	UITheme.AddCorner(hintPill, 11)

	local hintLbl = UITheme.CreateChunkyLabel(
		hintPill,
		"ControlHint",
		"WASD: Fly • Shift: Lock • RMB: Look • Space/Ctrl: Height • Click: Hunt",
		Color3.fromRGB(224, 236, 252),
		UITheme.Colors.DarkOutline,
		1.6
	)
	hintLbl.Size = UDim2.fromScale(0.95, 0.78)
	hintLbl.Position = UDim2.fromScale(0.5, 0.5)
	hintLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	hintLbl.ZIndex = 26

	-- Minimal projected hover name label (small text in rarity color, short fade-in, no card covering the monster)
	local hLbl = Instance.new("TextLabel")
	hLbl.Name = "HuntHoverLabel"
	hLbl.AnchorPoint = Vector2.new(0.5, 1)
	hLbl.Size = UDim2.fromOffset(220, 26)
	hLbl.BackgroundTransparency = 1
	hLbl.Font = UITheme.FontBold
	hLbl.Text = ""
	hLbl.TextSize = 18
	hLbl.TextColor3 = UITheme.Colors.White
	hLbl.TextTransparency = 1
	hLbl.Visible = false
	hLbl.ZIndex = 18
	hLbl.Parent = gui
	hoverLabel = hLbl

	local hStroke = Instance.new("UIStroke")
	hStroke.Color = UITheme.Colors.DarkOutline
	hStroke.Thickness = 2.5
	hStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hStroke.LineJoinMode = Enum.LineJoinMode.Round
	hStroke.Transparency = 1
	hStroke.Parent = hLbl
	hoverLabelStroke = hStroke

	-- Snow Outro Fade Overlay
	local fade = Instance.new("Frame")
	fade.Name = "SnowFadeOverlay"
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.fromRGB(10, 18, 34)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.Visible = false
	fade.ZIndex = 40
	fade.Parent = gui
	snowFadeOverlay = fade

	-- Subtle falling snow dots inside the fade overlay
	table.clear(snowFlakes)
	for _ = 1, 24 do
		local flake = Instance.new("Frame")
		flake.Size = UDim2.fromOffset(math.random(6, 12), math.random(6, 12))
		flake.Position = UDim2.fromScale(math.random(2, 98) / 100, math.random(4, 96) / 100)
		flake.BackgroundColor3 = UITheme.Colors.SnowCap
		flake.BackgroundTransparency = 0.25
		flake.BorderSizePixel = 0
		flake.ZIndex = 41
		flake.Parent = fade
		UITheme.AddCorner(flake, 6)
		table.insert(snowFlakes, flake)
	end
end

function HuntCutsceneController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "HuntCutsceneUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 25
	gui.Parent = playerGui
	cutsceneGui = gui
	persistentMaid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui)

	buildCutsceneUI(gui)
end

function HuntCutsceneController:Start()
	local reg = RemotesRegistry.Get()

	persistentMaid:Connect(reg.Events.EnterHuntZone.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.SessionId) ~= "string" then
			return
		end
		task.spawn(startHuntSequence, payload :: Types.EnterHuntPayload)
	end)

	persistentMaid:Connect(reg.Events.HuntApproved.OnClientEvent, function(result: any)
		if typeof(result) ~= "table" or result.SessionId ~= activeSessionId then
			return
		end
		waitingServerApproval = false
		local token = sessionToken
		task.spawn(function()
			local ok, err = xpcall(runJumpDownAndSlash, debug.traceback, token, result)
			if not ok then
				warn(err)
				if isTokenAlive(token) then
					HuntCutsceneController:CleanupAndRestore(true, true)
				end
			end
		end)
	end)

	persistentMaid:Connect(reg.Events.HuntRejected.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or payload.SessionId ~= activeSessionId then
			return
		end
		waitingServerApproval = false
		AudioController:Play2D("ErrorBuzz")
		StateController.ToastReceived:Fire(payload.Reason or "Cannot select that monster!", UITheme.Colors.RedLight)
	end)

	persistentMaid:Connect(reg.Events.HuntPositionCorrect.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or payload.SessionId ~= activeSessionId then
			return
		end
		if typeof(payload.Position) == "Vector3" then
			currentFreePlatPos = payload.Position
		end
		if typeof(payload.Reason) == "string" and payload.Reason ~= "" then
			AudioController:Play2D("ErrorBuzz", 0.9, 0.35)
			StateController.ToastReceived:Fire(`Locked! {payload.Reason}`, UITheme.Colors.RedLight)
		end
	end)

	-- Keep locked biome energy walls live-synced; plays shatter animation when Range unlocks a biome!
	local wallsInitialized = false
	persistentMaid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		syncLockedBiomeWalls(data.Range, wallsInitialized)
		wallsInitialized = true
		if state == "Selecting" then
			updateSelectBiomeBanner()
		end
	end))

	local initData = StateController:GetData()
	if initData then
		syncLockedBiomeWalls(initData.Range, false)
		wallsInitialized = true
	end

	-- Keep newly spawned & roaming wild monsters' dimmed/outline lock states synced continuously (4Hz)
	task.spawn(function()
		local activeFolder = Workspace:WaitForChild("ActiveMonsters", 15)
		if not activeFolder then
			return
		end
		syncLockedMonsterOutlines(getLivePlayerRange())
		persistentMaid:Connect(activeFolder.ChildAdded, function(child: Instance)
			task.defer(function()
				if child.Parent == activeFolder then
					updateMonsterOutlineForLock(child, getLivePlayerRange())
				end
			end)
		end)
		while activeFolder.Parent do
			task.wait(0.25)
			syncLockedMonsterOutlines(getLivePlayerRange())
		end
	end)
end

-- Helper exposed for automated QA testing in Studio
function HuntCutsceneController:SetShowRewardReveal(flag: boolean)
	SHOW_REWARD_REVEAL = flag
end

function HuntCutsceneController:ForceSkipTour()
	skipTourRequested = true
end

function HuntCutsceneController:ForceContinueReward()
	EggHatchCutscene.ForceContinue()
end

function HuntCutsceneController:ForceSkipReveal()
	skipRevealRequested = true
	EggHatchCutscene.RequestSkip()
	MysteryCutscene.RequestSkip()
end

function HuntCutsceneController:GetCutsceneGui(): ScreenGui?
	return cutsceneGui
end

return HuntCutsceneController
