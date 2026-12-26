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
local monoCache: { [string]: { Section } } = {}
local monoFailed: { [string]: boolean } = {}
local textures: { [string]: EditableImage } = {}
local Sculpt = {}
local Detail = require(script.Parent.MonsterDetail)

local function readTexture(encoded: string, side: number): EditableImage?
	local size = Vector2.new(side, side)
	local image = Assets:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	local data = Encoding:Base64Decode(buffer.fromstring(encoded))
	local rgba = buffer.create(side * side * 4)
	for i = 0, side * side - 1 do
		local pixel = buffer.readu16(data, i * 2)
		buffer.writeu8(rgba, i * 4, math.floor(pixel / 2048) * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 1, math.floor(pixel / 32) % 64 * 255 / 63)
		buffer.writeu8(rgba, i * 4 + 2, pixel % 32 * 255 / 31)
		buffer.writeu8(rgba, i * 4 + 3, 255)
	end
	image:WritePixelsBuffer(Vector2.zero, size, rgba)
	return image
end

local function unpackRGB(value: number): (number, number, number)
	return math.floor(value / 65536), math.floor(value / 256) % 256, value % 256
end

local function toNeutralShade(hex: number): Color3
	local r, g, b = unpackRGB(hex)
	local lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255
	-- Preserve dark eyes & deep crevices while lifting body luminance so Silver/Gold/Ruby/Frost
	-- read cleanly on every species regardless of how dark or saturated the original palette is.
	local shade = if lum < 0.11 then 0.16 + lum * 0.8 else 0.58 + lum * 0.42
	return Color3.new(shade, shade, shade)
end

local function makeSection(row: any, image: EditableImage?, grayscale: boolean?): Section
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
	-- Positions can coincide at a seam. Preserve per-corner data and never
	-- share automatic normals across different source vertices.
	local positions: { [Vector3]: number } = {}
	local explicit: { [number]: number } = {}
	local coordinates: { [number]: number } = {}
	local useImage = if grayscale then nil else image
	local blank = if useImage then mesh:AddUV(Vector2.new(0.012, 0.012)) else 0
	for k, p in points do
		local vertex = positions[p] or mesh:AddVertex(p - center)
		positions[p] = vertex
		ids[k] = vertex
		local normal = row[5] and row[5][k]
		if normal and normal ~= 0x7f7f7f then
			local x, y, z = unpackRGB(normal)
			normals[k] = explicit[normal] or mesh:AddNormal(Vector3.new(x - 127, y - 127, z - 127).Unit)
			explicit[normal] = normals[k]
		else
			normals[k] = mesh:AddNormal()
		end
		local packed = row[4] and row[4][k]
		if useImage and packed then
			uv[k] = coordinates[packed] or mesh:AddUV(Vector2.new(math.floor(packed / 4096), packed % 4096) / 4095)
			coordinates[packed] = uv[k]
		end
	end
	local colors: { [number]: number } = {}
	local function tint(hex: number): number
		if not colors[hex] then
			local col = if grayscale then toNeutralShade(hex) else Color3.fromRGB(unpackRGB(hex))
			colors[hex] = mesh:AddColor(col, 1)
		end
		return colors[hex]
	end
	for k = 1, #faces, 4 do
		local hex = faces[k]
		-- Negative colors carry a fallback tint for projected front triangles.
		local projected = hex < 0 and useImage ~= nil
		if hex < 0 then
			hex = if projected then 0xffffff else -1 - hex
		end
		local a, b, c = faces[k + 1], faces[k + 2], faces[k + 3]
		if ids[a] == ids[b] or ids[b] == ids[c] or ids[c] == ids[a] then
			continue
		end
		local f = mesh:AddTriangle(ids[a], ids[b], ids[c])
		local rgb = row[6]
		if not projected and rgb and rgb[a] and rgb[b] and rgb[c] then
			mesh:SetFaceColors(f, { tint(rgb[a]), tint(rgb[b]), tint(rgb[c]) })
		else
			local color = tint(hex)
			mesh:SetFaceColors(f, { color, color, color })
		end
		if projected then
			mesh:SetFaceUVs(f, { uv[faces[k + 1]], uv[faces[k + 2]], uv[faces[k + 3]] })
		elseif useImage then
			mesh:SetFaceUVs(f, { blank, blank, blank })
		end
		mesh:SetFaceNormals(f, { normals[faces[k + 1]], normals[faces[k + 2]], normals[faces[k + 3]] })
	end
	mesh:RemoveUnused()
	local fixed = Assets:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	mesh = assert(fixed, "Fixed mesh budget exhausted")
	local part =
		Assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = row[1]
	if useImage then
		part.TextureContent = Content.fromObject(useImage)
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
		if not grayscale then
			part:SetAttribute("KeepColor", true)
		end
		part.CastShadow = false
	end
	return { name = part.Name, part = part, center = center, source = mesh }
