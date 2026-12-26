--!strict

-- The server owns progression, grants and prices. The client only sends intent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local QuestsConfig = require(Config:WaitForChild("Quests"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

local PassUIController = {
	Name = "PassUIController",
}

type PassTab = "Rewards" | "Quests" | "Shop"

local Monsters = require(Config:WaitForChild("Monsters"))
local Voxels = Shared:WaitForChild("Voxels")
local MonsterFactory = require(Voxels:WaitForChild("MonsterFactory"))
local Eggs = require(Voxels:WaitForChild("VoxelEggs"))
local C = UITheme.Colors
local caption = UITheme.Caption
local icon = UITheme.PlaceIcon
local Alerts = require(script.Parent.Parent.Modules.PassAlerts)
local Parade = require(script.Parent.Parent.Modules.WinterParade)
local paradeStep: ((number) -> ())?
local Art = require(script.Parent.Parent.Modules.WinterArt)
local Q = QuestsConfig
local red = Color3.fromRGB(126, 12, 66)
local wine = Color3.fromRGB(51, 4, 32)
local maid = Maid.new()
type Data = StateController.PlayerData
local modal: Frame
local content: Frame
local currency: TextLabel
local season: TextLabel
local reset: TextLabel? = nil
local panelBody: Frame
local active: PassTab = "Rewards"
local hourly = true
local lastSignature = ""
local tabs: { [string]: TextButton } = {}
local render: (data: Data) -> ()
local busy = false

local function refresh()
	local data = StateController:GetData()
	if data then
		render(data)
	end
end

local function hover()
	AudioController:Play2D("UIHover")
end

local function invoke(payload: { [string]: any })
	if busy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return RemotesRegistry.Get().Functions.QuestPassAction:InvokeServer(payload)
	end)
	busy = false
	if not ok or typeof(result) ~= "table" or not result.Ok then
		AudioController:Play2D("ErrorBuzz")
		StateController.ToastReceived:Fire(
			if typeof(result) == "table" then result.Message or "Action failed" else "Please try again",
			C.RedLight
		)
	elseif payload.Action ~= "UnlockPremium" and payload.Action ~= "UnlockPlus" then
		AudioController:Play2D("CashRegister")
	end
end

local function box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: Color3?,
	bottom: Color3?
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = if top then 0 else 1
	frame.BackgroundColor3 = C.White
	frame.Parent = parent
	if top then
		UITheme.AddCorner(frame, 14)
		UITheme.AddGradient(frame, top, bottom or wine)
		UITheme.AddStroke(frame, C.NearBlack, 3)
	end
	return frame
end

local function button(
	parent: Instance,
	name: string,
	label: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: Color3,
	bot: Color3,
	click: () -> (),
	sub: string?
): TextButton
	local btn, title = UITheme.CreateGlossyButton(parent, {
		Name = name,
		Text = label,
		SubText = sub,
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(x, y),
		TopColor = top,
		BottomColor = bot,
		CornerRadius = 12,
		OnHover = hover,
		OnClick = function()
			AudioController:Play2D("UIClick")
			click()
		end,
	})
	if name == "Rewards" or name == "Quests" or name == "Shop" then
		title.Size = UDim2.fromOffset(114, 24)
		title.Position = UDim2.fromOffset(99, 21)
		if name == "Rewards" then
			Art.present(btn, 22, 23, 24, 6)
		else
			icon(btn, if name == "Shop" then "shop" else "index", 29, 23, 21)
		end
	end
	return btn
end

local previews: { [Camera]: CFrame } = {}
local function viewport(parent: Frame, model: Model, x: number, y: number, size: number)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview"
	vp.Size = UDim2.fromOffset(size, size)
	vp.Position = UDim2.fromOffset(x, y)
	vp.Parent = parent
	local pet = model:GetAttribute("SpeciesId") ~= nil
	UITheme.PopulateViewportModel(vp, model, if pet then 166 else 26, 10, 1.41)
	vp.Ambient = Color3.fromRGB(155, 165, 193)
	vp.LightDirection = Vector3.new(-0.55, -0.85, if pet then 0.7 else -0.7)
	local camera = vp.CurrentCamera
	if camera then
		previews[camera] = camera.CFrame
	end
end

local function monster(id: string, grand: boolean, frost: boolean): Model
	return MonsterFactory.Create(
		id,
		if grand then "Massive" else "Normal",
		if frost then "Frost" else "Normal",
		{ AddOutline = false, IncludeMutationVFX = false, IncludeTierDetail = true }
	)
end

local function scroll(
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	horizontal: boolean,
	length: number
): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(x, y)
	list.Size = UDim2.fromOffset(w, h)
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = C.GoldLight
	list.ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	list.CanvasSize = if horizontal then UDim2.fromOffset(length, 0) else UDim2.fromOffset(0, length)
	list.Parent = content
	return list
end

local function progress(parent: Frame, x: number, y: number, width: number, value: number, goal: number)
	local bar = box(parent, "Progress", x, y, width, 28, C.NavyBody, C.NavyDeep)
	if value > 0 then
		local fill = box(
			bar,
			"Fill",
			0,
			0,
			math.max(5, math.round(width * math.clamp(value / goal, 0, 1))),
			28,
			if parent.Name ~= "QuestSummary" then C.GoldLight else C.GreenLight,
			if parent.Name ~= "QuestSummary" then C.GoldDark else C.GreenDark
		)
		local target = fill.Size
		fill.Size = UDim2.fromOffset(1, 28)
		game:GetService("TweenService"):Create(fill, TweenInfo.new(0.38), { Size = target }):Play()
		local outline = fill:FindFirstChildOfClass("UIStroke")
		if outline then
			outline:Destroy()
		end
	end
	caption(bar, "Amount", `{NumberFormat.Abbreviate(value)} / {NumberFormat.Abbreviate(goal)}`, 0, 2, width, 23)
end

local function xp(parent: Frame, data: Data, x: number, y: number, w: number)
	local pass = data.EventPass
	local tier = pass.Level
	local previous = if tier == 0 then 0 else Q.PassTiers[tier].XPRequired
	local nextTier = Q.PassTiers[tier + 1]
	local goal = if nextTier then nextTier.XPRequired - previous else previous
	if parent.Name == "Experience" then
		caption(parent, "Tier", string.format("TIER %d / %d", tier, #Q.PassTiers), 509, 10, 158, 29)
		progress(parent, x, y, w, if nextTier then pass.XP - previous else goal, goal)
		return
	end
	caption(parent, "Tier", `TIER {tier} / {#Q.PassTiers}`, x, y, w, 26, C.GoldLight)
	progress(parent, x, y + 33, w, if nextTier then pass.XP - previous else goal, goal)
end

local function timers(data: Data)
	local now = math.floor(workspace:GetServerTimeNow())
	local left = math.max(0, Q.EndsAt - now)
	season.Text = if left == 0
		then "ENDED"
		else `ENDS IN {math.floor(left / 86400)}d {math.floor(left % 86400 / 3600)}h`
	if reset then
		local deadline = if hourly then data.Quests.HourlyResetAt else data.Quests.DailyResetAt
		local seconds = math.max(0, deadline - now)
		reset.Text = if seconds >= 3600
			then string.format("RESETS IN %dh %02dm", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
			else `RESETS IN {math.floor(seconds / 60)}m {seconds % 60}s`
	end
end

local rewardIcons: { [string]: string } = {
	Cash = "cash",
	Gems = "gems",
	LuckyHunt = "lucky_hunt",
	BoostRangeX2 = "range_power",
	EventCurrency = "frost_gem",
	PassXP = "event_pass",
	Egg = "capture_egg",
	BoostCashX2 = "boost_2x_money",
	RangePack = "range_power",
	MoneyPack = "cash",
	GemsPack = "gems",
	ExclusiveWeapon = "slash",
}

local function rewards(data: Data)
	local pass = data.EventPass
	local mults = StateController:GetMultipliers()
	local showcase = box(content, "Showcase", 4, 4, 242, 440, Color3.fromHex("97E6FF"), Color3.fromHex("4357BA"))
	caption(showcase, "Premium", "PREMIUM PASS", 8, 10, 226, 31, C.GoldLight)
	local prize = box(showcase, "Prize", 12, 51, 218, 203, Color3.fromHex("62C7EF"), Color3.fromHex("EDF8FF"))
	Art.burst(prize, 109, 98)
	viewport(prize, monster(Q.GrandPrize, true, false), 9, -4, 200)
	caption(prize, "Exclusive", "TIER 50 • EXCLUSIVE", 5, 171, 208, 25, C.GoldLight)
	caption(showcase, "GrandPrize", "FROST AURORA ORACLE", 5, 263, 232, 24, C.CyanLight)
	local premium = button(
		showcase,
		"Premium",
		if pass.IsPremium then "OWNED" else "PREMIUM",
		11,
		297,
		220,
		57,
		C.GoldLight,
		C.GoldDark,
		function()
			invoke({ Action = "UnlockPremium" })
		end,
		if pass.IsPremium then nil else `\u{E002} {Q.PremiumCost}`
	)
	premium.Interactable = not pass.IsPremium
	local skip = math.min(Q.PlusSkip, #Q.PassTiers - pass.Level)
	local cost = Q.PlusCost - (if pass.IsPremium then Q.PremiumCost else 0)
	local enabled = not pass.PlusUsed and skip > 0
	local plus = button(
		showcase,
		"Plus",
		if pass.PlusUsed then "PLUS OWNED" elseif skip == 0 then "MAX TIER" else "PREMIUM PLUS",
		11,
		365,
		220,
		62,
		C.GoldLight,
		C.GoldDark,
		function()
			invoke({ Action = "UnlockPlus", Upgrade = pass.IsPremium == true })
		end,
		if enabled then `SKIP +{skip} TIERS • \u{E002} {cost}` else nil
	)
	plus.Interactable = enabled
	local spectrum = plus:FindFirstChildOfClass("UIGradient")
	if spectrum and enabled then
		spectrum.Rotation = 25
		spectrum.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF5895")),
			ColorSequenceKeypoint.new(0.33, Color3.fromHex("FFCE4F")),
			ColorSequenceKeypoint.new(0.62, Color3.fromHex("78FCE6")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("BE62FF")),
		})
	end

	local top = box(content, "Experience", 260, 4, 669, 84)
	caption(top, "Medal", "★", 0, -9, 92, 92, C.GoldLight)
	caption(top, "Level", tostring(pass.Level), 16, 20, 60, 34)
	xp(top, data, 86, 7, 411)
	caption(top, "Hint", "Cash at claim · Free 20% / Premium 40% of earnings/s", 95, 46, 402, 24, C.CyanLight).TextXAlignment =
		Enum.TextXAlignment.Left
	box(content, "Tracks", 256, 91, 675, 353, Color3.fromHex("550E2D"), Color3.fromHex("290916"))
	local track = scroll("RewardTrack", 349, 98, 582, 348, true, 115 * #Q.PassTiers + 8)
	for row = 1, 2 do
		local free = row == 1
		local topColor = if free then C.BlueLight else C.GoldLight
		local bottom = if free then C.BlueDark else C.GoldDark
		local lane = box(content, "Lane", 264, 144 + (row - 1) * 146, 80, 131, topColor, bottom)
		icon(lane, if free then "capture_egg" else "event_pass", 58, 41, 48)
		caption(lane, "Track", if free then "FREE" else "PREMIUM", 3, 82, 76, 28)
		for _, tier in Q.PassTiers do
			local x = 8 + (tier.Level - 1) * 115
			if free then
				local number = box(
					track,
					"Tier",
					x,
					4,
					91,
					30,
					if tier.Level == pass.Level then C.GoldLight else red,
					if tier.Level == pass.Level then C.GoldDark else wine
				)
				caption(number, "Number", tostring(tier.Level), 2, 2, 87, 26)
			end
			local claimed = (if free then pass.ClaimedFree else pass.ClaimedPremium)[tostring(tier.Level)]
			local unlocked = pass.Level >= tier.Level and (free or pass.IsPremium)
			local ready = unlocked and not claimed
			local card =
				box(track, if free then "Free" else "Premium", x, 46 + (row - 1) * 146, 106, 131, topColor, bottom)
			local kind = if free then tier.FreeType else tier.PremiumType
			if kind == "GrandPrize" then
				viewport(card, monster(Q.GrandPrize, true, false), 14, 4, 78)
			else
				icon(card, rewardIcons[kind], if ready then 61 else 75, 53, if ready then 35 else 56)
			end
			caption(
				card,
				"Reward",
				if kind == "Cash" and claimed
					then "Cash"
					elseif kind == "Cash" and mults then NumberFormat.Cash(
						Q.PassCash(mults.PlotIncomePerSec, not free)
					)
					elseif free then tier.FreeLabel
					else tier.PremiumLabel,
				4,
				if ready then 65 else 96,
				98,
				24
			)
			if ready then
				local glow = UITheme.AddStroke(card, C.GreenLight, 4)
				game:GetService("TweenService")
					:Create(
						glow,
						TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
						{ Color = C.White }
					)
					:Play()
				button(card, "Claim", "CLAIM", 5, 94, 96, 32, C.GreenLight, C.GreenDark, function()
					invoke({ Action = "ClaimPassTier", Level = tier.Level, Track = if free then "Free" else "Premium" })
				end)
			else
				if claimed then
					caption(card, "Claimed", "✓", 77, 1, 26, 24, C.GreenLight)
				else
					Art.lock(card)
				end
			end
		end
	end
end

local function quests(data: Data)
	local info = box(content, "QuestSummary", 4, 4, 242, 440, Color3.fromHex("97E6FF"), Color3.fromHex("4357BA"))
	caption(info, "Section", "QUESTS", 12, 7, 218, 31, C.GoldLight)
	Art.burst(info, 121, 151)
	if hourly then
		viewport(info, monster("blizzard_yeti", false, false), 21, 38, 200)
	else
		local board = box(info, "Clipboard", 48, 59, 146, 173, C.GoldLight, C.GoldDark)
		local paper = box(board, "Checklist", 10, 12, 126, 149, C.White, C.TextMuted)
		box(board, "Clip", 43, -9, 60, 29, C.BlueLight, C.BlueDark)
		for i = 1, 3 do
			caption(paper, "Check", "✓", 9, 42 * i - 22, 32, 30, C.GreenLight)
			box(paper, "Rule", 49, 42 * i - 12, 64, 9, C.BlueMain, C.BlueDark)
		end
	end
	caption(info, "Hint", "Complete quests to earn Pass XP!", 10, 238, 222, 66).TextWrapped = true
	xp(info, data, 17, 344, 208)
	local _, hours, days = Alerts.count(data)
	for i, title in { "HOURLY", "DAILY" } do
		local selected = hourly == (i == 1)
		local tab = button(
			content,
			title,
			title,
			261 + (i - 1) * 156,
			5,
			145,
			45,
			if selected then C.BlueLight else wine,
			if selected then C.BlueDark else wine,
			function()
				hourly = i == 1
				refresh()
			end
		)
		Alerts.show(tab, if i == 1 then hours else days)
	end
	reset = caption(content, "Reset", "", 578, 12, 345, 30, C.GoldLight)
	local list = if hourly then Q.Hourly else Q.Daily
	box(content, "QuestTray", 255, 60, 676, 388, Color3.fromHex("59102F"), wine)
	local cards = scroll("QuestList", 255, 64, 678, 381, false, #list * 94 + 8)
	for i, quest in list do
		local card =
			box(cards, quest.Id, 7, 6 + (i - 1) * 94, 650, 84, Color3.fromHex("EA3652"), Color3.fromHex("7E102E"))
		quest = Q.Resolve(quest, data.Quests.DailyResetAt)
		local entry = data.Quests.Progress[quest.Id]
		local value = if entry then entry.Value else 0
		icon(
			card,
			if quest.Action == "TrainHits" then "slash" elseif quest.Action == "EarnCash" then "cash" else "index",
			65,
			45,
			42
		)
		caption(card, "Title", quest.Title, 97, 10, 361, 32).TextXAlignment = Enum.TextXAlignment.Left
		progress(card, 98, 47, 359, value, quest.Target)
		caption(card, "XP", `+{quest.PassXP} XP`, 467, 9, 88, 27, C.GoldLight)
		icon(card, "gems", 24, 573, 23)
		caption(card, "Gems", `+{quest.GemsReward}`, 587, 9, 54, 27, C.CyanLight)
		if value >= quest.Target and not (entry and entry.Claimed) then
			button(card, "Claim", "CLAIM", 481, 40, 148, 38, C.GreenLight, C.GreenDark, function()
				invoke({ Action = "ClaimQuest", QuestId = quest.Id })
			end)
		else
			caption(
				card,
				"Status",
				if entry and entry.Claimed then "✓ CLAIMED" else "IN PROGRESS",
				473,
				44,
				162,
				27,
				C.CyanLight
			)
		end
	end
end

local showOdds: string? = nil
local function shop(data: Data)
	local function buy(parent: Frame, item: QuestsConfig.EventShopItem, x: number, y: number, w: number)
		local left = math.max(0, item.Limit - (data.EventPass.ShopBought[item.Id] or 0))
		local tag = if item.Limit == math.huge
			then "UNLIMITED"
			elseif item.Daily then `{left} LEFT TODAY`
			else `LIMITED • {left} LEFT`
		if item.Limit ~= math.huge then
			caption(parent, "Limit", tag, x, y - 27, w, 21, C.GoldLight)
		end
		local price = button(
			parent,
			"Buy",
			if left > 0 then `❄ {item.Cost}` else "SOLD OUT",
			x,
			y,
			w,
			40,
			C.GreenLight,
			C.GreenDark,
			function()
				invoke({ Action = "BuyEventItem", ItemId = item.Id })
			end
		)
		price.Interactable = left > 0
	end
	local item = Q.ShopById.aurora_egg
	local feature = box(content, "Featured", 4, 4, 925, 198, Color3.fromHex("96C9FF"), Color3.fromHex("E1ECFF"))
	Art.landscape(feature, 23)
	viewport(feature, Eggs.CreateShopEgg(item.Id), -4, 3, 189)
	local name = caption(feature, "Title", "AURORA EGG", 167, 56, 289, 46)
	local tint = UITheme.AddGradient(name, C.CyanLight, C.PurpleMain, 0)
	tint.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.CyanLight),
		ColorSequenceKeypoint.new(0.4, C.GreenLight),
		ColorSequenceKeypoint.new(0.7, Color3.fromHex("E487FF")),
		ColorSequenceKeypoint.new(1, C.CyanLight),
	})
	caption(feature, "Hint", "Hatch a Frost monster!", 165, 109, 293, 26)
	button(feature, "Odds", "ODDS", 484, 140, 116, 41, C.BlueLight, C.BlueDark, function()
		showOdds = item.Id
		refresh()
	end)
	for i, drop in Q.EggPools[item.Id] do
		local tile = box(
			feature,
			"Hatch",
			477 + (i - 1) * 87,
			34 - i * 4,
			79,
			88 + i * 4,
			Color3.fromHex(({ "7BD7FF", "B9FF68", "FFB5EA", "E87CFF", "FFCF52" })[i]),
			C.BlueDark
		)
		viewport(tile, monster(drop.Species, false, false), 2, 0, 75)
		caption(tile, "Chance", tostring(drop.Chance) .. "%", 1, 63 + i * 4, 76, 23)
	end
	buy(feature, item, 620, 140, 278)
	local shelf = scroll("Shelf", 0, 210, 934, 240, true, (#Q.EventShop - 1) * 160 + 10)
	for i, product in Q.EventShop do
		if product.Id == item.Id then
			continue
		end
		local rarity = RaritiesConfig.Get(product.Rarity)
		local card = box(
			shelf,
			product.Id,
			7 + (i - 2) * 160,
			6,
			147,
			215,
			if product.Daily then C.GoldLight else Color3.fromHex("FF5463"),
			if product.Daily then C.GoldDark else Color3.fromHex("9B1035")
		)
		Art.burst(card, 74, 79)
		UITheme.AddStroke(card, rarity.LightColor, 2)
		local halo = box(card, "Medallion", 39, 37, 70, 70, rarity.PrimaryColor, rarity.DarkColor)
		UITheme.AddCorner(halo, 35)
		caption(card, "Title", product.Name, 3, 6, 141, 27)
		if product.Kind == "Egg" then
			viewport(card, Eggs.CreateShopEgg(product.Id), 42, 41, 64)
			button(card, "Odds", "ODDS", 24, 108, 99, 28, C.BlueLight, C.BlueDark, function()
				showOdds = product.Id
				refresh()
			end)
		else
			icon(card, rewardIcons[product.Kind], 60, 74, 72)
			local detail = if product.Kind == "BoostRangeX2" or product.Kind == "BoostCashX2"
				then "3 MIN"
				else product.Description
			caption(card, "Details", detail, 6, 109, 135, 26, C.CyanLight)
		end
		buy(card, product, 9, 165, 129)
	end
	local id = showOdds
	if id then
		local shade = Instance.new("TextButton")
		shade.Text = ""
		shade.Name = "Dismiss"
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = C.NearBlack
		shade.BackgroundTransparency = 0.25
		shade.ZIndex = 30
		shade.Parent = content
		local function dismiss()
			showOdds = nil
			refresh()
		end
		shade.Activated:Connect(dismiss)
		local odds = box(content, "OddsPanel", 230, 34, 474, 376, red, wine)
		odds.ZIndex = 31
		odds.Active = true
		caption(odds, "Egg", string.upper(Q.ShopById[id].Name) .. " ODDS", 10, 14, 454, 37, C.GoldLight)
		for i, drop in Q.EggPools[id] do
			local species = Monsters.Get(drop.Species)
			local y = 57 + (i - 1) * 44
			viewport(odds, monster(drop.Species, false, id == "aurora_egg"), 12, y - 7, 46)
			caption(odds, "Monster", if species then species.Name else drop.Species, 63, y, 268, 32).TextXAlignment =
				Enum.TextXAlignment.Left
			caption(odds, "Chance", `{drop.Chance}%`, 338, y, 115, 32, C.CyanLight)
		end
		if id == "mystery_egg" then
			caption(odds, "Notice", "Same Aurora drops • No mutations", 10, 277, 454, 27, C.GoldLight)
		end
		button(odds, "Close", "GOT IT", 115, 316, 210, 44, C.GreenLight, C.GreenDark, dismiss)
	end
end

render = function(data: Data)
	currency.Text = NumberFormat.Abbreviate(data.Currencies.BlizzardGems)
	local pass = data.EventPass
	local rewardCount, hours, days = Alerts.count(data)
	Alerts.show(tabs.Rewards, rewardCount)
	Alerts.show(tabs.Quests, hours + days)
	local signature =
		game:GetService("HttpService")
			:JSONEncode({ active, hourly, showOdds or "", pass, if active == "Quests" then data.Quests else false })
	if signature == lastSignature then
		return
	end
	lastSignature = signature
	local previous = content:FindFirstChildOfClass("ScrollingFrame")
	local position = if previous then previous.CanvasPosition else Vector2.zero
	local name = if previous then previous.Name else ""
	reset = nil
	table.clear(previews)
	content:ClearAllChildren()
	local slide = Instance.new("UIScale")
	slide.Scale = 0.972
	slide.Parent = content
	game:GetService("TweenService"):Create(slide, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	for key, tab in tabs do
		local tabGrad = tab:FindFirstChildOfClass("UIGradient")
		if tabGrad then
			tabGrad.Color = if key == active
				then ColorSequence.new(C.RedLight, C.RedDark)
				else ColorSequence.new(Color3.fromHex("640F36"), Color3.fromHex("36091F"))
		end
		local stroke = tab:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if key == active then C.GoldLight else C.NearBlack
		end
	end
	if active == "Rewards" then
		rewards(data)
	elseif active == "Quests" then
		quests(data)
	else
		shop(data)
	end
	local current = content:FindFirstChildOfClass("ScrollingFrame")
	if current and current.Name == "RewardTrack" and name ~= current.Name then
		current.CanvasPosition = Vector2.new(math.max(0, pass.Level - 2) * 115, 0)
	elseif current and current.Name == name then
		current.CanvasPosition = position
	end
	timers(data)
end

function PassUIController:Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "EventPassUI"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 16
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	maid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(1120, 770))
	local panel = UITheme.CreateStyledPanel(gui, {
		Name = "EventPassModal",
		Title = "WINTER PASS",
		Theme = "Red",
		Size = UDim2.fromOffset(958, 590),
		OnHover = hover,
		OnClose = function()
			StateController:CloseModals()
		end,
	})
	modal = panel.Root
	modal.Position = UDim2.fromScale(0.5, 0.518)
	paradeStep = Parade.mount(modal)
	local headerGradient = panel.Header:FindFirstChildOfClass("UIGradient")
	if headerGradient then
		headerGradient.Color = ColorSequence.new(Color3.fromHex("FF792C"), Color3.fromHex("C50C33"))
	end
	Art.pattern(modal, 19, 12, 1)
	panelBody = panel.Body
	local gradient = modal:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(red, wine)
	end
	panel.TitleLabel.Position = UDim2.fromOffset(257, 29)
	panel.TitleLabel.Size = UDim2.fromOffset(300, 44)
	season = caption(panel.Header, "Ends", "", 553, 16, 274, 32, C.GoldLight)
	Art.garland(modal)
	Art.festoon(modal)
	local pouch = box(panel.Body, "Snowflakes", 727, 1, 200, 44, C.NavyCard, C.NavyDeep)
	pouch.ZIndex = panel.Header.ZIndex + 4
	icon(pouch, "frost_gem", 39, 26, 22)
	currency = caption(pouch, "Balance", "0", 50, 5, 134, 33, C.CyanLight)
	local names: { PassTab } = { "Rewards", "Quests", "Shop" }
	for i, key in names do
		tabs[key] = button(
			panel.Body,
			key,
			string.upper(key),
			5 + (i - 1) * 172,
			2,
			162,
			42,
			C.RedLight,
			C.RedDark,
			function()
				active = key
				showOdds = nil
				refresh()
			end
		)
	end
	content = box(panel.Body, "Content", 0, 59, 934, 451)
end

function PassUIController:Start()
	local angle = 0
	maid:Connect(game:GetService("RunService").RenderStepped, function(dt)
		if not modal.Visible then
			return
		end
		if paradeStep then
			paradeStep(dt)
		end
		angle = (angle + dt * math.pi / 4) % (2 * math.pi)
		for camera, initial in previews do
			camera.CFrame = CFrame.Angles(0, 0.43 * math.sin(angle * 1.6) + 0.14, 0) * initial
		end
		currency.Rotation = math.sin(angle * 3) * 2
		for key, tab in tabs do
			local stroke = tab:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if key == active then 3.5 + 0.65 * math.sin(angle * 5) else 3
			end
		end
	end)
	maid:GiveTask(StateController.ModalChanged:Connect(function(name: string?)
		if name == "Pass" or name == "PassShop" then
			active = if name == "PassShop" then "Shop" else "Rewards"
			showOdds = nil
			modal.Visible = true
			refresh()
			Art.reveal(panelBody)
			UITheme.AnimateModalOpen(modal)
		elseif modal.Visible then
			UITheme.AnimateModalClose(modal)
		end
	end))
	maid:GiveTask(StateController.DataChanged:Connect(function(data: Data)
		if modal.Visible then
			render(data)
		end
	end))
	task.spawn(function()
		while modal.Parent do
			local data = StateController:GetData()
			if data and modal.Visible then
				timers(data)
			end
			task.wait(1)
		end
	end)
end

return PassUIController
