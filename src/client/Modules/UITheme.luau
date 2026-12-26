--!strict

-- UITheme: Visual design system for Slash for Monster matching Reference Images 4, 5, 7:
--   - Chunky bold white/dark-outlined typography (FredokaOne / GothamBlack)
--   - Festive snow-capped glossy rounded buttons with hover/press TweenService bounce
--   - Responsive UIScale + UserInputService.PreferredInput detection (PC / Mobile / Gamepad)
--   - Live 3D ViewportFrame thumbnail generator for Voxel Weapons & Monsters

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local AssetsConfig = require(Config:WaitForChild("Assets"))

local UITheme = {}

UITheme.FontBold = Enum.Font.FredokaOne
UITheme.FontHeader = Enum.Font.FredokaOne
UITheme.FontBody = Enum.Font.FredokaOne

UITheme.Colors = {
	White = Color3.fromRGB(255, 255, 255),
	SnowCap = Color3.fromRGB(242, 250, 255),
	SnowShade = Color3.fromRGB(192, 228, 252),
	DarkOutline = Color3.fromRGB(12, 14, 24),
	NearBlack = Color3.fromRGB(8, 10, 18),
	NavyBody = Color3.fromRGB(18, 22, 43),
	NavyDeep = Color3.fromRGB(11, 13, 34),
	NavyCard = Color3.fromRGB(37, 47, 87),
	PanelBg = Color3.fromRGB(18, 22, 43),
	PanelBgDark = Color3.fromRGB(11, 13, 34),
	PanelGreen = Color3.fromRGB(32, 118, 84),
	PanelGreenDark = Color3.fromRGB(18, 78, 56),
	GoldLight = Color3.fromRGB(255, 224, 74),
	GoldMain = Color3.fromRGB(250, 186, 24),
	GoldDark = Color3.fromRGB(204, 118, 12),
	GreenLight = Color3.fromRGB(92, 242, 108),
	GreenMain = Color3.fromRGB(42, 206, 72),
	GreenDark = Color3.fromRGB(22, 146, 44),
	RedLight = Color3.fromRGB(255, 108, 112),
	RedMain = Color3.fromRGB(238, 52, 62),
	RedDark = Color3.fromRGB(172, 24, 34),
	BlueLight = Color3.fromRGB(96, 208, 255),
	BlueMain = Color3.fromRGB(40, 152, 248),
	BlueDark = Color3.fromRGB(22, 92, 198),
	PurpleLight = Color3.fromRGB(206, 122, 255),
	PurpleMain = Color3.fromRGB(148, 62, 238),
	PurpleDark = Color3.fromRGB(92, 28, 168),
	CyanLight = Color3.fromRGB(124, 242, 255),
	CyanMain = Color3.fromRGB(48, 196, 248),
	CyanDark = Color3.fromRGB(18, 128, 196),
	TextMuted = Color3.fromRGB(196, 214, 234),
}

export type PreferredPlatform = "Desktop" | "Mobile" | "Gamepad"

function UITheme.GetPreferredPlatform(): PreferredPlatform
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref ~= nil then
		if pref == Enum.PreferredInput.Touch then
			return "Mobile"
		elseif pref == Enum.PreferredInput.Gamepad then
			return "Gamepad"
		end
		return "Desktop"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Mobile"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Gamepad"
	end
	return "Desktop"
end

-- Responsive UIScale automatically adapting to Desktop, Tablet, and Mobile (landscape + portrait)
-- while keeping safe-area margins so 860px modals never clip horizontally or vertically.
UITheme.HudLayout = { RightInset = 10, ActionsY = 8, BoardY = 8, BoardWidth = 316 }

function UITheme.AttachResponsiveScale(gui: ScreenGui, designSize: Vector2?): UIScale
	local scale = Instance.new("UIScale")
	scale.Name = "ResponsiveScale"
	scale.Parent = gui

	local function update()
		local cam = Workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		local top, bottom = game:GetService("GuiService"):GetGuiInset()
		local safe = vp - top - bottom
		local design = designSize or Vector2.new(1036, 662)
		local cap = if UITheme.GetPreferredPlatform() == "Mobile" then 1.05 else 1.32
		local s = math.clamp(math.min(safe.X / design.X, safe.Y / design.Y), 0.1, cap)
		scale.Scale = s
	end

	update()
	local viewport: RBXScriptConnection? = nil
	local function bindCamera()
		if viewport then
			viewport:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			viewport = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
		end
		update()
	end
	bindCamera()
	local cameraChanged = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	local inputChanged = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	gui.Destroying:Once(function()
		if viewport then
			viewport:Disconnect()
		end
		cameraChanged:Disconnect()
		inputChanged:Disconnect()
	end)
	return scale
end

-- Juicy spring-open animation for modals (Shop, Index, Event Pass, Monsters, Deals).
function UITheme.AnimateModalOpen(modal: GuiObject)
	local sc = modal:FindFirstChild("ModalPopScale") :: UIScale?
	if not sc then
		local created = Instance.new("UIScale")
		created.Name = "ModalPopScale"
		created.Parent = modal
		sc = created
	end
	if sc then
		sc.Scale = 0.76
		TweenService:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end
end

