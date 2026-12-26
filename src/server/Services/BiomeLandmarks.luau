--!strict

-- Non-interactive scenery. Keep the valley, flying camera path and all door
-- approaches clear by building on the outer terrace and beyond the backstop.
local RS = game:GetService("ReplicatedStorage")
local Biomes = require(RS:WaitForChild("Config"):WaitForChild("Biomes"))
local Landmarks = {}
local v = Vector3.new
local cf = CFrame.new
local hex = Color3.fromHex
local neon = Enum.Material.Neon
local cream = hex("FFF3CE")
local navy = hex("212A53")
local amber = hex("FFB631")
local mint = hex("4AFFDD")

local function painter(parent: Instance, name: string, origin: CFrame)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return function(
		id: string,
		color: Color3,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		roll: number?,
		lit: boolean?,
		yaw: number?
	)
		local p = Instance.new("Part")
		p.Name = id
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = not lit and h > 0.5
		p.Material = if lit then neon else Enum.Material.SmoothPlastic
		p.Size = v(w, h, d)
		p.Color = color
		p.CFrame = origin * cf(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), math.rad(roll or 0))
		p.Parent = model
		return p
	end
end

function Landmarks.Promenade(lobby: Instance)
	local b = painter(lobby, "HuntersWalk", CFrame.identity)
	-- Leave the lawn open between the plots, with stepping stones towards the hunt.
	for i = 0, 8 do
		local z = -50 + i * 7
		for _, s in { -1, 1 } do
			b("Chevron", cream, s * 1.1, 0.035, z, 2.8, 0.12, 0.65, 0, false, -s * 36)
		end
	end
	for _, s in { -1, 1 } do
		for _, z in { -14, 40, 94 } do
			b("GatePath", hex("EAB877"), s * 15.54, 0, z, 16.5, 0.18, 7.28)
			for j = -1, 1 do
				b("Tread", cream, s * (15.54 + j * 4.8), 0.115, z, 3.98, 0.08, 5.92)
			end
		end
		-- Twin standards frame the entrance without covering the hunting sign.
		b("Base", navy, s * 16, 1, -49, 4.6, 2, 4.6)
		b("Brass", amber, s * 16, 2, -49, 4, 0.55, 4)
		b("Standard", navy, s * 16, 9, -49, 1.16, 14, 1.16)
		b("Arm", amber, s * 18.6, 15, -49, 8, 0.6, 0.78)
		b("Banner", hex("E94256"), s * 19.5, 10.7, -49, 5.3, 8.23, 0.47)
		b("Hem", amber, s * 19.5, 6.8, -49, 5.42, 0.63, 0.52)
		b("Emblem", cream, s * 19.5, 11, -48.69, 2.56, 2.56, 0.24, 45)
		b("Ruby", hex("FF7046"), s * 19.5, 11, -48.48, 1.23, 1.23, 0.2, 45, true)
		b("Finial", amber, s * 16, 16.87, -49, 2.15, 2.15, 1.7, 45, true)
	end
	b("SpawnBorder", navy, 0, 0.2, 18, 13, 0.28, 13, 0, false, 45)
	b("Sunstone", amber, 0, 0.38, 18, 11.9, 0.19, 11.9, 0, false, 45)
	b("Enamel", hex("277E92"), 0, 0.5, 18, 10.94, 0.12, 10.94, 0, false, 45)
	b("NorthStar", cream, 0, 0.58, 18, 4, 0.1, 4, 0, false, 45)
	for _, s in { -1, 1 } do
		b("Needle", cream, 0, 0.59, 18 + s * 3.65, 1, 0.1, 4)
		b("Point", cream, s * 3.46, 0.59, 18, 3.5, 0.1, 1)
	end
	b("Jewel", amber, 0, 0.69, 18, 2, 0.17, 2, 0, true, 45)
end

local function windmill(origin: CFrame, parent: Instance)
	local b = painter(parent, "CloverMill", origin)
	local roof = hex("D9454B")
	local oak = hex("824236")
	b("Tower", cream, 0, 12, 0, 18, 24, 18)
	b("Foot", oak, 0, 2, 0, 20, 4, 20)
	b("Rim", oak, 0, 22, 0, 22, 2, 22)
	for i = 1, 4 do
		b("Roof", if i % 2 == 0 then roof else hex("FA624B"), 0, 22 + i * 3, 0, 26 - i * 5, 3, 26 - i * 5)
	end
	for _, s in { -1, 1 } do
		b("Window", navy, s * 5, 8, 9, 3, 5, 0.64)
		b("Glass", amber, s * 5, 8, 9.4, 1.8, 3.3, 0.45, 0, true)
	end
	for i = 0, 3 do
		local r = 25 + 90 * i
		local a = math.rad(r)
		b("Spar", oak, -9 * math.sin(a), 18 + 9 * math.cos(a), 13, 1.28, 20, 1.26, r)
		b(
			"Canvas",
			cream,
			-13 * math.sin(a) + 2 * math.cos(a),
			18 + 13 * math.cos(a) + 2 * math.sin(a),
			13,
			3.1,
			11,
			0.6,
			r
		)
	end
	b("Hub", amber, 0, 18, 12, 4.44, 4.44, 6, 45)
end

