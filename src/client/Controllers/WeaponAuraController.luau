--!strict

-- Equipped geometry and enchantments are local. Only the actual slash uses trails.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Textures = require(Config:WaitForChild("Assets")).VFX
local Weapons = require(Config:WaitForChild("Weapons"))
local WeaponAuras = require(Config:WaitForChild("WeaponAuras"))
local VoxelWeapons = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))
local Maid = require(Shared:WaitForChild("Maid"))

local WeaponAuraController = {
	Name = "WeaponAuraController",
}
local ArmoryFlipbook = require(script.Parent.Parent.Modules.VFX.ArmoryFlipbook)
local AuraFlow = require(script.Parent.Parent.Modules.VFX.AuraFlow)
local flows: { [Model]: (number, Camera) -> () } = {}

local localPlayer = Players.LocalPlayer
local controllerMaid = Maid.new()

local WEAPON_MODEL_NAMES: { [string]: boolean } = {
	EquippedWeaponModel = true,
	EquippedOffhandWeaponModel = true,
}

type LayerRuntime = {
	Emitter: ParticleEmitter,
	IdleRate: number,
	SwingRate: number,
}

type AuraRuntime = {
	Animate: ((number, number) -> ())?,
	Handle: BasePart,
	Character: Model,
	IsOwner: boolean,
	Distant: boolean?,
	Hidden: boolean?,
	FlipEmitter: ParticleEmitter?,
	Trails: { Trail },
	Layers: { LayerRuntime },
	Visuals: { Instance },
	Instances: { Instance },
	CurrentSwing: number,
	TargetSwing: number,
	LastIntensity: number,
	SwingDecayAt: number,
	CleanupConn: RBXScriptConnection?,
}

local activeAuras: { [Model]: AuraRuntime } = {}
local playerMaids: { [Player]: Maid.Maid } = {}
-- Keep swing state while a streamed character's markers are arriving.
local swinging: { [Model]: number } = {}

local function isPlayerAurasHidden(): boolean
	return localPlayer:GetAttribute("HidePlayerAuras") == true
end

local function setTrails(rt: AuraRuntime, enabled: boolean)
	for _, trail in rt.Trails do
		trail.Enabled = enabled
	end
end

local function applyAuraVisibility(rt: AuraRuntime, hidden: boolean)
	local active = not hidden and not rt.Distant
	rt.Hidden = hidden
	setTrails(rt, active and rt.TargetSwing == 1)
	for _, layer in rt.Layers do
		layer.Emitter.Enabled = active
		if hidden then
			layer.Emitter:Clear()
		end
	end
	for _, vis in rt.Visuals do
		if vis:IsA("ParticleEmitter") then
			vis.Enabled = active
			if hidden then
				vis:Clear()
			elseif vis == rt.FlipEmitter then
				vis:Emit(1)
			end
		elseif vis:IsA("Beam") or vis:IsA("Light") then
			vis.Enabled = active
		end
	end
end

local function syncCharacterBiomeTrail(character: Model, hidden: boolean)
	local root = character:FindFirstChild("HumanoidRootPart")
	local trail = root and root:FindFirstChild("BiomeRewardTrail")
	if trail and trail:IsA("Trail") then
		trail.Enabled = not hidden
		if hidden then
			trail:Clear()
		end
	end
end

local function syncAllBiomeTrails(hidden: boolean)
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			syncCharacterBiomeTrail(plr.Character, hidden)
		end
	end
end

local function destroyAura(model: Model)
	local rt = activeAuras[model]
	if not rt then
		return
	end
	activeAuras[model] = nil
	if rt.CleanupConn then
		rt.CleanupConn:Disconnect()
		rt.CleanupConn = nil
	end
	for _, inst in rt.Instances do
		if inst.Parent then
			inst:Destroy()
		end
	end
	table.clear(rt.Instances)
	table.clear(rt.Visuals)
	table.clear(rt.Trails)
	table.clear(rt.Layers)
end

local function resolveWeaponId(model: Model, character: Model): string
	local idAttr = model:GetAttribute("WeaponId")
	if typeof(idAttr) == "string" and idAttr ~= "" then
		return idAttr
	end
	local charAttr = character:GetAttribute("EquippedWeaponId")
	if typeof(charAttr) == "string" and charAttr ~= "" then
		return charAttr
	end
	return "wooden_katana"
end