function UITheme.AddCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function UITheme.AddStroke(parent: Instance, color: Color3?, thickness: number?, mode: Enum.ApplyStrokeMode?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or UITheme.Colors.DarkOutline
	s.Thickness = math.clamp(thickness or 2.5, 2, 4)
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

function UITheme.AddGradient(parent: Instance, topColor: Color3, bottomColor: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(topColor, bottomColor)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function UITheme.AddAspectRatio(parent: Instance, aspectRatio: number?): UIAspectRatioConstraint
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = aspectRatio or 1
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.DominantAxis = Enum.DominantAxis.Width
	ar.Parent = parent
	return ar
end

-- Unified tactile hover/press TweenService bounce using UIScale (keeps layouts rock-solid).
function UITheme.AttachButtonFeedback(
	btn: GuiButton,
	onHover: (() -> ())?,
	hoverScale: number?,
	pressScale: number?
): UIScale
	local sc = btn:FindFirstChild("HoverScale") :: UIScale?
	if not sc then
		local created = Instance.new("UIScale")
		created.Name = "HoverScale"
		created.Scale = 1
		created.Parent = btn
		sc = created
	end
	local targetHover = hoverScale or 1.06
	local targetPress = pressScale or 0.94
	local tweenIn = TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local tweenPress = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	btn.MouseEnter:Connect(function()
		if sc then
			TweenService:Create(sc, tweenIn, { Scale = targetHover }):Play()
		end
		if onHover then
			onHover()
		end
	end)
	btn.MouseLeave:Connect(function()
		if sc then
			TweenService:Create(sc, tweenPress, { Scale = 1.0 }):Play()
		end
	end)
	btn.MouseButton1Down:Connect(function()
		if sc then
			TweenService:Create(sc, tweenPress, { Scale = targetPress }):Play()
		end
	end)
	btn.MouseButton1Up:Connect(function()
		if sc then
			TweenService
				:Create(sc, tweenIn, { Scale = if UITheme.GetPreferredPlatform() == "Mobile" then 1 else targetHover })
				:Play()
		end
	end)
	return sc :: UIScale
end

-- Adds a chunky white snow-cap strip along the top edge of festive buttons/bars (Ref Image 7).
function UITheme.AddSnowCap(parent: GuiObject, heightPx: number?): Frame
	local h = heightPx or 7
	local cap = Instance.new("Frame")
	cap.Name = "SnowCap"
	cap.Size = UDim2.new(0.86, 0, 0, h)
	cap.Position = UDim2.new(0.5, 0, 0, -2)
	cap.AnchorPoint = Vector2.new(0.5, 0)
	cap.BackgroundColor3 = UITheme.Colors.SnowCap
	cap.BorderSizePixel = 0
	cap.ZIndex = parent.ZIndex + 3
	cap.Parent = parent

	UITheme.AddCorner(cap, h)
	UITheme.AddGradient(cap, Color3.fromRGB(255, 255, 255), UITheme.Colors.SnowShade, 90)
	UITheme.AddStroke(cap, Color3.fromRGB(96, 152, 206), 1.5, Enum.ApplyStrokeMode.Border)
	return cap
end

-- Creates chunky bold outlined text label (white outline option or crisp dark comic outline).
function UITheme.CreateChunkyLabel(
	parent: Instance,
	name: string,
	text: string,
	textColor: Color3?,
	strokeColor: Color3?,
	strokeThickness: number?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.BackgroundTransparency = 1
	lbl.Font = UITheme.FontBold
	lbl.Text = text
	lbl.TextColor3 = textColor or UITheme.Colors.White
	lbl.TextScaled = true
	lbl.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = strokeColor or UITheme.Colors.DarkOutline
	stroke.Thickness = math.clamp(strokeThickness or 3, 2, 3)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = lbl

	return lbl
end

-- Glossy rounded button with inner shine strip, optional snow cap, and hover/press TweenService bounce.
export type GlossyButtonSpec = {
	Name: string,
	Text: string,
	SubText: string?,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	TopColor: Color3,
	BottomColor: Color3,
	StrokeColor: Color3?,
	TextColor: Color3?,
	IconKey: string?,
	BadgeText: string?,
	SnowCap: boolean?,
	CornerRadius: number?,
	OnClick: (() -> ())?,
	OnHover: (() -> ())?,
}

function UITheme.CreateGlossyButton(parent: Instance, spec: GlossyButtonSpec): (TextButton, TextLabel, TextLabel?)
	local btn = Instance.new("TextButton")
	btn.Name = spec.Name
	btn.Size = spec.Size
	if spec.Position then
		btn.Position = spec.Position
	end
	if spec.AnchorPoint then
		btn.AnchorPoint = spec.AnchorPoint
	end
	btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	btn.AutoButtonColor = false
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Parent = parent

	local cornerRadius = spec.CornerRadius or 16
	UITheme.AddCorner(btn, cornerRadius)
	local enamel = UITheme.AddGradient(btn, spec.TopColor, spec.BottomColor, 90)
	enamel.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, spec.TopColor:Lerp(Color3.new(1, 1, 1), 0.22)),
		ColorSequenceKeypoint.new(0.44, spec.TopColor),
		ColorSequenceKeypoint.new(0.48, spec.TopColor:Lerp(spec.BottomColor, 0.38)),
		ColorSequenceKeypoint.new(1, spec.BottomColor),
	})
	UITheme.AddStroke(btn, spec.StrokeColor or UITheme.Colors.DarkOutline, 3.5, Enum.ApplyStrokeMode.Border)

	-- Inner glossy top highlight (40% subtle shine per roblox-ui-style)
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Size = UDim2.fromScale(0.92, 0.38)
	gloss.Position = UDim2.fromScale(0.5, 0.06)
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	gloss.BackgroundTransparency = 0.82
	gloss.BorderSizePixel = 0
	gloss.ZIndex = btn.ZIndex + 1
	gloss.Parent = btn
	UITheme.AddCorner(gloss, math.max(4, cornerRadius - 4))

	-- Crisp 3D bottom lip (6px darker base rim for tactile mobile-game punch)
	local lip = Instance.new("Frame")
	lip.Name = "BottomLip"
	lip.Size = UDim2.new(1, 0, 0, 6)
	lip.Position = UDim2.new(0, 0, 1, -6)
	lip.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	lip.BackgroundTransparency = 0.72
	lip.BorderSizePixel = 0
	lip.ZIndex = btn.ZIndex + 1
	lip.Parent = btn
	UITheme.AddCorner(lip, math.max(4, cornerRadius - 2))

	if spec.SnowCap then
		UITheme.AddSnowCap(btn, 7)
	end

	-- Optional icon (uses uploaded Asset ID if set, otherwise crisp vector/badge fallback)
	local hasIcon = false
	if spec.IconKey and spec.IconKey ~= "" then
		local assetId = AssetsConfig.IconId(spec.IconKey)
		if assetId and assetId ~= "" and assetId ~= "rbxassetid://0" then
			hasIcon = true
			local img = Instance.new("ImageLabel")
			img.Name = "Icon"
			img.Size = UDim2.fromScale(0.28, 0.76)
			img.Position = UDim2.fromScale(0.06, 0.5)
			img.AnchorPoint = Vector2.new(0, 0.5)
			img.BackgroundTransparency = 1
			AssetsConfig.SetIcon(img, spec.IconKey)
			img.ScaleType = Enum.ScaleType.Fit
			img.ZIndex = btn.ZIndex + 2
			img.Parent = btn
			UITheme.AddAspectRatio(img, 1)
		end
	end

	local title = UITheme.CreateChunkyLabel(
		btn,
		"Title",
		spec.Text,
		spec.TextColor or UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		3
	)
	title.ZIndex = btn.ZIndex + 2
	if spec.SubText then
		title.Size = UDim2.fromScale(if hasIcon then 0.62 else 0.88, 0.54)
		title.Position = UDim2.fromScale(if hasIcon then 0.66 else 0.5, 0.34)
		title.AnchorPoint = Vector2.new(0.5, 0.5)
	else
		title.Size = UDim2.fromScale(if hasIcon then 0.62 else 0.88, 0.64)
		title.Position = UDim2.fromScale(if hasIcon then 0.66 else 0.5, 0.5)
		title.AnchorPoint = Vector2.new(0.5, 0.5)
	end

	local subLbl: TextLabel? = nil
	if spec.SubText then
		local sub = UITheme.CreateChunkyLabel(
			btn,
			"SubText",
			spec.SubText,
			UITheme.Colors.GoldLight,
			UITheme.Colors.DarkOutline,
			2
		)
		sub.Size = UDim2.fromScale(if hasIcon then 0.62 else 0.86, 0.34)
		sub.Position = UDim2.fromScale(if hasIcon then 0.66 else 0.5, 0.76)
		sub.AnchorPoint = Vector2.new(0.5, 0.5)
		sub.ZIndex = btn.ZIndex + 2
		subLbl = sub
	end

	UITheme.AttachButtonFeedback(btn, spec.OnHover)
	btn.Activated:Connect(function()
		if spec.OnClick then
			spec.OnClick()
		end
	end)

	return btn, title, subLbl