local function ruins(origin: CFrame, parent: Instance)
	local b = painter(parent, "SunTemple", origin)
	for i = 1, 7 do
		b("Stair", if i % 2 == 0 then hex("F9BB64") else hex("D5783B"), 0, i * 3 - 1.5, 0, 50 - i * 5, 3, 50 - i * 5)
	end
	for _, s in { -1, 1 } do
		b("Obelisk", navy, s * 12, 16, 7, 5, 32, 5)
		b("Crown", amber, s * 12, 33, 7, 5.7, 3, 5.7)
		b("Glyph", mint, s * 12, 23, 9.6, 1, 12, 0.48, 0, true)
	end
	b("Lintel", navy, 0, 30, 7, 31, 4, 6)
	b("Sun", amber, 0, 31, 10, 10, 10, 3, 45)
	b("SolarCore", cream, 0, 31, 12, 6.56, 6.56, 2, 45, true)
end

local function glacier(origin: CFrame, parent: Instance)
	local b = painter(parent, "GlacierFort", origin)
	for i = -2, 2 do
		local h = 44 - 11 * math.abs(i)
		local x = i * 10
		b("Tower", hex("77B7EC"), x, h / 2, 0, 10, h, 14)
		b("Window", navy, x, h - 7, 7, 4, 8, 1)
		b("Beacon", mint, x, h - 7, 7.6, 2, 6, 0.3, 0, true)
		b("Frost", cream, x, h, 0, 12, 2, 16)
		for j = 1, 3 do
			b("Spire", hex("4481CE"), x, h + j * 3, 0, 14 - j * 3.5, 4, 15 - j * 3.5)
		end
		b("Tip", hex("B4FFFF"), x, h + 13, 0, 3.3, 6, 3.3, 0, true)
	end
end

local function skyline(origin: CFrame, parent: Instance)
	local b = painter(parent, "PulseDistrict", origin)
	for i = -2, 2 do
		local x = i * 16
		local h = ({ 38, 60, 44, 76, 30 })[i + 3]
		local c = if i % 2 == 0 then mint else hex("FF54D6")
		b("Highrise", navy, x, h / 2, 0, 14, h, 14)
		b("Penthouse", hex("5268AD"), x, h + 2, 0, 11, 6, 12)
		b("Mast", c, x, h + 8, 0, 0.9, 11, 0.9, 0, true)
		b("Spine", c, x - 5, 0.5 * h, 7, 1.25, h - 3, 0.47, 0, true)
		for j = 1, 5 do
			b("Windows", c, x + 2, h - 5 * j, 7, 7.43, 1.4, 0.58, 0, true)
		end
	end
end

local function planet(origin: CFrame, parent: Instance)
	local b = painter(parent, "HaloMoon", origin)
	for i = -3, 3 do
		local size = ({ 16, 26, 32, 35, 32, 26, 16 })[i + 4]
		b("CloudBand", if i % 2 == 0 then hex("F575BC") else hex("B94AD4"), 0, i * 4.7, 0, size, 4.7, size)
	end
	for i = 1, 20 do
		local a = i * math.pi / 10
		b(
			"Orbit",
			if i % 4 == 0 then mint else amber,
			28 * math.cos(a),
			0,
			28 * math.sin(a),
			2,
			1.28,
			8.98,
			0,
			true,
			-i * 18
		)
	end
	b("Satellite", mint, 23, 17, 3, 6.5, 6.5, 6.5, 35, true)
end

-- One palette per biome, shared by the floor and both tiers of cliffs.
-- Keep these local to scenery so unlock banners and trail colours stay unchanged.
local palettes: { { Color3 } } = {
	{ hex("92DC59"), hex("81D04D"), hex("805144"), hex("72433A") },
	{ hex("FFDA87"), hex("F6C875"), hex("BB6550"), hex("AB5643") },
	{ hex("F1FAFF"), hex("DBF0FF"), hex("7CA8D5"), hex("7199CA") },
	{ hex("558ECC"), hex("457CC0"), hex("334773"), hex("2C3B66") },
	{ hex("B886EA"), hex("A974E1"), hex("604B91"), hex("523F80") },
	{ hex("F7E8C7"), hex("60CFCB"), hex("E5D4AF"), hex("CFBF9E") },
	{ hex("494753"), hex("363440"), hex("393847"), hex("302F3D") },
	{ hex("B197DB"), hex("8E75BD"), hex("70463E"), hex("583435") },
	{ hex("FAE9C7"), hex("E4B09A"), hex("D9C9B3"), hex("C9B99E") },
	{ hex("554654"), hex("393340"), hex("393244"), hex("302C40") },
}