-- The server only replicates the grip and its named markers. Make the wide
-- coloured stroke and the thin hot edge on the same client that animates them.
local function attachSlashTrail(handle: BasePart, hilt: Attachment, tip: Attachment, weaponId: string): Trail
	local profile = WeaponAuras.GetForWeaponId(weaponId)
	local vfx = Weapons.GetOrDefault(weaponId).Vfx
	local spec = if vfx then vfx.Trail else nil
	local tints = profile.Tints
	local trail = Instance.new("Trail")
	trail.Name = "SlashTrail"
	trail.Enabled = false
	trail.Attachment0 = hilt
	trail.Attachment1 = tip
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, profile.Hot),
		ColorSequenceKeypoint.new(0.22, tints[3]),
		ColorSequenceKeypoint.new(0.48, tints[2]),
		ColorSequenceKeypoint.new(0.8, tints[1]),
		ColorSequenceKeypoint.new(1, profile.Shadow),
	})
	local width = math.clamp(if spec then spec.WidthBase else 1, 0.85, 1.28)
	local airy = spec and spec.Style == "Airy"
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, width),
		NumberSequenceKeypoint.new(0.46, width * (if airy then 0.88 else 0.58)),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.04),
		NumberSequenceKeypoint.new(0.52, if airy then 0.52 else 0.34),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Texture = Textures.TrailRibbon
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Lifetime = if spec then spec.Lifetime else 0.25
	trail.MinLength = if spec then spec.MinLength else 0.05
	trail.LightInfluence = 0
	trail.LightEmission = if profile.Effect == "Void" then 0.48 else 1
	trail.FaceCamera = true
	trail.Parent = handle
	return trail
end

