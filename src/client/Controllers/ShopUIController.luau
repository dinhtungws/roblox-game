--!strict

-- Browse, preview and equip the blacksmith's collection. Locked cards
-- retain their silhouette and play the same previews as owned weapons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local Dice = require(Config:WaitForChild("Dice"))
local DiceArt = require(script.Parent.Parent.Modules.DiceArt)
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local VoxelWeapons = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))
local Maid = require(Shared:WaitForChild("Maid"))

local WeaponPreview = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("WeaponPreview"))
local Motion = require(Config:WaitForChild("WeaponMotion"))
local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))

local ShopUIController = {
	Name = "ShopUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local CARD_WIDTH = 282
local CARD_GAP = 12
local CARD_STEP = CARD_WIDTH + CARD_GAP
local MAX_STALL_WALK_DIST = 28

local modalRoot: Frame? = nil
local balanceLbl: TextLabel? = nil
local scrollerRef: ScrollingFrame? = nil
local leftArrowBtn: TextButton? = nil
local rightArrowBtn: TextButton? = nil

type CardRefs = {
	Button: TextButton,
	Title: TextLabel,
	Gradient: UIGradient?,
	LockOverlay: Frame,
	LockReqLabel: TextLabel,
	PreviewTagLbl: TextLabel,
	IsLocked: boolean,
	Weapon: WeaponsConfig.WeaponConfig,
	Model: Model,
	BaseCF: CFrame,
	UpdateGlow: (number, boolean) -> (),
	Action: Motion.Action,
	WorldModel: WorldModel,
	PreviewOverlay: ImageLabel,
	PreviewFlash: Frame,
	GlowHalo: ImageLabel?,
	BorderShimmer: UIGradient?,
	PreviewUntil: number,
	PreviewStartedAt: number,
	SwingSign: number,
}

local cardRefsById: { [string]: CardRefs } = {}
local cardList: { CardRefs } = {}

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

-- Three beats with matching sound and a brief view of the signature effect.
local function playPedestalSlashPreview(refs: CardRefs)
	local sw = refs.Weapon
	local now = os.clock()
	refs.PreviewStartedAt = now
	refs.PreviewUntil = now + 1.55
	refs.SwingSign = -refs.SwingSign

	local vfx = sw.Vfx
	local capturedStart = now

	-- Temporarily lift LockOverlay during the full showcase so locked high-tier weapons show their 3D VFX clearly!
	if refs.IsLocked then
		refs.LockOverlay.Visible = false
	end
	refs.PreviewTagLbl.Text = if vfx then string.upper(vfx.Tagline) else ""
	refs.PreviewTagLbl.Visible = refs.PreviewTagLbl.Text ~= ""
	refs.PreviewTagLbl.TextTransparency = 0
	task.delay(1.58, function()
		if refs.PreviewStartedAt == capturedStart then
			refs.PreviewTagLbl.Visible = false
			refs.LockOverlay.Visible = refs.IsLocked
		end
	end)

	local function triggerSingleSlash(sign: number)
		AudioController:PlayBlade(sw.Id, "Preview")

		-- 1. Unique per-weapon 3D pedestal slash VFX
		local wm = refs.WorldModel
		if wm and wm.Parent then
			VFXController:PlayShopPedestalPreview(wm, sw, sign, false)
		end

		-- 2. Crisp additive crescent decal sweep overlay inside the Viewport box!
		local ov = refs.PreviewOverlay
		local fadeDur = 0.52
		local accentTint = if vfx and vfx.EffectId == "VoidTear"
			then vfx.Color2
			elseif sw.SlashColorKey == "Rainbow" then Color3.fromRGB(255, 224, 140)
			else sw.SlashColor
		ov.Visible = true
		ov.ImageColor3 = accentTint
		ov.ImageTransparency = 0.02
		ov.Rotation = if sign > 0 then -35 else 145
		ov.Size = UDim2.fromScale(0.55, 0.55)
		TweenService:Create(ov, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(1.24, 1.24),
			Rotation = ov.Rotation + 58 * sign,
			ImageTransparency = 1,
		}):Play()

		-- 3. Pedestal impact flash
		local fl = refs.PreviewFlash
		fl.BackgroundColor3 = if vfx and vfx.EffectId == "VoltageBolt"
			then Color3.fromRGB(255, 252, 200)
			else accentTint
		fl.BackgroundTransparency = if vfx and vfx.EffectId == "VoltageBolt" then 0.16 else 0.50
		TweenService:Create(fl, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		}):Play()
	end

	-- Swing 1 immediately, Swing 2 reverse cross-slash 0.48s later, Swing 3 flourish 0.96s later!
	triggerSingleSlash(refs.SwingSign)
	task.delay(0.48, function()
		if refs.PreviewStartedAt == capturedStart and modalRoot and modalRoot.Visible then
			refs.SwingSign = -refs.SwingSign
			triggerSingleSlash(refs.SwingSign)
		end
	end)
	task.delay(0.96, function()
		if refs.PreviewStartedAt == capturedStart and modalRoot and modalRoot.Visible then
			refs.SwingSign = -refs.SwingSign
			triggerSingleSlash(refs.SwingSign)
		end
	end)
