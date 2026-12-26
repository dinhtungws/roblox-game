--!strict
local Tween = game:GetService("TweenService")
local Art = {}
local icons = require(script.Parent.Solstice)
local white = Color3.new(1, 1, 1)
local function shape(parent: GuiObject, x: number, y: number, w: number, h: number, color: Color3, r: number): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.Rotation = r
	f.ZIndex = parent.ZIndex
	f.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f
end

function Art.sky(parent: GuiObject, seed: number)
	local rng = Random.new(seed)
	local layer = Instance.new("Frame")
	layer.Name = "Aurora"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer.Parent = parent
	for i = 1, 6 do
		local band =
			shape(layer, 0.14 * i, 0.44, 32 + i * 6, 580, if i % 2 == 0 then Color3.fromHex("4CFFD3") else white, 32)
		band.BackgroundTransparency = 0.86
	end
	for _ = 1, 26 do
		local x, y = rng:NextNumber(), rng:NextNumber(0.1, 0.88)
		local d = rng:NextInteger(2, 7)
		local snow = shape(layer, x, y, d, d, white, 0)
		snow.BackgroundTransparency = 0.32
		Tween:Create(
			snow,
			TweenInfo.new(rng:NextNumber(1.4, 3), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(x + 0.025, y + 0.09), BackgroundTransparency = 0.85 }
		):Play()
	end
end

function Art.pattern(parent: GuiObject, cols: number, rows: number, z: number)
	local layer = Instance.new("Frame")
	layer.Name = "Studs"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ZIndex = z
	layer.Parent = parent
	for i = 1, cols do
		for j = 1, rows do
			local stud = shape(layer, (i - 0.5) / cols, (j - 0.5) / rows, 11, 11, white, 0)
			stud.BackgroundTransparency = 0.945
			local corner = stud:FindFirstChildOfClass("UICorner")
			if corner then
				corner.CornerRadius = UDim.new(0, 2)
			end
		end
	end
end

function Art.present(parent: GuiObject, x: number, y: number, d: number, z: number)
	local gift = icons.icon(parent, 2, 0, 0, d * 1.24, z)
	if gift then
		gift.Position = UDim2.fromOffset(x, y)
		gift.Rotation = -10
		return
	end
	local frame = Instance.new("Frame")
	frame.Name = "RibbonBox"
	frame.Size = UDim2.fromOffset(d, d)
	frame.Position = UDim2.fromOffset(x, y)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Rotation = -10
	frame.BackgroundColor3 = Color3.fromHex("D71034")
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex("54102A")
	edge.Thickness = 2
	edge.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.13, 0)
	corner.Parent = frame
	local yellow = Color3.fromHex("FFD328")
	shape(frame, 0.5, 0.5, d, d * 0.17, yellow, 0)
	shape(frame, 0.5, 0.5, d * 0.16, d, yellow, 0)
	for _, s in { -1, 1 } do
		shape(frame, 0.5 + s * 0.18, -0.07, d * 0.48, d * 0.26, yellow, s * -32)
		shape(frame, 0.5 + s * 0.2, -0.07, d * 0.25, d * 0.105, Color3.fromHex("CB6600"), s * -32)
	end
	shape(frame, 0.5, 0, d * 0.22, d * 0.22, Color3.fromHex("FFED62"), 0)
	return frame
end
function Art.lock(parent: GuiObject)
	local shackle = shape(parent, 0.89, 0.035, 14, 18, Color3.fromHex("504053"), 0)
	shackle.ZIndex = 8
	local loop = shape(parent, 0.89, 0.035, 8, 12, Color3.fromHex("DFF6FF"), 0)
	loop.ZIndex = 9
	local body = shape(parent, 0.89, 0.087, 19, 16, Color3.fromHex("FFC526"), 0)
	body.ZIndex = 10
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromHex("502630")
	outline.Thickness = 1.7
	outline.Parent = body
	shape(body, 0.5, 0.5, 4, 8, Color3.fromHex("4E2333"), 0)
end

