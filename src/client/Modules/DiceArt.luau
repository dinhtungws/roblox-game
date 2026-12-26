--!strict
-- Pixel artwork in local coordinates. No published texture or preload required.
local Art = {}
local rgb = Color3.fromRGB
local white = rgb(255, 255, 255)
local ink = rgb(11, 7, 23)
local xy = UDim2.fromScale
local faces = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }

function Art.box(parent: Instance, z: number, x: number, y: number, w: number, h: number, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = xy(x, y)
	f.Size = xy(w, h)
	f.BackgroundColor3 = color or white
	f.BackgroundTransparency = if color then 0 else 1
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end
local box = Art.box

function Art.label(parent: Instance, z: number): TextLabel
	local f = Instance.new("TextLabel")
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.TextScaled = true
	f.Font = Enum.Font.FredokaOne
	f.TextColor3 = white
	f.ZIndex = z
	local stroke = Instance.new("UIStroke")
	stroke.Color = ink
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	stroke.Thickness = 0.11
	stroke.Parent = f
	f.Parent = parent
	return f
end

function Art.spectrum(parent: Instance, phase: number, saturation: number): UIGradient
	local g = Instance.new("UIGradient")
	local keys = {}
	for j = 0, 6 do
		table.insert(keys, ColorSequenceKeypoint.new(j / 6, Color3.fromHSV((phase + j / 6) % 1, saturation, 1)))
	end
	g.Color = ColorSequence.new(keys)
	g.Parent = parent
	return g
end

-- Stepped corners and two-tone shading based on a 16-pixel grid.
function Art.die(parent: Instance, tier: string, face: number, index: number)
	local body = box(parent, 10, 0, 0, 0, 0)
	body.Name = tier .. "Die"
	box(body, 1, 0.5, 0.5, 1, 0.875, ink)
	box(body, 1, 0.5, 0.5, 0.875, 1, ink)
	local plate = box(body, 2, 0.5, 0.5, 0.875, 0.875, white)
	if tier == "Rainbow" then
		Art.spectrum(plate, (0.65 + index * 0.19) % 1, 0.55).Rotation = -55
	else
		local g = Instance.new("UIGradient")
		g.Color = if tier == "Gold"
			then ColorSequence.new(rgb(255, 254, 151), rgb(248, 128, 4))
			else ColorSequence.new(white, rgb(178, 195, 224))
		g.Rotation = 72
		g.Parent = plate
	end
	box(plate, 1, 0.5, 0.93, 1, 0.14, ink).BackgroundTransparency = 0.72
	box(plate, 1, 0.035, 0.41, 0.07, 0.68, white).BackgroundTransparency = 0.12
	box(plate, 1, 0.5, 0.035, 0.78, 0.07, white).BackgroundTransparency = 0.14
	for _, x in { 0.035, 0.965 } do
		for _, y in { 0.035, 0.965 } do
			box(plate, 2, x, y, 0.071, 0.071, ink)
		end
	end
	local function pipLayout(value: number): Frame
		local pips = box(plate, 3, 0.5, 0.5, 1, 1)
		pips.Name = "Face" .. value
		local color = if tier == "Gold" then rgb(101, 49, 8) else rgb(41, 42, 68)
		for _, k in faces[value] do
			local x, y = 0.5 + ((k - 1) % 3 - 1) * 0.29, 0.45 + (math.floor((k - 1) / 3) - 1) * 0.255
			local r = if value == 1 then 0.22 else 0.145
			box(pips, 1, x, y, r, r * 0.64, color)
			box(pips, 1, x, y, r * 0.64, r, color)
		end
		return pips
	end
	local pips = pipLayout(face)
	local idle = pipLayout(if tier == "Rainbow" then 3 elseif tier == "Gold" then 2 else 1)
	idle.Name = "Idle"
	local shine = box(plate, 4, 0.5, 0.5, 1, 1, white)
	local glint = Instance.new("UIGradient")
	glint.Rotation = 26
	glint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.43, 1),
		NumberSequenceKeypoint.new(0.5, 0.22),
		NumberSequenceKeypoint.new(0.57, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	glint.Parent = shine
	local flash = box(plate, 5, 0.5, 0.5, 1, 1, white)
	local shadow = box(parent, 7, 0, 0, 0, 0, ink)
	shadow.BackgroundTransparency = 0.46
	return {
		body = body,
		pips = pips,
		idle = idle,
		glint = glint,
		flash = flash,
		shadow = shadow,
		tag = Art.label(parent, 14),
	}
end

function Art.clover(parent: Instance)
	local motif = box(parent, 1, 0, 0, 1, 1)
	local leaves = {}
	for _, x in { 0.31, 0.69 } do
		for _, y in { 0.27, 0.61 } do
			box(motif, 1, x, y, 0.59, 0.4, ink)
			box(motif, 1, x, y, 0.4, 0.55, ink)
			table.insert(leaves, box(motif, 2, x, y, 0.45, 0.27, white))
			table.insert(leaves, box(motif, 2, x, y, 0.27, 0.41, white))
			box(motif, 3, x - 0.075, y - 0.08, 0.075, 0.07, white)
		end
	end
	for i = 1, 3 do
		box(motif, 1, 0.47 + i * 0.068, 0.68 + i * 0.08, 0.2, 0.18, ink)
		table.insert(leaves, box(motif, 2, 0.47 + i * 0.068, 0.68 + i * 0.08, 0.09, 0.09, white))
	end
	return { body = motif, leaves = leaves }
end

return Art
