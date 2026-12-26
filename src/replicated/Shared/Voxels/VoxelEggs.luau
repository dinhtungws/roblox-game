--!strict

-- VoxelEggs: Detailed Stud-covered 3D Voxel Capture Eggs matching assets/references/creatures_eggs.png
--   - VoxelEgg_Normal: Stepped ovoid blue-and-gold capture egg with Classic Studs on all 6 faces
--   - VoxelEgg_Massive: Grand ornate blue-gold-cyan crystal lattice egg with glowing gems & sparkle aura

local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))

export type EggVariant = "Normal" | "Massive"

local VoxelEggs = {}

local DEFAULT_NORMAL_PRIMARY = Color3.fromRGB(58, 128, 214)
local DEFAULT_NORMAL_ACCENT = Color3.fromRGB(250, 204, 21)

local DEFAULT_MASSIVE_PRIMARY = Color3.fromRGB(40, 82, 174)
local DEFAULT_MASSIVE_ACCENT = Color3.fromRGB(250, 198, 36)
local MASSIVE_GEM_COLOR = Color3.fromRGB(118, 240, 255)

local function makeEggPart(
	model: Model,
	root: BasePart,
	name: string,
	size: Vector3,
	relCF: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = VoxelCore.MakeBlock(model, name, size, color, material or Enum.Material.Plastic, true, false, true)
	p.CanQuery = false
	p.CanTouch = false
	VoxelCore.WeldTo(root, p, relCF)
	return p
end

-- =============================================================================
-- 1. VOXEL EGG NORMAL (Stepped blue shell + double golden stud bands)
-- =============================================================================

function VoxelEggs.CreateNormalEgg(primaryColor: Color3?, accentColor: Color3?, scale: number?): Model
	local s = scale or 1
	local pCol = primaryColor or DEFAULT_NORMAL_PRIMARY
	local aCol = accentColor or DEFAULT_NORMAL_ACCENT
	local pDark = pCol:Lerp(Color3.fromRGB(18, 36, 78), 0.30)
	local pLight = pCol:Lerp(Color3.fromRGB(190, 232, 255), 0.34)
	local aShade = aCol:Lerp(Color3.fromRGB(180, 118, 12), 0.18)

	local model = Instance.new("Model")
	model.Name = "VoxelEgg_Normal"
	model:SetAttribute("EggVariant", "Normal")

	-- Central core block (PrimaryPart so shake/hatch animations pivot cleanly around center)
	local core = VoxelCore.MakeBlock(
		model,
		"Core",
		Vector3.new(3.2 * s, 3.0 * s, 3.2 * s),
		pCol,
		Enum.Material.Plastic,
		true,
		false,
		true
	)
	core.CanQuery = false
	core.CanTouch = false
	model.PrimaryPart = core

	-- Stepped ovoid shell layers (bottom -> top)
	local shellLayers = {
		{ Name = "BaseCap", Y = -2.35, W = 1.85, H = 0.55, Col = pDark },
		{ Name = "LowerTier", Y = -1.75, W = 2.85, H = 0.80, Col = pDark },
		{ Name = "LowerMid", Y = -1.05, W = 3.50, H = 0.85, Col = pCol },
		{ Name = "UpperMid", Y = 0.95, W = 3.20, H = 0.85, Col = pCol },
		{ Name = "UpperDome", Y = 1.70, W = 2.45, H = 0.78, Col = pLight },
		{ Name = "TopCrown", Y = 2.32, W = 1.45, H = 0.58, Col = pLight },
	}

	for _, layer in shellLayers do
		makeEggPart(
			model,
			core,
			layer.Name,
			Vector3.new(layer.W * s, layer.H * s, layer.W * s),
			CFrame.new(0, layer.Y * s, 0),
			layer.Col
		)
	end

	-- Prominent golden-yellow equatorial stud band (matching creatures_eggs.png)
	makeEggPart(
		model,
		core,
		"GoldBandMain",
		Vector3.new(3.85 * s, 1.05 * s, 3.85 * s),
		CFrame.new(0, -0.08 * s, 0),
		aCol
	)
	-- Raised gold stud trim tiles on 4 faces of the main band
	for i, dir in
		{
			Vector3.new(0, 0, -1),
			Vector3.new(0, 0, 1),
			Vector3.new(-1, 0, 0),
			Vector3.new(1, 0, 0),
		}
	do
		local isZ = dir.Z ~= 0
		local tileSz = if isZ
			then Vector3.new(2.20 * s, 0.72 * s, 0.32 * s)
			else Vector3.new(0.32 * s, 0.72 * s, 2.20 * s)
		makeEggPart(
			model,
			core,
			`BandTile_{i}`,
			tileSz,
			CFrame.new(dir * (1.98 * s) + Vector3.new(0, -0.08 * s, 0)),
			aShade
		)
	end

	-- Upper secondary golden accent ring below the dome cap
	makeEggPart(
		model,
		core,
		"GoldBandUpper",
		Vector3.new(2.78 * s, 0.52 * s, 2.78 * s),
		CFrame.new(0, 1.48 * s, 0),
		aCol
	)

	-- Corner step blocks around equator for crisp voxel curvature
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			makeEggPart(
				model,
				core,
				`CornerStep_{sx}_{sz}`,
				Vector3.new(0.85 * s, 1.95 * s, 0.85 * s),
				CFrame.new(sx * 1.48 * s, -0.10 * s, sz * 1.48 * s),
				pCol
			)
		end
	end

	for _, side in { -1, 1 } do
		local clasp = CFrame.new(0, -0.08 * s, side * 2.12 * s) * CFrame.Angles(0, 0, math.pi / 4)
		makeEggPart(model, core, "Clasp", Vector3.new(0.84, 0.84, 0.16) * s, clasp, pDark)
		makeEggPart(
			model,
			core,
			"Opal",
			Vector3.new(0.57, 0.57, 0.21) * s,
			clasp,
			MASSIVE_GEM_COLOR,
			Enum.Material.Neon
		)
	end
	return model
end

-- =============================================================================
-- 2. VOXEL EGG MASSIVE (Ornate starry blue + golden ribs + 4 glowing cyan gems)
-- =============================================================================

function VoxelEggs.CreateMassiveEgg(primaryColor: Color3?, accentColor: Color3?, scale: number?): Model
	local s = scale or 1
	local pCol = primaryColor or DEFAULT_MASSIVE_PRIMARY
	local aCol = accentColor or DEFAULT_MASSIVE_ACCENT
	local pDark = pCol:Lerp(Color3.fromRGB(14, 24, 62), 0.38)
	local pMid = pCol:Lerp(Color3.fromRGB(88, 148, 240), 0.20)
	local goldBright = aCol:Lerp(Color3.fromRGB(255, 242, 166), 0.25)

	local model = Instance.new("Model")
	model.Name = "VoxelEgg_Massive"
	model:SetAttribute("EggVariant", "Massive")

	-- Larger central core (PrimaryPart)
	local core = VoxelCore.MakeBlock(
		model,
		"Core",
		Vector3.new(4.2 * s, 4.0 * s, 4.2 * s),
		pCol,
		Enum.Material.Plastic,
		true,
		false,
		true
	)
	core.CanQuery = false
	core.CanTouch = false
	model.PrimaryPart = core

	-- Deep royal blue stepped ovoid body
	local shellLayers = {
		{ Name = "BasePedestal", Y = -3.05, W = 2.35, H = 0.65, Col = aCol, Mat = Enum.Material.Metal },
		{ Name = "LowerTier", Y = -2.35, W = 3.55, H = 0.95, Col = pDark, Mat = Enum.Material.Plastic },
		{ Name = "LowerBelly", Y = -1.35, W = 4.55, H = 1.15, Col = pCol, Mat = Enum.Material.Plastic },
		{ Name = "UpperBelly", Y = 1.25, W = 4.15, H = 1.10, Col = pCol, Mat = Enum.Material.Plastic },
		{ Name = "UpperDome", Y = 2.25, W = 3.15, H = 0.95, Col = pMid, Mat = Enum.Material.Plastic },
		{ Name = "CrownBase", Y = 2.95, W = 2.05, H = 0.62, Col = aCol, Mat = Enum.Material.Metal },
		{ Name = "CrownFinial", Y = 3.45, W = 1.10, H = 0.55, Col = goldBright, Mat = Enum.Material.Metal },
	}

	for _, layer in shellLayers do
		makeEggPart(
			model,
			core,
			layer.Name,
			Vector3.new(layer.W * s, layer.H * s, layer.W * s),
			CFrame.new(0, layer.Y * s, 0),
			layer.Col,
			layer.Mat
		)
	end

	-- Equatorial golden armor belt + upper & lower golden trim bands
	makeEggPart(
		model,
		core,
		"GoldBeltMain",
		Vector3.new(4.95 * s, 1.05 * s, 4.95 * s),
		CFrame.new(0, -0.05 * s, 0),
		aCol,
		Enum.Material.Metal
	)
	makeEggPart(
		model,
		core,
		"GoldRingUpper",
		Vector3.new(3.65 * s, 0.42 * s, 3.65 * s),
		CFrame.new(0, 1.88 * s, 0),
		goldBright,
		Enum.Material.Metal
	)
	makeEggPart(
		model,
		core,
		"GoldRingLower",
		Vector3.new(3.95 * s, 0.42 * s, 3.95 * s),
		CFrame.new(0, -1.92 * s, 0),
		goldBright,
		Enum.Material.Metal
	)

	-- 4 Vertical golden meridian ribs curving along the egg's 4 faces
	local ribDirs = {
		{ Name = "Front", Dir = Vector3.new(0, 0, -1), IsZ = true },
		{ Name = "Back", Dir = Vector3.new(0, 0, 1), IsZ = true },
		{ Name = "Left", Dir = Vector3.new(-1, 0, 0), IsZ = false },
		{ Name = "Right", Dir = Vector3.new(1, 0, 0), IsZ = false },
	}
	local ribSteps = {
		{ Y = -2.25, R = 1.92, H = 0.85 },
		{ Y = -1.25, R = 2.40, H = 1.05 },
		{ Y = 1.15, R = 2.22, H = 1.05 },
		{ Y = 2.15, R = 1.72, H = 0.85 },
	}

	for _, side in ribDirs do
		for idx, st in ribSteps do
			local ribSz = if side.IsZ
				then Vector3.new(0.76 * s, st.H * s, 0.42 * s)
				else Vector3.new(0.42 * s, st.H * s, 0.76 * s)
			makeEggPart(
				model,
				core,
				`GoldRib_{side.Name}_{idx}`,
				ribSz,
				CFrame.new(side.Dir * (st.R * s) + Vector3.new(0, st.Y * s, 0)),
				aCol,
				Enum.Material.Metal
			)
		end

		-- Octagonal/stepped golden bezel + glowing cyan crystal gem on each face
		local bezelSz = if side.IsZ
			then Vector3.new(1.55 * s, 1.65 * s, 0.45 * s)
			else Vector3.new(0.45 * s, 1.65 * s, 1.55 * s)
		makeEggPart(
			model,
			core,
			`GemBezel_{side.Name}`,
			bezelSz,
			CFrame.new(side.Dir * (2.48 * s) + Vector3.new(0, -0.05 * s, 0)),
			goldBright,
			Enum.Material.Metal
		)

		local gemSz = if side.IsZ
			then Vector3.new(0.95 * s, 1.08 * s, 0.36 * s)
			else Vector3.new(0.36 * s, 1.08 * s, 0.95 * s)
		makeEggPart(
			model,
			core,
			`GemCore_{side.Name}`,
			gemSz,
			CFrame.new(side.Dir * (2.68 * s) + Vector3.new(0, -0.05 * s, 0)),
			MASSIVE_GEM_COLOR,
			Enum.Material.Neon
		)
	end

	-- Diagonal star-speckle neon studs on the blue panels for the starry look
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			makeEggPart(
				model,
				core,
				`StarStudUpper_{sx}_{sz}`,
				Vector3.new(0.32 * s, 0.32 * s, 0.32 * s),
				CFrame.new(sx * 1.98 * s, 1.15 * s, sz * 1.98 * s),
				MASSIVE_GEM_COLOR,
				Enum.Material.Neon
			)
			makeEggPart(
				model,
				core,
				`StarStudLower_{sx}_{sz}`,
				Vector3.new(0.32 * s, 0.32 * s, 0.32 * s),
				CFrame.new(sx * 2.15 * s, -1.25 * s, sz * 2.15 * s),
				goldBright,
				Enum.Material.Neon
			)
		end
	end

	-- Radiant golden/cyan glow & sparkle aura matching the reference sheet
	local light = Instance.new("PointLight")
	light.Name = "MassiveEggGlow"
	light.Color = Color3.fromRGB(255, 224, 124)
	light.Brightness = 2.2
	light.Range = math.min(14 * s, 45)
	light.Shadows = false
	light.Parent = core

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "MassiveEggSparkles"
	sparkles.Texture = VoxelCore.SPARKLE_TEXTURE
	sparkles.LightEmission = 1
	sparkles.LightInfluence = 0
	sparkles.Rate = 12
	sparkles.Lifetime = NumberRange.new(0.7, 1.3)
	sparkles.Speed = NumberRange.new(1.2, 3.2)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Rotation = NumberRange.new(0, 360)
	sparkles.RotSpeed = NumberRange.new(-90, 90)
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 236, 148), MASSIVE_GEM_COLOR)
	local pSz = math.clamp(0.45 * s, 0.25, 1.5)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, pSz),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Parent = core

	return model
