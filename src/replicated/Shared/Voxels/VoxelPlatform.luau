--!strict

-- VoxelPlatform: Builds the summoned jagged voxel land chunk (checkerboard grass top,
-- layered dirt & bedrock underside, hanging roots, mini voxel pine/rocks, cloud/wind emitters)
-- matching Reference Images 9 & 10 for the Phase 4 Hunting Zone Cutscene!

local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))

local VoxelPlatform = {}

local GRASS_A = Color3.fromRGB(112, 220, 78)
local GRASS_B = Color3.fromRGB(92, 196, 62)
local DIRT_A = Color3.fromRGB(134, 88, 52)
local DIRT_B = Color3.fromRGB(110, 70, 40)
local STONE_A = Color3.fromRGB(122, 130, 144)
local STONE_B = Color3.fromRGB(92, 100, 114)
local ROOT_COLOR = Color3.fromRGB(82, 52, 30)
local LEAF_A = Color3.fromRGB(58, 168, 66)
local LEAF_B = Color3.fromRGB(44, 138, 54)

local function addBlock(
	model: Model,
	root: BasePart,
	name: string,
	size: Vector3,
	relCF: CFrame,
	color: Color3,
	mat: Enum.Material?
): Part
	local p = VoxelCore.MakeBlock(model, name, size, color, mat or Enum.Material.Plastic, true, false, true)
	p.CanQuery = false
	p.CanTouch = false
	VoxelCore.WeldTo(root, p, relCF)
	return p
end

