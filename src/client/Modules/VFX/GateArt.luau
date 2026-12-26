--!strict
-- Original procedural portal. Local -Z points into the arena.
local Assets = game:GetService("AssetService")
local Maid = require(game:GetService("ReplicatedStorage").Shared.Maid)
local Art = {}
local palettes: { [string]: { number } } = {
	starter_meadow = { 0x226b5d, 0x85d559, 0x26f7b4, 1 },
	desert_canyon = { 0xb75c24, 0xffb74c, 0xff990f, 2 },
	snow_peak = { 0x3864b8, 0xb5edff, 0x47ceff, 3 },
	robot_city = { 0x243257, 0xc378ff, 0x25f0ff, 4 },
	alien_planet = { 0x42247b, 0xdf76ff, 0xb74cff, 5 },
	pearlwake_reef = { 0xbd3c50, 0xff8870, 0xff5061, 6 },
	emberbell_foundry = { 0x532637, 0xe68235, 0xff410b, 3 },
	mooncap_hollow = { 0x473375, 0xf988de, 0xd958ff, 1 },
	kitewind_heights = { 0x923032, 0xffdc92, 0xff7954, 4 },
	eclipse_court = { 0x201844, 0xf1bb54, 0x872aff, 5 },
}
local function rgb(n: number): Color3
	return Color3.fromRGB(math.floor(n / 65536), math.floor(n / 256) % 256, n % 256)
end
local white = Color3.new(1, 1, 1)
local function mask(): EditableImage?
	local size = 192
	local pixels = buffer.create(size * size * 4)
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local u, v = (x + 0.5) / 96 - 1, (y + 0.5) / 96 - 1
			local r = math.sqrt(u * u + v * v)
			local phase = math.atan2(v, u) * 2 + r * 10
			local wave = (1 + math.cos(phase)) * 0.5
			local glow = (wave ^ 19 * 0.78 + wave ^ 3 * 0.32 + ((1 + math.cos(phase * 2.5 + 2 * r)) * 0.5) ^ 22 * 0.13)
				* math.clamp((1 - r) * 2.6, 0, 1)
			local alpha = math.min(1, glow * math.min(1, r * 7) + math.exp(-r * r * 55))
			buffer.writeu32(pixels, (y * size + x) * 4, 0xffffff + math.floor(alpha * 255) * 16777216)
		end
	end
	local im = Assets:CreateEditableImage({ Size = Vector2.new(size, size) })
	if im then
		im:WritePixelsBuffer(Vector2.zero, im.Size, pixels)
	end
	return im
end

