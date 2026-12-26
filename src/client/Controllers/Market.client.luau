--!strict
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local prompts = game:GetService("ProximityPromptService")
local tween = game:GetService("TweenService")
local State = require(script.Parent:WaitForChild("StateController"))
local UI = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local shared = RS:WaitForChild("Shared")
local config = RS:WaitForChild("Config")
local Format = require(shared.NumberFormat)
local Types = require(shared:WaitForChild("Types"))
local Monsters = require(config:WaitForChild("Monsters"))
local Blizzard = require(config:WaitForChild("Blizzard"))
local Factory = require(shared:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))
local Registry = require(RS:WaitForChild("Remotes"):WaitForChild("Registry"))
local Maid = require(shared:WaitForChild("Maid"))
local maid = Maid.new()
local gui = Instance.new("ScreenGui")
gui.Name = "FrostMachineUI"
gui.DisplayOrder = 46
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
maid:GiveTask(gui)
local Sizes = require(config:WaitForChild("Sizes"))
local run = game:GetService("RunService")
local hex = Color3.fromHex
local white = hex("FFFFFF")
local ice = hex("8EEFFF")
local green = hex("C0FF79")
local offset = UDim2.fromOffset
local center = Vector2.new(0.5, 0.5)
local function box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: string,
	bottom: string
)
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = offset(x, y)
	f.Size = offset(w, h)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = white
	UI.AddCorner(f, 12)
	UI.AddStroke(f, hex("080A15"), 2)
	UI.AddGradient(f, hex(top), hex(bottom), 90)
	f.Parent = parent
	return f
end
local function button(
	parent: GuiObject,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: string,
	bottom: string
)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = center
	b.Size = offset(w, h)
	b.Position = offset(x + w / 2, y + h / 2)
	b.BackgroundColor3 = white
	UI.AddCorner(b, 11)
	UI.AddStroke(b, hex("090B18"), 2)
	local grad = UI.AddGradient(b, hex(top), hex(bottom), 90)
	local t = UI.Caption(b, "Label", value, 5, math.floor(h * 0.22), w - 10, math.floor(h * 0.56))
	local s = Instance.new("UIScale")
	s.Parent = b
	local function pulse(n: number)
		tween:Create(s, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = n }):Play()
	end
	b.MouseEnter:Connect(function()
		pulse(1.05)
	end)
	b.MouseLeave:Connect(function()
		pulse(1)
	end)
	b.MouseButton1Down:Connect(function()
		pulse(0.95)
	end)
	b.MouseButton1Up:Connect(function()
		pulse(1)
	end)
	b.Parent = parent
	return b, t, grad
end
-- StateController owns the modal blur and open/close sounds.
local root = box(gui, "FrostMachine", 0, 0, 840, 600, "222436", "101522")
root.AnchorPoint = center
root.Visible = false
local zoom = Instance.new("UIScale")
zoom.Parent = root
local header = box(root, "Header", 0, 0, 840, 68, "BDFFFF", "5DABF4")
local heading = UI.Caption(header, "Title", "Frost Machine", 14, 11, 330, 44)
heading.TextXAlignment = Enum.TextXAlignment.Left
local wallet = box(header, "Gems", 0, 8, 150, 52, "FFFDA3", "FFCE39")
local balance = UI.Caption(wallet, "Balance", "", 5, 11, 140, 30)
local close = button(header, "Close", "X", 0, 7, 54, 54, "FF929F", "EF1737")
close.Activated:Connect(function()
	State:CloseModals()
end)
local tip = box(root, "Info", 0, 80, 260, 50, "DC91FF", "8334EB")
local info = UI.Caption(tip, "Status", "", 6, 11, 248, 28)
local list = Instance.new("ScrollingFrame")
list.Name = "Offers"
list.Position = offset(0, 142)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = offset(0, 0)
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = ice
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Parent = root
local empty = UI.Caption(root, "Empty", "No eligible monsters", 0, 190, 840, 32)
local grid = Instance.new("UIGridLayout")
grid.Parent = list
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.CellSize = offset(256, 308)
grid.CellPadding = offset(12, 12)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
local pad = Instance.new("UIPadding")
pad.Parent = list
pad.PaddingTop = UDim.new(0, 4)
pad.PaddingRight = UDim.new(0, 6)
local station: ProximityPrompt? = nil
local token = 0
local busy = false
local active = false
local tier = 1
local tabs: { UIGradient } = {}
local columns = 3
local function updateCanvas()
	list.CanvasSize = offset(0, grid.AbsoluteCellCount.Y * 320 + 10)