-- Center and radii in palm space, followed by signed cycles per second.
local signatures: { [string]: { Name: string, Center: Vector3, Radii: Vector2, Speed: number } } = {
	["02"] = { Name = "MoonOrbit", Center = Vector3.new(-0.35, 1.1, 0), Radii = Vector2.new(0.19, 0.19), Speed = 1.4 },
	["03"] = { Name = "WindSpiral", Center = Vector3.new(0, 2.5, 0), Radii = Vector2.new(0.19, 1.85), Speed = 1.15 },
	["04"] = { Name = "DuskPulse", Center = Vector3.new(0, 1.05, 0), Radii = Vector2.new(0.58, 0.07), Speed = 0.73 },
	["05"] = { Name = "SolarWheel", Center = Vector3.new(0, 2.97, 0), Radii = Vector2.new(0.77, 0.77), Speed = 0.67 },
	["06"] = { Name = "PearlWake", Center = Vector3.new(-0.12, 1.03, 0), Radii = Vector2.new(0.25, 0.4), Speed = -0.63 },
	["07"] = { Name = "Icefall", Center = Vector3.new(0, 3.6, 0), Radii = Vector2.new(0.21, 1.48), Speed = -0.45 },
	["09"] = { Name = "StormCore", Center = Vector3.new(0, 2.86, 0), Radii = Vector2.new(0.7, 0.12), Speed = 2.2 },
	["10"] = { Name = "RiftSplit", Center = Vector3.new(-0.03, 3.41, 0), Radii = Vector2.new(0.38, 0.95), Speed = -0.8 },
	["11"] = { Name = "DragonEye", Center = Vector3.new(0.04, 0.85, 0), Radii = Vector2.new(0.32, 0.13), Speed = 1.3 },
	["12"] = { Name = "PhoenixWings", Center = Vector3.new(0, 0.82, 0), Radii = Vector2.new(0.62, 0.29), Speed = 0.51 },
	["14"] = { Name = "SeraphHalo", Center = Vector3.new(0, 1.67, 0), Radii = Vector2.new(1.37, 0.33), Speed = 0.38 },
	["15"] = { Name = "BlizzardCrown", Center = Vector3.new(0, 2.2, 0), Radii = Vector2.new(0.52, 1.13), Speed = -1.1 },
}
local function attachAuraToModel(character: Model, model: Model, isOwner: boolean)
	if activeAuras[model] then
		if activeAuras[model].Handle.Parent then
			return
		end
		destroyAura(model)
	end
	local handle = model:FindFirstChild("Handle") or model.PrimaryPart
	if not (handle and handle:IsA("BasePart")) then
		return
	end

	local weaponId = resolveWeaponId(model, character)
	local profile = WeaponAuras.GetForWeaponId(weaponId)

	local hiltAtt = handle:FindFirstChild("HiltAttachment")
	local tipAtt = handle:FindFirstChild("TipAttachment")
	if not (hiltAtt and hiltAtt:IsA("Attachment") and tipAtt and tipAtt:IsA("Attachment")) then
		return
	end

	local created: { Instance } = {}
	local visuals: { Instance } = {}
	local layers: { LayerRuntime } = {}
	local flipEmitter: ParticleEmitter? = nil
	local left = model.Name == "EquippedOffhandWeaponModel" or model:GetAttribute("HandSide") == "Left"
	local mirror = if left then -1 else 1
	local paired = VoxelWeapons.IsDualWield(weaponId)
	local count = if not isOwner then 4 elseif paired then 6 else 7 + math.floor(profile.Tier / 5)
	local density = if not isOwner then 0.46 elseif paired then 1.04 else 1.36 + profile.Tier * 0.016
	local kind = profile.Effect
	local fire = kind == "Flame" or kind == "Phoenix" or kind == "Dragon"
	local ice = kind == "Frost" or kind == "Blizzard" or kind == "Rime"
	local dark = kind == "Void" or kind == "Phoenix"
	local radiant = kind == "Dusk" or kind == "Seraph"
	local spiral = kind == "Gust"
		or kind == "Embers"
		or kind == "Tide"
		or kind == "Seraph"
		or kind == "Blizzard"
		or kind == "Dragon"
	-- White sparks and short contours saturate first. Retain particle density
	-- and tune emitted light independently of plume coverage.
	local steel = kind == "Steel"
	local mistBrightness = if steel then 0.62 elseif radiant then 1.74 elseif ice or kind == "Bolt" then 0.84 else 1.16
	local radius = profile.Radius
	local tints = profile.Tints
	local mirrorAxis = Vector3.new(mirror, 1, 1)
	local details: Model? = nil
	if model:GetAttribute("ClientBlade") then
		details = VoxelWeapons.MountDetails(weaponId, handle, left)
		table.insert(created, details)
	end
	local variant = details and details:GetAttribute("PilotVariant")
	local function point(t: number): Vector3
		if variant == "01B" then
			return Vector3.new(-0.05 + 0.23 * t * t + 0.211 * t ^ 9, 1.03 + 3.588 * t, 0)
		elseif variant == "08A" then
			return Vector3.new(mirror * (0.06 + 0.04 * math.sin(t * math.pi) - 0.507 * t ^ 10), 0.65 + 3.71 * t, 0)
		elseif variant == "13B" then
			local angle = t * 2 * math.pi
			return Vector3.new(1.64 * math.sin(angle), 0.671 + 1.64 * math.cos(angle), 0)
		end
		return VoxelWeapons.AuraPoint(weaponId, t) * mirrorAxis
	end
	-- Local trail markers leave the replicated combat attachments untouched.
	if variant then
		local endPoint = tipAtt:Clone()
		endPoint.Name = "PilotTrailTip"
		endPoint.Position = if variant == "13B" then Vector3.new(0, 2.725, 0) else point(1)
		endPoint.Parent = handle
		table.insert(created, endPoint)
		tipAtt = endPoint
	end
	local slash = attachSlashTrail(handle, hiltAtt, tipAtt, weaponId)
	local trails = { slash }
	table.insert(created, slash)

	local function anchor(name: string, pos: Vector3): Attachment
		local knot = Instance.new("Attachment")
		knot.Name = name
		knot.Position = pos
		knot.Parent = handle
		table.insert(created, knot)
		return knot
	end

	local function particles(host: Attachment, name: string, color: Color3, rate: number, size: number): ParticleEmitter
		local p = Instance.new("ParticleEmitter")
		p.Name = name
		local sparks = name == "Motes"
		local flame = name == "Flame"
		local smoke = name == "Shadow"
		p.Texture = if sparks then Textures.Sparkle elseif flame then Textures.Fire else Textures.Smoke
		p.LockedToPart = true
		p.LightInfluence = 0
		p.LightEmission = if smoke then 0.08 elseif sparks then 1 elseif steel then 0.51 else 0.64
		p.Brightness = if sparks
			then (if steel then 2.25 else 3.1)
			elseif smoke then 0.75
			elseif flame then 1.24
			else mistBrightness
		p.ZOffset = if sparks then 0.31 else -0.28
		p.Color = if smoke
			then ColorSequence.new(profile.Shadow, color)
			elseif sparks then ColorSequence.new(profile.Hot, color)
			else ColorSequence.new(color, profile.Shadow)
		p.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.23),
			NumberSequenceKeypoint.new(0.24, size),
			NumberSequenceKeypoint.new(1, if sparks then 0 else size * 0.67),
		})
		p.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.98),
			NumberSequenceKeypoint.new(
				0.2,
				if sparks then 0.02 elseif flame then 0.08 elseif smoke then 0.23 else 0.34
			),
			NumberSequenceKeypoint.new(1, 1),
		})
		p.Lifetime = if sparks then NumberRange.new(0.44, 0.92) else NumberRange.new(0.36, 0.65)
		p.Speed = if sparks
			then NumberRange.new(0.76, 2.35)
			elseif flame then NumberRange.new(1.1, 2.2)
			else NumberRange.new(0.12, 0.62)
		p.SpreadAngle = if flame then Vector2.new(26, 22) else Vector2.new(60, 44)
		p.EmissionDirection = Enum.NormalId.Top
		p.Rotation = NumberRange.new(-180, 180)
		p.RotSpeed = NumberRange.new(-120, 120)
		p.Drag = if ice then 0.27 else 1.3
		p.Rate = math.max(1, math.floor(rate * density + 0.5))
		p.Parent = host
		table.insert(layers, { Emitter = p, IdleRate = p.Rate, SwingRate = p.Rate * 1.55 })
		return p
	end

	-- Place opposing plumes normal to the actual edge. The same sampling follows
	-- the guard wings, a curved fang and the full perimeter of a ring.
	local flip = if isOwner and typeof(variant) == "string" then ArmoryFlipbook.attach(handle, variant, mirror) else nil
	for i = 1, if flip then 0 else count do
		local t = (i - 0.5) / count
		local side = if i % 2 == 0 then mirror else -mirror
		local idx = if t < 0.5 then 1 else 2
		local tint = tints[idx]:Lerp(tints[idx + 1], 2 * t - idx + 1)
		local tangent = point(t + 0.025) - point(t - 0.025)
		local normal = if tangent.Magnitude > 0.001 then tangent.Unit:Cross(Vector3.zAxis) else Vector3.xAxis
		local orbit = profile.Orbit
		local outward = if (kind == "Astral" or kind == "Dusk") and orbit
			then (point(t) - Vector3.new(orbit.X, orbit.Y, 0)).Unit
			else normal * side
		local knot = anchor("AuraKnot", point(t) + outward * radius * 0.24)
		local lift = if fire then 1.45 elseif kind == "Gust" then 2.2 else 0.36
		knot.Orientation = Vector3.new(0, 0, math.deg(math.atan2(-outward.X, outward.Y + lift)))
		local core = particles(
			knot,
			if fire then "Flame" else "Mist",
			tint,
			if fire then 12 elseif radiant then 12 elseif dark then 9 else 6,
			0.24 + radius * (if fire or radiant then 2.16 else 1.46)
		)
		if isOwner then
			core:Emit(3)
		end
		-- A longer-lived plume behind the bevel. Stagger the billows on both sides
		-- so even small blades have continuous coverage without hiding the runes.
		if i % 2 == 0 and isOwner and (fire or dark or ice or spiral) then
			local fog = particles(knot, "Smoke", tint, 5, 0.52 + radius * 1.75)
			fog.Color = ColorSequence.new(tint:Lerp(profile.Hot, 0.13), profile.Shadow)
			fog.LightEmission = if dark then 0.22 else 0.32
			fog.Brightness = if steel then 0.54 else 0.74
			fog.ZOffset = -0.56
			fog.Lifetime = NumberRange.new(0.62, 1.04)
			fog.Speed = NumberRange.new(0.32, 1.04)
			fog.Acceleration = Vector3.new(0, if ice then 0.32 else 1.18, 0)
			fog.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.18, 0.48),
				NumberSequenceKeypoint.new(0.54, 0.67),
				NumberSequenceKeypoint.new(1, 1),
			})
		else
			-- Stable coloured light behind the silhouette even when post effects
			-- are disabled. Leave the bright metal and inlay visible in front.
			local glow = particles(knot, "Halo", tint, 7, 0.85 + radius * 2.1)
			glow.Texture = Textures.SoftGlow
			glow.Color = ColorSequence.new(tint)
			glow.LightEmission = 1
			glow.Brightness = if steel then 0.7 else 1.23
			glow.ZOffset = -0.42
			glow.Speed = NumberRange.new(0.06, 0.26)
			glow.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			})
			glow:Emit(2)
		end
		if dark and isOwner and i % 3 == 1 then
			particles(knot, "Shadow", tint, 7, radius * 1.90)
		end
		if i % 2 == 1 or i == count then
			local motes = particles(knot, "Motes", tint, if ice then 6 else 5, if ice then 0.32 else 0.26)
			if kind == "Seraph" then
				motes.Color = ColorSequence.new(profile.Hot, Color3.fromHex("FFBF09"))
				motes.Acceleration = Vector3.new(0, 1.7, 0)
				motes.Speed = NumberRange.new(0.21, 1.04)
			elseif kind == "Blizzard" then
				motes.Acceleration = Vector3.new(0, -2.8, 0)
			elseif kind == "Gust" then
				motes.Speed = NumberRange.new(1.3, 2.8)
			elseif kind == "Tide" then
				motes.Acceleration = Vector3.new(0, 2.8, 0)
				motes.Texture = Textures.ShockwaveRing
				motes.Size = NumberSequence.new(0.19, 0)
			elseif kind == "Embers" or kind == "Bolt" or fire then
				motes.Texture = Textures.SparkStreak
				motes.Orientation = Enum.ParticleOrientation.VelocityParallel
				motes.Rotation = NumberRange.new(0)
				motes.RotSpeed = NumberRange.new(0)
				motes.Speed = NumberRange.new(1.4, 3.1)
				motes.Acceleration = Vector3.new(0, 2.9, 0)
			end
			if isOwner then
				motes:Emit(if paired then 2 else 4)
			end
		end
	end

	-- Only the owner needs the travelling star, secondary filament and dynamic light.
	local animate: ((number, number) -> ())? = nil
	if flip then
		table.insert(created, flip)
		local emitter = flip:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			flipEmitter = emitter
			table.insert(visuals, emitter)
		end
		local renew = os.clock() + 15.95
		animate = function(now, _s)
			if emitter and not isPlayerAurasHidden() and now >= renew then
				emitter:Clear()
				emitter:Emit(1)
				renew = now + 15.95
			end
		end
	elseif isOwner then
		-- A smaller, faster layer breaks up the outline without obscuring the metal.
		local socket = anchor("Socket", hiltAtt.Position)
		local sparks = particles(socket, "Motes", tints[1], 12, 0.21)
		sparks.SpreadAngle = Vector2.new(175, 175)
		sparks.Speed = NumberRange.new(0.6, 2.2)
		sparks:Emit(9)
		local glimmer = particles(socket, "Mist", tints[1], 8, radius * 1.8)
		glimmer.Speed = NumberRange.new(0.06, 0.23)
		glimmer.ZOffset = -0.21
		if fire or dark or ice or radiant then
			for _, t in { 0.26, 0.68, 0.93 } do
				local flare = anchor("Flicker", point(t))
				local corona = particles(flare, if ice or radiant then "Motes" else "Flame", tints[2], 8, radius * 1.16)
				corona.ZOffset = 0.16
				corona.LightEmission = 1
				corona.Speed = NumberRange.new(0.24, 1.3)
				corona.SpreadAngle = Vector2.new(58, 54)
				corona.Brightness = if fire then 1.86 elseif radiant then 2.5 else 1.06
			end
		end
		local lamp = Instance.new("PointLight")
		lamp.Name = "Heartlight"
		lamp.Color = tints[2]
		lamp.Range = 4 + radius * 4
		lamp.Shadows = false
		lamp.Parent = anchor("LightSource", point(0.35))
		table.insert(visuals, lamp)

		local thread = Instance.new("Trail")
		thread.Name = "EdgeFilament"
		thread.Attachment0 = anchor("EdgeStart", tipAtt.Position:Lerp(hiltAtt.Position, 0.062))
		thread.Attachment1 = tipAtt
		thread.LightEmission = 1
		thread.FaceCamera = true
		thread.Color = ColorSequence.new(profile.Hot, tints[2])
		thread.Transparency = NumberSequence.new(0.03, 1)
		thread.WidthScale = NumberSequence.new(1, 0)
		thread.Lifetime = 0.16 + radius * 0.18
		thread.MinLength = 0.025
		thread.Enabled = false
		thread.Parent = handle
		table.insert(created, thread)
		table.insert(trails, thread)

		local function ray(a: Attachment, b: Attachment, color: Color3, width: number): Beam
			local beam = Instance.new("Beam")
			beam.Name = "Radiance"
			beam.Attachment0 = a
			beam.Attachment1 = b
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Brightness = 2.3
			beam.Color = ColorSequence.new(profile.Hot, color)
			beam.Transparency = NumberSequence.new(0.04, 0.85)
			beam.Width0 = width
			beam.Width1 = 0
			beam.Segments = 1
			beam.Parent = a
			table.insert(visuals, beam)
			return beam
		end
		local star = anchor("TravellingStar", point(0))
		local glitter = particles(star, "Motes", tints[3], 14, 0.34)
		glitter.Lifetime = NumberRange.new(0.18, 0.36)
		glitter.Speed = NumberRange.new(0.32, 1.3)
		glitter.ZOffset = 0.28
		local arms: { Attachment } = {}
		for _ = 1, 4 do
			local endpoint = anchor("Ray", point(0))
			table.insert(arms, endpoint)
			ray(star, endpoint, tints[2], 0.067)
		end
		local ribbons: { Beam } = {}
		local bolts: { Attachment } = {}
		local arcs: { Attachment } = {}
		local orbit = profile.Orbit
		if spiral then
			for j = 1, 2 do
				local a = anchor("WispRoot", point(0.1))
				local b = anchor("WispTip", point(0.9))
				local wisp = ray(a, b, tints[if j == 1 then 1 else 3], 0.073)
				wisp.Color = ColorSequence.new(tints[j], tints[j + 1])
				wisp.Segments = 16
				wisp.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.42, 0.12),
					NumberSequenceKeypoint.new(1, 1),
				})
				table.insert(ribbons, wisp)
			end
		elseif orbit then
			-- Twin comet tails. The control length is the cubic approximation
			-- of a 135-degree arc and each attachment X axis follows its tangent.
			for j = 1, 2 do
				local a = anchor("Comet", point(0))
				local b = anchor("Tail", point(0))
				table.insert(arcs, a)
				table.insert(arcs, b)
				local halo = ray(a, b, tints[j], 0.085)
				halo.Color = ColorSequence.new(tints[j + 1], tints[j])
				halo.Segments = 20
				halo.CurveSize0 = orbit.Z * 4 / 3 * math.tan(math.pi * 3 / 16)
				halo.CurveSize1 = halo.CurveSize0
				local spark = particles(a, "Motes", tints[j + 1], 11, 0.27)
				spark.Speed = NumberRange.new(0.08, 0.44)
				spark.Lifetime = NumberRange.new(0.22, 0.42)
			end
		elseif kind == "Bolt" or kind == "Steel" or kind == "Rime" or kind == "Frost" then
			for j = 1, if kind == "Bolt" then 11 else 7 do
				local node = anchor("BoltNode", point(0))
				if j > 1 then
					local bolt = ray(
						bolts[j - 1],
						node,
						tints[if j % 3 == 1 then 1 else 2],
						if kind == "Bolt" then 0.066 else 0.037
					)
					bolt.Width1 = 0.026
					bolt.Transparency = NumberSequence.new(0.06, 0.33)
				end
				table.insert(bolts, node)
			end
		end
		-- Two glints chase one another along the bevel. Use the same attachment
		-- pool at rest and under load, with no new instances per frame.
		local beads = {}
		for j = 1, 2 do
			local bead = anchor("EdgeGem", point(0))
			local glint = particles(bead, "Motes", tints[j + 1], 9, radius * 0.72)
			glint.Speed = NumberRange.new(0, 0.12)
			glint.Lifetime = NumberRange.new(0.16, 0.25)
			glint.ZOffset = 0.23
			local tail = anchor("EdgeEcho", point(0))
			local streak = ray(bead, tail, tints[j], 0.055)
			streak.Brightness = 1.65
			table.insert(beads, { Head = bead, Tail = tail, Line = streak })
		end
		if kind == "Phoenix" then
			for _, p in { Vector3.new(-0.83, -0.54, 0), Vector3.new(-1.67, 0.50, 0), Vector3.new(-1.79, 1.62, 0) } do
				local link = anchor("ChainCinder", p)
				particles(link, "Flame", tints[2], 7, 0.68)
				particles(link, "Shadow", tints[1], 4, 0.86)
			end
		end
		local phase = if left then 0.5 else 0
		if weaponId == "wooden_katana" or weaponId == "twin_fang_blades" or weaponId == "astral_chakram" then
			local dawn = weaponId == "wooden_katana"
			local pos = if dawn
				then Vector3.new(-0.04, 0.94, 0)
				elseif paired then Vector3.new(-0.245 * mirror, 1.36, 0)
				else Vector3.new(0, 0.671, 0)
			local socketName = if dawn then "SolarCrown" elseif paired then "WolfEyes" else "Polaris"
			local flare = particles(
				anchor(socketName, pos),
				"Motes",
				if dawn
					then Color3.fromHex("FFBC48")
					elseif paired then Color3.fromHex("84F9FF")
					else Color3.fromHex("E8CDFF"),
				5,
				if paired then 0.16 else 0.24
			)
			flare.Lifetime = NumberRange.new(0.14, 0.28)
			flare.Speed = NumberRange.new(0.1, 0.48)
			flare.ZOffset = 0.36
		end
		local sig = variant and signatures[variant]
		local runner: Attachment? = nil
		if sig then
			runner = anchor(sig.Name, sig.Center)
			local motes = particles(runner, "Motes", tints[3], 10, 0.19)
			motes.Lifetime = NumberRange.new(0.12, 0.24)
			motes.Speed = NumberRange.new(0.1, 0.34)
			motes.ZOffset = 0.39
		end
		local lastFlash = -1
		animate = function(now: number, s: number)
			if runner and sig then
				local q = now * sig.Speed * math.pi * 2
				runner.Position = sig.Center
					+ Vector3.new(sig.Radii.X * math.cos(q), sig.Radii.Y * math.sin(q), 0.13 * math.cos(2 * q))
						* (1 + s * 0.2)
			end
			local cycle = now * profile.Speed + phase
			local t = cycle % 1
			local angle = cycle * 2 * math.pi
			local pulse = 0.5 + 0.5 * math.sin(angle)
			lamp.Brightness = (0.8 + pulse * 0.62 + s * 2.15) * radius * density
			local center = point(if kind == "Void" then 1 - t else t)
				+ Vector3.new(0.13 * math.sin(angle), 0, 0.19 * math.cos(angle))
			star.Position = center
			for j, bead in beads do
				local u = (cycle * (if fire then 1.65 else 0.82) + j * 0.5) % 1
				local fade = math.sin(math.pi * u)
				local spin = angle * 1.5 + j * math.pi
				local offset = Vector3.new(math.sin(spin), 0, math.cos(spin)) * radius * (0.46 + 0.31 * s)
				bead.Head.Position = point(u) + offset
				bead.Tail.Position = point(math.max(0, u - 0.075)) + offset * 0.65
				bead.Line.Width0 = (0.048 + 0.05 * s) * fade
			end
			local scale = radius * (0.74 + s * 0.85) * math.sin(math.pi * t)
			for j, endpoint in arms do
				local a = angle * 0.5 + j * math.pi * 0.5
				endpoint.Position = center
					+ Vector3.new(math.cos(a), math.sin(a), 0) * scale * (if j % 2 == 1 then 1 else 0.62)
			end
			if orbit then
				local tilt = if kind == "Astral" then 0.32 elseif kind == "Dusk" then 1.12 else 0.6
				local basis = CFrame.new(orbit.X, orbit.Y, 0)
					* CFrame.Angles(tilt * math.sin(angle * 0.5), 0.25 * math.cos(angle), angle)
				for j, node in arcs do
					local a = (if j > 2 then math.pi else 0) + (if j % 2 == 0 then 0.75 * math.pi else 0)
					node.CFrame = basis * CFrame.Angles(0, 0, a) * CFrame.new(0, -orbit.Z, 0)
				end
			end
			for j, wisp in ribbons do
				local a = angle * mirror + j * math.pi
				local offset = (
					if kind == "Tide"
						then Vector3.new(0, math.cos(a), math.sin(a))
						else Vector3.new(math.cos(a), 0, math.sin(a))
				)
					* radius
					* (0.9 + s * 0.4)
				local u = 0.08 + 0.14 * (0.5 + 0.5 * math.sin(a))
				local root = wisp.Attachment0 :: Attachment
				local tip = wisp.Attachment1 :: Attachment
				root.CFrame = CFrame.new(point(u) + offset) * CFrame.Angles(0, -a, 0)
				tip.CFrame = CFrame.new(point(0.98 - u) - offset) * CFrame.Angles(0, -a, 0)
				wisp.CurveSize0 = radius * (1.28 + s * 0.76)
				wisp.CurveSize1 = wisp.CurveSize0
			end
			local flash = math.floor(now * (if kind == "Bolt" then 13 else 6))
			if #bolts > 0 and lastFlash ~= flash then
				lastFlash = flash
				local side = if flash % 2 == 0 then -1 else 1
				for j, node in bolts do
					local u = (j - 1) / (#bolts - 1)
					local x = radius
						* side
						* math.sin(u * math.pi)
						* ((if j % 2 == 0 then 1.46 else 0.58) + 0.26 * math.noise(flash * 0.21, j))
					node.Position = point(0.04 + 0.92 * u)
						+ Vector3.new(x, x * math.noise(flash * 0.47, j * 0.38), 0.19)
				end
			end
		end
		animate(os.clock(), 0)
	end
	-- The carrier stays fixed to the palm. Integrate angular velocity to avoid
	-- phase jumps on attack, hit-stop and recovery.
	if variant == "13B" and details then
		local rotors = {}
		local rates: { [string]: number } = { Orbit = 1, Polaris = -1.45, StarTracks = -0.6 }
		local axle = CFrame.new(0, 0.671, 0)
		for _, part in details:GetChildren() do
			local weld = part:FindFirstChild("VoxelWeld")
			if weld and weld:IsA("Weld") and rates[part.Name] then
				table.insert(rotors, { Joint = weld, Offset = axle:ToObjectSpace(weld.C0), Rate = rates[part.Name] })
			end
		end
		local aura = animate
		local previous = os.clock()
		local angle = 0
		animate = function(now, s)
			if aura then
				aura(now, s)
			end
			angle += math.clamp(now - previous, 0, 0.08) * (0.58 + 9 * s)
			previous = now
			for _, rotor in rotors do
				rotor.Joint.C0 = axle * CFrame.Angles(0, 0, angle * rotor.Rate) * rotor.Offset
			end
		end
	end
	local untilTime = swinging[character]
	local swingingNow = untilTime ~= nil and untilTime > os.clock()
	local rt: AuraRuntime = {
		Animate = animate,
		Handle = handle,
		Character = character,
		IsOwner = isOwner,
		FlipEmitter = flipEmitter,
		Trails = trails,
		Layers = layers,
		Visuals = visuals,
		Instances = created,
		CurrentSwing = 0,
		TargetSwing = if swingingNow then 1 else 0,
		LastIntensity = 0,
		SwingDecayAt = if swingingNow then untilTime else 0,
	}
	applyAuraVisibility(rt, isPlayerAurasHidden())
	rt.CleanupConn = model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			destroyAura(model)
		end
	end)

	activeAuras[model] = rt
