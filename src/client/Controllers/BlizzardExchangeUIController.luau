--!strict

-- BlizzardExchangeUIController: Blizzard Exchange shop modal in the lobby.
-- Triggered via ProximityPrompt on "OpenBlizzardExchangeStation"; server validates all purchases.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Maid = require(Shared:WaitForChild("Maid"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))

local localPlayer = Players.LocalPlayer

local BlizzardExchangeUIController = {
	Name = "BlizzardExchangeUIController",
}

local maid = Maid.new()
local screenGui: ScreenGui? = nil
local panelFrame: Frame? = nil
local balanceLbl: TextLabel? = nil
local itemButtons: { [string]: { Button: TextButton, Label: TextLabel, Description: TextLabel } } = {}
local isOpen = false
local busy = false

local function refreshUI()
	local data = StateController:GetData()
	local gems = if data and data.Currencies then (data.Currencies.BlizzardGems or 0) else 0
	local owned = if data and data.OwnedBlizzardItems then data.OwnedBlizzardItems else {}
	local ownedWeapons = if data and data.OwnedWeapons then data.OwnedWeapons else {}

	if balanceLbl then
		balanceLbl.Text = `{NumberFormat.Abbreviate(gems)} Blizzard Gems`
	end

	for _, item in BlizzardConfig.ExchangeItems do
		local entry = itemButtons[item.Id]
		if entry then
			local isOwned = (item.OneTime == true and owned[item.Id] == true)
				or (item.Kind == "FrostWeapon" and item.WeaponId ~= nil and ownedWeapons[item.WeaponId] == true)
			local level = if data then math.clamp(data.BlizzardDiceUpgrades or 0, 0, 15) else 0
			if item.Kind == "DiceUpgrade" then
				entry.Description.Text = string.format("+1%% per level • Current +%d%% / 15%%", level)
			end
			entry.Button.Interactable = not (item.Kind == "DiceUpgrade" and level >= 15)
				and (not isOwned or item.Kind == "FrostTrail")
			if item.Kind == "DiceUpgrade" and level >= 15 then
				entry.Label.Text = "MAX"
			elseif isOwned then
				entry.Label.Text = if item.Kind == "FrostTrail" and data
					then (if data.Index.EquippedTrail == item.TrailId then "REMOVE" else "EQUIP")
					else "OWNED"
				entry.Button.BackgroundColor3 = Color3.fromRGB(64, 82, 108)
				entry.Button.AutoButtonColor = false
			elseif gems >= item.Cost then
				entry.Label.Text = `{NumberFormat.Abbreviate(item.Cost)}`
				entry.Button.BackgroundColor3 = Color3.fromRGB(46, 186, 232)
				entry.Button.AutoButtonColor = true
			else
				entry.Label.Text = `{NumberFormat.Abbreviate(item.Cost)}`
				entry.Button.BackgroundColor3 = Color3.fromRGB(78, 86, 108)
				entry.Button.AutoButtonColor = true
			end
		end
	end
end

local function setOpen(open: boolean)
	isOpen = open
	if screenGui then
		screenGui.Enabled = open
	end
	if open then
		refreshUI()
		if panelFrame then
			UITheme.AnimateModalOpen(panelFrame)
		end
	end
end