end
local function resize()
	local v = gui.AbsoluteSize
	columns = if v.X < 520 then 1 elseif v.X < 750 or v.Y < 450 then 2 else 3
	local w = columns * 268 + 36
	local z = math.max(0.1, math.min(1.25, (v.X - 16) / w, math.max(0.89, v.Y * 0.73 / 600)))
	local h = math.min(740, (v.Y - 22) / z, if columns == 3 then 600 else 740)
	zoom.Scale = math.max(0.1, z)
	root.Size = offset(w, h)
	header.Size = offset(w, 68)
	heading.Size = offset(math.min(330, w - 190), 44)
	wallet.Position = offset(w - 178, 8)
	wallet.Size = offset(104, 52)
	balance.Size = offset(94, 29)
	close.Position = offset(w - 36, 34)
	tip.Visible = columns > 1
	tip.Position = offset(w - 270, 80)
	list.Size = offset(w, h - 152)
	empty.Size = offset(w, 32)
	updateCanvas()
end
maid:Connect(gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
maid:Connect(grid:GetPropertyChangedSignal("AbsoluteContentSize"), function()
	updateCanvas()
end)
resize()
type Card = {
	pet: Types.OwnedMonster,
	frame: Frame,
	left: ViewportFrame,
	right: ViewportFrame,
	star: TextLabel,
	action: TextLabel,
	paint: UIGradient,
	odds: TextLabel,
}
local cards: { Card } = {}
local cost = Blizzard.RollCosts[1]
local gems = 0
local function refresh()
	local data = State:GetData()
	gems = if data then data.Currencies.BlizzardGems or 0 else 0
	balance.Text = `❄ {Format.Abbreviate(gems)}`
	local color = if gems >= cost
		then ColorSequence.new(ice, hex("2784ED"))
		else ColorSequence.new(hex("E5E5F0"), hex("85869B"))
	for _, c in cards do
		c.paint.Color = color
		if not busy then
			c.action.Text = `FREEZE  ❄ {cost / 1000}K`
		end
	end
end
local function preview(frame: Frame, x: number, frozen: boolean, income: number)
	local tile = box(
		frame,
		if frozen then "Blizzard" else "Current",
		x,
		84,
		98,
		98,
		if frozen then "B9FAFF" else "85819F",
		if frozen then "788FCF" else "343349"
	)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Parent = tile
	UI.Caption(frame, "Income", Format.CashPerSec(income), x - 7, 190, 112, 21, green)
	return vp
end
local function mount(vp: ViewportFrame, pet: Types.OwnedMonster, mutation: Types.MutationId)
	local model = Factory.Create(pet.SpeciesId, pet.SizeId, mutation, { IncludeTierDetail = false, AddOutline = false })
	if mutation == "Blizzard" then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local light = part.Color.R * 0.3 + part.Color.G * 0.6 + part.Color.B * 0.1
				part.Color = hex("3682CC"):Lerp(hex("D1FFFF"), math.clamp(light * 1.35, 0, 1))
				part.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	UI.PopulateViewportModel(vp, model, 162, 10, 1.45, false, false)
	vp.ImageTransparency = 1
	tween:Create(vp, TweenInfo.new(0.18), { ImageTransparency = 0 }):Play()
end
local lastKey = ""
local function clear()
	for _, c in cards do
		c.frame:Destroy()
	end
	table.clear(cards)
	lastKey = ""
end
local populate: () -> ()
local function freeze(c: Card)
	local prompt = station
	if busy or not prompt or not active then
		return
	end
	if gems < cost then
		c.action.Text = `Need ❄ {cost - gems} more`
		return
	end
	busy = true
	local id = token
	local start = os.clock()
	c.action.Text = "Freezing..."
	local ok, result = pcall(function()
		return Registry.Get().Functions.RollBlizzard:InvokeServer(c.pet.UID, prompt, cost)
	end)
	if id ~= token then
		return
	end
	if not ok or type(result) ~= "table" or result.Error or type(result.Success) ~= "boolean" then
		c.action.Text = if ok
				and type(result) == "table"
				and type(result.Error) == "string"
			then result.Error
			else "Try again later"
	else
		repeat
			local t = math.min(1, (os.clock() - start) / 1.6)
			c.star.Rotation = t * 720
			c.right.ImageTransparency = 0.45 * math.sin(math.pi * t * 3) ^ 2
			c.odds.Rotation = math.sin(t * 32) * 8
			run.RenderStepped:Wait()
			if id ~= token then
				return
			end
		until t >= 1
		c.odds.Rotation = 0
		c.right.ImageTransparency = 0
		c.action.Text = if result.Success then "BLIZZARD!" else "Safe • Try again"
		c.action.TextColor3 = if result.Success then green else white
		local pop = c.odds:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		pop.Parent = c.odds
		pop.Scale = 0.54
		tween:Create(pop, TweenInfo.new(0.42, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		c.odds.Text = if result.Success then "✓" else "×"
	end
	task.wait(1.1)
	if id ~= token then
		return
	end
	busy = false
	lastKey = ""
	populate()
end
local function addCard(pet: Types.OwnedMonster)
	local sp = Monsters.Get(pet.SpeciesId)
	if not sp then
		return
	end
	local income = Sizes.ComputeStats(sp.BaseIncome, sp.SellValue, pet.SizeId, "Blizzard")
	local frame = box(list, pet.UID, 0, 0, 256, 308, "323247", "171925")
	frame.LayoutOrder = #cards + 1
	local sheen = Instance.new("UIGradient")
	sheen.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("292A3E")),
		ColorSequenceKeypoint.new(0.42, hex("242536")),
		ColorSequenceKeypoint.new(0.425, hex("38384A")),
		ColorSequenceKeypoint.new(0.52, hex("38384A")),
		ColorSequenceKeypoint.new(0.525, hex("212233")),
		ColorSequenceKeypoint.new(1, hex("171825")),
	})
	sheen.Rotation = 24
	local old = frame:FindFirstChildOfClass("UIGradient")
	if old then
		old:Destroy()
	end
	sheen.Parent = frame
	UI.Caption(frame, "Mutation", string.upper(pet.MutationId), 8, 7, 240, 15, hex("FFE47E"))
	UI.Caption(frame, "Species", sp.Name, 8, 25, 240, 29)
	UI.Caption(frame, "Size", string.upper(pet.SizeId), 8, 56, 240, 17)
	local left = preview(frame, 15, false, pet.IncomePerSec)
	local right = preview(frame, 143, true, income)
	local star = UI.Caption(frame, "Snow", "❄", 217, 70, 32, 32, ice)
	UI.Caption(frame, "Spark", "✦", 8, 78, 23, 24)
	local odds = UI.Caption(frame, "Chance", `{Blizzard.RollPercent(sp.Rarity, pet.SizeId, cost)}%`, 0, 0, 76, 36)
	odds.AnchorPoint = center
	odds.Position = offset(128, 133)
	odds.BackgroundTransparency = 0
	odds.BackgroundColor3 = hex("619FF1")
	UI.AddCorner(odds, 16)
	UI.AddStroke(odds, hex("101025"), 2)
	local b, action, paint = button(frame, "Freeze", `FREEZE  ❄ {cost / 1000}K`, 15, 233, 226, 58, "D7DBEB", "808397")
	local c = {
		pet = pet,
		frame = frame,
		left = left,
		right = right,
		star = star,
		action = action,
		paint = paint,
		odds = odds,
	}
	table.insert(cards, c)
	b.Activated:Connect(function()
		freeze(c)
	end)
