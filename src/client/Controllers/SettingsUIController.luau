--!strict

-- SettingsUIController:
--   - Purple striped+stud header panel matching UI parity spec
--   - Music & SFX volume sliders (live audio control + server persistence)
--   - View My Monsters, View Others' Monsters, All Monsters Normal Size toggles (server-persisted)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

local SettingsUIController = {
	Name = "SettingsUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local BASE_EXPOSURE = -0.22
local BASE_CC_BRIGHTNESS = -0.02
local MIN_BRIGHTNESS = 0.5
local MAX_BRIGHTNESS = 1.5

local modalRoot: Frame? = nil
local currentSettings = {
	MusicVolume = 0.45,
	SfxVolume = 0.85,
	Brightness = 1.0,
	ViewMyMonsters = true,
	ViewOthersMonsters = true,
	AllNormalSize = false,
	FastMode = false,
	HidePlayerAuras = false,
}

type SliderRefs = {
	Fill: Frame,
	Knob: Frame,
	ValueLbl: TextLabel,
	MinVal: number,
	MaxVal: number,
}
type ToggleRefs = {
	Button: TextButton,
	Label: TextLabel,
	Grad: UIGradient?,
}

local musicSlider: SliderRefs? = nil
local sfxSlider: SliderRefs? = nil
local brightnessSlider: SliderRefs? = nil
local toggleRefs: { [string]: ToggleRefs } = {}

local function applyClientBrightness(brightness: number)
	local b = math.clamp(brightness, MIN_BRIGHTNESS, MAX_BRIGHTNESS)
	local delta = b - 1.0 -- -0.5 .. +0.5
	Lighting.ExposureCompensation = BASE_EXPOSURE + delta * 0.70
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		cc.Brightness = BASE_CC_BRIGHTNESS + delta * 0.12
	end
end

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local function persistSettings()
	task.spawn(function()
		pcall(function()
			RemotesRegistry.Get().Functions.UpdateSettings:InvokeServer({
				MusicVolume = currentSettings.MusicVolume,
				SfxVolume = currentSettings.SfxVolume,
				Brightness = currentSettings.Brightness,
				ViewMyMonsters = currentSettings.ViewMyMonsters,
				ViewOthersMonsters = currentSettings.ViewOthersMonsters,
				AllNormalSize = currentSettings.AllNormalSize,
				FastMode = currentSettings.FastMode,
				HidePlayerAuras = currentSettings.HidePlayerAuras,
			})
		end)
	end)
end

local function updateSliderVisual(refs: SliderRefs?, value: number)
	if not refs then
		return
	end
	local v = math.clamp(value, refs.MinVal, refs.MaxVal)
	local frac = math.clamp((v - refs.MinVal) / math.max(0.001, refs.MaxVal - refs.MinVal), 0, 1)
	refs.Fill.Size = UDim2.fromScale(math.max(0.02, frac), 1)
	refs.Knob.Position = UDim2.fromScale(frac, 0.5)
	refs.ValueLbl.Text = `{math.floor(v * 100 + 0.5)}%`
end

local function updateToggleVisual(key: string, enabled: boolean)
	local t = toggleRefs[key]
	if not t then
		return
	end
	t.Label.Text = if enabled then "ON" else "OFF"
	if t.Grad then
		if enabled then
			t.Grad.Color = ColorSequence.new(UITheme.Colors.GreenLight, UITheme.Colors.GreenDark)
		else
			t.Grad.Color = ColorSequence.new(Color3.fromRGB(92, 102, 128), Color3.fromRGB(52, 58, 76))
		end
	end
end

local function syncFromData(data: StateController.PlayerData?)
	if data and data.Settings then
		currentSettings.MusicVolume = data.Settings.MusicVolume
		currentSettings.SfxVolume = data.Settings.SfxVolume
		currentSettings.Brightness = if typeof(data.Settings.Brightness) == "number"
			then math.clamp(data.Settings.Brightness, MIN_BRIGHTNESS, MAX_BRIGHTNESS)
			else 1.0
		currentSettings.ViewMyMonsters = data.Settings.ViewMyMonsters
		currentSettings.ViewOthersMonsters = data.Settings.ViewOthersMonsters
		currentSettings.AllNormalSize = data.Settings.AllNormalSize
		currentSettings.FastMode = data.Settings.FastMode == true
		currentSettings.HidePlayerAuras = data.Settings.HidePlayerAuras == true
	end
	updateSliderVisual(musicSlider, currentSettings.MusicVolume)
	updateSliderVisual(sfxSlider, currentSettings.SfxVolume)
	updateSliderVisual(brightnessSlider, currentSettings.Brightness)
	applyClientBrightness(currentSettings.Brightness)
	updateToggleVisual("ViewMyMonsters", currentSettings.ViewMyMonsters)
	updateToggleVisual("ViewOthersMonsters", currentSettings.ViewOthersMonsters)
	updateToggleVisual("AllNormalSize", currentSettings.AllNormalSize)
	localPlayer:SetAttribute("FastMode", currentSettings.FastMode)
	updateToggleVisual("FastMode", currentSettings.FastMode)
	localPlayer:SetAttribute("HidePlayerAuras", currentSettings.HidePlayerAuras)
	updateToggleVisual("HidePlayerAuras", currentSettings.HidePlayerAuras)
end

local function createSliderRow(
	parent: Instance,
	order: number,
	titleText: string,
	fillTop: Color3,
	fillBot: Color3,
	onChanged: (number, boolean) -> (),
	minVal: number?,
	maxVal: number?
): SliderRefs
	local lo = minVal or 0
	local hi = maxVal or 1
	local row = Instance.new("Frame")
	row.Name = "SliderRow_" .. titleText
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 52)
	row.BackgroundColor3 = UITheme.Colors.NavyCard
	row.BorderSizePixel = 0
	row.Parent = parent
	UITheme.AddCorner(row, 14)
	UITheme.AddStroke(row, UITheme.Colors.NearBlack, 2.5, Enum.ApplyStrokeMode.Border)

	local lbl = UITheme.CreateChunkyLabel(
		row,
		"Label",
		string.upper(titleText),
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.5
	)
	lbl.Size = UDim2.fromOffset(142, 28)
	lbl.Position = UDim2.new(0, 14, 0.5, 0)
	lbl.AnchorPoint = Vector2.new(0, 0.5)
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local valLbl =
		UITheme.CreateChunkyLabel(row, "Value", "50%", UITheme.Colors.GoldLight, UITheme.Colors.NearBlack, 2.4)
	valLbl.Size = UDim2.fromOffset(60, 26)
	valLbl.Position = UDim2.new(1, -12, 0.5, 0)
	valLbl.AnchorPoint = Vector2.new(1, 0.5)
	valLbl.TextXAlignment = Enum.TextXAlignment.Right

	local track = Instance.new("TextButton")
	track.Name = "Track"
	track.Size = UDim2.new(1, -242, 0, 18)
	track.Position = UDim2.new(0, 162, 0.5, 0)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
	track.BorderSizePixel = 0
	track.AutoButtonColor = false
	track.Text = ""
	track.Parent = row
	UITheme.AddCorner(track, 9)
	UITheme.AddStroke(track, UITheme.Colors.NearBlack, 2, Enum.ApplyStrokeMode.Border)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0.5, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = track
	UITheme.AddCorner(fill, 9)
	UITheme.AddGradient(fill, fillTop, fillBot, 0)

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.fromOffset(26, 26)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = UITheme.Colors.White
	knob.BorderSizePixel = 0
	knob.ZIndex = 4
	knob.Parent = track
	UITheme.AddCorner(knob, 13)
	UITheme.AddStroke(knob, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	local refs: SliderRefs = {
		Fill = fill,
		Knob = knob,
		ValueLbl = valLbl,
		MinVal = lo,
		MaxVal = hi,
	}

	local dragging = false
	local function setFromX(screenX: number, commit: boolean)
		local absPos = track.AbsolutePosition.X
		local absW = math.max(1, track.AbsoluteSize.X)
		local frac = math.clamp((screenX - absPos) / absW, 0, 1)
		local rawVal = lo + frac * (hi - lo)
		local stepped = math.floor(rawVal * 20 + 0.5) / 20 -- smooth 5% steps
		stepped = math.clamp(stepped, lo, hi)
		updateSliderVisual(refs, stepped)
		onChanged(stepped, commit)
	end

	track.InputBegan:Connect(function(inp: InputObject)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(inp.Position.X, false)
		end
	end)

	maid:Connect(UserInputService.InputChanged, function(inp: InputObject)
		if
			dragging
			and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch)
		then
			setFromX(inp.Position.X, false)
		end
	end)

	maid:Connect(UserInputService.InputEnded, function(inp: InputObject)
		if
			dragging
			and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch)
		then
			dragging = false
			setFromX(inp.Position.X, true)
		end
	end)

	return refs