local function tree(parent: Instance, origin: CFrame, index: number, scale: number, pink: boolean)
	local b = painter(parent, "Grove", origin)
	local function block(
		id: string,
		c: Color3,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		roll: number?,
		yaw: number?
	)
		b(id, c, x * scale, y * scale, z * scale, w * scale, h * scale, d * scale, roll, false, yaw)
	end
	local bark = hex("70433A")
	if index == 2 then
		for i = 0, 4 do
			block(
				"Bark",
				if i % 2 == 0 then hex("BB7742") else hex("D58C50"),
				i * 0.53,
				1.5 + i * 3,
				0,
				2.1,
				3.3,
				2.1,
				-10
			)
		end
		for j = 0, 6 do
			local a = j * 360 / 7
			for k = 1, 2 do
				local r = if k == 1 then 2.5 else 6.7
				block(
					"Frond",
					if j % 2 == 0 then hex("5ABB59") else hex("8AD94F"),
					2.5 + r * math.cos(math.rad(a)),
					if k == 1 then 15.9 else 14.6,
					-r * math.sin(math.rad(a)),
					5.7,
					1.2,
					if k == 1 then 3.4 else 2.5,
					if k == 1 then 18 else -46,
					a
				)
			end
		end
		block("Coconuts", bark, 2.8, 14.4, 1, 3, 2, 2)
	elseif index == 3 then
		block("Cedar", bark, 0, 4, 0, 2.5, 8, 2.5)
		for j = 0, 3 do
			local w = 13 - 3 * j
			block("Bough", hex("287989"), 0, 5 + 4 * j, 0, w, 3.6, w)
			block("Snow", hex("F0FCFF"), 0, 6.7 + 4 * j, 0, w + 0.6, 1.7, w + 0.6)
		end
		block("Tip", hex("F0FCFF"), 0, 21, 0, 2, 3, 2)
	elseif index == 4 then
		block("Core", navy, 0, 8, 0, 6, 16, 6)
		for i = 1, 3 do
			block("Tier", hex("4862A6"), 0, i * 5, 0, 10 - i, 3.5, 10 - i)
			block("Band", mint, 0, i * 5 + 1.9, 0, 10 - i, 0.4, 10 - i)
		end
		block("Antenna", mint, 1, 19, 0, 0.7, 6, 0.7)
	else
		local dark = if pink then hex("DD689D") elseif index == 5 then hex("7647BD") else hex("33984C")
		local mid = if pink then hex("FF93BC") elseif index == 5 then hex("B268ED") else hex("56BF4C")
		local light = if pink then hex("FFD7E4") elseif index == 5 then hex("66EADF") else hex("98DB4F")
		block("Root", bark, 0, 0.8, 0, 4, 1.6, 4)
		block("Trunk", bark, 0, 5, 0, 2.6, 10, 2.6)
		block("Fork", bark, -2, 7, 0, 2, 6, 2, 43)
		block("Crown", dark, 0, 10, 0, 11, 5, 10)
		block("Spray", mid, -4, 11, 1, 7, 5, 7)
		block("Spray", mid, 4, 12, -1, 6, 6, 7)
		block("Crown", mid, 0, 14, 0, 8, 5, 8)
		block("Sunlit", light, -1, 16, 0, 5, 3, 5)
		block("Sunlit", light, 1, 12, 4, 5, 3, 4)
	end
end

function Landmarks.Orchard(parent: Instance, pos: Vector3, scale: number, pink: boolean)
	tree(parent, cf(pos), 1, scale, pink)
end

-- A single level collider supports each floor. Alternate squares are only decorative.
function Landmarks.Checkers(parent: Instance, biome: Biomes.BiomeConfig)
	local size = biome.BoundsSize
	local b = painter(parent, "Checkerboard", cf(biome.CenterPosition))
	local colors = palettes[biome.Order]
	-- Keep the flight lane quiet and let the checks grow stronger at the edges.
	local tiles: { Color3 } = {}
	for col = 0, size.X / 10 - 1 do
		local distance = math.abs((col + 0.5) * 20 / size.X - 1)
		tiles[col] = colors[1]:Lerp(colors[2], if biome.Order >= 6 then 0.9 else 0.3 + 0.7 * distance)
	end
	for row = 0, size.Z / 10 - 1 do
		local along = (row + 0.5) * 10
		local z = size.Z / 2 - along
		for col = row % 2, size.X / 10 - 1, 2 do
			b("Tile", tiles[col], (col + 0.5) * 10 - size.X / 2, -0.2, z, 10, 0.42, 10)
		end
	end
end

function Landmarks.Colors(index: number): { Color3 }
	return palettes[index]
end

function Landmarks.Ridges(parent: Instance, biome: Biomes.BiomeConfig, side: number)
	local entry = Biomes.GetEntryZ(biome)
	local half = biome.BoundsSize.X / 2
	local rng = Random.new(5423 + biome.Order * 71 + side)
	local b = painter(parent, "TerracedRidge", cf(side * half, biome.CenterPosition.Y, entry))
	for level = 0, 1 do
		local top = 36 + 32 * level
		local start = level * 24
		local width = if level == 0 then 24 else 32
		for row = 0, biome.BoundsSize.Z / 8 - 1 do
			local along = 8 * row + 4
			local colors = palettes[biome.Order]
			local x = side * (start + width / 2)
			if level == 1 then
				b("Foundation", colors[4], x, 16, -along, width, 40, 8)
				for layer = 0, 2 do
					-- Dark foot, sunlit upper strata, and broad seams instead of a second checkerboard.
					local shade = 0.12 + 0.34 * layer + 0.15 * (math.floor((row + layer) / 4) % 2)
					local stone = colors[4]:Lerp(colors[3], shade):Lerp(cream, 0.055 * layer)
					b("Bedrock", stone, x, 41 + 10 * layer, -along, width, 10, 8)
				end
			end
			local depth = rng:NextInteger(1, 3) * 2
			b("Fringe", colors[1 + row % 2], side * (start - 0.45), top - 2 - depth / 2, -along, 1.2, depth, 8)
			if row % 3 == 1 then
				b("Fringe", colors[1 + row % 2], side * (start - 0.45), top - 3 - depth, -along + 2, 1.2, 2, 4)
			end
			for col = 0, width / 8 - 1 do
				local lip = if col == 0 then 1.1 else 0
				b(
					"Sod",
					colors[1 + (row + col) % 2],
					side * (start + 4 + 8 * col - lip / 2),
					top - 1,
					-along,
					8 + lip,
					2,
					8
				)
			end
		end
		for j = 0, 5 do
			local along = j * 40 + rng:NextInteger(11, 29)
			local z = entry - along
			local x = side * (half + start + width / 2 + rng:NextInteger(-3, 3))
			local pos = v(x, biome.CenterPosition.Y + top, z)
			local colors = palettes[biome.Order]
			if level == 1 and math.abs(z - biome.CenterPosition.Z - side * 40) < 30 then
				continue
			end
			if (j + level + side) % 3 ~= 0 then
				tree(
					parent,
					cf(pos) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0),
					biome.Order,
					rng:NextNumber(0.8, 1.32),
					false
				)
			end
			local rock = painter(parent, "Outcrop", cf(pos + v(0, 0, if j % 2 == 0 then -11 else 11)))
			rock("Stone", colors[3]:Lerp(cream, 0.42), 0, 1, 0, 5, 2, 4)
			rock("Stone", colors[3]:Lerp(cream, 0.62), 1, 2.3, 0, 2.8, 1, 3)
			rock("Bud", biome.AccentColor, -3, 1.5, 1, 1.2, 3, 1.2, 18)
		end
	end
