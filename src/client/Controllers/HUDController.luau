--!strict

-- HUDController (UI Parity Redesign):
--   - Bottom-left: NO frames! Crisp icon + big outlined colored numbers (Blizzard Gems, Range orange-red + mult, Cash green + mult)
--   - Left side: Large icon buttons with labels (SHOP, INDEX, SETTINGS)
--   - Top-right: Lucky Hunt rainbow-border banner + counter + DETAILS, PASS banner, MONSTERS button
--   - Bottom-right: Weather icon with timer (BLIZZARD)
--   - Lucky Hunt Info Modal (Green striped+stud header, explanation, 3-column Average / Best roll / Lucky Hunt odds
--     table for Mutations & Sizes, live "Your dice now" line from PlayerData, glossy green GOT IT!)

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
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local DiceConfig = require(Config:WaitForChild("Dice"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local RareSpawnBanner = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("RareSpawnBanner"))
local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

local HUDController = {
	Name = "HUDController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local rootFrame: Frame? = nil
local blizzardGemsValueLbl: TextLabel? = nil
local gemsValueLbl: TextLabel? = nil
local rangeValueLbl: TextLabel? = nil
local rangeMultLbl: TextLabel? = nil
local cashValueLbl: TextLabel? = nil
local cashMultLbl: TextLabel? = nil
local luckyCountLbl: TextLabel? = nil
local luckyBorderGrad: UIGradient? = nil
local blizzardLbl: TextLabel? = nil
local blizzardBiomeListFrame: Frame? = nil
local toastContainer: Frame? = nil

-- Modals
local luckyDetailsModal: Frame? = nil
local ShopConfig = require(Config:WaitForChild("RobuxShop"))
local market = game:GetService("MarketplaceService")
local luckyBuy: TextButton? = nil
local outsidePrice: TextLabel? = nil
local luckyPrice: TextLabel? = nil
local displayedProduct = 0
local luckyOddsScroll: ScrollingFrame? = nil
local luckyYourDiceLbl: TextLabel? = nil
local luckyYourDiceIcons: Frame? = nil

local lastWeaponShopTeleportAt = -math.huge
local WEAPON_SHOP_TP_COOLDOWN = 2.0

-- Home button state
local homeTeleportBusy = false
local homeCooldownUntil = 0
local homeBtnRef: TextButton? = nil
local homeCooldownOverlay: Frame? = nil
local homeCooldownLbl: TextLabel? = nil
local homeTooltip: Frame? = nil
local homeFadeOverlay: Frame? = nil
local requestTeleportHomeFn: (() -> ())? = nil

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

-- Resolves dedicated icon key first, falling back cleanly if not yet uploaded to Roblox.
local function resolveIconKey(primaryKey: string, fallbackKey: string?): string
	local icons = AssetsConfig.Icons :: { [string]: string }
	local primary = AssetsConfig.IconId(primaryKey)
	if primary and primary ~= "" and primary ~= "rbxassetid://0" then
		return primaryKey
	end
	if fallbackKey and fallbackKey ~= "" then
		local fb = icons[fallbackKey]
		if fb and fb ~= "" and fb ~= "rbxassetid://0" then
			return fallbackKey
		end
	end
	return primaryKey
end

local function showToast(text: string, color: Color3?)
	if not toastContainer then
		return
	end
	local pill = Instance.new("Frame")
	pill.Name = "Toast"
	pill.Size = UDim2.fromOffset(440, 42)
	pill.BackgroundColor3 = UITheme.Colors.NavyDeep
	pill.BackgroundTransparency = 0.08
	pill.BorderSizePixel = 0
	pill.Parent = toastContainer

	UITheme.AddCorner(pill, 14)
	UITheme.AddStroke(pill, color or UITheme.Colors.GoldLight, 3, Enum.ApplyStrokeMode.Border)

	local lbl =
		UITheme.CreateChunkyLabel(pill, "Text", text, color or UITheme.Colors.White, UITheme.Colors.NearBlack, 2.6)
	lbl.Size = UDim2.fromScale(0.94, 0.78)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)

	local scale = Instance.new("UIScale")
	scale.Scale = 0.72
	scale.Parent = pill
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()

	local holdSec = 3.0
	task.delay(holdSec, function()
		if pill.Parent then
			TweenService:Create(pill, TweenInfo.new(0.28), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(lbl, TweenInfo.new(0.28), { TextTransparency = 1 }):Play()
			task.delay(0.3, function()
				if pill.Parent then
					pill:Destroy()
				end
			end)
		end
	end)
end

-- Frameless bottom-left currency row (NO background box/frame! Icon + big outlined colored numbers + snug mult)
local function createFramelessCurrencyRow(
	parent: Instance,
	order: number,
	name: string,
	iconKey: string,
	fallbackGlyph: string,
	numberColor: Color3,
	multColor: Color3?
): (TextLabel, TextLabel?)
	local row = Instance.new("Frame")
	row.Name = name
	row.LayoutOrder = order
	row.Size = UDim2.fromOffset(0, 42)
	row.AutomaticSize = Enum.AutomaticSize.X
	row.BackgroundTransparency = 1
	row.Parent = parent

	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.Padding = UDim.new(0, 8)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = row

	local iconAsset = AssetsConfig.IconId(iconKey)
	if iconAsset and iconAsset ~= "" then
		local img = Instance.new("ImageLabel")
		img.Name = "Icon"
		img.LayoutOrder = 1
		img.Size = UDim2.fromOffset(36, 36)
		img.BackgroundTransparency = 1
		AssetsConfig.SetIcon(img, iconKey)
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = row
		UITheme.AddAspectRatio(img, 1)
	else
		local badge =
			UITheme.CreateChunkyLabel(row, "IconGlyph", fallbackGlyph, numberColor, UITheme.Colors.NearBlack, 3)
		badge.LayoutOrder = 1
		badge.Size = UDim2.fromOffset(34, 34)
	end

	local valLbl = UITheme.CreateChunkyLabel(row, "Value", "0", numberColor, UITheme.Colors.NearBlack, 3.8)
	valLbl.LayoutOrder = 2
	valLbl.Size = UDim2.fromOffset(0, 38)
	valLbl.AutomaticSize = Enum.AutomaticSize.X
	valLbl.TextScaled = false
	valLbl.TextSize = 31
	valLbl.TextXAlignment = Enum.TextXAlignment.Left

	local multLbl: TextLabel? = nil
	if multColor then
		local mLbl = UITheme.CreateChunkyLabel(row, "Mult", "x1.0", multColor, UITheme.Colors.NearBlack, 3.2)
		mLbl.LayoutOrder = 3
		mLbl.Size = UDim2.fromOffset(0, 30)
		mLbl.AutomaticSize = Enum.AutomaticSize.X
		mLbl.TextScaled = false
		mLbl.TextSize = 22
		mLbl.TextXAlignment = Enum.TextXAlignment.Left
		multLbl = mLbl
	end

	return valLbl, multLbl
end

-- Crisp chunky vector house icon for the left-side HOME HUD button
local function attachChunkyHouseIcon(parent: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "HouseVector"
	holder.Size = UDim2.fromOffset(42, 40)
	holder.Position = UDim2.new(0.5, 0, 0, 7)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 3
	holder.Parent = parent

	-- Chimney
	local chimney = Instance.new("Frame")
	chimney.Name = "Chimney"
	chimney.Size = UDim2.fromOffset(7, 13)
	chimney.Position = UDim2.fromOffset(29, 4)
	chimney.BackgroundColor3 = Color3.fromRGB(246, 118, 92)
	chimney.BorderSizePixel = 0
	chimney.ZIndex = 3
	chimney.Parent = holder
	UITheme.AddCorner(chimney, 2)
	UITheme.AddStroke(chimney, UITheme.Colors.NearBlack, 2, Enum.ApplyStrokeMode.Border)

	-- House body (walls)
	local body = Instance.new("Frame")
	body.Name = "Walls"
	body.Size = UDim2.fromOffset(28, 20)
	body.Position = UDim2.new(0.5, 0, 1, -2)
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.BackgroundColor3 = Color3.fromRGB(255, 248, 232)
	body.BorderSizePixel = 0
	body.ZIndex = 4
	body.Parent = holder
	UITheme.AddCorner(body, 4)
	UITheme.AddStroke(body, UITheme.Colors.NearBlack, 2.2, Enum.ApplyStrokeMode.Border)

	-- Warm wooden door
	local door = Instance.new("Frame")
	door.Name = "Door"
	door.Size = UDim2.fromOffset(10, 13)
	door.Position = UDim2.fromScale(0.5, 1)
	door.AnchorPoint = Vector2.new(0.5, 1)
	door.BackgroundColor3 = Color3.fromRGB(196, 118, 56)
	door.BorderSizePixel = 0
	door.ZIndex = 5
	door.Parent = body
	UITheme.AddCorner(door, 3)
	UITheme.AddStroke(door, UITheme.Colors.NearBlack, 1.8, Enum.ApplyStrokeMode.Border)

	-- Pitched roof (left & right slopes meeting at peak)
	for _, spec in
		{
			{ name = "RoofL", x = 12, rot = -36 },
			{ name = "RoofR", x = 30, rot = 36 },
		}
	do
		local slope = Instance.new("Frame")
		slope.Name = spec.name
		slope.Size = UDim2.fromOffset(24, 8)
		slope.Position = UDim2.fromOffset(spec.x, 11)
		slope.AnchorPoint = Vector2.new(0.5, 0.5)
		slope.Rotation = spec.rot
		slope.BackgroundColor3 = Color3.fromRGB(255, 102, 82)
		slope.BorderSizePixel = 0
		slope.ZIndex = 6
		slope.Parent = holder
		UITheme.AddCorner(slope, 3)
		UITheme.AddStroke(slope, UITheme.Colors.NearBlack, 2.2, Enum.ApplyStrokeMode.Border)
	end
end

-- Quick expanding whoosh ring + sparkle burst at teleport origin/destination
local function spawnHomeWhooshVFX(worldPos: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "HomeWhooshRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.35, 2.2, 2.2)
	ring.CFrame = CFrame.new(worldPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(88, 226, 255)
	ring.Transparency = 0.15
	ring.Parent = Workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(120, 242, 255), Color3.fromRGB(255, 232, 112))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.28, 0.48)
	emitter.Speed = NumberRange.new(8, 18)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.LightEmission = 1
	emitter.Parent = ring
	emitter:Emit(14)

	TweenService:Create(ring, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, 9.5, 9.5),
		Transparency = 1,
	}):Play()

	task.delay(0.55, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

-- Large square-ish left-side HUD icon button with bold outlined label underneath
local function createLeftIconButton(
	parent: Instance,
	order: number,
	name: string,
	labelText: string,
	iconKey: string,
	fallbackGlyph: string,
	topCol: Color3,
	botCol: Color3,
	subTimer: string?,
	onActivated: () -> ()
): (TextButton, TextLabel?)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.LayoutOrder = order
	btn.Size = UDim2.fromOffset(82, 82)
	btn.BackgroundColor3 = Color3.new(1, 1, 1)
	btn.AutoButtonColor = false
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Parent = parent
	UITheme.AddCorner(btn, 16)
	UITheme.AddGradient(btn, topCol, botCol, 90)
	UITheme.AddStroke(btn, UITheme.Colors.NearBlack, 3.5, Enum.ApplyStrokeMode.Border)

	-- Inner top shine
	local gloss = Instance.new("Frame")
	gloss.Size = UDim2.fromScale(0.88, 0.34)
	gloss.Position = UDim2.fromScale(0.5, 0.06)
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.8
	gloss.BorderSizePixel = 0
	gloss.Parent = btn
	UITheme.AddCorner(gloss, 10)

	-- 3D bottom lip
	local lip = Instance.new("Frame")
	lip.Size = UDim2.new(1, 0, 0, 6)
	lip.Position = UDim2.new(0, 0, 1, -6)
	lip.BackgroundColor3 = Color3.new(0, 0, 0)
	lip.BackgroundTransparency = 0.72
	lip.BorderSizePixel = 0
	lip.Parent = btn
	UITheme.AddCorner(lip, 10)

	local iconAsset = AssetsConfig.IconId(iconKey)
	if iconAsset and iconAsset ~= "" then
		local ic = Instance.new("ImageLabel")
		ic.Name = "Icon"
		ic.Size = UDim2.fromOffset(49, 49)
		ic.Position = UDim2.new(0.5, 0, 0, 6)
		ic.AnchorPoint = Vector2.new(0.5, 0)
		ic.BackgroundTransparency = 1
		AssetsConfig.SetIcon(ic, iconKey)
		ic.ScaleType = Enum.ScaleType.Fit
		ic.ZIndex = 3
		ic.Parent = btn
		UITheme.AddAspectRatio(ic, 1)
	else
		local gl =
			UITheme.CreateChunkyLabel(btn, "Glyph", fallbackGlyph, UITheme.Colors.White, UITheme.Colors.NearBlack, 3)
		gl.Size = UDim2.fromOffset(44, 42)
		gl.Position = UDim2.new(0.5, 0, 0, 5)
		gl.AnchorPoint = Vector2.new(0.5, 0)
		gl.ZIndex = 3
	end

	local lbl = UITheme.CreateChunkyLabel(btn, "Label", labelText, UITheme.Colors.White, UITheme.Colors.NearBlack, 2.6)
	lbl.Size = UDim2.new(0.96, 0, 0, 20)
	lbl.Position = UDim2.new(0.5, 0, 1, if subTimer then -23 else -7)
	lbl.AnchorPoint = Vector2.new(0.5, 1)
	lbl.ZIndex = 4

	local timerL: TextLabel? = nil
	if subTimer then
		local tL =
			UITheme.CreateChunkyLabel(btn, "Timer", subTimer, UITheme.Colors.GoldLight, UITheme.Colors.NearBlack, 2)
		tL.Size = UDim2.new(0.92, 0, 0, 15)
		tL.Position = UDim2.new(0.5, 0, 1, -7)
		tL.AnchorPoint = Vector2.new(0.5, 1)
		tL.ZIndex = 4
		timerL = tL
	end

	local sc = Instance.new("UIScale")
	sc.Scale = 1
	sc.Parent = btn
	btn.MouseEnter:Connect(function()
		onHover()
		TweenService:Create(sc, TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.07 })
			:Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.09), { Scale = 1 }):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.07), { Scale = 0.92 }):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.04 }):Play()
	end)
	btn.Activated:Connect(onActivated)

	return btn, timerL