type View = { model: Model, spin: ImageLabel, lamp: PointLight, key: string, origin: CFrame? }
local function build(key: string, im: EditableImage?): View
	local p = palettes[key] or palettes.starter_meadow
	local stone, trim, fire, kind = rgb(p[1]), rgb(p[2]), rgb(p[3]), p[4]
	local model = Instance.new("Model")
	model.Name = "RiftArch"
	local function block(cf: CFrame, size: Vector3, color: Color3, lit: boolean?): Part
		local part = Instance.new("Part")
		part.Name = if lit then "Ember" else "Carving"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Size = size
		part.Color = color
		part.CFrame = cf
		part.Parent = model
		return part
	end
	local function pose(x: number, y: number, z: number, a: number): CFrame
		return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(a))
	end
	local function jewel(cf: CFrame, r: number)
		local mount = cf * CFrame.Angles(0, 0, math.pi / 4)
		block(mount, Vector3.new(r * 1.4, r * 1.4, 0.44), stone:Lerp(Color3.new(), 0.46))
		block(mount * CFrame.new(0, 0, -0.25), Vector3.new(r, r, 0.36), fire:Lerp(white, 0.56), true)
	end
	local root = block(CFrame.identity, Vector3.one * 0.1, stone)
	root.Transparency = 1
	model.PrimaryPart = root
	-- The gradient and rotating highlight share one world-space plane.
	local plane = block(CFrame.new(0, 10, 0), Vector3.new(16, 20, 0.08), stone)
	plane.Transparency = 1
	local ui = Instance.new("SurfaceGui")
	ui.Name = "Rift"
	ui.Face = Enum.NormalId.Front
	ui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	ui.CanvasSize = Vector2.new(400, 500)
	ui.LightInfluence = 0
	ui.Brightness = 1.65
	ui.ClipsDescendants = true
	ui.Parent = plane
	local function veil(y: number, h: number, rounded: boolean)
		local panel = Instance.new("Frame")
		panel.Size = UDim2.fromOffset(400, h)
		panel.Position = UDim2.fromOffset(0, y)
		panel.BorderSizePixel = 0
		panel.BackgroundColor3 = white
		panel.Parent = ui
		if rounded then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = panel
		end
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		local mid = fire:Lerp(stone, 0.34)
		gradient.Color = if rounded
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, stone:Lerp(Color3.new(), 0.58)),
				ColorSequenceKeypoint.new(0.5, mid),
				ColorSequenceKeypoint.new(1, fire),
			})
			else ColorSequence.new({
				ColorSequenceKeypoint.new(0, mid),
				ColorSequenceKeypoint.new(0.65, fire),
				ColorSequenceKeypoint.new(1, fire:Lerp(white, 0.38)),
			})
		gradient.Parent = panel
	end
	veil(0, 400, true)
	veil(200, 300, false)
	local spin = Instance.new("ImageLabel")
	spin.Name = "Spiral"
	spin.BackgroundTransparency = 1
	spin.Size = UDim2.fromOffset(398, 398)
	spin.AnchorPoint = Vector2.new(0.5, 0.5)
	spin.Position = UDim2.fromOffset(200, 266)
	spin.ImageColor3 = fire:Lerp(white, 0.83)
	if im then
		spin.ImageContent = Content.fromObject(im)
	end
	spin.Parent = ui
	local sill = block(CFrame.new(0, 0.12, -0.65), Vector3.new(16, 0.24, 1.7), fire:Lerp(white, 0.16), true)
	local lamp = Instance.new("PointLight")
	lamp.Range = 14
	lamp.Color = fire
	lamp.Shadows = false
	lamp.Parent = sill
	for i = -5, 5 do
		local a = math.rad(i * 180 / 11)
		local cf = CFrame.new(0, 12, 0) * CFrame.Angles(0, 0, a) * CFrame.new(0, 9, -0.95)
		block(cf, Vector3.new(2.94, 3.18, 2.4), stone:Lerp(trim, if i % 2 == 0 then 0.36 else 0.16))
		block(cf * CFrame.new(0, -1.48, -1.2), Vector3.new(2.21, 0.23, 0.22), fire, true)
		if i % 2 == 0 then
			jewel(cf * CFrame.new(0, 0.12, -1.24), 0.59)
		end
	end
	for _, s in { -1, 1 } do
		for k = 0, 3 do
			local y = k * 3 + 1.5
			block(pose(s * 9, y, -1, 0), Vector3.new(3.3, 2.94, 2.7), stone:Lerp(trim, 0.12 + 0.14 * (k % 2)))
			block(pose(s * 7.41, y, -2.36, 0), Vector3.new(0.24, 3, 0.24), fire, true)
		end
		block(pose(s * 9, 1, -1.4, 0), Vector3.new(4.7, 2, 3.55), stone)
		block(pose(s * 9, 2.13, -1.4, 0), Vector3.new(4.3, 0.42, 3.3), trim)
		jewel(pose(s * 9, 6, -2.41, 0), 1.23)
		for k = 0, 2 do
			local cf = pose(s * (6.2 + k * 1.96), 19.3 - k * 2, -1.65, -s * (22 + k * 13))
			if kind == 6 then
				block(cf, Vector3.new(0.78, 5.5, 1), trim)
				for _, b in { -1, 1 } do
					block(cf * pose(b * 0.68, 1, 0, -b * 38), Vector3.new(0.55, 2.4, 0.7), trim)
					block(cf * CFrame.new(b * 1.36, 1.96, 0), Vector3.one * 0.93, fire:Lerp(white, 0.52), true).Shape =
						Enum.PartType.Ball
				end
			elseif kind == 1 or kind == 3 then
				local leaf = block(cf, Vector3.new(1.65, 6 - k, 1.5), trim)
				if kind == 1 then
					leaf.Shape = Enum.PartType.Ball
				end
				block(cf * CFrame.new(0, 0.25, -0.77), Vector3.new(0.22, 3.6 - k * 0.42, 0.22), fire, true)
			elseif kind == 4 then
				block(cf, Vector3.new(2.1, 4, 1.35), stone)
				block(cf * CFrame.new(0, 1, -0.72), Vector3.new(1.72, 0.4, 0.4), trim, true)
			else
				block(cf * pose(0, 0.3, 0, 45), Vector3.new(2.65, 2.65, 1.4), trim)
				jewel(cf * CFrame.new(0, 0.3, -0.85), 0.82)
			end
		end
	end
	block(pose(0, 21.4, -2, 45), Vector3.new(3.55, 3.55, 1.45), trim)
	jewel(pose(0, 21.4, -2.8, 0), 1.9)
	return { model = model, spin = spin, lamp = lamp, key = key, origin = nil }
end
function Art.new(maid: Maid.Maid)
	local ok, result = pcall(mask)
	local im: EditableImage? = if ok then result else nil
	local views: { [BasePart]: View } = {}
	maid:GiveTask(function()
		for _, v in views do
			v.model:Destroy()
		end
		if im then
			im:Destroy()
		end
	end)
	return function(base: BasePart, origin: CFrame?, key: string, side: number, now: number)
		local v = views[base]
		if not origin then
			if v then
				v.model:Destroy()
				views[base] = nil
			end
			return
		end
		if not v or v.key ~= key then
			if v then
				v.model:Destroy()
			end
			v = build(key, im)
			views[base] = v
		end
		if v.origin ~= origin then
			v.origin = origin
			v.model:PivotTo(origin * CFrame.new(-side * 2.66, 0, 0) * CFrame.Angles(0, side * math.pi / 2, 0))
		end
		if not v.model.Parent then
			v.model.Parent = workspace
		end
		v.spin.Rotation = (now * 52 + origin.Z + side * 40) % 360
		v.lamp.Brightness = 1.45 + 0.25 * math.sin(now * 3)
	end
end
return Art