end

-- A stepped skyline and a compass star mark the far end of the flight lane.
function Landmarks.Summit(parent: Instance, biome: Biomes.BiomeConfig)
	local b = painter(parent, "Starfall", cf(biome.CenterPosition - v(0, 0, biome.BoundsSize.Z / 2)))
	local colors = palettes[biome.Order]
	for i = -8, 8 do
		local x = i * 16
		local h = ({ 90, 78, 68, 85, 97, 78, 68, 73, 68 })[math.abs(i) + 1]
		local depth = if math.abs(i) < 5 then 5 else 1
		b("Basalt", colors[3 + i % 2], x, h / 2, -8 + depth / 2, 16, h, 16 + depth)
		b("Crest", colors[1 + i % 2], x, h, -8 + depth / 2, 16, 4, 18 + depth)
		b("Facet", colors[2], x + 3, h - 4, depth + 0.6, 8, 5, 1)
		if i % 3 == 1 then
			b("Shard", hex("9CE9FF"), x, h + 8, -5, 6, 18, 7, 14)
			b("Shard", hex("CF83FF"), x + 5, h + 5, -5, 5, 12, 6, -20)
		end
	end
	for _, s in { -1, 1 } do
		for j = 1, 3 do
			local x = s * (31 + j * 12)
			local y = 39 + 3 * (j - 1) ^ 2
			b("Star", mint, x, y, 5.9, 3, 3, 1, 45, true)
			b("Ray", cream, x, y, 5.6, 1, 8, 1)
			b("Ray", cream, x, y, 5.6, 7, 1, 1)
		end
	end
	b("Frame", hex("352361"), 0, 39, 6, 43, 43, 3, 45)
	b("Gold", amber, 0, 39, 8, 39, 39, 2, 45)
	b("Sky", navy, 0, 39, 10, 36, 36, 2, 45)
	for angle = 0, 135, 45 do
		b(
			"Corona",
			if angle % 90 == 0 then cream else hex("BF86FF"),
			0,
			39,
			12,
			3,
			if angle % 90 == 0 then 39 else 23,
			1,
			angle
		)
	end
	b("Halo", amber, 0, 39, 13, 16, 16, 2, 45)
	b("Heart", mint, 0, 39, 15, 11, 11, 2, 45, true)
end