end

local function updateCardStates(data: StateController.PlayerData)
	if balanceLbl then
		balanceLbl.Text = `CASH: {NumberFormat.Cash(data.Currencies.Cash)}   •   GEMS: {NumberFormat.Abbreviate(
			data.Currencies.Gems
		)}   •   RANGE: {NumberFormat.Range(data.Range)}`
	end

	for weaponId, refs in pairs(cardRefsById) do
		local sw = refs.Weapon
		local owned = data.OwnedWeapons[weaponId] == true
		local equipped = data.EquippedWeaponId == weaponId
		local reqRange = sw.RequiredRange or 0
		local eventOnly = sw == WeaponsConfig.BlizzardReward
		local isLocked = (not owned) and (eventOnly or data.Range < reqRange)
		local grad = refs.Gradient

		refs.IsLocked = isLocked
		if os.clock() >= refs.PreviewUntil then
			refs.LockOverlay.Visible = isLocked
		end
		if isLocked then
			refs.LockReqLabel.Text = if eventOnly
				then "BLIZZARD EXCHANGE"
				else `REQ {NumberFormat.Range(reqRange)} RANGE`
		end

		if equipped then
			refs.Title.Text = "EQUIPPED"
			refs.Title.TextColor3 = UITheme.Colors.GoldLight
			if grad then
				grad.Color = ColorSequence.new(Color3.fromRGB(48, 178, 92), Color3.fromRGB(22, 108, 52))
			end
		elseif owned then
			refs.Title.Text = "EQUIP"
			refs.Title.TextColor3 = UITheme.Colors.White
			if grad then
				grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("CBD2DE"))
			end
		elseif isLocked then
			refs.Title.Text = "LOCKED"
			refs.Title.TextColor3 = Color3.fromRGB(214, 222, 236)
			if grad then
				grad.Color = ColorSequence.new(Color3.fromRGB(84, 92, 112), Color3.fromRGB(48, 54, 70))
			end
		else
			local priceStr = if sw.Currency == "Gems"
				then `BUY {NumberFormat.Abbreviate(sw.Price)} GEMS`
				else `BUY {NumberFormat.Cash(sw.Price)}`
			refs.Title.Text = priceStr
			local canAfford = if sw.Currency == "Gems"
				then data.Currencies.Gems >= sw.Price
				else data.Currencies.Cash >= sw.Price
			refs.Title.TextColor3 = if canAfford then UITheme.Colors.White else Color3.fromRGB(255, 206, 206)
			if grad then
				if canAfford then
					grad.Color = ColorSequence.new(UITheme.Colors.GreenLight, UITheme.Colors.GreenDark)
				else
					grad.Color = ColorSequence.new(Color3.fromRGB(142, 88, 56), Color3.fromRGB(88, 48, 32))
				end
			end
		end
	end
end

