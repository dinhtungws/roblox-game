--!strict

-- MonsterFactory: Single Source of Truth for creating EVERY monster model in the game
-- (plot, hotbar/viewport icons, My Monsters, Sell popup, Index, hunting arena, reveal cutscene).
-- No other code may build or scale monster models.
--
-- Each size tier (Normal, Big, Large, Huge, Gigantic, Massive) is built as a real scaled model
-- variant directly from Config/Sizes.luau (SIZE_SCALE + FOOTPRINT_RADIUS), with:
--   - Parts, joints, and HipHeight built natively at `baseScale * tierScale`
--   - Visual mutations & optional VFX applied uniformly via VoxelCore
--   - Articulated Motor6D rig wired via MonsterRig.SetupRig
--   - Subtle ground-level tier glow ring from Huge up so tier is readable at a glance

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local MonstersConfig = require(Config:WaitForChild("Monsters"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local Types = require(Shared:WaitForChild("Types"))

local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))
local VoxelMonsters = require(script.Parent:WaitForChild("VoxelMonsters"))
local Blueprints = require(script.Parent:WaitForChild("VoxelMonsterBlueprints"))
local MonsterRig = require(script.Parent:WaitForChild("MonsterRig"))

export type SizeTierId = Types.SizeTierId
export type MutationId = Types.MutationId

export type CreateOptions = {
	VisualScale: number?,
	AddOutline: boolean?,
	IncludeMutationVFX: boolean?,
	IncludeTierDetail: boolean?,
}

-- Include event-only species. Ignore colors, block names and declaration order
-- when detecting copies, including separately allocated recolored blueprints.
local function assertDedicatedBlueprints()
	local seen: { [string]: string } = {}
	for id in MonstersConfig.ById do
		local blueprint = assert(Blueprints[id], `Missing voxel blueprint for {id}`)
		local frames: { [string]: CFrame } = {}
		local boxes: { string } = {}
		for _, block in blueprint.Assemblies do
			local cf = if block.Name == "Body" then CFrame.identity else frames[block.Parent] * block.Offset
			frames[block.Name] = cf
			table.insert(boxes, `{cf}/{block.Size}`)
		end
		assert(frames.Body and frames.Head, `Incomplete voxel blueprint for {id}`)
		table.sort(boxes)
		local signature = table.concat(boxes, "|")
		assert(not seen[signature], `Duplicate voxel geometry for {id} and {seen[signature]}`)
		seen[signature] = id
	end
end
assertDedicatedBlueprints()

local MonsterFactory = {}

MonsterFactory.SIZE_SCALE = SizesConfig.SIZE_SCALE
MonsterFactory.FOOTPRINT_RADIUS = SizesConfig.FOOTPRINT_RADIUS

function MonsterFactory.NormalizeSizeTier(tier: any): SizeTierId
	return SizesConfig.Normalize(tier)
end

function MonsterFactory.GetScale(sizeTier: any): number
	return SizesConfig.GetScale(sizeTier)
end

function MonsterFactory.GetFootprintRadius(sizeTier: any): number
	return SizesConfig.GetFootprintRadius(sizeTier)
end