end

local function createToggleRow(parent: Instance, order: number, key: string, titleText: string, subtitle: string)
	local row = Instance.new("Frame")
	row.Name = "ToggleRow_" .. key
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 56)
	row.BackgroundColor3 = UITheme.Colors.NavyCard
	row.BorderSizePixel = 0
	row.Parent = parent
	UITheme.AddCorner(row, 14)
	UITheme.AddStroke(row, UITheme.Colors.NearBlack, 2.5, Enum.ApplyStrokeMode.Border)

	local lbl = UITheme.CreateChunkyLabel(
		row,
		"Title",
		string.upper(titleText),
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.4
	)
	lbl.Size = UDim2.new(1, -138, 0, 24)
	lbl.Position = UDim2.new(0, 14, 0.5, -21)
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local sub = UITheme.CreateChunkyLabel(row, "Sub", subtitle, UITheme.Colors.TextMuted, UITheme.Colors.NearBlack, 1.6)
	sub.Size = UDim2.new(1, -138, 0, 18)
	sub.Position = UDim2.new(0, 14, 0.5, 4)
	sub.TextXAlignment = Enum.TextXAlignment.Left

	local btn, btnTxt = UITheme.CreateGlossyButton(row, {
		Name = "ToggleBtn_" .. key,
		Text = "ON",
		Size = UDim2.fromOffset(102, 46),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = UITheme.Colors.GreenLight,
		BottomColor = UITheme.Colors.GreenDark,
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			onClick()
			local nextVal = not (currentSettings :: any)[key];
			(currentSettings :: any)[key] = nextVal
			if key == "FastMode" or key == "HidePlayerAuras" then
				localPlayer:SetAttribute(key, nextVal)
			end
			updateToggleVisual(key, nextVal)
			persistSettings()
		end,
	})

	toggleRefs[key] = {
		Button = btn,
		Label = btnTxt,
		Grad = btn:FindFirstChildOfClass("UIGradient"),
	}