local function showWeaponDice(parent: Frame, sw: WeaponsConfig.WeaponConfig)
	local tiers = Dice.GetWeaponRow(sw.DiceRank)
	local inset = Instance.new("Frame")
	inset.Name = "HuntDice"
	inset.Size = UDim2.new(1, 0, 0, 54)
	inset.BackgroundColor3 = UITheme.Colors.NavyDeep
	inset.ZIndex = 25
	inset.LayoutOrder = 1
	inset.Parent = parent
	UITheme.AddCorner(inset, 10)
	UITheme.AddStroke(inset, Color3.new(), 3)
	inset.BackgroundTransparency = 0.38

	local row = Instance.new("Frame")
	row.Size = UDim2.fromScale(1, 1)
	row.Position = UDim2.fromScale(0, 0)
	row.BackgroundTransparency = 1
	row.ZIndex = 26
	row.Parent = inset
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = row
	for i, tier in tiers do
		local die = DiceArt.die(row, tier, 3, i)
		die.body.LayoutOrder = i
		local width = if #tiers > 6 then 20 else 25
		die.body.Size = UDim2.fromOffset(width, width)
		die.idle:Destroy()
		die.flash:Destroy()
		die.glint.Parent:Destroy()
		die.tag:Destroy()
		die.shadow:Destroy()
	end
end

