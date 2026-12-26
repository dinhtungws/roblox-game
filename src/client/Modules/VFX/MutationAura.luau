--!strict
-- MutationAura: Single Source of Truth for client-side visual VFX on mutated monsters.
-- Works identically whether a monster is held in hand or roaming on a player's plot.
-- Respects AGENTS.md particle budgets (<=300 mobile / <=1000 PC client-wide),
-- distance-culls emitters, adapts particle scale dynamically after ScaleTo, and cleans up cleanly.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local CULL_DIST = if IS_MOBILE then 60 else 110
local BUDGET_MULT = if IS_MOBILE then 0.55 else 1.0
local STEP_INTERVAL = 0.25

local SPARKLE_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"

local rgb = Color3.fromRGB

type EmitterSpec = {
	Name: string,
	Texture: string,
	Color: ColorSequence,
	Rate: number,
	Lifetime: NumberRange,
	Speed: NumberRange,
	SizeBase: number,
	SizeEnd: number,
	SpreadAngle: Vector2,
	Acceleration: Vector3,
	RotSpeed: NumberRange,
	Drag: number,
	LightEmission: number,
	LightInfluence: number,
	Transparency: NumberSequence,
	LockedToPart: boolean,
	OffsetY: number,
}

type MutationProfile = {
	LightColor: Color3,
	LightBrightness: number,
	LightRange: number,
	GlintColor: Color3?,
	StarRaysColor: Color3?,
	RainbowShift: boolean?,
	Emitters: { EmitterSpec },
}

local FADE_SMOOTH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.22, 0.12),
	NumberSequenceKeypoint.new(0.72, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})

local FADE_MIST = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.25, 0.52),
	NumberSequenceKeypoint.new(0.68, 0.70),
	NumberSequenceKeypoint.new(1, 1),
})

local RAINBOW_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, rgb(255, 76, 118)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 214, 62)),
	ColorSequenceKeypoint.new(0.50, rgb(74, 242, 152)),
	ColorSequenceKeypoint.new(0.75, rgb(64, 206, 255)),
	ColorSequenceKeypoint.new(1.00, rgb(208, 108, 255)),
})

