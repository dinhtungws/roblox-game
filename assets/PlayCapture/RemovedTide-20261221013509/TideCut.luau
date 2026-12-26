--!strict
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local cache: { [string]: EditableImage } = {}
local px = UDim2.fromOffset
local function sprite(parent: Frame, name: string, size: Vector2, chunks: number, z: number)
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.49, if name == "Edge" then 0.68 else 0.5)
	label.ZIndex = z
	label.Visible = false
	label.Parent = parent
	local ok = pcall(function()
		if not cache[name] then
			local parts = {}
			for i = 0, chunks - 1 do
				parts[i + 1] = require(script.Parent["Tide" .. name .. i])
			end
			local pixels = encoding:Base64Decode(buffer.fromstring(table.concat(parts)))
			local image = assert(assets:CreateEditableImage({ Size = size }))
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			cache[name] = image
		end
		label.ImageContent = Content.fromObject(cache[name])
	end)
	label.BackgroundTransparency = 1
	label.BackgroundColor3 = Color3.fromRGB(153, 249, 255)
	return label, ok
end

return function(root: Frame)
	local edge, textured = sprite(root, "Edge", Vector2.new(768, 256), 7, 22)
	local foam, ring = sprite(root, "Foam", Vector2.new(384, 384), 5, 21)
	local wipe = Instance.new("UIGradient")
	wipe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.43, 0),
		NumberSequenceKeypoint.new(0.57, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	wipe.Parent = edge

	return function(u: number, x: number, y: number, span: number, height: number, hit: boolean)
		edge.Visible = u >= 0 and u < 1
		foam.Visible = ring and edge.Visible
		if not edge.Visible then
			return
		end
		local sweep = math.min(1, u / (if hit then 0.14 else 0.38))
		local fade = math.clamp((u - 0.53) / 0.47, 0, 1)
		wipe.Offset = Vector2.new(1.2 * sweep - 0.6, 0)
		edge.Position = px(x, y)
		edge.Rotation = if hit then -29 - 6 * u else -2
		edge.Size =
			px(span * (1 + 0.12 * u), height * (if textured then (0.8 + 0.2 * sweep) * (1 - 0.65 * fade) else 0.045))
		edge.ImageColor3 = if u < 0.14 then Color3.fromRGB(170, 235, 255) else Color3.new(1, 1, 1)
		edge.ImageTransparency = fade
		if not textured then
			edge.BackgroundTransparency = fade
		end
		local diameter = height * (0.24 + 1.32 * (1 - (1 - u) ^ 3))
		foam.Position = px(if hit then x else x + span * 0.84 * (sweep - 0.5), y)
		foam.Size = px(diameter, diameter)
		foam.Rotation = 125 * u
		foam.ImageTransparency = 0.12 + 0.88 * u ^ 1.6
	end
end