end

-- Unified entry point: defaults to Normal unless variant == "Massive"
function VoxelEggs.CreateVoxelEgg(
	primaryColor: Color3?,
	accentColor: Color3?,
	scale: number?,
	variant: EggVariant?
): Model
	if variant == "Massive" then
		return VoxelEggs.CreateMassiveEgg(primaryColor, accentColor, scale)
	end
	return VoxelEggs.CreateNormalEgg(primaryColor, accentColor, scale)
end

-- =============================================================================
-- 3. STRIPED TAPERED VOXEL CUTSCENE EGG (Egg Hatch Cutscene — palette stripes + bottom crack glow)
-- =============================================================================

export type CutsceneEggBlock = {
	Part: Part,
	Weld: Weld,
	BasePos: Vector3,
	BaseSize: Vector3,
	IsCrack: boolean,
	BaseColor: Color3,
}

export type CutsceneEggRig = {
	Model: Model,
	Pivot: Part,
	Blocks: { CutsceneEggBlock },
	CrackParts: { Part },
	CoreLight: PointLight,
	CrackLight: PointLight,
	CrackSparks: ParticleEmitter,
	MutationSparkles: ParticleEmitter,
	RimHighlight: Highlight,
	BaseHeight: number,
	BaseRadius: number,
	SetScale: (self: CutsceneEggRig, scaleXZ: number, scaleY: number) -> (),
	SetGlow: (self: CutsceneEggRig, intensity: number, glowColor: Color3) -> (),
	SetCrack: (self: CutsceneEggRig, intensity: number, crackColor: Color3) -> (),
}