local PROFILES: { [string]: MutationProfile } = {
	Silver = {
		LightColor = rgb(224, 236, 255),
		LightBrightness = 1.15,
		LightRange = 8,
		GlintColor = rgb(238, 246, 255),
		Emitters = {
			{
				Name = "SilverGlint",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(255, 255, 255), rgb(176, 198, 224)),
				Rate = 7,
				Lifetime = NumberRange.new(0.45, 0.85),
				Speed = NumberRange.new(0.9, 2.0),
				SizeBase = 0.24,
				SizeEnd = 0.0,
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 0.4, 0),
				RotSpeed = NumberRange.new(-90, 90),
				Drag = 2.5,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.15,
			},
			{
				Name = "SilverSheen",
				Texture = SMOKE_TEX,
				Color = ColorSequence.new(rgb(212, 226, 244), rgb(156, 174, 198)),
				Rate = 3,
				Lifetime = NumberRange.new(0.7, 1.1),
				Speed = NumberRange.new(0.3, 0.8),
				SizeBase = 0.34,
				SizeEnd = 0.56,
				SpreadAngle = Vector2.new(120, 40),
				Acceleration = Vector3.new(0, 0.6, 0),
				RotSpeed = NumberRange.new(-40, 40),
				Drag = 1.8,
				LightEmission = 0.45,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.1,
			},
		},
	},
	Gold = {
		LightColor = rgb(255, 212, 74),
		LightBrightness = 1.55,
		LightRange = 9,
		GlintColor = rgb(255, 232, 92),
		Emitters = {
			{
				Name = "GoldSparkle",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(255, 248, 168), rgb(250, 184, 16)),
				Rate = 9,
				Lifetime = NumberRange.new(0.6, 1.05),
				Speed = NumberRange.new(1.1, 2.4),
				SizeBase = 0.26,
				SizeEnd = 0.02,
				SpreadAngle = Vector2.new(150, 150),
				Acceleration = Vector3.new(0, 1.4, 0),
				RotSpeed = NumberRange.new(-120, 120),
				Drag = 1.8,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.1,
			},
			{
				Name = "GoldDust",
				Texture = SMOKE_TEX,
				Color = ColorSequence.new(rgb(255, 214, 72), rgb(218, 146, 12)),
				Rate = 3,
				Lifetime = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(0.4, 0.9),
				SizeBase = 0.36,
				SizeEnd = 0.62,
				SpreadAngle = Vector2.new(90, 45),
				Acceleration = Vector3.new(0, 0.8, 0),
				RotSpeed = NumberRange.new(-50, 50),
				Drag = 1.6,
				LightEmission = 0.55,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.15,
			},
		},
	},
	Frost = {
		LightColor = rgb(98, 216, 255),
		LightBrightness = 1.75,
		LightRange = 10,
		GlintColor = rgb(196, 246, 255),
		Emitters = {
			{
				Name = "FrostFlakes",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(230, 250, 255), rgb(84, 204, 255)),
				Rate = 8,
				Lifetime = NumberRange.new(1.0, 1.6),
				Speed = NumberRange.new(0.35, 0.9),
				SizeBase = 0.24,
				SizeEnd = 0.08,
				SpreadAngle = Vector2.new(160, 45),
				Acceleration = Vector3.new(0, -1.6, 0),
				RotSpeed = NumberRange.new(-80, 80),
				Drag = 0.8,
				LightEmission = 0.92,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = false,
				OffsetY = 0.35,
			},
			{
				Name = "FrostChill",
				Texture = SMOKE_TEX,
				Color = ColorSequence.new(rgb(186, 242, 255), rgb(64, 178, 248)),
				Rate = 4,
				Lifetime = NumberRange.new(0.9, 1.3),
				Speed = NumberRange.new(0.35, 0.8),
				SizeBase = 0.42,
				SizeEnd = 0.72,
				SpreadAngle = Vector2.new(180, 20),
				Acceleration = Vector3.new(0, -0.45, 0),
				RotSpeed = NumberRange.new(-35, 35),
				Drag = 1.4,
				LightEmission = 0.4,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.2,
			},
		},
	},
	Blizzard = {
		LightColor = rgb(138, 240, 255),
		LightBrightness = 2.4,
		LightRange = 12,
		GlintColor = rgb(146, 248, 255),
		Emitters = {
			{
				Name = "BlizzardGale",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(245, 254, 255), rgb(56, 206, 255)),
				Rate = 12,
				Lifetime = NumberRange.new(0.55, 0.95),
				Speed = NumberRange.new(2.2, 4.2),
				SizeBase = 0.26,
				SizeEnd = 0.04,
				SpreadAngle = Vector2.new(180, 30),
				Acceleration = Vector3.new(2.6, 0.6, 0),
				RotSpeed = NumberRange.new(-220, 220),
				Drag = 1.0,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.05,
			},
			{
				Name = "BlizzardSquall",
				Texture = SMOKE_TEX,
				Color = ColorSequence.new(rgb(220, 250, 255), rgb(78, 198, 255)),
				Rate = 5,
				Lifetime = NumberRange.new(0.65, 1.05),
				Speed = NumberRange.new(1.0, 2.0),
				SizeBase = 0.48,
				SizeEnd = 0.86,
				SpreadAngle = Vector2.new(180, 25),
				Acceleration = Vector3.new(1.8, 0.3, 0),
				RotSpeed = NumberRange.new(90, 170),
				Drag = 1.2,
				LightEmission = 0.55,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.05,
			},
		},
	},
	Luminous = {
		LightColor = rgb(255, 248, 196),
		LightBrightness = 2.8,
		LightRange = 13,
		GlintColor = rgb(255, 255, 226),
		StarRaysColor = rgb(255, 244, 172),
		Emitters = {
			{
				Name = "LuminousMotes",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(255, 255, 255), rgb(255, 232, 118)),
				Rate = 10,
				Lifetime = NumberRange.new(0.7, 1.2),
				Speed = NumberRange.new(0.8, 2.0),
				SizeBase = 0.30,
				SizeEnd = 0.02,
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 2.0, 0),
				RotSpeed = NumberRange.new(-90, 90),
				Drag = 1.4,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.0,
			},
		},
	},
	Rainbow = {
		LightColor = rgb(232, 121, 249),
		LightBrightness = 2.0,
		LightRange = 11,
		GlintColor = rgb(255, 242, 138),
		RainbowShift = true,
		Emitters = {
			{
				Name = "RainbowPrism",
				Texture = SPARKLE_TEX,
				Color = RAINBOW_COLORS,
				Rate = 11,
				Lifetime = NumberRange.new(0.6, 1.1),
				Speed = NumberRange.new(1.3, 2.8),
				SizeBase = 0.28,
				SizeEnd = 0.02,
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 1.0, 0),
				RotSpeed = NumberRange.new(-160, 160),
				Drag = 1.6,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.1,
			},
			{
				Name = "RainbowMist",
				Texture = SMOKE_TEX,
				Color = RAINBOW_COLORS,
				Rate = 4,
				Lifetime = NumberRange.new(0.75, 1.15),
				Speed = NumberRange.new(0.4, 0.9),
				SizeBase = 0.38,
				SizeEnd = 0.66,
				SpreadAngle = Vector2.new(140, 60),
				Acceleration = Vector3.new(0, 0.7, 0),
				RotSpeed = NumberRange.new(-60, 60),
				Drag = 1.5,
				LightEmission = 0.6,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.1,
			},
		},
	},
	Ruby = {
		LightColor = rgb(244, 52, 86),
		LightBrightness = 2.6,
		LightRange = 12,
		GlintColor = rgb(255, 128, 156),
		StarRaysColor = rgb(244, 63, 94),
		Emitters = {
			{
				Name = "RubyShards",
				Texture = SPARKLE_TEX,
				Color = ColorSequence.new(rgb(255, 192, 208), rgb(224, 18, 56)),
				Rate = 10,
				Lifetime = NumberRange.new(0.55, 1.0),
				Speed = NumberRange.new(1.2, 2.6),
				SizeBase = 0.28,
				SizeEnd = 0.0,
				SpreadAngle = Vector2.new(160, 120),
				Acceleration = Vector3.new(0, 2.2, 0),
				RotSpeed = NumberRange.new(-140, 140),
				Drag = 1.5,
				LightEmission = 1,
				LightInfluence = 0,
				Transparency = FADE_SMOOTH,
				LockedToPart = true,
				OffsetY = 0.05,
			},
			{
				Name = "RubyGlow",
				Texture = SMOKE_TEX,
				Color = ColorSequence.new(rgb(244, 48, 86), rgb(124, 12, 34)),
				Rate = 4,
				Lifetime = NumberRange.new(0.75, 1.15),
				Speed = NumberRange.new(0.45, 1.0),
				SizeBase = 0.40,
				SizeEnd = 0.72,
				SpreadAngle = Vector2.new(100, 45),
				Acceleration = Vector3.new(0, 1.1, 0),
				RotSpeed = NumberRange.new(-55, 55),
				Drag = 1.5,
				LightEmission = 0.52,
				LightInfluence = 0,
				Transparency = FADE_MIST,
				LockedToPart = true,
				OffsetY = -0.15,
			},
		},
	},
}

