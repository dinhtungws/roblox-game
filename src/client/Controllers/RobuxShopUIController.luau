--!strict

local TweenService = game:GetService("TweenService")
-- RobuxShopUIController (UI Parity Redesign):
--   - Purple striped+stud header panel (dark navy body, thick near-black outline, red X)
--   - GIFT! toggle button in header (select another online player in server to gift a Robux item)
--   - Section-title pills with flanking lines:
--       2. GAMEPASSES (2x Money, 2x Range, Luck, VIP Pass)
--       3. DICE (Rainbow / Void / Glitch + ODDS popup showing faces 1..6 & multipliers)
--       4. CODES (TextBox + glossy green REDEEM calling server RedeemCode RemoteFunction)
--   - Strictly Robux items & Codes (zero weapon buying here; weapons live at the physical Weapon Shop stall!)

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local DiceConfig = require(Config:WaitForChild("Dice"))
local Art = require(script.Parent.Parent.Modules.WinterArt)
local Factory = require(Shared.Voxels.MonsterFactory)
local Eggs = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelEggs"))
local Quests = require(Config:WaitForChild("Quests"))
local EventsConfig = require(Config:WaitForChild("Events"))
local RobuxShopConfig = require(Config:WaitForChild("RobuxShop"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

local RobuxShopUIController = {
	Name = "RobuxShopUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local modalRoot: Frame? = nil
local mainScroll: ScrollingFrame? = nil
local giftStatusBar: Frame? = nil
local giftStatusLbl: TextLabel? = nil
local giftPickerOverlay: Frame? = nil
local giftPickerList: ScrollingFrame? = nil
local diceOddsOverlay: Frame? = nil
local codeInputBox: TextBox? = nil

local giftTargetUserId: number? = nil
local activeShopTab: "All" | "Boosts" | "Passes" | "Eggs" | "Dice" | "Codes" = "All"
local shopTabBtns: { [string]: TextButton } = {}
local rebuildShopSections: (data: StateController.PlayerData?) -> ()

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local filtersExpanded = false
local function updateScrollLayoutOffset()
	local scroll = mainScroll
	if not scroll then
		return
	end
	local topOffset = if filtersExpanded then 42 else 0
	if giftStatusBar then
		giftStatusBar.Position = UDim2.fromOffset(0, topOffset)
	end
	if giftStatusBar and giftStatusBar.Visible then
		topOffset += 38
	end
	scroll.Position = UDim2.fromOffset(0, topOffset)
	scroll.Size = UDim2.new(1, 0, 1, -topOffset)
end

local function updateShopTabVisuals()
	for key, btn in pairs(shopTabBtns) do
		local active = (key == activeShopTab)
		local st = btn:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = if active then UITheme.Colors.GoldLight else UITheme.Colors.NearBlack
			st.Thickness = if active then 3.2 else 2.2
		end
		btn.BackgroundTransparency = if active then 0 else 0.25
	end
end

local function clearGiftMode()
	giftTargetUserId = nil
	if giftStatusBar then
		giftStatusBar.Visible = false
	end
	if giftPickerOverlay then
		giftPickerOverlay.Visible = false
	end
	updateScrollLayoutOffset()
end

local function openGiftPicker()
	local overlay = giftPickerOverlay
	local listFrame = giftPickerList
	if not (overlay and listFrame) then
		return
	end
	for _, c in listFrame:GetChildren() do
		if c:IsA("TextButton") or c:IsA("TextLabel") then
			c:Destroy()
		end
	end

	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= localPlayer then
			table.insert(others, p)
		end
	end

	if #others == 0 then
		local empty = UITheme.CreateChunkyLabel(
			listFrame,
			"Empty",
			"No other players in this server right now to gift!",
			UITheme.Colors.TextMuted,
			UITheme.Colors.NearBlack,
			2.2
		)
		empty.Size = UDim2.new(1, -12, 0, 52)
		empty.TextWrapped = true
	else
		for idx, plr in others do
			local row = Instance.new("TextButton")
			row.Name = `GiftPlr_{plr.UserId}`
			row.LayoutOrder = idx
			row.Size = UDim2.new(1, -10, 0, 48)
			row.BackgroundColor3 = UITheme.Colors.NavyCard
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.Text = ""
			row.Parent = listFrame
			UITheme.AddCorner(row, 12)
			UITheme.AddStroke(row, UITheme.Colors.PurpleLight, 2, Enum.ApplyStrokeMode.Border)

			local av = Instance.new("ImageLabel")
			av.Size = UDim2.fromOffset(36, 36)
			av.Position = UDim2.new(0, 8, 0.5, 0)
			av.AnchorPoint = Vector2.new(0, 0.5)
			av.BackgroundColor3 = UITheme.Colors.NavyDeep
			av.Image = `rbxthumb://type=AvatarHeadShot&id={plr.UserId}&w=100&h=100`
			av.Parent = row
			UITheme.AddCorner(av, 18)

			local nm = UITheme.CreateChunkyLabel(
				row,
				"Name",
				`{plr.DisplayName} (@{plr.Name})`,
				UITheme.Colors.White,
				UITheme.Colors.NearBlack,
				2.2
			)
			nm.Size = UDim2.new(1, -60, 0.8, 0)
			nm.Position = UDim2.new(0, 52, 0.5, 0)
			nm.AnchorPoint = Vector2.new(0, 0.5)
			nm.TextXAlignment = Enum.TextXAlignment.Left

			row.Activated:Connect(function()
				onClick()
				giftTargetUserId = plr.UserId
				activeShopTab = "All"
				overlay.Visible = false
				if giftStatusBar and giftStatusLbl then
					giftStatusLbl.Text = `GIFTING TO: {string.upper(plr.DisplayName)} — CLICK ANY ITEM TO GIFT!`
					giftStatusBar.Visible = true
				end
				updateScrollLayoutOffset()
				rebuildShopSections(StateController:GetData())
			end)
		end
	end

	overlay.Visible = true
	UITheme.AnimateModalOpen(overlay)
end

local function promptPurchase(item: RobuxShopConfig.RobuxShopItem)
	-- Route through server gift handler if gifting to another player
	if giftTargetUserId ~= nil then
		local targetId = giftTargetUserId
		task.spawn(function()
			local res = RemotesRegistry.Get().Functions.RequestShopGift:InvokeServer(item.Id, targetId)
			if typeof(res) == "table" and res.Ok and res.MarketplaceId and res.MarketplaceId > 0 then
				pcall(function()
					if res.Kind == "GamePass" then
						MarketplaceService:PromptGamePassPurchase(localPlayer, res.MarketplaceId)
					else
						MarketplaceService:PromptProductPurchase(localPlayer, res.MarketplaceId)
					end
				end)
			else
				AudioController:Play2D("ErrorBuzz")
				StateController.ToastReceived:Fire(
					(typeof(res) == "table" and res.Message) or "Cannot gift right now.",
					UITheme.Colors.GoldLight
				)
			end
		end)
		return
	end

	if item.MarketplaceId <= 0 then
		AudioController:Play2D("ErrorBuzz")
		StateController.ToastReceived:Fire(
			`{item.Title} ({NumberFormat.Commas(item.PriceRobux)} R$) — set Creator Dashboard ID in Config/RobuxShop.luau!`,
			UITheme.Colors.GoldLight
		)
		return
	end

	if item.Kind == "GamePass" then
		pcall(function()
			MarketplaceService:PromptGamePassPurchase(localPlayer, item.MarketplaceId)
		end)
	else
		pcall(function()
			MarketplaceService:PromptProductPurchase(localPlayer, item.MarketplaceId)
		end)
	end
end

local function animateArt(art: ImageLabel, delayTime: number)
	art.Rotation = -16
	local intro = TweenService:Create(
		art,
		TweenInfo.new(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delayTime),
		{ Rotation = 0 }
	)
	intro:Play()
end

local function createItemCard(
	parent: Instance,
	item: RobuxShopConfig.RobuxShopItem,
	widthPx: number,
	heightPx: number,
	ownedLabel: string?,
	isPassOwned: boolean
)
	local card = Instance.new("Frame")
	card.Name = "Card_" .. item.Id
	card.Size = UDim2.fromOffset(widthPx, heightPx)
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.BorderSizePixel = 0
	card.ZIndex = 24
	card.Parent = parent
	UITheme.AddCorner(card, 16)
	local accent = item.TopColor
	local seasonal = item.DiceTier ~= nil
	if seasonal then
		accent = if item.DiceTier == "Glitch" then Color3.fromHex("FFDC38") else Color3.fromHex("FF3855")
		Art.pattern(card, 9, 8, 1)
		Art.present(card, 48, 61, 54, 25)
	end
	UITheme.AddGradient(
		card,
		accent:Lerp(Color3.new(1, 1, 1), 0.18),
		if seasonal
			then (if item.DiceTier == "Glitch" then Color3.fromHex("E76400") else Color3.fromHex("8F042D"))
			else item.BottomColor,
		65
	)
	UITheme.AddStroke(card, Color3.new(), 3, Enum.ApplyStrokeMode.Border)
	local halo = Instance.new("Frame")
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.new(if seasonal then 0.63 else 0.16, 0, 0, if seasonal then 52 else 70)
	halo.Size = UDim2.fromOffset(82, 82)
	halo.BackgroundColor3 = UITheme.Colors.White
	halo.BackgroundTransparency = 0.68
	halo.ZIndex = 25
	halo.Parent = card
	UITheme.AddCorner(halo, 41)
	UITheme.AddStroke(halo, accent, 3, Enum.ApplyStrokeMode.Border)
	for i = 1, 4 do
		local star = UITheme.CreateChunkyLabel(card, "Glimmer", "✦", UITheme.Colors.GoldLight, item.BottomColor, 1)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromOffset(if i % 2 == 0 then 12 else 19, 18)
		star.Position = UDim2.fromScale(({ 0.14, 0.21, 0.80, 0.86 })[i], ({ 0.18, 0.32, 0.14, 0.30 })[i])
		star.ZIndex = 26
	end

	-- Inner top sheen
	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.fromScale(0.92, 0.34)
	sheen.Position = UDim2.fromScale(0.5, 0.04)
	sheen.AnchorPoint = Vector2.new(0.5, 0)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 0.84
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 24
	sheen.Parent = card
	UITheme.AddCorner(sheen, 12)

	-- Festive value ribbon (uploaded PNG if available, otherwise crisp pill)
	if item.RibbonIconKey and item.RibbonIconKey ~= "" then
		local rAsset = (AssetsConfig.Icons :: { [string]: string })[item.RibbonIconKey]
		if rAsset and rAsset ~= "" then
			local rib = Instance.new("ImageLabel")
			rib.Name = "ValueRibbon"
			rib.Size = UDim2.fromOffset(132, 36)
			rib.Position = UDim2.new(0.5, 0, 0, -14)
			rib.AnchorPoint = Vector2.new(0.5, 0)
			rib.BackgroundTransparency = 1
			rib.Image = rAsset
			rib.ScaleType = Enum.ScaleType.Fit
			rib.ZIndex = 28
			rib.Parent = card
		end
	elseif item.RibbonText then
		local pill = Instance.new("Frame")
		pill.Size = UDim2.fromOffset(112, 22)
		pill.Position = UDim2.new(0.5, 0, 0, -9)
		pill.AnchorPoint = Vector2.new(0.5, 0)
		pill.BackgroundColor3 = UITheme.Colors.GoldMain
		pill.BorderSizePixel = 0
		pill.ZIndex = 28
		pill.Parent = card
		UITheme.AddCorner(pill, 10)
		UITheme.AddStroke(pill, UITheme.Colors.NearBlack, 2, Enum.ApplyStrokeMode.Border)
		local rL =
			UITheme.CreateChunkyLabel(pill, "Txt", item.RibbonText, UITheme.Colors.White, UITheme.Colors.NearBlack, 1.8)
		rL.Size = UDim2.fromScale(0.92, 0.82)
		rL.Position = UDim2.fromScale(0.5, 0.5)
		rL.AnchorPoint = Vector2.new(0.5, 0.5)
		rL.ZIndex = 29
	end

	-- Artwork icon
	local iconKey = ({ pass_2x_money = "cash", pass_2x_range = "crosshair", lucky_x5 = "lucky_hunt" })[item.Id]
		or item.IconKey
	local iconAsset = AssetsConfig.IconId(iconKey)
	if iconAsset and iconAsset ~= "" then
		local art = Instance.new("ImageLabel")
		art.Name = "Art"
		art.Size = UDim2.fromOffset(72, 72)
		local iconScale = Instance.new("UIScale")
		iconScale.Parent = art
		card.MouseEnter:Connect(function()
			TweenService:Create(iconScale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1.12 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService:Create(iconScale, TweenInfo.new(0.14), { Scale = 1 }):Play()
		end)
		art.Position = UDim2.new(if seasonal then 0.63 else 0.16, 0, 0, if seasonal then 16 else 24)
		if not seasonal then
			art.Size = UDim2.fromOffset(96, 96)
		end
		art.AnchorPoint = Vector2.new(0.5, 0)
		art.BackgroundTransparency = 1
		AssetsConfig.SetIcon(art, iconKey)
		art.ScaleType = Enum.ScaleType.Fit
		art.ZIndex = 26
		art.Parent = card
		animateArt(art, #parent:GetChildren() * 0.045)
	end

	local title =
		UITheme.CreateChunkyLabel(card, "Title", item.Title, UITheme.Colors.White, UITheme.Colors.NearBlack, 2.5)
	title.Size = UDim2.new(0.94, 0, 0, 22)
	title.Position = UDim2.new(0.5, 0, 0, 90)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.ZIndex = 26

	local sub = UITheme.CreateChunkyLabel(
		card,
		"Sub",
		ownedLabel or item.Subtitle,
		if ownedLabel then UITheme.Colors.GoldLight else Color3.fromRGB(235, 244, 255),
		UITheme.Colors.NearBlack,
		1.6
	)
	sub.Size = UDim2.new(0.92, 0, 0, 34)
	sub.Position = UDim2.new(0.5, 0, 0, 114)
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.TextScaled = false
	sub.TextSize = 13
	sub.TextWrapped = true
	sub.ZIndex = 26

	-- Glossy green Robux button (with darker 3D bottom lip and generous gap below subtitle)
	local btnText = if isPassOwned and giftTargetUserId == nil then "OWNED" else "..."
	local buyBtn, priceLabel = UITheme.CreateGlossyButton(card, {
		Name = "BuyBtn",
		Text = btnText,
		Size = UDim2.new(0.86, 0, 0, 38),
		Position = UDim2.new(0.5, 0, 1, -10),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = if isPassOwned and giftTargetUserId == nil
			then Color3.fromRGB(92, 104, 128)
			else UITheme.Colors.GreenLight,
		BottomColor = if isPassOwned and giftTargetUserId == nil
			then Color3.fromRGB(52, 58, 76)
			else UITheme.Colors.GreenDark,
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			if isPassOwned and giftTargetUserId == nil then
				AudioController:Play2D("UIClick")
				StateController.ToastReceived:Fire(`You already own {item.Title}!`, UITheme.Colors.GreenLight)
				return
			end
			onClick()
			promptPurchase(item)
		end,
	})
	if not seasonal then
		title.Position = UDim2.fromOffset(234, 16)
		title.Size = UDim2.fromOffset(238, 26)
		sub.Position = UDim2.fromOffset(234, 43)
		sub.Size = UDim2.fromOffset(227, 34)
		buyBtn.Position = UDim2.fromOffset(234, 126)
		buyBtn.Size = UDim2.fromOffset(225, 40)
	end
	buyBtn.ZIndex = 27
	if
		item.DiceTier
		and not giftTargetUserId
		and not DiceConfig.CanImprove(DiceConfig.GetPlayerDiceLineup(StateController:GetData()), item.DiceTier)
	then
		priceLabel.Text = "MAX ACTIVE"
		buyBtn.Interactable = false
	elseif giftTargetUserId and item.Kind == "GamePass" then
		priceLabel.Text = "SELF ONLY"
		buyBtn.Interactable = false
	elseif not isPassOwned or giftTargetUserId then
		priceLabel.Text = "..."
		buyBtn.Interactable = false
		task.spawn(function()
			local ok, price = pcall(function()
				if
					item.DiceTier
					and game:GetService("PolicyService")
						:GetPolicyInfoForPlayerAsync(localPlayer).ArePaidRandomItemsRestricted
				then
					return nil
				end
				if item.MarketplaceId <= 0 then
					return nil
				end
				local info = MarketplaceService:GetProductInfoAsync(
					item.MarketplaceId,
					if item.Kind == "GamePass" then Enum.InfoType.GamePass else Enum.InfoType.Product
				)
				return if info.IsForSale then info.PriceInRobux else nil
			end)
			if not buyBtn.Parent then
				return
			end
			if ok and price then
				priceLabel.Text = `\u{E002} {price}`
				buyBtn.Interactable = true
			else
				priceLabel.Text = "OFF SALE"
			end
		end)
	end
end

local shopKey = ""
local function inventoryKey(data: StateController.PlayerData?): string
	if not data then
		return ""
	end
	return game:GetService("HttpService"):JSONEncode({
		data.Gamepasses or {},
		data.EquippedWeaponId,
		data.LuckyHunts.Charges,
		data.BonusDice or {},
		data.BlizzardDiceUpgrades or 0,
		StateController:GetMultipliers().Luck,
		data.Boosts.CashX2Until,
		data.Boosts.RangeX2Until,
	})
end
local boostLabels: { { Label: TextLabel, Until: number, Hint: string } } = {}
local function updateBoostTimers()
	for _, badge in boostLabels do
		local remaining = badge.Until - os.time()
		badge.Label.Text = if remaining > 0 then `ACTIVE: {NumberFormat.TimerMMSS(remaining)} left` else badge.Hint
	end
end
rebuildShopSections = function(data: StateController.PlayerData?)
	local scroll = mainScroll
	if not scroll then
		return
	end
	shopKey = inventoryKey(data)
	table.clear(boostLabels)
	updateShopTabVisuals()
	updateScrollLayoutOffset()
	for _, c in scroll:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end

	local ownedPasses = if data and data.Gamepasses then data.Gamepasses else {}
	local bonusDice = if data and data.BonusDice then data.BonusDice else {}
	local now = os.time()
	local reg = RemotesRegistry.Get()

	-- Helper for a section divider with an optional right-side ODDS button!
	local function addSectionHeader(order: number, title: string, accent: Color3, oddsCallback: (() -> ())?)
		local div = UITheme.CreateSectionDivider(scroll, title, accent, order)
		if oddsCallback then
			local oddsBtn = UITheme.CreateGlossyButton(div, {
				Name = "OddsBtn",
				Text = "ODDS",
				Size = UDim2.fromOffset(78, 26),
				Position = UDim2.new(1, -6, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				TopColor = UITheme.Colors.BlueLight,
				BottomColor = UITheme.Colors.BlueDark,
				CornerRadius = 9,
				OnHover = onHover,
				OnClick = function()
					onClick()
					oddsCallback()
				end,
			})
			oddsBtn.ZIndex = 26
		end
	end

	local function makeCardRow(order: number, height: number): Frame
		local row = Instance.new("Frame")
		row.Name = `Row_{order}`
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, height)
		row.BackgroundTransparency = 1
		row.Parent = scroll

		local rl = Instance.new("UIListLayout")
		rl.FillDirection = Enum.FillDirection.Horizontal
		rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rl.VerticalAlignment = Enum.VerticalAlignment.Bottom
		rl.Padding = UDim.new(0, 12)
		rl.SortOrder = Enum.SortOrder.LayoutOrder
		rl.Parent = row
		return row
	end

	local showBoosts = not giftTargetUserId and (activeShopTab == "All" or activeShopTab == "Boosts")
	local showPasses = activeShopTab == "All" or activeShopTab == "Passes"
	local showDice = activeShopTab == "All" or activeShopTab == "Dice"
	local showCodes = activeShopTab == "All" or activeShopTab == "Codes"

	-- 0. GEM BOOST PILLS (2x Money & 2x Range — server-validated via ActivateBoost)
	if showBoosts then
		addSectionHeader(1, "BLIZZARD • 3 MIN", UITheme.Colors.CyanMain, nil)
		local boostRow = makeCardRow(2, 134)
		local boostCost = EventsConfig.BoostPillCostBlizzard
		local cashLeft = if data then math.max(0, (data.Boosts.CashX2Until or 0) - now) else 0
		local rangeLeft = if data then math.max(0, (data.Boosts.RangeX2Until or 0) - now) else 0
		local boostSpecs = {
			{
				Id = "CashX2",
				Title = "2x MONEY PILL",
				Sub = if cashLeft > 0
					then `ACTIVE: {NumberFormat.TimerMMSS(cashLeft)} left`
					else "Double plot & sell cash for 3m!",
				IconKey = "cash",
				Top = UITheme.Colors.GreenLight,
				Bot = UITheme.Colors.GreenDark,
			},
			{
				Id = "RangeX2",
				Title = "2x RANGE PILL",
				Sub = if rangeLeft > 0
					then `ACTIVE: {NumberFormat.TimerMMSS(rangeLeft)} left`
					else "Double training range gain for 3m!",
				IconKey = "robux_2x_range",
				Top = UITheme.Colors.CyanLight,
				Bot = UITheme.Colors.CyanDark,
			},
		}
		for bIdx, bSpec in boostSpecs do
			local bCard = Instance.new("Frame")
			bCard.Name = `BoostCard_{bSpec.Id}`
			bCard.LayoutOrder = bIdx
			bCard.Size = UDim2.fromOffset(368, 124)
			bCard.BackgroundColor3 = Color3.new(1, 1, 1)
			bCard.BorderSizePixel = 0
			bCard.ZIndex = 24
			bCard.Parent = boostRow
			UITheme.AddCorner(bCard, 16)
			UITheme.AddGradient(bCard, bSpec.Top, bSpec.Bot, 35)
			UITheme.AddStroke(bCard, Color3.new(), 3, Enum.ApplyStrokeMode.Border)

			local bIconAsset = AssetsConfig.IconId(bSpec.IconKey)
			if bIconAsset and bIconAsset ~= "" then
				local ic = Instance.new("ImageLabel")
				ic.Size = UDim2.fromOffset(64, 64)
				ic.Position = UDim2.new(0, 14, 0.5, 0)
				ic.AnchorPoint = Vector2.new(0, 0.5)
				ic.BackgroundTransparency = 1
				AssetsConfig.SetIcon(ic, bSpec.IconKey)
				ic.ScaleType = Enum.ScaleType.Fit
				ic.ZIndex = 26
				ic.Parent = bCard
				animateArt(ic, bIdx * 0.08)
			end

			local bTitle = UITheme.CreateChunkyLabel(
				bCard,
				"Title",
				bSpec.Title,
				UITheme.Colors.White,
				UITheme.Colors.NearBlack,
				2.5
			)
			bTitle.Size = UDim2.new(1, -96, 0, 26)
			bTitle.Position = UDim2.fromOffset(86, 12)
			bTitle.TextXAlignment = Enum.TextXAlignment.Left
			bTitle.ZIndex = 26

			local bSub = UITheme.CreateChunkyLabel(
				bCard,
				"Sub",
				bSpec.Sub,
				UITheme.Colors.GoldLight,
				UITheme.Colors.NearBlack,
				1.8
			)
			bSub.Size = UDim2.new(1, -96, 0, 22)
			bSub.Position = UDim2.fromOffset(86, 38)
			bSub.TextXAlignment = Enum.TextXAlignment.Left
			bSub.ZIndex = 26
			table.insert(boostLabels, {
				Label = bSub,
				Until = now + (if bIdx == 1 then cashLeft else rangeLeft),
				Hint = if bIdx == 1 then "Double plot & sell cash for 3m!" else "Double training range gain for 3m!",
			})
			local bBtn = UITheme.CreateGlossyButton(bCard, {
				Name = "ActivateBoostBtn",
				Text = `❄ {boostCost}`,
				Size = UDim2.fromOffset(156, 36),
				Position = UDim2.new(0, 86, 1, -12),
				AnchorPoint = Vector2.new(0, 1),
				TopColor = UITheme.Colors.GoldLight,
				BottomColor = UITheme.Colors.GoldDark,
				CornerRadius = 10,
				OnHover = onHover,
				OnClick = function()
					onClick()
					reg.Events.ActivateBoost:FireServer({ BoostId = bSpec.Id })
				end,
			})
			bBtn.ZIndex = 27
		end
	end

	-- 2. GAMEPASSES
	if showPasses then
		addSectionHeader(5, "GAMEPASSES", UITheme.Colors.GoldMain, nil)
		local passRow = makeCardRow(6, 150)
		for i, item in RobuxShopConfig.GetByCategory("Passes") do
			if i == 3 then
				passRow = makeCardRow(7, 150)
			end
			local isOwned = ownedPasses[item.Id] == true
			createItemCard(passRow, item, 368, 137, nil, isOwned)
		end
	end

	if not giftTargetUserId and (activeShopTab == "All" or activeShopTab == "Eggs") then
		for i, id in { "aurora_egg", "mystery_egg" } do
			local item = Quests.ShopById[id]
			local banner = Instance.new("Frame")
			banner.Name = id
			banner.Size = UDim2.new(1, -22, 0, 304)
			banner.LayoutOrder = if i == 1 then -2 else 8
			banner.BackgroundColor3 = Color3.new(1, 1, 1)
			banner.ZIndex = 24
			banner.Parent = scroll
			UITheme.AddCorner(banner, 15)
			UITheme.AddStroke(banner, Color3.fromHex("090718"), 3)
			UITheme.AddGradient(
				banner,
				if i == 1 then Color3.fromHex("0B175D") else Color3.fromHex("5421AA"),
				if i == 1 then Color3.fromHex("69F4FF") else Color3.fromHex("FF69DF"),
				72
			)
			Art.landscape(banner, i * 72)
			UITheme.Caption(banner, "Title", string.upper(item.Name), 150, 41, 380, 41, UITheme.Colors.GoldLight)
			UITheme.Caption(banner, "Stock", if item.Daily then "DAILY" else "WINTER PASS", 586, 37, 154, 27)
			local function preview(parent: GuiObject, model: Model, x: number, y: number, size: number)
				local vp = Instance.new("ViewportFrame")
				vp.Size = UDim2.fromOffset(size, size)
				vp.Position = UDim2.fromOffset(x, y)
				vp.BackgroundTransparency = 1
				vp.ZIndex = 27
				vp.Parent = parent
				UITheme.PopulateViewportModel(
					vp,
					model,
					if model:GetAttribute("SpeciesId") then 161 else 24,
					10,
					if model:GetAttribute("SpeciesId") then 1.04 else 1.23
				)
				vp.Ambient = Color3.fromRGB(134, 139, 171)
				vp.LightDirection = Vector3.new(-0.45, -0.85, if model:GetAttribute("SpeciesId") then 0.68 else -0.68)
				return vp
			end
			local egg = preview(banner, Eggs.CreateShopEgg(id), 4, 49, 177)
			if i == 1 then
				task.defer(function()
					local model = require(script.Parent.Parent.Modules.Solstice).dragon()
					if model and egg.Parent then
						UITheme.PopulateViewportModel(egg, model, 10, 5, 0.81)
						local icon = require(script.Parent.Parent.Modules.Solstice).icon(egg, 1, 0, 4, 173, 29)
						if icon then
							egg.ImageTransparency = 1
							local function showMesh(on: boolean)
								icon.Visible = not on
								egg.ImageTransparency = if on then 0 else 1
							end
							egg.MouseEnter:Connect(function()
								showMesh(true)
							end)
							egg.MouseLeave:Connect(function()
								showMesh(false)
							end)
							egg.InputBegan:Connect(function(input)
								if input.UserInputType == Enum.UserInputType.Touch then
									showMesh(true)
								end
							end)
							egg.InputEnded:Connect(function(input)
								if input.UserInputType == Enum.UserInputType.Touch then
									showMesh(false)
								end
							end)
						end
					end
				end)
			end
			TweenService:Create(
				egg,
				TweenInfo.new(1.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.fromOffset(4, 33), Rotation = 6 }
			):Play()
			for j, drop in Quests.EggPools[id] do
				local tile = Instance.new("Frame")
				local h = 54 + j * 17
				tile.Position = UDim2.fromOffset(189 + (j - 1) * 112, 220 - h)
				tile.Size = UDim2.fromOffset(102, h)
				tile.BackgroundColor3 = Color3.new(1, 1, 1)
				UITheme.AddGradient(
					tile,
					Color3.fromHex(({ "91EDFF", "6AD2FF", "9AB2FF", "DB7EFF", "FF74B9" })[j]),
					Color3.fromHex(if j == 5 then "FFAC17" else "192055"),
					75
				)
				tile.BackgroundTransparency = 0.29
				tile.ZIndex = 26
				tile.Parent = banner
				UITheme.AddCorner(tile, 12)
				UITheme.AddStroke(tile, Color3.fromHex("120B25"), 3)
				preview(
					tile,
					Factory.Create(
						drop.Species,
						"Normal",
						"Normal",
						{ IncludeMutationVFX = false, IncludeTierDetail = false }
					),
					(102 - math.min(114, h + 2)) / 2,
					(h - 20 - math.min(114, h + 2)) / 2,
					math.min(114, h + 2)
				)
				UITheme.Caption(tile, "Odds", tostring(drop.Chance) .. "%", 1, h - 28, 100, 27)
			end
			UITheme.Caption(
				banner,
				"Price",
				"❄ " .. NumberFormat.Commas(item.Cost) .. "  Blizzard Gems",
				15,
				237,
				308,
				42
			)
			local open = UITheme.CreateGlossyButton(banner, {
				Name = "View",
				Text = "VIEW IN PASS SHOP",
				Size = UDim2.fromOffset(399, 54),
				Position = UDim2.fromOffset(342, 231),
				TopColor = UITheme.Colors.GreenLight,
				BottomColor = UITheme.Colors.GreenDark,
				OnHover = onHover,
				OnClick = function()
					onClick()
					StateController:OpenModal("PassShop")
				end,
			})
			open.ZIndex = 28
		end
	end

	-- 3. DICE SECTION (RAINBOW / VOID / GLITCH + ODDS)
	if showDice then
		addSectionHeader(-1, "WINTER DICE", UITheme.Colors.GoldMain, function()
			if diceOddsOverlay then
				diceOddsOverlay.Visible = true
				UITheme.AnimateModalOpen(diceOddsOverlay)
			end
		end)
		local diceRow = makeCardRow(0, 224)
		for _, item in RobuxShopConfig.GetByCategory("Dice") do
			local count = if item.DiceTier then ((bonusDice :: any)[item.DiceTier] or 0) else 0
			local tag = if count > 0 then `OWNED: {count}  •  {item.Subtitle}` else item.Subtitle
			if data and item.DiceTier and not giftTargetUserId then
				local lineup = DiceConfig.GetPlayerDiceLineup(data)
				if DiceConfig.CanImprove(lineup, item.DiceTier) then
					local mult = StateController:GetMultipliers().Luck
						* (1 + math.clamp(data.BlizzardDiceUpgrades or 0, 0, 15) * 0.01)
					local meanBefore, before = DiceConfig.QualityStats(lineup, mult)
					lineup[math.min(#lineup + 1, DiceConfig.MaxActiveDice)] = item.DiceTier
					local meanAfter, after = DiceConfig.QualityStats(lineup, mult)
					tag = `Owned: {count} • Permanent +1\nTier up: {DiceConfig.FormatPct(
						DiceConfig.UpgradeChance(before, meanBefore, before, false)
					)} → {DiceConfig.FormatPct(DiceConfig.UpgradeChance(after, meanAfter, after, false))}`
				else
					tag = "Top 8 already equal or better."
				end
			end
			createItemCard(diceRow, item, 236, 208, tag, false)
		end
	end

	-- 4. CODES SECTION (Input + Glossy Green REDEEM)
	if showBoosts then
		addSectionHeader(3, "LUCKY HUNT", UITheme.Colors.GreenLight, nil)
		local row = makeCardRow(4, 120)
		local feature = Instance.new("Frame")
		feature.Size = UDim2.fromOffset(748, 110)
		feature.BackgroundColor3 = Color3.new(1, 1, 1)
		feature.Parent = row
		UITheme.AddGradient(feature, Color3.fromHex("1B691C"), Color3.fromHex("4BCF59"), 25)
		UITheme.AddCorner(feature, 15)
		UITheme.AddStroke(feature, Color3.new(), 3)
		Art.sky(feature, 89)
		animateArt(UITheme.PlaceIcon(feature, "lucky_hunt", 84, 58, 55), 0.12)
		UITheme.Caption(
			feature,
			"Lucky",
			string.format("LUCKY HUNT  ×%d", if data then data.LuckyHunts.Charges else 0),
			110,
			17,
			340,
			32
		)
		UITheme.Caption(feature, "Info", "Skip dice • Top 3 sizes and mutations", 98, 58, 382, 27)
		UITheme.CreateGlossyButton(feature, {
			Name = "LuckyOdds",
			Text = "VIEW ODDS",
			Size = UDim2.fromOffset(226, 58),
			Position = UDim2.fromOffset(500, 26),
			TopColor = UITheme.Colors.GreenLight,
			BottomColor = UITheme.Colors.GreenDark,
			OnHover = onHover,
			OnClick = function()
				onClick()
				StateController:OpenModal("LuckyDetails")
			end,
		})
	end
	if showCodes and not giftTargetUserId then
		addSectionHeader(11, "CODES", UITheme.Colors.BlueMain, nil)
		local codeCard = Instance.new("Frame")
		codeCard.Name = "CodesBox"
		codeCard.LayoutOrder = 12
		codeCard.Size = UDim2.new(1, -12, 0, 74)
		codeCard.BackgroundColor3 = UITheme.Colors.NavyCard
		codeCard.BorderSizePixel = 0
		codeCard.Parent = scroll
		UITheme.AddCorner(codeCard, 14)
		UITheme.AddStroke(codeCard, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

		local inputBg = Instance.new("Frame")
		inputBg.Size = UDim2.new(1, -196, 0, 46)
		inputBg.Position = UDim2.new(0, 14, 0.5, 0)
		inputBg.AnchorPoint = Vector2.new(0, 0.5)
		inputBg.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
		inputBg.BorderSizePixel = 0
		inputBg.Parent = codeCard
		UITheme.AddCorner(inputBg, 11)
		UITheme.AddStroke(inputBg, UITheme.Colors.PurpleLight, 2, Enum.ApplyStrokeMode.Border)

		local tb = Instance.new("TextBox")
		tb.Name = "CodeInput"
		tb.Size = UDim2.new(1, -20, 1, 0)
		tb.Position = UDim2.fromOffset(10, 0)
		tb.BackgroundTransparency = 1
		tb.Font = UITheme.FontBold
		tb.Text = ""
		tb.PlaceholderText = "ENTER CODE (e.g. WELCOME, FROSTBLADE)..."
		tb.PlaceholderColor3 = Color3.fromRGB(130, 146, 178)
		tb.TextColor3 = UITheme.Colors.White
		tb.TextSize = 18
		tb.TextXAlignment = Enum.TextXAlignment.Left
		tb.ClearTextOnFocus = false
		tb.Parent = inputBg
		codeInputBox = tb

		UITheme.CreateGlossyButton(codeCard, {
			Name = "RedeemBtn",
			Text = "REDEEM",
			Size = UDim2.fromOffset(162, 46),
			Position = UDim2.new(1, -14, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			TopColor = UITheme.Colors.GreenLight,
			BottomColor = UITheme.Colors.GreenDark,
			CornerRadius = 12,
			OnHover = onHover,
			OnClick = function()
				onClick()
				local text = if codeInputBox then codeInputBox.Text else ""
				if text == "" then
					AudioController:Play2D("ErrorBuzz")
					StateController.ToastReceived:Fire("Type a promo code first!", UITheme.Colors.RedLight)
					return
				end
				task.spawn(function()
					local res = RemotesRegistry.Get().Functions.RedeemCode:InvokeServer(text)
					if typeof(res) == "table" and res.Ok then
						AudioController:Play2D("RewardFanfare")
						if codeInputBox then
							codeInputBox.Text = ""
						end
					else
						AudioController:Play2D("ErrorBuzz")
						StateController.ToastReceived:Fire(
							(typeof(res) == "table" and res.Message) or "Invalid code!",
							UITheme.Colors.RedLight
						)
					end
				end)
			end,
		})
	end
end

local function buildDiceOddsOverlay(parent: Instance): Frame
	local ov = UITheme.CreateStyledPanel(parent, {
		Name = "DiceOddsOverlay",
		Title = "DICE ODDS • FACES 1-6",
		Theme = "Purple",
		Size = UDim2.fromOffset(580, 420),
		ZIndex = 42,
		OnHover = onHover,
		OnClose = function()
			onClick()
			if diceOddsOverlay then
				UITheme.AnimateModalClose(diceOddsOverlay)
			end
		end,
	})

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = ov.Body

	for idx, dCfg in DiceConfig.List do
		local row = Instance.new("Frame")
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundColor3 = UITheme.Colors.NavyCard
		row.BorderSizePixel = 0
		row.Parent = ov.Body
		UITheme.AddCorner(row, 12)
		UITheme.AddStroke(row, dCfg.Color, 2.2, Enum.ApplyStrokeMode.Border)

		local assetId = (AssetsConfig.Icons :: { [string]: string })[dCfg.IconKey]
		if assetId and assetId ~= "" then
			local ic = Instance.new("ImageLabel")
			ic.Size = UDim2.fromOffset(42, 42)
			ic.Position = UDim2.new(0, 8, 0.5, 0)
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.BackgroundTransparency = 1
			ic.Image = assetId
			ic.ScaleType = Enum.ScaleType.Fit
			ic.Parent = row
		end

		local title = UITheme.CreateChunkyLabel(
			row,
			"Name",
			`{string.upper(dCfg.DisplayName)}  •  AVG x{string.format("%.1f", DiceConfig.GetAverageMult(dCfg.Id))}  •  MAX x{DiceConfig.GetBestMult(
				dCfg.Id
			)}`,
			dCfg.Color,
			UITheme.Colors.NearBlack,
			2.1
		)
		title.Size = UDim2.new(1, -64, 0, 24)
		title.Position = UDim2.fromOffset(58, 5)
		title.TextXAlignment = Enum.TextXAlignment.Left

		local faceParts = {}
		local weight = 0
		for _, w in dCfg.FaceWeights do
			weight += w
		end
		for f = 1, 6 do
			local mv = dCfg.FaceMults[f]
			local ms = if mv == math.floor(mv) then `x{math.floor(mv)}` else string.format("x%.1f", mv)
			if dCfg.FaceWeights[f] > 0 then
				table.insert(faceParts, string.format("%.1f%% %s", 100 * dCfg.FaceWeights[f] / weight, ms))
			end
		end
		local facesL = UITheme.CreateChunkyLabel(
			row,
			"Faces",
			table.concat(faceParts, "  "),
			UITheme.Colors.White,
			UITheme.Colors.NearBlack,
			1.6
		)
		facesL.Size = UDim2.new(1, -64, 0, 20)
		facesL.Position = UDim2.fromOffset(58, 30)
		facesL.TextXAlignment = Enum.TextXAlignment.Left
	end

	return ov.Root
end

function RobuxShopUIController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "RobuxShopUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 46
	gui.Parent = playerGui
	maid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(870, 704))

	local panel = UITheme.CreateStorePanel(gui, {
		Name = "RobuxShopModal",
		Title = "Shop",
		Theme = "Purple",
		Size = UDim2.fromOffset(820, 602),
		ZIndex = 20,
		OnHover = onHover,
		OnClose = function()
			onClick()
			clearGiftMode()
			StateController:CloseModals()
		end,
	})
	modalRoot = panel.Root

	-- Gift and filter controls
	local giftBtn = UITheme.CreateGlossyButton(panel.Header, {
		Name = "GiftBtn",
		Text = "GIFT!",
		Size = UDim2.fromOffset(104, 38),
		Position = UDim2.new(1, -188, 0.5, -1),
		AnchorPoint = Vector2.new(0, 0.5),
		TopColor = Color3.fromHex("73D7FF"),
		BottomColor = Color3.fromHex("2185DE"),
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			onClick()
			if giftTargetUserId ~= nil then
				clearGiftMode()
				rebuildShopSections(StateController:GetData())
			else
				openGiftPicker()
			end
		end,
	})
	giftBtn.ZIndex = 26
	Art.present(giftBtn, -7, 22, 40, 30)

	-- Category Filter Tabs Bar (ALL / BOOSTS / PASSES / DICE / CODES)
	local tabBar = Instance.new("Frame")
	tabBar.Name = "ShopCategoryTabs"
	tabBar.Size = UDim2.new(1, 0, 0, 36)
	tabBar.Position = UDim2.fromOffset(0, 0)
	tabBar.BackgroundTransparency = 1
	tabBar.ZIndex = 25
	tabBar.Parent = panel.Body
	tabBar.Visible = filtersExpanded
	local filterBtn = UITheme.CreateGlossyButton(panel.Header, {
		Name = "Categories",
		Text = "FILTER",
		Size = UDim2.fromOffset(90, 36),
		Position = UDim2.new(1, -325, 0.5, -1),
		AnchorPoint = Vector2.new(0, 0.5),
		TopColor = UITheme.Colors.PurpleLight,
		BottomColor = UITheme.Colors.PurpleDark,
		CornerRadius = 10,
		OnHover = onHover,
		OnClick = function()
			onClick()
			filtersExpanded = not filtersExpanded
			tabBar.Visible = filtersExpanded
			updateScrollLayoutOffset()
		end,
	})
	filterBtn.ZIndex = 25

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local shopTabs: { { Key: "All" | "Boosts" | "Passes" | "Eggs" | "Dice" | "Codes", Label: string, Top: Color3, Bot: Color3 } } =
		{
			{ Key = "All", Label = "ALL", Top = UITheme.Colors.PurpleLight, Bot = UITheme.Colors.PurpleDark },
			{
				Key = "Boosts",
				Label = "BOOSTS",
				Top = UITheme.Colors.GreenLight,
				Bot = UITheme.Colors.GreenDark,
			},
			{ Key = "Passes", Label = "GAMEPASSES", Top = UITheme.Colors.GoldLight, Bot = UITheme.Colors.GoldDark },
			{ Key = "Eggs", Label = "EGGS", Top = UITheme.Colors.RedLight, Bot = UITheme.Colors.RedDark },
			{ Key = "Dice", Label = "DICE UPGRADES", Top = UITheme.Colors.CyanLight, Bot = UITheme.Colors.CyanDark },
			{ Key = "Codes", Label = "CODES", Top = UITheme.Colors.BlueLight, Bot = UITheme.Colors.BlueDark },
		}
	for tIdx, spec in shopTabs do
		local tBtn = UITheme.CreateGlossyButton(tabBar, {
			Name = `ShopTab_{spec.Key}`,
			Text = spec.Label,
			Size = UDim2.fromOffset(119, 34),
			TopColor = spec.Top,
			BottomColor = spec.Bot,
			CornerRadius = 10,
			OnHover = onHover,
			OnClick = function()
				onClick()
				activeShopTab = spec.Key
				if mainScroll then
					mainScroll.CanvasPosition = Vector2.zero
				end
				rebuildShopSections(StateController:GetData())
			end,
		})
		tBtn.LayoutOrder = tIdx
		tBtn.ZIndex = 26
		shopTabBtns[spec.Key] = tBtn
	end

	-- Active Gift Status Ribbon (visible only while gifting)
	local gBar = Instance.new("Frame")
	gBar.Name = "GiftStatusBar"
	gBar.Size = UDim2.new(1, 0, 0, 32)
	gBar.Position = UDim2.fromOffset(0, 40)
	gBar.BackgroundColor3 = Color3.fromRGB(168, 32, 118)
	gBar.BorderSizePixel = 0
	gBar.Visible = false
	gBar.ZIndex = 25
	gBar.Parent = panel.Body
	UITheme.AddCorner(gBar, 10)
	UITheme.AddStroke(gBar, UITheme.Colors.GoldLight, 2, Enum.ApplyStrokeMode.Border)
	giftStatusBar = gBar

	local gLbl = UITheme.CreateChunkyLabel(gBar, "Txt", "GIFTING", UITheme.Colors.White, UITheme.Colors.NearBlack, 2)
	gLbl.Size = UDim2.new(1, -104, 0.85, 0)
	gLbl.Position = UDim2.new(0, 10, 0.5, 0)
	gLbl.AnchorPoint = Vector2.new(0, 0.5)
	gLbl.TextXAlignment = Enum.TextXAlignment.Left
	giftStatusLbl = gLbl

	UITheme.CreateGlossyButton(gBar, {
		Name = "CancelGiftBtn",
		Text = "CANCEL",
		Size = UDim2.fromOffset(86, 24),
		Position = UDim2.new(1, -6, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = UITheme.Colors.RedLight,
		BottomColor = UITheme.Colors.RedDark,
		CornerRadius = 8,
		OnClick = function()
			onClick()
			clearGiftMode()
			rebuildShopSections(StateController:GetData())
		end,
	})

	-- Main vertical scrolling body with all sections
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "ShopSectionsScroll"
	scroll.Size = UDim2.new(1, 0, 1, -42)
	scroll.Position = UDim2.fromOffset(0, 42)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = UITheme.Colors.PurpleLight
	scroll.ZIndex = 22
	scroll.Parent = panel.Body
	mainScroll = scroll
	updateScrollLayoutOffset()

	local sPad = Instance.new("UIPadding")
	sPad.PaddingTop = UDim.new(0, 4)
	sPad.PaddingBottom = UDim.new(0, 14)
	sPad.PaddingLeft = UDim.new(0, 4)
	sPad.PaddingRight = UDim.new(0, 4)
	sPad.Parent = scroll

	local sLayout = Instance.new("UIListLayout")
	sLayout.Padding = UDim.new(0, 10)
	sLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sLayout.Parent = scroll

	-- Gift Player Picker Overlay
	local gp = UITheme.CreateStyledPanel(gui, {
		Name = "GiftPickerOverlay",
		Title = "PICK A PLAYER TO GIFT",
		Theme = "Purple",
		Size = UDim2.fromOffset(420, 320),
		ZIndex = 42,
		OnHover = onHover,
		OnClose = function()
			onClick()
			if giftPickerOverlay then
				UITheme.AnimateModalClose(giftPickerOverlay)
			end
		end,
	})
	giftPickerOverlay = gp.Root

	local gpScroll = Instance.new("ScrollingFrame")
	gpScroll.Size = UDim2.fromScale(1, 1)
	gpScroll.BackgroundTransparency = 1
	gpScroll.BorderSizePixel = 0
	gpScroll.CanvasSize = UDim2.fromOffset(0, 0)
	gpScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gpScroll.ScrollBarThickness = 6
	gpScroll.Parent = gp.Body
	giftPickerList = gpScroll

	local gpLayout = Instance.new("UIListLayout")
	gpLayout.Padding = UDim.new(0, 8)
	gpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gpLayout.Parent = gpScroll

	-- Dice Odds Overlay
	diceOddsOverlay = buildDiceOddsOverlay(gui)
end

function RobuxShopUIController:Start()
	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		if modalRoot then
			local shouldOpen = (modalName == "RobuxShop")
			if shouldOpen then
				modalRoot.Visible = true
				UITheme.AnimateModalOpen(modalRoot)
				rebuildShopSections(StateController:GetData())
			elseif modalRoot.Visible then
				clearGiftMode()
				if diceOddsOverlay then
					diceOddsOverlay.Visible = false
				end
				UITheme.AnimateModalClose(modalRoot)
			end
		end
	end))

	maid:GiveTask(StateController.TimersChanged:Connect(function()
		if modalRoot and modalRoot.Visible then
			updateBoostTimers()
		end
	end))
	maid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		if modalRoot and modalRoot.Visible and inventoryKey(data) ~= shopKey then
			rebuildShopSections(data)
		end
	end))
end

return RobuxShopUIController
