--!strict
-- MYS-R4. The four layers use beams and world-space UI only. No particle or editable image allocation.
local gold = Color3.fromHex("F5C451")
local cyan = Color3.fromHex("5AF2FF")
local violet = Color3.fromHex("B25CFF")
local core = Color3.fromHex("1C1538")
local white = Color3.new(1, 1, 1)
local tau = math.pi * 2
type Sprite = { frame: Frame, pieces: { Frame } }
local function sparkle(parent: Instance, star: boolean, color: Color3, size: number): Sprite
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(size, size)
	frame.Parent = parent
	local pieces: { Frame } = {}
	local function add(w: number, h: number, angle: number)
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(0.5, 0.5)
		piece.Size = UDim2.fromScale(w, h)
		piece.BorderSizePixel = 0
		piece.Rotation = angle
		piece.BackgroundColor3 = color
		piece.Parent = frame
		table.insert(pieces, piece)
	end
	if star then
		add(0.12, 1, 0)
		add(0.83, 0.12, 0)
		add(0.34, 0.34, 45)
	else
		add(0.43, 0.43, 45)
	end
	return { frame = frame, pieces = pieces }
end
local function circle(gui: SurfaceGui, size: number, color: Color3, weight: number)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(size, size)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = f
	local edge = Instance.new("UIStroke")
	edge.Color = color
	edge.Thickness = weight
	edge.Parent = f
	return f, edge
end

local function astrolabe(base: Part, held: boolean, reveal: boolean)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Astrolabe"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(384, 384)
	gui.LightInfluence = 0
	gui.Brightness = if reveal then 3 else 1.8
	gui.Parent = base
	local wheel, rim = circle(gui, 0.86, gold, 2)
	local _, border = circle(gui, 0.67, gold, 1.4)
	local hub, edge = circle(gui, 0.61, cyan, 1.7)
	local marks: { Sprite } = {}

	for i = 1, 16 do
		local theta = i * tau / 16
		local rune = sparkle(wheel, i % 2 == 0, gold, 0.058)
		rune.frame.Position = UDim2.fromScale(0.5 + math.sin(theta) * 0.444, 0.5 + math.cos(theta) * 0.444)
		rune.frame.Rotation = -math.deg(theta)
		table.insert(marks, rune)
		if i % 2 == 0 then
			local tip = sparkle(wheel, true, gold, if i % 4 == 0 then 0.13 else 0.08)
			tip.frame.Position = UDim2.fromScale(0.5 + math.sin(theta) * 0.51, 0.5 + math.cos(theta) * 0.51)
			table.insert(marks, tip)
		end
		if i % 4 == 0 then
			local diamond = sparkle(hub, false, cyan, 0.11)
			diamond.frame.Position = UDim2.fromScale(0.5 + math.sin(theta) * 0.5, 0.5 + math.cos(theta) * 0.5)
		end
	end
	hub.Visible = not held
	return function(u: number, pulse: number)
		wheel.Rotation = u * 90
		hub.Rotation = -u * 90
		local fade = (if held then 0.4 elseif reveal then 0 else 0.09) + pulse * 0.35
		rim.Transparency = fade
		edge.Transparency = fade
		border.Transparency = fade
		for _, mark in marks do
			for _, piece in mark.pieces do
				piece.BackgroundTransparency = fade
			end
		end
	end
end

local function arc(base: Part, name: string, color: ColorSequence, width: number)
	local a = Instance.new("Attachment")
	local b = Instance.new("Attachment")
	a.Parent = base
	b.Parent = base
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.LightEmission = if name == "ObsidianWisp" then 0.24 else 0.88
	beam.Segments = 12
	beam.Color = color
	beam.Width0 = width
	beam.Width1 = width * 0.08
	beam.Parent = base
	return a, b, beam
end

local function ribbon(base: Part, side: number, r: number, h: number, held: boolean)
	local width = math.min(r, h) * (if held then 0.105 else 0.16)
	local a, b, beam = arc(
		base,
		"MysteryRibbon",
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, violet),
			ColorSequenceKeypoint.new(0.42, if side > 0 then violet else cyan),
			ColorSequenceKeypoint.new(0.7, white),
			ColorSequenceKeypoint.new(1, if side > 0 then cyan else violet),
		}),
		width
	)
	local c, d, wisp = arc(base, "ObsidianWisp", ColorSequence.new(core, violet), width * 0.76)
	local sheen = beam:Clone()
	sheen.Name = "RibbonEdge"
	sheen.Color = ColorSequence.new(cyan, white)
	sheen.Width0 = width * 0.18
	sheen.Width1 = 0.001
	sheen.Parent = base
	return function(u: number, rise: number)
		local phase = u * tau
		local sway = math.sin(phase)
		local lift = math.min(1, rise * 1.28)
		-- Forward section stays near the feet. The upper arc travels behind the head.
		a.Position =
			Vector3.new(side * r * (0.22 + 0.13 * sway), h * (0.024 + 0.35 * rise ^ 2), r * (0.83 - 1.05 * rise))
		b.Position =
			Vector3.new(side * r * (0.23 - 0.17 * sway), h * (0.24 + (if held then 0.48 else 0.72) * lift), -r * 0.86)
		a.Axis = Vector3.new(side, 0.14 + 0.24 * rise, -0.15).Unit
		b.Axis = Vector3.new(-side, 0.12, -0.45).Unit
		beam.CurveSize0 = r * (1.18 + side * 0.16 * sway)
		beam.CurveSize1 = r * (1.14 - side * 0.15 * sway)
		sheen.CurveSize0 = beam.CurveSize0 * 1.085
		sheen.CurveSize1 = beam.CurveSize1 * 1.085
		local opacity = 0.8 - 0.69 * math.max(0, -sway) ^ 2
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.28, 1 - opacity * 0.62),
			NumberSequenceKeypoint.new(0.56, 1 - opacity),
			NumberSequenceKeypoint.new(1, 1),
		})
		sheen.Transparency = beam.Transparency
		c.Position = Vector3.new(side * r * 0.57, h * 0.04, -r * 0.3)
		d.Position = Vector3.new(side * r * (0.92 + 0.12 * sway), h * (0.47 + rise * 0.23), -r * 0.46)
		c.Axis = Vector3.new(side, 0.5, 0).Unit
		d.Axis = Vector3.new(side * 0.7, 1, 0).Unit
		wisp.CurveSize0 = r * 0.8
		wisp.CurveSize1 = r * 0.54
		wisp.Transparency = NumberSequence.new(0.48 + rise * 0.22, 1)
	end