end

-- Computes bounding center & size of visible body parts (ignoring invisible RootPart & ground TierGlowRing)
local function computeSubjectBounds(model: Model): (Vector3, Vector3)
	local minV = Vector3.new(math.huge, math.huge, math.huge)
	local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
	local found = false

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "RootPart" and d:GetAttribute("IsTierDetail") ~= true then
			found = true
			local cf = d.CFrame
			local half = d.Size * 0.5
			local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
			local ex = math.abs(rx.X) * half.X + math.abs(ry.X) * half.Y + math.abs(rz.X) * half.Z
			local ey = math.abs(rx.Y) * half.X + math.abs(ry.Y) * half.Y + math.abs(rz.Y) * half.Z
			local ez = math.abs(rx.Z) * half.X + math.abs(ry.Z) * half.Y + math.abs(rz.Z) * half.Z
			local p = cf.Position
			minV = Vector3.new(math.min(minV.X, p.X - ex), math.min(minV.Y, p.Y - ey), math.min(minV.Z, p.Z - ez))
			maxV = Vector3.new(math.max(maxV.X, p.X + ex), math.max(maxV.Y, p.Y + ey), math.max(maxV.Z, p.Z + ez))
		end
	end

	if not found then
		local cf, size = model:GetBoundingBox()
		return cf.Position, size
	end
	return (minV + maxV) * 0.5, maxV - minV
end

-- Computes proportional camera distance multiplier for models that carry a SizeScale attribute:
-- Normal leaves breathing room; bigger tiers fill progressively more of the ViewportFrame (capped).
local function viewportTierZoomFactor(model: Model): number
	local rawScale = model:GetAttribute("SizeScale")
	if typeof(rawScale) ~= "number" then
		return 1.0
	end
	local sizeScale = math.max(1.0, rawScale)
	local fillFactor = math.clamp(math.pow(sizeScale, 0.36), 1.0, 1.56)
	return 1.20 / fillFactor
end

-- Fit visible corners against both axes of the camera frustum. On a turntable
-- each point sweeps a circle, so reserve room for its entire horizontal orbit.
local function fitPreview(viewport: ViewportFrame, cam: Camera, model: Model, target: Vector3, spinning: boolean)
	local view = CFrame.new(target) * cam.CFrame.Rotation
	local minimum = (cam.CFrame.Position - target).Magnitude
	local tangent = math.tan(math.rad(cam.FieldOfView / 2)) * 0.91
	local lastAspect = 0
	local function fit()
		local pixels = viewport.AbsoluteSize
		local aspect = if pixels.Y > 0 and pixels.X > 0 then pixels.X / pixels.Y else 1
		if math.abs(lastAspect - aspect) < 0.005 then
			return
		end
		lastAspect = aspect
		local distance = minimum
		for _, part in model:GetDescendants() do
			if not part:IsA("BasePart") or part.Transparency >= 0.98 then
				continue
			end
			local half = part.Size * 0.5
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local corner = part.CFrame * (half * Vector3.new(x, y, z))
						if spinning then
							local radius = Vector2.new(corner.X, corner.Z).Magnitude
							local height = math.abs(corner.Y - target.Y) + 0.16
							local sine = math.abs(view.LookVector.Y)
							local cosine = math.sqrt(1 - sine * sine)
							local depth = height * sine + radius * cosine
							local vertical = height * cosine + radius * sine
							distance = math.max(distance, depth + math.max(vertical, radius / aspect) / tangent)
						else
							local p = view:PointToObjectSpace(corner)
							distance =
								math.max(distance, p.Z + math.max(math.abs(p.Y), math.abs(p.X) / aspect) / tangent)
						end
					end
				end
			end
		end
		cam.CFrame = view * CFrame.new(0, 0, distance)
		if spinning then
			cam:SetAttribute("FitDistance", distance)
		end
	end
	fit()
	local resized = viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	cam.Destroying:Once(function()
		resized:Disconnect()
	end)
end

