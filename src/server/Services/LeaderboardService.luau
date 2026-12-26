--!strict

-- LeaderboardService: Populates and live-updates the 3 in-world Lobby Leaderboards:
--   1. MostMonstersBoard   — Total Monsters Owned (or caught)
--   2. TopMoneyBoard      — Highest Cash Balance
--   3. LuckiestMonsterBoard — Highest Combined Monster Multiplier (Size * Mutation)
-- Uses OrderedDataStore when available (with pcall + Studio fallback) and merges live
-- online players so rankings are always immediate and accurate.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SizesConfig = require(Config:WaitForChild("Sizes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local LeaderboardService = {
	Name = "LeaderboardService",
}

type BoardId = "MostMonsters" | "TopMoney" | "LuckiestMonster"

type RankedRow = {
	UserId: number,
	Name: string,
	Value: number,
	Formatted: string,
}

local BOARD_CONFIGS: { { Id: BoardId, ModelName: string, StoreName: string, MaxRows: number } } = {
	{
		Id = "MostMonsters",
		ModelName = "MostMonstersBoard",
		StoreName = "FrostbladeWilds_LB_MostAnimals_v2",
		MaxRows = 10,
	},
	{
		Id = "TopMoney",
		ModelName = "TopMoneyBoard",
		StoreName = "FrostbladeWilds_LB_TopMoney_v2",
		MaxRows = 10,
	},
	{
		Id = "LuckiestMonster",
		ModelName = "LuckiestMonsterBoard",
		StoreName = "FrostbladeWilds_LB_LuckiestAnimal_v2",
		MaxRows = 10,
	},
}

local RANK_COLORS = {
	[1] = Color3.fromRGB(250, 204, 21), -- Gold
	[2] = Color3.fromRGB(203, 213, 225), -- Silver
	[3] = Color3.fromRGB(234, 138, 72), -- Bronze
}

local orderedStores: { [BoardId]: OrderedDataStore? } = {}
local nameCache: { [number]: string } = {}
local serviceMaid = Maid.new()
local running = true

local function resolvePlayerName(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		nameCache[userId] = online.DisplayName
		return online.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(name) == "string" and name ~= "" then
		nameCache[userId] = name
		return name
	end
	return `Player_{userId}`
end

local function computeLuckiestScore(profile: DataService.PlayerData): number
	local best = 0
	for _, monster in profile.Monsters do
		local sz = SizesConfig.Get(monster.SizeId)
		local mut = SizesConfig.GetMutation(monster.MutationId)
		local mult = math.floor(sz.IncomeMult * mut.IncomeMult * 10 + 0.5) -- x10 fixed point for OrderedDataStore
		if mult > best then
			best = mult
		end
	end
	return best
end

local function formatBoardValue(boardId: BoardId, rawValue: number): string
	if boardId == "MostMonsters" then
		return `{NumberFormat.Abbreviate(rawValue)}`
	elseif boardId == "TopMoney" then
		return NumberFormat.Cash(rawValue)
	else
		local actualMult = rawValue / 10
		if actualMult <= 0 then
			return "x1"
		elseif actualMult >= 1000 then
			return `x{NumberFormat.Abbreviate(actualMult)}`
		elseif actualMult == math.floor(actualMult) then
			return `x{math.floor(actualMult)}`
		else
			return string.format("x%.1f", actualMult)
		end
	end
end

local function getLivePlayerMetric(boardId: BoardId, profile: DataService.PlayerData): number
	if boardId == "MostMonsters" then
		return #profile.Monsters
	elseif boardId == "TopMoney" then
		return math.max(0, math.floor(profile.Currencies.Cash))
	else
		return computeLuckiestScore(profile)
	end
end

local function buildRankedRows(boardId: BoardId, maxRows: number): { RankedRow }
	local byUser: { [number]: RankedRow } = {}

	-- 1. Pull top entries from OrderedDataStore if available
	local ods = orderedStores[boardId]
	if ods then
		local ok, pages = pcall(function()
			return ods:GetSortedAsync(false, maxRows)
		end)
		if ok and pages then
			local okPage, entries = pcall(function()
				return pages:GetCurrentPage()
			end)
			if okPage and typeof(entries) == "table" then
				for _, entry in entries do
					local uid = tonumber(entry.key)
					local val = tonumber(entry.value) or 0
					if uid and val > 0 then
						byUser[uid] = {
							UserId = uid,
							Name = resolvePlayerName(uid),
							Value = val,
							Formatted = formatBoardValue(boardId, val),
						}
					end
				end
			end
		end
	end

	-- 2. Merge live online players so scores update immediately (also powers Studio offline mode)
	for _, player in Players:GetPlayers() do
		local profile = DataService:GetProfile(player)
		if profile then
			local val = getLivePlayerMetric(boardId, profile)
			nameCache[player.UserId] = player.DisplayName
			local existing = byUser[player.UserId]
			if not existing or val >= existing.Value then
				byUser[player.UserId] = {
					UserId = player.UserId,
					Name = player.DisplayName,
					Value = val,
					Formatted = formatBoardValue(boardId, val),
				}
			end
		end
	end

	local rows: { RankedRow } = {}
	for _, row in pairs(byUser) do
		table.insert(rows, row)
	end
	table.sort(rows, function(a, b)
		if a.Value ~= b.Value then
			return a.Value > b.Value
		end
		return a.Name < b.Name
	end)

	if #rows > maxRows then
		local trimmed: { RankedRow } = {}
		for i = 1, maxRows do
			trimmed[i] = rows[i]
		end
		return trimmed
	end
	return rows
end

local function renderBoard(modelName: string, rows: { RankedRow })
	local lobby = Workspace:FindFirstChild("Lobby")
	local lbFolder = lobby and lobby:FindFirstChild("Leaderboards")
	local board = lbFolder and lbFolder:FindFirstChild(modelName)
	local screen = board and board:FindFirstChild("Screen")
	local gui = screen and screen:FindFirstChild("LeaderboardGui")
	local list = gui and gui:FindFirstChild("RowsContainer", true)
	if not list then
		return
	end

	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	if #rows == 0 then
		local empty = Instance.new("Frame")
		empty.Name = "EmptyRow"
		empty.Size = UDim2.new(1, 0, 0, 56)
		empty.BackgroundTransparency = 1
		empty.Parent = list

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.Text = "No rankings yet..."
		lbl.TextColor3 = Color3.fromRGB(168, 182, 206)
		lbl.TextScaled = true
		lbl.Parent = empty
		return
	end

	for rank, row in rows do
		local rankColor = RANK_COLORS[rank] or Color3.fromRGB(226, 232, 240)

		local item = Instance.new("Frame")
		item.Name = `Row_{rank}`
		item.Size = UDim2.new(1, 0, 0, 44)
		item.BackgroundColor3 = if rank <= 3
			then Color3.fromRGB(30, 38, 68)
			else if rank % 2 == 0 then Color3.fromRGB(22, 28, 52) else Color3.fromRGB(18, 22, 42)
		item.BorderSizePixel = 0
		item.LayoutOrder = rank
		item.Parent = list

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = item

		if rank <= 3 then
			local stroke = Instance.new("UIStroke")
			stroke.Color = rankColor
			stroke.Thickness = 2
			stroke.Parent = item
		end

		local rankLbl = Instance.new("TextLabel")
		rankLbl.Name = "Rank"
		rankLbl.Size = UDim2.fromScale(0.16, 0.84)
		rankLbl.Position = UDim2.fromScale(0.02, 0.5)
		rankLbl.AnchorPoint = Vector2.new(0, 0.5)
		rankLbl.BackgroundTransparency = 1
		rankLbl.Font = Enum.Font.FredokaOne
		rankLbl.Text = `#{rank}`
		rankLbl.TextColor3 = rankColor
		rankLbl.TextScaled = true
		rankLbl.TextXAlignment = Enum.TextXAlignment.Left
		rankLbl.Parent = item
		local rStroke = Instance.new("UIStroke")
		rStroke.Color = Color3.fromRGB(12, 16, 28)
		rStroke.Thickness = 2
		rStroke.Parent = rankLbl

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "PlayerName"
		nameLbl.Size = UDim2.fromScale(0.50, 0.80)
		nameLbl.Position = UDim2.fromScale(0.19, 0.5)
		nameLbl.AnchorPoint = Vector2.new(0, 0.5)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = row.Name
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.TextScaled = true
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = item
		local nStroke = Instance.new("UIStroke")
		nStroke.Color = Color3.fromRGB(12, 16, 28)
		nStroke.Thickness = 2
		nStroke.Parent = nameLbl

		local valLbl = Instance.new("TextLabel")
		valLbl.Name = "Value"
		valLbl.Size = UDim2.fromScale(0.28, 0.80)
		valLbl.Position = UDim2.fromScale(0.98, 0.5)
		valLbl.AnchorPoint = Vector2.new(1, 0.5)
		valLbl.BackgroundTransparency = 1
		valLbl.Font = Enum.Font.FredokaOne
		valLbl.Text = row.Formatted
		valLbl.TextColor3 = if rank == 1 then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(98, 242, 146)
		valLbl.TextScaled = true
		valLbl.TextXAlignment = Enum.TextXAlignment.Right
		valLbl.Parent = item
		local vStroke = Instance.new("UIStroke")
		vStroke.Color = Color3.fromRGB(12, 16, 28)
		vStroke.Thickness = 2
		vStroke.Parent = valLbl
	end
end

function LeaderboardService:SavePlayerScores(player: Player)
	local profile = DataService:GetProfile(player)
	if not profile or DataService:IsStudioFallback(profile) then
		return
	end
	for _, cfg in BOARD_CONFIGS do
		local ods = orderedStores[cfg.Id]
		if ods then
			local val = getLivePlayerMetric(cfg.Id, profile)
			if val > 0 then
				pcall(function()
					ods:SetAsync(tostring(player.UserId), val)
				end)
			end
		end
	end
end

function LeaderboardService:RefreshAllBoards()
	for _, cfg in BOARD_CONFIGS do
		local rows = buildRankedRows(cfg.Id, cfg.MaxRows)
		renderBoard(cfg.ModelName, rows)
	end
end

function LeaderboardService:Init()
	for _, cfg in BOARD_CONFIGS do
		local ok, ods = pcall(function()
			local name = if RunService:IsStudio() then "QA_A04_" .. cfg.StoreName else cfg.StoreName
			return DataStoreService:GetOrderedDataStore(name)
		end)
		if ok then
			orderedStores[cfg.Id] = ods
		else
			orderedStores[cfg.Id] = nil
		end
	end
end

function LeaderboardService:Start()
	serviceMaid:GiveTask(DataService.ProfileLoaded:Connect(function()
		task.defer(function()
			self:RefreshAllBoards()
		end)
	end))

	serviceMaid:GiveTask(DataService.ProfileReleasing:Connect(function(player: Player)
		self:SavePlayerScores(player)
	end))

	serviceMaid:Connect(Players.PlayerRemoving, function()
		task.defer(function()
			self:RefreshAllBoards()
		end)
	end)

	-- Initial paint
	task.defer(function()
		self:RefreshAllBoards()
	end)

	-- Refresh boards every 5 seconds; flush OrderedDataStore every 60 seconds
	task.spawn(function()
		local ticks = 0
		while running do
			task.wait(5)
			ticks += 1
			if ticks % 12 == 0 then
				for _, player in Players:GetPlayers() do
					task.spawn(function()
						self:SavePlayerScores(player)
					end)
				end
			end
			self:RefreshAllBoards()
		end
	end)

	game:BindToClose(function()
		running = false
	end)
end

return LeaderboardService
