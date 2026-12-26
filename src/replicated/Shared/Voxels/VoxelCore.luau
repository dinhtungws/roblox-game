--!strict

-- VoxelCore: low-level shared helpers for every Voxel + Classic Studs model.
--   1. Classic Studs on all 6 faces (+ legacy top-only mode)
--   2. Size Tier scaling (delegated to Config/Sizes.luau: Normal 1.0x .. Massive 3.9x)
--   3. Visual Mutations (Gold, Rainbow, Frost, Luminous): recolor + material + VFX
-- Used by VoxelBuilder (monsters/eggs/billboards) and VoxelWeapons (weapon assemblies).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local Types = require(Shared:WaitForChild("Types"))
local SizesConfig = require(Config:WaitForChild("Sizes"))

export type MutationId = Types.MutationId
export type SizeTierId = Types.SizeTierId

local VoxelCore = {}

-- Built-in engine particle textures (no external asset ids needed)
VoxelCore.SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
VoxelCore.FIRE_TEXTURE = "rbxasset://textures/particles/fire_main.dds"
VoxelCore.SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
VoxelCore.RAINBOW_TAG = "VoxelRainbow"

-- =============================================================================
-- 1. CLASSIC STUDS
-- =============================================================================

-- Uniform Classic Studs on all 6 faces.
function VoxelCore.ApplyStuds6(p: BasePart)
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Studs
	p.FrontSurface = Enum.SurfaceType.Studs
	p.BackSurface = Enum.SurfaceType.Studs
	p.LeftSurface = Enum.SurfaceType.Studs
	p.RightSurface = Enum.SurfaceType.Studs
end

-- Legacy-compatible: allSides = true -> 6-face studs, otherwise top Studs + bottom Inlet only.
function VoxelCore.ApplyStuds(p: BasePart, allSides: boolean?)
	if allSides then
		VoxelCore.ApplyStuds6(p)
		return
	end
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Inlet
	p.FrontSurface = Enum.SurfaceType.Smooth
	p.BackSurface = Enum.SurfaceType.Smooth
	p.LeftSurface = Enum.SurfaceType.Smooth
	p.RightSurface = Enum.SurfaceType.Smooth
end