end

function SettingsUIController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "SettingsUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 19
	gui.Parent = playerGui
	maid:GiveTask(gui)
	local responsiveScale = UITheme.AttachResponsiveScale(gui, Vector2.new(610, 620))

	local panel = UITheme.CreateStyledPanel(gui, {
		Name = "SettingsModal",
		Title = "SETTINGS",
		Theme = "Purple",
		Size = UDim2.fromOffset(540, 540),
		ZIndex = 22,
		OnHover = onHover,
		OnClose = function()
			onClick()
			StateController:CloseModals()
		end,
	})
	modalRoot = panel.Root

	local content = Instance.new("ScrollingFrame")
	content.Name = "SettingsList"
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 5
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.Parent = panel.Body
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = content
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = content

	UITheme.CreateSectionDivider(content, "AUDIO", UITheme.Colors.PurpleMain, 1)

	musicSlider = createSliderRow(
		content,
		2,
		"Music",
		UITheme.Colors.PurpleLight,
		UITheme.Colors.PurpleDark,
		function(v: number, commit: boolean)
			currentSettings.MusicVolume = v
			AudioController:SetMusicVolume(v)
			if commit then
				persistSettings()
			end
		end
	)

	sfxSlider = createSliderRow(
		content,
		3,
		"SFX",
		UITheme.Colors.GreenLight,
		UITheme.Colors.GreenDark,
		function(v: number, commit: boolean)
			currentSettings.SfxVolume = v
			AudioController:SetSfxVolume(v)
			if commit then
				AudioController:Play2D("UIClick")
				persistSettings()
			end
		end
	)

	UITheme.CreateSectionDivider(content, "DISPLAY", UITheme.Colors.BlueMain, 4)

	brightnessSlider = createSliderRow(
		content,
		5,
		"Brightness",
		UITheme.Colors.GoldLight,
		UITheme.Colors.GoldDark,
		function(v: number, commit: boolean)
			currentSettings.Brightness = v
			applyClientBrightness(v)
			if commit then
				persistSettings()
			end
		end,
		MIN_BRIGHTNESS,
		MAX_BRIGHTNESS
	)

	createToggleRow(content, 6, "FastMode", "Fast Mode", "Reduce shadows and effects for smoother play")
	createToggleRow(
		content,
		7,
		"HidePlayerAuras",
		"Hide Player Auras",
		"Turn off body, weapon, and trail auras on all players"
	)
	createToggleRow(content, 8, "ViewMyMonsters", "View My Monsters", "Show roaming monsters on your own pasture plot")
	createToggleRow(
		content,
		9,
		"ViewOthersMonsters",
		"View Others' Monsters",
		"Show monsters roaming on other players' plots"
	)
	createToggleRow(
		content,
		10,
		"AllNormalSize",
		"All Monsters Normal Size",
		"Render Huge / Massive plot monsters at compact Normal scale"
	)

	local function resizeToggles()
		local height = math.max(46, math.ceil(45 / responsiveScale.Scale))
		for _, refs in toggleRefs do
			local row = refs.Button.Parent
			if row and row:IsA("Frame") then
				row.Size = UDim2.new(1, 0, 0, height + 10)
				refs.Button.Size = UDim2.fromOffset(math.max(102, height), height)
			end
		end
	end
	maid:GiveTask(responsiveScale:GetPropertyChangedSignal("Scale"):Connect(resizeToggles))
	resizeToggles()
end

function SettingsUIController:Start()
	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		if modalRoot then
			local shouldOpen = (modalName == "Settings")
			if shouldOpen then
				modalRoot.Visible = true
				UITheme.AnimateModalOpen(modalRoot)
				syncFromData(StateController:GetData())
			elseif modalRoot.Visible then
				UITheme.AnimateModalClose(modalRoot)
			end
		end
	end))

	maid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		syncFromData(data)
	end))

	syncFromData(StateController:GetData())
end

return SettingsUIController
