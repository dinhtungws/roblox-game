--!strict

-- SocialUIController:
--   1. Collapsible dark translucent Leaderboard (top-right, below TopRightButtons) replacing default Roblox PlayerList:
--        - Close 'X' at top-left, collapses to a compact reopen pill (also toggles with Tab)
--        - Columns: People | Range | Earning (sorted by Earning descending)
--        - Live updates every ~2.5s from server LeaderboardSync + immediate local state merge
--   2. Floating circular Avatar Headshot + Name + live $/s badge over each owned player plot:
--        - Loads circular headshot via Players:GetUserThumbnailAsync (cached per UserId)
--        - Respects the "View Others' Monsters" setting live

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

export type LeaderboardRow = {
	UserId: number,
	Name: string,
	DisplayName: string,
	Range: number,
	Earning: number,
}

type PlotBadgeRefs = {
	Billboard: BillboardGui,
	NameLabel: TextLabel,
	AvatarImage: ImageLabel,
	IncomeLabel: TextLabel,
	LastUserId: number,
}

local SocialUIController = {
	Name = "SocialUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

-- Leaderboard UI refs
local lbPanel: Frame? = nil
local lbRowsContainer: ScrollingFrame? = nil
local lbCollapsedBtn: TextButton? = nil
local lbExpanded = UITheme.GetPreferredPlatform() ~= "Mobile"
local hudVisible = true
local latestRows: { LeaderboardRow } = {}

-- Plot Owner Avatar Badge cache & thumbnail cache
local plotBadges: { [Model]: PlotBadgeRefs } = {}
local thumbnailCache: { [number]: string } = {}
local thumbnailLoading: { [number]: boolean } = {}

local vipGold = Color3.fromRGB(255, 208, 46)

local function setupVIPAnnouncements(gui: ScreenGui)
	local banner = Instance.new("Frame")
	banner.Name = "VIPArrival"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Size = UDim2.new(0.9, 0, 0, 44)
	banner.BackgroundColor3 = Color3.new(1, 1, 1)
	banner.Visible = false
	banner.ZIndex = 30
	banner.Parent = gui
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(410, 44)
	bounds.Parent = banner
	UITheme.AddCorner(banner, 12)
	UITheme.AddStroke(banner, vipGold, 2, Enum.ApplyStrokeMode.Border)
	UITheme.AddGradient(banner, Color3.fromRGB(82, 51, 28), Color3.fromRGB(31, 21, 36), 90)
	UITheme.PlaceIcon(banner, "robux_vip_crown", 34, 25, 22)
	local label = UITheme.CreateChunkyLabel(banner, "Message", "", vipGold)
	label.Position = UDim2.fromOffset(48, 10)
	label.Size = UDim2.new(1, -60, 0, 24)

	local queue: { string } = {}
	local function showNext()
		if not banner.Parent then
			return
		end
		local message = queue[1]
		banner.Visible = message ~= nil
		if message then
			label.Text = message
			banner.Position = UDim2.fromScale(0.5, 0.06)
			TweenService:Create(banner, TweenInfo.new(0.22), { Position = UDim2.fromScale(0.5, 0.09) }):Play()
			task.delay(3.5, function()
				table.remove(queue, 1)
				showNext()
			end)
		end
	end

	local function announce(player: Player)
		local message = `VIP {player.DisplayName} has joined the server!`
		table.insert(queue, message)
		if #queue == 1 then
			showNext()
		end
		task.spawn(function()
			local channels = game:GetService("TextChatService"):WaitForChild("TextChannels", 8)
			if not channels then
				return
			end
			local channel = channels:WaitForChild("RBXGeneral", 5) or channels:FindFirstChild("RBXSystem")
			if channel and channel:IsA("TextChannel") then
				channel:DisplaySystemMessage(`<font color="#FFD02E"><b>👑 {message}</b></font>`)
			end
		end)
	end

	-- Avoid replaying arrivals for VIPs already in the server.
	local function watch(player: Player)
		local key = `VIP_{player.UserId}`
		local function check()
			local status = player:GetAttribute("VIPStatus")
			if status then
				maid:Set(key, nil)
				if status == "Joined" then
					announce(player)
				end
			end
		end
		maid:Set(key, player:GetAttributeChangedSignal("VIPStatus"):Connect(check))
		check()
	end
	maid:Connect(Players.PlayerAdded, watch)
	maid:Connect(Players.PlayerRemoving, function(player: Player)
		maid:Set(`VIP_{player.UserId}`, nil)
	end)
	watch(localPlayer)
end

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local function disableDefaultPlayerList()
	task.spawn(function()
		for _ = 1, 8 do
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			end)
			if ok then
				return
			end
			task.wait(0.4)
		end
	end)