function VoxelCore.MakeBlock(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	anchored: boolean?,
	canCollide: boolean?,
	studsAllSides: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Plastic
	-- Minute trim casts noisy shadows and multiplies shadow-map work.
	p.CastShadow = p.Material ~= Enum.Material.Neon and size.X * size.Y * size.Z >= 0.12
	VoxelCore.ApplyStuds(p, studsAllSides)
	p.Anchored = if anchored ~= nil then anchored else true
	p.CanCollide = if canCollide ~= nil then canCollide else false
	p.Parent = parent
	return p
end

-- Deterministic rigid weld (explicit C0, works before the model is parented to Workspace).
function VoxelCore.WeldTo(root: BasePart, child: BasePart, relCF: CFrame): Weld
	child.CFrame = root.CFrame * relCF
	local w = Instance.new("Weld")
	w.Name = "VoxelWeld"
	w.Part0 = root
	w.Part1 = child
	w.C0 = relCF
	w.Parent = child
	return w
end

-- =============================================================================
-- 2. SIZE TIERS (delegated to Config/Sizes.luau)
-- =============================================================================

-- Accepts "BIG", "Big", "big"... and returns the canonical SizeTierId.
function VoxelCore.NormalizeSizeTier(tier: string?): SizeTierId
	return SizesConfig.Normalize(tier)
end

function VoxelCore.GetSizeScale(tier: string?): number
	return SizesConfig.GetScale(tier)
end

-- Uniformly scales a non-monster model to the tier (monsters are built natively at tier scale by MonsterFactory).
function VoxelCore.ScaleModelToTier(model: Model, tier: string?): number
	local canon = SizesConfig.Normalize(tier)
	local factor = SizesConfig.GetScale(canon)
	if factor ~= 1.0 then
		model:ScaleTo(model:GetScale() * factor)
	end
	model:SetAttribute("SizeTier", canon)
	model:SetAttribute("SizeScale", factor)
	return factor
end

-- =============================================================================
-- 3. VISUAL MUTATIONS
-- =============================================================================

local SILVER_DARK = Color3.fromRGB(122, 132, 148)
local SILVER_MID = Color3.fromRGB(196, 208, 224)
local SILVER_HI = Color3.fromRGB(242, 248, 255)
local GOLD_DARK = Color3.fromRGB(146, 94, 10)
local GOLD_MID = Color3.fromRGB(232, 172, 24)
local GOLD_HI = Color3.fromRGB(255, 248, 165)
local RUBY_DARK = Color3.fromRGB(132, 14, 38)
local RUBY_MID = Color3.fromRGB(225, 29, 72)
local RUBY_HI = Color3.fromRGB(255, 164, 186)
local FROST_TINT = Color3.fromRGB(196, 236, 255)
local LUMI_TINT = Color3.fromRGB(255, 250, 222)

local function luminance(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

-- Same palette contract as the legacy builder (primary, secondary, accent, material, outline).
function VoxelCore.ResolveMutationStyle(
	p: Color3,
	s: Color3,
	a: Color3,
	mutation: MutationId
): (Color3, Color3, Color3, Enum.Material, Color3?)
	if mutation == "Silver" then
		return Color3.fromRGB(220, 231, 246),
			Color3.fromRGB(164, 180, 204),
			Color3.fromRGB(248, 252, 255),
			Enum.Material.Metal,
			Color3.fromRGB(226, 238, 255)
	elseif mutation == "Gold" then
		return Color3.fromRGB(255, 206, 36),
			Color3.fromRGB(218, 148, 14),
			Color3.fromRGB(255, 246, 158),
			Enum.Material.Metal,
			Color3.fromRGB(255, 232, 108)
	elseif mutation == "Frost" then
		return Color3.fromRGB(118, 224, 255),
			Color3.fromRGB(48, 168, 238),
			Color3.fromRGB(224, 248, 255),
			Enum.Material.Ice,
			Color3.fromRGB(168, 236, 255)
	elseif mutation == "Blizzard" then
		return Color3.fromRGB(224, 249, 255),
			Color3.fromRGB(68, 194, 255),
			Color3.fromRGB(255, 255, 255),
			Enum.Material.Ice,
			Color3.fromRGB(114, 236, 255)
	elseif mutation == "Luminous" then
		return Color3.fromRGB(255, 246, 178),
			Color3.fromRGB(255, 212, 74),
			Color3.fromRGB(255, 255, 238),
			Enum.Material.SmoothPlastic,
			Color3.fromRGB(255, 252, 206)
	elseif mutation == "Rainbow" then
		return Color3.fromRGB(232, 121, 249),
			Color3.fromRGB(56, 189, 248),
			Color3.fromRGB(250, 204, 21),
			Enum.Material.SmoothPlastic,
			Color3.fromRGB(255, 118, 168)
	elseif mutation == "Ruby" then
		return Color3.fromRGB(238, 28, 72),
			Color3.fromRGB(158, 16, 48),
			Color3.fromRGB(255, 194, 210),
			Enum.Material.Glass,
			Color3.fromRGB(255, 112, 146)
	end
	return p, s, a, Enum.Material.Plastic, nil
end

-- Luminance-preserving recolor so voxel patterns (spots, belly, stripes) stay readable.
function VoxelCore.MutateColor(c: Color3, mutation: MutationId, phase: number?): Color3
	if mutation == "Silver" then
		local l = luminance(c)
		if l < 0.5 then
			return SILVER_DARK:Lerp(SILVER_MID, l * 2)
		end
		return SILVER_MID:Lerp(SILVER_HI, (l - 0.5) * 2)
	elseif mutation == "Gold" then
		local l = luminance(c)
		if l < 0.5 then
			return GOLD_DARK:Lerp(GOLD_MID, l * 2)
		end
		return GOLD_MID:Lerp(GOLD_HI, (l - 0.5) * 2)
	elseif mutation == "Ruby" then
		local l = luminance(c)
		if l < 0.5 then
			return RUBY_DARK:Lerp(RUBY_MID, l * 2)
		end
		return RUBY_MID:Lerp(RUBY_HI, (l - 0.5) * 2)
	elseif mutation == "Frost" then
		return Color3.fromRGB(36, 112, 194)
			:Lerp(FROST_TINT, math.clamp(c.R * 0.25 + c.G * 0.65 + c.B * 0.25, 0, 1))
			:Lerp(c, 0.14)
	elseif mutation == "Blizzard" then
		return Color3.fromRGB(62, 168, 244):Lerp(Color3.fromRGB(238, 252, 255), math.clamp(luminance(c) * 1.15, 0, 1))
	elseif mutation == "Luminous" then
		return Color3.fromRGB(255, 212, 86):Lerp(LUMI_TINT, math.clamp(0.45 + luminance(c) * 0.55, 0, 1))
	elseif mutation == "Rainbow" then
		return Color3.fromHSV((phase or 0) % 1, 0.80, 1)
	end
	return c
end

function VoxelCore.GetMutationMaterial(mutation: MutationId, original: Enum.Material): Enum.Material
	if original == Enum.Material.Neon then
		return Enum.Material.Neon
	end
	if mutation == "Gold" or mutation == "Silver" then
		return Enum.Material.Metal
	elseif mutation == "Frost" or mutation == "Blizzard" then
		return Enum.Material.Ice
	elseif mutation == "Ruby" then
		return Enum.Material.Glass
	elseif mutation == "Luminous" or mutation == "Rainbow" then
		return Enum.Material.SmoothPlastic
	end
	return original
end

function VoxelCore.GetMutationReflectance(mutation: MutationId): number
	if mutation == "Silver" then
		return 0.28
	elseif mutation == "Gold" then
		return 0.26
	elseif mutation == "Blizzard" then
		return 0.24
	elseif mutation == "Ruby" then
		return 0.22
	elseif mutation == "Frost" then
		return 0.16
	end
	return 0
end

function VoxelCore.GetMutationHighlight(mutation: MutationId, fallbackTint: boolean?): (Color3, number, Color3)
	if mutation == "Silver" then
		return Color3.fromRGB(224, 236, 255), if fallbackTint then 0.45 else 0.90, Color3.fromRGB(232, 242, 255)
	elseif mutation == "Gold" then
		return Color3.fromRGB(255, 206, 36), if fallbackTint then 0.42 else 0.86, Color3.fromRGB(255, 234, 112)
	elseif mutation == "Frost" then
		return Color3.fromRGB(92, 214, 255), if fallbackTint then 0.42 else 0.86, Color3.fromRGB(178, 240, 255)
	elseif mutation == "Blizzard" then
		return Color3.fromRGB(168, 242, 255), if fallbackTint then 0.36 else 0.78, Color3.fromRGB(108, 238, 255)
	elseif mutation == "Luminous" then
		return Color3.fromRGB(255, 248, 186), if fallbackTint then 0.34 else 0.68, Color3.fromRGB(255, 254, 214)
	elseif mutation == "Rainbow" then
		return Color3.fromRGB(232, 121, 249), if fallbackTint then 0.45 else 0.88, Color3.fromRGB(255, 118, 168)
	elseif mutation == "Ruby" then
		return Color3.fromRGB(244, 34, 78), if fallbackTint then 0.40 else 0.80, Color3.fromRGB(255, 116, 148)
	end
	return Color3.new(1, 1, 1), 1, Color3.fromRGB(12, 12, 18)
end

local function clearMutationVFX(root: BasePart)
	for _, child in root:GetChildren() do
		if string.sub(child.Name, 1, 8) == "Mutation" then
			child:Destroy()
		end
	end
end

local function addGlintStar(root: BasePart, color: Color3, modelScale: number)
	local glintBB = Instance.new("BillboardGui")
	glintBB.Name = "MutationGlint"
	local glintDim = math.clamp(2.2 * math.sqrt(modelScale), 1.8, 5.5)
	glintBB.Size = UDim2.fromScale(glintDim, glintDim)
	glintBB.StudsOffsetWorldSpace = Vector3.new(root.Size.X * 0.45, root.Size.Y * 0.45, 0)
	glintBB.MaxDistance = 85
	glintBB.LightInfluence = 0
	glintBB.Parent = root

	local star = Instance.new("TextLabel")
	star.Name = "GlintStar"
	star.Size = UDim2.fromScale(1, 1)
	star.BackgroundTransparency = 1
	star.Font = Enum.Font.FredokaOne
	star.Text = "✦"
	star.TextColor3 = color
	star.TextScaled = true
	star.Parent = glintBB

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 14, 20)
	stroke.Thickness = 2.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = star
	CollectionService:AddTag(star, "SpinningGlint")
end

-- Luminous "star ray" aura: 8 fading rays in a BillboardGui, spun by the client's SpinningGlint loop.
local function addStarRays(root: BasePart, color: Color3, modelScale: number)
	local bb = Instance.new("BillboardGui")
	bb.Name = "MutationStarRays"
	local dim = math.clamp(6 * math.sqrt(modelScale), 4, 18)
	bb.Size = UDim2.fromScale(dim, dim)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Parent = root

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
		ray.Size = UDim2.fromScale(if k % 2 == 0 then 1 else 0.7, 0.035)
		ray.Rotation = k * 22.5
		ray.BackgroundColor3 = color
		ray.BorderSizePixel = 0
		ray.Parent = spinner

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
	end
end

local function addLight(root: BasePart, color: Color3, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Name = "MutationLight"
	light.Color = color
	light.Brightness = brightness
	light.Range = math.min(range, 60)
	light.Shadows = false
	light.Parent = root
end

local clientMutationAura: any = nil
local clientAuraLookedUp = false

local function getClientMutationAura(): any
	if not RunService:IsClient() then
		return nil
	end
	if clientMutationAura then
		return clientMutationAura
	end
	if clientAuraLookedUp then
		return nil
	end
	local lp = Players.LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local mods = ps and ps:FindFirstChild("Modules")
	local vfx = mods and mods:FindFirstChild("VFX")
	local auraMod = vfx and vfx:FindFirstChild("MutationAura")
	if auraMod and auraMod:IsA("ModuleScript") then
		clientAuraLookedUp = true
		local ok, mod = pcall(require, auraMod)
		if ok then
			clientMutationAura = mod
			return mod
		end
	end
	return nil
end

function VoxelCore.ClearMutationVFX(target: Instance)
	if target:IsA("Model") then
		local aura = getClientMutationAura()
		if aura and typeof(aura.Clear) == "function" then
			aura.Clear(target)
		end
		for _, desc in target:GetDescendants() do
			if desc:IsA("BasePart") then
				clearMutationVFX(desc)
			end
		end
	elseif target:IsA("BasePart") then
		clearMutationVFX(target)
	end
end

function VoxelCore.AttachMutationVFX(root: BasePart, mutation: MutationId, modelScale: number)
	local model = root:FindFirstAncestorOfClass("Model")
	if model then
		local aura = getClientMutationAura()
		if aura and typeof(aura.Apply) == "function" then
			aura.Apply(model, mutation)
			return
		end
	end
	clearMutationVFX(root)
	if mutation == "Normal" then
		return
	end

	local mutCfg = SizesConfig.Mutations[mutation]
	local primaryCol = if mutCfg then mutCfg.Color else Color3.new(1, 1, 1)
	local secondaryCol = if mutCfg and mutCfg.SecondaryColor then mutCfg.SecondaryColor else Color3.new(1, 1, 1)
	local sq = math.sqrt(modelScale)

	-- Sparkle / snow / star particles
	local em = Instance.new("ParticleEmitter")
	em.Name = `MutationSparkles_{mutation}`
	em.Texture = VoxelCore.SPARKLE_TEXTURE
	em.LightEmission = 1
	em.LightInfluence = 0
	em.Rate = if mutation == "Rainbow" or mutation == "Luminous" then 14 else 9
	em.Lifetime = NumberRange.new(0.6, 1.2)
	em.Speed = NumberRange.new(1.5, 4.0)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rotation = NumberRange.new(0, 360)
	em.RotSpeed = NumberRange.new(-120, 120)
	local pSz = math.clamp(0.45 * sq, 0.3, 1.6)
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, pSz),
		NumberSequenceKeypoint.new(1, 0),
	})
	if mutation == "Rainbow" then
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(244, 63, 94)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(250, 204, 21)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(56, 189, 248)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(192, 132, 252)),
		})
	elseif mutation == "Frost" or mutation == "Blizzard" then
		-- Slow falling glowing snow flakes
		em.Color = ColorSequence.new(Color3.fromRGB(230, 248, 255), secondaryCol)
		em.Speed = NumberRange.new(0.4, 1.2)
		em.Acceleration = Vector3.new(0, -1.6, 0)
		em.Lifetime = NumberRange.new(1.2, 2.0)
	else
		em.Color = ColorSequence.new(primaryCol, secondaryCol)
	end
	em.Parent = root

	if mutation == "Silver" then
		addGlintStar(root, Color3.fromRGB(226, 232, 240), modelScale)
		addLight(root, Color3.fromRGB(214, 226, 244), 0.9, 6 * sq)
	elseif mutation == "Gold" then
		addGlintStar(root, primaryCol, modelScale)
		addLight(root, Color3.fromRGB(255, 214, 102), 1.2, 7 * sq)
	elseif mutation == "Rainbow" then
		addGlintStar(root, Color3.fromRGB(254, 240, 138), modelScale)
		addLight(root, Color3.fromRGB(232, 121, 249), 1.2, 7 * sq)
	elseif mutation == "Frost" or mutation == "Blizzard" then
		addGlintStar(root, Color3.fromRGB(210, 245, 255), modelScale)
		addLight(root, Color3.fromRGB(125, 211, 252), 2.2, 9 * sq)
	elseif mutation == "Luminous" then
		addGlintStar(root, Color3.fromRGB(255, 255, 224), modelScale)
		addStarRays(root, Color3.fromRGB(255, 248, 200), modelScale)
		addLight(root, Color3.fromRGB(255, 250, 214), 3.0, 12 * sq)
	elseif mutation == "Ruby" then
		addGlintStar(root, Color3.fromRGB(255, 112, 140), modelScale)
		addStarRays(root, Color3.fromRGB(244, 63, 94), modelScale)
		addLight(root, Color3.fromRGB(244, 63, 94), 3.2, 13 * sq)
	end