end

local function createEventTimerBadge(
	parent: Instance,
	order: number,
	name: string,
	iconKey: string,
	topColor: Color3,
	botColor: Color3
): TextLabel
	local pill = Instance.new("Frame")
	pill.Name = name
	pill.LayoutOrder = order
	pill.Size = UDim2.fromOffset(238, 38)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.BorderSizePixel = 0
	pill.Parent = parent

	UITheme.AddCorner(pill, 12)
	UITheme.AddGradient(pill, topColor, botColor, 90)
	UITheme.AddStroke(pill, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	-- Subtle glossy top highlight for cohesion with HUD buttons
	local pillShine = Instance.new("Frame")
	pillShine.Name = "Gloss"
	pillShine.Size = UDim2.fromScale(0.94, 0.36)
	pillShine.Position = UDim2.fromScale(0.5, 0.06)
	pillShine.AnchorPoint = Vector2.new(0.5, 0)
	pillShine.BackgroundColor3 = Color3.new(1, 1, 1)
	pillShine.BackgroundTransparency = 0.84
	pillShine.BorderSizePixel = 0
	pillShine.ZIndex = 2
	pillShine.Parent = pill
	UITheme.AddCorner(pillShine, 8)

	local iconAsset = AssetsConfig.IconId(iconKey)
	if iconAsset and iconAsset ~= "" then
		local ic = Instance.new("ImageLabel")
		ic.Name = "Icon"
		ic.Size = UDim2.fromOffset(30, 30)
		ic.Position = UDim2.new(0, 5, 0.5, 0)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.BackgroundTransparency = 1
		AssetsConfig.SetIcon(ic, iconKey)
		ic.ScaleType = Enum.ScaleType.Fit
		ic.ZIndex = 3
		ic.Parent = pill
		UITheme.AddAspectRatio(ic, 1)
	end

	local lbl = UITheme.CreateChunkyLabel(pill, "Text", "00:00", UITheme.Colors.White, UITheme.Colors.NearBlack, 2.3)
	lbl.Size = UDim2.new(1, -44, 0.78, 0)
	lbl.Position = UDim2.new(0, 40, 0.5, 0)
	lbl.AnchorPoint = Vector2.new(0, 0.5)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 3
	return lbl
end

-- =============================================================================
-- LUCKY HUNT INFO MODAL (GREEN HEADER, 3-COLUMN ODDS TABLE, YOUR DICE NOW, GOT IT!)
-- =============================================================================
local function updateLuckyOffer(data: StateController.PlayerData?)
	local buy, label = luckyBuy, luckyPrice
	if buy and label and data then
		local offer = ShopConfig.NextLucky(data.LuckyHunts.Purchases)
		if displayedProduct ~= offer.Id then
			displayedProduct = offer.Id
			if outsidePrice then
				outsidePrice.Visible = false
			end
			buy.Visible = false
			if offer.Id > 0 then
				task.spawn(function()
					local ok, price = pcall(function()
						if
							game:GetService("PolicyService")
								:GetPolicyInfoForPlayerAsync(localPlayer).ArePaidRandomItemsRestricted
						then
							return nil
						end
						local info = market:GetProductInfoAsync(offer.Id, Enum.InfoType.Product)
						return if info.IsForSale then info.PriceInRobux else nil
					end)
					if ok and price and displayedProduct == offer.Id and buy.Parent then
						label.Text = `+1 HUNT • \u{E002} {price}`
						if outsidePrice then
							outsidePrice.Text = `\u{E002} {price}`
							outsidePrice.Visible = true
						end
						buy.Visible = true
					end
				end)
			end
		end
	end
end
local function populateLuckyDetailsContent(data: StateController.PlayerData?)
	updateLuckyOffer(data)
	local scroll = luckyOddsScroll
	if not scroll then
		return
	end
	for _, c in scroll:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end

	local mults = StateController:GetMultipliers()
	local timers = StateController:GetTimers()
	local lineup = DiceConfig.GetPlayerDiceLineup(data)
	local mult = mults.Luck * (1 + math.clamp(data.BlizzardDiceUpgrades or 0, 0, 15) * 0.01)
	local avgLuck, bestLuck = DiceConfig.ComputeAverageAndBestLuck(lineup, mult)
	local meanQuality, bestQuality = DiceConfig.QualityStats(lineup, mult)
	if luckyYourDiceLbl then
		luckyYourDiceLbl.Text =
			`YOUR DICE NOW: {DiceConfig.FormatLineupSummary(lineup)}  •  AVG x{NumberFormat.Abbreviate(
				math.floor(avgLuck + 0.5)
			)}  •  BEST x{NumberFormat.Abbreviate(math.floor(bestLuck + 0.5))}`
	end
	if luckyYourDiceIcons then
		for _, c in luckyYourDiceIcons:GetChildren() do
			if c:IsA("ImageLabel") then
				c:Destroy()
			end
		end
		for idx, tier in lineup do
			local dCfg = DiceConfig.Get(tier)
			local assetId = AssetsConfig.IconId(dCfg.IconKey)
			if assetId and assetId ~= "" then
				local ic = Instance.new("ImageLabel")
				ic.Name = `DieIcon_{idx}`
				ic.LayoutOrder = idx
				ic.Size = UDim2.fromOffset(26, 26)
				ic.BackgroundTransparency = 1
				AssetsConfig.SetIcon(ic, dCfg.IconKey)
				ic.ScaleType = Enum.ScaleType.Fit
				ic.ZIndex = 34
				ic.Parent = luckyYourDiceIcons
			end
		end
	end

	local order = 0
	local function addColumnHeader()
		order += 1
		local hdr = Instance.new("Frame")
		hdr.Name = `ColHeader_{order}`
		hdr.LayoutOrder = order
		hdr.Size = UDim2.new(1, -6, 0, 24)
		hdr.BackgroundColor3 = Color3.fromRGB(14, 20, 38)
		hdr.BorderSizePixel = 0
		hdr.Parent = scroll
		UITheme.AddCorner(hdr, 8)

		local cols = {
			{ txt = "OUTCOME", x = 0.02, w = 0.40, align = Enum.TextXAlignment.Left, col = UITheme.Colors.TextMuted },
			{ txt = "AVERAGE", x = 0.42, w = 0.19, align = Enum.TextXAlignment.Center, col = UITheme.Colors.White },
			{
				txt = "BEST ROLL",
				x = 0.61,
				w = 0.19,
				align = Enum.TextXAlignment.Center,
				col = UITheme.Colors.GoldLight,
			},
			{
				txt = "LUCKY HUNT",
				x = 0.80,
				w = 0.19,
				align = Enum.TextXAlignment.Center,
				col = UITheme.Colors.GreenLight,
			},
		}
		for _, c in cols do
			local l = UITheme.CreateChunkyLabel(hdr, c.txt, c.txt, c.col, UITheme.Colors.NearBlack, 1.8)
			l.Size = UDim2.fromScale(c.w, 0.86)
			l.Position = UDim2.fromScale(c.x, 0.5)
			l.AnchorPoint = Vector2.new(0, 0.5)
			l.TextXAlignment = c.align
		end
	end

	local function addOddsRows(rows: { DiceConfig.OddsTableRow })
		for idx, r in rows do
			order += 1
			local row = Instance.new("Frame")
			row.Name = `Row_{r.Id}_{order}`
			row.LayoutOrder = order
			row.Size = UDim2.new(1, -6, 0, 30)
			row.BackgroundColor3 = if idx % 2 == 0 then Color3.fromRGB(22, 30, 56) else Color3.fromRGB(16, 22, 42)
			row.BorderSizePixel = 0
			row.Parent = scroll
			UITheme.AddCorner(row, 8)

			local textOffsetX = 10
			if r.IconKey then
				local assetId = AssetsConfig.IconId(r.IconKey)
				if assetId and assetId ~= "" then
					local ic = Instance.new("ImageLabel")
					ic.Size = UDim2.fromOffset(22, 22)
					ic.Position = UDim2.new(0, 8, 0.5, 0)
					ic.AnchorPoint = Vector2.new(0, 0.5)
					ic.BackgroundTransparency = 1
					AssetsConfig.SetIcon(ic, r.IconKey)
					ic.ScaleType = Enum.ScaleType.Fit
					ic.Parent = row
					textOffsetX = 34
				end
			end

			local nameL = UITheme.CreateChunkyLabel(
				row,
				"Name",
				`{r.Label} ({r.MultLabel})`,
				r.Color,
				UITheme.Colors.NearBlack,
				1.9
			)
			nameL.Size = UDim2.new(0.41, -textOffsetX, 0.84, 0)
			nameL.Position = UDim2.new(0, textOffsetX, 0.5, 0)
			nameL.AnchorPoint = Vector2.new(0, 0.5)
			nameL.TextXAlignment = Enum.TextXAlignment.Left

			local vals = {
				{ pct = r.AvgPct, x = 0.42, col = UITheme.Colors.White },
				{ pct = r.BestPct, x = 0.61, col = UITheme.Colors.GoldLight },
				{
					pct = r.LuckyPct,
					x = 0.80,
					col = if r.LuckyPct > 0 then UITheme.Colors.GreenLight else Color3.fromRGB(110, 122, 148),
				},
			}
			for vi, v in vals do
				local vl = UITheme.CreateChunkyLabel(
					row,
					`Val_{vi}`,
					if vi == 3 then DiceConfig.FormatPct(v.pct) else string.format("%g%%", v.pct * 100),
					v.col,
					UITheme.Colors.NearBlack,
					1.9
				)
				vl.Size = UDim2.fromScale(0.19, 0.82)
				vl.Position = UDim2.fromScale(v.x, 0.5)
				vl.AnchorPoint = Vector2.new(0, 0.5)
			end
		end
	end

	order += 1
	UITheme.CreateSectionDivider(scroll, "SPECIES UPGRADE", UITheme.Colors.CyanMain, order)
	addColumnHeader()
	addOddsRows({
		{
			Id = "Upgrade",
			Label = "+1 tier",
			MultLabel = "if eligible",
			Color = UITheme.Colors.GoldLight,
			AvgPct = DiceConfig.UpgradeChance(meanQuality, meanQuality, bestQuality, false),
			BestPct = DiceConfig.UpgradeChance(bestQuality, meanQuality, bestQuality, false),
			LuckyPct = DiceConfig.UpgradeChance(1, meanQuality, bestQuality, true),
		},
	})
	order += 1
	UITheme.CreateSectionDivider(scroll, "MUTATION WEIGHTS", UITheme.Colors.GreenMain, order)
	addColumnHeader()
	addOddsRows(DiceConfig.BuildMutationOddsRows(meanQuality, bestQuality, timers.BlizzardActive))

	order += 1
	UITheme.CreateSectionDivider(scroll, "SIZE WEIGHTS", UITheme.Colors.GoldMain, order)
	addColumnHeader()
	addOddsRows(DiceConfig.BuildSizeOddsRows(meanQuality, bestQuality))
end

local function buildLuckyDetailsModal(parent: ScreenGui): Frame
	local panel = UITheme.CreateStyledPanel(parent, {
		Name = "LuckyDetailsModal",
		Title = "LUCKY HUNT INFO",
		Theme = "Green",
		Size = UDim2.fromOffset(664, 558),
		ZIndex = 30,
		OnHover = onHover,
		OnClose = function()
			onClick()
			StateController:CloseModals()
		end,
	})

	-- Explanation box
	local explainBox = Instance.new("Frame")
	explainBox.Name = "ExplainBox"
	explainBox.Size = UDim2.new(1, 0, 0, 50)
	explainBox.BackgroundColor3 = UITheme.Colors.NavyCard
	explainBox.BorderSizePixel = 0
	explainBox.ZIndex = 32
	explainBox.Parent = panel.Body
	UITheme.AddCorner(explainBox, 12)
	UITheme.AddStroke(explainBox, UITheme.Colors.GreenMain, 2.2, Enum.ApplyStrokeMode.Border)

	local explainTxt = UITheme.CreateChunkyLabel(
		explainBox,
		"Explain",
		"Upgrade one tier in the same biome if available. Top tiers and Blizzard specials keep their species. Lucky Hunts skip dice.",
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		1.8
	)
	explainTxt.Size = UDim2.fromScale(0.96, 0.88)
	explainTxt.Position = UDim2.fromScale(0.5, 0.5)
	explainTxt.AnchorPoint = Vector2.new(0.5, 0.5)
	explainTxt.TextWrapped = true
	explainTxt.ZIndex = 33

	-- "Your dice now" live strip from PlayerData
	local diceBar = Instance.new("Frame")
	diceBar.Name = "YourDiceBar"
	diceBar.Size = UDim2.new(1, 0, 0, 38)
	diceBar.Position = UDim2.fromOffset(0, 56)
	diceBar.BackgroundColor3 = Color3.fromRGB(26, 36, 68)
	diceBar.BorderSizePixel = 0
	diceBar.ZIndex = 32
	diceBar.Parent = panel.Body
	UITheme.AddCorner(diceBar, 11)
	UITheme.AddStroke(diceBar, UITheme.Colors.GoldLight, 2, Enum.ApplyStrokeMode.Border)

	local diceIcons = Instance.new("Frame")
	diceIcons.Name = "DiceIcons"
	diceIcons.Size = UDim2.fromOffset(172, 30)
	diceIcons.Position = UDim2.new(0, 8, 0.5, 0)
	diceIcons.AnchorPoint = Vector2.new(0, 0.5)
	diceIcons.BackgroundTransparency = 1
	diceIcons.ZIndex = 33
	diceIcons.Parent = diceBar
	luckyYourDiceIcons = diceIcons

	local diLayout = Instance.new("UIListLayout")
	diLayout.FillDirection = Enum.FillDirection.Horizontal
	diLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	diLayout.Padding = UDim.new(0, 3)
	diLayout.SortOrder = Enum.SortOrder.LayoutOrder
	diLayout.Parent = diceIcons

	local ydLbl = UITheme.CreateChunkyLabel(
		diceBar,
		"YourDiceLbl",
		"YOUR DICE NOW: 2x Normal",
		UITheme.Colors.GoldLight,
		UITheme.Colors.NearBlack,
		2
	)
	ydLbl.Size = UDim2.new(1, -190, 0.8, 0)
	ydLbl.Position = UDim2.new(0, 184, 0.5, 0)
	ydLbl.AnchorPoint = Vector2.new(0, 0.5)
	ydLbl.TextXAlignment = Enum.TextXAlignment.Left
	ydLbl.ZIndex = 33
	luckyYourDiceLbl = ydLbl

	-- Scrollable 3-column Odds Table
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "OddsScroll"
	scroll.Size = UDim2.new(1, 0, 1, -168)
	scroll.Position = UDim2.fromOffset(0, 100)
	scroll.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
	scroll.BackgroundTransparency = 0.2
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 7
	scroll.ScrollBarImageColor3 = UITheme.Colors.GreenLight
	scroll.ZIndex = 32
	scroll.Parent = panel.Body
	UITheme.AddCorner(scroll, 12)
	luckyOddsScroll = scroll

	local sPad = Instance.new("UIPadding")
	sPad.PaddingTop = UDim.new(0, 6)
	sPad.PaddingBottom = UDim.new(0, 10)
	sPad.PaddingLeft = UDim.new(0, 6)
	sPad.PaddingRight = UDim.new(0, 6)
	sPad.Parent = scroll

	local sLayout = Instance.new("UIListLayout")
	sLayout.Padding = UDim.new(0, 4)
	sLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sLayout.Parent = scroll

	-- Glossy Green GOT IT! button at bottom (clean margin below scroll box)
	local gotItBtn = UITheme.CreateGlossyButton(panel.Body, {
		Name = "GotItBtn",
		Text = "GOT IT!",
		Size = UDim2.fromOffset(220, 46),
		Position = UDim2.new(0.5, 0, 1, -6),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GreenLight,
		BottomColor = UITheme.Colors.GreenDark,
		CornerRadius = 14,
		OnHover = onHover,
		OnClick = function()
			onClick()
			StateController:CloseModals()
		end,
	})
	gotItBtn.ZIndex = 34

	local buy, label = UITheme.CreateGlossyButton(panel.Body, {
		Name = "BuyLuckyHunt",
		Text = "+1 HUNT",
		Size = UDim2.fromOffset(236, 46),
		Position = UDim2.new(0.5, 118, 1, -6),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.PurpleLight,
		BottomColor = UITheme.Colors.PurpleDark,
		CornerRadius = 14,
		OnClick = function()
			local data = StateController:GetData()
			if
				data
				and displayedProduct > 0
				and ShopConfig.NextLucky(data.LuckyHunts.Purchases).Id == displayedProduct
			then
				market:PromptProductPurchase(localPlayer, displayedProduct)
			end
		end,
	})
	buy.ZIndex = 34
	buy.Visible = false
	buy:GetPropertyChangedSignal("Visible"):Connect(function()
		gotItBtn.Position = UDim2.new(0.5, if buy.Visible then -124 else 0, 1, -6)
	end)
	gotItBtn.Position = UDim2.new(0.5, 0, 1, -6)
	luckyBuy, luckyPrice = buy, label

	return panel.Root
end

local function refreshDataUI(data: StateController.PlayerData, mults: StateController.PlayerMultipliers)
	local bzGems = data.Currencies.BlizzardGems or 0
	if blizzardGemsValueLbl then
		blizzardGemsValueLbl.Text = NumberFormat.Abbreviate(bzGems)
	end
	if gemsValueLbl then
		gemsValueLbl.Text = NumberFormat.Abbreviate(data.Currencies.Gems or 0)
	end
	if rangeValueLbl then
		rangeValueLbl.Text = NumberFormat.Range(data.Range)
	end
	if rangeMultLbl then
		rangeMultLbl.Text = string.format("(x%.2f)", mults.Range)
	end
	if cashValueLbl then
		cashValueLbl.Text = NumberFormat.Cash(data.Currencies.Cash)
	end
	if cashMultLbl then
		cashMultLbl.Text = string.format("(x%.2f)", mults.Cash)
	end
	updateLuckyOffer(data)
	if luckyCountLbl then
		luckyCountLbl.Text = `x{NumberFormat.Abbreviate(data.LuckyHunts.Charges)}`
	end
	if luckyDetailsModal and luckyDetailsModal.Visible then
		populateLuckyDetailsContent(data)
	end
end

local function refreshTimersUI(timers: StateController.EventTimersState)
	if blizzardLbl then
		blizzardLbl.Text = if timers.BlizzardActive
			then `BLIZZARD: LIVE {NumberFormat.TimerMMSS(timers.BlizzardLeft)}`
			else `BLIZZARD IN {NumberFormat.TimerMMSS(timers.BlizzardLeft)}`
	end
	if blizzardBiomeListFrame then
		local statusList = timers.BlizzardBiomeStatus
		if timers.BlizzardActive and typeof(statusList) == "table" and #statusList > 0 then
			blizzardBiomeListFrame.Visible = true
			for _, child in blizzardBiomeListFrame:GetChildren() do
				if child:IsA("TextLabel") then
					child:Destroy()
				end
			end
			for i, entry in statusList do
				local b = BiomesConfig.Get(entry.BiomeId)
				local icon = if b then b.IconText else "❄"
				local bName = if b then b.Name else entry.BiomeId
				local rowLbl = UITheme.CreateChunkyLabel(
					blizzardBiomeListFrame,
					`BiomeRow_{i}`,
					`{icon} {bName} {entry.Alive}/{entry.Max}`,
					if entry.Alive > 0 then Color3.fromRGB(220, 248, 255) else Color3.fromRGB(140, 165, 190),
					UITheme.Colors.NearBlack,
					2
				)
				rowLbl.LayoutOrder = i
				rowLbl.Size = UDim2.new(1, -12, 0, 20)
				rowLbl.TextXAlignment = Enum.TextXAlignment.Left
			end
		else
			blizzardBiomeListFrame.Visible = false
		end
	end
end

function HUDController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "FrostbladeHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10
	gui.Parent = playerGui
	maid:GiveTask(gui)

	local responsive = UITheme.AttachResponsiveScale(gui, Vector2.new(1056, 740))

	local root = Instance.new("Frame")
	root.Name = "HUDRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	rootFrame = root

	-- =========================================================================
	-- LEFT SIDE: LARGE ICON BUTTONS WITH LABELS (SHOP, WEAPON SHOP TP, INDEX, SETTINGS)
	-- =========================================================================
	local leftStack = Instance.new("Frame")
	leftStack.Name = "LeftButtons"
	leftStack.Size = UDim2.fromOffset(174, 266)
	leftStack.Position = UDim2.new(0, 18, 0.5, 0)
	leftStack.AnchorPoint = Vector2.new(0, 0.5)
	leftStack.BackgroundTransparency = 1
	leftStack.Parent = root

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 10)
	leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Parent = leftStack

	-- Quick screen fade overlay for Home teleport transition
	local fadeOverlay = Instance.new("Frame")
	fadeOverlay.Name = "HomeTransitionFade"
	fadeOverlay.Size = UDim2.fromScale(1, 1)
	fadeOverlay.BackgroundColor3 = Color3.fromRGB(12, 18, 36)
	fadeOverlay.BackgroundTransparency = 1
	fadeOverlay.BorderSizePixel = 0
	fadeOverlay.Visible = false
	fadeOverlay.ZIndex = 50
	fadeOverlay.Parent = gui
	homeFadeOverlay = fadeOverlay

	local function isInHuntOrCutscene(): boolean
		local hs = localPlayer:GetAttribute("HuntState")
		return hs ~= nil and hs ~= "Idle"
	end

	local function updateHomeButtonState()
		local btn = homeBtnRef
		if not btn then
			return
		end
		local hunting = isInHuntOrCutscene()
		local rem = math.max(0, homeCooldownUntil - os.clock())
		if hunting then
			btn.BackgroundTransparency = 0.25
			if homeCooldownOverlay then
				homeCooldownOverlay.Visible = true
			end
			if homeCooldownLbl then
				homeCooldownLbl.Text = "HUNT"
				homeCooldownLbl.TextColor3 = UITheme.Colors.RedLight
			end
		elseif rem > 0.05 then
			btn.BackgroundTransparency = 0.12
			if homeCooldownOverlay then
				homeCooldownOverlay.Visible = true
			end
			if homeCooldownLbl then
				homeCooldownLbl.Text = `{math.ceil(rem)}s`
				homeCooldownLbl.TextColor3 = UITheme.Colors.GoldLight
			end
		else
			btn.BackgroundTransparency = 0
			if homeCooldownOverlay then
				homeCooldownOverlay.Visible = false
			end
		end
	end

	local function requestTeleportHome()
		if homeTeleportBusy then
			return
		end
		if isInHuntOrCutscene() then
			AudioController:Play2D("ErrorBuzz")
			showToast("Exit hunt first", UITheme.Colors.RedLight)
			if homeTooltip then
				homeTooltip.Visible = true
				task.delay(1.8, function()
					if homeTooltip and not isInHuntOrCutscene() then
						homeTooltip.Visible = false
					end
				end)
			end
			return
		end
		local rem = homeCooldownUntil - os.clock()
		if rem > 0.05 then
			AudioController:Play2D("ErrorBuzz")
			showToast(`Home ready in {string.format("%.1f", rem)}s`, UITheme.Colors.GoldLight)
			return
		end

		homeTeleportBusy = true

		-- Edge case: if currently training, stop training cleanly first
		local trainMod = script.Parent and script.Parent:FindFirstChild("TrainingController")
		if trainMod and trainMod:IsA("ModuleScript") then
			local TrainingController = require(trainMod) :: any
			if type(TrainingController.IsTraining) == "function" and TrainingController:IsTraining() then
				if type(TrainingController.StopTraining) == "function" then
					TrainingController:StopTraining()
				end
			end
		end

		StateController:CloseModals()

		-- Quick fade-out before server teleport
		if homeFadeOverlay then
			homeFadeOverlay.Visible = true
			homeFadeOverlay.BackgroundTransparency = 1
			TweenService
				:Create(homeFadeOverlay, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					BackgroundTransparency = 0.35,
				})
				:Play()
		end
		task.wait(0.1)

		local okInvoke, res = pcall(function()
			return RemotesRegistry.Get().Functions.TeleportHome:InvokeServer()
		end)

		if okInvoke and typeof(res) == "table" and res.Ok then
			local cd = if typeof(res.CooldownLeft) == "number"
				then res.CooldownLeft
				else BalanceConfig.Navigation.HOME_COOLDOWN
			homeCooldownUntil = os.clock() + cd

			-- Restore default camera & character states cleanly
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				hrp.Anchored = false
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
			if hum then
				hum.PlatformStand = false
				hum.Sit = false
				hum.AutoRotate = true
			end
			local cam = Workspace.CurrentCamera
			if cam then
				cam.CameraType = Enum.CameraType.Custom
				cam.FieldOfView = 70
				if hum then
					cam.CameraSubject = hum
				end
			end

			AudioController:Play2D("WindWhoosh", 1.2, 0.6)
			if typeof(res.OriginPos) == "Vector3" then
				spawnHomeWhooshVFX(res.OriginPos)
			end
			if typeof(res.DestPos) == "Vector3" then
				spawnHomeWhooshVFX(res.DestPos)
			end
		else
			AudioController:Play2D("ErrorBuzz")
			local msg = if typeof(res) == "table" and typeof(res.Message) == "string"
				then res.Message
				else "Could not teleport home."
			if typeof(res) == "table" and typeof(res.CooldownLeft) == "number" and res.CooldownLeft > 0 then
				homeCooldownUntil = os.clock() + res.CooldownLeft
			end
			showToast(msg, UITheme.Colors.RedLight)
		end

		if homeFadeOverlay then
			local fadeBack = TweenService:Create(
				homeFadeOverlay,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ BackgroundTransparency = 1 }
			)
			fadeBack:Play()
			fadeBack.Completed:Once(function()
				if homeFadeOverlay then
					homeFadeOverlay.Visible = false
				end
			end)
		end

		updateHomeButtonState()
		homeTeleportBusy = false
	end
	requestTeleportHomeFn = requestTeleportHome

	local shortcuts = Instance.new("Frame")
	shortcuts.Name = "Shortcuts"
	shortcuts.BackgroundTransparency = 1
	shortcuts.Size = UDim2.fromOffset(174, 174)
	shortcuts.LayoutOrder = 1
	shortcuts.Parent = leftStack
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(82, 82)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.FillDirectionMaxCells = 2
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = shortcuts

	local topRight = Instance.new("Frame")
	local homeIconKey = resolveIconKey("home", nil)
	local homeBtn = createLeftIconButton(
		topRight,
		4,
		"HomeBtn",
		"HOME",
		homeIconKey,
		"",
		Color3.fromRGB(72, 222, 255),
		Color3.fromRGB(26, 132, 232),
		nil,
		function()
			onClick()
			task.spawn(requestTeleportHome)
		end
	)
	homeBtnRef = homeBtn
	local homeAsset = AssetsConfig.IconId(homeIconKey)
	if not (homeAsset and homeAsset ~= "" and homeAsset ~= "rbxassetid://0") then
		attachChunkyHouseIcon(homeBtn)
	end

	-- Hotkey [H] badge in top-left corner of HOME button
	local hBadge = Instance.new("Frame")
	hBadge.Name = "HotkeyBadge"
	hBadge.Size = UDim2.fromOffset(20, 20)
	hBadge.Position = UDim2.fromOffset(5, 5)
	hBadge.BackgroundColor3 = UITheme.Colors.NavyDeep
	hBadge.BorderSizePixel = 0
	hBadge.ZIndex = 7
	hBadge.Parent = homeBtn
	UITheme.AddCorner(hBadge, 6)
	UITheme.AddStroke(hBadge, UITheme.Colors.NearBlack, 2, Enum.ApplyStrokeMode.Border)
	local hLbl = UITheme.CreateChunkyLabel(hBadge, "Key", "H", UITheme.Colors.White, UITheme.Colors.NearBlack, 1.8)
	hLbl.Size = UDim2.fromScale(1, 0.9)
	hLbl.Position = UDim2.fromScale(0.5, 0.5)
	hLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	hLbl.ZIndex = 8

	-- Cooldown / Disabled overlay
	local cdOverlay = Instance.new("Frame")
	cdOverlay.Name = "CooldownOverlay"
	cdOverlay.Size = UDim2.fromScale(1, 1)
	cdOverlay.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
	cdOverlay.BackgroundTransparency = 0.42
	cdOverlay.BorderSizePixel = 0
	cdOverlay.Visible = false
	cdOverlay.ZIndex = 9
	cdOverlay.Parent = homeBtn
	UITheme.AddCorner(cdOverlay, 16)
	homeCooldownOverlay = cdOverlay

	local cdLbl =
		UITheme.CreateChunkyLabel(cdOverlay, "CDText", "5s", UITheme.Colors.GoldLight, UITheme.Colors.NearBlack, 2.6)
	cdLbl.Size = UDim2.fromScale(0.9, 0.5)
	cdLbl.Position = UDim2.fromScale(0.5, 0.5)
	cdLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	cdLbl.ZIndex = 10
	homeCooldownLbl = cdLbl

	-- Compact non-overlapping tooltip to the right of HOME button ("Exit hunt first")
	local tooltip = Instance.new("Frame")
	tooltip.Name = "HomeTooltip"
	tooltip.Size = UDim2.fromOffset(128, 30)
	tooltip.Position = UDim2.new(0, -10, 0.5, 0)
	tooltip.AnchorPoint = Vector2.new(1, 0.5)
	tooltip.BackgroundColor3 = UITheme.Colors.NavyDeep
	tooltip.BorderSizePixel = 0
	tooltip.Visible = false
	tooltip.ZIndex = 12
	tooltip.Parent = homeBtn
	UITheme.AddCorner(tooltip, 10)
	UITheme.AddStroke(tooltip, UITheme.Colors.RedLight, 2.5, Enum.ApplyStrokeMode.Border)
	local tipLbl =
		UITheme.CreateChunkyLabel(tooltip, "Text", "Exit hunt first", UITheme.Colors.White, UITheme.Colors.NearBlack, 2)
	tipLbl.Size = UDim2.fromScale(0.92, 0.78)
	tipLbl.Position = UDim2.fromScale(0.5, 0.5)
	tipLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	tipLbl.ZIndex = 13
	homeTooltip = tooltip

	maid:Connect(homeBtn.MouseEnter, function()
		if isInHuntOrCutscene() and homeTooltip then
			homeTooltip.Visible = true
		end
	end)
	maid:Connect(homeBtn.MouseLeave, function()
		if homeTooltip then
			homeTooltip.Visible = false
		end
	end)
	maid:Connect(localPlayer:GetAttributeChangedSignal("HuntState"), function()
		updateHomeButtonState()
		if not isInHuntOrCutscene() and homeTooltip then
			homeTooltip.Visible = false
		end
	end)
	maid:Connect(RunService.Heartbeat, function()
		if homeCooldownUntil > 0 then
			updateHomeButtonState()
			if os.clock() >= homeCooldownUntil then
				homeCooldownUntil = 0
			end
		end
	end)

	local function teleportToWeaponShop()
		local now = os.clock()
		local remaining = WEAPON_SHOP_TP_COOLDOWN - (now - lastWeaponShopTeleportAt)
		if remaining > 0 then
			AudioController:Play2D("ErrorBuzz")
			showToast(`Wait {string.format("%.1f", remaining)}s before teleporting again!`, UITheme.Colors.GoldLight)
			return
		end

		local huntState = localPlayer:GetAttribute("HuntState")
		if huntState and huntState ~= "Idle" then
			AudioController:Play2D("ErrorBuzz")
			showToast("Finish your hunt before teleporting to the Weapon Shop!", UITheme.Colors.RedLight)
			return
		end

		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (char and hrp and hrp:IsA("BasePart") and hum and hum.Health > 0) then
			return
		end

		local lobby = Workspace:FindFirstChild("Lobby")
		local stalls = lobby and lobby:FindFirstChild("MarketStalls")
		local weaponStall = stalls and stalls:FindFirstChild("WeaponShopStall")
		if not (weaponStall and weaponStall:IsA("Model")) then
			AudioController:Play2D("ErrorBuzz")
			showToast("Weapon Shop not found!", UITheme.Colors.RedLight)
			return
		end

		local stallPivotPos = weaponStall:GetPivot().Position
		local stallPad = weaponStall:FindFirstChild("StallPad")
		local landPos: Vector3
		if stallPad and stallPad:IsA("BasePart") then
			landPos = stallPad.Position + Vector3.new(0, 3.2, 0)
		else
			landPos = stallPivotPos + Vector3.new(0, 3.2, -9)
		end

		local lookTarget = Vector3.new(stallPivotPos.X, landPos.Y, stallPivotPos.Z)
		local targetCF = if (lookTarget - landPos).Magnitude > 0.1
			then CFrame.lookAt(landPos, lookTarget)
			else CFrame.new(landPos)

		lastWeaponShopTeleportAt = now
		StateController:CloseModals()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(targetCF)
		AudioController:Play2D("WindWhoosh", 1.25, 0.55)
		showToast("Teleported to Weapon Shop!", UITheme.Colors.GoldLight)
	end

	createLeftIconButton(
		shortcuts,
		1,
		"ShopBtn",
		"SHOP",
		resolveIconKey("shop", "tab_gems"),
		"★",
		UITheme.Colors.NavyCard,
		UITheme.Colors.NavyDeep,
		nil,
		function()
			onClick()
			StateController:ToggleModal("RobuxShop")
		end
	)

	createLeftIconButton(
		shortcuts,
		4,
		"WeaponShopTpBtn",
		"WEAPONS",
		resolveIconKey("weapon_shop_tp", "slash"),
		"⚔",
		UITheme.Colors.GoldLight,
		Color3.fromRGB(214, 108, 18),
		nil,
		function()
			onClick()
			teleportToWeaponShop()
		end
	)

	createLeftIconButton(
		shortcuts,
		3,
		"IndexBtn",
		"INDEX",
		resolveIconKey("index", "biome_card_starter_meadow"),
		"📖",
		UITheme.Colors.NavyCard,
		UITheme.Colors.NavyDeep,
		nil,
		function()
			onClick()
			StateController:ToggleModal("Index")
		end
	)

	createLeftIconButton(
		leftStack,
		6,
		"SettingsBtn",
		"SETTINGS",
		"settings",
		"⚙",
		Color3.fromRGB(108, 219, 255),
		Color3.fromRGB(38, 78, 188),
		nil,
		function()
			onClick()
			StateController:ToggleModal("Settings")
		end
	)

	-- =========================================================================
	-- TOP-RIGHT: LUCKY HUNT RAINBOW-BORDER BANNER + DETAILS, PASS, MONSTERS, HOME
	-- =========================================================================

	topRight.Name = "TopRightButtons"
	topRight.Size = UDim2.fromOffset(188, 376)
	local function positionActions()
		local height = localPlayer:GetAttribute("LeaderboardHeight") or 118
		topRight.Position = UDim2.new(1, -UITheme.HudLayout.RightInset, 0, UITheme.HudLayout.BoardY + height + 16)
	end
	maid:Connect(localPlayer:GetAttributeChangedSignal("LeaderboardHeight"), positionActions)
	positionActions()
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.BackgroundTransparency = 1
	topRight.Parent = root

	local trLayout = Instance.new("UIListLayout")
	trLayout.FillDirection = Enum.FillDirection.Vertical
	trLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	trLayout.Padding = UDim.new(0, 18)
	trLayout.SortOrder = Enum.SortOrder.LayoutOrder
	trLayout.Parent = topRight

	-- Rainbow-bordered Lucky Hunt banner with counter + DETAILS
	local luckyCard = Instance.new("Frame")
	luckyCard.Name = "LuckyHuntCard"
	luckyCard.LayoutOrder = 1
	luckyCard.Size = UDim2.fromOffset(184, 98)
	luckyCard.BackgroundTransparency = 1
	luckyCard.Parent = topRight

	local luckyBanner = Instance.new("TextButton")
	luckyBanner.Name = "LuckyMainBtn"
	luckyBanner.Size = UDim2.new(1, 0, 0, 60)
	luckyBanner.BackgroundColor3 = UITheme.Colors.NavyDeep
	luckyBanner.AutoButtonColor = false
	luckyBanner.BorderSizePixel = 0
	luckyBanner.Text = ""
	luckyBanner.ZIndex = 2
	luckyBanner.Parent = luckyCard
	UITheme.AddCorner(luckyBanner, 16)
	luckyBanner.BackgroundColor3 = UITheme.Colors.White
	UITheme.AddGradient(luckyBanner, Color3.fromHex("B355FF"), Color3.fromHex("5021C7"), 90)

	local rbStroke = UITheme.AddStroke(luckyBanner, Color3.new(1, 1, 1), 3.8, Enum.ApplyStrokeMode.Border)
	luckyBorderGrad = UITheme.AddRainbow(rbStroke)

	local lkIcon = Instance.new("ImageLabel")
	lkIcon.Size = UDim2.fromOffset(40, 40)
	lkIcon.Position = UDim2.new(0, 6, 0.5, 0)
	lkIcon.AnchorPoint = Vector2.new(0, 0.5)
	lkIcon.BackgroundTransparency = 1
	AssetsConfig.SetIcon(lkIcon, "lucky_hunt")
	lkIcon.ScaleType = Enum.ScaleType.Fit
	lkIcon.ZIndex = 3
	lkIcon.Parent = luckyBanner
	UITheme.AddAspectRatio(lkIcon, 1)

	local lkGloss = Instance.new("Frame")
	lkGloss.Name = "Gloss"
	lkGloss.Size = UDim2.fromScale(0.92, 0.34)
	lkGloss.Position = UDim2.fromScale(0.5, 0.06)
	lkGloss.AnchorPoint = Vector2.new(0.5, 0)
	lkGloss.BackgroundColor3 = Color3.new(1, 1, 1)
	lkGloss.BackgroundTransparency = 0.86
	lkGloss.BorderSizePixel = 0
	lkGloss.ZIndex = 2
	lkGloss.Parent = luckyBanner
	UITheme.AddCorner(lkGloss, 10)

	local lkTitle = UITheme.CreateChunkyLabel(
		luckyBanner,
		"Title",
		"LUCKY HUNT",
		UITheme.Colors.GreenLight,
		UITheme.Colors.NearBlack,
		2.4
	)
	lkTitle.Size = UDim2.new(1, -52, 0, 24)
	lkTitle.Position = UDim2.fromOffset(48, 6)
	lkTitle.TextXAlignment = Enum.TextXAlignment.Left
	lkTitle.ZIndex = 3

	local lkSub =
		UITheme.CreateChunkyLabel(luckyBanner, "Count", "x2", UITheme.Colors.GoldLight, UITheme.Colors.NearBlack, 2.2)
	lkSub.Size = UDim2.fromOffset(70, 23)
	lkSub.Position = UDim2.fromOffset(48, 31)
	lkSub.Size = UDim2.fromOffset(56, 23)
	lkSub.BackgroundColor3 = UITheme.Colors.GreenDark
	lkSub.BackgroundTransparency = 0
	lkSub.ZIndex = 3
	UITheme.AddCorner(lkSub, 10)
	UITheme.AddStroke(lkSub, UITheme.Colors.NearBlack, 2)
	luckyCountLbl = lkSub
	local priceTag = lkSub:Clone()
	priceTag.Name = "RobuxPrice"
	priceTag.Position = UDim2.fromOffset(109, 31)
	priceTag.Size = UDim2.fromOffset(66, 23)
	priceTag.BackgroundColor3 = UITheme.Colors.NavyDeep
	priceTag.TextColor3 = UITheme.Colors.White
	priceTag.Visible = false
	priceTag.Parent = luckyBanner
	outsidePrice = priceTag

	UITheme.AttachButtonFeedback(luckyBanner, onHover, 1.04, 0.95)
	luckyBanner.Activated:Connect(function()
		onClick()
		StateController:ToggleModal("LuckyDetails")
	end)

	local detailsBtn = UITheme.CreateGlossyButton(luckyCard, {
		Name = "DetailsBtn",
		Text = "DETAILS",
		Size = UDim2.new(0.84, 0, 0, 31),
		Position = UDim2.fromScale(0.5, 1),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.BlueLight,
		BottomColor = UITheme.Colors.BlueDark,
		CornerRadius = 9,
		OnClick = function()
			onClick()
			StateController:ToggleModal("LuckyDetails")
		end,
		OnHover = onHover,
	})
	detailsBtn.ZIndex = 3

	local passBtn = UITheme.CreateGlossyButton(topRight, {
		Name = "PassBtn",
		Text = "EVENT PASS",
		Size = UDim2.fromOffset(174, 62),
		TopColor = Color3.fromRGB(255, 86, 98),
		BottomColor = Color3.fromRGB(186, 22, 42),
		StrokeColor = UITheme.Colors.NearBlack,
		IconKey = "event_pass",
		OnClick = function()
			onClick()
			StateController:ToggleModal("Pass")
		end,
		OnHover = onHover,
	})
	passBtn.LayoutOrder = 2
	local alerts = require(script.Parent.Parent.Modules.PassAlerts)
	local function updateAlerts(data: StateController.PlayerData)
		local rewards, hours, days = alerts.count(data)
		alerts.show(passBtn, rewards + hours + days, true)
	end
	maid:GiveTask(StateController.DataChanged:Connect(updateAlerts))
	local initial = StateController:GetData()
	if initial then
		updateAlerts(initial)
	end
	require(script.Parent.Parent.Modules.UpgradeNotice).mount(root, maid, teleportToWeaponShop, responsive)

	local monstersBtn = UITheme.CreateGlossyButton(topRight, {
		Name = "MonstersBtn",
		Text = "",
		Size = UDim2.fromOffset(80, 80),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		StrokeColor = UITheme.Colors.NearBlack,
		OnClick = function()
			onClick()
			StateController:ToggleModal("Monsters")
		end,
		OnHover = onHover,
	})
	monstersBtn.LayoutOrder = 3
	UITheme.DrawPaw(monstersBtn)

	-- =========================================================================
	-- BOTTOM-LEFT CURRENCIES — NO FRAMES! Icon + big outlined colored numbers
	-- =========================================================================
	local currencyStack = Instance.new("Frame")
	currencyStack.Name = "Currencies"
	currencyStack.Size = UDim2.fromOffset(300, 142)
	currencyStack.Position = UDim2.new(0, 18, 1, -16)
	currencyStack.AnchorPoint = Vector2.new(0, 1)
	currencyStack.BackgroundTransparency = 1
	currencyStack.Parent = root

	local curLayout = Instance.new("UIListLayout")
	curLayout.Padding = UDim.new(0, 4)
	curLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	curLayout.SortOrder = Enum.SortOrder.LayoutOrder
	curLayout.Parent = currencyStack

	local gemsRow = Instance.new("Frame")
	gemsRow.Name = "GemsRow"
	gemsRow.LayoutOrder = 2
	gemsRow.Size = UDim2.fromOffset(320, 42)
	gemsRow.BackgroundTransparency = 1
	gemsRow.Parent = currencyStack
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 16)
	layout.Parent = gemsRow

	blizzardGemsValueLbl = createFramelessCurrencyRow(
		gemsRow,
		1,
		"BlizzardGemsRow",
		"frost_gem",
		"❄",
		Color3.fromRGB(185, 244, 255),
		nil
	)
	gemsValueLbl =
		createFramelessCurrencyRow(gemsRow, 2, "RegularGemsRow", "tab_gems", "♦", Color3.fromRGB(65, 228, 255), nil)
	rangeValueLbl, rangeMultLbl = createFramelessCurrencyRow(
		currencyStack,
		3,
		"RangeRow",
		"range_power",
		"⚔",
		Color3.fromRGB(255, 118, 56),
		UITheme.Colors.GoldLight
	)
	cashValueLbl, cashMultLbl = createFramelessCurrencyRow(
		currencyStack,
		4,
		"CashRow",
		"cash",
		"$",
		Color3.fromRGB(74, 242, 112),
		Color3.fromRGB(168, 255, 134)
	)

	-- =========================================================================
	-- BOTTOM-RIGHT EVENT TIMERS + WEATHER ICON WITH TIMER
	-- =========================================================================
	local eventStack = Instance.new("Frame")
	eventStack.Name = "EventTimers"
	eventStack.Size = UDim2.fromOffset(242, 134)
	eventStack.Position = UDim2.new(1, -16, 1, -16)
	eventStack.AnchorPoint = Vector2.new(1, 1)
	eventStack.BackgroundTransparency = 1
	eventStack.Parent = root

	-- Keep the stat rows and timer out of the touch controls. Offsets inside
	-- HUDRoot use design units while the thumbstick and jump button use pixels.
	local leftScale = Instance.new("UIScale")
	leftScale.Parent = leftStack
	local function fitTouchControls()
		local touch = UITheme.GetPreferredPlatform() == "Mobile"
		local screen = root.AbsoluteSize
		local scale = responsive.Scale
		local height = screen.Y / scale
		local clearance = if math.min(screen.X, screen.Y) >= 500 then 192 else 116
		local bottom = if touch then math.min(height * 0.36, clearance / scale) else 16
		currencyStack.Position = UDim2.new(0, 18, 1, -bottom)
		eventStack.Position = UDim2.new(1, -16, 1, -bottom)
		local available = height - bottom - currencyStack.Size.Y.Offset - 16
		leftScale.Scale = math.clamp((available - 10) / leftStack.Size.Y.Offset, 0.8, 1)
		local halfHeight = leftStack.Size.Y.Offset * leftScale.Scale / 2
		leftStack.Position =
			UDim2.fromOffset(18, math.max(halfHeight + 10, math.min(height * 0.5, available - halfHeight)))
	end
	maid:Connect(root:GetPropertyChangedSignal("AbsoluteSize"), fitTouchControls)
	maid:Connect(responsive:GetPropertyChangedSignal("Scale"), fitTouchControls)
	maid:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), fitTouchControls)
	fitTouchControls()

	local evLayout = Instance.new("UIListLayout")
	evLayout.Padding = UDim.new(0, 7)
	evLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	evLayout.SortOrder = Enum.SortOrder.LayoutOrder
	evLayout.Parent = eventStack

	blizzardLbl = createEventTimerBadge(
		eventStack,
		3,
		"TimerBlizzard",
		resolveIconKey("blizzard", "trail_snow_peak"),
		Color3.fromRGB(96, 208, 255),
		Color3.fromRGB(26, 114, 214)
	)

	local bzList = Instance.new("Frame")
	bzList.Name = "BlizzardBiomeList"
	bzList.LayoutOrder = 4
	bzList.Size = UDim2.fromScale(1, 0)
	bzList.AutomaticSize = Enum.AutomaticSize.Y
	bzList.BackgroundColor3 = UITheme.Colors.NavyDeep
	bzList.BackgroundTransparency = 0.14
	bzList.Visible = false
	bzList.Parent = eventStack
	UITheme.AddCorner(bzList, 10)
	UITheme.AddStroke(bzList, Color3.fromRGB(96, 208, 255), 2, Enum.ApplyStrokeMode.Border)
	local bzPad = Instance.new("UIPadding")
	bzPad.Parent = bzList
	bzPad.PaddingTop = UDim.new(0, 5)
	bzPad.PaddingBottom = UDim.new(0, 5)
	bzPad.PaddingLeft = UDim.new(0, 8)
	bzPad.PaddingRight = UDim.new(0, 8)
	local bzLayout = Instance.new("UIListLayout")
	bzLayout.Parent = bzList
	bzLayout.Padding = UDim.new(0, 2)
	bzLayout.SortOrder = Enum.SortOrder.LayoutOrder
	blizzardBiomeListFrame = bzList

	-- =========================================================================
	-- TOAST STACK & MODALS
	-- =========================================================================
	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.Size = UDim2.fromScale(0.94, 0.25)
	toasts.Position = UDim2.new(0.5, 0, 0, 16)
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	toasts.BackgroundTransparency = 1
	toasts.ZIndex = 40
	toasts.Parent = gui
	toastContainer = toasts

	local toastLayout = Instance.new("UIListLayout")
	toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	toastLayout.Padding = UDim.new(0, 6)
	toastLayout.Parent = toasts
	maid:Connect(RemotesRegistry.Get().Events.RareMonsterSpawned.OnClientEvent, function(species: string, biome: string)
		RareSpawnBanner.Show(toasts, responsive, species, biome)
	end)
	local function announce(headline: string, detail: string, icon: string)
		local banner = Instance.new("Frame")
		banner.Name = "LuckyCatch"
		banner.Size = UDim2.fromOffset(530, 84)
		banner.BackgroundColor3 = UITheme.Colors.White
		banner.Parent = toasts
		UITheme.AddCorner(banner, 18)
		UITheme.AddGradient(banner, Color3.fromRGB(72, 241, 113), Color3.fromRGB(0, 114, 80))
		local border = UITheme.AddRainbow(UITheme.AddStroke(banner, UITheme.Colors.White, 4))
		UITheme.PlaceIcon(banner, icon, 68, 44, 42)
		UITheme.Caption(banner, "Catch", string.upper(headline), 84, 10, 430, 32)
		UITheme.Caption(banner, "Odds", detail, 85, 45, 425, 28, UITheme.Colors.GoldLight)
		UITheme.AnimateModalOpen(banner)
		TweenService:Create(border, TweenInfo.new(3.5, Enum.EasingStyle.Linear), { Rotation = 360 }):Play()
		task.delay(3.5, function()
			if banner.Parent then
				UITheme.AnimateModalClose(banner, function()
					banner:Destroy()
				end)
			end
		end)
	end
	maid:GiveTask(StateController.Announcement:Connect(announce))
	maid:GiveTask(StateController.CatchReceived:Connect(function(result)
		local mutation = SizesConfig.GetMutation(result.MutationId).DisplayName
		local prefix = if mutation == "" then "" else mutation .. " "
		announce(`YOU CAUGHT {prefix}{result.SizeId} {result.SpeciesName}`, result.OddsDisplay, "lucky_hunt")
	end))

	luckyDetailsModal = buildLuckyDetailsModal(gui)
	local rewardButton = createLeftIconButton(
		shortcuts,
		2,
		"RewardsBtn",
		"REWARDS",
		"deal",
		"",
		Color3.fromRGB(255, 222, 68),
		Color3.fromRGB(247, 125, 22),
		nil,
		function()
			onClick()
			StateController:ToggleModal("Rewards")
		end
	)
	local mountRewards = require(script.Parent:WaitForChild("RewardPanel"))
	mountRewards(gui, rewardButton, maid, showToast)

	-- =========================================================================
	-- WELCOME BACK! (Balanced Offline Earnings Modal w/ Server-Validated CLAIM)
	-- =========================================================================
	local wbOverlay = Instance.new("Frame")
	wbOverlay.Name = "WelcomeBackModal"
	wbOverlay.Size = UDim2.fromScale(1, 1)
	wbOverlay.BackgroundColor3 = Color3.fromRGB(8, 12, 24)
	wbOverlay.BackgroundTransparency = 0.45
	wbOverlay.BorderSizePixel = 0
	wbOverlay.Visible = false
	wbOverlay.ZIndex = 45
	wbOverlay.Parent = gui

	local wbPanel = Instance.new("Frame")
	wbPanel.Name = "Panel"
	wbPanel.Size = UDim2.fromOffset(440, 310)
	wbPanel.Position = UDim2.fromScale(0.5, 0.5)
	wbPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	wbPanel.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
	wbPanel.BorderSizePixel = 0
	wbPanel.ZIndex = 46
	wbPanel.Parent = wbOverlay
	UITheme.AddCorner(wbPanel, 16)
	UITheme.AddStroke(wbPanel, UITheme.Colors.GoldLight, 4, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(wbPanel, 8)

	local wbTitle = UITheme.CreateChunkyLabel(
		wbPanel,
		"Title",
		"WELCOME BACK!",
		UITheme.Colors.GoldLight,
		UITheme.Colors.NearBlack,
		3.2
	)
	wbTitle.Size = UDim2.new(0.92, 0, 0, 44)
	wbTitle.Position = UDim2.new(0.5, 0, 0, 18)
	wbTitle.AnchorPoint = Vector2.new(0.5, 0)
	wbTitle.ZIndex = 47

	local wbTimeLbl = UITheme.CreateChunkyLabel(
		wbPanel,
		"TimeAway",
		"Time Away: 00:00:00",
		Color3.fromRGB(190, 214, 246),
		UITheme.Colors.NearBlack,
		2.2
	)
	wbTimeLbl.Size = UDim2.new(0.90, 0, 0, 28)
	wbTimeLbl.Position = UDim2.new(0.5, 0, 0, 72)
	wbTimeLbl.AnchorPoint = Vector2.new(0.5, 0)
	wbTimeLbl.ZIndex = 47

	local wbAmountBox = Instance.new("Frame")
	wbAmountBox.Name = "AmountBox"
	wbAmountBox.Size = UDim2.new(0.86, 0, 0, 92)
	wbAmountBox.Position = UDim2.new(0.5, 0, 0, 110)
	wbAmountBox.AnchorPoint = Vector2.new(0.5, 0)
	wbAmountBox.BackgroundColor3 = Color3.fromRGB(12, 16, 34)
	wbAmountBox.BorderSizePixel = 0
	wbAmountBox.ZIndex = 47
	wbAmountBox.Parent = wbPanel
	UITheme.AddCorner(wbAmountBox, 14)
	UITheme.AddStroke(wbAmountBox, Color3.fromRGB(74, 222, 128), 2.5, Enum.ApplyStrokeMode.Border)

	local wbEarnedLbl = UITheme.CreateChunkyLabel(
		wbAmountBox,
		"Earned",
		"+$0",
		Color3.fromRGB(98, 255, 142),
		UITheme.Colors.NearBlack,
		3.2
	)
	wbEarnedLbl.Size = UDim2.fromScale(0.92, 0.56)
	wbEarnedLbl.Position = UDim2.fromScale(0.5, 0.08)
	wbEarnedLbl.AnchorPoint = Vector2.new(0.5, 0)
	wbEarnedLbl.ZIndex = 48

	local wbRateLbl = UITheme.CreateChunkyLabel(
		wbAmountBox,
		"Rate",
		"Your monsters earned while you were away!",
		Color3.fromRGB(174, 194, 224),
		UITheme.Colors.NearBlack,
		1.8
	)
	wbRateLbl.Size = UDim2.fromScale(0.92, 0.28)
	wbRateLbl.Position = UDim2.fromScale(0.5, 0.66)
	wbRateLbl.AnchorPoint = Vector2.new(0.5, 0)
	wbRateLbl.ZIndex = 48

	local claimInFlight = false
	local claimBtn: TextButton
	local claimBtnLbl: TextLabel
	local function claim(double: boolean)
		if claimInFlight then
			return
		end
		claimInFlight = true
		claimBtnLbl.Text = "CLAIMING..."
		AudioController:Play2D("UIClick")
		task.spawn(function()
			local ok, res = pcall(function()
				return RemotesRegistry.Get().Functions.ClaimOfflineEarnings:InvokeServer(double)
			end)
			if not wbPanel.Parent then
				return
			end
			claimInFlight = false
			claimBtnLbl.Text = "CLAIM"
			if not ok then
				AudioController:Play2D("ErrorBuzz")
				return
			end
			wbOverlay.Visible = false
			if not res or not res.Ok then
				return
			end
			AudioController:Play2D("CashRegister")
			showToast(`Claimed +{NumberFormat.Cash(res.Claimed)} offline earnings!`, UITheme.Colors.GoldLight)
			if double then
				if
					not res.Prompt
					or not pcall(function()
						market:PromptProductPurchase(localPlayer, ShopConfig.OfflineDouble.Id)
					end)
				then
					showToast("2X unavailable. Base cash claimed!", UITheme.Colors.GoldLight)
				end
			end
		end)
	end
	claimBtn, claimBtnLbl = UITheme.CreateGlossyButton(wbPanel, {
		Name = "ClaimOfflineBtn",
		Text = "CLAIM",
		Size = UDim2.fromOffset(220, 56),
		Position = UDim2.new(0.5, 0, 1, -24),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GreenLight,
		BottomColor = UITheme.Colors.GreenDark,
		StrokeColor = UITheme.Colors.GoldLight,
		CornerRadius = 15,
		ZIndex = 48,
		OnClick = function()
			claim(false)
		end,
	})
	local doubleBtn, doubleLabel = UITheme.CreateGlossyButton(wbPanel, {
		Name = "DoubleOfflineBtn",
		Text = "2X",
		IconKey = "badge_x2_money",
		Size = UDim2.fromOffset(190, 56),
		Position = UDim2.new(0.735, 0, 1, -24),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 15,
		ZIndex = 48,
		OnClick = function()
			claim(true)
		end,
	})
	doubleBtn.Visible = false
	task.spawn(function()
		local ok, info = pcall(function()
			return market:GetProductInfoAsync(ShopConfig.OfflineDouble.Id, Enum.InfoType.Product)
		end)
		if ok and info.IsForSale and info.PriceInRobux and doubleBtn.Parent then
			doubleLabel.Text = `2X  \u{E002} {info.PriceInRobux}`
			claimBtn.Size = UDim2.fromOffset(190, 56)
			claimBtn.Position = UDim2.new(0.265, 0, 1, -24)
			doubleBtn.Visible = true
		end
	end)
	claimBtn.ZIndex = 48

	maid:GiveTask(
		StateController.OfflineEarningsReceived:Connect(
			function(earned: number, secs: number, wasClamped: boolean?, maxHours: number?, ratePerSec: number?)
				if earned <= 0 then
					return
				end
				local clampSuffix = if wasClamped then ` (Capped at {maxHours or 4}h)` else ""
				wbTimeLbl.Text = `Time Away: {NumberFormat.TimerHHMMSS(secs)}{clampSuffix}`
				wbEarnedLbl.Text = `+{NumberFormat.Cash(earned)}`
				wbRateLbl.Text = if ratePerSec and ratePerSec > 0
					then `Offline Rate: {NumberFormat.Cash(ratePerSec)}/s (35% of plot $/s)`
					else "Your monsters earned while you were away!"
				wbOverlay.Visible = true
				UITheme.AnimateModalOpen(wbPanel)
				AudioController:Play2D("CashRegister", 1.1)
			end
		)
	)
end

function HUDController:Start()
	maid:GiveTask(StateController.DataChanged:Connect(refreshDataUI))
	maid:GiveTask(StateController.TimersChanged:Connect(refreshTimersUI))
	maid:GiveTask(StateController.ToastReceived:Connect(showToast))

	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		if luckyDetailsModal then
			local open = (modalName == "LuckyDetails")
			if open then
				luckyDetailsModal.Visible = true
				UITheme.AnimateModalOpen(luckyDetailsModal)
				populateLuckyDetailsContent(StateController:GetData())
			elseif luckyDetailsModal.Visible then
				UITheme.AnimateModalClose(luckyDetailsModal)
			end
		end
	end))

	maid:GiveTask(StateController.HUDVisibilityChanged:Connect(function(visible: boolean)
		if rootFrame then
			rootFrame.Visible = visible
		end
	end))

	-- Animate rainbow border shimmer on Lucky Hunt top-right banner
	maid:Connect(RunService.RenderStepped, function(dt: number)
		if luckyBorderGrad and rootFrame and rootFrame.Visible then
			luckyBorderGrad.Rotation = (luckyBorderGrad.Rotation + dt * 95) % 360
		end
	end)

	maid:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			StateController:CloseModals()
			return
		end
		if input.KeyCode == Enum.KeyCode.H then
			if requestTeleportHomeFn then
				task.spawn(requestTeleportHomeFn)
			end
			return
		end
	end)

	local existingData = StateController:GetData()
	if existingData then
		refreshDataUI(existingData, StateController:GetMultipliers())
	end
	refreshTimersUI(StateController:GetTimers())
end

return HUDController