-- Renders any 3D Model cleanly inside a ViewportFrame (for Weapon Hotbar, Weapon Shop, Monster Index).
function UITheme.PopulateViewportModel(
	viewport: ViewportFrame,
	model: Model,
	yawDeg: number?,
	pitchDeg: number?,
	zoomMult: number?,
	silhouette: boolean?,
	spin: boolean?
)
	viewport:ClearAllChildren()
	if model:GetAttribute("SpeciesId") == "blizzard_yeti" and not silhouette then
		local original = model
		task.defer(function()
			local oni = require(script.Parent.Solstice).dragon("Oni")
			if oni and original:IsDescendantOf(viewport) then
				local front = yawDeg == 180 and pitchDeg == 0
				UITheme.PopulateViewportModel(
					viewport,
					oni,
					if front then 180 else 162,
					if front then 0 else 7,
					1.16,
					false,
					spin
				)
			end
		end)
	end
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(220, 232, 248)
	viewport.LightColor = Color3.fromRGB(255, 252, 245)
	viewport.LightDirection = Vector3.new(-0.8, -1.2, -1)

	local worldModel = Instance.new("WorldModel")
	worldModel.Parent = viewport

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if silhouette then
				if d:GetAttribute("IsTierDetail") == true then
					d:Destroy()
				else
					d.Color = Color3.fromRGB(16, 20, 32)
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		elseif
			d:IsA("Weld")
			or d:IsA("WeldConstraint")
			or d:IsA("Motor6D")
			or (silhouette and (d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("PointLight")))
		then
			d:Destroy()
		end
	end

	model.Parent = worldModel
	local center, size = computeSubjectBounds(model)
	local shift = CFrame.new(-center)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = shift * d.CFrame
		end
	end

	local maxDim = math.max(size.X, size.Y, size.Z, 1)
	local dist = maxDim * (zoomMult or 1.38) * viewportTierZoomFactor(model)
	local yaw = math.rad(yawDeg or 28)
	local pitch = math.rad(pitchDeg or 14)

	local camOffset = Vector3.new(
		math.sin(yaw) * math.cos(pitch) * dist,
		math.sin(pitch) * dist,
		math.cos(yaw) * math.cos(pitch) * dist
	)

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(camOffset, Vector3.zero)
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	fitPreview(viewport, cam, model, Vector3.zero, spin == true)
	if spin then
		local elapsed = 0
		local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed < 1 / 30 then
				return
			end
			elapsed = 0
			local ancestor: Instance? = viewport
			while ancestor do
				if ancestor:IsA("GuiObject") and not ancestor.Visible then
					return
				end
				if ancestor:IsA("ScreenGui") and not ancestor.Enabled then
					return
				end
				ancestor = ancestor.Parent
			end
			local distance = cam:GetAttribute("FitDistance")
			local angle = yaw + (os.clock() % 8) * math.pi / 4
			cam.CFrame = CFrame.Angles(0, angle, 0) * CFrame.Angles(-pitch, 0, 0) * CFrame.new(0, 0, distance)
		end)
		cam.Destroying:Once(function()
			connection:Disconnect()
		end)
	end
end

-- Adds fake drop shadow + top 40% glossy inner highlight + optional gold corner brackets (roblox-ui-style).
function UITheme.AddPanelPolish(panel: Frame, cornerRadius: number?, withGoldCorners: boolean?)
	local r = cornerRadius or 16
	local innerShine = Instance.new("Frame")
	innerShine.Name = "InnerTopShine"
	innerShine.Size = UDim2.fromScale(0.98, 0.36)
	innerShine.Position = UDim2.fromScale(0.5, 0.01)
	innerShine.AnchorPoint = Vector2.new(0.5, 0)
	innerShine.BackgroundColor3 = Color3.new(1, 1, 1)
	innerShine.BackgroundTransparency = 0.88
	innerShine.BorderSizePixel = 0
	innerShine.ZIndex = panel.ZIndex
	innerShine.Parent = panel
	UITheme.AddCorner(innerShine, math.max(6, r - 4))

	local shineGrad = Instance.new("UIGradient")
	shineGrad.Rotation = 90
	shineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	shineGrad.Parent = innerShine

	if withGoldCorners then
		local corners = {
			{ pos = UDim2.fromOffset(-4, -4), anchor = Vector2.new(0, 0) },
			{ pos = UDim2.new(1, 4, 0, -4), anchor = Vector2.new(1, 0) },
			{ pos = UDim2.new(0, -4, 1, 4), anchor = Vector2.new(0, 1) },
			{ pos = UDim2.new(1, 4, 1, 4), anchor = Vector2.new(1, 1) },
		}
		for i, c in corners do
			local cap = Instance.new("Frame")
			cap.Name = `GoldCorner_{i}`
			cap.Size = UDim2.fromOffset(22, 22)
			cap.Position = c.pos
			cap.AnchorPoint = c.anchor
			cap.BackgroundColor3 = UITheme.Colors.GoldLight
			cap.BorderSizePixel = 0
			cap.ZIndex = panel.ZIndex + 3
			cap.Parent = panel
			UITheme.AddCorner(cap, 6)
			UITheme.AddGradient(cap, UITheme.Colors.GoldLight, UITheme.Colors.GoldDark, 135)
			UITheme.AddStroke(cap, UITheme.Colors.DarkOutline, 2.5, Enum.ApplyStrokeMode.Border)
		end
	end
end

-- Glossy red circular Close button using uploaded Gemini close_red PNG (with chunky fallback).
function UITheme.CreateCloseButton(parent: GuiObject, onClose: () -> (), onHoverFn: (() -> ())?): TextButton
	local assetId = AssetsConfig.Icons.close_red
	if assetId and assetId ~= "" then
		local btn = Instance.new("TextButton")
		btn.Name = "CloseBtn"
		btn.Size = UDim2.fromOffset(48, 48)
		btn.Position = UDim2.new(1, -4, 0, -4)
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.BackgroundTransparency = 1
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.ZIndex = parent.ZIndex + 10
		btn.Parent = parent

		local img = Instance.new("ImageLabel")
		img.Name = "Icon"
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.Image = assetId
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = btn.ZIndex + 1
		img.Parent = btn

		local sc = Instance.new("UIScale")
		sc.Scale = 1
		sc.Parent = btn

		btn.MouseEnter:Connect(function()
			TweenService
				:Create(sc, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.08 })
				:Play()
			if onHoverFn then
				onHoverFn()
			end
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
		end)
		btn.MouseButton1Down:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.07), { Scale = 0.92 }):Play()
		end)
		btn.MouseButton1Up:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.04 }):Play()
		end)
		btn.Activated:Connect(onClose)
		return btn
	end

	local fallback = UITheme.CreateGlossyButton(parent, {
		Name = "CloseBtn",
		Text = "X",
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(1, -6, 0, -6),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TopColor = UITheme.Colors.RedLight,
		BottomColor = UITheme.Colors.RedDark,
		CornerRadius = 22,
		OnClick = onClose,
		OnHover = onHoverFn,
	})
	fallback.ZIndex = parent.ZIndex + 10
	return fallback