end

local function watchCharacter(player: Player, character: Model, pMaid: Maid.Maid)
	local isOwner = player == localPlayer
	local charMaid = Maid.new()
	pMaid:Set("Character", charMaid)
	flows[character] = AuraFlow.bind(character, isOwner, charMaid)
	charMaid:GiveTask(function()
		flows[character] = nil
	end)

	local function tryAttach(child: Instance)
		if WEAPON_MODEL_NAMES[child.Name] and child:IsA("Model") then
			-- Defer one tick so PrimaryPart & Handle attachments are replicated cleanly
			task.defer(function()
				if player.Character == character and child.Parent == character then
					attachAuraToModel(character, child, isOwner)
				end
			end)
		end
	end

	for _, child in character:GetChildren() do
		tryAttach(child)
	end
	syncCharacterBiomeTrail(character, isPlayerAurasHidden())

	charMaid:Connect(character.ChildAdded, tryAttach)
	-- Streaming can deliver the grip after its model. Retry when its markers arrive.
	charMaid:Connect(character.DescendantAdded, function(item: Instance)
		if item.Name == "BiomeRewardTrail" and item:IsA("Trail") then
			if isPlayerAurasHidden() then
				item.Enabled = false
				item:Clear()
			end
			return
		end
		if item.Name == "Handle" and item.Parent and item.Parent.Parent == character then
			tryAttach(item.Parent)
			return
		end
		if item.Name ~= "TipAttachment" and item.Name ~= "HiltAttachment" then
			return
		end
		local grip = item.Parent
		local blade = grip and grip.Parent
		if blade and blade.Parent == character then
			tryAttach(blade)
		end
	end)
	charMaid:Connect(character.ChildRemoved, function(child: Instance)
		if WEAPON_MODEL_NAMES[child.Name] and child:IsA("Model") then
			destroyAura(child)
		end
	end)
	charMaid:GiveTask(function()
		swinging[character] = nil
		for _, child in character:GetChildren() do
			if WEAPON_MODEL_NAMES[child.Name] and child:IsA("Model") then
				destroyAura(child)
			end
		end
	end)