end

-- Recolors every part of an already built model (parts with attribute KeepColor = true are skipped,
-- e.g. eye pupils), swaps materials, sets up the Rainbow HSV cycle and optionally attaches VFX.
local function isSecondaryPartName(name: string): boolean
	return name:match("^Arm") ~= nil
		or name:match("^Leg") ~= nil
		or name:match("^Wing") ~= nil
		or name:match("^Tail") ~= nil
		or name:match("^Fin") ~= nil
		or name:match("^Horn") ~= nil
end

function VoxelCore.ApplyVisualMutation(model: Model, mutation: MutationId, modelScale: number?, includeVFX: boolean?)
	model:SetAttribute("Mutation", mutation)
	if mutation == "Normal" then
		VoxelCore.ClearMutationVFX(model)
		return
	end

	local isMono = model:GetAttribute("MutationMono") == true
	local primaryCol, secondaryCol, accentCol =
		VoxelCore.ResolveMutationStyle(Color3.new(1, 1, 1), Color3.new(1, 1, 1), Color3.new(1, 1, 1), mutation)
	local reflectance = VoxelCore.GetMutationReflectance(mutation)

	local boxCF, boxSize = model:GetBoundingBox()
	local axis = boxCF.LookVector
	local len = boxSize.Z
	if boxSize.X > len then
		axis, len = boxCF.RightVector, boxSize.X
	end
	if boxSize.Y > len then
		axis, len = boxCF.UpVector, boxSize.Y
	end
	len = math.max(len, 0.01)

	local partIdx = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KeepColor") ~= true and d.Transparency < 0.99 then
			partIdx += 1
			local phase = 0
			if mutation == "Rainbow" then
				if isMono then
					phase = ((partIdx - 1) * 0.14) % 1
				else
					phase = ((d.Position - boxCF.Position):Dot(axis) / len + 0.5) * 0.72
						+ (d.Position.Y - boxCF.Y) / len * 0.15
				end
				d:SetAttribute("RainbowPhase", phase)
			end
			if isMono then
				if mutation == "Rainbow" then
					d.Color = Color3.fromHSV(phase % 1, 0.82, 1)
				elseif d.Name:match("^Light_") or d.Name:match("^Rotor") then
					d.Color = accentCol
				elseif isSecondaryPartName(d.Name) then
					d.Color = secondaryCol
				else
					d.Color = primaryCol
				end
			else
				d.Color = VoxelCore.MutateColor(d.Color, mutation, phase)
			end
			d.Material = VoxelCore.GetMutationMaterial(mutation, d.Material)
			if reflectance > 0 and d.Material ~= Enum.Material.Neon then
				d.Reflectance = reflectance
			end
		end
	end

	if mutation == "Rainbow" then
		CollectionService:AddTag(model, VoxelCore.RAINBOW_TAG)
	end
	if includeVFX then
		local body = model:FindFirstChild("Body")
		local host: BasePart? = if body and body:IsA("BasePart") then body else model.PrimaryPart
		if host then
			VoxelCore.AttachMutationVFX(host, mutation, modelScale or 1)
		end
	end