end

-- =============================================================================
-- 1. COLLAPSIBLE DARK TRANSLUCENT LEADERBOARD
-- =============================================================================

local profileCard: Frame? = nil
local selectedPlayer: Player? = nil

local function closeProfile()
	if profileCard then
		profileCard:Destroy()
	end
	profileCard = nil
	selectedPlayer = nil
end

local function showProfile(row: LeaderboardRow)
	local target = Players:GetPlayerByUserId(row.UserId)
	local panel = lbPanel
	if not target or not panel then
		return
	end
	closeProfile()
	selectedPlayer = target
	local card = Instance.new("Frame")
	card.Name = "PlayerProfile"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(360, 222)
	card.BackgroundColor3 = UITheme.Colors.NavyBody
	card.ZIndex = 20
	card.Parent = panel.Parent
	local cardScale = Instance.new("UIScale")
	cardScale.Parent = card
	local function resizeCard()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.ViewportSize
		local parentScale = panel.AbsoluteSize.X / UITheme.HudLayout.BoardWidth
		if parentScale > 0 then
			cardScale.Scale = math.min(1.15, (view.X - 48) / 360, (view.Y - 96) / 222) / parentScale
		end
	end
	resizeCard()
	local resize = panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeCard)
	card.Destroying:Once(function()
		resize:Disconnect()
	end)
	profileCard = card
	UITheme.AddCorner(card, 18)
	UITheme.AddStroke(card, Color3.fromRGB(110, 180, 242), 3, Enum.ApplyStrokeMode.Border)
	UITheme.CreateCloseButton(card, closeProfile)

	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.fromOffset(80, 80)
	avatar.Position = UDim2.fromOffset(16, 16)
	avatar.BackgroundColor3 = Color3.fromRGB(58, 86, 132)
	avatar.Image = `rbxthumb://type=AvatarHeadShot&id={row.UserId}&w=150&h=150`
	avatar.Parent = card
	UITheme.AddCorner(avatar, 40)
	local title = UITheme.CreateChunkyLabel(card, "DisplayName", target.DisplayName)
	title.Position = UDim2.fromOffset(108, 22)
	title.Size = UDim2.fromOffset(222, 32)
	local username = UITheme.CreateChunkyLabel(card, "Username", "@" .. target.Name, Color3.fromRGB(173, 211, 255))
	username.Position = UDim2.fromOffset(108, 60)
	username.Size = UDim2.fromOffset(222, 22)
	local stats = UITheme.CreateChunkyLabel(
		card,
		"Stats",
		"Range " .. NumberFormat.Abbreviate(row.Range) .. "    •    " .. NumberFormat.CashPerSec(row.Earning)
	)
	stats.Position = UDim2.fromOffset(16, 108)
	stats.Size = UDim2.fromOffset(328, 26)

	local add = Instance.new("TextButton")
	add.Name = "AddFriend"
	add.Size = UDim2.fromOffset(280, 50)
	add.AnchorPoint = Vector2.new(0.5, 0.5)
	add.Position = UDim2.new(0.5, 0, 1, -44)
	add.BackgroundColor3 = Color3.fromRGB(35, 160, 96)
	add.Font = UITheme.FontBold
	add.TextColor3 = UITheme.Colors.White
	add.TextSize = 21
	add.Text = "Add Friend"
	add.Parent = card
	UITheme.AddCorner(add, 12)
	UITheme.AttachButtonFeedback(add, nil)
	if target == localPlayer then
		add.Text = "Your profile"
		add.Interactable = false
		return
	end
	add.Activated:Connect(function()
		if target.Parent ~= Players or profileCard ~= card then
			return
		end
		local prompted = pcall(function()
			StarterGui:SetCore("PromptSendFriendRequest", target)
		end)
		if profileCard == card then
			if prompted then
				closeProfile()
			else
				add.Text = "Try again"
			end
		end
	end)
	task.spawn(function()
		local ok, friends = pcall(function()
			return localPlayer:IsFriendsWithAsync(row.UserId)
		end)
		if profileCard == card and ok and friends then
			add.Interactable = false
			add.Text = "Friends"
		end
	end)
