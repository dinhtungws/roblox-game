--!strict

-- TrainingController (Phase 3 — Weapon Range Training):
--   - Step on Training Pad -> character stands in place facing the Top-Hat XX dummy
--   - Loops weapon slash animation using Animation Marker "Hit" (NEVER wait()), falling back
--     cleanly to ProceduralAnim (Motor6D + AnimationConstraint) when TrainingSlashAnim == ""
--   - All weapons share the same training interval.
--   - Each hit: floating "+X Range" text, dummy shake & white flash, weapon slash arc VFX, sparks, SFX
--   - Top bar: "RANGE: X / NEXT: <zone> a/b" with smooth fill
--   - Bottom-center LEAVE button + Boost Pills (x2 Range, x2 Cash) w/ live timers + x2 TAP button!

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local DummiesConfig = require(Config:WaitForChild("Dummies"))
local EventsConfig = require(Config:WaitForChild("Events"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local VoxelDummies = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelDummies"))
local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local ProceduralAnim = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("ProceduralAnim"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))

local TrainingController = {
	Name = "TrainingController",
}

local localPlayer = Players.LocalPlayer
local persistentMaid = Maid.new()
local sessionMaid = Maid.new()

local isTraining = false
local reentryCooldownUntil = 0
local activeDummyModel: Model? = nil
local activeDummyBaseCF: CFrame? = nil
local activeAnimHandle: ProceduralAnim.AnimHandle? = nil
local activeTrack: AnimationTrack? = nil
local savedWalkSpeed = 16
local savedJumpPower = 50
local sessionRangeGained = 0
local lastGainPerHit = 0
local tapBoostEndsAt = 0

-- Training Overlay UI refs
local trainOverlay: Frame? = nil
local topBarFrame: Frame? = nil
local topBarLbl: TextLabel? = nil
local topBarFill: Frame? = nil
local activeStateLbl: TextLabel? = nil
local rangePillLbl: TextLabel? = nil
local cashPillLbl: TextLabel? = nil
local tapBoostBtn: TextButton? = nil
local tapBoostActiveBadge: Frame? = nil
local tapBoostActiveLbl: TextLabel? = nil
local dummyUpgradeLbl: TextLabel? = nil
local popupAnchor: Frame? = nil

local function getCurrentSlashSpeed(): number
	return if os.clock() < tapBoostEndsAt then BalanceConfig.Training.TapBoostMultiplier else 1
end

local function updateTopProgressBar()
	local data = StateController:GetData()
	if not data or not topBarLbl or not topBarFill then
		return
	end
	local nextBiome = BiomesConfig.GetNextLocked(data.Range)
	if nextBiome then
		local ratio = math.clamp(data.Range / math.max(1, nextBiome.RequiredRange), 0, 1)
		topBarLbl.Text = `RANGE: {NumberFormat.Range(data.Range)}  /  NEXT: {nextBiome.Name} ({NumberFormat.Abbreviate(
			data.Range
		)}/{NumberFormat.Abbreviate(nextBiome.RequiredRange)})`
		TweenService:Create(topBarFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(math.max(0.03, ratio), 1),
		}):Play()
	else
		local last = BiomesConfig.List[#BiomesConfig.List]
		topBarLbl.Text = if data.Range >= last.FullRange
			then "ALL BIOMES 100% OPEN!"
			else `{last.Name} • {NumberFormat.Range(data.Range)} / {NumberFormat.Range(last.FullRange)}`
		topBarFill.Size = UDim2.fromScale(BiomesConfig.GetOpenFraction(last, data.Range), 1)
	end

	local nextDummy = DummiesConfig.GetNext(data.DummyTier)
	if dummyUpgradeLbl then
		dummyUpgradeLbl.Text = if nextDummy
			then `UPGRADE DUMMY ({NumberFormat.Cash(nextDummy.Price)})`
			else "DUMMY MAXED!"
	end

	if activeStateLbl then
		local dummyCfg = DummiesConfig.Get(data.DummyTier)
		local rateStr = if lastGainPerHit > 0
			then `+{NumberFormat.Abbreviate(lastGainPerHit)}/hit`
			else `+{NumberFormat.Abbreviate(dummyCfg.RangePerHit)}/hit`
		activeStateLbl.Text =
			`TRAINING ACTIVE  •  Tier {data.DummyTier} {dummyCfg.Name}  •  {rateStr}  •  Session: +{NumberFormat.Abbreviate(
				sessionRangeGained
			)}`
	end
end

local function updateBoostTimers()
	local data = StateController:GetData()
	if not data then
		return
	end
	local now = os.time()
	if rangePillLbl then
		local rem = data.Boosts.RangeX2Until - now
		rangePillLbl.Text = if rem > 0
			then `×2  {NumberFormat.TimerMMSS(rem)}`
			else `×2  {EventsConfig.BoostPillCostBlizzard} ❄`
	end
	if cashPillLbl then
		local rem = data.Boosts.CashX2Until - now
		cashPillLbl.Text = if rem > 0
			then `×2  {NumberFormat.TimerMMSS(rem)}`
			else `×2  {EventsConfig.BoostPillCostBlizzard} ❄`
	end

	-- Live countdown on x2 Tap Boost active badge
	if tapBoostActiveBadge and tapBoostActiveBadge.Visible and tapBoostActiveLbl then
		local rem = math.max(0, tapBoostEndsAt - os.clock())
		tapBoostActiveLbl.Text = if rem > 0.05 then string.format("x2 ACTIVE! %.1fs", rem) else "x2 SPEED!"
	end
end

local function spawnScreenGainPopup(gain: number, isX2: boolean)
	local anchor = popupAnchor
	if not anchor then
		return
	end
	local lbl = UITheme.CreateChunkyLabel(
		anchor,
		"GainPopup",
		if isX2 then `+{NumberFormat.Abbreviate(gain)} RANGE (x2!)` else `+{NumberFormat.Abbreviate(gain)} RANGE`,
		if isX2 then Color3.fromRGB(224, 146, 255) else Color3.fromRGB(112, 255, 134),
		UITheme.Colors.NearBlack,
		2.8
	)
	local jitterX = (math.random() - 0.5) * 90
	lbl.Size = UDim2.fromOffset(260, 34)
	lbl.Position = UDim2.new(0.5, jitterX, 0.5, 0)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.ZIndex = 12

	local tween = TweenService:Create(lbl, TweenInfo.new(0.72, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, jitterX, 0.5, -52),
		TextTransparency = 1,
	})
	local stroke = lbl:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, TweenInfo.new(0.72, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
	end
	tween.Completed:Connect(function()
		lbl:Destroy()
	end)
	tween:Play()
end

local trainSwingIndex = 0

local function shakeDummy()
	local dummy = activeDummyModel
	local baseCF = activeDummyBaseCF
	if not dummy or not baseCF or not dummy.PrimaryPart then
		return
	end
	VFXController:FlashModelWhite(dummy, 0.08)

	task.spawn(function()
		local offsets = {
			CFrame.Angles(math.rad(-14), math.rad(8), math.rad(10)),
			CFrame.Angles(math.rad(8), math.rad(-6), math.rad(-8)),
			CFrame.Angles(math.rad(-4), math.rad(3), math.rad(4)),
			CFrame.identity,
		}
		for _, rot in offsets do
			if not dummy.Parent then
				return
			end
			dummy:PivotTo(baseCF * rot)
			task.wait(0.035)
		end
	end)
end

local function onDraw()
	if isTraining then
		local data = StateController:GetData()
		AudioController:PlayBlade(if data then data.EquippedWeaponId else WeaponsConfig.DefaultWeaponId, "TrainDraw")
		VFXController:SetWeaponTrailEnabled(localPlayer.Character, true)
	end
end

local function onSlashHitMarker()
	if not isTraining then
		return
	end
	local reg = RemotesRegistry.Get()
	reg.Events.TrainHit:FireServer({})

	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local data = StateController:GetData()
	local swCfg = WeaponsConfig.GetOrDefault(if data then data.EquippedWeaponId else WeaponsConfig.DefaultWeaponId)
	local vfx = swCfg.Vfx

	AudioController:PlayBlade(swCfg.Id, "Train")

	local trailDur = if vfx then vfx.Trail.Lifetime * 0.8 else 0.18
	VFXController:SetWeaponTrailEnabled(char, true)
	task.delay(trailDur, function()
		VFXController:SetWeaponTrailEnabled(char, false)
	end)

	trainSwingIndex += 1
	if root and root:IsA("BasePart") then
		VFXController:SpawnWeaponSlash(root.CFrame * CFrame.new(0, 0.5, -2.2), swCfg, trainSwingIndex, 0.9, false)
	end

	local dummy = activeDummyModel
	local torso = dummy and dummy:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then
		VFXController:SpawnWeaponImpact(
			dummy,
			torso.Position,
			swCfg,
			false,
			not BalanceConfig.Training.CAMERA_SHAKE_TRAINING
		)
	end
	shakeDummy()

	-- Hit-stop slow-mo (0.08s) on blade impact!
	local hitStop = 0.08 / getCurrentSlashSpeed()
	if activeAnimHandle then
		activeAnimHandle:SetSpeed(0.06)
	end
	if activeTrack then
		activeTrack:AdjustSpeed(0.06)
	end
	task.delay(hitStop, function()
		if not isTraining then
			return
		end
		local spd = getCurrentSlashSpeed()
		if activeAnimHandle then
			activeAnimHandle:SetSpeed(spd)
		end
		if activeTrack then
			activeTrack:AdjustSpeed(spd)
		end
	end)
end

function TrainingController:StopTraining()
	if not isTraining then
		return
	end
	isTraining = false
	tapBoostEndsAt = 0
	if tapBoostBtn then
		tapBoostBtn.Visible = false
	end
	if tapBoostActiveBadge then
		tapBoostActiveBadge.Visible = false
	end
	reentryCooldownUntil = os.clock() + 1.4

	if activeAnimHandle then
		activeAnimHandle:Stop()
		activeAnimHandle = nil
	end
	if activeTrack then
		pcall(function()
			activeTrack:Stop(0.15)
		end)
		activeTrack = nil
	end
	sessionMaid:DoCleaning()

	local char = localPlayer.Character
	VFXController:SetWeaponTrailEnabled(char, false)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") then
		root.Anchored = false
		-- Step cleanly off the training pad so normal movement resumes without immediately re-entering
		root.CFrame = root.CFrame * CFrame.new(0, 0, 3.5)
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if hum then
		hum.WalkSpeed = savedWalkSpeed
		hum.JumpPower = savedJumpPower
		hum.AutoRotate = true
	end

	-- Explicitly restore default Custom camera and Humanoid subject
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		if hum then
			cam.CameraSubject = hum
		end
	end

	if trainOverlay then
		trainOverlay.Visible = false
	end
	activeDummyModel = nil
	activeDummyBaseCF = nil
	sessionRangeGained = 0
	lastGainPerHit = 0

	RemotesRegistry.Get().Events.TrainLeave:FireServer()
end

function TrainingController:IsTraining(): boolean
	return isTraining
end

local function startTrainingAtPad(pad: BasePart)
	if isTraining or os.clock() < reentryCooldownUntil then
		return
	end
	if not StateController:IsHUDVisible() then
		return -- Do not interrupt active Hunt Cutscene
	end

	local myPlotIdx = localPlayer:GetAttribute("PlotIndex")
	local padPlotIdx = pad:GetAttribute("PlotIndex")
	if myPlotIdx ~= nil and padPlotIdx ~= myPlotIdx then
		StateController.ToastReceived:Fire("Train on your own plot's dummy!", UITheme.Colors.GoldLight)
		reentryCooldownUntil = os.clock() + 1.5
		return
	end

	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and root:IsA("BasePart") and hum and hum.Health > 0) then
		return
	end
	if char:GetAttribute("HeldItemKind") ~= "Weapon" then
		StateController.ToastReceived:Fire("Equip a weapon from your Backpack to train!", UITheme.Colors.GoldLight)
		reentryCooldownUntil = os.clock() + 1.5
		return
	end
	local station = pad.Parent
	local dummy = station and station:FindFirstChild("TrainingDummy")
	local standCF = pad:GetAttribute("StandCFrame")
	if not (dummy and dummy:IsA("Model") and dummy.PrimaryPart and typeof(standCF) == "CFrame") then
		return
	end

	isTraining = true
	if not BalanceConfig.Training.CAMERA_SHAKE_TRAINING then
		VFXController:ClearCameraShake()
	end
	sessionRangeGained = 0
	lastGainPerHit = 0
	StateController:CloseModals()
	activeDummyModel = dummy
	activeDummyBaseCF = dummy:GetPivot()

	savedWalkSpeed = if hum.WalkSpeed > 0 then hum.WalkSpeed else 16
	savedJumpPower = if hum.JumpPower > 0 then hum.JumpPower else 50
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.AutoRotate = false

	-- Snap character neatly onto pad facing the dummy
	local dummyPos = dummy.PrimaryPart.Position
	local standPos = (standCF :: CFrame).Position
	local lookTarget = Vector3.new(dummyPos.X, standPos.Y, dummyPos.Z)
	-- Stand nearer for compact weapons, leaving room for a full polearm swing.
	local weapon = char:FindFirstChild("EquippedWeaponModel")
	local tip = weapon and weapon:FindFirstChild("TipAttachment", true)
	local reach = if tip and tip:IsA("Attachment") then tip.Position.Magnitude else 3.9
	local distance = math.clamp(3.3 + reach * 0.5, 4.55, 6.0)
	local step = math.clamp((lookTarget - standPos).Magnitude - distance, 0, 2.8)
	root.CFrame = CFrame.lookAt(standPos, lookTarget) * CFrame.new(0, 0, -step)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true

	RemotesRegistry.Get().Events.TrainEnter:FireServer()

	if trainOverlay then
		trainOverlay.Visible = true
	end
	updateTopProgressBar()
	updateBoostTimers()

	-- Safety cleanup if character dies or is removed mid-training
	sessionMaid:Connect(hum.Died, function()
		TrainingController:StopTraining()
	end)
	sessionMaid:Connect(char.AncestryChanged, function()
		if not char:IsDescendantOf(Workspace) then
			TrainingController:StopTraining()
		end
	end)

	-- Play Animation with "Hit" marker (NEVER wait()), or ProceduralAnim Motor6D/AnimationConstraint fallback
	local animId = AssetsConfig.Animations.TrainingSlashAnim
	local speed = getCurrentSlashSpeed()
	local animator = hum:FindFirstChildOfClass("Animator")

	if animId ~= "" and animId ~= "rbxassetid://0" and animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = animId
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		track:AdjustSpeed(speed)
		sessionMaid:Connect(track:GetMarkerReachedSignal("Hit"), onSlashHitMarker)
		track:Play(0.1)
		activeTrack = track
		sessionMaid:GiveTask(anim)
	else
		activeAnimHandle =
			ProceduralAnim.PlayLoopingSlash(char, DummiesConfig.BaseSlashPeriod, speed, onSlashHitMarker, onDraw)
	end