-- Attaches a subtle octagonal ground-level neon glow ring welded to RootPart (from Huge up)
-- so big tiers are immediately readable at a glance without tilting when the body leans/bobs.
local function attachTierGlowRing(model: Model, szCfg: Types.SizeTierConfig, hipHeight: number, extXZ: number)
	local rootPart = model.PrimaryPart
	if not rootPart then
		return
	end

	local order = szCfg.Order
	local ringRadius = math.max(extXZ * 0.52, szCfg.FootprintRadius * 0.58)
	local ringThickness = if order >= 6 then 0.30 elseif order == 5 then 0.24 else 0.18
	local ringHeight = 0.09
	local ringTrans = if order >= 6 then 0.24 elseif order == 5 then 0.32 else 0.42
	local groundOffsetY = -(hipHeight - 0.06)

	local function buildRing(prefix: string, radius: number, thickness: number, color: Color3, transparency: number)
		local segments = 8
		local segLen = 2 * radius * math.tan(math.pi / segments) + thickness * 0.45
		for i = 0, segments - 1 do
			local angle = (i / segments) * math.pi * 2
			local seg = Instance.new("Part")
			seg.Name = `{prefix}_{i + 1}`
			seg.Size = Vector3.new(segLen, ringHeight, thickness)
			seg.Color = color
			seg.Material = Enum.Material.Neon
			seg.Transparency = transparency
			seg.Anchored = false
			seg.Massless = true
			seg.CanCollide = false
			seg.CanQuery = false
			seg.CanTouch = false
			seg.CastShadow = false
			seg:SetAttribute("KeepColor", true)
			seg:SetAttribute("IsTierDetail", true)
			seg:SetAttribute("_BaseTransparency", transparency)
			seg.Parent = model

			local relCF = CFrame.new(math.sin(angle) * radius, groundOffsetY, math.cos(angle) * radius)
				* CFrame.Angles(0, angle, 0)
			VoxelCore.WeldTo(rootPart, seg, relCF)
		end
	end

	buildRing("TierGlowRing", ringRadius, ringThickness, szCfg.Color, ringTrans)

	-- Massive gets a subtle inner accent ring for extra prestige readability
	if order >= 6 then
		buildRing("TierGlowInner", ringRadius * 0.72, ringThickness * 0.65, szCfg.FlashColor, 0.46)
	end
end