-- Expansion scenery uses floor-relative coordinates, +Z toward the entrance.
local function expansion(parent: Instance, biome: Biomes.BiomeConfig)
	local id = biome.Order
	local b = painter(parent, biome.Name, cf(biome.CenterPosition))

	local stone = palettes[id][3]
	local dark = palettes[id][4]
	local coral = hex("FA8386")
	local brass = hex("CB8346")
	local iron = hex("262332")
	local red = hex("BD392F")
	local gold = hex("F5BA52")
	local lava = hex("FF641A")
	local violet = hex("7451AA")
	local bark = hex("482A36")
	local white = hex("FFF7EB")
	local function orb(label: string, c: Color3, p: Vector3, size: Vector3, angle: number?, lit: boolean?)
		local part = b(label, c, p.X, p.Y, p.Z, size.X, size.Y, size.Z, angle, lit)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	local function line(label: string, c: Color3, a: Vector3, d: Vector3, w: number, lit: boolean?)
		local p = b(label, c, 0, 0, 0, w, w, (a - d).Magnitude, 0, lit)
		p.CFrame = cf(biome.CenterPosition) * CFrame.lookAt((a + d) / 2, d)
		return p
	end
	local function drum(
		label: string,
		c: Color3,
		x: number,
		y: number,
		z: number,
		width: number,
		h: number,
		lit: boolean?
	)
		local p = b(label, c, x, y, z, h, width, width, 90, lit)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function reef(x: number, y: number, z: number, k: number)
		local base = v(x, y, z)
		line("Elkhorn", coral, base, base + v(0, 10, 0) * k, 1.8 * k)
		for _, t in { -1, 1 } do
			local joint = base + v(3 * t, 5 + t, 2 * t) * k
			line("Fork", coral, base + v(0, 2, 0) * k, joint, 1.5 * k)
			line("Tip", coral, joint, joint + v(t, 4, 0) * k, k)
			line("Tip", coral, joint, joint + v(3 * t, 1, t) * k, k)
		end
	end
	local function cap(x: number, y: number, z: number, k: number, lit: boolean)
		drum("Stipe", cream, x, y + 6 * k, z, 3 * k, 12 * k)
		orb("Gills", if lit then mint else cream, v(x, y + 11 * k, z), v(13, 2, 13) * k, 0, lit)
		orb("Cap", if lit then mint else violet, v(x, y + 12.5 * k, z), v(15, 4.5, 15) * k, 0, lit)
		if not lit then
			for i = 1, 5 do
				local a = i * math.pi * 0.4
				orb("Spot", cream, v(x + 4 * k * math.cos(a), y + 14.35 * k, z + 4 * k * math.sin(a)), v(2, 0.6, 2) * k)
			end
		end
	end
	local function diamond(x: number, y: number, z: number, k: number)
		b("Silk", red, x, y, z, k, k, 0.55, 45)
		local r = k * 0.71
		b("Spine", brass, x, y, z + 0.4, k * 0.025, 2 * r, 0.4)
		b("Spar", brass, x, y, z + 0.4, 2 * r, k * 0.025, 0.4)
		b("Knot", gold, x, y, z + 0.65, k * 0.28, k * 0.28, 0.35, 45)
		b("Inset", red, x, y, z + 0.9, k * 0.20, k * 0.20, 0.3, 45)
	end
	local arch = ({ cream, brass, bark, hex("E4C9A0"), gold })[id - 5]
	for _, door in biome.Doors do
		local s = door.Side
		local z = door.WorldPosition.Z - biome.CenterPosition.Z
		for _, t in { -1, 1 } do
			local edge = z + t * 10.6
			b("Jamb", arch, s * 78, 7, edge, 5, 14, 3.2)
			for _, y in { 1, 13 } do
				b("Capital", if id == 7 then iron else stone, s * 78, y, edge, 6, 2, 4)
			end
			if id == 8 then
				line("Root", bark, v(76 * s, 10, edge), v(73 * s, 0, edge + 4 * t), 2)
				line("Twig", bark, v(78 * s, 21, edge - t * 4), v(78 * s, 29, edge + 3 * t), 1.3)
				for i = 1, 3 do
					orb("Shelf", mint, v(75 * s, i * 4, edge + t * (i % 2)), v(5, 1.3, 5), 0, true)
				end
			elseif id == 7 then
				for i = 1, 3 do
					orb("Rivet", gold, v(75.4 * s, i * 3, edge), v(1, 1, 1))
				end
			end
		end
		for i = -5, 5 do
			local a = i * math.pi / 11
			local extra = if id == 10 or id == 6 then 2 * (1 + math.cos(a)) else 0
			local r = 10.5 + extra / 2
			b(
				"Arch",
				if i % 2 == 0 then arch else arch:Lerp(dark, 0.18),
				s * 78,
				13 + math.cos(a) * r,
				z + math.sin(a) * r,
				3.4,
				3.5 + extra,
				5.1,
				math.deg(a),
				false,
				90
			)
		end
		if id == 9 then
			for i = -3, 3 do
				local a = i * 0.4
				b(
					"Fan",
					if i % 2 == 0 then red else hex("E7583B"),
					75 * s,
					24 + 3 * math.cos(a),
					z + 3 * math.sin(a),
					2.4,
					6,
					1,
					math.deg(a),
					false,
					90
				)
			end
			orb("Medallion", gold, v(s * 74, 24, z), v(2, 2, 2))
		end
	end
	for _, s in { -1, 1 } do
		b("Cornice", arch, s * 91, 34, 0, 27, 2, 240)
		for i = 1, 12 do
			local z = 130 - i * 20
			local h = 12 + (i * 13 + s * 5) % 25
			if id == 10 then
				b("Temple", dark, s * 92, 51, z, 24, 32, 20)
				b("Pilaster", stone, s * 79, 51, z, 4, 32, 4)
				b("Gilding", gold, s * 76.8, 50, z, 1, 6, 6, 45, false, 90)
				b("Parapet", gold, s * 79, 67, z, 4, 1.5, 20)
			elseif id == 7 then
				b(
					"Basalt",
					if i % 2 == 0 then dark else stone,
					s * 99,
					30 + h / 2,
					z,
					30,
					h + 12,
					22,
					4 * s,
					false,
					i % 3 * 5
				)
				if i % 3 == 1 then
					b("LavaFall", lava, s * 83, 42, z, 2, 26, 4, 0, true)
				end
			elseif id == 6 then
				b("Limestone", stone, s * 95, 36, z, 20, h, 20, s * 6)
				if i % 2 == 1 then
					reef(s * 88, 34 + h / 2, z, 1.6)
				end
			elseif id == 8 then
				b("AncientTrunk", dark, s * 103, 48, z, 27, 48 + h, 21, s * 4)
				if i % 2 == 1 then
					cap(s * 89, 35, z, h / 11, false)
				end
				cap(s * 81, 35, z + 5, 0.55, true)
				orb("Sap", amber, v(78 * s, 32, z), v(1, 7 + i % 5, 1.6), 0, true)
			elseif id == 9 then
				b("Peak", stone, s * 113, 38, z, 25, 40 + h, 23, s * 8)
				orb("Cloud", white, v(94 * s, 40, z), v(26, 15, 30))
			end
		end
		for i, z in { 107, 53, -7, -36, -98 } do
			local x = 72 * s
			if id == 6 then
				reef(x, 0, z, 0.7 + i % 2 * 0.35)
				for t = -1, 1 do
					b("Kelp", hex("449674"), 75 * s, 4, z + 6 + t, 1.1, 9 + t, 1, 12 * t)
				end
				orb("Oyster", coral, v(68 * s, 1, z - 4), v(6, 1.5, 5))
				orb("Pearl", white, v(68 * s, 2.5, z - 4), v(3, 3, 3))
				drum("Ruin", cream, 78 * s, 8, z - 7, 3, 16)
				drum("Abacus", stone, 78 * s, 16, z - 7, 5, 2)
			elseif id == 7 then
				b("Trough", brass, 76 * s, 1, z, 8, 2, 19)
				b("Molten", lava, 76 * s, 2.1, z, 7, 0.3, 18, 0, true)
				drum("Crucible", iron, 69 * s, 2, z, 5, 4)
				drum("Rim", brass, 69 * s, 4, z, 6, 1)
				drum("Melt", lava, 69 * s, 4.6, z, 5, 0.3, true)
				b("Anvil", iron, 69 * s, 2, z - 6, 2, 4, 2)
				b("Horn", stone, 69 * s, 4, z - 6, 3, 1.4, 6)
				for j = 1, 3 do
					b("Ingot", gold, 69 * s, j, z + 5, 4, 1, 4 - j * 0.6)
				end
				for j = 1, 6 do
					local p = b("Chain", iron, 76 * s, 35 - 2 * j, z, 2, 2.5, 1, 0, false, 90 * (j % 2))
					p.Shape = Enum.PartType.Cylinder
				end
			elseif id == 8 then
				orb("Moss", hex("648253"), v(x, 0, z), v(14, 4, 18))
				cap(x, 1, z, 0.89, false)
				cap(68 * s, 1, z + 5, 0.42, true)
				line("LanternStem", hex("697F38"), v(x, 0, z - 6), v(69 * s, 10, z - 6), 0.6)
				orb("Bud", gold, v(69 * s, 9, z - 6), v(3, 4, 3), 0, true)
				for j = 1, 4 do
					orb("Firefly", gold, v(s * (64 + j * 3), 4 + (i * j * 7) % 22, z + j), v(0.35, 0.35, 0.35), 0, true)
				end
			elseif id == 9 then
				diamond(x, 6, z, 7)
				b("Spool", bark, 69 * s, 2, z + 5, 4, 4, 4)
				drum("Twine", cream, 69 * s, 2, z + 5, 4.5, 3)
				b("BannerPole", bark, 77 * s, 10, z - 6, 0.5, 20, 0.5)
				b("Banner", red, 77 * s, 14, z - 4, 0.5, 10, 4)
				b("Seal", gold, 76.6 * s, 15, z - 4, 2, 2, 0.3, 45, false, 90)
				b("Hall", cream, s * 92, 42, z, 14, 14, 24)
				for _, t in { -1, 1 } do
					b("Post", bark, s * 84, 42, z + t * 10, 2, 14, 2)
					b("Eave", red, s * 92, 51, z + t * 7, 22, 2, 16, 18 * t, false, 90)
					b("RidgeTile", brass, s * 92, 53.6, z + t * 0.6, 23, 1.2, 1.2)
					b("Finial", red, s * 92, 50, z + t * 16, 23, 1.3, 6, -28 * t, false, 90)
					for tile = 1, 5 do
						b("Tile", hex("E75E42"), s * (79 + tile * 4), 52, z + t * 7, 16, 0.85, 1.2, 18 * t, false, 90)
					end
					b("Rafter", bark, s * 81, 48, z + t * 10, 6, 1.2, 2)
					b("Lattice", bark, s * 84, 42, z + t * 5, 2, 7, 5)
					b("Window", gold, s * 82.9, 42, z + t * 5, 0.4, 5, 3)
				end
				b("WindsockPole", bark, s * 83, 54, z, 0.6, 21, 0.6)
				for j = 1, 4 do
					local tube = b(
						"Windsock",
						if j % 2 == 1 then red else white,
						s * 83 + j * 2,
						64,
						z,
						2,
						3 - j * 0.4,
						3 - j * 0.4
					)
					tube.Shape = Enum.PartType.Cylinder
				end
			else
				drum("Brazier", gold, x, 3, z, 3, 6)
				drum("Bowl", brass, x, 6, z, 7, 2)
				orb("Fire", amber, v(x, 8, z), v(4, 6, 4), 0, true)
				orb("Flame", cream, v(x - s, 10, z), v(2, 6, 2), 20 * s, true)
				b("Planter", stone, 75 * s, 1, z + 6, 5, 2, 5)
				for j = -1, 1 do
					orb("Laurel", iron, v(75 * s + j, 5, z + 6), v(1.5, 8, 1.5), -j * 20)
				end
			end
		end
		if id == 10 then
			b("Inlay", gold, s * 61, 0.045, 0, 0.9, 0.06, 240)
		end
	end

	if id == 7 or id == 8 then
		local roof = if id == 7 then hex("242031") else hex("332452")
		local tint = if id == 7 then hex("504359") else hex("62477E")
		b("Vault", roof, 0, 120, 0, 245, 10, 240)
		for i = 1, 8 do
			local depth = 135 - i * 30
			for _, s in { -1, 1 } do
				local h = 68 + (i * 11 + s * 5) % 22
				b("Grotto", roof, s * 108, 75, depth, 29, 90, 31)
				b("VaultSpring", roof:Lerp(tint, i % 4 / 6), s * 86, h, depth, 63, 33, 33, s * 32)
				b("Rib", roof:Lerp(tint, i % 3 / 5), s * 42, 111, depth, 89, 13, 35, s * 14)
				if id == 7 then
					b("Shard", stone, s * (60 + i % 3 * 5), h - 12, depth, 10, 23, 16, s * 33, false, i * 43)
					if i % 2 == 1 then
						local x = s * 77
						b("Cascade", hex("E85216"), x, 54, depth, 2, 45, 6, 0, true)
						b("Torrent", amber, x - s, 56, depth + 1, 1, 40, 1.6, 0, true)
						orb("Spill", lava, v(x, 35, depth), v(10, 3, 12), 0, true)
					end
				else
					orb("Canopy", roof:Lerp(tint, i % 3 / 3), v(55 * s, h + 15, depth), v(76, 22, 49), s * 12)
					orb("Bough", bark, v(86 * s, 68, depth), v(15, 83, 19), s * 15)
				end
			end
		end
	elseif id == 10 then
		for _, s in { -1, 1 } do
			for _, y in { 30, 34, 62 } do
				b("Frieze", gold, 77 * s, y, 0, 2, 0.9, 240)
			end
			for i = 1, 24 do
				local depth = 125 - 10 * i
				b("Lozenge", gold, 76 * s, 32, depth, 2.6, 2.6, 0.7, 45, false, 90)
				b("Band", gold, 76 * s, 32, depth + 5, 6, 0.8, 0.6, 0, false, 90)
			end
			for _, depth in { 105, 52, -16, -96 } do
				b("Fluted", iron, 78 * s, 15, depth, 5, 30, 5)
				for _, y in { 2, 28, 37, 61 } do
					b("Cap", gold, 78 * s, y, depth, 7, 2, 7)
				end
			end
			local x = s * 53
			b("Corner", stone, x, 34, -115, 10, 68, 10)
			for _, y in { 4, 34, 64 } do
				b("Crown", gold, x, y, -115, 13, 3, 13)
			end
			local disc = b("Seal", gold, x, 21, -106, 3, 12, 12, 0, false, 90)
			disc.Shape = Enum.PartType.Cylinder
			for i = 1, 12 do
				local a = i * math.pi / 6
				b("Ray", gold, x + 9 * math.sin(a), 21 + 9 * math.cos(a), -106, 1.6, 5, 2, -i * 30)
			end
		end
	elseif id == 6 then
		for _, s in { -1, 1 } do
			for i, depth in { 99, 42, -11, -93 } do
				for _, t in { -1, 1 } do
					drum("Column", cream, s * 89, 57, depth + t * 6, 4, 25)
					drum("Capital", white, s * 89, 69, depth + t * 6, 6, 3)
				end
				b("Lintel", cream, s * 89, 72, depth, 6, 4, 21)
				for j = -3, 3 do
					orb("ShellRib", cream:Lerp(coral, 0.12 * (j % 2)), v(s * 68 + j, 3, depth), v(1.8, 7, 1.4), -j * 14)
				end
				orb("Nacre", white, v(s * 68, 1.5, depth + 1.7), v(3, 3, 3))
				for j = 1, 3 do
					drum("Tube", violet, s * (69 + j), j, depth + i, 1.5, 2 * j)
				end
			end
		end
	end
	-- Elevated landmarks leave the route through the next valley open.
	local z = -106
	if id == 6 then
		local water = b("Sea", hex("32BFD1"), 0, 117, 0, 244, 1, 240, 0, true)
		water.Transparency = 0.4
		for _, s in { -1, 1 } do
			local x = 44 * s
			local whale = hex("315D7D")
			orb("Whale", whale, v(x, 89, 20 * s), v(49, 11, 12), -15 * s)
			orb("Belly", hex("A6C8C6"), v(x - s * 3, 86, 20 * s), v(40, 7, 11), -15 * s)
			for _, t in { -1, 1 } do
				orb("Fluke", whale, v(x + s * 25, 82, 20 * s + t * 4), v(10, 3, 11), 25 * s)
			end
			reef(s * 38, 27, z, 4)
			drum("Pillar", cream, s * 38, 14, z, 6, 28)
		end
		for i = -6, 6 do
			local a = i * 0.16
			orb(
				"Scallop",
				if i % 2 == 0 then white else hex("E4C3CD"),
				v(16 * math.sin(a), 30 + 16 * math.cos(a), z),
				v(8, 40, 5),
				-math.deg(a)
			)
		end
		orb("Lip", cream, v(0, 26, z + 3), v(54, 10, 25))
		orb("Pearl", white, v(0, 38, z + 7), v(19, 19, 19))
		orb("Highlight", mint, v(-3, 42, z + 15), v(4, 4, 3), 0, true)
		for _, depth in { -75, 25, 100 } do
			for i = -7, 7 do
				local a = i * math.pi / 16
				local rib =
					b("Dome", mint, 85 * math.sin(a), 20 + 85 * math.cos(a), depth, 17, 0.6, 0.6, -math.deg(a), true)
				rib.Transparency = 0.52
			end
		end
	elseif id == 7 then
		for _, s in { -1, 1 } do
			b("Gantry", iron, s * 37, 39, z, 7, 78, 7)
			for _, y in { 8, 42, 76 } do
				b("Clamp", brass, s * 37, y, z, 9, 6, 9)
			end
			line("Brace", iron, v(37 * s, 55, z), v(18 * s, 76, z), 4)
		end
		b("Beam", iron, 0, 76, z, 91, 7, 7)
		drum("Hook", iron, 0, 69, z, 5, 10)
		orb("Crown", brass, v(0, 62, z), v(34, 13, 34))
		drum("Bell", brass, 0, 50, z, 34, 25)
		for i = 0, 4 do
			drum("Skirt", brass, 0, 38 - i * 1.5, z, 35 + i * 2, 1.6)
		end
		for _, y in { 40, 59 } do
			drum("Band", gold, 0, y, z, 35, 1.2)
		end
		drum("Lip", lava, 0, 31, z, 44, 1.5, true)
		orb("Clapper", brass, v(0, 29, z), v(9, 10, 9))
		local crack = { v(4, 63, z + 17), v(2, 54, z + 18), v(-5, 48, z + 18), v(2, 42, z + 18), v(6, 31, z + 22) }
		for i = 2, #crack do
			line("Split", lava, crack[i - 1], crack[i], 1, true)
		end
		line("Split", lava, crack[3], v(-12, 41, z + 13), 1, true)
	elseif id == 8 then
		for _, s in { -1, 1 } do
			orb("Buttress", bark, v(48 * s, 7, z), v(24, 44, 22), -s * 8)
			orb("Bole", hex("61403B"), v(39 * s, 25, z), v(23, 43, 21), s * 29)
			orb("Bough", hex("825844"), v(22 * s, 39, z), v(48, 22, 22), -s * 23)
			for j = 1, 3 do
				orb("Root", bark, v(s * (41 + 6 * j), 4, z + 6), v(10, 24, 13), s * (j - 2) * 32)
			end
		end
		orb("Collar", hex("D7AA80"), v(0, 46, z), v(37, 27, 25))
		cap(0, 34, z, 4.4, false)
		for i = -8, 8 do
			local a = math.rad(135 + i * 14)
			orb(
				"Crescent",
				gold,
				v(11 * math.cos(a), 63 + 11 * math.sin(a), z + 11),
				Vector3.one * (7 - 0.65 * math.abs(i)),
				0,
				true
			)
		end
	elseif id == 9 then
		diamond(0, 69, z, 54)
		for _, s in { -1, 1 } do
			b("Mooring", stone, s * 39, 15, z, 7, 30, 7)
			for _, y in { 3, 25, 30 } do
				b("Binding", brass, s * 39, y, z, 9, 2, 9)
			end
			line("Rope", brass, v(s * 39, 26, z + 2), v(0, 70, z + 2), 0.9)
			local prev = v(s * 38, 69, z)
			for i = 1, 8 do
				local point = v(s * (38 + i * 2 + 4 * math.sin(i * 0.8)), 69 - 4 * i, z + 2 * i)
				line("Ribbon", gold, prev, point, 0.7)
				b("Bow", red, point.X, point.Y, point.Z, 4, 2, 0.5, 23 * s)
				prev = point
			end
		end
	else
		for i = 1, 9 do
			b("Stair", stone, 0, i * 1.6 - 0.8, z + 16 - i * 3, 56 - i * 2, 1.6, 3)
			b("Trim", gold, 0, i * 1.6, z + 17.5 - i * 3, 56 - i * 2, 0.25, 0.25)
		end
		for i = 0, 31 do
			local a = i * math.pi / 16
			if i % 16 > 1 and i % 16 < 15 then
				b("BrokenHalo", gold, 40 * math.sin(a), 61 + 40 * math.cos(a), z, 8, 5, 5, -math.deg(a))
			end
			b(
				"Corona",
				amber,
				21 * math.sin(a),
				61 + 21 * math.cos(a),
				z,
				1,
				if i % 2 == 0 then 18 else 11,
				1,
				-math.deg(a),
				true
			)
		end
		orb("Sun", gold, v(0, 61, z), v(45, 45, 5), 0, true)
		orb("Eclipse", hex("100D18"), v(0, 61, z + 4), v(42, 42, 5))
	end