end

local function buildTrainingUI(parent: Instance)
	local overlay = Instance.new("Frame")
	overlay.Name = "TrainingOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.Visible = false
	overlay.Parent = parent
	trainOverlay = overlay

	-- TOP BAR: "RANGE: X / NEXT: <zone> a/b"
	local barFrame = Instance.new("Frame")
	barFrame.Name = "RangeTopBar"
	barFrame.Size = UDim2.fromOffset(520, 48)
	barFrame.Position = UDim2.new(0.5, 0, 0, 14)
	barFrame.AnchorPoint = Vector2.new(0.5, 0)
	barFrame.BackgroundColor3 = Color3.fromRGB(16, 28, 48)
	barFrame.BorderSizePixel = 0
	barFrame.Parent = overlay
	UITheme.AddCorner(barFrame, 15)
	UITheme.AddStroke(barFrame, UITheme.Colors.GoldLight, 3.5, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(barFrame, 6)
	topBarFrame = barFrame

	local fill = Instance.new("Frame")
	fill.Name = "ProgressFill"
	fill.Size = UDim2.fromScale(0.25, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fill.BorderSizePixel = 0
	fill.ZIndex = 2
	fill.Parent = barFrame
	UITheme.AddCorner(fill, 13)
	UITheme.AddGradient(fill, Color3.fromRGB(92, 242, 118), Color3.fromRGB(24, 178, 66), 90)
	topBarFill = fill

	local barText = UITheme.CreateChunkyLabel(
		barFrame,
		"BarText",
		"RANGE: 25m / NEXT: Desert Canyon (25/120)",
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		3
	)
	barText.Size = UDim2.fromScale(0.94, 0.72)
	barText.Position = UDim2.fromScale(0.5, 0.5)
	barText.AnchorPoint = Vector2.new(0.5, 0.5)
	barText.ZIndex = 4
	topBarLbl = barText

	-- ACTIVE TRAINING STATE PILL (shows live Dummy tier, +Range/hit, and session total)
	local statePill = Instance.new("Frame")
	statePill.Name = "ActiveStatePill"
	statePill.Size = UDim2.fromOffset(500, 30)
	statePill.Position = UDim2.new(0.5, 0, 0, 68)
	statePill.AnchorPoint = Vector2.new(0.5, 0)
	statePill.BackgroundColor3 = Color3.fromRGB(18, 24, 46)
	statePill.BackgroundTransparency = 0.12
	statePill.BorderSizePixel = 0
	statePill.Parent = overlay
	UITheme.AddCorner(statePill, 10)
	UITheme.AddStroke(statePill, Color3.fromRGB(74, 222, 128), 2, Enum.ApplyStrokeMode.Border)

	local stateLbl = UITheme.CreateChunkyLabel(
		statePill,
		"StateLbl",
		"TRAINING ACTIVE  •  Tier 1  •  +2/hit  •  Session: +0",
		Color3.fromRGB(148, 255, 178),
		UITheme.Colors.NearBlack,
		2
	)
	stateLbl.Size = UDim2.fromScale(0.95, 0.8)
	stateLbl.Position = UDim2.fromScale(0.5, 0.5)
	stateLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	activeStateLbl = stateLbl

	-- BOOST PILLS STACK (under active state pill: x2 Range + x2 Cash with timers)
	local pillsRow = Instance.new("Frame")
	pillsRow.Name = "BoostPills"
	pillsRow.Size = UDim2.fromOffset(620, 40)
	pillsRow.Position = UDim2.new(0.5, 0, 0, 108)
	pillsRow.AnchorPoint = Vector2.new(0.5, 0)
	pillsRow.BackgroundTransparency = 1
	pillsRow.Parent = overlay

	-- Anchor for screen-space floating "+X RANGE" popups
	local pAnchor = Instance.new("Frame")
	pAnchor.Name = "GainPopupAnchor"
	pAnchor.Size = UDim2.fromOffset(300, 40)
	pAnchor.Position = UDim2.new(0.5, 0, 0, 166)
	pAnchor.AnchorPoint = Vector2.new(0.5, 0)
	pAnchor.BackgroundTransparency = 1
	pAnchor.Parent = overlay
	popupAnchor = pAnchor

	local pLayout = Instance.new("UIListLayout")
	pLayout.FillDirection = Enum.FillDirection.Horizontal
	pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pLayout.Padding = UDim.new(0, 12)
	pLayout.Parent = pillsRow

	local reg = RemotesRegistry.Get()
	local function decorate(button: GuiButton, label: TextLabel, key: string)
		local icon = Instance.new("ImageLabel")
		icon.Name = "BoostIcon"
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromOffset(36, 36)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 7, 0.5, 0)
		icon.ZIndex = label.ZIndex + 1
		AssetsConfig.SetIcon(icon, key)
		icon.Parent = button
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.new(0, 47, 0.5, 0)
		label.Size = UDim2.new(1, -55, 1, -8)
		label.TextScaled = true
	end
	local rangeButton, rLbl = UITheme.CreateGlossyButton(pillsRow, {
		Name = "RangeX2Pill",
		Text = `×2  {EventsConfig.BoostPillCostBlizzard} ❄`,
		Size = UDim2.fromOffset(174, 46),
		TopColor = UITheme.Colors.PurpleLight,
		BottomColor = UITheme.Colors.PurpleDark,
		CornerRadius = 12,
		OnClick = function()
			AudioController:Play2D("UIClick")
			reg.Events.ActivateBoost:FireServer({ BoostId = "RangeX2" })
		end,
	})
	decorate(rangeButton, rLbl, "range_power")
	rangePillLbl = rLbl

	local cashButton, cLbl = UITheme.CreateGlossyButton(pillsRow, {
		Name = "CashX2Pill",
		Text = `×2  {EventsConfig.BoostPillCostBlizzard} ❄`,
		Size = UDim2.fromOffset(174, 46),
		TopColor = UITheme.Colors.GreenLight,
		BottomColor = UITheme.Colors.GreenDark,
		CornerRadius = 12,
		OnClick = function()
			AudioController:Play2D("UIClick")
			reg.Events.ActivateBoost:FireServer({ BoostId = "CashX2" })
		end,
	})
	decorate(cashButton, cLbl, "cash")
	cashPillLbl = cLbl

	-- RIGHT-CENTER PURPLE "x2 TAP" RHYTHM BUTTON (server owns 2s duration & 5s reappear timers!)
	local tapBtn = UITheme.CreateGlossyButton(overlay, {
		Name = "TapX2Btn",
		Text = "",
		Size = UDim2.fromScale(0.16, 0.16),
		Position = UDim2.fromScale(0.75, 0.47),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TopColor = Color3.fromRGB(219, 145, 255),
		BottomColor = Color3.fromRGB(131, 42, 225),
		StrokeColor = Color3.new(),
		CornerRadius = 100,
		OnClick = function()
			AudioController:Play2D("CashRegister", 1.35)
			reg.Events.ActivateBoost:FireServer({ BoostId = "TapX2" })
			local char = localPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				VFXController:SpawnPowerAura(root.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(192, 112, 255))
			end
		end,
	})
	tapBoostBtn = tapBtn
	tapBtn.Visible = false
	local lip = tapBtn:FindFirstChild("BottomLip")
	if lip then
		lip:Destroy()
	end
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.Parent = tapBtn
	local bounds = Instance.new("UISizeConstraint")
	bounds.Parent = tapBtn
	bounds.MinSize = Vector2.new(62, 62)
	bounds.MaxSize = Vector2.new(155, 155)
	local hand = Instance.new("TextLabel")
	hand.BackgroundTransparency = 1
	hand.Text = "👆"
	hand.TextScaled = true
	hand.Size = UDim2.fromScale(0.54, 0.57)
	hand.Position = UDim2.fromScale(0.23, 0.20)
	hand.ZIndex = 10
	hand.Parent = tapBtn
	local count = hand:Clone()
	count.Text = "x2"
	count.Font = Enum.Font.FredokaOne
	count.TextColor3 = Color3.new(1, 1, 1)
	count.Size = UDim2.fromScale(0.43, 0.34)
	count.Position = UDim2.fromScale(0.68, 0.69)
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Parent = count
	count.Parent = tapBtn
	TweenService:Create(
		tapBtn,
		TweenInfo.new(0.72, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.75, 0.45) }
	):Play()

	-- Active x2 indicator pill (displayed only while server reports BoostActive == true)
	local activeBadge = Instance.new("Frame")
	activeBadge.Name = "TapX2ActiveBadge"
	activeBadge.Size = UDim2.fromOffset(156, 40)
	activeBadge.Position = UDim2.fromScale(0.76, 0.56)
	activeBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	activeBadge.BackgroundColor3 = Color3.fromRGB(122, 42, 224)
	activeBadge.BorderSizePixel = 0
	activeBadge.Visible = false
	activeBadge.Parent = overlay
	UITheme.AddCorner(activeBadge, 14)
	UITheme.AddStroke(activeBadge, UITheme.Colors.GoldLight, 3, Enum.ApplyStrokeMode.Border)
	local activeLbl = UITheme.CreateChunkyLabel(
		activeBadge,
		"ActiveLbl",
		"x2 SPEED!",
		UITheme.Colors.GoldLight,
		UITheme.Colors.NearBlack,
		2.4
	)
	activeLbl.Size = UDim2.fromScale(0.92, 0.78)
	activeLbl.Position = UDim2.fromScale(0.5, 0.5)
	activeLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	tapBoostActiveBadge = activeBadge
	tapBoostActiveLbl = activeLbl

	-- BOTTOM-CENTER LEAVE + UPGRADE DUMMY BAR
	local bottomRow = Instance.new("Frame")
	bottomRow.Name = "TrainingBottomRow"
	bottomRow.Size = UDim2.fromOffset(420, 56)
	bottomRow.Position = UDim2.new(0.5, 0, 1, -104)
	bottomRow.AnchorPoint = Vector2.new(0.5, 1)
	bottomRow.BackgroundTransparency = 1
	bottomRow.Parent = overlay

	local bLayout = Instance.new("UIListLayout")
	bLayout.FillDirection = Enum.FillDirection.Horizontal
	bLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bLayout.Padding = UDim.new(0, 14)
	bLayout.Parent = bottomRow

	UITheme.CreateGlossyButton(bottomRow, {
		Name = "LeaveBtn",
		Text = "LEAVE",
		Size = UDim2.fromOffset(150, 52),
		TopColor = UITheme.Colors.RedLight,
		BottomColor = UITheme.Colors.RedDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			TrainingController:StopTraining()
		end,
	})

	local _, upgLbl = UITheme.CreateGlossyButton(bottomRow, {
		Name = "UpgradeDummyBtn",
		Text = "UPGRADE DUMMY",
		Size = UDim2.fromOffset(240, 52),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 14,
		OnClick = function()
			AudioController:Play2D("UIClick")
			task.spawn(function()
				local res = reg.Functions.UpgradeDummy:InvokeServer()
				if typeof(res) == "table" and not res.Ok and res.Message then
					AudioController:Play2D("ErrorBuzz")
					StateController.ToastReceived:Fire(res.Message, UITheme.Colors.RedLight)
				elseif typeof(res) == "table" and res.Ok then
					AudioController:Play2D("CashRegister")
				end
			end)
		end,
	})
	dummyUpgradeLbl = upgLbl