type TrackedAura = {
	Model: Model,
	Host: BasePart,
	Mutation: string,
	Profile: MutationProfile,
	Mounts: { Attachment },
	Emitters: { { Emitter: ParticleEmitter, Spec: EmitterSpec } },
	Light: PointLight?,
	Glint: BillboardGui?,
	Rays: BillboardGui?,
	LastExtent: number,
	Visible: boolean,
	Connections: { RBXScriptConnection },
}

local tracked: { [Model]: TrackedAura } = {}
local driverStarted = false

local function computeExtent(model: Model, host: BasePart): number
	local ok, ext = pcall(function()
		return model:GetExtentsSize()
	end)
	if ok and typeof(ext) == "Vector3" then
		local m = math.max(ext.X, ext.Y, ext.Z)
		if m > 0.1 then
			return math.clamp(m, 0.8, 20)
		end
	end
	return math.clamp(math.max(host.Size.X, host.Size.Y, host.Size.Z) * 1.8, 0.8, 20)
end

local function applyExtentScaling(entry: TrackedAura, extent: number)
	if math.abs(extent - entry.LastExtent) < 0.08 * math.max(1, entry.LastExtent) then
		return
	end
	entry.LastExtent = extent
	local scaleFactor = math.clamp(extent / 3.2, 0.38, 3.2)
	local sq = math.sqrt(scaleFactor)

	for _, item in entry.Emitters do
		local spec = item.Spec
		local em = item.Emitter
		local p0 = math.clamp(spec.SizeBase * sq, 0.12, 1.8)
		local p1 = math.clamp(spec.SizeEnd * sq, 0.0, 2.2)
		if p1 <= 0.02 then
			em.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.32, p0),
				NumberSequenceKeypoint.new(1, 0),
			})
		else
			em.Size = NumberSequence.new(p0, p1)
		end
		em.Speed = NumberRange.new(spec.Speed.Min * scaleFactor, spec.Speed.Max * scaleFactor)
		em.Acceleration = spec.Acceleration * scaleFactor
	end

	for i, mount in entry.Mounts do
		local spec = entry.Profile.Emitters[i]
		if spec then
			mount.Position = Vector3.new(0, spec.OffsetY * extent * 0.42, 0)
		end
	end

	if entry.Light then
		entry.Light.Range = math.clamp(entry.Profile.LightRange * sq, 5, 36)
	end
	if entry.Glint then
		local gDim = math.clamp(1.25 * sq, 0.85, 3.6)
		entry.Glint.Size = UDim2.fromScale(gDim, gDim)
		entry.Glint.StudsOffsetWorldSpace = Vector3.new(extent * 0.28, extent * 0.34, 0)
	end
	if entry.Rays then
		local rDim = math.clamp(3.2 * sq, 2.1, 10.5)
		entry.Rays.Size = UDim2.fromScale(rDim, rDim)
	end
