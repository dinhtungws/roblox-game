--!strict
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local M = {}
local moon: EditableImage?
local templates: { [string]: MeshPart } = {}
local function decode(s: string)
	return encoding:Base64Decode(buffer.fromstring(s))
end
function M.background(parent: GuiObject)
	local ok, err = pcall(function()
		if not moon then
			local chunks = {}
			for i = 1, 6 do
				chunks[i] = require(script.Parent["Moon" .. i])
			end
			local size = Vector2.new(720, 288)
			local img = assert(assets:CreateEditableImage({ Size = size }), "Image budget exhausted")
			img:WritePixelsBuffer(Vector2.zero, size, decode(table.concat(chunks)))
			moon = img
		end
		local art = Instance.new("ImageLabel")
		art.Name = "SolsticeMoon"
		art.ImageContent = Content.fromObject(moon :: EditableImage)
		art.BackgroundTransparency = 1
		art.Size = UDim2.fromScale(1, 1)
		art.ZIndex = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = art
		art.Parent = parent
	end)
	if not ok then
		warn("Moon:", err)
	end
	return ok
end
local function build(name: string)
	local b = decode(require(script.Parent[name .. "Data"]))
	local mesh = assert(assets:CreateEditableMesh(), "Mesh budget exhausted")
	local vertices = {}
	local colors = {}
	local count = buffer.readu16(b, 0)
	for p = 2, 6 * count, 6 do
		table.insert(
			vertices,
			mesh:AddVertex(Vector3.new(buffer.readi16(b, p), buffer.readi16(b, p + 2), buffer.readi16(b, p + 4)) / 1000)
		)
	end
	for p = 2 + 6 * count, buffer.len(b) - 9, 9 do
		local face = mesh:AddTriangle(
			vertices[1 + buffer.readu16(b, p)],
			vertices[1 + buffer.readu16(b, p + 2)],
			vertices[1 + buffer.readu16(b, p + 4)]
		)
		local rgb = buffer.readstring(b, p + 6, 3)
		local c = colors[rgb] or mesh:AddColor(Color3.fromRGB(string.byte(rgb, 1, 3)), 1)
		colors[rgb] = c
		mesh:SetFaceColors(face, { c, c, c })
	end
	local part =
		assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Color = Color3.new(1, 1, 1)
	templates[name] = part
end
function M.dragon(kind: string?): Model?
	local name = kind or "Starwing"
	local template = templates[name]
	if not template then
		local ok, err = pcall(build, name)
		template = templates[name]
		if not ok then
			warn(name, err)
			return nil
		end
	end
	local m = Instance.new("Model")
	local clone = (template :: MeshPart):Clone()
	clone.Parent = m
	return m
end
local atlas: EditableImage?
local function loadAtlas()
	local data = {}
	for i = 1, 8 do
		data[i] = require(script.Parent["Festive" .. i])
	end
	local size = Vector2.new(576, 384)
	local img = assert(assets:CreateEditableImage({ Size = size }), "Icon budget exhausted")
	img:WritePixelsBuffer(Vector2.zero, size, decode(table.concat(data)))
	atlas = img
end
local rects = {
	{ 10, 3, 190, 183 },
	{ 210, 9, 151, 169 },
	{ 380, 9, 185, 166 },
	{ 10, 202, 182, 162 },
	{ 194, 197, 171, 173 },
	{
		376,
		203,
		194,
		154,
	},
}
function M.icon(parent: GuiObject, id: number, x: number, y: number, d: number, z: number): ImageLabel?
	if not atlas and not pcall(loadAtlas) then
		return nil
	end
	local rect = rects[id]
	local icon = Instance.new("ImageLabel")
	icon.Name = "FestiveIcon"
	icon.ImageContent = Content.fromObject(atlas :: EditableImage)
	icon.ImageRectOffset = Vector2.new(rect[1], rect[2])
	icon.ImageRectSize = Vector2.new(rect[3], rect[4])
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Size = UDim2.fromOffset(d, d)
	icon.Position = UDim2.new(0.5, x, 0.5, y)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = z
	icon.BackgroundTransparency = 1
	icon.Parent = parent
	return icon
end
return M
