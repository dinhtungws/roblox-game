--!strict
local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
if me.UserId ~= 11305868152 then
	return
end

local shop = require(storage:WaitForChild("Config"):WaitForChild("RobuxShop"))
local remote = storage:WaitForChild("AdminAction") :: RemoteFunction
local gui = Instance.new("ScreenGui")
gui.Name = "Admin"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 125
gui.Parent = me:WaitForChild("PlayerGui")

local navy = Color3.fromRGB(15, 23, 42)
local slate = Color3.fromRGB(44, 62, 89)
local teal = Color3.fromRGB(12, 109, 105)
local red = Color3.fromRGB(158, 47, 66)
local function round(obj: GuiObject)
	Instance.new("UICorner", obj).CornerRadius = UDim.new(0, 10)
end
local function button(parent: Instance, title: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 46)
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = title
	b.TextWrapped = true
	round(b)
	b.Parent = parent
	return b
end
local open = button(gui, "ADMIN", teal)
open.Size = UDim2.fromOffset(78, 44)
open.Position = UDim2.new(0.5, -39, 0, 4)
local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromScale(0.95, 0.96)
Instance.new("UISizeConstraint", frame).MaxSize = Vector2.new(416, 590)
frame.BackgroundColor3 = navy
frame.Visible = false
round(frame)
frame.Parent = gui

local target = me
local choose = button(frame, "", teal)
choose.Position = UDim2.fromOffset(10, 10)
choose.Size = UDim2.new(1, -72, 0, 46)
local close = button(frame, "×", slate)
close.Position = UDim2.new(1, -56, 0, 10)
close.Size = UDim2.fromOffset(46, 46)
local status = Instance.new("TextLabel")
status.Position = UDim2.fromOffset(10, 56)
status.Size = UDim2.new(1, -20, 0, 48)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(148, 233, 224)
status.TextWrapped = true
status.Font = Enum.Font.GothamMedium
status.TextSize = 14
status.Parent = frame

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 104)
list.Size = UDim2.new(1, -20, 1, -114)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Parent = list
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
local amount = Instance.new("TextBox")
amount.Size = UDim2.new(1, 0, 0, 48)
amount.BackgroundColor3 = Color3.fromRGB(223, 239, 255)
amount.TextColor3 = navy
amount.Font = Enum.Font.GothamBold
amount.TextSize = 16
amount.Text = "1"
amount.PlaceholderText = "Số lượng"
round(amount)

local busy = false
local function selectPlayer(player: Player)
	target = player
	choose.Text = "▾   @" .. target.Name
	status.Text = "Chạm tên để chọn người chơi trong máy chủ"
end
selectPlayer(me)
local function show(value: boolean)
	open.Visible = not value
	frame.Visible = value
end
open.Activated:Connect(function()
	show(true)
end)
close.Activated:Connect(function()
	show(false)
end)

local function overlay(): Frame
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = navy
	layer.ZIndex = 5
	layer.Active = true
	round(layer)
	layer.Parent = frame
	list.Visible = false
	choose.Visible = false
	close.Visible = false
	layer.Destroying:Once(function()
		list.Visible = true
		choose.Visible = true
		close.Visible = true
	end)
	return layer
end
choose.Activated:Connect(function()
	if busy then
		return
	end
	local layer = overlay()
	local cancel = button(layer, "Quay lại", slate)
	cancel.Activated:Connect(function()
		layer:Destroy()
	end)
	local picker = list:Clone()
	picker:ClearAllChildren()
	layout:Clone().Parent = picker
	picker.Position = UDim2.fromOffset(10, 56)
	picker.Size = UDim2.new(1, -20, 1, -66)
	picker.CanvasPosition = Vector2.zero
	picker.Visible = true
	picker.Parent = layer
	for _, player in Players:GetPlayers() do
		button(picker, "@" .. player.Name, if player == target then teal else slate).Activated:Connect(function()
			if player.Parent == Players then
				selectPlayer(player)
			end
			layer:Destroy()
		end)
	end
end)

local order = 0
local function row(obj: GuiObject)
	order += 1
	obj.LayoutOrder = order
	obj.Parent = list
end
local function action(key: string, title: string, arg: string?)
	local b = button(list, title, if key == "Kick" then red else slate)
	row(b)
	b.Activated:Connect(function()
		if busy then
			return
		end
		local recipient = target
		if recipient.Parent ~= Players then
			status.Text = "Người chơi đã rời máy chủ"
			return
		end
		local value = arg or amount.Text
		if
			not arg
			and (not value:match("^%d+$") or #value > 10 or (tonumber(value) or 0) < 1 or (tonumber(value) or 0) > 1e9)
		then
			status.Text = "Nhập số nguyên từ 1 đến 1.000.000.000"
			return
		end
		local layer = overlay()
		local info = status:Clone()
		info.Size = UDim2.new(1, -20, 1, -126)
		info.Position = UDim2.fromOffset(10, 8)
		info.Text = title .. (if arg then "" else " " .. value) .. "\n@" .. recipient.Name
		info.Parent = layer
		local ok = button(layer, "Xác nhận", if key == "Kick" then red else teal)
		ok.Position = UDim2.new(0, 0, 1, -106)
		local cancel = button(layer, "Hủy", slate)
		cancel.Position = UDim2.new(0, 0, 1, -52)
		cancel.Activated:Connect(function()
			layer:Destroy()
		end)
		ok.Activated:Once(function()
			busy = true
			layer:Destroy()
			status.Text = "Đang xử lý…"
			local success, message = pcall(function()
				return remote:InvokeServer(key, recipient.UserId, value)
			end)
			status.Text = if success and typeof(message) == "string"
				then message
				else "Chưa rõ kết quả. Kiểm tra trước khi thử lại."
			busy = false
		end)
	end)
end
local function header(text: string)
	local label = status:Clone()
	label.Text = text
	label.Size = UDim2.new(1, 0, 0, 32)
	row(label)
end
header("SĂN MYSTERY")
action("MysteryOnce", "Chắc chắn Mystery lượt tới", "")
action("MysteryOn", "Bật Mystery liên tục", "")
action("MysteryOff", "Tắt ép Mystery", "")
header("MỞ KHÓA")
action("Biomes", "Mở mọi biome bằng Range", "")
action("Weapons", "Mở tất cả vũ khí", "")
action("Slots", "Mở các ô trong trang trại", "")
action("Premium", "Mở Winter Pass Premium", "")
header("TẶNG QUYỀN LỢI TRONG GAME")
for _, item in shop.List do
	if item.Kind == "GamePass" then
		action("Pass", "Tặng " .. item.Title, item.Id)
	end
end
header("SỐ LƯỢNG TẶNG")
row(amount)
action("LuckyHunt", "Tặng lượt Lucky Hunt")
for _, key in { "Cash", "Gems", "Range", "BlizzardGems" } do
	action(key, "Cộng " .. key)
end
header("MÁY CHỦ")
action("Kick", "Mời ra khỏi máy chủ", "")