end

local function setAuraVisible(entry: TrackedAura, visible: boolean)
	if entry.Visible == visible then
		return
	end
	entry.Visible = visible
	for _, item in entry.Emitters do
		item.Emitter.Enabled = visible
		if not visible then
			item.Emitter:Clear()
		end
	end
	if entry.Light then
		entry.Light.Enabled = visible
	end
	if entry.Glint then
		entry.Glint.Enabled = visible
	end
	if entry.Rays then
		entry.Rays.Enabled = visible
	end
end

local MutationAura = {}

function MutationAura.Clear(model: Model)
	local existing = tracked[model]
	if existing then
		tracked[model] = nil
		for _, conn in existing.Connections do
			conn:Disconnect()
		end
		setAuraVisible(existing, false)
	end
	for _, desc in model:GetDescendants() do
		if desc:GetAttribute("MutationAuraOwned") == true or string.sub(desc.Name, 1, 8) == "Mutation" then
			if desc:IsA("ParticleEmitter") then
				desc.Enabled = false
				desc:Clear()
			end
			if
				desc:IsA("Attachment")
				or desc:IsA("ParticleEmitter")
				or desc:IsA("PointLight")
				or desc:IsA("BillboardGui")
			then
				desc:Destroy()
			end
		end
	end
end

local function startDriver()
	if driverStarted or not RunService:IsClient() then
		return
	end
	driverStarted = true
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < STEP_INTERVAL then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		local now = os.clock()
		for model, entry in tracked do
			if not model.Parent or not entry.Host.Parent then
				MutationAura.Clear(model)
				continue
			end
			local inWorkspace = model:IsDescendantOf(workspace)
			if not inWorkspace then
				setAuraVisible(entry, false)
				continue
			end
			local dist = (entry.Host.Position - camPos).Magnitude
			local show = dist <= CULL_DIST and entry.Host.Transparency < 0.94
			setAuraVisible(entry, show)
			if show then
				applyExtentScaling(entry, computeExtent(model, entry.Host))
				if entry.Profile.RainbowShift and entry.Light then
					entry.Light.Color = Color3.fromHSV((now * 0.25) % 1, 0.78, 1)
				end
			end
		end
	end)
end

local function addGlint(host: BasePart, color: Color3): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "MutationGlint"
	bb.Archivable = false
	bb:SetAttribute("MutationAuraOwned", true)
	bb.Size = UDim2.fromScale(1.4, 1.4)
	bb.MaxDistance = CULL_DIST
	bb.LightInfluence = 0
	bb.Parent = host

	local star = Instance.new("TextLabel")
	star.Name = "GlintStar"
	star.Size = UDim2.fromScale(1, 1)
	star.BackgroundTransparency = 1
	star.Font = Enum.Font.FredokaOne
	star.Text = "✦"
	star.TextColor3 = color
	star.TextScaled = true
	star.Parent = bb

	local stroke = Instance.new("UIStroke")
	stroke.Color = rgb(12, 14, 22)
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = star
	CollectionService:AddTag(star, "SpinningGlint")
	return bb
end