function Art.burst(parent: GuiObject, x: number, y: number)
	local layer = Instance.new("Frame")
	layer.Name = "Sunburst"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer.Parent = parent
	local center = Instance.new("Frame")
	center.Position = UDim2.fromOffset(x, y)
	center.Size = UDim2.fromOffset(0, 0)
	center.BackgroundTransparency = 1
	center.Parent = layer
	local length = math.min(parent.Size.X.Offset, parent.Size.Y.Offset) * 0.87
	for i = 1, 9 do
		local beam = shape(center, 0, 0, length, 12, white, i * 20)
		beam.BackgroundTransparency = 0.79
	end
	Tween:Create(center, TweenInfo.new(18, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
		:Play()
end

function Art.festoon(root: Frame)
	local function deco(x: number, y: number, w: number, h: number)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.ZIndex = 27
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(w, h)
		f.Parent = root
		return f
	end
	local function edged(f: GuiObject)
		local line = Instance.new("UIStroke")
		line.Color = Color3.fromHex("3E1930")
		line.Thickness = 2
		line.Parent = f
		return f
	end
	local function bow(f: Frame)
		if icons.icon(f, 3, 0, 0, 81, 40) then
			return
		end
		for _, s in { -1, 1 } do
			edged(shape(f, 0.5 + s * 0.19, 0.42, 43, 28, Color3.fromHex("C61B32"), -s * 39))
			shape(f, 0.5 + s * 0.19, 0.42, 24, 7, Color3.fromHex("FFAB25"), -s * 39)
			edged(shape(f, 0.5 + s * 0.13, 0.74, 24, 25, Color3.fromHex("FFBC17"), s * 20))
			shape(f, 0.5 + s * 0.13, 0.83, 25, 6, Color3.fromHex("A74614"), s * 20)
		end
		edged(shape(f, 0.5, 0.5, 25, 21, Color3.fromHex("FF3343"), 0))
	end
	local footer = deco(479, 615, 109, 57)
	for _, s in { -1, 1 } do
		for i = -1, 1 do
			edged(shape(footer, 0.5 + s * 0.51, 0.46 + i * 0.17, 58, 19, Color3.fromHex("0C8253"), s * i * 31))
		end
		shape(footer, 0.5 + s * 0.49, 0.13, 48, 17, white, s * 21)
		for k = 0, 2 do
			edged(shape(footer, 0.5 + s * (0.4 + k * 0.092), 0.52 + k % 2 * 0.17, 13, 13, Color3.fromHex("FF2546"), 0))
		end
	end
	bow(footer)
	local side = deco(966, 184, 91, 53)
	bow(side)
	Tween
		:Create(
			side,
			TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = 12 }
		)
		:Play()
	local lamp = deco(973, 77, 48, 95)
	edged(shape(lamp, 0.5, 0.18, 5, 46, Color3.fromHex("5F2130"), 0))
	edged(shape(lamp, 0.5, 0.58, 32, 46, Color3.fromHex("D33829"), 0))
	local flame = shape(lamp, 0.5, 0.58, 21, 30, Color3.fromHex("FFE861"), 0)
	Tween:Create(
		flame,
		TweenInfo.new(0.72, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundColor3 = white }
	):Play()
	edged(shape(lamp, 0.5, 0.37, 47, 15, Color3.fromHex("A10B30"), 0))
	edged(shape(lamp, 0.5, 0.82, 39, 9, Color3.fromHex("6E1435"), 0))
	shape(lamp, 0.5, 0.28, 43, 14, white, -5)
	Tween
		:Create(
			lamp,
			TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = -13 }
		)
		:Play()
	local ticket = deco(54, 25, 109, 98)
	icons.icon(ticket, 6, 0, 0, 119, 38)
	local hat = deco(26, 4, 85, 60)
	if icons.icon(hat, 4, -1, -6, 72, 40) then
		return
	end
	edged(shape(hat, 0.39, 0.33, 63, 41, Color3.fromHex("D1163D"), -43))
	edged(shape(hat, 0.57, 0.55, 65, 19, white, -32))
	edged(shape(hat, 0.08, 0.66, 21, 21, white, 0))
end