end

local function watchPlayer(player: Player)
	if playerMaids[player] then
		return
	end
	local pMaid = Maid.new()
	playerMaids[player] = pMaid

	if player.Character then
		watchCharacter(player, player.Character, pMaid)
	end
	pMaid:Connect(player.CharacterAdded, function(char: Model)
		watchCharacter(player, char, pMaid)
	end)
	pMaid:Connect(player.CharacterRemoving, function(char: Model)
		if flows[char] then
			pMaid:Set("Character", nil)
		end
		swinging[char] = nil
		for _, child in char:GetChildren() do
			if WEAPON_MODEL_NAMES[child.Name] and child:IsA("Model") then
				destroyAura(child)
			end
		end
	end)
end

-- Smoothly scales aura intensity on all equipped blades (primary + offhand) for a character.
-- Pass autoDecaySec > 0 for fire-and-forget swing pulses (e.g. remote player swings).
function WeaponAuraController:SetSwinging(character: Model?, isSwinging: boolean, autoDecaySec: number?)
	if not character then
		return
	end
	local now = os.clock()
	local endsAt = if autoDecaySec and autoDecaySec > 0 then now + autoDecaySec else math.huge
	swinging[character] = if isSwinging then endsAt else nil
	for _, rt in pairs(activeAuras) do
		if rt.Character == character then
			if isSwinging and rt.TargetSwing == 0 and rt.IsOwner and not rt.Hidden then
				for _, layer in rt.Layers do
					if layer.Emitter.Name == "Motes" then
						layer.Emitter:Emit(3)
					end
				end
			end
			rt.TargetSwing = if isSwinging then 1 else 0
			rt.SwingDecayAt = if isSwinging then endsAt else 0
			setTrails(rt, isSwinging and not rt.Distant and not rt.Hidden)
		end
	end