end

-- Renders a 3D Model on a glowing voxel pedestal inside a ViewportFrame and returns the rotating Model!
export type TurntableOptions = {
	PedestalColor: Color3,
	PedestalBaseColor: Color3?,
	YawDeg: number?,
	PitchDeg: number?,
	ZoomMult: number?,
	TiltDeg: number?,
	HoverGap: number?,
	Silhouette: boolean?,
}

function UITheme.PopulateTurntableViewport(
	viewport: ViewportFrame,
	model: Model,
	opts: TurntableOptions
): (Model, CFrame, WorldModel)
	viewport:ClearAllChildren()
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(224, 236, 252)
	viewport.LightColor = Color3.fromRGB(255, 252, 245)
	viewport.LightDirection = Vector3.new(-0.7, -1.2, -1)

	local worldModel = Instance.new("WorldModel")
	worldModel.Parent = viewport

	local isSil = opts.Silhouette == true
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if isSil then
				if d:GetAttribute("IsTierDetail") == true then
					d:Destroy()
				else
					d.Color = Color3.fromRGB(10, 12, 20)
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		elseif
			d:IsA("Weld")
			or d:IsA("WeldConstraint")
			or d:IsA("Motor6D")
			or (isSil and (d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("PointLight")))
		then
			d:Destroy()
		end
	end

	-- Wrap subject inside a centered pivot container so rotating never shifts position
	model.Parent = worldModel
	local center, bbSize = computeSubjectBounds(model)
	local pivotAnchor = Instance.new("Part")
	pivotAnchor.Name = "TurntablePivot"
	pivotAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	pivotAnchor.CFrame = CFrame.new(0, 0, 0)
	pivotAnchor.Transparency = 1
	pivotAnchor.Anchored = true
	pivotAnchor.CanCollide = false
	pivotAnchor.Parent = model
	model.PrimaryPart = pivotAnchor

	local shift = CFrame.new(-center)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= pivotAnchor then
			d.CFrame = shift * d.CFrame
		end
	end

	local maxDim = math.max(bbSize.X, bbSize.Y, bbSize.Z, 1)
	local hoverGap = opts.HoverGap or (maxDim * 0.14)
	local pedTopY = -bbSize.Y * 0.5 - hoverGap
	local pedRadius = math.max(1.4, maxDim * 0.52)

	-- Stepped Glowing Voxel Pedestal beneath the model
	local pedModel = Instance.new("Model")
	pedModel.Name = "GlowPedestal"
	pedModel.Parent = worldModel

	local baseCol = opts.PedestalBaseColor or Color3.fromRGB(64, 72, 92)
	local glowCol = opts.PedestalColor

	local function pedPart(name: string, sz: Vector3, y: number, col: Color3, mat: Enum.Material, tr: number?)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(sz.Y, sz.X, sz.Z) -- Cylinder axis is X, rotated 90 deg around Z
		p.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = col
		p.Material = mat
		p.Transparency = tr or 0
		p.Anchored = true
		p.CanCollide = false
		p.Parent = pedModel
	end

	pedPart(
		"PedBase",
		Vector3.new(pedRadius * 2.1, 0.42, pedRadius * 2.1),
		pedTopY - 0.52,
		baseCol,
		Enum.Material.SmoothPlastic,
		0
	)
	pedPart(
		"PedTier",
		Vector3.new(pedRadius * 1.75, 0.34, pedRadius * 1.75),
		pedTopY - 0.18,
		baseCol:Lerp(glowCol, 0.25),
		Enum.Material.SmoothPlastic,
		0
	)
	pedPart(
		"PedRing",
		Vector3.new(pedRadius * 1.48, 0.14, pedRadius * 1.48),
		pedTopY + 0.02,
		glowCol,
		Enum.Material.Neon,
		0.08
	)
	pedPart(
		"PedCore",
		Vector3.new(pedRadius * 1.1, 0.16, pedRadius * 1.1),
		pedTopY + 0.04,
		Color3.new(1, 1, 1):Lerp(glowCol, 0.45),
		Enum.Material.Neon,
		0.15
	)

	local baseCF = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.rad(opts.TiltDeg or 0))
	model:PivotTo(baseCF)

	local dist = maxDim * (opts.ZoomMult or 1.42) * viewportTierZoomFactor(model)
	local yaw = math.rad(opts.YawDeg or 18)
	local pitch = math.rad(opts.PitchDeg or 14)
	local lookAt = Vector3.new(0, -maxDim * 0.08, 0)

	local camOffset = lookAt
		+ Vector3.new(
			math.sin(yaw) * math.cos(pitch) * dist,
			math.sin(pitch) * dist,
			math.cos(yaw) * math.cos(pitch) * dist
		)

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(camOffset, lookAt)
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	fitPreview(viewport, cam, model, lookAt, true)

	return model, baseCF, worldModel
end

-- =============================================================================
-- UI PARITY LOOK: DARK NAVY PANELS, STRIPED+STUD COLORED HEADERS, SECTION PILLS, BLUR
-- =============================================================================
export type HeaderTheme = "Purple" | "Blue" | "Green" | "Gold" | "Red"

UITheme.HeaderPalettes = {
	Purple = {
		Top = Color3.fromRGB(178, 92, 255),
		Bottom = Color3.fromRGB(108, 40, 214),
		Rim = Color3.fromRGB(224, 180, 255),
		Accent = Color3.fromRGB(148, 62, 238),
	},
	Blue = {
		Top = Color3.fromRGB(64, 196, 255),
		Bottom = Color3.fromRGB(26, 98, 216),
		Rim = Color3.fromRGB(186, 236, 255),
		Accent = Color3.fromRGB(40, 152, 248),
	},
	Green = {
		Top = Color3.fromRGB(84, 236, 114),
		Bottom = Color3.fromRGB(22, 148, 56),
		Rim = Color3.fromRGB(190, 255, 206),
		Accent = Color3.fromRGB(42, 206, 72),
	},
	Gold = {
		Top = Color3.fromRGB(255, 218, 66),
		Bottom = Color3.fromRGB(214, 128, 14),
		Rim = Color3.fromRGB(255, 244, 178),
		Accent = Color3.fromRGB(250, 186, 24),
	},
	Red = {
		Top = Color3.fromRGB(255, 102, 118),
		Bottom = Color3.fromRGB(184, 24, 48),
		Rim = Color3.fromRGB(255, 198, 204),
		Accent = Color3.fromRGB(238, 52, 62),
	},
}

