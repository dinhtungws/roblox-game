--!strict

-- LoadingController (Phase 6 — Festive Winter Loading Screen & Asset Preloader):
--   - Displays snow-dusted "SLASH FOR MONSTER" loading curtain while StateController hydrates
--     and ContentProvider:PreloadAsync warms icons/VFX/audio assets
--   - Smooth drifting snow particles, animated progress bar, and crisp fade-out (capped at 2.4s)
--   - Maid cleanup destroys loading UI completely once dismissed (zero lingering overhead)

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetsConfig = require(Config:WaitForChild("Assets"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))

local LoadingController = {
	Name = "LoadingController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local backdrop: Frame? = nil
local fillBar: Frame? = nil
local statusLbl: TextLabel? = nil
local snowDots: { Frame } = {}

local function collectPreloadAssets(): { string }
	local list: { string } = { AssetsConfig.IconAtlas }
	for _, id in pairs(AssetsConfig.Icons :: { [string]: string }) do
		if id ~= "" and id ~= "rbxassetid://0" then
			table.insert(list, id)
		end
	end
	for _, id in pairs(AssetsConfig.VFX :: { [string]: string }) do
		if id ~= "" and id ~= "rbxassetid://0" then
			table.insert(list, id)
		end
	end
	for _, soundSpec in pairs(AssetsConfig.Sounds :: { [string]: { Asset: string } }) do
		if soundSpec.Asset ~= "" and soundSpec.Asset ~= "rbxassetid://0" then
			table.insert(list, soundSpec.Asset)
		end
	end
	return list
end

local function setProgress(ratio: number, message: string)
	if fillBar then
		TweenService:Create(fillBar, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(math.clamp(ratio, 0.04, 1), 1),
		}):Play()
	end
	if statusLbl then
		statusLbl.Text = message
	end
end