local function addStarRays(host: BasePart, color: Color3): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "MutationStarRays"
	bb.Archivable = false
	bb:SetAttribute("MutationAuraOwned", true)
	bb.Size = UDim2.fromScale(3.6, 3.6)
	bb.MaxDistance = CULL_DIST
	bb.LightInfluence = 0
	bb.Parent = host

	local spinner = Instance.new("Frame")
	spinner.Name = "RaySpinner"
	spinner.AnchorPoint = Vector2.new(0.5, 0.5)
	spinner.Position = UDim2.fromScale(0.5, 0.5)
	spinner.Size = UDim2.fromScale(1, 1)
	spinner.BackgroundTransparency = 1
	spinner.Parent = bb
	CollectionService:AddTag(spinner, "SpinningGlint")

	for k = 0, 7 do
		local ray = Instance.new("Frame")
		ray.Name = `Ray_{k}`
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(if k % 2 == 0 then 1 else 0.72, 0.036)
		ray.Rotation = k * 22.5
		ray.BackgroundColor3 = color
		ray.BorderSizePixel = 0
		ray.Parent = spinner

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.18),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
	end
	return bb
end

function MutationAura.Apply(model: Model, mutation: string)
	MutationAura.Clear(model)
	if mutation == "Normal" or not RunService:IsClient() then
		return
	end
	local profile = PROFILES[mutation]
	if not profile then
		return
	end
	local body = model:FindFirstChild("Body")
	local host: BasePart? = if body and body:IsA("BasePart") then body else model.PrimaryPart
	if not host then
		return
	end

	startDriver()

	local mounts: { Attachment } = {}
	local emitters: { { Emitter: ParticleEmitter, Spec: EmitterSpec } } = {}
	for _, spec in profile.Emitters do
		local att = Instance.new("Attachment")
		att.Name = `MutationMount_{spec.Name}`
		att.Archivable = false
		att:SetAttribute("MutationAuraOwned", true)
		att.Parent = host
		table.insert(mounts, att)

		local em = Instance.new("ParticleEmitter")
		em.Name = `Mutation_{spec.Name}`
		em.Archivable = false
		em:SetAttribute("MutationAuraOwned", true)
		em.Texture = spec.Texture
		em.Color = spec.Color
		em.Rate = math.max(1, math.floor(spec.Rate * BUDGET_MULT + 0.5))
		em.Lifetime = spec.Lifetime
		em.Speed = spec.Speed
		em.SpreadAngle = spec.SpreadAngle
		em.Acceleration = spec.Acceleration
		em.Rotation = NumberRange.new(0, 360)
		em.RotSpeed = spec.RotSpeed
		em.Drag = spec.Drag
		em.LightEmission = spec.LightEmission
		em.LightInfluence = spec.LightInfluence
		em.Transparency = spec.Transparency
		em.LockedToPart = spec.LockedToPart
		em.Parent = att
		table.insert(emitters, { Emitter = em, Spec = spec })
	end

	local light = Instance.new("PointLight")
	light.Name = "MutationLight"
	light.Archivable = false
	light:SetAttribute("MutationAuraOwned", true)
	light.Color = profile.LightColor
	light.Brightness = profile.LightBrightness
	light.Range = profile.LightRange
	light.Shadows = false
	light.Parent = host

	local glint = if profile.GlintColor then addGlint(host, profile.GlintColor) else nil
	local rays = if profile.StarRaysColor then addStarRays(host, profile.StarRaysColor) else nil

	local entry: TrackedAura = {
		Model = model,
		Host = host,
		Mutation = mutation,
		Profile = profile,
		Mounts = mounts,
		Emitters = emitters,
		Light = light,
		Glint = glint,
		Rays = rays,
		LastExtent = 0,
		Visible = true,
		Connections = {},
	}
	applyExtentScaling(entry, computeExtent(model, host))
	setAuraVisible(entry, model:IsDescendantOf(workspace))

	table.insert(
		entry.Connections,
		model.AncestryChanged:Connect(function()
			if not model.Parent then
				MutationAura.Clear(model)
				return
			end
			local inWS = model:IsDescendantOf(workspace)
			setAuraVisible(entry, inWS)
			if inWS then
				applyExtentScaling(entry, computeExtent(model, host))
			end
		end)
	)
	table.insert(
		entry.Connections,
		model.Destroying:Once(function()
			MutationAura.Clear(model)
		end)
	)
	tracked[model] = entry
end

return MutationAura