end

local function updateLeaderboardVisibility()
	if not hudVisible or not lbExpanded then
		closeProfile()
	end
	localPlayer:SetAttribute("LeaderboardHeight", if lbExpanded and lbPanel then lbPanel.Size.Y.Offset else 50)
	if lbPanel then
		lbPanel.Visible = hudVisible and lbExpanded
	end
	if lbCollapsedBtn then
		lbCollapsedBtn.Visible = hudVisible and not lbExpanded
	end
end

local function setLeaderboardExpanded(expanded: boolean)
	if lbExpanded == expanded then
		return
	end
	lbExpanded = expanded
	updateLeaderboardVisibility()
	if expanded and lbPanel then
		local sc = lbPanel:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 0.92
			TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
	elseif not expanded and lbCollapsedBtn then
		local sc = lbCollapsedBtn:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 0.90
			TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
	end
end

local function buildFallbackRows(): { LeaderboardRow }
	local rows: { LeaderboardRow } = {}
	local localData = StateController:GetData()
	local localMults = StateController:GetMultipliers()
	for _, plr in Players:GetPlayers() do
		local rangeVal = tonumber(plr:GetAttribute("LiveRange")) or 0
		local earnVal = tonumber(plr:GetAttribute("LiveIncomePerSec")) or 0
		if plr == localPlayer and localData then
			rangeVal = math.floor(localData.Range + 0.5)
			earnVal = localMults.PlotIncomePerSec
		end
		table.insert(rows, {
			UserId = plr.UserId,
			Name = plr.Name,
			DisplayName = plr.DisplayName,
			Range = rangeVal,
			Earning = earnVal,
		})
	end
	table.sort(rows, function(a, b)
		if a.Earning ~= b.Earning then
			return a.Earning > b.Earning
		end
		if a.Range ~= b.Range then
			return a.Range > b.Range
		end
		return a.DisplayName < b.DisplayName
	end)
	return rows
end