local blurEffectRef: BlurEffect? = nil

function UITheme.SetModalBlur(enabled: boolean)
	local blur = blurEffectRef
	if not blur or not blur.Parent then
		local existing = Lighting:FindFirstChild("ModalUIBlur")
		if existing and existing:IsA("BlurEffect") then
			blur = existing
		else
			local created = Instance.new("BlurEffect")
			created.Name = "ModalUIBlur"
			created.Size = 0
			created.Enabled = false
			created.Parent = Lighting
			blur = created
		end
		blurEffectRef = blur
	end
	if not blur then
		return
	end
	if enabled then
		blur.Enabled = true
		TweenService:Create(blur, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = 15,
		}):Play()
	else
		local tw = TweenService:Create(blur, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = 0,
		})
		tw:Play()
		tw.Completed:Once(function()
			if blur and blur.Size <= 0.5 then
				blur.Enabled = false
			end
		end)
	end
end

function UITheme.AnimateModalClose(modal: GuiObject, onDone: (() -> ())?)
	local sc = modal:FindFirstChild("ModalPopScale") :: UIScale?
	if not sc then
		local created = Instance.new("UIScale")
		created.Name = "ModalPopScale"
		created.Parent = modal
		sc = created
	end
	if sc then
		local tw = TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = 0.76,
		})
		tw:Play()
		tw.Completed:Once(function(status)
			-- A rapid reopen cancels this tween and starts another on the same scale.
			if status ~= Enum.PlaybackState.Completed then
				return
			end
			modal.Visible = false
			sc.Scale = 1
			if onDone then
				onDone()
			end
		end)
	else
		modal.Visible = false
		if onDone then
			onDone()
		end
	end
end

-- Decorates a colored panel header band with diagonal shine stripes + faint lego-stud dot pattern.
function UITheme.DecorateHeaderBand(header: Frame, theme: HeaderTheme)
	local pal = UITheme.HeaderPalettes[theme] or UITheme.HeaderPalettes.Blue
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.BorderSizePixel = 0
	header.ClipsDescendants = true
	UITheme.AddGradient(header, pal.Top, pal.Bottom, 90)

	-- Subtle top inner highlight line
	local topLine = Instance.new("Frame")
	topLine.Name = "TopHighlight"
	topLine.Size = UDim2.new(1, 0, 0, 4)
	topLine.BackgroundColor3 = pal.Rim
	topLine.BackgroundTransparency = 0.45
	topLine.BorderSizePixel = 0
	topLine.ZIndex = header.ZIndex + 1
	topLine.Parent = header

	-- Diagonal shine stripes clipped inside the header band
	local stripeX = { 0.08, 0.34, 0.66, 0.88 }
	local stripeW = { 34, 22, 42, 24 }
	for i, sx in stripeX do
		local stripe = Instance.new("Frame")
		stripe.Name = `ShineStripe_{i}`
		stripe.Size = UDim2.new(0, stripeW[i], 2.4, 0)
		stripe.Position = UDim2.fromScale(sx, 0.5)
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Rotation = 24
		stripe.BackgroundColor3 = Color3.new(1, 1, 1)
		stripe.BackgroundTransparency = 0.84
		stripe.BorderSizePixel = 0
		stripe.ZIndex = header.ZIndex + 1
		stripe.Parent = header
	end

	-- Faint lego-stud dot pattern (2 staggered rows of subtle circular studs)
	local studRows = { 0.28, 0.72 }
	for rIdx, ry in studRows do
		local count = 16
		for c = 1, count do
			local stud = Instance.new("Frame")
			stud.Name = `Stud_{rIdx}_{c}`
			stud.Size = UDim2.fromOffset(12, 12)
			local xFrac = (c - 0.5 + (if rIdx == 2 then 0.35 else 0)) / count
			stud.Position = UDim2.fromScale(xFrac, ry)
			stud.AnchorPoint = Vector2.new(0.5, 0.5)
			stud.BackgroundColor3 = Color3.new(1, 1, 1)
			stud.BackgroundTransparency = 0.89
			stud.BorderSizePixel = 0
			stud.ZIndex = header.ZIndex + 1
			stud.Parent = header
			UITheme.AddCorner(stud, 6)

			local st = Instance.new("UIStroke")
			st.Color = Color3.fromRGB(0, 0, 0)
			st.Transparency = 0.86
			st.Thickness = 1.2
			st.Parent = stud
		end
	end

	-- Dark bottom lip separating header band from dark navy body
	local divider = Instance.new("Frame")
	divider.Name = "HeaderDivider"
	divider.Size = UDim2.new(1, 0, 0, 4)
	divider.Position = UDim2.new(0, 0, 1, -4)
	divider.BackgroundColor3 = UITheme.Colors.NearBlack
	divider.BorderSizePixel = 0
	divider.ZIndex = header.ZIndex + 3
	divider.Parent = header
end

export type StyledPanelSpec = {
	Name: string,
	Title: string,
	Theme: HeaderTheme,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	HeaderHeight: number?,
	ZIndex: number?,
	OnClose: () -> (),
	OnHover: (() -> ())?,
}

export type StyledPanelRefs = {
	Root: Frame,
	Header: Frame,
	TitleLabel: TextLabel,
	Body: Frame,
	CloseButton: TextButton,
}

-- Builds the unified dark-navy panel with thick near-black outline, striped+stud colored header band, and Red X.
function UITheme.PlaceIcon(parent: GuiObject, key: string, size: number, x: number, y: number): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.Name = "Badge_" .. key
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromOffset(size, size)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(x, y)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = parent.ZIndex + 4
	AssetsConfig.SetIcon(icon, if key == "gems" then "tab_gems" else key)
	icon.Parent = parent
	return icon
end

local panelBadges: { [string]: string } = {
	MonsterIndexModal = "index",
	EventPassModal = "event_pass",
	MyMonstersModal = "monsters",
	SellMonstersPopup = "cash",
	RobuxShopModal = "shop",
	SettingsModal = "settings",
}