end

local function findGeometryModule(key: string): ModuleScript?
	local direct = folder:FindFirstChild(key)
	if direct and direct:IsA("ModuleScript") then
		return direct
	end
	local mysFolder = folder:FindFirstChild("Mystery")
	local mysMod = mysFolder and mysFolder:FindFirstChild(key)
	if mysMod and mysMod:IsA("ModuleScript") then
		return mysMod
	end
	return nil
end

local function prepareMono(key: string): { Section }?
	if monoCache[key] then
		return monoCache[key]
	end
	if monoFailed[key] then
		return nil
	end
	local module = findGeometryModule(key)
	if not module then
		monoFailed[key] = true
		return nil
	end
	local sections: { Section } = {}
	local data = require(module)
	for _, row in data.sections or data do
		local ok, section = pcall(makeSection, row, nil, true)
		if not ok then
			for _, partial in sections do
				partial.part:Destroy()
				partial.source:Destroy()
			end
			monoFailed[key] = true
			return nil
		end
		table.insert(sections, section)
	end
	monoCache[key] = sections
	return sections
end

local function prepare(module: ModuleScript)
	local sections: { Section } = {}
	local data = require(module)
	local image: EditableImage? = nil
	if data.texture then
		local ok, result = pcall(readTexture, data.texture, data.side or 144)
		if ok and result then
			image = result
			textures[module.Name] = result
		end
	end
	for _, row in data.sections or data do
		local ok, section = pcall(makeSection, row, if row[4] then image else nil)
		if not ok then
			for _, partial in sections do
				partial.part:Destroy()
				partial.source:Destroy()
			end
			if image then
				textures[module.Name] = nil
				image:Destroy()
			end
			error(section)
		end
		table.insert(sections, section)
	end
	cache[module.Name] = sections
end

-- Warm the initial biome and the six detailed Mystery rigs. Reserving the
-- entire world up front leaves no working memory for a first-time hatch.
local preparing: { [string]: boolean } = {}
local retryAt: { [string]: number } = {}
if Run:IsClient() or not Run:IsRunning() then
	local monsters = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"):WaitForChild("Monsters"))
	local function warm(id: string)
		local module = findGeometryModule(id)
		if module then
			local ok, reason = pcall(prepare, module)
			if not ok then
				warn("Monster mesh deferred", id, reason)
			end
		end
	end
	for _, spec in monsters.ByBiome.starter_meadow or {} do
		warm(spec.Id)
	end
	for index, spec in monsters.MysteryList do
		if index > 6 then
			break
		end
		warm(spec.Id)
	end
end
function Sculpt.build(model: Model, key: string, scale: number, mutation: string?): number?
	local isMutated = mutation ~= nil and mutation ~= "Normal"
	local sections = cache[key]
	if not sections and (Run:IsClient() or not Run:IsRunning()) then
		local module = findGeometryModule(key)
		while preparing[key] do
			task.wait()
		end
		if module and not cache[key] and os.clock() >= (retryAt[key] or 0) then
			preparing[key] = true
			local ok = pcall(prepare, module)
			preparing[key] = nil
			if not ok then
				retryAt[key] = os.clock() + 15
			end
		end
		sections = cache[key]
	end
	if not sections then
		return nil
	end

	local usingMono = false
	if isMutated then
		local mono = prepareMono(key)
		if mono then
			sections = mono
			usingMono = true
		end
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
		local target = if parts[parent] then parent else "Body"
		Core.WeldTo(parts[target], parts[name], CFrame.new(centers[name] - centers[target]))
	end
	for _, name in { "Tail1", "Tail2", "TailTip" } do
		if parts[name] then
			local parent = if name == "TailTip"
				then (if parts.Tail2 then "Tail2" elseif parts.Tail1 then "Tail1" else "Body")
				elseif name == "Tail2" then (if parts.Tail1 then "Tail1" else "Body")
				else "Body"
			bind(name, parent)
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
	model:SetAttribute("MutationMono", usingMono)
	model:SetAttribute("SculptTexture", (not usingMono) and textures[key] ~= nil)
	if not usingMono and Run:IsClient() and textures[key] and textures[key].Size.X ~= 48 then
		Detail.track(model, key, parts, textures[key])
	end
	return centers.Body.Y + 0.06 * scale
end
return Sculpt
