--!strict
-- Blender exports use 1/10000 stud positions and one sRGB color per triangle.
-- Mesh content is shared by all instances of the same joint, including UI previews.
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Run = game:GetService("RunService")
local Core = require(script.Parent.VoxelCore)
local folder = script.Parent:WaitForChild("MonsterGeometry")
type Section = { name: string, part: MeshPart, center: Vector3, source: EditableMesh }
local cache: { [string]: { Section } } = {}
local textures: { [string]: EditableImage } = {}
local Sculpt = {}

local function readTexture(encoded: string): EditableImage?
	local size = Vector2.new(144, 144)
	local image = Assets:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	local data = Encoding:Base64Decode(buffer.fromstring(encoded))
	local rgba = buffer.create(144 * 144 * 4)
	for i = 0, 144 * 144 - 1 do
		local pixel = buffer.readu16(data, i * 2)
		buffer.writeu8(rgba, i * 4, math.floor(pixel / 2048) * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 1, math.floor(pixel / 32) % 64 * 255 / 63)
		buffer.writeu8(rgba, i * 4 + 2, pixel % 32 * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 3, 255)
	end
	image:WritePixelsBuffer(Vector2.zero, size, rgba)
	return image
end

local function makeSection(row: any, image: EditableImage?): Section
	local mesh = assert(Assets:CreateEditableMesh(), "Mesh memory budget exhausted")
	local verts, faces = row[2], row[3]
	local lo = Vector3.one * math.huge
	local hi = -lo
	local points: { Vector3 } = {}
	for k = 1, #verts, 3 do
		local p = Vector3.new(verts[k], verts[k + 1], verts[k + 2]) / 10000
		lo = lo:Min(p)
		hi = hi:Max(p)
		table.insert(points, p)
	end
	local center = (lo + hi) * 0.5
	local ids: { number } = {}
	local normals: { number } = {}
	local uv: { number } = {}
	local blank = if image then mesh:AddUV(Vector2.new(0.012, 0.012)) else 0
	for k, p in points do
		ids[k] = mesh:AddVertex(p - center)
		normals[k] = mesh:AddNormal()
		local packed = row[4] and row[4][k]
		if image and packed then
			uv[k] = mesh:AddUV(Vector2.new(math.floor(packed / 4096), packed % 4096) / 4095)
		end
	end
	local colors: { [number]: number } = {}
	for k = 1, #faces, 4 do
		local hex = faces[k]
		-- Negative colors carry a fallback tint for projected front triangles.
		local projected = hex < 0 and image ~= nil
		if hex < 0 then
			hex = if projected then 0xffffff else -1 - hex
		end
		if not colors[hex] then
			colors[hex] =
				mesh:AddColor(Color3.fromRGB(math.floor(hex / 65536), math.floor(hex / 256) % 256, hex % 256), 1)
		end
		local f = mesh:AddTriangle(ids[faces[k + 1]], ids[faces[k + 2]], ids[faces[k + 3]])
		local color = colors[hex]
		mesh:SetFaceColors(f, { color, color, color })
		if projected then
			mesh:SetFaceUVs(f, { uv[faces[k + 1]], uv[faces[k + 2]], uv[faces[k + 3]] })
		elseif image then
			mesh:SetFaceUVs(f, { blank, blank, blank })
		end
		mesh:SetFaceNormals(f, { normals[faces[k + 1]], normals[faces[k + 2]], normals[faces[k + 3]] })
	end
	local fixed = Assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	mesh = assert(fixed, "Fixed mesh budget exhausted")
	local part =
		Assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = row[1]
	if image then
		part.TextureContent = Content.fromObject(image)
	end
	part.Size = (hi - lo):Max(Vector3.one * 0.004)
	part.Color = Color3.new(1, 1, 1)
	part.CanTouch = false
	part.CanCollide = false
	part.Massless = true
	part.DoubleSided = true
	part.Material = Enum.Material.SmoothPlastic
	if part.Name:match("^Light_") or part.Name:match("^Rotor") then
		part.Material = Enum.Material.Neon
		part:SetAttribute("KeepColor", true)
		part.CastShadow = false
	end
	return { name = part.Name, part = part, center = center, source = mesh }
end

local function prepare(module: ModuleScript)
	local sections: { Section } = {}
	local data = require(module)
	local image: EditableImage? = nil
	if data.texture then
		local ok, result = pcall(readTexture, data.texture)
		if ok and result then
			image = result
			textures[module.Name] = result
		end
	end
	for _, row in data.sections or data do
		table.insert(sections, makeSection(row, image))
	end
	cache[module.Name] = sections
end

-- Finish before controllers connect. Factory.Create stays synchronous even in cutscenes.
if Run:IsClient() or not Run:IsRunning() then
	local queue = folder:GetChildren()
	-- Limit overlapping temporary meshes while converting the sculpts to fixed-size data.
	local remaining = math.min(3, #queue)
	table.sort(queue, function(a, b)
		return a.Name > b.Name
	end)
	local failed = false
	local function worker()
		while not failed do
			local item = table.remove(queue)
			if not item then
				break
			end
			if item:IsA("ModuleScript") then
				local ok, reason = pcall(prepare, item)
				if not ok then
					if not failed then
						warn("Monster meshes unavailable; using backup geometry", reason)
					end
					failed = true
				end
			end
		end
		remaining -= 1
	end
	for _ = 1, remaining do
		task.spawn(worker)
	end
	while remaining > 0 do
		task.wait()
	end
end

function Sculpt.build(model: Model, key: string, scale: number): number?
	local sections = cache[key]
	if not sections then
		return nil
	end
	local parts: { [string]: MeshPart } = {}
	local centers: { [string]: Vector3 } = {}
	for _, section in sections do
		local part = section.part:Clone()
		part.Size *= scale
		part.Parent = model
		parts[section.name] = part
		centers[section.name] = section.center * scale
	end
	local body = parts.Body
	body.Anchored = true
	body.Massless = false
	body.CFrame = CFrame.identity
	model.PrimaryPart = body
	local function bind(name: string, parent: string)
		Core.WeldTo(parts[parent], parts[name], CFrame.new(centers[name] - centers[parent]))
	end
	for _, name in { "Tail1", "Tail2", "TailTip" } do
		if parts[name] then
			bind(name, if name == "TailTip" then "Tail2" elseif name == "Tail2" then "Tail1" else "Body")
		end
	end
	for name in parts do
		if name ~= "Body" and not name:match("^Tail") and not name:match("^Light_") then
			bind(name, "Body")
		end
	end
	for name in parts do
		local parent = name:match("^Light_(.+)")
		if parent then
			bind(name, parent)
		end
	end
	model:SetAttribute("BlenderMesh", true)
	model:SetAttribute("SculptTexture", textures[key] ~= nil)
	return centers.Body.Y + 0.06 * scale
end
return Sculpt
