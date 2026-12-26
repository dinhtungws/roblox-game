--!strict
local V = Vector3.new
local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local ROCK = rgb(32, 48, 71)
local ICE = rgb(125, 202, 241)
local function new(folder: Folder, ground: Vector3, axis: Vector3, side: Vector3)
	local rng = Random.new(1127)
	local origin = ground - axis * 4
	local function at(x: number, y: number, z: number): Vector3
		return origin + axis * x + UP * y + side * z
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
	local function disc(name: string, pos: Vector3, r: number, c: Color3): Part
		local p = block(
			name,
			CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
			V(0.025, r, r),
			c,
			Enum.Material.SmoothPlastic
		)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local base = block("Tide", CFrame.new(origin - UP * 0.52), V(300, 1, 300), rgb(21, 41, 61), Enum.Material.Metal)
	base.Reflectance = 0.095
	for i = 1, 32 do
		local a = i * math.pi / 16
		local distance = rng:NextNumber(63, 89)
		local h = rng:NextNumber(12, 39)
		local pos = at(distance * math.cos(a), 0, distance * math.sin(a))
		block(
			"Ridge",
			CFrame.lookAt(pos, origin) * CFrame.Angles(0, 0, rng:NextNumber(-0.8, 0.8)),
			V(23, h, 15),
			rgb(22, 37, 65)
		)
	end
	local moon = at(11, 27, -95)
	local orb = block("Moon", CFrame.new(moon), V(15, 15, 15), rgb(160, 208, 234), Enum.Material.Neon)
	orb.Shape = Enum.PartType.Ball
	for i = 1, 3 do
		local r = 15 + i * i * 2.6
		local glow = block("MoonHalo", CFrame.new(moon), V(r, r, r), ICE, Enum.Material.Neon)
		glow.Shape = Enum.PartType.Ball
		glow.Transparency = 0.93 + i * 0.017
	end
	for _ = 1, 14 do
		local p = block(
			"Cirrus",
			CFrame.new(at(rng:NextNumber(-60, 60), rng:NextNumber(14, 39), -79)),
			V(1, 1, 1),
			rgb(43, 71, 101),
			Enum.Material.SmoothPlastic
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = V(rng:NextNumber(15, 64), rng:NextNumber(0.5, 2.1), 4)
		mesh.Parent = p
		p.CFrame = CFrame.fromMatrix(p.Position, axis, UP)
		p.Transparency = 0.26
	end
	for i = 1, 12 do
		local a = i * math.pi / 6 + 0.21
		local foot = at(36 * math.cos(a), 0, 32 * math.sin(a))
		local tilt = CFrame.lookAt(foot, origin) * CFrame.Angles(0.03, 0, rng:NextNumber(-0.2, 0.2))
		local h = rng:NextNumber(6, 18)
		block("Plinth", tilt, V(4.8, 2, 4.8), ROCK)
		block("Pillar", tilt * CFrame.new(0, h / 2, 0), V(2.7, h, 2.7), ROCK)
		block("Crown", tilt * CFrame.new(0, h, 0) * CFrame.Angles(0.24, 0.1, 0.2), V(3.3, 1, 3.3), ROCK)
		block("ColdInlay", tilt * CFrame.new(0, h * 0.6, -1.36), V(0.055, h * 0.53, 0.05), ICE, Enum.Material.Neon).Transparency =
			0.65
		for j = 1, 3 do
			local r = rng:NextNumber(0.4, 2)
			block("Rubble", tilt * CFrame.new(j * 1.2, 0.2, j) * CFrame.Angles(j, 0.2, 0.5), V(r, r, r), ROCK)
		end
	end
	for _ = 1, 48 do
		local x = rng:NextNumber(-21, 21)
		local z = rng:NextNumber(-30, 20)
		local p = block(
			"Glint",
			CFrame.fromMatrix(at(x, 0.002, z), axis, UP),
			V(rng:NextNumber(0.4, 3.6), 0.025, 0.04),
			ICE,
			Enum.Material.Neon
		)
		p.Transparency = rng:NextNumber(0.78, 0.97)
	end
	local function light(pos: Vector3, color: Color3, r: number): PointLight
		local anchor = block("Bounce", CFrame.new(pos), V(0.1, 0.1, 0.1), color)
		anchor.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = r
		l.Shadows = false
		l.Parent = anchor
		return l
	end
	light(at(1, 8, -10), ICE, 32).Brightness = 3
	light(at(-2, 8, 7), rgb(164, 186, 233), 26).Brightness = 1.2
	local flash = light(at(-5, 4, 0), rgb(255, 27, 40), 25)
	local function feet(radius: number)
		local shadow = disc("Contact", origin, radius, rgb(3, 6, 15))
		local ripple = disc("Wake", origin, 0.1, ICE)
		ripple.Transparency = 1
		local surf = Instance.new("SurfaceGui")
		surf.Face = Enum.NormalId.Right
		surf.CanvasSize = Vector2.new(256, 256)
		surf.LightInfluence = 0
		surf.Parent = ripple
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
		line.Parent = ring
		return function(t: number, pos: Vector3, show: boolean)
			local point = V(pos.X, ground.Y + 0.031, pos.Z)
			shadow.Position = point
			shadow.Transparency = if show then math.clamp(0.34 + (pos.Y - ground.Y - 3) * 0.15, 0.3, 1) else 1
			local u = t % 1
			local r = radius * (0.5 + u)
			ripple.Size = V(0.026, r, r)
			ripple.Position = point + UP * 0.008
			surf.Enabled = show and pos.Y - ground.Y < 4.2
			line.Transparency = 0.64 + 0.36 * u
		end
	end
	local hero = feet(3.5)
	local foe = feet(5.5)
	return function(seconds: number, heroPos: Vector3, foePos: Vector3, reduced: boolean)
		hero(seconds * 1.3, heroPos, true)
		foe(seconds + 0.25, foePos, seconds < 14.8)
		local strength = 0
		for _, t in { 1.8, 2.8, 6, 7.1, 9, 13.2, 14.77 } do
			local age = seconds - t
			if age >= 0 then
				strength = math.max(strength, (if t > 14 then 5 else 2) * math.exp(-age * (if t > 14 then 3 else 10)))
			end
		end
		flash.Brightness = if reduced then strength * 0.18 else strength
	end
end
return { new = new }