function Art.landscape(parent: GuiObject, seed: number)
	if seed ~= 144 and require(script.Parent.Solstice).background(parent) then
		return
	end
	local layer = Instance.new("Frame")
	layer.Name = "Solstice"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer.Parent = parent
	local rng = Random.new(seed)
	for i = 1, 3 do
		local haze = shape(layer, 0.48, 0.37, 223 - i * 34, 223 - i * 34, Color3.fromHex("9FFBFF"), 0)
		haze.BackgroundTransparency = if i == 3 then 0.31 else 0.83
	end
	for i = 1, 14 do
		local veil = shape(
			layer,
			i / 14,
			0.35 + math.sin(i * 0.82) * 0.068,
			106,
			17,
			Color3.fromHex("41FFE7"),
			math.cos(i * 0.82) * 13
		)
		veil.BackgroundTransparency = 0.68
	end
	for i = 0, 18 do
		local y = rng:NextNumber(0.76, 0.9)
		local mountain = shape(layer, i / 18, y, 97, 97, Color3.fromHex("649BCE"), 45)
		local curve = mountain:FindFirstChildOfClass("UICorner")
		if curve then
			curve.CornerRadius = UDim.new(0, 6)
		end
		mountain.BackgroundColor3 = white
		local peak = Instance.new("UIGradient")
		peak.Rotation = 45
		peak.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, white),
			ColorSequenceKeypoint.new(0.125, Color3.fromHex("C6EBFF")),
			ColorSequenceKeypoint.new(0.132, Color3.fromHex("5379BE")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("99DAFA")),
		})
		peak.Parent = mountain
	end
	for i = 0, 9 do
		shape(
			layer,
			i / 9,
			1.03 + 0.09 * math.sin(i),
			296,
			138,
			Color3.fromHex(if i % 2 == 0 then "F1FEFF" else "D2EBFF"),
			0
		)
	end
	for _ = 1, 36 do
		local d = rng:NextInteger(2, 6)
		local snow = shape(layer, rng:NextNumber(), rng:NextNumber(), d, d, white, 0)
		Tween:Create(
			snow,
			TweenInfo.new(rng:NextNumber(1.7, 3.8), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = snow.Position + UDim2.fromOffset(10, 27), BackgroundTransparency = 0.87 }
		):Play()
	end
end

function Art.garland(parent: GuiObject)
	local layer = Instance.new("Frame")
	layer.Name = "Snowcap"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = if parent.Name == "EventPassModal" then 25 else 26
	layer.Parent = parent
	local onPass = parent.Name == "EventPassModal"
	layer.Size = UDim2.new(1, 0, 0, 55)
	for i = 1, 19 do
		if not onPass then
			local x = (i - 0.5) / 19
			local y = 0.31 + 0.17 * math.sin(i * 1.38)
			shape(layer, x, y, 51, 15, Color3.fromHex("0E5237"), math.cos(i * 1.38) * 14)
			local lamp =
				shape(layer, x, y + 0.15, 9, 13, Color3.fromHex(({ "FFC945", "F1133F", "52EAFF" })[i % 3 + 1]), 0)
			Tween:Create(
				lamp,
				TweenInfo.new(0.7 + i % 4 * 0.11, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ BackgroundTransparency = 0.47 }
			):Play()
		end
		shape(layer, (i - 0.5) / 19, 0.02, if onPass then 57 else 46, 11 + 5 * (i % 3), Color3.fromHex("A0DBFF"), 0)
		shape(layer, (i - 0.5) / 19, -0.025, if onPass then 56 else 45, 11 + 5 * (i % 3), white, 0)
	end
	for _, x in { 0.03, 0.91 } do
		for j = -1, 1 do
			shape(layer, x + j * 0.011, 0.22, 13, 32, Color3.fromHex("109962"), j * 54)
		end
		for j = -1, 1 do
			shape(layer, x + j * 0.009, 0.41 - math.abs(j) * 0.07, 11, 11, Color3.fromHex("FF324A"), 0)
		end
	end
end

function Art.reveal(parent: GuiObject)
	local old = parent:FindFirstChild("SnowCurtain")
	if old then
		old:Destroy()
	end
	local curtain = Instance.new("Frame")
	curtain.Name = "SnowCurtain"
	curtain.Size = UDim2.fromScale(1, 1)
	curtain.BackgroundColor3 = white
	curtain.BorderSizePixel = 0
	curtain.ClipsDescendants = true
	curtain.ZIndex = 100
	curtain.Parent = parent
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromHex("730F35"), white)
	gradient.Rotation = 90
	gradient.Parent = curtain
	for i = 1, 22 do
		local flake = Instance.new("TextLabel")
		flake.BackgroundTransparency = 1
		flake.Text = "❄"
		flake.TextColor3 = white
		flake.TextSize = 18 + i % 5 * 7
		flake.Position = UDim2.fromScale((i * 37 % 100) / 100, (i * 13 % 50) / 100)
		flake.ZIndex = 101
		flake.Parent = curtain
		Tween
			:Create(
				flake,
				TweenInfo.new(0.55),
				{ Rotation = 110, Position = flake.Position + UDim2.fromOffset(14, 150) }
			)
			:Play()
	end
	Tween:Create(
		curtain,
		TweenInfo.new(0.53, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
		{ Size = UDim2.fromScale(1, 0) }
	):Play()
	game:GetService("Debris"):AddItem(curtain, 0.6)
end
return Art
