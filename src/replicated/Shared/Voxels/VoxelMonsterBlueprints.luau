--!strict

local VoxelModel = require(script.Parent:WaitForChild("VoxelModel"))
export type VoxelMonsterBlueprint = VoxelModel.VoxelMonsterBlueprint
local Blueprints: { [string]: VoxelMonsterBlueprint } = {}

-- Each sculpt is authored facing -Z. Coordinates are relative to the named parent.
-- box arguments: name, parent, pigment, center XYZ, dimensions XYZ, pitch, roll, yaw.
-- Left/right pairs mirror both the geometry and its attachment to a paired parent.
local function build(id: string, i: number, coat: string, shade: string, trim: string, glow: string)
	local blocks: { VoxelModel.Block } = {}
	local joints: { [string]: boolean } = {}
	Blueprints[id] = {
		VoxelSize = 0.245,
		Palette = {
			A = Color3.fromHex(coat),
			B = Color3.fromHex(shade),
			C = Color3.fromHex(trim),
			G = Color3.fromHex(glow),
			K = Color3.fromHex("100F24"),
			W = Color3.fromHex("FFF9DF"),
		},
		Assemblies = blocks,
	}
	local function b(
		name: string,
		parent: string,
		key: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		roll: number?,
		pitch: number?,
		yaw: number?
	)
		assert(not joints[name] and (name == "Body" or joints[parent]), `Invalid joint {id}.{name} on {parent}`)
		joints[name] = true
		table.insert(blocks, {
			Name = name,
			Parent = parent,
			Key = key,
			Size = Vector3.new(w, h, d),
			Offset = CFrame.new(x, y, z) * CFrame.Angles(math.rad(pitch or 0), math.rad(yaw or 0), math.rad(roll or 0)),
		})
	end
	local function is(...: number): boolean
		return table.find({ ... }, i) ~= nil
	end
	local walker = is(2, 3, 6, 8, 14, 16, 17, 19, 21, 28, 31)
	local serpent = is(5, 18, 26)
	local bulky = is(1, 2, 16, 17, 19, 21, 24, 28, 31)
	local robot = i >= 19 and i <= 24
	local width = if bulky then 6.4 elseif is(9, 22) then 5.6 elseif is(3, 5, 18, 26) then 2.9 else 4.4
	local height = if is(6, 8) then 6.8 elseif is(9, 22, 23, 29) then 2.4 else 4
	local depth = if is(7, 9, 22) then 7 else 3.6
	local face = if is(25, 29) then 5.4 elseif is(9, 22) then 2.9 else 3.8
	local crown = height / 2 + 1.2
	local function pair(
		name: string,
		parent: string,
		key: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		roll: number?,
		pitch: number?,
		yaw: number?
	)
		for _, s in { -1, 1 } do
			local suffix = if s < 0 then "_L" else "_R"
			b(
				name .. suffix,
				if parent:sub(-1) == "*" then parent:sub(1, -2) .. suffix else parent,
				key,
				s * x,
				y,
				z,
				w,
				h,
				d,
				s * (roll or 0),
				pitch,
				s * (yaw or 0)
			)
		end
	end
	-- Blizzard Oni: floating fur mantle, lacquered mask, straw belt and iron kanabo.
	if i == 31 then
		b("Body", "", "B", 0, 0, 0, 4.5, 5.4, 3.1)
		b("Robe", "Body", "A", 0, -2, 0, 6, 2.9, 4)
		pair("Fold", "Robe", "B", 1.6, -0.1, -2, 1, 2.8, 0.3, 18)
		b("Sash", "Body", "K", 0, -0.6, 0, 5.9, 1.2, 4.2)
		b("Knot", "Sash", "G", 0, 0, -2.3, 1.2, 1.2, 0.8, 45)
		pair("Cord", "Knot", "G", 0.64, -1.3, 0, 0.4, 2.5, 0.48, 18)
		pair("Leg", "Robe", "K", 1.55, -1.7, 0, 1.45, 1.7, 1.6)
		pair("Sandal", "Leg*", "B", 0, -0.9, -0.4, 1.95, 0.67, 2.65)
		pair("Arm", "Body", "A", 3.4, 0.48, 0, 2.25, 4.6, 2.7, 24)
		pair("Fist", "Arm*", "B", 0, -2.5, -0.48, 1.96, 1.93, 2.35)
		pair("Cuff", "Arm*", "K", 0, -1.5, 0, 2.45, 0.71, 2.96)
		b("Handle", "Fist_R", "B", 0.3, 1, -1.58, 0.56, 6, 0.58, -48)
		b("Kanabo", "Handle", "K", 0, 4.8, 0, 1.63, 5.7, 1.73)
		for k = -1, 1 do
			b("Stud" .. k, "Kanabo", "C", 0, k * 1.5, 0, 2.15, 0.62, 2.15)
		end
		b("Head", "Body", "K", 0, 3.38, -0.72, 4.68, 4.2, 3.4)
		b("Mask", "Head", "A", 0, -0.16, -1.64, 4.51, 3.78, 0.96)
		pair("Eye", "Mask", "G", 1.08, 0.39, -0.55, 1.56, 0.43, 0.3, 18)
		pair("Brow", "Mask", "K", 1.14, 0.92, -0.67, 2.29, 0.53, 0.56, 23)
		b("Mouth", "Mask", "K", 0, -0.96, -0.52, 3.4, 1.13, 0.4)
		pair("Fang", "Mouth", "W", 1.33, 0.32, -0.39, 0.55, 1.92, 0.5, -18)
		pair("Horn", "Head", "C", 2, 2, -0.9, 1.13, 3.23, 1.11, -38)
		pair("Tip", "Horn*", "G", 0.38, 2.06, 0, 0.56, 2.1, 0.58, 47)
		-- A swept crest and a longer jaw ruff frame the mask without covering its horns.
		pair("Mane0", "Head", "W", 2.74, 1.39, 0.23, 1.19, 3.42, 1.75, -56, 12)
		pair("Mane1", "Head", "C", 2.84, 0.34, 0.46, 1.07, 2.93, 1.94, -85, 8)
		pair("Mane2", "Head", "W", 3.08, -0.89, 0.21, 1.31, 4.11, 2.1, 67, -10)
		pair("Mane3", "Head", "W", 2.42, -1.67, -0.34, 1.18, 3.47, 1.67, 37, -13)
		return
	end
	b("Body", "", "B", 0, 0, 0, width, height, depth)
	if i == 17 then
		for k = -2, 2 do
			b("IcePeak" .. k, "Body", "C", k * 1.5, 3.4, 1.6, 1.38, 7 - math.abs(k) * 1.4, 1.52, -k * 16)
		end
	elseif i == 28 then
		for k = 1, 9 do
			local a = math.pi * 2 * k / 9
			b(
				"Asteroid" .. k,
				"Body",
				if k % 3 == 0 then "G" else "C",
				7.5 * math.cos(a),
				3 * math.sin(a),
				3.6 * math.sin(a),
				1.14,
				0.9,
				1.3,
				37 * k
			)
		end
	elseif i == 18 then
		for k = 1, 3 do
			pair("FrostFin" .. k, "Body", "C", 2.2 + k * 0.5, 2 - k, 1, 0.58, 4, 0.8, -55)
		end
	elseif i == 24 then
		b("Crusher", "Body", "B", 0, -1.8, -2.6, 8.8, 1.26, 1.3)
		for k = -3, 3 do
			b("ScrapTooth" .. k, "Crusher", "C", k * 1.2, -0.8, -0.7, 0.65, 2, 0.8, 0, 29)
		end
	elseif i == 29 then
		pair("Membrane", "Body", "C", 3.7, 1, 1, 4.2, 2.7, 0.5, 34)
		pair("Stinger", "Membrane*", "G", 2.2, -0.9, 0, 0.6, 3.6, 0.6, -30)
	end
	b("Mantle", "Body", if i == 4 then "C" else "A", 0, 0.24, 0, width + 0.3, height * 0.77, depth + 0.36)
	b(
		"Head",
		"Body",
		if is(10, 20, 30) then "K" elseif i == 4 then "C" else "A",
		0,
		crown,
		if is(7, 9) then -3 elseif serpent then -1.6 else -0.55,
		face,
		3,
		3.2
	)
	if not is(11, 15) then
		pair("Socket", "Head", "K", face * 0.23, 0, -1.61, face * 0.42, 0.89, 0.25, 16)
		pair("Eye", "Head", "G", face * 0.23, 0, -1.76, face * 0.29, 0.41, 0.18, 16)
		pair("Brow", "Head", if robot then "B" else "A", face * 0.24, 0.59, -1.72, face * 0.55, 0.48, 0.65, 19)
	end
	if not is(4, 9, 11, 15, 22, 25, 29) then
		pair("Carapace", "Body", "A", width * 0.26, 0.32, -depth / 2 - 0.12, width * 0.45, height * 0.63, 0.74, 17)
		b("Core", "Body", "B", 0, 0, -depth / 2 - 0.56, 1.9, 1.9, 0.48, 45)
		b("Pulse", "Core", "G", 0, 0, -0.25, 1.21, 1.21, 0.23, 45)
		b("Sigil", "Pulse", "K", 0, 0, -0.13, 0.61, 0.61, 0.14, 45)
	end
	if walker then
		pair("Leg", "Body", "B", width * 0.29, -height / 2 - 1.24, 0, width * 0.33, 3.2, 2, 4)
		pair("Greave", "Leg*", "A", 0, -0.5, -0.15, width * 0.39, 1.64, 2.32)
		pair("Toe", "Leg*", "B", 0, -1.44, -0.46, width * 0.42, 0.94, 2.93)
	end
	if not (serpent or walker or is(7, 9, 22, 25, 29)) then
		-- Three orbiting tiers narrow toward the point of the vortex.
		for j = 1, 3 do
			local r = (4 - j) * 0.54
			b("Orbit" .. j, "Body", "G", 0, -height / 2 - j * 1.1 + 0.42, 0, 0.78, r * 2, r * 2, 90)
			b("Shard" .. j, "Orbit" .. j, "C", 0, r, 0, 0.91, 0.51, 1.15, 18)
			b("Debris" .. j, "Orbit" .. j, "A", 0, -r, 0, 0.65, 0.6, 0.68, 45)
		end
	end
	if not is(5, 7, 9, 11, 15, 18, 22, 25, 29) then
		local w = if bulky then 2.48 elseif i == 4 then 0.68 else 1.45
		pair("Arm", "Body", "B", width / 2 + w * 0.46, -0.32, 0, w * 0.73, 4.1, w * 0.77, 13)
		pair("Shoulder", "Arm*", "A", 0, 1.58, 0, w * 1.33, 2.08, w * 1.34, 12)
		pair("Cuff", "Arm*", "G", 0, -0.86, 0, w, 0.44, w)
		pair("Fist", "Arm*", "A", 0, -2.3, -0.32, w * 1.06, 2.13, w * 1.14, -9, 15)
		for k = -1, 1 do
			pair(
				"Claw" .. k,
				"Fist*",
				if i == 1 then "G" elseif k == 0 then "C" else "B",
				k * w * 0.31,
				-1.31,
				-0.35,
				w * 0.24,
				1.1,
				w * 0.33,
				-12,
				24
			)
		end
		if bulky then
			pair("Rune", "Shoulder*", "B", 0, 0, -w * 0.68, 1.42, 1.42, 0.23, 45)
			pair("Inlay", "Rune*", "G", 0, 0, -0.13, 0.92, 0.92, 0.15)
			pair("Notch", "Inlay*", "A", 0.1, 0.09, -0.09, 0.52, 0.55, 0.11)
		end
	end
	if is(1, 3, 6, 14, 32) then
		pair("Branch", "Head", "B", 2.36, 1.99, 0, 0.77, 3.18, 0.83, -41)
		pair("Prong", "Branch*", "A", 0.52, 1.88, 0, 0.48, 2, 0.54, 58)
		pair("Fork", "Branch*", "A", -0.61, 1.29, 0, 0.42, 1.94, 0.51, -38)
		if i ~= 14 then
			pair("Bud", "Prong*", "C", 0.29, 1, 0, 0.67, 1.09, 0.54, -45)
		end
	end
	if is(1, 2, 3) then
		local radius = if i == 2 then 2.12 else 0.89
		b("Sprout", "Head", "G", 0, 1.93, -0.82, radius, radius, radius, 45)
		for k = 1, 8 do
			local a = k * math.pi / 4
			b(
				"Petal" .. k,
				"Sprout",
				"C",
				radius * math.cos(a),
				radius * math.sin(a),
				0.39,
				radius * 1.34,
				radius * 0.61,
				0.6,
				k * 45
			)
		end
	end
	if i == 1 then
		pair("Bark", "Head", "B", 1.78, -0.55, -1.36, 0.69, 2.68, 0.92, -16)
		pair("Cheek", "Head", "A", 1.56, -0.68, -1.82, 0.63, 1.67, 0.61, -39)
		pair("Fang", "Head", "W", 0.88, -0.95, -2.04, 0.35, 0.94, 0.43, -14)
		pair("Briar", "Shoulder*", "B", 0.17, 1.75, 0.32, 0.53, 2.74, 0.55, -29)
		pair("Leaf", "Briar*", "C", 0.19, 1.34, 0, 0.84, 1.53, 0.58, -22, 12)
		pair("Bracer", "Fist*", "B", 0, 0.22, -1.39, 1.76, 1.51, 0.42, 21)
		pair("Gauntlet", "Bracer*", "G", 0, 0, -0.24, 0.48, 1, 0.24)
		b("Maw", "Head", "K", 0, -1.22, -1.61, 2.47, 1.7, 0.44)
		b("Chuck", "Maw", "G", 0, -0.1, -0.26, 0.92, 0.92, 0.21, 45)
		b("Throat", "Chuck", "B", 0, 0, -0.14, 0.51, 0.51, 0.2)
		pair("Vine", "Shoulder*", "C", 0.32, 1.07, 0, 2, 0.46, 2.44, 8)
	elseif i == 4 then
		pair("Freckle", "Head", "A", 1.1, -0.64, -1.64, 0.46, 0.22, 0.14)
		b("Cap", "Head", "A", 0, 1.86, 0, 8.4, 1.27, 7.5)
		b("Dome", "Cap", "A", 0, 0.98, 0, 6.2, 1.38, 5.4)
		b("Peak", "Dome", "A", 0, 0.83, 0, 3.7, 0.75, 3.4)
		pair("Spots", "Cap", "W", 2.56, 0.12, -3.75, 1, 0.77, 0.18)
		pair("Dots", "Dome", "W", 1.28, 0.23, -2.71, 0.79, 0.8, 0.21, 45)
	elseif i == 6 then
		b("Hollow", "Head", "K", 0, -1, -1.64, 1.51, 0.6, 0.22)
		pair("Root", "Toe*", "A", 0.45, 0, -1.44, 0.71, 0.82, 1.61, 0, 0, -22)
	elseif i == 7 then
		pair("Paw", "Body", "A", 1.69, -1.86, -2.25, 2.1, 1.81, 6.65)
		pair("Haunch", "Body", "A", 2, -1, 2, 2.4, 3.3, 3.75)
		pair("Hood", "Head", "B", 2.19, -0.16, 0, 1.33, 4.28, 3.35, -14)
		for k = -2, 2 do
			pair("Stripe" .. k, "Hood*", "C", 0, k * 0.81, -1.7, 1.34, 0.31, 0.2)
		end
		pair("Crest", "Head", "A", 1.35, 2.25, 0, 0.95, 2.44, 1.11, -11)
	elseif i == 8 then
		for k = -1, 1 do
			pair("Ridge" .. k, "Body", "A", 0.97, k * 2, -1.9, 0.55, 2.06, 0.48)
			pair("Spine" .. k, "Body", "C", 2.43, k * 2, 0, 0.42, 1.29, 0.45, -55)
		end
		pair("Thorn", "Fist*", "C", 0.84, 0.56, 0, 0.38, 1.27, 0.45, -61)
	elseif i == 9 then
		for k = -1, 1 do
			pair("Leg" .. k, "Body", "A", 3.37, -0.97, k * 2.27, 0.81, 3.58, 0.8, 27)
		end
		pair("PincerArm", "Body", "B", 3.14, 0.42, -3, 1.28, 1.42, 4.68, 0, 0, -19)
		pair("Vice", "PincerArm*", "A", 0, 0, -2.74, 2.44, 2.04, 2.61)
		pair("Hook", "Vice*", "C", 0.72, 0, -1.74, 0.78, 0.91, 1.84, 0, 0, 27)
		pair("TipClaw", "Vice*", "B", -0.64, 0, -1.67, 0.61, 0.83, 1.55, 0, 0, -25)
		b("Tail1", "Body", "B", 0, 1.61, 3.7, 1.43, 4, 1.5)
		b("Tail2", "Tail1", "A", 0, 3, -0.56, 1.33, 3, 1.44, 0, -27)
		b("TailTip", "Tail2", "C", 0, 1.55, -1.44, 1.17, 1.4, 3.31, 0, 27)
	elseif i == 10 then
		b("Cowl", "Head", "C", 0, 1.59, 0, 4.58, 1.14, 4.23)
		pair("Veil", "Head", "A", 1.98, -0.21, 0, 0.87, 4.19, 4.44, -13)
		pair("Rag", "Body", "C", 1.59, -2, 0, 0.94, 3.14, 3.21, 14)
	elseif i == 15 then
		b("Prism", "Body", "A", 0, 0.65, 0, 4.62, 5.43, 4.62, 0, 0, 45)
		b("Star", "Body", "C", 0, 0.85, -3.22, 2.56, 2.56, 0.31, 45)
		b("Gem", "Star", "G", 0, 0, -0.19, 1.78, 1.78, 0.23)
		pair("Satellite", "Body", "C", 4.68, 0.42, 0, 1.1, 3.51, 1.1, -20)
		pair("Spark", "Body", "G", 3.36, 3.19, 0, 0.61, 0.61, 0.61, 45)
		for k = 1, 3 do
			local w = 4.62 - k * 1.14
			b("Tip" .. k, "Body", "C", 0, 3.21 + k * 0.84, 0, w, 0.91, w, 0, 0, 45)
		end
	elseif i == 11 then
		for k = 1, 5 do
			local w = 9 - k * 1.48
			b("Facet" .. k, "Body", k == 4 and "G" or "A", 0, k * 1.37 - 2, 0, w, 1.42, w, 0, 0, 0)
		end
		b("Seal", "Body", "B", 0, -0.16, -3.62, 1.57, 1.57, 0.53, 45)
		b("Iris", "Seal", "G", 0, 0, -0.32, 0.84, 0.84, 0.33)
		pair("Satellite", "Body", "C", 5, 0, 0, 1.45, 1.45, 1.45, 32)
	elseif is(12, 14) then
		b("Skull", "Head", "C", 0, -0.84, -1.98, 1.58, 2.05, 1.44)
		pair("Nostril", "Skull", "K", 0.33, -0.27, -0.74, 0.32, 0.56, 0.11)
		for k = 1, 3 do
			pair("Rib" .. k, "Body", "C", 1.43, 2 - k, -2.34, 2.29, 0.44, 0.52, 19)
		end
	elseif i == 16 then
		pair("Fur", "Head", "C", 1.98, -0.54, 0, 1.1, 3.48, 3.06, 21)
		b("JawLower", "Head", "B", 0, -1.36, -1.44, 2.66, 1.21, 1.53)
		pair("Fang", "JawLower", "W", 0.96, 0.43, -0.72, 0.37, 0.94, 0.39)
	elseif is(17, 28) then
		pair("Boulder", "Fist*", "C", 0, 0, -1.34, 1.41, 1.45, 0.68, 45)
		pair("Geode", "Body", "G", 1.61, 0.75, -2.37, 1.09, 1.09, 0.49, 45)
		if i == 28 then
			pair("Spur", "Shoulder*", "B", 0.34, 1, 0, 1.32, 1.71, 1.53, -21)
		end
	end
	if serpent then
		b("Tail1", "Body", "A", 0, -2.21, 1.07, 2.65, 2.65, 3.51, 0, 24)
		b("Tail2", "Tail1", "B", 1, -0.43, 2, 2.25, 2.21, 3.47, 0, -18, 34)
		b("TailTip", "Tail2", "C", 0.35, 0.61, 2, 1.37, 1.37, 2.94, 0, -32)
		if i == 26 then
			b("Cranium", "Head", "B", 0, 1, 0.99, 4.32, 2.43, 6.61, 0, 14)
			pair("Blade", "Arm*", "C", 0, -1.13, 0, 0.47, 3, 1.08, -27)
		else
			pair("Nose", "Head", "B", 0.72, -0.45, -2.97, 0.42, 0.41, 0.42)
			b("JawLower", "Head", "C", 0, -1.01, -1.98, 3.08, 1.42, 2.46)
			pair("Fang", "JawLower", "W", 1.1, -0.68, -0.95, 0.37, 0.94, 0.39)
		end
	end
	if is(5, 18, 27, 32) then
		pair("Wing", "Body", "B", 3.45, 1.4, 0.98, 5.78, 0.62, 0.77, 36)
		pair("Sail", "Wing*", "A", 0.32, -1.28, 0, 4.25, 2.55, 0.45)
		pair("WingTip", "Wing*", "C", 3.76, -0.51, 0, 2.74, 0.6, 0.73, -31)
		pair("Pinion", "WingTip*", "A", -0.31, -1.38, 0, 1.44, 2.58, 0.44, -24)
		if i == 18 then
			pair("Ice", "Sail*", "G", 0, -1.2, 0, 0.64, 2.37, 0.62, -21)
		end
		if i == 27 then
			pair("Nova", "Sail*", "G", 0.38, 0.14, -0.29, 0.74, 0.74, 0.2, 45)
		end
	end
	if is(5, 12, 18, 27, 30, 31) then
		pair("Horn", "Head", "C", 1.98, 1.71, 0, 0.78, 2.31, 0.83, -38)
		pair("Point", "Horn*", "B", 0.61, 1.51, 0, 0.51, 1.86, 0.55, 51)
	end
	if is(13, 30, 32) then
		for k = -2, 2 do
			b(
				"Crown" .. k,
				"Head",
				k == 0 and "G" or "C",
				k * 0.92,
				1.72,
				0,
				0.62,
				3.88 - math.abs(k) * 0.87,
				0.97,
				-k * 12
			)
		end
		if i == 13 then
			for k = -2, 2 do
				b("Beard" .. k, "Head", "W", k * 0.58, -1.64, -1.66, 0.62, 3.18 - math.abs(k) * 0.66, 0.71, -k * 9)
			end
		else
			pair("Satellite", "Body", "G", 5.29, 0.34, 0, 1.22, 1.22, 1.22, 45)
		end
	end
	if robot then
		b("Visor", "Head", "K", 0, 0, -1.86, 3.84, 1.14, 0.44)
		b("Lens", "Visor", "G", 0, 0, -0.25, if i == 23 then 1.03 else 2.78, if i == 23 then 1 else 0.42, 0.21)
		if i == 19 or i == 24 then
			pair("Stack", "Body", "B", 2.29, 2.79, 1.45, 1.04, 4.81, 1.03, if i == 19 then -12 else -68)
			pair("Vent", "Stack*", "G", 0, 2.29, 0, 1.13, 0.39, 1.12)
			if i == 19 then
				b("Cannon", "Fist_L", "B", 0, 0, -1.9, 2, 2, 3)
			else
				for k = -1, 1 do
					pair("Hazard" .. k, "Fist*", "C", k * 0.8, 0, -1.44, 0.39, 1.93, 0.19, -23)
				end
			end
		elseif i == 20 then
			pair("Aerial", "Head", "C", 1.96, 1.4, 0, 0.36, 3.14, 0.46, -18)
			pair("Guard", "Fist*", "B", 0.94, 0, 0, 0.63, 3.68, 1.88)
		elseif i == 21 then
			b("Chuck", "Body", "C", 0, 0, -2.82, 2.22, 2.22, 0.54)
			for k = 1, 4 do
				b("Gear" .. k, "Chuck", "C", 0, 0, 0, 3.38, 0.61, 0.45, k * 45)
			end
			b("Hub", "Chuck", "B", 0, 0, -0.38, 1.27, 1.27, 0.29, 45)
		elseif i == 22 then
			pair("Track", "Body", "K", 2.94, -1.54, 0, 1.81, 2.44, 8.22)
			for k = -1, 1 do
				pair("Wheel" .. k, "Track*", "A", 0.93, 0, k * 2.64, 0.38, 1.83, 1.83, 45)
			end
			pair("Tread", "Track*", "A", 0, 0, -4.15, 1.72, 1.89, 0.26)
			for j = -1, 1 do
				pair("Grip" .. j, "Tread*", "B", 0, j * 0.66, -0.19, 1.78, 0.33, 0.24)
			end
			b("Barrel", "Head", "B", 0, 1.52, -2, 1.22, 1.22, 6.44)
			b("Muzzle", "Barrel", "C", 0, 0, -3, 1.59, 1.59, 1.31)
		elseif i == 23 then
			pair("Boom", "Body", "B", 3.63, 1, 0, 4.23, 0.62, 0.77, 15)
			pair("Engine", "Boom*", "A", 1.81, 0.48, 0, 1.5, 1.63, 1.51, -15)
			pair("Rotor", "Engine*", "G", 0, 1, 0, 4.53, 0.16, 0.41)
		end
	elseif is(25, 29) then
		if i == 29 then
			b("Bell", "Head", "C", 0, 1.72, 0, 7.22, 1.85, 5.7)
			pair("Spore", "Bell", "G", 2.17, 0.1, -2.84, 0.48, 0.48, 0.19, 45)
			b("Jelly", "Bell", "A", 0, 0.77, 0, 6.42, 2.24, 4.6)
		else
			pair("Mandible", "Head", "B", 0.86, -1.52, -1.44, 0.72, 2.03, 0.73, -17)
			pair("Flare", "Head", "C", 2.26, 0.34, 0, 0.62, 2.04, 0.82, -34)
			b("ThirdEye", "Head", "G", 0, 1.09, -1.69, 0.73, 0.73, 0.32, 45)
		end
		for k = 1, 3 do
			pair(
				"Tendril" .. k,
				"Body",
				"A",
				k * 0.89,
				-1.91,
				k - 2,
				0.67,
				3.96,
				0.78,
				if i == 25 then k * 31 else k * 7
			)
			pair("Curl" .. k, "Tendril" .. k .. "*", "C", -0.43, -2.68, 0, 0.57, 2.09, 0.63, -32)
		end
	end