end
populate = function()
	local data = State:GetData()
	if not data then
		empty.Visible = true
		empty.Text = "Loading..."
		return
	end
	local pets = table.clone(data.Monsters)
	table.sort(pets, function(a, b)
		return if a.IncomePerSec == b.IncomePerSec then a.UID < b.UID else a.IncomePerSec > b.IncomePerSec
	end)
	local keys = { "pets" }
	local eligible: { Types.OwnedMonster } = {}
	for _, p in pets do
		local sp = Monsters.Get(p.SpeciesId)
		if sp and p.MutationId ~= "Blizzard" and Blizzard.RollPercent(sp.Rarity, p.SizeId, cost) > 0 then
			table.insert(eligible, p)
			table.insert(keys, `{p.UID}/{p.MutationId}/{p.SizeId}/{p.IncomePerSec}`)
		end
	end
	local key = table.concat(keys, "|")
	if lastKey ~= key then
		clear()
		lastKey = key
		for _, p in eligible do
			addCard(p)
		end
		updateCanvas()
		empty.Visible = #cards == 0
		empty.Text = "No eligible monsters"
		info.Text = `{tier}x CHANCE  •  {#cards} eligible`
	end
	refresh()
end
for i, price in Blizzard.RollCosts do
	local name = `{price / 1000}K`
	local tab, _, grad = button(root, name, `❄ {name}`, 12 + (i - 1) * 95, 80, 88, 50, "515566", "252836")
	tabs[i] = grad
	local function selectTab()
		if busy then
			return
		end
		tier = i
		cost = price
		for k, g in tabs do
			g.Color = if i == k
				then ColorSequence.new(ice, hex("2784ED"))
				else ColorSequence.new(hex("515566"), hex("252836"))
		end
		info.Text = `{tier}x CHANCE  •  {#cards} eligible`
		for _, c in cards do
			local sp = Monsters.Get(c.pet.SpeciesId)
			if sp then
				c.odds.Text = `{Blizzard.RollPercent(sp.Rarity, c.pet.SizeId, cost)}%`
				local pop = c.odds:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				pop.Parent = c.odds
				pop.Scale = 0.85
				tween:Create(pop, TweenInfo.new(0.23, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
		if active then
			refresh()
		end
	end
	tab.Activated:Connect(selectTab)
	if i == 1 then
		selectTab()
	end
end
maid:Connect(run.RenderStepped, function()
	if not active then
		return
	end
	local y = list.AbsolutePosition.Y
	local bottom = y + list.AbsoluteSize.Y
	local loaded = false
	for i, c in cards do
		local top = c.frame.AbsolutePosition.Y
		if top < bottom + 25 and top + c.frame.AbsoluteSize.Y > y - 25 then
			if not loaded then
				if not c.left.CurrentCamera then
					loaded = true
					mount(c.left, c.pet, c.pet.MutationId)
				elseif not c.right.CurrentCamera then
					loaded = true
					mount(c.right, c.pet, "Blizzard")
				end
			end
			if not busy then
				local wave = math.sin(os.clock() * 2 + i)
				c.star.Rotation = wave * 17
				c.right.Position = offset(0, wave * 2)
				c.left.Position = offset(0, -wave * 2)
			end
		elseif c.left.CurrentCamera or c.right.CurrentCamera then
			for _, vp in { c.left, c.right } do
				vp.CurrentCamera = nil
				vp:ClearAllChildren()
			end
		end
	end
end)
maid:Connect(prompts.PromptTriggered, function(prompt, who)
	if who == player and prompt.Name == "RollBlizzard" and not busy then
		station = prompt
		State:OpenModal("FrostMachine")
	end
end)
maid:GiveTask(State.ModalChanged:Connect(function(name)
	local opening = name == "FrostMachine"
	if not opening and not active then
		return
	end
	active = opening
	token += 1
	local id = token
	busy = false

	if opening then
		resize()
		clear()
		root.Visible = true
		root.Position = UDim2.fromScale(0.5, 0.59)
		list.CanvasPosition = Vector2.zero
		populate()
		tween:Create(root, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	else
		station = nil
		tween
			:Create(
				root,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromScale(0.5, 1.65) }
			)
			:Play()
		task.delay(0.19, function()
			if token ~= id then
				return
			end
			root.Visible = false

			clear()
		end)
	end
end))
maid:GiveTask(State.DataChanged:Connect(function()
	if active then
		if busy then
			refresh()
		else
			populate()
		end
	end
end))
maid:Connect(player.CharacterRemoving, function()
	if active then
		State:CloseModals()
	end
end)
script.Destroying:Once(function()
	token += 1
	maid:Destroy()
end)