local function buildWeaponCard(parent: Instance, sw: WeaponsConfig.WeaponConfig)
	local rarity = RaritiesConfig.Get(sw.Rarity)

	local card = Instance.new("Frame")
	card.Name = "WeaponCard_" .. sw.Id
	card.LayoutOrder = sw.Order
	card.Size = UDim2.fromOffset(CARD_WIDTH, 442)
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.BorderSizePixel = 0
	card.ZIndex = 22
	card.Parent = parent
	UITheme.AddCorner(card, 16)
	local common = sw.Rarity == "Common"
	UITheme.AddGradient(
		card,
		if common then Color3.fromHex("B3C7EB") else rarity.LightColor,
		if common then Color3.fromHex("445279") else rarity.DarkColor,
		90
	)
	local cardStroke = UITheme.AddStroke(
		card,
		if sw.Rarity == "Secret"
				or sw.Rarity == "Mythic"
				or sw.Rarity == "Legendary"
			then Color3.new(1, 1, 1)
			else UITheme.Colors.NearBlack,
		if sw.Rarity == "Secret" then 4 else 3.5,
		Enum.ApplyStrokeMode.Border
	)
	local borderShimmer: UIGradient? = nil
	if sw.Rarity == "Secret" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 86, 132)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 224, 68)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(74, 242, 138)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(56, 206, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 102, 255)),
		})
		g.Parent = cardStroke
		borderShimmer = g
	elseif sw.Rarity == "Mythic" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 72, 104)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 214, 96)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 72, 104)),
		})
		g.Parent = cardStroke
		borderShimmer = g
	elseif sw.Rarity == "Legendary" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 64)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 252, 214)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 168, 28)),
		})
		g.Parent = cardStroke
		borderShimmer = g
	end

	local ribbon = Instance.new("Frame")
	ribbon.Name = "RarityRibbon"
	ribbon.Size = UDim2.fromOffset(132, 24)
	ribbon.Position = UDim2.new(0.5, 0, 0, 55)
	ribbon.AnchorPoint = Vector2.new(0.5, 0)
	ribbon.BackgroundColor3 = rarity.DarkColor:Lerp(Color3.new(1, 1, 1), 0.14)
	ribbon.BorderSizePixel = 0
	ribbon.ZIndex = 25
	ribbon.Parent = card
	ribbon.BackgroundTransparency = 1

	local rarLbl =
		UITheme.CreateChunkyLabel(ribbon, "RarityTxt", sw.Rarity, UITheme.Colors.White, UITheme.Colors.DarkOutline, 2)
	rarLbl.Size = UDim2.fromScale(0.92, 0.84)
	rarLbl.Position = UDim2.fromScale(0.5, 0.5)
	rarLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	rarLbl.ZIndex = 26

	-- Weapon Name
	local nameLbl =
		UITheme.CreateChunkyLabel(card, "Name", sw.Name, UITheme.Colors.White, UITheme.Colors.DarkOutline, 2.6)
	nameLbl.Size = UDim2.new(0.92, 0, 0, 38)
	nameLbl.Position = UDim2.new(0.5, 0, 0, 13)
	nameLbl.AnchorPoint = Vector2.new(0.5, 0)
	nameLbl.ZIndex = 25

	-- Glowing Stage Backdrop + Slowly Rotating 3D Weapon on Pedestal (NO overlapping "WHITE VFX" tag!)
	local stage = Instance.new("Frame")
	stage.Name = "WeaponStage"
	stage.Size = UDim2.new(0.9, 0, 0, 216)
	stage.Position = UDim2.new(0.5, 0, 0, 82)
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.BackgroundColor3 = Color3.new(1, 1, 1)
	stage.BackgroundTransparency = 1
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	stage.ZIndex = 23
	stage.Parent = card
	UITheme.AddCorner(stage, 14)

	-- Soft radial halo behind weapon (breathes with weapon rarity power tier)
	local haloRef: ImageLabel? = nil
	if AssetsConfig.VFX.SoftGlow ~= "" then
		local halo = Instance.new("ImageLabel")
		halo.Name = "GlowHalo"
		halo.Size = UDim2.fromScale(1.15, 1.15)
		halo.Position = UDim2.fromScale(0.5, 0.52)
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.BackgroundTransparency = 1
		halo.Image = AssetsConfig.VFX.SoftGlow
		halo.ImageColor3 = sw.SlashColor
		halo.ImageTransparency = math.clamp(0.56 - (sw.VfxPowerTier or 1) * 0.05, 0.22, 0.56)
		halo.ZIndex = 23
		halo.Parent = stage
		haloRef = halo
	end

	-- Compact tier pip tucked in top-left of stage (never overlaps weapon silhouette)
	local tierBadge = Instance.new("Frame")
	tierBadge.Name = "TierBadge"
	tierBadge.Size = UDim2.fromOffset(34, 18)
	tierBadge.Position = UDim2.fromOffset(6, 6)
	tierBadge.BackgroundColor3 = UITheme.Colors.NavyDeep
	tierBadge.BackgroundTransparency = 0.2
	tierBadge.BorderSizePixel = 0
	tierBadge.ZIndex = 25
	tierBadge.Parent = stage
	UITheme.AddCorner(tierBadge, 7)
	UITheme.AddStroke(tierBadge, rarity.LightColor, 1.5, Enum.ApplyStrokeMode.Border)

	local tierLbl =
		UITheme.CreateChunkyLabel(tierBadge, "TierTxt", `T{sw.Order}`, rarity.LightColor, UITheme.Colors.NearBlack, 1.6)
	tierLbl.Size = UDim2.fromScale(0.9, 0.85)
	tierLbl.Position = UDim2.fromScale(0.5, 0.5)
	tierLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	tierLbl.ZIndex = 26

	local vp = Instance.new("ViewportFrame")
	vp.Name = "WeaponVP"
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = 24
	vp.Parent = stage

	local swModel = VoxelWeapons.CreateWeaponModel(sw.VoxelStyleId, true)
	local grip = swModel.PrimaryPart :: BasePart
	local turnModel, baseCF, worldModel = UITheme.PopulateTurntableViewport(vp, swModel, {
		PedestalColor = sw.SlashAccent,
		PedestalBaseColor = rarity.DarkColor,
		YawDeg = 4,
		PitchDeg = 7,
		ZoomMult = 1.39,
		TiltDeg = -16,
		HoverGap = 0.32,
	})

	-- Slash Preview Overlay (triggered ONLY by clicking the PREVIEW button)
	local previewOverlay = Instance.new("ImageLabel")
	previewOverlay.Name = "SlashPreviewDecal"
	previewOverlay.Size = UDim2.fromScale(0.8, 0.8)
	previewOverlay.Position = UDim2.fromScale(0.5, 0.48)
	previewOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	previewOverlay.BackgroundTransparency = 1
	previewOverlay.Image = AssetsConfig.VFX.SlashArc
	previewOverlay.ImageTransparency = 1
	previewOverlay.Visible = false
	previewOverlay.ZIndex = 27
	previewOverlay.Parent = stage

	local previewFlash = Instance.new("Frame")
	previewFlash.Name = "PreviewFlash"
	previewFlash.Size = UDim2.fromScale(1, 1)
	previewFlash.BackgroundColor3 = sw.SlashColor
	previewFlash.BackgroundTransparency = 1
	previewFlash.BorderSizePixel = 0
	previewFlash.ZIndex = 26
	previewFlash.Parent = stage

	-- Temporary tagline shown ONLY while previewing VFX (never overlaps weapon at rest!)
	local previewTagLbl =
		UITheme.CreateChunkyLabel(stage, "PreviewTag", "", UITheme.Colors.GoldLight, UITheme.Colors.DarkOutline, 2.0)
	previewTagLbl.Size = UDim2.new(0.94, 0, 0, 20)
	previewTagLbl.Position = UDim2.new(0.5, 0, 1, -4)
	previewTagLbl.AnchorPoint = Vector2.new(0.5, 1)
	previewTagLbl.Visible = false
	previewTagLbl.ZIndex = 28

	-- Lock Overlay (visible when RequiredRange > player Range and weapon not owned)
	local lockOverlay = Instance.new("Frame")
	lockOverlay.Name = "LockOverlay"
	lockOverlay.Size = UDim2.new(1, 0, 0, 26)
	lockOverlay.AnchorPoint = Vector2.new(0, 1)
	lockOverlay.Position = UDim2.fromScale(0, 1)
	lockOverlay.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	lockOverlay.BackgroundTransparency = 0.07
	lockOverlay.Visible = false
	lockOverlay.ZIndex = 29
	lockOverlay.Parent = stage
	UITheme.AddCorner(lockOverlay, 14)

	local lockIcon = Instance.new("ImageLabel")
	lockIcon.Name = "LockIcon"
	lockIcon.Size = UDim2.fromOffset(17, 17)
	lockIcon.Position = UDim2.fromScale(0.09, 0.5)
	lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	lockIcon.BackgroundTransparency = 1
	lockIcon.Image = AssetsConfig.Icons.lock_white
	lockIcon.ScaleType = Enum.ScaleType.Fit
	lockIcon.ZIndex = 30
	lockIcon.Parent = lockOverlay
	UITheme.AddAspectRatio(lockIcon, 1)

	local lockReqLbl = UITheme.CreateChunkyLabel(
		lockOverlay,
		"ReqText",
		"REQ 120m RANGE",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		2.2
	)
	lockReqLbl.Size = UDim2.new(0.8, 0, 0, 19)
	lockReqLbl.Position = UDim2.fromScale(0.56, 0.5)
	lockReqLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lockReqLbl.TextScaled = true
	lockReqLbl.TextSize = 14
	lockReqLbl.ZIndex = 30

	-- Tap the model to preview its slash.
	local refs: CardRefs
	local previewBtn = Instance.new("TextButton")
	previewBtn.Name = "PreviewVfxBtn"
	previewBtn.Size = UDim2.fromScale(1, 1)
	previewBtn.BackgroundTransparency = 1
	previewBtn.Text = ""
	previewBtn.ZIndex = 30
	previewBtn.Parent = stage
	previewBtn.Activated:Connect(function()
		if refs then
			playPedestalSlashPreview(refs)
		end
	end)

	local statsContainer = Instance.new("Frame")
	statsContainer.Name = "StatsBars"
	statsContainer.Size = UDim2.new(0.9, 0, 0, 96)
	statsContainer.Position = UDim2.new(0.5, 0, 0, 306)
	statsContainer.AnchorPoint = Vector2.new(0.5, 0)
	statsContainer.BackgroundTransparency = 1
	statsContainer.ZIndex = 24
	statsContainer.Parent = card

	local statsList = Instance.new("UIListLayout")
	statsList.Padding = UDim.new(0, 3)
	statsList.SortOrder = Enum.SortOrder.LayoutOrder
	statsList.Parent = statsContainer

	showWeaponDice(statsContainer, sw)

	-- Glossy 3D BUY / EQUIP / EQUIPPED CTA Button
	local btn, titleLbl = UITheme.CreateGlossyButton(card, {
		Name = "ActionBtn",
		Text = `BUY {NumberFormat.Cash(sw.Price)}`,
		Size = UDim2.new(0.9, 0, 0, 58),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GreenLight,
		BottomColor = UITheme.Colors.GreenDark,
		CornerRadius = 12,
		OnHover = onHover,
		OnClick = function()
			onClick()
			task.spawn(function()
				local res = RemotesRegistry.Get().Functions.BuyWeapon:InvokeServer(sw.Id)
				if typeof(res) == "table" and not res.Ok then
					AudioController:Play2D("ErrorBuzz")
					StateController.ToastReceived:Fire(res.Message or "Cannot purchase!", UITheme.Colors.RedLight)
				else
					AudioController:Play2D("CashRegister")
				end
			end)
		end,
	})
	btn.ZIndex = 26

	refs = {
		Button = btn,
		Title = titleLbl,
		Gradient = btn:FindFirstChildOfClass("UIGradient"),
		LockOverlay = lockOverlay,
		LockReqLabel = lockReqLbl,
		PreviewTagLbl = previewTagLbl,
		IsLocked = false,
		Weapon = sw,
		Model = turnModel,
		BaseCF = baseCF,
		UpdateGlow = WeaponPreview.Glow(vp, grip, sw.Id),
		Action = Motion.Get(sw.Id).Action,
		WorldModel = worldModel,
		PreviewOverlay = previewOverlay,
		PreviewFlash = previewFlash,
		GlowHalo = haloRef,
		BorderShimmer = borderShimmer,
		PreviewUntil = 0,
		PreviewStartedAt = 0,
		SwingSign = 1,
	}
	cardRefsById[sw.Id] = refs
	table.insert(cardList, refs)
