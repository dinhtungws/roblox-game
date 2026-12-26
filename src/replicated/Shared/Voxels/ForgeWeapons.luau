--!strict
-- Local Studio preview only. Never replicate EditableMesh or EditableImage content.
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local core = require(script.Parent.VoxelCore)
local folder = script.Parent:WaitForChild("ForgeGeometry")
type Payload = { count: number, geometry: string, texture: string }
type Template = { mesh: EditableMesh, image: EditableImage, part: MeshPart, center: Vector3 }
local templates: { [string]: Template } = {}
local Forge = {}
local SIDE = 192

local function decode(value: string): buffer
	return encoding:Base64Decode(buffer.fromstring(value))
end

local function build(data: Payload): Template
	local geo = decode(data.geometry)
	local mesh = assert(assets:CreateEditableMesh(), "Mesh budget exhausted")
	local vertices: { number } = {}
	local uv: { number } = {}
	local normals: { number } = {}
	local low = Vector3.one * math.huge
	local high = -low
	for i = 0, data.count - 1 do
		local k = i * 13
		local point = Vector3.new(buffer.readi16(geo, k), buffer.readi16(geo, k + 2), buffer.readi16(geo, k + 4)) / 4000
		low = low:Min(point)
		high = high:Max(point)
		vertices[i + 1] = mesh:AddVertex(point)
		uv[i + 1] = mesh:AddUV(Vector2.new(buffer.readu16(geo, k + 6), buffer.readu16(geo, k + 8)) / 65535)
		local normal = Vector3.new(buffer.readi8(geo, k + 10), buffer.readi8(geo, k + 11), buffer.readi8(geo, k + 12))
		normals[i + 1] = if normal.Magnitude > 0 then mesh:AddNormal(normal.Unit) else mesh:AddNormal()
	end
	local center = (low + high) / 2
	for _, vertex in vertices do
		mesh:SetPosition(vertex, mesh:GetPosition(vertex) - center)
	end
	for k = data.count * 13, buffer.len(geo) - 6, 6 do
		local a, b, c = buffer.readu16(geo, k) + 1, buffer.readu16(geo, k + 2) + 1, buffer.readu16(geo, k + 4) + 1
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceUVs(face, { uv[a], uv[b], uv[c] })
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
	end
	local fixed = assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local source = assert(fixed, "Fixed mesh unavailable")
	local part =
		assets:CreateMeshPartAsync(Content.fromObject(source), { CollisionFidelity = Enum.CollisionFidelity.Box })
	local pixels = decode(data.texture)
	local size = Vector2.new(SIDE, SIDE)
	local image = assert(assets:CreateEditableImage({ Size = size }), "Texture budget exhausted")
	local rgba = buffer.create(SIDE * SIDE * 4)
	for i = 0, SIDE * SIDE - 1 do
		local p = buffer.readu16(pixels, i * 2)
		buffer.writeu8(rgba, i * 4, math.floor(p / 2048) * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 1, math.floor(p / 32) % 64 * 255 / 63)
		buffer.writeu8(rgba, i * 4 + 2, p % 32 * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 3, 255)
	end
	image:WritePixelsBuffer(Vector2.zero, size, rgba)
	part.TextureContent = Content.fromObject(image)
	part.Name = "ForgedBlade"
	part.Size = high - low
	part.Material = Enum.Material.Metal
	part.Color = Color3.new(1, 1, 1)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return { mesh = source, image = image, part = part, center = center }
end

-- Build once before the synchronous model factory is exposed to controllers.
for _, child in folder:GetChildren() do
	if child:IsA("ModuleScript") then
		local ok, result = pcall(function(): Template
			return build(require(child))
		end)
		if ok then
			templates[child.Name] = result
		else
			warn("VIS40 fallback", child.Name, result)
		end
	end
end

function Forge.mount(
	id: string,
	model: Model,
	handle: BasePart,
	anchored: boolean,
	left: boolean,
	pair: boolean,
	spacing: number
): boolean
	local template = templates[id]
	if not template then
		return false
	end
	for i = 1, if pair then 2 else 1 do
		local mirrored = if i == 1 then left else not left
		local piece = template.part:Clone()
		local cf = CFrame.new(if i == 2 then -spacing else 0, 0, 0)
			* CFrame.Angles(0, if mirrored then math.pi else 0, 0)
			* CFrame.new(template.center)
		piece.Anchored = anchored
		if anchored then
			piece.CFrame = cf
		else
			core.WeldTo(handle, piece, cf)
		end
		piece.Parent = model
	end
	handle.Transparency = 1
	model:SetAttribute("VIS40", true)
	return true
end
-- The six server display stands keep their replicated collision and placement.
-- Replace only their local appearance when streaming brings them into view.
local function decorate(item: Instance)
	if not item:IsA("Model") or not item.Name:match("^DisplayWeapon_") then
		return
	end
	local id = item:GetAttribute("WeaponStyle")
	local template = if typeof(id) == "string" then templates[id] else nil
	if not template or item:FindFirstChild("ForgedBlade") or not item:IsDescendantOf(workspace) then
		return
	end
	local bounds = item:GetBoundingBox()
	local piece = template.part:Clone()
	local size = piece.Size
	piece.Size = size * math.min(1.8 / size.X, 4.2 / size.Y)
	piece.CFrame = bounds
	piece.Anchored = true
	for _, child in item:GetChildren() do
		if child:IsA("BasePart") then
			child.LocalTransparencyModifier = 1
		end
	end
	piece.Parent = item
end
if game:GetService("RunService"):IsClient() then
	workspace.DescendantAdded:Connect(function(item)
		if item:IsA("Model") and item.Name:match("^DisplayWeapon_") then
			task.defer(decorate, item)
		end
	end)
	for _, item in workspace:GetDescendants() do
		decorate(item)
	end
end
return Forge