local function colorDistance(a: Color3, b: Color3): number
	local dr = a.R - b.R
	local dg = a.G - b.G
	local db = a.B - b.B
	return math.sqrt(dr * dr + dg * dg + db * db)
end

function VoxelEggs.CreateStripedCutsceneEgg(
	primaryColor: Color3,
	secondaryColor: Color3,
	accentColor: Color3,
	mutationId: string?,
	baseScale: number?
): CutsceneEggRig
	local s = baseScale or 1.0
	local vox = 0.42 * s

	-- Ensure bold stripe readability even if species primary & secondary are close in tone
	local baseCol = primaryColor
	local stripeCol = secondaryColor
	if colorDistance(baseCol, stripeCol) < 0.28 then
		if colorDistance(baseCol, accentColor) >= 0.28 then
			stripeCol = accentColor
		else
			stripeCol = baseCol:Lerp(Color3.fromRGB(255, 255, 255), 0.55)
		end
	end
	local accentStripeCol = if colorDistance(baseCol, accentColor) >= 0.25 then accentColor else stripeCol
	local crown = baseCol:Lerp(Color3.fromRGB(255, 252, 227), 0.32)
	local baseDark = baseCol:Lerp(Color3.fromRGB(10, 12, 20), 0.22)

	local model = Instance.new("Model")
	model.Name = "CutsceneVoxelEgg"
	model:SetAttribute("EggVariant", "CutsceneStriped")

	-- Bottom-center PivotPart (Y = 0 sits flush on arena floor so scaling & squash never float or sink!)
	local pivot = Instance.new("Part")
	pivot.Name = "EggPivot"
	pivot.Size = Vector3.new(0.4, 0.4, 0.4)
	pivot.Transparency = 1
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CanQuery = false
	pivot.CanTouch = false
	pivot.CastShadow = false
	pivot.Parent = model
	model.PrimaryPart = pivot

	-- 11-layer ovoid egg silhouette (broad rounded belly -> crisp tapered top tip)
	local LAYER_COUNT = 11
	local layerRadii: { number } = {}
	for y = 0, LAYER_COUNT - 1 do
		local h = (y + 0.5) / LAYER_COUNT
		local sinT = math.sin(math.pi * h)
		local taper = 1.0 - 0.36 * h -- Tapered top tip!
		local r = 4.45 * sinT * taper + 0.52
		if y == 0 then
			r = math.min(r, 2.05) -- Clean flat base cap
		elseif y == LAYER_COUNT - 1 then
			r = math.min(r, 1.05) -- Crisp tapered top tip
		end
		layerRadii[y] = r
	end

	local function isInside(ix: number, y: number, iz: number): boolean
		if y < 0 or y >= LAYER_COUNT then
			return false
		end
		local r = layerRadii[y]
		return (ix * ix + iz * iz) <= (r * r)
	end

	local blocks: { CutsceneEggBlock } = {}
	local crackParts: { Part } = {}

	local function addEggBlock(
		name: string,
		basePos: Vector3,
		baseSize: Vector3,
		col: Color3,
		mat: Enum.Material,
		isCrack: boolean
	): Part
		local p = VoxelCore.MakeBlock(model, name, baseSize, col, mat, false, false, not isCrack)
		p.Massless = true
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = not isCrack
		if isCrack then
			p.Transparency = 1
		end
		local w = VoxelCore.WeldTo(pivot, p, CFrame.new(basePos))
		table.insert(blocks, {
			Part = p,
			Weld = w,
			BasePos = basePos,
			BaseSize = baseSize,
			IsCrack = isCrack,
			BaseColor = col,
		})
		if isCrack then
			table.insert(crackParts, p)
		end
		return p
	end

	-- Generate outer shell voxels with diagonal wavy stripes wrapping around the egg,
	-- merging contiguous horizontal runs of identical color along X for crisp 60fps performance!
	local partCounter = 0
	for y = 0, LAYER_COUNT - 1 do
		local rCeil = math.ceil(layerRadii[y])
		local posY = (y + 0.5) * vox

		for iz = -rCeil, rCeil do
			local runStart: number? = nil
			local runEnd: number = 0
			local runColKey: number = -1
			local runColor: Color3 = baseCol

			local function flushRun()
				if runStart == nil then
					return
				end
				local count = (runEnd - runStart) + 1
				local midX = ((runStart + runEnd) * 0.5) * vox
				local sz = Vector3.new(count * vox, vox, vox)
				local bp = Vector3.new(midX, posY, iz * vox)
				partCounter += 1
				addEggBlock(`Shell_{partCounter}`, bp, sz, runColor, Enum.Material.Plastic, false)
				runStart = nil
				runColKey = -1
			end

			for ix = -rCeil, rCeil do
				local inside = isInside(ix, y, iz)
				local isSurface = inside
					and (
						not isInside(ix + 1, y, iz)
						or not isInside(ix - 1, y, iz)
						or not isInside(ix, y + 1, iz)
						or not isInside(ix, y - 1, iz)
						or not isInside(ix, y, iz + 1)
						or not isInside(ix, y, iz - 1)
					)

				if isSurface then
					-- Bold diagonal stripes wrapping smoothly around the tapered voxel egg
					local diag = math.floor(ix * 0.62 + iz * 0.48 + y * 1.15 + math.sin((ix - iz) * 0.55) * 0.65)
					local slot = diag % 4
					local colKey: number
					local col: Color3
					if slot == 0 then
						colKey = 1
						col = stripeCol
					elseif slot == 1 and (y == 1 or y == 5 or y == 9) then
						colKey = 2
						col = accentStripeCol
					elseif y >= 8 then
						colKey = 4
						col = crown
					elseif y <= 1 then
						colKey = 3
						col = baseDark
					else
						colKey = 0
						col = baseCol
					end

					if runStart ~= nil and colKey == runColKey and ix == runEnd + 1 then
						runEnd = ix
					else
						flushRun()
						runStart = ix
						runEnd = ix
						runColKey = colKey
						runColor = col
					end
				else
					flushRun()
				end
			end
			flushRun()
		end
	end

	-- Glowing crack seams at the bottom (and small crown fracture at top tip) that light up on final tier!
	local crackDefs = {
		-- Bottom glowing ring/fracture seams visible from low-angle camera around all sides
		{ Pos = Vector3.new(0, 0.35 * vox, 2.25 * vox), Size = Vector3.new(2.2 * vox, 0.55 * vox, 0.45 * vox) },
		{
			Pos = Vector3.new(1.35 * vox, 0.85 * vox, 2.15 * vox),
			Size = Vector3.new(0.85 * vox, 0.65 * vox, 0.45 * vox),
		},
		{
			Pos = Vector3.new(-1.35 * vox, 0.75 * vox, 2.15 * vox),
			Size = Vector3.new(0.95 * vox, 0.55 * vox, 0.45 * vox),
		},
		{ Pos = Vector3.new(0, 0.35 * vox, -2.25 * vox), Size = Vector3.new(2.2 * vox, 0.55 * vox, 0.45 * vox) },
		{ Pos = Vector3.new(2.25 * vox, 0.45 * vox, 0), Size = Vector3.new(0.45 * vox, 0.60 * vox, 2.1 * vox) },
		{ Pos = Vector3.new(-2.25 * vox, 0.45 * vox, 0), Size = Vector3.new(0.45 * vox, 0.60 * vox, 2.1 * vox) },
		-- Jagged glowing energy fissure rising slightly from bottom base
		{
			Pos = Vector3.new(0.35 * vox, 1.45 * vox, 2.95 * vox),
			Size = Vector3.new(0.42 * vox, 1.05 * vox, 0.38 * vox),
		},
		{
			Pos = Vector3.new(-0.55 * vox, 1.35 * vox, -2.95 * vox),
			Size = Vector3.new(0.42 * vox, 1.05 * vox, 0.38 * vox),
		},
		-- Glowing base puddle slab right under the bottom crack
		{ Pos = Vector3.new(0, 0.14 * vox, 0), Size = Vector3.new(4.8 * vox, 0.24 * vox, 4.8 * vox) },
		-- Top tapered crown crack glow (lights up at peak tension like Frame 6)
		{ Pos = Vector3.new(0, (LAYER_COUNT - 0.15) * vox, 0), Size = Vector3.new(1.9 * vox, 0.45 * vox, 1.9 * vox) },
	}
	for idx, cd in crackDefs do
		addEggBlock(`BottomCrack_{idx}`, cd.Pos, cd.Size, Color3.fromRGB(255, 255, 220), Enum.Material.Neon, true)
	end

	-- Core point light (scales with tier climb + mutation tint)
	local coreLight = Instance.new("PointLight")
	coreLight.Name = "EggGlowLight"
	coreLight.Color = accentStripeCol
	coreLight.Brightness = 0.8
	coreLight.Range = 14
	coreLight.Shadows = false
	coreLight.Parent = pivot

	-- Dedicated bright crack light at bottom
	local crackLight = Instance.new("PointLight")
	crackLight.Name = "EggCrackLight"
	crackLight.Color = Color3.fromRGB(255, 250, 210)
	crackLight.Brightness = 0
	crackLight.Range = 18
	crackLight.Shadows = false
	crackLight.Parent = pivot

	-- Bottom crack leak energy sparks
	local crackSparks = Instance.new("ParticleEmitter")
	crackSparks.Name = "CrackSparks"
	crackSparks.Texture = VoxelCore.SPARKLE_TEXTURE
	crackSparks.LightEmission = 1
	crackSparks.LightInfluence = 0
	crackSparks.Rate = 0
	crackSparks.Lifetime = NumberRange.new(0.4, 0.85)
	crackSparks.Speed = NumberRange.new(3.5, 8.5)
	crackSparks.SpreadAngle = Vector2.new(75, 75)
	crackSparks.EmissionDirection = Enum.NormalId.Top
	crackSparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.4, 0.65),
		NumberSequenceKeypoint.new(1, 0),
	})
	crackSparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	crackSparks.Parent = pivot

	-- Mutation shimmer sparkles (extra bright for Gold / Rainbow / Frost / Ruby / Luminous)
	local mutSparkles = Instance.new("ParticleEmitter")
	mutSparkles.Name = "MutationSparkles"
	mutSparkles.Texture = VoxelCore.SPARKLE_TEXTURE
	mutSparkles.LightEmission = 1
	mutSparkles.LightInfluence = 0
	mutSparkles.Rate = if mutationId and mutationId ~= "Normal" then 14 else 4
	mutSparkles.Lifetime = NumberRange.new(0.6, 1.2)
	mutSparkles.Speed = NumberRange.new(1.5, 4.0)
	mutSparkles.SpreadAngle = Vector2.new(180, 180)
	mutSparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	mutSparkles.Parent = pivot

	-- Crisp outline / mutation glow rim Highlight on the egg
	local rim = Instance.new("Highlight")
	rim.Name = "EggRimHighlight"
	rim.Adornee = model
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.FillTransparency = 1
	rim.FillColor = Color3.new(1, 1, 1)
	rim.OutlineColor = Color3.fromRGB(14, 16, 26)
	rim.OutlineTransparency = 0
	rim.Parent = model

	local baseHeight = LAYER_COUNT * vox
	local baseRadius = 4.0 * vox

	local rig: CutsceneEggRig = {
		Model = model,
		Pivot = pivot,
		Blocks = blocks,
		CrackParts = crackParts,
		CoreLight = coreLight,
		CrackLight = crackLight,
		CrackSparks = crackSparks,
		MutationSparkles = mutSparkles,
		RimHighlight = rim,
		BaseHeight = baseHeight,
		BaseRadius = baseRadius,
		SetScale = function(self: CutsceneEggRig, scaleXZ: number, scaleY: number)
			local sx = math.max(0.05, scaleXZ)
			local sy = math.max(0.05, scaleY)
			for _, b in self.Blocks do
				if b.Part.Parent then
					b.Part.Size = Vector3.new(b.BaseSize.X * sx, b.BaseSize.Y * sy, b.BaseSize.Z * sx)
					b.Weld.C0 = CFrame.new(b.BasePos.X * sx, b.BasePos.Y * sy, b.BasePos.Z * sx)
				end
			end
		end,
		SetGlow = function(self: CutsceneEggRig, intensity: number, glowColor: Color3)
			local a = math.clamp(intensity, 0, 1)
			self.CoreLight.Color = glowColor
			self.CoreLight.Brightness = 0.45 + a * 1.65
			self.CoreLight.Range = 10 + a * 20
			self.MutationSparkles.Color = ColorSequence.new(glowColor, Color3.new(1, 1, 1))
			self.MutationSparkles.Rate = math.floor(4 + a * 24)
			-- Outline-only Highlight so the monster's diagonal stripe palette stays crisp & never washes out!
			self.RimHighlight.FillTransparency = 1
			if mutationId and mutationId ~= "Normal" then
				self.RimHighlight.OutlineColor = glowColor
			else
				self.RimHighlight.OutlineColor = Color3.fromRGB(14, 16, 26):Lerp(glowColor, a * 0.45)
			end
		end,
		SetCrack = function(self: CutsceneEggRig, intensity: number, crackColor: Color3)
			local a = math.clamp(intensity, 0, 1)
			local trans = if a <= 0.01 then 1 else math.clamp(0.92 - a * 0.90, 0.02, 0.95)
			for _, cp in self.CrackParts do
				if cp.Parent then
					cp.Color = crackColor
					cp.Transparency = trans
				end
			end
			self.CrackLight.Color = crackColor
			self.CrackLight.Brightness = a * 5.2
			self.CrackLight.Range = 10 + a * 24
			self.CrackSparks.Color = ColorSequence.new(crackColor, Color3.new(1, 1, 1))
			self.CrackSparks.Rate = if a > 0.05 then math.floor(10 + a * 42) else 0
		end,
	}

	return rig