end

local function isHeld(model: Model): boolean
	return model.Name == "HeldMonsterModel" or model.Name == "HeldSculpt"
end

local function create(model: Model, root: BasePart, low: boolean)
	local held = isHeld(model)
	local reveal = model.Name:match("^MysteryReveal_") ~= nil
	local box, size = model:GetBoundingBox()
	local center = root.CFrame:PointToObjectSpace(box.Position)
	local h = size.Y
	local r = math.max(size.X, size.Z, h * 0.56) * (if held then 0.5 elseif reveal then 0.66 else 0.61)
	local base = Instance.new("Part")
	base.Name = "MysteryRuneAnchor"
	base.Size = Vector3.new(r * 2.32, 0.018, r * 2.32)
	base.Anchored = true
	base.Transparency = 1
	base.CanCollide = false
	base.CanTouch = false
	base.CanQuery = false
	base.CastShadow = false
	base.Parent = workspace
	local dial = astrolabe(base, held, reveal)
	local left = ribbon(base, -1, r, h, held)
	local right = ribbon(base, 1, r, h, held)
	local existing = model:FindFirstChild("CartoonOutline")
	local outline: Highlight? = nil
	local original: Color3? = nil
	if (held or reveal) and (model:GetAttribute("Mutation") or "Normal") == "Normal" then
		if existing and existing:IsA("Highlight") then
			outline = existing
			original = existing.OutlineColor
		else
			local hl = Instance.new("Highlight")
			hl.Name = "MysteryOutline"
			hl.Adornee = model
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillTransparency = 1
			hl.Parent = base
			outline = hl
		end
		outline.OutlineColor = if held then violet else gold
	end
	local count = if held then 4 elseif low then 6 elseif reveal then 12 else 8
	local motes: { { node: Attachment, sprite: Sprite } } = {}
	for i = 1, count do
		local node = Instance.new("Attachment")
		node.Parent = base
		local gui = Instance.new("BillboardGui")
		gui.Name = "MysteryStardust"
		local span = math.clamp(h * (if i % 3 == 0 then 0.105 else 0.075), 0.1, 0.4)
		gui.Size = UDim2.fromScale(span, span)
		gui.LightInfluence = 0
		gui.Brightness = 2.7
		gui.Parent = node
		local star = sparkle(gui, i % 2 == 0, if i % 2 == 0 then gold else cyan, 1)
		star.frame.Position = UDim2.fromScale(0.5, 0.5)
		motes[i] = { node = node, sprite = star }
	end
	local startTime: number? = nil
	local function update(camera: Camera, t: number)
		startTime = startTime or t
		t = t - startTime
		local origin = root.CFrame:PointToWorldSpace(center) - Vector3.yAxis * (h * 0.5 - 0.035)
		local offset = camera.CFrame.Position - origin
		base.CFrame = CFrame.new(origin) * CFrame.Angles(0, math.atan2(offset.X, offset.Z), 0)
		local u = t % 3 / 3
		local rise = (1 - math.cos(tau * u)) * 0.5
		dial(u, rise)
		left(u, rise)
		right(u, rise)
		for i, mote in motes do
			local theta = i * tau / count + u * tau
			local side = if i % 2 == 0 then 1 else -1
			local crown = i % 3 == 0
			local x = if crown then math.sin(theta) * 0.71 else side * (0.96 + 0.17 * math.sin(theta))
			local y = if crown then 1.08 + 0.08 * math.cos(theta) else 0.18 + 0.6 * rise + 0.21 * math.cos(theta)
			mote.node.Position = Vector3.new(r * x, h * y, -r * 0.3)
			for _, piece in mote.sprite.pieces do
				piece.BackgroundTransparency = 1 - rise * (0.68 + 0.31 * math.sin(3 * theta))
			end
		end
	end
	local function destroy()
		if original and outline and outline.Parent then
			outline.OutlineColor = original
		end
		base:Destroy()
	end
	return { root = root, update = update, destroy = destroy, low = low }
end
return { create = create, isHeld = isHeld }