end

local function bindTrainingPads()
	local function attachPad(inst: Instance)
		if not inst:IsA("BasePart") then
			return
		end
		persistentMaid:Connect(inst.Touched, function(hit: BasePart)
			local char = localPlayer.Character
			if char and hit:IsDescendantOf(char) then
				startTrainingAtPad(inst)
			end
		end)
	end
	for _, inst in CollectionService:GetTagged("TrainingPad") do
		attachPad(inst)
	end
	persistentMaid:Connect(CollectionService:GetInstanceAddedSignal("TrainingPad"), attachPad)
end

function TrainingController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TrainingHUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 12
	gui.Parent = playerGui
	persistentMaid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(740, 575))

	buildTrainingUI(gui)
end

local function clap(coach: Instance, t: number)
	local base = coach:GetAttribute("Base")
	local cam = workspace.CurrentCamera
	if not cam or not base or (cam.CFrame.Position - base.Position).Magnitude > 110 then
		return
	end
	-- Hold the palms together briefly at impact.
	local open = math.max(0, 0.45 + 0.55 * math.cos(t * 13))
	for _, side in { -1, 1 } do
		local arm = coach:FindFirstChild("Arm" .. side)
		local palm = coach:FindFirstChild("Palm" .. side)
		if arm and arm:IsA("BasePart") and palm and palm:IsA("BasePart") then
			local elbow = Vector3.new(side * 1.17, 2.88, -0.64)
			local hand = Vector3.new(
				side * (0.22 + 0.86 * open),
				3.57 - 0.24 * open + 0.06 * math.sin(t * 6.5),
				-1.45 - 0.44 * open
			)
			arm.Size = Vector3.new(0.5, 0.5, (hand - elbow).Magnitude)
			arm.CFrame = base * CFrame.lookAt((elbow + hand) * 0.5, hand)
			palm.CFrame = base * CFrame.new(hand) * CFrame.Angles(-0.25, 0, -side * open * 0.2)
		end
	end