end

-- Forces an immediate aura refresh for any equipped weapons on the given character.
function WeaponAuraController:RefreshCharacter(character: Model?)
	if not character then
		return
	end
	local plr = Players:GetPlayerFromCharacter(character)
	local isOwner = plr == localPlayer
	for _, name in { "EquippedWeaponModel", "EquippedOffhandWeaponModel" } do
		local model = character:FindFirstChild(name)
		if model and model:IsA("Model") then
			attachAuraToModel(character, model, isOwner)
		end
	end
end

function WeaponAuraController:Init()
	for _, plr in Players:GetPlayers() do
		watchPlayer(plr)
	end
	controllerMaid:Connect(Players.PlayerAdded, watchPlayer)
	controllerMaid:Connect(Players.PlayerRemoving, function(plr: Player)
		local pMaid = playerMaids[plr]
		if pMaid then
			playerMaids[plr] = nil
			pMaid:DoCleaning()
		end
	end)
	controllerMaid:Connect(localPlayer:GetAttributeChangedSignal("HidePlayerAuras"), function()
		local hidden = isPlayerAurasHidden()
		for _, rt in pairs(activeAuras) do
			applyAuraVisibility(rt, hidden)
		end
		syncAllBiomeTrails(hidden)
	end)
end

function WeaponAuraController:Start()
	local elapsed = 0
	controllerMaid:Connect(RunService.Heartbeat, function(step: number)
		local camera = workspace.CurrentCamera
		if camera then
			for _, update in flows do
				update(step, camera)
			end
		end
		elapsed += step
		if elapsed < 1 / 40 then
			return
		end
		local dt = elapsed
		elapsed = 0
		local now = os.clock()
		local hidden = isPlayerAurasHidden()
		for model, rt in pairs(activeAuras) do
			if not model.Parent or not rt.Handle.Parent then
				destroyAura(model)
				continue
			end

			if rt.SwingDecayAt > 0 and now >= rt.SwingDecayAt then
				rt.TargetSwing = 0
				rt.SwingDecayAt = 0
				setTrails(rt, false)
			end

			local cam = workspace.CurrentCamera
			local distant = not rt.IsOwner
				and cam ~= nil
				and (rt.Handle.Position - cam.CFrame.Position).Magnitude > WeaponAuras.RemoteAuraDistance
			if rt.Distant ~= distant or rt.Hidden ~= hidden then
				rt.Distant = distant
				applyAuraVisibility(rt, hidden)
			end
			if distant or hidden then
				continue
			end
			local lerpRate = if rt.TargetSwing > rt.CurrentSwing
				then WeaponAuras.ChargeResponse
				else WeaponAuras.ReleaseResponse
			rt.CurrentSwing += (rt.TargetSwing - rt.CurrentSwing) * (1 - math.exp(-dt * lerpRate))
			local s = rt.CurrentSwing * rt.CurrentSwing * (3 - 2 * rt.CurrentSwing)
			if rt.Animate then
				rt.Animate(now, s)
			end
			-- Idle enchantments animate without touching every emitter each tick.
			local intensity = math.round(s * 16)
			if rt.LastIntensity == intensity then
				continue
			end
			rt.LastIntensity = intensity
			for _, layer in rt.Layers do
				local targetRate = layer.IdleRate + (layer.SwingRate - layer.IdleRate) * intensity / 16
				local rate = math.floor(targetRate + 0.5)
				if layer.Emitter.Rate ~= rate then
					layer.Emitter.Rate = rate
				end
			end
		end
	end)
end

return WeaponAuraController