end

function VoxelEggs.CreateShopEgg(id: string): Model
	if id == "aurora_egg" then
		local shell = Instance.new("Model")
		shell.Name = "AuroraEgg"
		local function part(name: string, size: Vector3, at: CFrame, color: string, glow: boolean)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Color = Color3.fromHex(color)
			p.Size = size
			p.CFrame = at
			p.Parent = shell
			return p
		end
		local function radius(y: number): number
			return 1.52 * math.sqrt(math.max(0, 1 - (y / 2) ^ 2)) * (1 - 0.16 * y)
		end
		for i = -10, 10 do
			local y = i * 0.19
			local d = 2 * radius(y)
			local ring = part(
				"Shell",
				Vector3.new(0.196, d, d),
				CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2),
				if i > 3 then "271453" elseif i >= -2 then "19235A" else "100C30",
				false
			)
			ring.Shape = Enum.PartType.Cylinder
		end
		for i = 0, 31 do
			local a = i * math.pi / 16
			local y = 0.07 + 0.25 * math.sin(3 * a) + 0.12 * math.sin(7 * a)
			local col = ({ "1CFFC6", "57E5FF", "CAFF61", "50FFD9" })[math.floor(i / 4) % 4 + 1]
			local at = CFrame.Angles(0, a, 0) * CFrame.new(0, y, radius(y) + 0.035)
			part("NorthernLight", Vector3.new(0.34, 0.29, 0.11), at, col, true)
			part(
				"Ray",
				Vector3.new(0.12, 0.23 + 0.34 * math.abs(math.cos(5 * a)), 0.1),
				at * CFrame.new(0, 0.2, -0.05) * CFrame.Angles(-0.29, 0, 0),
				col,
				true
			)
		end
		for i = 0, 11 do
			local y = if i % 2 == 0 then -0.86 else 1.04
			local at = CFrame.Angles(0, i * math.pi / 6, 0)
				* CFrame.new(0, y, radius(y) + 0.066)
				* CFrame.Angles(if y > 0 then -0.58 else 0.18, 0, 0)
			local k = if i % 3 == 0 then 0.64 else 0.34
			part("Star", Vector3.new(0.12, k, 0.11), at, "FFDB3F", true)
			part("Cross", Vector3.new(0.82 * k, 0.12, 0.12), at, "FFF276", true)
		end
		return shell
	end
	return VoxelEggs.CreateNormalEgg(Color3.fromRGB(32, 132, 255), Color3.fromRGB(255, 195, 30), 1)
end
return VoxelEggs