-- Single entry point for building any monster model anywhere in the game.
function MonsterFactory.Create(
	speciesId: string,
	sizeTier: SizeTierId?,
	mutation: MutationId?,
	options: CreateOptions?
): Model
	local canonTier = SizesConfig.Normalize(sizeTier)
	local szCfg = SizesConfig.Get(canonTier)
	local tierScale = szCfg.ModelScale
	local mutId = SizesConfig.NormalizeMutation(mutation)

	local cfg = assert(MonstersConfig.Get(VoxelMonsters.CanonicalId(speciesId)), `Unknown monster {speciesId}`)
	local baseScale = cfg.BaseScale
	local finalScale = baseScale * tierScale * (if options then options.VisualScale or 1 else 1)

	local addOutline = if options and options.AddOutline ~= nil then options.AddOutline else true
	local includeMutationVFX = if options and options.IncludeMutationVFX ~= nil
		then options.IncludeMutationVFX
		else false
	local includeTierDetail = if options and options.IncludeTierDetail ~= nil then options.IncludeTierDetail else true

	local model = Instance.new("Model")
	model.Name = `VoxelMonster_{cfg.Id}`

	-- 1. Build raw voxel geometry natively at `finalScale` (baseScale * tierScale)
	local hipHeight = VoxelMonsters.BuildGeometry(model, cfg.Id, finalScale, mutId).HipHeight

	-- 2. Stamp canonical size-tier & scale attributes
	model:SetAttribute("SizeTier", canonTier)
	model:SetAttribute("SizeScale", tierScale)
	model:SetAttribute("BaseScale", baseScale)
	model:SetAttribute("TotalScale", finalScale)
	model:SetAttribute("FootprintRadius", szCfg.FootprintRadius)
	model:SetAttribute("Mutation", mutId)
	model:SetAttribute("HipHeight", hipHeight)

	-- Measure body XZ footprint before attaching ground ring
	local _, bodyExt = model:GetBoundingBox()
	local extXZ = math.max(bodyExt.X, bodyExt.Z)

	-- 3. Apply visual mutation (colors + materials first; VFX mounts cleanly after rig setup)
	VoxelCore.ApplyVisualMutation(model, mutId, finalScale, false)

	-- 4. Optional cartoon black / mutation signature highlight
	if addOutline then
		local fallbackTint = mutId ~= "Normal"
			and model:GetAttribute("BlenderMesh") == true
			and model:GetAttribute("MutationMono") ~= true
		local fillCol, fillTrans, outlineCol = VoxelCore.GetMutationHighlight(mutId, fallbackTint)
		local hl = Instance.new("Highlight")
		hl.Name = "CartoonOutline"
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillTransparency = fillTrans
		hl.FillColor = fillCol
		hl.OutlineColor = outlineCol
		hl.OutlineTransparency = 0
		hl.Adornee = model
		hl.Parent = model
	end

	-- 5. Convert joint welds into pivot-aligned Motor6Ds + RootPart/RootHip
	local mutPri, mutSec, mutAcc =
		VoxelCore.ResolveMutationStyle(cfg.PrimaryColor, cfg.SecondaryColor, cfg.AccentColor, mutId)
	if model:GetAttribute("BlenderMesh") and game:GetService("RunService"):IsClient() then
		local body = model:FindFirstChild("Body") :: BasePart
		local pivot = Instance.new("Part")
		pivot.Name = "Orbit1"
		pivot.Transparency = 1
		pivot.Size = Vector3.one * 0.05
		pivot.Massless = true
		pivot.CanCollide = false
		pivot.CanTouch = false
		pivot.CanQuery = false
		pivot.CastShadow = false
		pivot.Parent = model
		VoxelCore.WeldTo(body, pivot, CFrame.Angles(0, 0, math.pi / 2))
		local radius = math.min(extXZ * 0.49, bodyExt.Y * 0.47)
		for side = -1, 1, 2 do
			local a = Instance.new("Attachment")
			local b = Instance.new("Attachment")
			a.CFrame = CFrame.new(-0.23 * radius, side * radius, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
			b.CFrame = CFrame.new(0.23 * radius, -side * radius, 0) * CFrame.Angles(0, -side * math.pi / 2, 0)
			a.Parent = pivot
			b.Parent = pivot
			local arc = Instance.new("Beam")
			arc.Name = "EnergyArc"
			arc.Attachment0 = a
			arc.Attachment1 = b
			arc.CurveSize0 = radius * 1.31
			arc.CurveSize1 = radius * 1.31
			arc.Width0 = 0.067 * finalScale
			arc.Width1 = 0.006 * finalScale
			arc.Color = ColorSequence.new(
				if mutId ~= "Normal" then mutAcc else cfg.AccentColor,
				if mutId ~= "Normal" then mutPri else cfg.SecondaryColor
			)
			arc.Transparency = NumberSequence.new(0.19, 0.97)
			arc.FaceCamera = true
			arc.LightEmission = 0.92
			arc.Segments = 16
			arc.Parent = pivot
		end
	end
	MonsterRig.SetupRig(model)
	if includeMutationVFX and mutId ~= "Normal" then
		local body = model:FindFirstChild("Body")
		local host: BasePart? = if body and body:IsA("BasePart") then body else model.PrimaryPart
		if host then
			VoxelCore.AttachMutationVFX(host, mutId, finalScale)
		end
	end
	if game:GetService("RunService"):IsClient() then
		local body = model:FindFirstChild("Body") :: BasePart
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "VortexAura"
		aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		aura.Color = ColorSequence.new(
			if mutId ~= "Normal" then mutPri else cfg.AccentColor,
			if mutId ~= "Normal" then mutSec else cfg.SecondaryColor
		)
		aura.LightEmission = 0.88
		aura.Lifetime = NumberRange.new(0.7, 1.4)
		local mechanical = cfg.BiomeId == "robot_city"
		local frost = cfg.BiomeId == "snow_peak" or cfg.BiomeId == "blizzard_event"
		aura.Rate = if mechanical then 4 elseif frost then 9 else 6
		aura.Acceleration = Vector3.new(0, if mechanical then -6 elseif frost then -3 else 1, 0) * finalScale
		aura.Drag = if cfg.BiomeId == "desert_canyon" then 2 else 0.38
		aura.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.24, 0.14),
			NumberSequenceKeypoint.new(1, 1),
		})
		aura.Speed = NumberRange.new(1.4 * finalScale, 2.7 * finalScale)
		aura.SpreadAngle = Vector2.new(38, 38)
		aura.RotSpeed = NumberRange.new(-120, 120)
		aura.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.41 * finalScale),
			NumberSequenceKeypoint.new(1, 0),
		})
		local secret = cfg.Rarity == "Secret"
		local mythic = cfg.Rarity == "Mythic" and (cfg.BiomeId == "robot_city" or cfg.BiomeId == "alien_planet")
		if secret or mythic then
			local ink = if secret then Color3.fromRGB(3, 1, 7) else Color3.fromRGB(245, 5, 20)
			aura.Color =
				ColorSequence.new(ink, if secret then Color3.fromRGB(48, 12, 72) else Color3.fromRGB(255, 65, 25))
			aura.LightEmission = if secret then 0 else 0.46
			aura.Rate = 16
			aura.Acceleration = Vector3.yAxis * 4 * finalScale
			for side = -1, 1, 2 do
				local vent = Instance.new("Attachment")
				vent.Position = Vector3.new(side * extXZ * 0.26, -bodyExt.Y * 0.28, 0)
				vent.Parent = body
				local fog = Instance.new("ParticleEmitter")
				fog.Name = if secret then "VoidMantle" else "ScarletMantle"
				fog.Texture = "rbxasset://textures/particles/smoke_main.dds"
				fog.Color = ColorSequence.new(ink)
				fog.LightInfluence = 0
				fog.LightEmission = if secret then 0 else 0.14
				fog.Lifetime = NumberRange.new(0.65, 1.12)
				fog.Speed = NumberRange.new(bodyExt.Y * 0.55, bodyExt.Y * 0.94)
				fog.SpreadAngle = Vector2.new(24, 18)
				fog.RotSpeed = NumberRange.new(42 * side)
				fog.Size = NumberSequence.new(bodyExt.Y * 0.25, bodyExt.Y * 0.62)
				fog.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.24, 0.36),
					NumberSequenceKeypoint.new(1, 1),
				})
				fog.Rate = 13
				fog.Parent = vent
			end
		end
		aura.Parent = body
		-- Follow the moving exterior of the rig. A short taper traces the orbit in world space.
		for _, name in
			{ "Shard1", "Shard3", "Wing_L", "Wing_R", "Satellite0_L", "Satellite0_R", "Tendril3_L", "Tendril3_R" }
		do
			local anchor = model:FindFirstChild(name)
			if anchor and anchor:IsA("BasePart") then
				local a = Instance.new("Attachment")
				local z = if name:match("^Wing")
					then 0.38 * anchor.Size.X * (if name:sub(-1) == "L" then -1 else 1)
					else 0
				a.Position = Vector3.new(z, 0.065 * finalScale, 0)
				a.Parent = anchor
				local edge = Instance.new("Attachment")
				edge.Position = Vector3.new(z, -0.065 * finalScale, 0)
				edge.Parent = anchor
				local trail = Instance.new("Trail")
				trail.Name = "VortexWake"
				trail.Attachment0 = a
				trail.Attachment1 = edge
				trail.Color = aura.Color
				trail.FaceCamera = true
				trail.Lifetime = if name:match("^Shard") then 0.43 else 0.18
				trail.LightEmission = 0.87
				trail.Transparency = NumberSequence.new(0.24, 1)
				trail.WidthScale = NumberSequence.new(1, 0)
				trail.Parent = anchor
			end
		end
	end

	-- 6. Subtle tier detail (ground glow ring from Huge up), welded to RootPart
	if includeTierDetail and szCfg.HasGlowRing then
		attachTierGlowRing(model, szCfg, hipHeight, extXZ)
	end

	return model
end

return MonsterFactory