local function renderLeaderboardRows(rows: { LeaderboardRow })
	local container = lbRowsContainer
	local panel = lbPanel
	if not container or not panel then
		return
	end

	-- Defensive sort by Earning descending
	local sorted = table.clone(rows)
	table.sort(sorted, function(a, b)
		if a.Earning ~= b.Earning then
			return a.Earning > b.Earning
		end
		if a.Range ~= b.Range then
			return a.Range > b.Range
		end
		return a.DisplayName < b.DisplayName
	end)
	latestRows = sorted
	local active = {}
	for _, entry in sorted do
		active[`Row_{entry.UserId}`] = true
	end

	for _, child in container:GetChildren() do
		if child:IsA("Frame") and not active[child.Name] then
			child:Destroy()
		end
	end

	local rowH = if UITheme.GetPreferredPlatform() == "Mobile" then 50 else 30
	local visibleCount = math.clamp(#sorted, 1, 6)
	local headerH = 54
	local padBottom = 10
	local scrollH = visibleCount * rowH
	container.Size = UDim2.new(1, -16, 0, scrollH)
	container.CanvasSize = UDim2.fromOffset(0, #sorted * rowH)
	panel.Size = UDim2.fromOffset(UITheme.HudLayout.BoardWidth, headerH + scrollH + padBottom)
	updateLeaderboardVisibility()

	for idx, row in sorted do
		local isLocal = (row.UserId == localPlayer.UserId)

		local player = Players:GetPlayerByUserId(row.UserId)
		local vip = player ~= nil and player:GetAttribute("VIPStatus") ~= nil
		local nameColor = if vip then vipGold else UITheme.Colors.White
		local existing = container:FindFirstChild(`Row_{row.UserId}`)
		if existing and existing:GetAttribute("VIP") ~= vip then
			existing:Destroy()
			existing = nil
		end
		if existing and existing:IsA("Frame") then
			existing.LayoutOrder = idx
			existing.RangeLbl.Text = NumberFormat.Abbreviate(row.Range)
			existing.EarningLbl.Text = NumberFormat.CashPerSec(row.Earning)
			existing.NameLbl.Text = row.DisplayName
			continue
		end
		local rowFrame = Instance.new("Frame")
		rowFrame.Name = `Row_{row.UserId}`
		rowFrame:SetAttribute("VIP", vip)
		rowFrame.LayoutOrder = idx
		rowFrame.Size = UDim2.new(1, 0, 0, rowH)
		rowFrame.BackgroundColor3 = if isLocal then Color3.fromRGB(56, 189, 248) else Color3.new(0, 0, 0)
		rowFrame.BackgroundTransparency = if isLocal then 0.84 else 1
		rowFrame.BorderSizePixel = 0
		rowFrame.Parent = container

		if isLocal then
			UITheme.AddCorner(rowFrame, 6)
		end

		-- Subtle horizontal divider line between rows (matching reference screenshot 2)
		if idx > 1 then
			local divider = Instance.new("Frame")
			divider.Name = "Divider"
			divider.Size = UDim2.new(1, -4, 0, 1)
			divider.Position = UDim2.fromOffset(2, 0)
			divider.BackgroundColor3 = Color3.fromRGB(220, 232, 255)
			divider.BackgroundTransparency = 0.84
			divider.BorderSizePixel = 0
			divider.Parent = rowFrame
		end

		local nameLbl =
			UITheme.CreateChunkyLabel(rowFrame, "NameLbl", row.DisplayName, nameColor, UITheme.Colors.NearBlack, 2.0)
		if vip then
			UITheme.PlaceIcon(rowFrame, "robux_vip_crown", 22, 16, rowH / 2)
		end
		nameLbl.Size = UDim2.new(0.47, if vip then -32 else -8, 1, -4)
		nameLbl.Position = UDim2.fromOffset(if vip then 30 else 6, 2)
		nameLbl.TextScaled = false
		nameLbl.TextSize = 15
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		do
			local hit = Instance.new("TextButton")
			hit.Name = "ViewProfile"
			hit.Size = UDim2.fromScale(1, 1)
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.ZIndex = 5
			hit.Parent = rowFrame
			hit.MouseEnter:Connect(function()
				if not vip then
					nameLbl.TextColor3 = Color3.fromRGB(108, 219, 255)
				end
			end)
			hit.MouseLeave:Connect(function()
				nameLbl.TextColor3 = nameColor
			end)
			hit.Activated:Connect(function()
				for _, current in latestRows do
					if current.UserId == row.UserId then
						showProfile(current)
						break
					end
				end
			end)
		end

		local rangeLbl = UITheme.CreateChunkyLabel(
			rowFrame,
			"RangeLbl",
			NumberFormat.Abbreviate(row.Range),
			UITheme.Colors.White,
			UITheme.Colors.NearBlack,
			2.0
		)
		rangeLbl.Size = UDim2.new(0.23, 0, 1, -4)
		rangeLbl.Position = UDim2.new(0.47, 0, 0, 2)
		rangeLbl.TextScaled = false
		rangeLbl.TextSize = 15
		rangeLbl.TextXAlignment = Enum.TextXAlignment.Center

		local earnLbl = UITheme.CreateChunkyLabel(
			rowFrame,
			"EarningLbl",
			NumberFormat.CashPerSec(row.Earning),
			UITheme.Colors.GreenLight,
			UITheme.Colors.NearBlack,
			2.0
		)
		earnLbl.Size = UDim2.new(0.30, -6, 1, -4)
		earnLbl.Position = UDim2.new(0.70, 0, 0, 2)
		earnLbl.TextScaled = false
		earnLbl.TextSize = 15
		earnLbl.TextXAlignment = Enum.TextXAlignment.Right
	end
end

local function buildLeaderboardUI()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SocialLeaderboardUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 12
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	maid:GiveTask(gui)
	setupVIPAnnouncements(gui)
	maid:Connect(Players.PlayerRemoving, function(player: Player)
		if player == selectedPlayer then
			closeProfile()
		end
	end)

	UITheme.AttachResponsiveScale(gui, Vector2.new(1056, 740))
	local root = Instance.new("Frame")
	root.Name = "SocialRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui

	-- Dark translucent Leaderboard panel (tucked cleanly below TopRightButtons!)
	local panel = Instance.new("Frame")
	panel.Name = "LeaderboardPanel"
	panel.Size = UDim2.fromOffset(UITheme.HudLayout.BoardWidth, 118)
	panel.Position = UDim2.new(1, -UITheme.HudLayout.RightInset, 0, UITheme.HudLayout.BoardY)
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.BackgroundColor3 = UITheme.Colors.NavyBody
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Parent = root
	lbPanel = panel

	UITheme.AddCorner(panel, 14)
	local pStroke = UITheme.AddStroke(panel, Color3.fromRGB(110, 134, 184), 2.2, Enum.ApplyStrokeMode.Border)
	pStroke.Transparency = 0.42

	local pScale = Instance.new("UIScale")
	pScale.Scale = 1
	pScale.Parent = panel

	-- Subtle top gloss strip
	local gloss = Instance.new("Frame")
	gloss.Name = "TopGloss"
	gloss.Size = UDim2.new(1, -8, 0, 24)
	gloss.Position = UDim2.fromOffset(4, 3)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.90
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 1
	gloss.Parent = panel
	UITheme.AddCorner(gloss, 10)

	-- Close 'X' button at TOP-LEFT (exact match to reference screenshot 2!)
	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseBtn"
	closeBtn.Size = UDim2.fromOffset(24, 24)
	closeBtn.Position = UDim2.fromOffset(8, 5)
	closeBtn.BackgroundColor3 = Color3.fromRGB(36, 44, 68)
	closeBtn.BackgroundTransparency = 0.45
	closeBtn.BorderSizePixel = 0
	closeBtn.AutoButtonColor = false
	closeBtn.Font = UITheme.FontBold
	closeBtn.Text = "X"
	closeBtn.TextColor3 = UITheme.Colors.White
	closeBtn.TextSize = 15
	closeBtn.ZIndex = 5
	closeBtn.Parent = panel
	UITheme.AddCorner(closeBtn, 7)
	UITheme.AddStroke(closeBtn, UITheme.Colors.NearBlack, 1.8, Enum.ApplyStrokeMode.Contextual)

	local closeScale = Instance.new("UIScale")
	closeScale.Parent = closeBtn
	closeBtn.MouseEnter:Connect(function()
		onHover()
		closeBtn.BackgroundTransparency = 0.15
		TweenService:Create(closeScale, TweenInfo.new(0.1), { Scale = 1.1 }):Play()
	end)
	closeBtn.MouseLeave:Connect(function()
		closeBtn.BackgroundTransparency = 0.45
		TweenService:Create(closeScale, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	closeBtn.Activated:Connect(function()
		onClick()
		setLeaderboardExpanded(false)
	end)

	-- Column Headers: People | Range | Earning
	local headerRow = Instance.new("Frame")
	headerRow.Name = "HeaderRow"
	headerRow.Size = UDim2.new(1, -16, 0, 22)
	headerRow.Position = UDim2.fromOffset(8, 28)
	headerRow.BackgroundTransparency = 1
	headerRow.ZIndex = 3
	headerRow.Parent = panel

	local hPeople = UITheme.CreateChunkyLabel(
		headerRow,
		"ColPeople",
		"People",
		Color3.fromRGB(196, 214, 244),
		UITheme.Colors.NearBlack,
		1.8
	)
	hPeople.Size = UDim2.new(0.47, -8, 1, 0)
	hPeople.Position = UDim2.fromOffset(6, 0)
	hPeople.TextScaled = false
	hPeople.TextSize = 14
	hPeople.TextXAlignment = Enum.TextXAlignment.Left

	local hRange = UITheme.CreateChunkyLabel(
		headerRow,
		"ColRange",
		"Range",
		Color3.fromRGB(196, 214, 244),
		UITheme.Colors.NearBlack,
		1.8
	)
	hRange.Size = UDim2.fromScale(0.23, 1)
	hRange.Position = UDim2.fromScale(0.47, 0)
	hRange.TextScaled = false
	hRange.TextSize = 14
	hRange.TextXAlignment = Enum.TextXAlignment.Center

	local hEarning = UITheme.CreateChunkyLabel(
		headerRow,
		"ColEarning",
		"Earning",
		Color3.fromRGB(196, 214, 244),
		UITheme.Colors.NearBlack,
		1.8
	)
	hEarning.Size = UDim2.new(0.30, -6, 1, 0)
	hEarning.Position = UDim2.fromScale(0.70, 0)
	hEarning.TextScaled = false
	hEarning.TextSize = 14
	hEarning.TextXAlignment = Enum.TextXAlignment.Right

	-- Header bottom divider
	local headerDiv = Instance.new("Frame")
	headerDiv.Name = "HeaderDivider"
	headerDiv.Size = UDim2.new(1, -16, 0, 1)
	headerDiv.Position = UDim2.fromOffset(8, 51)
	headerDiv.BackgroundColor3 = Color3.fromRGB(220, 234, 255)
	headerDiv.BackgroundTransparency = 0.72
	headerDiv.BorderSizePixel = 0
	headerDiv.ZIndex = 3
	headerDiv.Parent = panel

	-- Scrollable player rows
	local rowsScroll = Instance.new("ScrollingFrame")
	rowsScroll.Name = "Rows"
	rowsScroll.Size = UDim2.new(1, -16, 0, 30)
	rowsScroll.Position = UDim2.fromOffset(8, 54)
	rowsScroll.BackgroundTransparency = 1
	rowsScroll.BorderSizePixel = 0
	rowsScroll.ScrollBarThickness = 4
	rowsScroll.ScrollBarImageColor3 = Color3.fromRGB(160, 186, 232)
	rowsScroll.CanvasSize = UDim2.fromOffset(0, 30)
	rowsScroll.ZIndex = 3
	rowsScroll.Parent = panel
	lbRowsContainer = rowsScroll

	local rowsLayout = Instance.new("UIListLayout")
	rowsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowsLayout.Padding = UDim.new(0, 0)
	rowsLayout.Parent = rowsScroll

	-- Compact collapsed toggle pill (shown when user closes leaderboard with X)
	local collapsedBtn = Instance.new("TextButton")
	collapsedBtn.Name = "LeaderboardCollapsedBtn"
	collapsedBtn.Size = UDim2.fromOffset(184, 46)
	collapsedBtn.Position = UDim2.new(1, -UITheme.HudLayout.RightInset, 0, UITheme.HudLayout.BoardY)
	collapsedBtn.AnchorPoint = Vector2.new(1, 0)
	collapsedBtn.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
	collapsedBtn.BackgroundTransparency = 0.24
	collapsedBtn.BorderSizePixel = 0
	collapsedBtn.AutoButtonColor = false
	collapsedBtn.Text = ""
	collapsedBtn.Visible = false
	collapsedBtn.Parent = root
	lbCollapsedBtn = collapsedBtn

	UITheme.AddCorner(collapsedBtn, 11)
	local cStroke = UITheme.AddStroke(collapsedBtn, Color3.fromRGB(110, 134, 184), 2, Enum.ApplyStrokeMode.Border)
	cStroke.Transparency = 0.35

	local cScale = Instance.new("UIScale")
	cScale.Parent = collapsedBtn

	local cLbl = UITheme.CreateChunkyLabel(
		collapsedBtn,
		"Label",
		"LEADERBOARD v",
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.0
	)
	cLbl.Size = UDim2.fromScale(0.92, 0.80)
	cLbl.Position = UDim2.fromScale(0.5, 0.5)
	cLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	cLbl.TextScaled = false
	cLbl.TextSize = 14

	collapsedBtn.MouseEnter:Connect(function()
		onHover()
		TweenService:Create(cScale, TweenInfo.new(0.1), { Scale = 1.05 }):Play()
	end)
	collapsedBtn.MouseLeave:Connect(function()
		TweenService:Create(cScale, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	collapsedBtn.Activated:Connect(function()
		onClick()
		setLeaderboardExpanded(true)
	end)
end

-- =============================================================================
-- 2. CIRCULAR AVATAR HEADSHOT + NAME + LIVE $/s OVER EACH PLAYER'S PLOT
-- =============================================================================

local function getViewOthersSetting(): boolean
	local data = StateController:GetData()
	if data and data.Settings then
		return data.Settings.ViewOthersMonsters ~= false
	end
	return true
end

local function loadHeadshotAsync(userId: number, imgLabel: ImageLabel)
	if userId <= 0 then
		imgLabel.Image = ""
		return
	end
	local cached = thumbnailCache[userId]
	if cached then
		imgLabel.Image = cached
		return
	end
	if thumbnailLoading[userId] then
		-- Apply quick rbxthumb placeholder while async call finishes
		imgLabel.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
		return
	end

	thumbnailLoading[userId] = true
	imgLabel.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`

	task.spawn(function()
		local ok, content, isReady = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		thumbnailLoading[userId] = nil
		if ok and typeof(content) == "string" and content ~= "" and isReady then
			thumbnailCache[userId] = content
			for _, refs in pairs(plotBadges) do
				if refs.LastUserId == userId and refs.AvatarImage.Parent then
					refs.AvatarImage.Image = content
				end
			end
		end
	end)
end

local function destroyPlotBadge(plot: Model)
	local existing = plotBadges[plot]
	if existing then
		if existing.Billboard.Parent then
			existing.Billboard:Destroy()
		end
		plotBadges[plot] = nil
	end
end

local function ensurePlotBadge(plot: Model, adornee: BasePart): PlotBadgeRefs
	local existing = plotBadges[plot]
	if existing and existing.Billboard.Parent then
		return existing
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "PlotOwnerAvatarBadge"
	bb.Adornee = adornee
	bb.Size = UDim2.fromOffset(152, 130)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 7.6, 0)
	bb.MaxDistance = 240
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ClipsDescendants = false
	bb.Parent = adornee

	-- Player Name above circular avatar (matching screenshots 1 & 5)
	local nameLbl = UITheme.CreateChunkyLabel(bb, "OwnerName", "", UITheme.Colors.White, UITheme.Colors.NearBlack, 2.8)
	nameLbl.Size = UDim2.new(1, 0, 0, 24)
	nameLbl.Position = UDim2.fromOffset(0, 0)
	nameLbl.TextScaled = true
	nameLbl.ZIndex = 3

	-- Circular Avatar Headshot frame with vibrant green ring
	local ringFrame = Instance.new("Frame")
	ringFrame.Name = "AvatarRing"
	ringFrame.Size = UDim2.fromOffset(74, 74)
	ringFrame.Position = UDim2.new(0.5, 0, 0, 26)
	ringFrame.AnchorPoint = Vector2.new(0.5, 0)
	ringFrame.BackgroundColor3 = Color3.fromRGB(22, 32, 56)
	ringFrame.BorderSizePixel = 0
	ringFrame.ZIndex = 2
	ringFrame.Parent = bb
	UITheme.AddCorner(ringFrame, 37)
	UITheme.AddStroke(ringFrame, Color3.fromRGB(72, 240, 108), 3.8, Enum.ApplyStrokeMode.Border)

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "Headshot"
	avatarImg.Size = UDim2.fromScale(1, 1)
	avatarImg.BackgroundTransparency = 1
	avatarImg.ScaleType = Enum.ScaleType.Crop
	avatarImg.ZIndex = 3
	avatarImg.Parent = ringFrame
	UITheme.AddCorner(avatarImg, 37)

	-- Live $/s in vibrant green right across the bottom of the ring (like screenshot 1 & 5)
	local incomeLbl =
		UITheme.CreateChunkyLabel(bb, "LiveIncome", "$0/s", UITheme.Colors.GreenLight, UITheme.Colors.NearBlack, 3.0)
	incomeLbl.Size = UDim2.new(1, 0, 0, 28)
	incomeLbl.Position = UDim2.new(0.5, 0, 0, 92)
	incomeLbl.AnchorPoint = Vector2.new(0.5, 0)
	incomeLbl.TextScaled = true
	incomeLbl.ZIndex = 4

	local refs: PlotBadgeRefs = {
		Billboard = bb,
		NameLabel = nameLbl,
		AvatarImage = avatarImg,
		IncomeLabel = incomeLbl,
		LastUserId = 0,
	}
	plotBadges[plot] = refs
	return refs
end

local function resolveOwnerName(plot: Model, ownerUserId: number): string
	local attrName = plot:GetAttribute("OwnerName")
	if typeof(attrName) == "string" and attrName ~= "" then
		return attrName
	end
	local plr = Players:GetPlayerByUserId(ownerUserId)
	if plr then
		return plr.DisplayName
	end
	return `Player_{ownerUserId}`
end

local function refreshSinglePlotBadge(plot: Model)
	local signPart = plot:FindFirstChild("OwnerSign")
	local legacySign = if signPart then signPart:FindFirstChild("WorldSign") else nil

	local ownerUserId = tonumber(plot:GetAttribute("OwnerUserId")) or 0
	if ownerUserId <= 0 then
		destroyPlotBadge(plot)
		if legacySign and legacySign:IsA("BillboardGui") then
			legacySign.Enabled = true
		end
		return
	end

	local isMyPlot = (ownerUserId == localPlayer.UserId)
	local viewOthers = getViewOthersSetting()
	local shouldShow = isMyPlot or viewOthers

	if not (signPart and signPart:IsA("BasePart")) then
		destroyPlotBadge(plot)
		return
	end

	-- Hide legacy text-only WorldSign on owned plots so the circular Avatar + Name + $/s badge reads cleanly!
	if legacySign and legacySign:IsA("BillboardGui") then
		legacySign.Enabled = false
	end

	if not shouldShow then
		local existing = plotBadges[plot]
		if existing then
			existing.Billboard.Enabled = false
		end
		return
	end

	local refs = ensurePlotBadge(plot, signPart)
	refs.Billboard.Enabled = true
	refs.NameLabel.Text = resolveOwnerName(plot, ownerUserId)

	local income = tonumber(plot:GetAttribute("PlotIncomePerSec")) or 0
	if isMyPlot then
		local mults = StateController:GetMultipliers()
		if mults.PlotIncomePerSec > 0 or income == 0 then
			income = mults.PlotIncomePerSec
		end
	end
	refs.IncomeLabel.Text = NumberFormat.CashPerSec(income)

	if refs.LastUserId ~= ownerUserId then
		refs.LastUserId = ownerUserId
		loadHeadshotAsync(ownerUserId, refs.AvatarImage)
	end
end

local function refreshAllPlotBadges()
	local lobby = Workspace:FindFirstChild("Lobby")
	local plots = lobby and lobby:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, child in plots:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, 1, 5) == "Plot_" then
			refreshSinglePlotBadge(child)
		end
	end
end

local function watchPlotsForBadges()
	task.spawn(function()
		local lobby = Workspace:WaitForChild("Lobby", 15)
		local plots = lobby and lobby:WaitForChild("Plots", 15)
		if not plots then
			return
		end

		local function bindPlot(inst: Instance)
			if inst:IsA("Model") and string.sub(inst.Name, 1, 5) == "Plot_" then
				refreshSinglePlotBadge(inst)
				maid:Connect(inst:GetAttributeChangedSignal("OwnerUserId"), function()
					refreshSinglePlotBadge(inst)
				end)
				maid:Connect(inst:GetAttributeChangedSignal("OwnerName"), function()
					refreshSinglePlotBadge(inst)
				end)
				maid:Connect(inst:GetAttributeChangedSignal("PlotIncomePerSec"), function()
					refreshSinglePlotBadge(inst)
				end)
			end
		end

		for _, child in plots:GetChildren() do
			bindPlot(child)
		end
		maid:Connect(plots.ChildAdded, bindPlot)
	end)
end

-- =============================================================================
-- LIFECYCLE
-- =============================================================================

function SocialUIController:Init()
	disableDefaultPlayerList()
	buildLeaderboardUI()
	updateLeaderboardVisibility()
end

function SocialUIController:Start()
	local reg = RemotesRegistry.Get()

	-- Live server leaderboard updates every ~2.5s + join/leave
	maid:Connect(reg.Events.LeaderboardSync.OnClientEvent, function(rows: any)
		if typeof(rows) == "table" then
			renderLeaderboardRows(rows :: { LeaderboardRow })
		end
	end)

	-- Keep local player's row & plot badges responsive on local data/setting changes
	maid:GiveTask(StateController.DataChanged:Connect(function()
		if #latestRows == 0 then
			renderLeaderboardRows(buildFallbackRows())
		else
			local data = StateController:GetData()
			local mults = StateController:GetMultipliers()
			if data then
				local updated = false
				for _, r in latestRows do
					if r.UserId == localPlayer.UserId then
						r.Range = math.floor(data.Range + 0.5)
						r.Earning = mults.PlotIncomePerSec
						updated = true
						break
					end
				end
				if updated then
					renderLeaderboardRows(latestRows)
				end
			end
		end
		refreshAllPlotBadges()
	end))

	maid:GiveTask(StateController.HUDVisibilityChanged:Connect(function(visible: boolean)
		hudVisible = visible
		updateLeaderboardVisibility()
	end))

	-- Tab key toggles collapsible leaderboard (matching standard Roblox leaderboard UX)
	maid:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Tab and hudVisible then
			onClick()
			setLeaderboardExpanded(not lbExpanded)
		end
	end)

	-- Initial population before first server tick arrives
	renderLeaderboardRows(buildFallbackRows())
	watchPlotsForBadges()
end

return SocialUIController
