--!strict
local assets = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local gold = Color3.fromHex("F5C451")
local cyan = Color3.fromHex("5AF2FF")
local violet = Color3.fromHex("B25CFF")
local slate = Color3.fromHex("2F255A")
local stone = Color3.fromHex("1C1538")
local yaw = function(angle: number)
	return CFrame.Angles(0, angle, 0)
end
type Art = { width: number, height: number, pixels: string }
type Ring = { anchor: Part, nodes: { Attachment }, arcs: { Beam } }

local function part(parent: Instance, name: string, color: Color3, neon: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- Four cubic arcs sharing their endpoints keep the outline continuous at every scale.
local function ring(parent: Instance, name: string, width: number, color: Color3): Ring
	local anchor = part(parent, name, color, false)
	local nodes: { Attachment } = {}
	local arcs: { Beam } = {}
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Parent = anchor
		nodes[i] = a
	end
	for i = 1, 4 do
		local b = Instance.new("Beam")
		b.Enabled = false
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Color = ColorSequence.new(color)
		b.Width0 = width
		b.Width1 = width
		b.Segments = 10
		b.Attachment0 = nodes[i]
		b.Attachment1 = nodes[i % 4 + 1]
		b.Parent = anchor
		arcs[i] = b
	end
	return { anchor = anchor, nodes = nodes, arcs = arcs }
end

local function pose(r: Ring, cf: CFrame, radius: number, scale: number, trans: number)
	r.anchor.CFrame = cf
	local size = radius * scale
	for i, b in r.arcs do
		b.Enabled = trans < 0.995
		if b.Enabled then
			r.nodes[i].CFrame = yaw((i - 1) * math.pi / 2) * CFrame.new(0, 0, size)
			b.CurveSize0 = size * 0.552285
			b.CurveSize1 = b.CurveSize0
			b.Transparency = NumberSequence.new(trans)
		end
	end
end

local function new(folder: Folder, sky: Vector3, ground: Vector3)
	local images: { EditableImage } = {}
	local art = require(script.Parent.MysteryPortalData)
	local function plate(name: string, data: Art, face: Enum.NormalId)
		local p = part(folder, name, stone, false)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.LightInfluence = 0
		gui.Brightness = 2.3
		gui.CanvasSize = Vector2.new(data.width, data.height)
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.Parent = p
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Parent = gui
		local ok = pcall(function()
			local size = Vector2.new(data.width, data.height)
			local img = assert(assets:CreateEditableImage({ Size = size }))
			table.insert(images, img)
			img:WritePixelsBuffer(Vector2.zero, size, encoding:Base64Decode(buffer.fromstring(data.pixels)))
			label.ImageContent = Content.fromObject(img)
		end)
		return function(cf: CFrame, w: number, h: number, opacity: number)
			gui.Enabled = ok and opacity > 0.001
			if gui.Enabled then
				p.Size = if face == Enum.NormalId.Front then Vector3.new(w, h, 0.02) else Vector3.new(w, 0.02, h)
				p.CFrame = cf
				label.ImageTransparency = 1 - math.clamp(opacity, 0, 1)
			end
		end
	end
	local top = Enum.NormalId.Top
	local front = Enum.NormalId.Front
	local outer = plate("OuterRing", art.OuterRing, top)
	local inner = plate("InnerSigil", art.InnerSigil, top)
	local crest = plate("CoreCrest", art.CoreCrest, top)
	local vortex = plate("PortalVortex", art.Vortex, Enum.NormalId.Bottom)
	local crack = plate("RiftCrack", art.RiftCrack, front)
	local column = plate("SummonBeam", art.Beam, front)
	local halo = plate("HoveringRunes", art.OuterRing, top)
	local gyroA = ring(folder, "GyroRingA", 0.21, gold)
	local gyroB = ring(folder, "GyroRingB", 0.15, cyan)
	-- Two helical strands stay visible even when the image budget is exhausted.
	local strands: { { Attachment } } = {}
	local spine = part(folder, "SummonSpine", violet, false)
	spine.CFrame = CFrame.new(ground)
	for i = 1, 2 do
		local nodes: { Attachment } = {}
		for j = 1, 7 do
			local node = Instance.new("Attachment")
			node.Parent = spine
			nodes[j] = node
			if j > 1 then
				local arc = Instance.new("Beam")
				arc.Enabled = false
				arc.Attachment0 = nodes[j - 1]
				arc.Attachment1 = node
				arc.Width0 = 0.35
				arc.Width1 = 0.35
				arc.FaceCamera = true
				arc.CurveSize0 = 1.45
				arc.CurveSize1 = 1.45
				arc.Color = ColorSequence.new(if i == 1 then cyan else gold, violet)
				arc.LightEmission = 1
				arc.Transparency = NumberSequence.new(0.26)
				arc.Parent = node
			end
		end
		strands[i] = nodes
	end
	local function chassis(name: string, r: number, overhead: boolean)
		local base = part(folder, name, stone, false)
		base.Shape = Enum.PartType.Cylinder
		local rim = ring(folder, name .. "Gold", 0.16, gold)
		local lip = ring(folder, name .. "Lip", 0.14, violet)
		local locks: { Part } = {}
		local stripes: { Part } = {}
		local gems: { Part } = {}
		for i = 1, 8 do
			locks[i] = part(folder, name .. "Lock" .. i, slate, false)
			stripes[i] = part(folder, name .. "Inlay" .. i, gold, false)
			gems[i] = part(folder, name .. "Gem" .. i, if i % 2 == 0 then cyan else violet, true)
		end
		return function(cf: CFrame, s: number, alpha: number, t: number)
			local depth = if overhead then 0.85 else 0.32
			local y = if overhead then -0.48 else 0.28
			base.Size = Vector3.new(depth, 2 * r * s, 2 * r * s)
			base.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
			base.Transparency = 1 - alpha
			pose(rim, cf * CFrame.new(0, y, 0), r - 0.1, s, 1 - alpha)
			pose(lip, cf * CFrame.new(0, y, 0), r - 1.1, s, 1 - alpha)
			for i, p in locks do
				local axis = cf * yaw(i * math.pi / 4)
				local lock = axis * CFrame.new(0, 0, (r - 0.32) * s)
				p.CFrame = lock
				p.Size = Vector3.new(1, 1.22, if overhead then 2.45 else 1.35) * s
				p.Transparency = 1 - alpha
				stripes[i].CFrame = lock
				stripes[i].Size = Vector3.new(0.25, p.Size.Y + 0.03, p.Size.Z + 0.03)
				stripes[i].Transparency = 1 - alpha
				local gem = gems[i]
				gem.Size = Vector3.new(0.72, 0.72, 0.72) * s
				gem.CFrame = axis
					* CFrame.new(0, (if overhead then -1.15 else 1.32) + math.sin(3 * t + i) * 0.22, (r + 0.38) * s)
					* CFrame.Angles(0.62, t * 1.8, math.pi / 4)
				gem.Transparency = 1 - alpha
			end
		end
	end
	local portal = chassis("SkyPortal", 10.1, true)
	local altar = chassis("AltarRing", 9.45, false)
	local function update(t: number, intensity: number)
		local a = math.clamp(intensity, 0, 1)
		local s = math.max(a, 0.04)
		local upper = CFrame.new(sky)
		local live = t >= 2.6 and t < 5.85
		for i, nodes in strands do
			for j, node in nodes do
				local arc = node:FindFirstChildOfClass("Beam")
				if arc then
					arc.Enabled = live
				end
				if live then
					local phase = t * 3 + i * math.pi + (j - 1) * math.pi / 2
					local x, z = math.cos(phase), math.sin(phase)
					node.Position = Vector3.new(x * 1.45, (j - 1) * (sky.Y - ground.Y) / 6, z * 1.45)
					node.Axis = Vector3.new(-z, 1.41, x).Unit
				end
			end
		end
		portal(upper * yaw(t * 0.32), s, a, t)
		pose(gyroA, upper * yaw(t * 1.25) * CFrame.Angles(math.rad(17), 0, 0), 11.25, s, 1 - a)
		pose(gyroB, upper * yaw(-t * 1.65) * CFrame.Angles(math.rad(-15), 0, 0), 7.6, s, 1 - a)
		vortex(upper * CFrame.new(0, -0.66, 0) * yaw(-1.65 * t), 18 * s, 18 * s, a)
		local open = math.clamp((t - 2.6) / 0.46, 0, 1)
		local k = math.max(0.025, 1 - (1 - open) ^ 3)
		local lower = CFrame.new(ground)
		altar(lower, k, open, t)
		local power = open * (1 - 0.45 * math.clamp((t - 5.85) / 1.75, 0, 1))
		local coil = math.clamp((t - 4.6) / 1.25, 0, 1) * math.clamp((6.4 - t) / 0.55, 0, 1)
		local size = 17 * k
		local pulse = size * (1 + coil * 0.42 + 0.055 * math.sin(t * 10))
		outer(lower * CFrame.new(0, 0.31, 0) * yaw(math.rad(18) * t), size, size, power)
		inner(lower * CFrame.new(0, 0.35, 0) * yaw(math.rad(-28) * t), size, size, power)
		crest(lower * CFrame.new(0, 0.39, 0) * yaw(t), pulse, pulse, power)
		halo(
			lower * CFrame.new(0, 3.25 + math.sin(4 * t) * 0.28, 0) * yaw(-t),
			12,
			12,
			math.clamp((t - 5.75) * 5, 0, 1) * math.clamp((7.6 - t) / 1.1, 0, 1)
		)
		local cam = workspace.CurrentCamera
		if cam then
			local mid = sky:Lerp(ground, 0.5)
			local look = cam.CFrame.Position
			local flat = Vector3.new(look.X, mid.Y, look.Z)
			if (flat - mid).Magnitude > 0.01 then
				column(
					CFrame.lookAt(mid, flat),
					7 + coil,
					sky.Y - ground.Y,
					open * math.clamp((5.85 - t) * 5, 0, 1) * 0.78
				)
			end
			local at = if t < 2.6 then sky - Vector3.yAxis else ground + Vector3.yAxis * 4
			local flash = if t < 2.6 then 1 - t / 0.72 else 1 - math.abs(t - 5.85) / 0.36
			crack(CFrame.new(at) * cam.CFrame.Rotation, 17, 17, flash)
		end
	end
	local function destroy()
		for _, image in images do
			image:Destroy()
		end
		table.clear(images)
	end
	return update, destroy
end
return { new = new, ring = ring, pose = pose }