-- Store windows share a continuous dark body and a flush, colored title bar.
function UITheme.CreateStorePanel(parent: Instance, spec: StyledPanelSpec): StyledPanelRefs
	local z = spec.ZIndex or 20
	local h = spec.HeaderHeight or 70
	local root = Instance.new("Frame")
	root.Name = spec.Name
	root.Size = spec.Size
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.BackgroundColor3 = Color3.fromHex("101017")
	root.BackgroundTransparency = 0.14
	root.BorderSizePixel = 0
	root.Visible = false
	root.ZIndex = z
	root.Parent = parent
	UITheme.AddCorner(root, 22)
	UITheme.AddStroke(root, Color3.new(), 4)

	local header = Instance.new("Frame")
	header.Name = "HeaderBand"
	header.Size = UDim2.new(1, 0, 0, h)
	header.ZIndex = z + 2
	header.Parent = root
	UITheme.AddCorner(header, 22)
	local pal = UITheme.HeaderPalettes[spec.Theme]
	local top = if spec.Theme == "Green" then Color3.fromHex("51B54F") else pal.Top
	local bottom = if spec.Theme == "Green" then Color3.fromHex("227225") else pal.Bottom
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	UITheme.AddGradient(header, top, bottom, 90)
	local base = Instance.new("Frame")
	base.BorderSizePixel = 0
	base.Size = UDim2.new(1, 0, 0, 24)
	base.Position = UDim2.new(0, 0, 1, -24)
	base.BackgroundColor3 = Color3.new(1, 1, 1)
	UITheme.AddGradient(base, top:Lerp(bottom, 1 - 24 / h), bottom, 90)
	base.Parent = header
	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, 0, 0, 4)
	divider.Position = UDim2.new(0, 0, 1, -3)
	divider.BorderSizePixel = 0
	divider.BackgroundColor3 = Color3.new()
	divider.ZIndex = 4
	divider.Parent = header
	local count = math.floor(spec.Size.X.Offset / 16)
	for x = 1, count do
		for y = 1, 5 do
			local stud = Instance.new("Frame")
			stud.Size = UDim2.fromOffset(8, 8)
			stud.Position = UDim2.fromScale(x / (count + 1), (y - 0.5) / 5)
			stud.AnchorPoint = Vector2.new(0.5, 0.5)
			stud.BackgroundTransparency = 0.87
			stud.BackgroundColor3 = Color3.new(1, 1, 1)
			stud.BorderSizePixel = 0
			stud.ZIndex = 2
			UITheme.AddGradient(stud, Color3.new(1, 1, 1), Color3.new(), 55)
			stud.Parent = header
		end
	end
	local shine = Instance.new("Frame")
	shine.Name = "Reflection"
	shine.Size = UDim2.fromScale(0.94, 0.94)
	shine.Position = UDim2.fromScale(0.03, 0.02)
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.ZIndex = 3
	shine.Parent = header
	local sheen = Instance.new("UIGradient")
	sheen.Rotation = 24
	local keys = { NumberSequenceKeypoint.new(0, 1) }
	for _, x in { 0.22, 0.78 } do
		for _, p in
			{
				{ 0, 1 },
				{ 0.002, 0.84 },
				{ 0.068, 0.84 },
				{ 0.07, 1 },
				{ 0.09, 1 },
				{ 0.092, 0.86 },
				{ 0.125, 0.86 },
				{
					0.127,
					1,
				},
			}
		do
			table.insert(keys, NumberSequenceKeypoint.new(x + p[1], p[2]))
		end
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	sheen.Transparency = NumberSequence.new(keys)
	sheen.Parent = shine
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if root.Visible then
			sheen.Offset = Vector2.new(-0.85, 0)
			TweenService:Create(sheen, TweenInfo.new(0.55, Enum.EasingStyle.Quart), { Offset = Vector2.zero }):Play()
		end
	end)
	local title = UITheme.CreateChunkyLabel(header, "Title", spec.Title, Color3.new(1, 1, 1), Color3.new(), 3)
	title.Size = UDim2.fromScale(0.63, 0.61)
	title.Position = UDim2.fromScale(0.028, 0.18)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 5
	local close = UITheme.CreateGlossyButton(header, {
		Name = "Close",
		Text = "X",
		Size = UDim2.fromOffset(h * 0.72, h * 0.72),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -h * 0.51, 0.5, 0),
		TopColor = Color3.fromHex("FF807A"),
		BottomColor = Color3.fromHex("FF1019"),
		CornerRadius = 13,
		OnClick = spec.OnClose,
		OnHover = spec.OnHover,
	})
	close.ZIndex = 8
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(12, h + 10)
	body.Size = UDim2.new(1, -24, 1, -h - 20)
	body.ZIndex = z + 1
	body.Parent = root
	return { Root = root, Header = header, Body = body, TitleLabel = title, CloseButton = close }
end