local function buildUI()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "BlizzardExchangeGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 35
	gui.Enabled = false
	gui.Parent = playerGui
	screenGui = gui
	UITheme.AttachResponsiveScale(gui, Vector2.new(690, 550))
	maid:GiveTask(gui)

	local backdrop = Instance.new("TextButton")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(6, 12, 24)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Parent = gui
	backdrop.MouseButton1Click:Connect(function()
		setOpen(false)
	end)

	local panel = Instance.new("Frame")
	panel.Name = "ExchangePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(620, 470)
	panel.BackgroundColor3 = UITheme.Colors.White
	UITheme.AddGradient(panel, UITheme.Colors.NavyCard, UITheme.Colors.NavyBody, 90)
	UITheme.AddPanelPolish(panel, 16, false)
	panel.Parent = gui
	panelFrame = panel

	-- Scale is created on open.
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
	local pStroke = Instance.new("UIStroke")
	pStroke.Parent = panel
	pStroke.Color = Color3.fromRGB(105, 232, 255)
	pStroke.Thickness = 4

	-- Header
	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -110, 0, 42)
	header.Position = UDim2.fromOffset(66, 12)
	header.Size = UDim2.new(1, -144, 0, 42)
	UITheme.PlaceIcon(panel, "blizzard", 44, 35, 32)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.FredokaOne
	header.Text = "BLIZZARD EXCHANGE"
	header.TextColor3 = Color3.fromRGB(235, 250, 255)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextScaled = true
	header.Parent = panel
	Instance.new("UIStroke", header).Thickness = 3

	local bal = Instance.new("TextLabel")
	bal.Size = UDim2.new(1, -40, 0, 26)
	bal.Position = UDim2.fromOffset(48, 56)
	UITheme.PlaceIcon(panel, "frost_gem", 28, 30, 69)
	bal.BackgroundTransparency = 1
	bal.Font = Enum.Font.FredokaOne
	bal.Text = "0 Blizzard Gems"
	bal.TextColor3 = Color3.fromRGB(128, 236, 255)
	bal.TextXAlignment = Enum.TextXAlignment.Left
	bal.TextScaled = true
	bal.Parent = panel
	Instance.new("UIStroke", bal).Thickness = 2
	balanceLbl = bal

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -14, 0, 14)
	closeBtn.Size = UDim2.fromOffset(42, 42)
	closeBtn.BackgroundColor3 = Color3.fromRGB(224, 68, 86)
	closeBtn.Font = Enum.Font.FredokaOne
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.TextScaled = true
	closeBtn.Parent = panel
	UITheme.AttachButtonFeedback(closeBtn)
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", closeBtn).Thickness = 3
	closeBtn.MouseButton1Click:Connect(function()
		setOpen(false)
	end)

	-- Scrollable items list
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(18, 92)
	scroll.Size = UDim2.new(1, -36, 1, -110)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Parent = scroll
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder

	for _, item in BlizzardConfig.ExchangeItems do
		local row = Instance.new("Frame")
		row.Name = item.Id
		row.LayoutOrder = item.Order
		row.Size = UDim2.new(1, -8, 0, 62)
		local accent = if item.OneTime then UITheme.Colors.GoldLight else UITheme.Colors.CyanLight
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		UITheme.AddGradient(row, UITheme.Colors.NavyCard:Lerp(accent, 0.12), UITheme.Colors.NavyDeep, 90)
		local badges = {
			BoostMoney = "cash",
			BoostTrain = "range_power",
			DiceUpgrade = "dice_gold_v2",
			FrostWeapon = "slash",
			FrostTrail = "blizzard",
		}
		UITheme.PlaceIcon(row, badges[item.Kind], 44, 34, 31)
		row.Parent = scroll
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 12)
		local rStroke = Instance.new("UIStroke")
		rStroke.Parent = row
		rStroke.Color = accent:Lerp(UITheme.Colors.NavyCard, 0.35)
		rStroke.Thickness = 2

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Position = UDim2.fromOffset(66, 5)
		nameLbl.Size = UDim2.new(1, -220, 0, 26)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = item.Name
		nameLbl.TextColor3 = Color3.new(1, 1, 1)
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextScaled = true
		nameLbl.Parent = row
		Instance.new("UIStroke", nameLbl).Thickness = 2

		local descLbl = Instance.new("TextLabel")
		descLbl.Position = UDim2.fromOffset(66, 33)
		descLbl.Size = UDim2.new(1, -220, 0, 22)
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.FredokaOne
		descLbl.Text = item.Description
		descLbl.TextColor3 = Color3.fromRGB(168, 212, 242)
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextScaled = true
		descLbl.Parent = row
		Instance.new("UIStroke", descLbl).Thickness = 1.5

		local buyBtn = Instance.new("TextButton")
		buyBtn.AnchorPoint = Vector2.new(1, 0.5)
		buyBtn.Position = UDim2.new(1, -12, 0.5, 0)
		buyBtn.Size = UDim2.fromOffset(132, 44)
		buyBtn.BackgroundColor3 = Color3.fromRGB(46, 186, 232)
		buyBtn.Text = ""
		buyBtn.Parent = row
		Instance.new("UICorner", buyBtn).CornerRadius = UDim.new(0, 12)
		local bStroke = Instance.new("UIStroke")
		bStroke.Parent = buyBtn
		bStroke.Color = Color3.fromRGB(12, 28, 56)
		bStroke.Thickness = 3

		UITheme.AttachButtonFeedback(buyBtn)
		UITheme.AddGradient(buyBtn, Color3.new(1, 1, 1), Color3.fromRGB(155, 195, 236), 90)
		local bLbl = Instance.new("TextLabel")
		UITheme.PlaceIcon(buyBtn, "frost_gem", 30, 19, 22)
		bLbl.Size = UDim2.new(1, -38, 1, 0)
		bLbl.Position = UDim2.fromOffset(34, 0)
		bLbl.BackgroundTransparency = 1
		bLbl.Font = Enum.Font.FredokaOne
		bLbl.Text = `{NumberFormat.Abbreviate(item.Cost)}`
		bLbl.TextColor3 = Color3.new(1, 1, 1)
		bLbl.TextScaled = true
		bLbl.Parent = buyBtn
		Instance.new("UIStroke", bLbl).Thickness = 2

		buyBtn.MouseButton1Click:Connect(function()
			if busy then
				return
			end
			busy = true
			local ok, res = pcall(function()
				return RemotesRegistry.Get().Functions.BuyBlizzardExchangeItem:InvokeServer(item.Id)
			end)
			busy = false
			if ok and typeof(res) == "table" and not res.Success and typeof(res.Message) == "string" then
				StateController.ToastReceived:Fire(res.Message, Color3.fromRGB(255, 120, 120))
			end
			refreshUI()
		end)

		itemButtons[item.Id] = { Button = buyBtn, Label = bLbl, Description = descLbl }
	end
end

local function bindStation(inst: Instance)
	local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		maid:Connect(prompt.Triggered, function()
			setOpen(true)
		end)
	end
end

function BlizzardExchangeUIController:Open()
	setOpen(true)
end

function BlizzardExchangeUIController:Init()
	buildUI()
end

function BlizzardExchangeUIController:Start()
	maid:GiveTask(StateController.DataChanged:Connect(function()
		if isOpen then
			refreshUI()
		end
	end))

	for _, inst in CollectionService:GetTagged("OpenBlizzardExchangeStation") do
		bindStation(inst)
	end
	maid:Connect(CollectionService:GetInstanceAddedSignal("OpenBlizzardExchangeStation"), bindStation)
end

return BlizzardExchangeUIController