end

local function scrollByCards(deltaCards: number)
	local scroller = scrollerRef
	if not scroller then
		return
	end
	onClick()
	local maxScroll = math.max(0, scroller.AbsoluteCanvasSize.X - scroller.AbsoluteWindowSize.X)
	local currentSlot = math.floor(scroller.CanvasPosition.X / CARD_STEP + 0.5)
	local targetSlot = math.max(0, currentSlot + deltaCards)
	local targetX = math.clamp(targetSlot * CARD_STEP, 0, maxScroll)
	TweenService:Create(scroller, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CanvasPosition = Vector2.new(targetX, 0),
	}):Play()
end

local function buildShopUI(gui: ScreenGui)
	local panel = UITheme.CreateStorePanel(gui, {
		Name = "WeaponShopModal",
		Title = "Weapon Shop",
		Theme = "Green",
		Size = UDim2.fromOffset(996, 600),
		HeaderHeight = 84,
		OnHover = onHover,
		OnClose = function()
			onClick()
			StateController:CloseModals()
		end,
	})
	local modal = panel.Root
	modalRoot = modal

	-- Balance & Range bar
	local bal = UITheme.CreateChunkyLabel(
		modal,
		"Balance",
		"CASH: $0   •   GEMS: 0   •   RANGE: 0m",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		2.5
	)
	bal.Size = UDim2.new(0.52, 0, 0, 22)
	bal.Position = UDim2.new(1, -92, 0, 30)
	bal.AnchorPoint = Vector2.new(1, 0)
	bal.Parent = panel.Header

	bal.ZIndex = 24
	balanceLbl = bal

	-- Left & Right Glossy Scroll Arrow Buttons cleanly outside the card viewport
	local lArrow = UITheme.CreateGlossyButton(modal, {
		Name = "ScrollLeftBtn",
		Text = "<",
		Size = UDim2.fromOffset(42, 72),
		Position = UDim2.new(0, 12, 0.55, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 14,
		OnHover = onHover,
		OnClick = function()
			scrollByCards(-2)
		end,
	})
	lArrow.ZIndex = 28
	leftArrowBtn = lArrow

	local rArrow = UITheme.CreateGlossyButton(modal, {
		Name = "ScrollRightBtn",
		Text = ">",
		Size = UDim2.fromOffset(42, 72),
		Position = UDim2.new(1, -12, 0.55, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 14,
		OnHover = onHover,
		OnClick = function()
			scrollByCards(2)
		end,
	})
	rArrow.ZIndex = 28
	rightArrowBtn = rArrow

	-- Horizontal weapon carousel
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "CardsScroller"
	scroller.Size = UDim2.fromOffset(880, 480)
	scroller.Position = UDim2.new(0.5, 0, 0, 100)
	scroller.AnchorPoint = Vector2.new(0.5, 0)
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollingDirection = Enum.ScrollingDirection.X
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroller.CanvasSize = UDim2.fromOffset(0, 0)
	scroller.ScrollBarThickness = 8
	scroller.ScrollBarImageColor3 = Color3.fromHex("999599")
	scroller.ZIndex = 21
	scroller.Parent = modal
	scrollerRef = scroller

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = scroller

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, CARD_GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = scroller

	for _, sw in WeaponsConfig.List do
		buildWeaponCard(scroller, sw)
	end
	buildWeaponCard(scroller, WeaponsConfig.BlizzardReward)
end

local function isTooFarFromStall(): boolean
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	local lobby = Workspace:FindFirstChild("Lobby")
	local stalls = lobby and lobby:FindFirstChild("MarketStalls")
	local stall = stalls and stalls:FindFirstChild("WeaponShopStall")
	if not (stall and stall:IsA("Model")) then
		return false
	end
	return (root.Position - stall:GetPivot().Position).Magnitude > MAX_STALL_WALK_DIST
end

function ShopUIController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "WeaponShopUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 46
	gui.Parent = playerGui
	maid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(1060, 735))

	buildShopUI(gui)
end

function ShopUIController:Start()
	local openedAt = -math.huge
	maid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		updateCardStates(data)
	end))

	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		local open = modalName == "WeaponShop"
		if modalRoot then
			if not open and modalRoot.Visible then
				UITheme.AnimateModalClose(modalRoot)
			end
			if open then
				openedAt = os.clock()
				modalRoot.Visible = true
				local data = StateController:GetData()
				if data then
					updateCardStates(data)
				end
				UITheme.AnimateModalOpen(modalRoot)
			end
		end
	end))

	-- Smoothly rotate 3D weapons on their glowing pedestals + animate slash previews while Weapon Shop is open!
	local lastDistCheck = 0
	maid:Connect(RunService.RenderStepped, function()
		if not (modalRoot and modalRoot.Visible) then
			return
		end
		local now = os.clock()
		for idx, refs in cardList do
			local scroll = scrollerRef
			if scroll then
				local left = refs.Button.AbsolutePosition.X - scroll.AbsolutePosition.X
				if left < -refs.Button.AbsoluteSize.X - 48 or left > scroll.AbsoluteSize.X + 48 then
					continue
				end
			end
			if refs.Model.Parent then
				local bob = math.sin(now * 2.2 + idx * 0.7) * 0.14
				-- Keep the decorated face visible as the light shifts across the facets.
				local yaw = 0.55 * math.sin(now * 1.35 + idx * 0.6)
				local pose = CFrame.identity
				local elapsed = now - refs.PreviewStartedAt
				local previewing = now < refs.PreviewUntil
				if previewing and elapsed < 1.44 then
					pose = WeaponPreview.Pose(refs.Action, (elapsed % 0.48) / 0.48, refs.SwingSign)
				elseif now - openedAt < 0.38 then
					-- Stagger only the displayed blades so purchase targets stay still.
					local delaySeconds = ((idx - 1) % 4) * 0.04
					local progress = math.clamp((now - openedAt - delaySeconds) / 0.26, 0, 1)
					local remaining = (1 - progress) ^ 3
					bob -= 0.32 * remaining
					yaw -= 0.35 * remaining
				end
				refs.Model:PivotTo(CFrame.new(0, bob, 0) * CFrame.Angles(0, yaw, 0) * pose * refs.BaseCF)
				refs.UpdateGlow(now, previewing)
			end
			if refs.BorderShimmer then
				refs.BorderShimmer.Rotation = (now * 85 + idx * 36) % 360
			end
			if refs.GlowHalo then
				local powerTier = refs.Weapon.VfxPowerTier or 1
				local baseAlpha = 0.77 - powerTier * 0.02
				local pulse = math.sin(now * (2.4 + powerTier * 0.25) + idx * 0.9) * 0.08
				local previewBoost = if now < refs.PreviewUntil then -0.14 else 0
				refs.GlowHalo.ImageTransparency = math.clamp(baseAlpha + pulse + previewBoost, 0.2, 0.9)
			end
		end

		-- Update left/right arrow dim state
		if scrollerRef and leftArrowBtn and rightArrowBtn then
			local maxX = math.max(0, scrollerRef.AbsoluteCanvasSize.X - scrollerRef.AbsoluteWindowSize.X)
			local curX = scrollerRef.CanvasPosition.X
			leftArrowBtn.Visible = curX > 4
			rightArrowBtn.Visible = curX < maxX - 4
		end

		-- Auto-close Weapon Shop cleanly if the player walks away from the physical stall
		if now - lastDistCheck >= 0.4 then
			lastDistCheck = now
			if isTooFarFromStall() then
				StateController:CloseModals()
			end
		end
	end)

	local initData = StateController:GetData()
	if initData then
		updateCardStates(initData)
	end
end

return ShopUIController