function UITheme.CreateStyledPanel(parent: Instance, spec: StyledPanelSpec): StyledPanelRefs
	local z = spec.ZIndex or 20
	local headerH = spec.HeaderHeight or 60

	local root = Instance.new("Frame")
	root.Name = spec.Name
	root.Size = spec.Size
	root.Position = spec.Position or UDim2.fromScale(0.5, 0.5)
	root.AnchorPoint = spec.AnchorPoint or Vector2.new(0.5, 0.5)
	root.BackgroundColor3 = UITheme.Colors.White
	root.BorderSizePixel = 0
	root.Visible = false
	root.ZIndex = z
	root.Parent = parent
	UITheme.AddCorner(root, 20)
	UITheme.AddGradient(root, UITheme.Colors.NavyCard, UITheme.Colors.NavyBody, 90)
	local shadow = Instance.new("Frame")
	shadow.Name = "PanelShadow"
	shadow.Size = UDim2.new(1, 6, 0, 16)
	shadow.Position = UDim2.new(0, -3, 1, -4)
	shadow.BackgroundColor3 = UITheme.Colors.NearBlack
	shadow.BackgroundTransparency = 0.52
	shadow.BorderSizePixel = 0
	shadow.ZIndex = z - 1
	shadow.Parent = root
	UITheme.AddCorner(shadow, 22)
	UITheme.AddStroke(root, UITheme.Colors.NearBlack, 5, Enum.ApplyStrokeMode.Border)

	-- Inner clipped shell so the colored header band rounds smoothly into the top corners
	local shell = Instance.new("Frame")
	shell.Name = "PanelShell"
	shell.Size = UDim2.fromScale(1, 1)
	shell.BackgroundTransparency = 1
	shell.ClipsDescendants = true
	shell.ZIndex = z
	shell.Parent = root
	UITheme.AddCorner(shell, 18)
	UITheme.AddStroke(shell, UITheme.Colors.GoldMain, 2, Enum.ApplyStrokeMode.Border)

	local header = Instance.new("Frame")
	header.Name = "HeaderBand"
	header.Size = UDim2.new(1, 0, 0, headerH)
	header.Position = UDim2.fromOffset(0, 0)
	header.ZIndex = z + 1
	header.Parent = shell
	UITheme.DecorateHeaderBand(header, spec.Theme)
	local badge = panelBadges[spec.Name]
	if badge then
		UITheme.PlaceIcon(header, badge, headerH * 0.82, headerH * 0.68, headerH * 0.5)
	end

	local titleLbl = UITheme.CreateChunkyLabel(
		header,
		"Title",
		string.upper(spec.Title),
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		4
	)
	titleLbl.Size = UDim2.fromScale(0.7, 0.72)
	titleLbl.Position = UDim2.fromScale(0.5, 0.48)
	titleLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	titleLbl.ZIndex = z + 4

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.new(1, -24, 1, -(headerH + 18))
	body.Position = UDim2.fromOffset(12, headerH + 9)
	body.BackgroundTransparency = 1
	body.ZIndex = z + 1
	body.Parent = root

	local closeBtn = UITheme.CreateCloseButton(root, spec.OnClose, spec.OnHover)
	closeBtn.Position = UDim2.new(1, -6, 0, 6)
	closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	closeBtn.ZIndex = z + 12

	return {
		Root = root,
		Header = header,
		TitleLabel = titleLbl,
		Body = body,
		CloseButton = closeBtn,
	}
end

-- Section-title pill with horizontal accent lines on both sides (matching reference UI parity spec).
function UITheme.CreateSectionDivider(
	parent: Instance,
	titleText: string,
	pillColor: Color3?,
	layoutOrder: number?
): Frame
	local col = pillColor or UITheme.Colors.PurpleMain
	local row = Instance.new("Frame")
	row.Name = "Section_" .. string.gsub(titleText, "%s+", "")
	row.LayoutOrder = layoutOrder or 0
	row.Size = UDim2.new(1, 0, 0, 32)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local lineL = Instance.new("Frame")
	lineL.Name = "LineLeft"
	lineL.Size = UDim2.new(0.5, -108, 0, 3)
	lineL.Position = UDim2.new(0, 4, 0.5, 0)
	lineL.AnchorPoint = Vector2.new(0, 0.5)
	lineL.BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.25)
	lineL.BackgroundTransparency = 0.25
	lineL.BorderSizePixel = 0
	lineL.Parent = row
	UITheme.AddCorner(lineL, 2)

	local lineR = Instance.new("Frame")
	lineR.Name = "LineRight"
	lineR.Size = UDim2.new(0.5, -108, 0, 3)
	lineR.Position = UDim2.new(1, -4, 0.5, 0)
	lineR.AnchorPoint = Vector2.new(1, 0.5)
	lineR.BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.25)
	lineR.BackgroundTransparency = 0.25
	lineR.BorderSizePixel = 0
	lineR.Parent = row
	UITheme.AddCorner(lineR, 2)

	local pill = Instance.new("Frame")
	pill.Name = "TitlePill"
	pill.Size = UDim2.fromOffset(204, 28)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.BorderSizePixel = 0
	pill.ZIndex = 3
	pill.Parent = row
	UITheme.AddCorner(pill, 14)
	UITheme.AddGradient(pill, col:Lerp(Color3.new(1, 1, 1), 0.16), col:Lerp(Color3.new(0, 0, 0), 0.28), 90)
	UITheme.AddStroke(pill, UITheme.Colors.NearBlack, 2.5, Enum.ApplyStrokeMode.Border)

	local lbl = UITheme.CreateChunkyLabel(
		pill,
		"Text",
		string.upper(titleText),
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.2
	)
	lbl.Size = UDim2.fromScale(0.92, 0.8)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.ZIndex = 4

	return row
end

function UITheme.AddRainbow(parent: Instance): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 86, 132)),
		ColorSequenceKeypoint.new(0.25, UITheme.Colors.GoldLight),
		ColorSequenceKeypoint.new(0.5, UITheme.Colors.GreenLight),
		ColorSequenceKeypoint.new(0.75, UITheme.Colors.BlueLight),
		ColorSequenceKeypoint.new(1, UITheme.Colors.PurpleLight),
	})
	gradient.Parent = parent
	return gradient
end

function UITheme.DrawPaw(parent: GuiObject)
	local function pad(x: number, y: number, w: number, h: number, tilt: number)
		local oval = Instance.new("Frame")
		oval.Name = "PawPad"
		oval.BackgroundColor3 = UITheme.Colors.White
		oval.AnchorPoint = Vector2.new(0.5, 0.5)
		oval.Position = UDim2.fromScale(x, y)
		oval.Size = UDim2.fromScale(w, h)
		oval.Rotation = tilt
		oval.ZIndex = 5
		oval.Parent = parent
		UITheme.AddCorner(oval, 22)
		UITheme.AddGradient(oval, Color3.fromRGB(91, 236, 255), Color3.fromRGB(0, 95, 255))
		UITheme.AddStroke(oval, UITheme.Colors.NearBlack, 2.5)
	end
	pad(0.19, 0.41, 0.14, 0.21, -28)
	pad(0.38, 0.25, 0.16, 0.23, -12)
	pad(0.62, 0.25, 0.16, 0.23, 12)
	pad(0.81, 0.41, 0.14, 0.21, 28)
	pad(0.5, 0.64, 0.5, 0.35, 0)
end

function UITheme.Caption(
	parent: GuiObject,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?
): TextLabel
	local label =
		UITheme.CreateChunkyLabel(parent, name, value, color, UITheme.Colors.NearBlack, if h < 24 then 2 else 3)
	label.Size = UDim2.fromOffset(w, h)
	label.Position = UDim2.fromOffset(x, y)
	label.ZIndex = parent.ZIndex + 5
	return label
end

return UITheme