end

build("chick", 1, "815335", "372531", "92C447", "68FF57") -- Root Colossus
build("wild_rabbit", 2, "78835B", "384453", "FF76AC", "FFE471") -- Bloom Golem
build("red_fox", 3, "85C952", "295343", "FFA7EF", "DFFF7F") -- Sprite Druid
build("meadow_boar", 4, "F04D45", "854047", "FFF1AD", "A6FF71") -- Fungal Spore
build("forest_stag", 5, "57A951", "163E3B", "B9DB57", "FFE479") -- Leaf Wyrm
build("emerald_drake", 6, "A26B3B", "473032", "78B746", "FFBA44") -- Treant Guardian
build("sand_viper", 7, "E4A74D", "233462", "46B3CB", "FFE989") -- Sand Sphinx
build("dune_coyote", 8, "72AC42", "264C39", "F2C25B", "FF9140") -- Cactus Brute
build("canyon_ram", 9, "B56535", "53283A", "E8A14C", "FFC34A") -- Sand Scorpion
build("obsidian_scorpion", 10, "AA754C", "382737", "FAD89F", "FFF6A5") -- Dune Wraith
build("sunfire_condor", 11, "EDB452", "85452F", "FFE3A1", "40FFF4") -- Pyramid Sentinel
build("pharaoh_sphinx", 12, "DFCAA1", "513A3B", "FBF1CD", "FF863A") -- Bone-Dust Titan
build("frost_penguin", 13, "548DD1", "213465", "DDFBFF", "50FCFF") -- Frost King
build("arctic_wolf", 14, "426693", "192642", "ECE0C3", "78FBFF") -- Wendigo Frost
build("ice_grizzly", 15, "68CFFC", "3269B7", "E1FDFF", "98FFFF") -- Ice Crystal
build("frost_mammoth", 16, "E3F6FF", "344D79", "8CD2FA", "5DF6FF") -- Snow Yeti
build("celestial_kitsune", 17, "9EC7E1", "384F77", "F6FAFF", "87FFFF") -- Avalanche Golem
build("crystal_wyrm", 18, "469ED0", "243D86", "C8F5FF", "97FFFF") -- Glacier Wyrm
build("robo_pup", 19, "596175", "292334", "F38D38", "FFE051") -- Forge Mech
build("drill_mole", 20, "364A88", "171834", "E45CFF", "47FEFF") -- Cyber Sentry
build("neon_mantis", 21, "C28B42", "51352B", "F6D175", "6AFBFF") -- Clockwork Titan
build("mecha_gorilla", 22, "596479", "242737", "E68C3C", "FFD04D") -- Tread Tanker
build("mecha_rex", 23, "8CAEC4", "243351", "4E85B5", "3AF7FF") -- Drone Overlord
build("overclock_dragon", 24, "945938", "372D40", "F4B442", "FF8137") -- Scrap Juggernaut
build("star_hopper", 25, "8542AE", "301642", "C376E7", "FF6299") -- Void Horror
build("void_panther", 26, "503867", "1B132C", "B784D3", "B6FF59") -- Xeno Behemoth
build("cosmos_stag", 27, "4B54B8", "19173E", "C153ED", "53FBFF") -- Nebula Archon
build("crystal_golem", 28, "594867", "241B39", "B775A5", "FF4AC9") -- Meteorite Golem
build("cosmic_drake", 29, "AE7BE2", "492482", "FD98E6", "9BF6FF") -- Bio-Parasite
build("nebula_leviathan", 30, "482180", "100A29", "A248F0", "F660FF") -- Abyssal Lord
build("blizzard_yeti", 31, "5976BF", "222455", "F8F9FF", "FF4E89") -- Blizzard Oni
build("aurora_stag", 32, "398EAA", "242451", "B390FF", "67FFBD") -- Aurora Oracle
type Proxy = { palette: { [string]: string }, boxes: { { string | number } } }
local proxies: { [string]: Proxy } = require(script.Parent:WaitForChild("ExpansionBoxes"))
for id, proxy in proxies do
	local palette: { [string]: Color3 } = {}
	for key, hex in proxy.palette do
		palette[key] = Color3.fromHex(hex)
	end
	local blocks: { VoxelModel.Block } = {}
	for _, row in proxy.boxes do
		table.insert(blocks, {
			Name = row[1] :: string,
			Parent = row[2] :: string,
			Key = row[3] :: string,
			Offset = CFrame.new(row[4] :: number, row[5] :: number, row[6] :: number),
			Size = Vector3.new(row[7] :: number, row[8] :: number, row[9] :: number),
		})
	end
	Blueprints[id] = { VoxelSize = 1, Palette = palette, Assemblies = blocks }
end
local mysteryBlueprints = require(script.Parent:WaitForChild("MysteryBlueprints"))
for id, bp in mysteryBlueprints do
	Blueprints[id] = bp
end
return Blueprints