end
function TrainingController:Start()
	local elapsed = 0
	persistentMaid:Connect(RunService.Heartbeat, function(dt)
		elapsed += dt
		if elapsed < 1 / 30 then
			return
		end
		elapsed = 0
		for _, coach in CollectionService:GetTagged("TrainingCoach") do
			clap(coach, os.clock())
		end
	end)
	persistentMaid:Connect(CollectionService:GetInstanceAddedSignal("TrainingAura"), VoxelDummies.AttachAura)
	for _, step in CollectionService:GetTagged("TrainingAura") do
		VoxelDummies.AttachAura(step)
	end
	bindTrainingPads()

	local reg = RemotesRegistry.Get()
	persistentMaid:Connect(reg.Events.TrainBoostSync.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		if not isTraining then
			return
		end
		local iconVisible = payload.IconVisible == true
		local boostActive = payload.BoostActive == true
		if tapBoostBtn then
			tapBoostBtn.Visible = iconVisible
		end
		if tapBoostActiveBadge then
			tapBoostActiveBadge.Visible = (not iconVisible) and boostActive
		end
		tapBoostEndsAt = if boostActive then os.clock() + payload.Remaining else 0
		local speed = getCurrentSlashSpeed()
		if activeAnimHandle then
			activeAnimHandle:SetSpeed(speed)
		end
		if activeTrack then
			activeTrack:AdjustSpeed(speed)
		end
	end)

	persistentMaid:Connect(reg.Events.TrainFeedback.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.Gain) ~= "number" then
			return
		end
		local gain = payload.Gain :: number
		local isX2 = payload.IsX2 == true
		sessionRangeGained += gain
		lastGainPerHit = gain
		updateTopProgressBar()
		spawnScreenGainPopup(gain, isX2)

		if topBarFrame then
			TweenService:Create(topBarFrame, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(532, 52),
			}):Play()
			task.delay(0.09, function()
				if topBarFrame then
					TweenService
						:Create(topBarFrame, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							Size = UDim2.fromOffset(520, 48),
						})
						:Play()
				end
			end)
		end

		local dummy = activeDummyModel
		local torso = dummy and dummy:FindFirstChild("Torso")
		local pos = if torso and torso:IsA("BasePart")
			then torso.Position + Vector3.new(0, 2.5, 0)
			else (localPlayer.Character and localPlayer.Character:GetPivot().Position or Vector3.zero)

		local label = if isX2
			then `+{NumberFormat.Abbreviate(gain)} RANGE (x2!)`
			else `+{NumberFormat.Abbreviate(gain)} RANGE`
		VFXController:SpawnFloatingText(
			pos,
			label,
			if isX2 then Color3.fromRGB(216, 128, 255) else Color3.fromRGB(98, 255, 118),
			if isX2 then 8.5 else 7.2
		)
	end)

	persistentMaid:GiveTask(StateController.DataChanged:Connect(function()
		if isTraining then
			updateTopProgressBar()
		end
	end))

	-- Live 0.2s boost countdown refresh while training
	local acc = 0
	persistentMaid:Connect(RunService.Heartbeat, function(dt: number)
		if not isTraining then
			return
		end
		if not localPlayer.Character or localPlayer.Character:GetAttribute("HeldItemKind") ~= "Weapon" then
			TrainingController:StopTraining()
			return
		end
		acc += dt
		if acc >= 0.2 then
			acc = 0
			updateBoostTimers()
		end
	end)

	-- Escape key cleanly leaves training and restores movement + camera
	persistentMaid:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not isTraining then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			AudioController:Play2D("UIClick")
			TrainingController:StopTraining()
		end
	end)
end

return TrainingController