end

-- =============================================================================
-- RAINBOW HSV CYCLE (client-side, ~24 Hz, camera distance culled)
-- =============================================================================

type RainbowCache = { Parts: { BasePart }, Phases: { number } }
local rainbowCache: { [Instance]: RainbowCache } = {}

local function buildRainbowCache(model: Instance): RainbowCache
	local cache: RainbowCache = { Parts = {}, Phases = {} }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local ph = d:GetAttribute("RainbowPhase")
			if typeof(ph) == "number" then
				table.insert(cache.Parts, d)
				table.insert(cache.Phases, ph)
			end
		end
	end
	rainbowCache[model] = cache
	return cache
end

function VoxelCore.StepRainbow(model: Instance, t: number)
	local cache = rainbowCache[model] or buildRainbowCache(model)
	local shift = t * 0.25
	for i, part in cache.Parts do
		part.Color = Color3.fromHSV((cache.Phases[i] + shift) % 1, 0.80, 1)
	end
	local outline = model:FindFirstChild("CartoonOutline")
	if outline and outline:IsA("Highlight") then
		local rim = Color3.fromHSV(shift % 1, 0.85, 1)
		outline.OutlineColor = rim
		outline.FillColor = rim
	end
end

local rainbowDriverStarted = false

function VoxelCore.StartRainbowDriver()
	if rainbowDriverStarted or not RunService:IsClient() then
		return
	end
	rainbowDriverStarted = true

	CollectionService:GetInstanceRemovedSignal(VoxelCore.RAINBOW_TAG):Connect(function(inst: Instance)
		rainbowCache[inst] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 1 / 24 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		local t = os.clock()
		for _, inst in CollectionService:GetTagged(VoxelCore.RAINBOW_TAG) do
			if inst:IsA("Model") and inst:IsDescendantOf(workspace) then
				local pivot = inst:GetPivot().Position
				if (pivot - camPos).Magnitude <= 220 then
					VoxelCore.StepRainbow(inst, t)
				end
			end
		end
	end)
end

if RunService:IsClient() and RunService:IsRunning() then
	VoxelCore.StartRainbowDriver()
end

return VoxelCore