function VoxelPlatform.CreateLandChunk(): Model
	local model = Instance.new("Model")
	model.Name = "SummonedLandPlatform"

	-- Invisible anchor pivot located at the top center surface where the hero stands
	local root = Instance.new("Part")
	root.Name = "PlatformPivot"
	root.Size = Vector3.new(2, 1, 2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root

	-- Flush CanCollide standing deck at yTop = 0 so the hero's Humanoid stands on a real solid surface
	-- with zero air-fall detection or seam snagging across the voxel grass blocks.
	local standingDeck = Instance.new("Part")
	standingDeck.Name = "StandingDeck"
	standingDeck.Size = Vector3.new(11.6, 1.2, 11.6)
	standingDeck.Transparency = 1
	standingDeck.Material = Enum.Material.Grass
	standingDeck.Anchored = false
	standingDeck.Massless = true
	standingDeck.CanCollide = true
	standingDeck.CanQuery = true
	standingDeck.CanTouch = false
	standingDeck.CastShadow = false
	standingDeck.Parent = model
	VoxelCore.WeldTo(root, standingDeck, CFrame.new(0, -0.6, 0))

	-- 1. Checkerboard Grass Top Slab (5x5 rounded voxel island footprint, ~15x15 studs)
	local cell = 3.0
	for gx = -2, 2 do
		for gz = -2, 2 do
			local dist2 = gx * gx + gz * gz
			if dist2 <= 5 then
				local isA = ((gx + gz) % 2 == 0)
				local grassCol = if isA then GRASS_A else GRASS_B
				local yTop = if dist2 >= 5 then -0.35 else 0
				addBlock(
					model,
					root,
					`Grass_{gx}_{gz}`,
					Vector3.new(cell, 1.2, cell),
					CFrame.new(gx * cell, yTop - 0.6, gz * cell),
					grassCol
				)
				-- Dirt layer beneath each grass voxel
				local dirtDepth = if dist2 <= 1 then 3.2 elseif dist2 <= 2 then 2.4 else 1.5
				addBlock(
					model,
					root,
					`Dirt_{gx}_{gz}`,
					Vector3.new(cell * 0.98, dirtDepth, cell * 0.98),
					CFrame.new(gx * cell, yTop - 1.2 - dirtDepth * 0.5, gz * cell),
					if isA then DIRT_A else DIRT_B
				)
			end
		end
	end

	-- 2. Tapered Stone Underside (inverted jagged pyramid)
	addBlock(model, root, "StoneCore_1", Vector3.new(8.2, 2.8, 8.2), CFrame.new(0, -5.0, 0), STONE_A)
	addBlock(model, root, "StoneCore_2", Vector3.new(5.2, 2.4, 5.2), CFrame.new(0.3, -7.2, -0.2), STONE_B)
	addBlock(model, root, "StoneTip", Vector3.new(2.6, 2.2, 2.6), CFrame.new(-0.2, -9.1, 0.2), STONE_A)

	-- 3. Hanging Voxel Roots under edges
	local rootOffsets = {
		Vector3.new(-4.8, -4.4, -2.5),
		Vector3.new(4.6, -4.1, 2.2),
		Vector3.new(-2.4, -5.6, 4.4),
		Vector3.new(2.8, -5.2, -4.2),
	}
	for i, off in rootOffsets do
		addBlock(model, root, `Root_{i}`, Vector3.new(0.45, 2.6, 0.45), CFrame.new(off), ROOT_COLOR, Enum.Material.Wood)
	end

	-- 4. Mini decorative voxel pine tree & pebbles at back-left corner (matching Ref Image 10)
	addBlock(
		model,
		root,
		"MiniTrunk",
		Vector3.new(0.8, 2.0, 0.8),
		CFrame.new(-4.6, 1.0, -3.8),
		ROOT_COLOR,
		Enum.Material.Wood
	)
	addBlock(model, root, "MiniLeaf1", Vector3.new(2.4, 1.2, 2.4), CFrame.new(-4.6, 2.2, -3.8), LEAF_A)
	addBlock(model, root, "MiniLeaf2", Vector3.new(1.6, 1.1, 1.6), CFrame.new(-4.6, 3.2, -3.8), LEAF_B)
	addBlock(model, root, "MiniLeaf3", Vector3.new(0.9, 0.8, 0.9), CFrame.new(-4.6, 4.0, -3.8), LEAF_A)
	addBlock(model, root, "MiniRock1", Vector3.new(1.4, 0.9, 1.2), CFrame.new(4.8, 0.45, -3.2), STONE_A)
	addBlock(model, root, "MiniRock2", Vector3.new(0.9, 0.6, 0.9), CFrame.new(3.8, 0.3, -4.2), STONE_B)

	-- 5. Subtle cyan-gold glowing rune aura & cloud-puff / wind emitters underneath
	local glow = Instance.new("PointLight")
	glow.Name = "PlatformGlow"
	glow.Color = Color3.fromRGB(118, 236, 255)
	glow.Brightness = 1.6
	glow.Range = 22
	glow.Shadows = false
	glow.Parent = root

	local puffAtt = Instance.new("Attachment")
	puffAtt.Name = "CloudPuffAttachment"
	puffAtt.Position = Vector3.new(0, -6.5, 2.5)
	puffAtt.Parent = root

	local cloudPuffs = Instance.new("ParticleEmitter")
	cloudPuffs.Name = "CloudPuffs"
	cloudPuffs.Texture = VoxelCore.SMOKE_TEXTURE
	cloudPuffs.Color = ColorSequence.new(Color3.fromRGB(245, 250, 255), Color3.fromRGB(204, 236, 255))
	cloudPuffs.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 2.0),
		NumberSequenceKeypoint.new(0.5, 4.2),
		NumberSequenceKeypoint.new(1, 0.8),
	})
	cloudPuffs.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloudPuffs.Lifetime = NumberRange.new(0.6, 1.15)
	cloudPuffs.Rate = 18
	cloudPuffs.Speed = NumberRange.new(6, 14)
	cloudPuffs.SpreadAngle = Vector2.new(45, 45)
	cloudPuffs.EmissionDirection = Enum.NormalId.Bottom
	cloudPuffs.Enabled = false
	cloudPuffs.Parent = puffAtt

	-- Dual wingtip wind ribbons (Trails) for sleek aerial motion
	for _, side in { -1, 1 } do
		local a0 = Instance.new("Attachment")
		a0.Name = `WindA_{side}`
		a0.Position = Vector3.new(side * 6.8, -0.5, 1.5)
		a0.Parent = root

		local a1 = Instance.new("Attachment")
		a1.Name = `WindB_{side}`
		a1.Position = Vector3.new(side * 6.8, -2.2, 1.5)
		a1.Parent = root

		local trail = Instance.new("Trail")
		trail.Name = `WindTrail_{side}`
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(148, 232, 255))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Lifetime = 0.55
		trail.MinLength = 0.1
		trail.FaceCamera = true
		trail.LightEmission = 0.6
		trail.Enabled = false
		trail.Parent = root
	end

	-- Segmented forward chevrons and gold sockets at the deck rim.
	for _, side in { -1, 1 } do
		addBlock(model,root,"FlightChevron",Vector3.new(1.65,0.09,0.38),
			CFrame.new(side*0.74,0.04,-5.5)*CFrame.Angles(0,-side*0.49,0),Color3.fromRGB(150,255,255),Enum.Material.Neon)
		addBlock(model,root,"EngineSocket",Vector3.new(0.42,0.78,2.2),
			CFrame.new(side*7.42,-0.74,0),Color3.fromRGB(255,182,43),Enum.Material.Metal)
		addBlock(model,root,"EngineCore",Vector3.new(0.5,0.38,1.72),
			CFrame.new(side*7.46,-0.74,0),Color3.fromRGB(68,236,255),Enum.Material.Neon)
	end
	return model
end

return VoxelPlatform
