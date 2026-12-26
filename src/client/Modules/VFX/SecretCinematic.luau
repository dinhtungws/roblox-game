--!strict
-- Lôi Ấn · storm court. The caller owns the folder and all parts below it.
local V = Vector3.new
local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local ICE = rgb(134, 210, 247)
local STONE = rgb(42, 58, 79)
local PALE = rgb(79, 107, 129)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local HITS = { 55 / 30, 85 / 30, 181 / 30, 214 / 30, 271 / 30, 397 / 30, 443 / 30 }
local function new(
	folder: Folder,
	ground: Vector3,
	axis: Vector3,
	side: Vector3
): (number, Vector3, Vector3, boolean) -> ()
	local rng = Random.new(1127)
	local center = ground - axis * 6
	local function at(x: number, y: number, z: number): Vector3
		return center + axis * x + UP * y + side * z
	end
	local function block(name: string, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CastShadow = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.Slate
		p.Parent = folder
		return p
	end
	local function plane(p: Part, face: Enum.NormalId, w: number, h: number): SurfaceGui
		local s = Instance.new("SurfaceGui")
		s.Face = face
		s.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		s.CanvasSize = Vector2.new(w, h)
		s.LightInfluence = 0
		s.Parent = p
		return s
	end
	-- One static sky surface with a softly lit waterline and a clear lunar disc.
	local wall = block("Night", CFrame.lookAt(at(0, 42, -147), at(0, 42, 0)), V(564, 196, 0.1), STONE)
	wall.Transparency = 1
	local sky = plane(wall, Enum.NormalId.Front, 4512, 1568)
	local function skyRect(x: number, y: number, w: number, h: number, c: Color3, z: number): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.one * 0.5
		f.Position = UDim2.fromScale(0.5 - x / 564, 0.5 - (y - 42) / 196)
		f.Size = UDim2.fromScale(w / 564, h / 196)
		f.BackgroundColor3 = c
		f.ZIndex = z
		f.Parent = sky
		return f
	end
	local function mist(x: number, y: number, w: number, h: number, color: Color3, alpha: number, z: number)
		local f = Instance.new("ImageLabel")
		f.BackgroundTransparency = 1
		f.Image = SMOKE
		f.ImageColor3 = color
		f.ImageTransparency = alpha
		f.AnchorPoint = Vector2.one * 0.5
		f.Position = UDim2.fromScale(0.5 - x / 564, 0.5 - (y - 42) / 196)
		f.Size = UDim2.fromScale(w / 564, h / 196)
		f.ZIndex = z
		f.Parent = sky
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(6, 11, 25)),
		ColorSequenceKeypoint.new(0.43, rgb(15, 30, 57)),
		ColorSequenceKeypoint.new(0.62, rgb(42, 76, 112)),
		ColorSequenceKeypoint.new(0.705, rgb(120, 161, 185)),
		ColorSequenceKeypoint.new(0.76, rgb(27, 52, 82)),
		ColorSequenceKeypoint.new(1, rgb(7, 12, 26)),
	})
	gradient.Parent = skyRect(0, 42, 564, 196, rgb(255, 255, 255), 1)
	for _ = 1, 112 do
		local x, y = rng:NextNumber(-180, 180), rng:NextNumber(15, 95)
		local d = rng:NextNumber(0.1, 0.36)
		skyRect(x, y, d, d, ICE, 2).BackgroundTransparency = rng:NextNumber(0.05, 0.65)
	end
	for _ = 1, 19 do
		local x, y = rng:NextNumber(-170, 170), rng:NextNumber(17, 70)
		local w = rng:NextNumber(42, 110)
		mist(x, y, w, w * 0.32, rgb(114, 164, 204), 0.58, 3)
		mist(x, y + 1.7, w, w * 0.36, rgb(8, 21, 47), 0.21, 4)
	end
	local function moon(y: number, reflection: boolean)
		mist(24, y, 100, 100, ICE, if reflection then 0.6 else 0.17, 5)
		mist(24, y, 51, 51, rgb(188, 226, 255), 0.13, 5)
		local f = skyRect(24, y, 17, 17, rgb(216, 238, 255), 6)
		f.BackgroundTransparency = if reflection then 0.41 else 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		mist(26, y - 1, 12, 11, rgb(109, 163, 202), 0.71, 7)
		mist(21, y + 3, 8, 9, rgb(89, 138, 190), 0.78, 7)
	end
	moon(36, false)
	moon(-36, true)
	for i = 1, 28 do
		local x = (i - 14.5) * 13
		local y = rng:NextNumber(1, 6)
		local w = rng:NextNumber(35, 81)
		mist(x, y, w, 14, rgb(139, 182, 206), 0.28, 8)
	end
	-- Distant layered stone ridges. Keep the pass below the moon unobstructed.
	for i = -11, 11 do
		local x = i * 12
		local height = if math.abs(x - 20) < 22 then rng:NextNumber(3, 11) else rng:NextNumber(8, 24)
		local cf = CFrame.fromMatrix(at(x, 0, -96 + rng:NextNumber(-10, 10)), axis, UP)
		block(
			"Ridge",
			cf * CFrame.Angles(0, 0.14, rng:NextNumber(-0.8, 0.8)),
			V(19, height * 1.65, 16),
			rgb(51, 71, 90)
		)
	end
	-- Reflective sheet. The mirrored actors are drawn under this plane by SecretDuel.
	local tide = block(
		"WetRock",
		CFrame.new(center - UP * 0.04),
		V(272, 0.08, 272),
		rgb(29, 56, 80),
		Enum.Material.SmoothPlastic
	)
	tide.Reflectance = 0.065
	tide.Transparency = 0.39
	block("Bed", CFrame.new(center - UP * 47), V(310, 1, 310), rgb(10, 21, 33))
	local function light(pos: Vector3, color: Color3, r: number, power: number): (Part, PointLight)
		local anchor = block("Bounce", CFrame.new(pos), V(0.1, 0.1, 0.1), color)
		anchor.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = r
		l.Shadows = false
		l.Brightness = power
		l.Parent = anchor
		return anchor, l
	end
	light(at(2, 8, -10), ICE, 30, 2.7)
	light(at(-4, 7, 8), rgb(202, 216, 254), 26, 1.1)
	local flashAnchor, flash = light(center, rgb(255, 35, 31), 18, 0)
	-- Broken shrines flank the court. Their mirrored foundations continue below the water.
	local function tower(pos: Vector3, h: number, angle: number)
		local cf = CFrame.lookAt(pos, center) * CFrame.Angles(0, 0, angle)
		local function slab(y: number, w: number, height: number, d: number, color: Color3)
			block("Shrine", cf * CFrame.new(0, y, 0), V(w, height, d), color)
		end
		slab(0, 5.4, 1.4, 5.4, STONE)
		slab(0.89, 4.6, 0.46, 4.6, PALE)
		slab(0, 2.8, h * 2, 2.8, STONE)
		for _, s in { -1, 1 } do
			slab((h - 0.8) * s, 3.3, 0.32, 3.3, PALE)
			slab(h * s, 4.6, 0.54, 4.6, STONE)
			slab((h + 0.52) * s, 3.9, 0.58, 3.9, PALE)
		end
		for _, s in { -1, 1 } do
			block("Inlay", cf * CFrame.new(0, s * h * 0.54, -1.414), V(0.056, h * 0.48, 0.05), ICE, Enum.Material.Neon).Transparency = if s
					== 1
				then 0.38
				else 0.7
		end
	end
	for _, s in { -1, 1 } do
		tower(at(s * 21, 0, -27), 9.8, 0)
		tower(at(s * 35, 0, -28), 14, 0)
		tower(at(s * 32, 0, 5), rng:NextNumber(5, 11), s * 0.18)
		tower(at(s * 47, 0, -18), 6, -s * 0.09)
		local bridge = CFrame.fromMatrix(at(s * 28, 10, -27.5), axis, UP)
		block("Lintel", bridge * CFrame.Angles(0, 0, s * 0.027), V(18, 1.15, 3.7), STONE)
		block("Cornice", bridge * CFrame.new(0, 0.7, 0), V(20, 0.36, 4.25), PALE)
		for j = 1, 12 do
			local x = s * rng:NextNumber(17, 49)
			local z = rng:NextNumber(-33, -19)
			local size = rng:NextNumber(1.1, 5.2)
			block("Rubble", CFrame.new(at(x, 0, z)) * CFrame.Angles(j, 0.7, 0.4), V(size * 1.5, size, size), STONE)
		end
	end
	-- Worn tiles emerge only at the margins of the fighting space.
	for _, s in { -1, 1 } do
		for i = -4, 4 do
			local cf = CFrame.fromMatrix(at(i * 4.8, -0.27, s * rng:NextNumber(12.5, 15)), axis, UP)
			block("Flagstone", cf * CFrame.Angles(0.04, 0.016 * i, 0.036), V(4.65, 0.61, 4.7), STONE)
		end
	end
	-- A broken path of highlights on the water, strongest below the moon.
	local shimmer: { Part } = {}
	for i = 1, 52 do
		local z = rng:NextNumber(-40, 13)
		local x = if i <= 26 then (14 - z) * 0.15 + rng:NextNumber(-3.2, 3.2) else rng:NextNumber(-25, 25)
		local cf = CFrame.fromMatrix(at(x, 0.023, z), axis, UP)
		local part = block(
			"Fleck",
			cf,
			V(rng:NextNumber(0.24, 2.6), 0.025, rng:NextNumber(0.035, 0.097)),
			ICE,
			Enum.Material.Neon
		)
		part.Transparency = 0.87
		if i <= 26 then
			table.insert(shimmer, part)
		end
	end
	local function contact(diameter: number)
		local shadow = block(
			"Footing",
			CFrame.new(center),
			V(0.025, diameter, diameter),
			rgb(2, 7, 17),
			Enum.Material.SmoothPlastic
		)
		shadow.Shape = Enum.PartType.Cylinder
		local wake: { { p: Part, line: UIStroke, start: number } } = {}
		for i = 1, 4 do
			local p = block("Wake", CFrame.new(center), V(1, 0.025, 1), ICE)
			p.Transparency = 1
			local surf = plane(p, Enum.NormalId.Top, 256, 256)
			local ring = Instance.new("Frame")
			ring.Size = UDim2.fromScale(0.94, 0.94)
			ring.Position = UDim2.fromScale(0.03, 0.03)
			ring.BackgroundTransparency = 1
			ring.Parent = surf
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = ring
			local line = Instance.new("UIStroke")
			line.Thickness = 2
			line.Color = ICE
			line.Transparency = 1
			line.Parent = ring
			local fade = Instance.new("UIGradient")
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.2, 0.87),
				NumberSequenceKeypoint.new(0.45, 0.03),
				NumberSequenceKeypoint.new(0.7, 0.97),
				NumberSequenceKeypoint.new(1, 0.15),
			})
			fade.Rotation = i * 63
			fade.Parent = line
			wake[i] = { p = p, line = line, start = -10 }
		end
		local previous: Vector3? = nil
		local last = -10
		local index = 0
		return function(t: number, pos: Vector3, show: boolean)
			local point = V(pos.X, ground.Y + 0.039, pos.Z)
			local height = math.max(0, pos.Y - ground.Y - 3)
			shadow.CFrame = CFrame.new(point) * CFrame.Angles(0, 0, math.pi / 2)
			shadow.Transparency = if show then math.min(0.46 + height * 0.09, 1) else 1
			if t < last then
				for _, item in wake do
					item.start = -10
				end
				last = -10
			end
			local d = if previous then (point - previous).Magnitude else 0
			if show and height < 1.15 and t - last > math.clamp(0.7 - d * 0.41, 0.1, 0.7) then
				index = index % #wake + 1
				local item = wake[index]
				item.start = t
				item.p.Position = point + UP * (0.017 + 0.003 * index)
				previous = point
				last = t
			end
			for _, item in wake do
				local u = math.clamp((t - item.start) / 0.79, 0, 1)
				if u < 1 then
					local width = diameter * (0.37 + u * (1.8 - u))
					item.p.Size = V(width, 0.025, width)
				end
				item.line.Transparency = 0.48 + 0.52 * u
			end
		end
	end
	local hero = contact(2.45)
	local foe = contact(4.25)
	local lastPos = center
	return function(t: number, heroPos: Vector3, foePos: Vector3, reduced: boolean)
		hero(t, heroPos, true)
		foe(t, foePos, t < 14.83)
		if t < 14.83 and (foePos - center).Magnitude < 45 then
			lastPos = foePos
		end
		local strength = 0
		for _, hit in HITS do
			local age = t - hit
			if age >= 0 and age < 1.7 then
				strength = math.max(
					strength,
					(if hit > 14 then 4.5 else 1.8) * math.exp(-age * (if hit > 14 then 3.8 else 11))
				)
			end
		end
		flashAnchor.Position = lastPos + side * 2 + UP * 0.75
		flash.Brightness = strength * (if reduced then 0.18 else 1)
		for i, p in shimmer do
			p.Transparency = 0.74 + 0.19 * math.sin(t * 2.5 + i * 13.2)
		end
	end
end
return { new = new }