local function buildLoadingUI()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "FrostbladeLoadingUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 50
	gui.Parent = playerGui
	maid:GiveTask(gui)

	local bg = Instance.new("Frame")
	bg.Name = "Backdrop"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(14, 30, 56)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	UITheme.AddGradient(bg, Color3.fromRGB(24, 62, 114), Color3.fromRGB(10, 20, 42), 135)
	backdrop = bg

	-- Drifting winter snow particles
	table.clear(snowDots)
	for i = 1, 28 do
		local sz = math.random(5, 11)
		local dot = Instance.new("Frame")
		dot.Name = "Snow_" .. tostring(i)
		dot.Size = UDim2.fromOffset(sz, sz)
		dot.Position = UDim2.fromScale(math.random(2, 98) / 100, math.random(2, 98) / 100)
		dot.BackgroundColor3 = UITheme.Colors.SnowCap
		dot.BackgroundTransparency = 0.35
		dot.BorderSizePixel = 0
		dot.ZIndex = 2
		dot.Parent = bg
		UITheme.AddCorner(dot, sz)
		table.insert(snowDots, dot)
	end

	-- Center scaled emblem container
	local center = Instance.new("Frame")
	center.Name = "CenterCard"
	center.Size = UDim2.fromOffset(560, 260)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.BackgroundTransparency = 1
	center.ZIndex = 5
	center.Parent = bg
	UITheme.AttachResponsiveScale(gui)

	local emblem = Instance.new("Frame")
	emblem.Name = "Emblem"
	emblem.Size = UDim2.fromOffset(500, 92)
	emblem.Position = UDim2.new(0.5, 0, 0, 12)
	emblem.AnchorPoint = Vector2.new(0.5, 0)
	emblem.BackgroundColor3 = Color3.new(1, 1, 1)
	emblem.BorderSizePixel = 0
	emblem.ZIndex = 6
	emblem.Parent = center
	UITheme.AddCorner(emblem, 24)
	UITheme.AddGradient(emblem, UITheme.Colors.CyanLight, UITheme.Colors.BlueDark, 90)
	UITheme.AddStroke(emblem, UITheme.Colors.GoldLight, 4.5, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(emblem, 10)

	local title = UITheme.CreateChunkyLabel(
		emblem,
		"GameTitle",
		"SLASH FOR MONSTER",
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		5
	)
	title.Size = UDim2.fromScale(0.92, 0.78)
	title.Position = UDim2.fromScale(0.5, 0.54)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.ZIndex = 8

	local tag = UITheme.CreateChunkyLabel(
		center,
		"Tagline",
		"TRAIN RANGE  •  SUMMON THE LAND  •  SLASH & COLLECT!",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		2.8
	)
	tag.Size = UDim2.fromOffset(520, 32)
	tag.Position = UDim2.new(0.5, 0, 0, 118)
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.ZIndex = 6

	-- Progress bar shell
	local barBg = Instance.new("Frame")
	barBg.Name = "LoadingBar"
	barBg.Size = UDim2.fromOffset(440, 30)
	barBg.Position = UDim2.new(0.5, 0, 0, 168)
	barBg.AnchorPoint = Vector2.new(0.5, 0)
	barBg.BackgroundColor3 = Color3.fromRGB(12, 22, 42)
	barBg.BorderSizePixel = 0
	barBg.ClipsDescendants = true
	barBg.ZIndex = 6
	barBg.Parent = center
	UITheme.AddCorner(barBg, 14)
	UITheme.AddStroke(barBg, UITheme.Colors.White, 3, Enum.ApplyStrokeMode.Border)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0.08, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 7
	fill.Parent = barBg
	UITheme.AddCorner(fill, 12)
	UITheme.AddGradient(fill, UITheme.Colors.GreenLight, UITheme.Colors.CyanMain, 0)
	fillBar = fill

	local st = UITheme.CreateChunkyLabel(
		center,
		"StatusText",
		"READYING YOUR WEAPON...",
		UITheme.Colors.SnowCap,
		UITheme.Colors.DarkOutline,
		2.2
	)
	st.Size = UDim2.fromOffset(440, 26)
	st.Position = UDim2.new(0.5, 0, 0, 208)
	st.AnchorPoint = Vector2.new(0.5, 0)
	st.ZIndex = 6
	statusLbl = st

	-- Gentle snow drift loop
	maid:Connect(RunService.RenderStepped, function(dt: number)
		for idx, dot in snowDots do
			if dot.Parent then
				local sy = 0.14 + (idx % 4) * 0.05
				local sx = -0.04 - (idx % 3) * 0.015
				dot.Position =
					UDim2.fromScale((dot.Position.X.Scale + sx * dt) % 1, (dot.Position.Y.Scale + sy * dt) % 1)
			end
		end
	end)
end

function LoadingController:Init()
	buildLoadingUI()
end

function LoadingController:Start()
	local startedAt = os.clock()
	setProgress(0.28, "PRELOADING WINTER WILDS...")

	local preloadDone = false
	task.spawn(function()
		local assets = collectPreloadAssets()
		if #assets > 0 then
			pcall(function()
				ContentProvider:PreloadAsync(assets)
			end)
		end
		preloadDone = true
	end)

	-- Wait for profile hydration + asset warmup (hard-capped at 2.2s so players never stall!)
	while (not preloadDone or StateController:GetData() == nil) and (os.clock() - startedAt) < 2.2 do
		local u = math.clamp((os.clock() - startedAt) / 2.2, 0, 1)
		local msg = if StateController:GetData() == nil
			then "LOADING YOUR PLOT & WEAPONS..."
			else "WARMING UP VFX & AUDIO..."
		setProgress(0.28 + u * 0.62, msg)
		task.wait(0.08)
	end

	setProgress(1.0, "READY TO HUNT!")
	local minShowLeft = 0.55 - (os.clock() - startedAt)
	if minShowLeft > 0 then
		task.wait(minShowLeft)
	end

	-- Fade out cleanly and release all loading screen instances + connections
	local bg = backdrop
	if bg then
		local fadeInfo = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(bg, fadeInfo, { BackgroundTransparency = 1 }):Play()
		for _, desc in bg:GetDescendants() do
			if desc:IsA("TextLabel") then
				TweenService:Create(desc, fadeInfo, { TextTransparency = 1 }):Play()
			elseif desc:IsA("UIStroke") then
				TweenService:Create(desc, fadeInfo, { Transparency = 1 }):Play()
			elseif desc:IsA("Frame") then
				TweenService:Create(desc, fadeInfo, { BackgroundTransparency = 1 }):Play()
			end
		end
		task.wait(0.46)
	end

	maid:Destroy()
	backdrop = nil
	fillBar = nil
	statusLbl = nil
	table.clear(snowDots)
end

return LoadingController