end

function Landmarks.Valley(parent: Instance, biome: Biomes.BiomeConfig)
	if biome.Order >= 6 then
		expansion(parent, biome)
		return
	end
	local center = biome.CenterPosition
	local half = biome.BoundsSize.X / 2
	if biome.Order >= 4 then
		local paint = painter(parent, "Inlays", cf(center))
		for _, side in { -1, 1 } do
			for i = 1, 7 do
				local z = (i - 4) * 32
				if biome.Order == 4 then
					local x = side * (16 + i % 2 * 8)
					local color = if side > 0 then mint else hex("FF79D8")
					paint("Trace", color, x, 0.055, z, 0.52, 0.08, 26, 0, true)
					paint("Node", color, x, 0.065, z - 13, 2.4, 0.1, 2.4, 0, true, 45)
					paint(
						"Bus",
						navy,
						side * 20,
						0.045,
						z + 16,
						8.5,
						0.07,
						0.83,
						0,
						false,
						if x > 16 or (x < 0 and x > -24) then 37 else -37
					)
				else
					local x = side * (12 + i * 19 % 48)
					paint("Starlight", mint, x, 0.04, z, 0.58, 0.06, 4.6, 0, true)
					paint("Starlight", mint, x, 0.045, z, 3.36, 0.07, 0.58, 0, true)
					paint("Dust", hex("FF8EEB"), x + 4, 0.05, z - 3, 1, 0.08, 1, 0, true, 45)
				end
			end
		end
	end
	for _, side in { -1, 1 } do
		Landmarks.Ridges(parent, biome, side)
		local facing = CFrame.Angles(0, math.rad(-side * 65), 0)
		local at = cf(center + v(side * (half + 40), 68, side * 40)) * facing
		if biome.Order == 1 then
			windmill(at, parent)
		elseif biome.Order == 2 then
			ruins(at, parent)
		elseif biome.Order == 3 then
			glacier(at, parent)
		elseif biome.Order == 4 then
			skyline(at, parent)
		else
			planet(at * cf(0, 32, 0) * CFrame.Angles(0.24, 0, side * 0.32), parent)
		end

		-- Low inlaid accents alternate along the walls between spawn doors.
		local b = painter(parent, "Verge", cf(center))
		for i = 1, 12 do
			local z = (i - 6.5) * 18
			local clear = true
			for _, door in biome.Doors do
				if side == door.Side and math.abs(center.Z + z - door.WorldPosition.Z) < 20 then
					clear = false
				end
			end
			if clear then
				local x = side * (half - 4)
				local h = 2 + (i % 3) * 1.4
				local colors = palettes[biome.Order]
				b("Bank", colors[4], x, h / 2, z, 8, h, 15)
				b("Lip", colors[1], x, h, z, 8.44, 0.84, 15.4)
				b(
					"Inset",
					if biome.Order < 4 then colors[2] else biome.AccentColor,
					x - side * 4,
					h - 1,
					z,
					0.36,
					0.5,
					11,
					0,
					biome.Order >= 4
				)
			end
		end
	end
end

return Landmarks
