--!strict

-- Cliff-top market and farms overlook a continuous five-biome hunting valley.
-- Keep plot pivots, station tags, hunt trigger and flyover waypoints stable.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetsConfig = require(Config:WaitForChild("Assets"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local DummiesConfig = require(Config:WaitForChild("Dummies"))
local Board = require(script.Parent:WaitForChild("UpgradeBoard"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local VoxelDummies = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelDummies"))
local VoxelCore = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelCore"))
local VoxelWeapons = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))

local Landmarks = require(script.Parent:WaitForChild("BiomeLandmarks"))
local MarketVendors = require(script.Parent:WaitForChild("MarketVendors"))

local WorldBuilderService = {
	Name = "WorldBuilderService",
}

local GRASS_A = Color3.fromRGB(146, 220, 89)
local GRASS_B = Color3.fromRGB(129, 208, 77)
local SNOW_WHITE = Color3.fromRGB(224, 234, 244)
local STONE_A = Color3.fromRGB(168, 174, 184)
local STONE_B = Color3.fromRGB(134, 142, 154)
local WOOD_MAIN = Color3.fromRGB(152, 102, 58)
local WOOD_DARK = Color3.fromRGB(108, 68, 38)
local GOLD_MAIN = Color3.fromRGB(250, 196, 36)
local RED_HOLIDAY = Color3.fromRGB(232, 48, 58)
local GREEN_PINE = Color3.fromRGB(44, 134, 62)
local GREEN_PINE_DARK = Color3.fromRGB(32, 102, 48)
local DIRT_A = Color3.fromRGB(132, 86, 54)
local DIRT_B = Color3.fromRGB(108, 68, 42)
local ORANGE_ZONE_A = Color3.fromRGB(255, 168, 22)
local ORANGE_ZONE_B = Color3.fromRGB(246, 128, 12)
local MUSHROOM_RED = Color3.fromRGB(232, 44, 52)
local MUSHROOM_STEM = Color3.fromRGB(246, 238, 224)

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?,
	canCollide: boolean?,
	studs: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Plastic
	p.Anchored = true
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.CastShadow = true
	if studs ~= false then
		VoxelCore.ApplyStuds6(p)
	end
	p.Parent = parent
	return p
end

local function addFloatingHeader(
	parent: BasePart,
	text: string,
	textColor: Color3,
	yOffset: number?,
	widthStuds: number?,
	compact: boolean?
)
	local bb = Instance.new("BillboardGui")
	bb.Name = "WorldSign"
	bb.Size = UDim2.fromScale(widthStuds or 14, if compact then 1.38 else 3.4)
	bb.StudsOffsetWorldSpace = Vector3.new(0, yOffset or (parent.Size.Y * 0.5 + 3.2), 0)
	bb.MaxDistance = if compact then 32 else 150
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = text
	lbl.TextColor3 = textColor
	lbl.TextScaled = true
	lbl.Parent = bb

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(18, 22, 34)
	stroke.Thickness = 3.5
	stroke.Parent = lbl
end

local function configureLighting()
	-- Remove any legacy blown-out ColorGrading / old post-processing
	for _, child in Lighting:GetChildren() do
		if
			child:IsA("Sky")
			or child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("ColorGradingEffect")
			or child:IsA("SunRaysEffect")
		then
			child:Destroy()
		end
	end

	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.43
	clouds.Density = 0.24
	clouds.Color = Color3.fromRGB(252, 253, 255)
	clouds.Parent = Workspace.Terrain
	Lighting.ClockTime = 11.3
	Lighting.Brightness = 1.85
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.45
	Lighting.Ambient = Color3.fromRGB(62, 74, 96)
	Lighting.OutdoorAmbient = Color3.fromRGB(88, 108, 136)
	Lighting.ColorShift_Top = Color3.fromRGB(34, 23, 12)
	Lighting.ColorShift_Bottom = Color3.fromRGB(6, 9, 16)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.30
	Lighting.ExposureCompensation = -0.12

	local sky = Instance.new("Sky")
	sky.Name = "WinterDaySky"
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 12
	sky.Parent = Lighting

	local atmo = Instance.new("Atmosphere")
	atmo.Name = "CrispWinterAtmo"
	atmo.Density = 0.24
	atmo.Offset = 0.25
	atmo.Color = Color3.fromRGB(172, 214, 248)
	atmo.Decay = Color3.fromRGB(112, 168, 228)
	atmo.Glare = 0.0
	atmo.Haze = 0.35
	atmo.Parent = Lighting

	-- Keep the snow below the bloom threshold while bright edges glow.
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SoftBloom"
	bloom.Intensity = 0.34
	bloom.Size = 24
	bloom.Threshold = 1.7
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "VibrantCartoon"
	cc.Saturation = 0.09
	cc.Contrast = 0.07
	cc.Brightness = 0
	cc.Parent = Lighting
end

local function buildChristmasTree(parent: Instance, pos: Vector3, scale: number)
	local m = Instance.new("Model")
	m.Name = "ChristmasTree"
	m.Parent = parent

	makePart(
		m,
		"Trunk",
		Vector3.new(2.4, 5, 2.4) * scale,
		CFrame.new(pos + Vector3.new(0, 2.5 * scale, 0)),
		WOOD_DARK,
		Enum.Material.Wood
	)

	local tiers = {
		{ y = 6.5, w = 10.5, h = 3.2 },
		{ y = 9.5, w = 8.4, h = 3.0 },
		{ y = 12.2, w = 6.2, h = 2.8 },
		{ y = 14.6, w = 4.0, h = 2.4 },
		{ y = 16.6, w = 2.0, h = 2.0 },
	}
	local ornamentColors = {
		RED_HOLIDAY,
		GOLD_MAIN,
		Color3.fromRGB(56, 189, 248),
		Color3.fromRGB(232, 121, 249),
	}

	for i, t in tiers do
		makePart(
			m,
			`Leaves_{i}`,
			Vector3.new(t.w, t.h, t.w) * scale,
			CFrame.new(pos + Vector3.new(0, t.y * scale, 0)),
			if i % 2 == 0 then GREEN_PINE_DARK else GREEN_PINE
		)
		-- Snow cap rim
		makePart(
			m,
			`Snow_{i}`,
			Vector3.new(t.w * 0.96, 0.55, t.w * 0.96) * scale,
			CFrame.new(pos + Vector3.new(0, (t.y + t.h * 0.5 + 0.2) * scale, 0)),
			SNOW_WHITE
		)
		-- Glowing ornaments on corners
		if i <= 4 then
			local off = t.w * 0.52 * scale
			for k = 1, 4 do
				local ang = k * math.pi * 0.5 + i * 0.4
				makePart(
					m,
					`Light_{i}_{k}`,
					Vector3.new(0.85, 0.85, 0.85) * scale,
					CFrame.new(pos + Vector3.new(math.cos(ang) * off, t.y * scale, math.sin(ang) * off)),
					ornamentColors[(i + k) % #ornamentColors + 1],
					Enum.Material.Neon,
					false
				)
			end
		end
	end

	-- Glowing golden star topper
	local star = makePart(
		m,
		"StarTopper",
		Vector3.new(2.2, 2.2, 2.2) * scale,
		CFrame.new(pos + Vector3.new(0, 18.8 * scale, 0)) * CFrame.Angles(0, math.rad(45), math.rad(45)),
		GOLD_MAIN,
		Enum.Material.Neon,
		false
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 224, 112)
	light.Brightness = 1.6
	light.Range = 22 * scale
	light.Shadows = false
	light.Parent = star

	-- Gift boxes around trunk
	local gifts: { { off: Vector3, sz: Vector3, col: Color3, rib: Color3 } } = {
		{ off = Vector3.new(3.4, 1.1, 2.8), sz = Vector3.new(2.2, 2.2, 2.2), col = RED_HOLIDAY, rib = GOLD_MAIN },
		{
			off = Vector3.new(-3.2, 0.9, 3.1),
			sz = Vector3.new(1.8, 1.8, 2.4),
			col = Color3.fromRGB(56, 152, 248),
			rib = SNOW_WHITE,
		},
		{
			off = Vector3.new(2.6, 1.0, -3.4),
			sz = Vector3.new(2.0, 2.0, 2.0),
			col = Color3.fromRGB(168, 85, 247),
			rib = GOLD_MAIN,
		},
	}
	for idx, g in gifts do
		makePart(m, `Gift_{idx}`, g.sz * scale, CFrame.new(pos + g.off * scale), g.col)
		makePart(
			m,
			`GiftRibbon_{idx}`,
			Vector3.new(g.sz.X * 1.04, g.sz.Y * 1.04, 0.35) * scale,
			CFrame.new(pos + g.off * scale),
			g.rib,
			Enum.Material.Neon,
			false
		)
	end
end

local function buildSnowman(parent: Instance, pos: Vector3, yawDeg: number)
	local m = Instance.new("Model")
	m.Name = "Snowman"
	m.Parent = parent
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	makePart(m, "Bottom", Vector3.new(3.2, 2.8, 3.2), base * CFrame.new(0, 1.4, 0), SNOW_WHITE)
	makePart(m, "Mid", Vector3.new(2.4, 2.2, 2.4), base * CFrame.new(0, 3.8, 0), SNOW_WHITE)
	makePart(m, "Scarf", Vector3.new(2.6, 0.55, 2.6), base * CFrame.new(0, 4.9, 0), RED_HOLIDAY)
	makePart(m, "Head", Vector3.new(1.9, 1.9, 1.9), base * CFrame.new(0, 6.0, 0), SNOW_WHITE)
	makePart(
		m,
		"Nose",
		Vector3.new(0.4, 0.4, 1.1),
		base * CFrame.new(0, 6.0, -1.2),
		Color3.fromRGB(249, 115, 22),
		Enum.Material.Plastic,
		false
	)
	makePart(m, "HatBrim", Vector3.new(2.5, 0.35, 2.5), base * CFrame.new(0, 7.05, 0), Color3.fromRGB(28, 30, 38))
	makePart(m, "HatTop", Vector3.new(1.6, 1.3, 1.6), base * CFrame.new(0, 7.85, 0), Color3.fromRGB(28, 30, 38))
end

local function buildCandyLamppost(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "CandyLamppost"
	m.Parent = parent
	makePart(m, "Base", Vector3.new(1.6, 0.8, 1.6), CFrame.new(pos + Vector3.new(0, 0.4, 0)), STONE_B)
	for i = 0, 5 do
		makePart(
			m,
			`Pole_{i}`,
			Vector3.new(0.65, 1.4, 0.65),
			CFrame.new(pos + Vector3.new(0, 1.5 + i * 1.4, 0)),
			if i % 2 == 0 then RED_HOLIDAY else SNOW_WHITE
		)
	end
	local lamp = makePart(
		m,
		"Lantern",
		Vector3.new(1.4, 1.6, 1.4),
		CFrame.new(pos + Vector3.new(0, 10.6, 0)),
		Color3.fromRGB(255, 232, 136),
		Enum.Material.Neon,
		false
	)
	makePart(
		m,
		"Cap",
		Vector3.new(1.9, 0.5, 1.9),
		CFrame.new(pos + Vector3.new(0, 11.6, 0)),
		Color3.fromRGB(32, 36, 46)
	)
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 222, 146)
	pl.Brightness = 0.65
	pl.Range = 13
	pl.Shadows = false
	pl.Parent = lamp
end

-- Builds the Iconic Top-Hat XX Training Dummy + Stepped Pink Stud Pedestal + Purple Training Bench (Images 1-3)
function WorldBuilderService.BuildTrainingStation(parent: Instance, plotIndex: number, originCF: CFrame): Model
	local station = Instance.new("Model")
	station.Name = "TrainingStation"
	station:SetAttribute("PlotIndex", plotIndex)
	station.Parent = parent

	station:SetAttribute("DummyOrigin", originCF * CFrame.new(0, 0, -4.5))
	VoxelDummies.SetTier(station, DummiesConfig.Get(1).Tier)

	local coach = Instance.new("Model")
	coach.Name = "Coach"
	local base = originCF * CFrame.new(-5.4, 0, 0.6) * CFrame.Angles(0, math.rad(-113), 0)
	coach:SetAttribute("Base", base)
	local navy = Color3.fromRGB(27, 35, 65)
	local skin = Color3.fromRGB(208, 139, 90)
	local red = Color3.fromRGB(236, 54, 68)
	local white = Color3.fromRGB(255, 249, 230)
	local function block(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3)
		return makePart(
			coach,
			name,
			Vector3.new(w, h, d),
			base * CFrame.new(x, y, z),
			color,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	local steel = Color3.fromRGB(69, 88, 115)
	local gold = Color3.fromRGB(255, 184, 58)
	local silver = Color3.fromRGB(179, 191, 203)
	block("Cape", 0, 2.32, 0.62, 2.1, 2.76, 0.2, red)
	block("Cuirass", 0, 2.75, 0, 1.94, 1.85, 1.1, steel)
	block("Collar", 0, 3.55, 0, 2.05, 0.32, 1.22, red)
	block("Crest", 0, 3.16, -0.63, 0.42, 0.42, 0.16, gold).CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	block("Belt", 0, 1.95, 0, 2, 0.34, 1.18, navy)
	block("Buckle", 0, 1.95, -0.62, 0.5, 0.38, 0.14, gold)
	block("Head", 0, 4.42, 0, 1.63, 1.45, 1.42, skin)
	block("Hair", 0, 5.04, 0, 1.76, 0.4, 1.52, silver)
	block("Topknot", 0, 5.43, 0.32, 0.62, 0.48, 0.65, steel)
	block("Tie", 0, 5.24, 0.32, 0.53, 0.14, 0.56, gold)
	block("Beard", 0, 3.9, -0.66, 1.42, 0.48, 0.32, silver)
	block("Chin", 0, 3.64, -0.71, 0.82, 0.24, 0.32, white)
	block("Smile", 0, 3.99, -0.84, 0.42, 0.08, 0.05, navy)
	for _, side in { -1, 1 } do
		block("Eye", side * 0.35, 4.43, -0.72, 0.16, 0.19, 0.07, navy)
		block("Brow", side * 0.36, 4.65, -0.76, 0.52, 0.13, 0.12, white).CFrame *= CFrame.Angles(0, 0, side * 0.19)
		block("Temple", side * 0.76, 4.48, -0.34, 0.21, 0.94, 0.78, silver)
		block("Moustache", side * 0.31, 4.11, -0.84, 0.61, 0.16, 0.15, white).CFrame *= CFrame.Angles(
			0,
			0,
			-side * 0.18
		)
		block("Pauldron", side * 1.23, 3.48, -0.22, 0.91, 0.55, 1.24, steel)
		block("Rim", side * 1.23, 3.26, -0.22, 0.95, 0.15, 1.28, gold)
		block("Leg", side * 0.5, 1.1, 0, 0.8, 1.55, 0.85, navy)
		block("Shoe", side * 0.5, 0.28, -0.11, 0.9, 0.5, 1.18, steel)
		block("Sleeve", side * 1.17, 3.11, -0.32, 0.63, 0.74, 0.9, navy)
		block("Arm" .. side, side * 1.17, 3, -0.96, 0.5, 0.5, 1, steel)
		block("Palm" .. side, side * 0.7, 3.45, -1.48, 0.44, 0.69, 0.62, skin)
	end
	coach.Parent = station
	CollectionService:AddTag(coach, "TrainingCoach")
	-- Glowing Training Pad in front of dummy (step on pad -> face dummy & slash loop!)
	local pad = makePart(
		station,
		"TrainingPad",
		Vector3.new(6.4, 0.4, 6.4),
		originCF * CFrame.new(0, 0.2, 2.8),
		Color3.fromRGB(56, 212, 255),
		Enum.Material.Neon,
		false,
		false
	)
	pad.Transparency = 0.74
	for i = 0, 19 do
		local pose = pad.CFrame * CFrame.Angles(0, i * math.pi / 10, 0) * CFrame.new(0, 0.22, 3.18)
		local segment = makePart(
			station,
			"TrainingRing",
			Vector3.new(1.03, 0.15, 0.28),
			pose,
			if i % 5 == 0 then SNOW_WHITE else Color3.fromRGB(32, 210, 255),
			Enum.Material.Neon,
			false,
			false
		)
		segment.CanTouch = false
		segment.CanQuery = false
	end
	pad:SetAttribute("PlotIndex", plotIndex)
	pad:SetAttribute("StandCFrame", originCF * CFrame.new(0, 3.2, 2.8)) -- Faces -Z toward dummy at Z=-4.5!
	CollectionService:AddTag(pad, "TrainingPad")
	addFloatingHeader(pad, "TRAIN", Color3.fromRGB(134, 248, 255), 1.05, 4.1, true)

	-- Dummy Upgrade Pedestal prompt to the right
	local upgPad = makePart(
		station,
		"UpgradeDummyPad",
		Vector3.new(3.6, 0.5, 3.6),
		originCF * CFrame.new(5.4, 0.25, 0.6),
		GOLD_MAIN,
		Enum.Material.Neon,
		false,
		false
	)
	upgPad:SetAttribute("PlotIndex", plotIndex)
	Board.mount(upgPad, false)
	Board.update(upgPad, DummiesConfig.Get(1).Name, DummiesConfig.Get(2).Price)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "UpgradeDummyPrompt"
	prompt.ActionText = "Upgrade Dummy"
	prompt.ObjectText = "Training Dummy"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.UIOffset = Vector2.new(0, 65)
	prompt.Parent = upgPad
	CollectionService:AddTag(upgPad, "UpgradeDummyStation")

	return station
end

-- Decorative pieces never intercept a hunt ray or trigger a touch.
local function ornament(
	parent: Instance,
	name: string,
	size: Vector3,
	pose: CFrame,
	color: Color3,
	glow: boolean?
): Part
	local p = makePart(
		parent,
		name,
		size,
		pose,
		color,
		if glow then Enum.Material.Neon else Enum.Material.Plastic,
		false,
		not glow
	)
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = not glow
	return p
end

local function buildHuntingZoneEdge(parent: Instance)
	local zone = Instance.new("Model")
	zone.Name = "HuntingZone"
	zone.Parent = parent

	local cliffZ = BiomesConfig.CliffEdgeZ -- -64
	local lobbyY = BiomesConfig.LobbyFloorY -- 0
	local valleyY = BiomesConfig.ValleyFloorY -- -36
	local corridorW = BiomesConfig.List[1].BoundsSize.X -- 160
	local halfW = corridorW * 0.5 -- 80
	local stripDepth = 8
	local stripCenterZ = cliffZ + stripDepth * 0.5 -- -60

	-- 1. Glowing orange checkerboard Hunting Zone strip along the cliff-top edge
	local tileW = 8
	local tileCols = math.floor(corridorW / tileW) -- 20 tiles
	local tileRows = 2 -- 4 studs each along Z
	local rowDepth = stripDepth / tileRows
	for ix = 0, tileCols - 1 do
		local px = -halfW + (ix + 0.5) * tileW
		for iz = 0, tileRows - 1 do
			local pz = cliffZ + (iz + 0.5) * rowDepth
			local isAlt = (ix + iz) % 2 == 0
			local tile = makePart(
				zone,
				`OrangeStrip_{ix}_{iz}`,
				Vector3.new(tileW, 1.2, rowDepth),
				CFrame.new(px, lobbyY - 0.52, pz),
				if isAlt then ORANGE_ZONE_A else ORANGE_ZONE_B,
				Enum.Material.Neon,
				true,
				false
			)
			tile.CastShadow = false
		end
	end

	-- 2. Bright glowing white Neon lip along the lobby-side edge of the orange strip
	local whiteLip = makePart(
		zone,
		"ZoneWhiteLip",
		Vector3.new(corridorW + 4, 0.45, 1.4),
		CFrame.new(0, lobbyY + 0.06, cliffZ + stripDepth + 0.5),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.Neon,
		false,
		false
	)
	whiteLip.CastShadow = false

	-- 3. Sheer brown checkerboard voxel dirt cliff face directly beneath the orange strip (Y = 0 -> -36)
	local cliffH = lobbyY - valleyY -- 36
	local dropCols = 16
	local dropRows = 4
	local dropColW = corridorW / dropCols
	local dropRowH = cliffH / dropRows
	for ix = 0, dropCols - 1 do
		local px = -halfW + (ix + 0.5) * dropColW
		for iy = 0, dropRows - 1 do
			local py = valleyY + (iy + 0.5) * dropRowH
			makePart(
				zone,
				`SouthCliffDirt_{ix}_{iy}`,
				Vector3.new(dropColW, dropRowH, 6),
				CFrame.new(px, py, cliffZ + 3),
				if (ix + iy) % 2 == 0 then DIRT_A else DIRT_B
			)
		end
	end

	-- 4. Invisible walk-in HuntZoneTrigger spanning the entire glowing orange strip!
	local trigger = makePart(
		zone,
		"HuntZoneTrigger",
		Vector3.new(corridorW - 2, 12, stripDepth),
		CFrame.new(0, lobbyY + 5.6, stripCenterZ),
		ORANGE_ZONE_A,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	trigger.Transparency = 1
	trigger.CastShadow = false
	trigger.CanQuery = false
	CollectionService:AddTag(trigger, "HuntZoneTrigger")

	-- Subtle rising golden-orange sparkles along the hunting edge
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "ZoneEdgeSparkle"
	sparkle.Texture = VoxelCore.SPARKLE_TEXTURE
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), ORANGE_ZONE_B)
	sparkle.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.5, 0.9),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkle.Rate = 28
	sparkle.Lifetime = NumberRange.new(0.8, 1.5)
	sparkle.Speed = NumberRange.new(2, 5)
	sparkle.EmissionDirection = Enum.NormalId.Top
	sparkle.LightEmission = 1
	sparkle.Parent = trigger

	-- ProximityPrompt fallback in addition to Touched!
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EnterHuntPrompt"
	prompt.ActionText = "Start Hunt"
	prompt.ObjectText = "Hunting Zone"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.Parent = trigger

	-- 5. Tall invisible cliff-lip safety rail at Z = cliffZ - 0.8 so players cannot jump or walk off the cliff
	local rail = Instance.new("Part")
	rail.Name = "CliffSafetyRail"
	rail.Size = Vector3.new(corridorW + 8, 60, 2.0)
	rail.CFrame = CFrame.new(0, lobbyY + 29.5, cliffZ - 0.8)
	rail.Anchored = true
	rail.CanCollide = true
	rail.CanQuery = false
	rail.CanTouch = false
	rail.CastShadow = false
	rail.Transparency = 1
	rail.Parent = zone

	-- Flanking festive Christmas Trees & Snowmen perched snugly inside the tightened cliff-top shoulders!
	buildChristmasTree(zone, Vector3.new(-halfW + 6, lobbyY, cliffZ + 12), 1.05)
	buildChristmasTree(zone, Vector3.new(halfW - 6, lobbyY, cliffZ + 12), 1.05)
	buildSnowman(zone, Vector3.new(-halfW + 14, lobbyY, cliffZ + 15), 25)
	buildSnowman(zone, Vector3.new(halfW - 14, lobbyY, cliffZ + 15), -25)
end

local function attachStallSignboard(
	parent: Instance,
	name: string,
	cf: CFrame,
	titleText: string,
	subtitleText: string,
	iconAsset: string,
	accentColor: Color3,
	bgColor: Color3
)
	local board = makePart(parent, name, Vector3.new(10.8, 3.2, 0.55), cf, WOOD_DARK, Enum.Material.Wood, false)
	makePart(
		parent,
		`{name}_Trim`,
		Vector3.new(11.3, 3.6, 0.35),
		cf * CFrame.new(0, 0, -0.14),
		accentColor,
		Enum.Material.Neon,
		false,
		false
	)

	local sg = Instance.new("SurfaceGui")
	sg.Name = "SignGui"
	sg.Face = Enum.NormalId.Back -- Faces +Z (front of stall)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 55
	sg.LightInfluence = 0
	sg.Parent = board

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = bgColor
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = bg

	local textLeft = 0
	if iconAsset ~= "" and iconAsset ~= "rbxassetid://0" then
		local ic = Instance.new("ImageLabel")
		ic.Name = "Icon"
		ic.Size = UDim2.fromScale(0.24, 0.88)
		ic.Position = UDim2.fromScale(0.02, 0.5)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.BackgroundTransparency = 1
		ic.Image = iconAsset
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Parent = bg
		textLeft = 0.27
	end

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.fromScale(1 - textLeft, 0.58)
	titleLbl.Position = UDim2.fromScale(textLeft, 0.04)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.FredokaOne
	titleLbl.Text = titleText
	titleLbl.TextColor3 = accentColor
	titleLbl.TextScaled = true
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Parent = bg
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(16, 18, 28)
	ts.Thickness = 4
	ts.Parent = titleLbl

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "Subtitle"
	subLbl.Size = UDim2.fromScale(1 - textLeft, 0.34)
	subLbl.Position = UDim2.fromScale(textLeft, 0.62)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.FredokaOne
	subLbl.Text = subtitleText
	subLbl.TextColor3 = Color3.fromRGB(242, 248, 255)
	subLbl.TextScaled = true
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.Parent = bg
	local ss = Instance.new("UIStroke")
	ss.Color = Color3.fromRGB(16, 18, 28)
	ss.Thickness = 3
	ss.Parent = subLbl
end

-- Dedicated Monster Buyer NPC ("Sell Monsters") Stall — Emerald & Gold Winter Market Booth
local function marketCanopy(stall: Model, origin: CFrame, stripe: Color3)
	local colors = { RED_HOLIDAY, GOLD_MAIN, Color3.fromHex("58FFE4"), Color3.fromHex("FF92EC") }
	for i = -4, 4 do
		local color = if i % 2 == 0 then stripe else Color3.new(1, 1, 1)
		local x = i * 2
		ornament(
			stall,
			"Canvas",
			Vector3.new(2, 0.85, 12.6),
			origin * CFrame.new(x, 11.86, 0) * CFrame.Angles(math.rad(12), 0, 0),
			color
		)
		ornament(stall, "Scallop", Vector3.new(2, 1.25, 0.65), origin * CFrame.new(x, 10.15, 6.08), color)
		local drop = 0.35 + 0.55 * (1 - (i / 4) ^ 2)
		ornament(stall, "Cord", Vector3.new(0.11, drop, 0.11), origin * CFrame.new(x, 9.58 - drop / 2, 6.1), WOOD_DARK)
		ornament(
			stall,
			"FairyLight",
			Vector3.one * 0.52,
			origin * CFrame.new(x, 9.46 - drop, 6.1),
			colors[i % 4 + 1],
			true
		)
	end
end

local function buildMonsterBuyerStall(parent: Instance, cf: CFrame)
	local stall = Instance.new("Model")
	stall.Name = "SellMonstersStall"
	stall.Parent = parent

	local emeraldMain = Color3.fromRGB(46, 204, 113)
	local emeraldDark = Color3.fromRGB(22, 138, 72)

	-- Cobblestone base + back timber wall
	local base = makePart(stall, "StoneBase", Vector3.new(15.5, 1.0, 9.6), cf * CFrame.new(0, 0.5, 0), STONE_B)
	stall.PrimaryPart = base
	makePart(
		stall,
		"BackWall",
		Vector3.new(14.5, 7.8, 0.9),
		cf * CFrame.new(0, 4.8, -4.0),
		WOOD_DARK,
		Enum.Material.Wood
	)

	-- Front wooden counter with emerald & gold trim
	makePart(
		stall,
		"CounterBase",
		Vector3.new(13.6, 3.1, 2.8),
		cf * CFrame.new(0, 2.45, 2.8),
		WOOD_MAIN,
		Enum.Material.Wood
	)
	makePart(
		stall,
		"CounterTop",
		Vector3.new(14.4, 0.55, 3.4),
		cf * CFrame.new(0, 4.15, 2.9),
		WOOD_DARK,
		Enum.Material.Wood
	)
	makePart(
		stall,
		"CounterAccent",
		Vector3.new(13.8, 0.35, 0.35),
		cf * CFrame.new(0, 3.65, 4.35),
		emeraldMain,
		Enum.Material.Neon,
		false,
		false
	)

	-- Four corner posts
	for _, sx in { -6.8, 6.8 } do
		for _, sz in { -4.0, 3.8 } do
			makePart(stall, "PostStone", Vector3.new(1.4, 1.3, 1.4), cf * CFrame.new(sx, 1.5, sz), STONE_A)
			makePart(
				stall,
				"TimberPost",
				Vector3.new(1.05, 8.8, 1.05),
				cf * CFrame.new(sx, 5.9, sz),
				WOOD_DARK,
				Enum.Material.Wood
			)
		end
	end

	marketCanopy(stall, cf, RED_HOLIDAY)

	-- Warm counter lantern & cash register / gold coin stacks
	local lantern = makePart(
		stall,
		"CounterLantern",
		Vector3.new(0.85, 1.15, 0.85),
		cf * CFrame.new(-5.2, 5.0, 3.0),
		Color3.fromRGB(255, 230, 128),
		Enum.Material.Neon,
		false,
		false
	)
	local lLight = Instance.new("PointLight")
	lLight.Color = Color3.fromRGB(142, 255, 180)
	lLight.Brightness = 0.55
	lLight.Range = 12
	lLight.Shadows = false
	lLight.Parent = lantern

	-- Voxel Cash Register on counter right
	makePart(
		stall,
		"RegisterBase",
		Vector3.new(2.2, 1.1, 1.6),
		cf * CFrame.new(4.4, 4.95, 2.8),
		GOLD_MAIN,
		Enum.Material.Metal,
		false
	)
	makePart(
		stall,
		"RegisterTop",
		Vector3.new(1.8, 0.9, 1.0),
		cf * CFrame.new(4.4, 5.85, 2.5),
		emeraldDark,
		Enum.Material.Plastic,
		false
	)
	makePart(
		stall,
		"RegisterScreen",
		Vector3.new(1.2, 0.5, 0.2),
		cf * CFrame.new(4.4, 5.9, 3.05),
		Color3.fromRGB(120, 255, 168),
		Enum.Material.Neon,
		false,
		false
	)

	-- Gold coin stacks on counter left
	for idx = 1, 3 do
		makePart(
			stall,
			`CoinStack_{idx}`,
			Vector3.new(0.85, 0.45 + idx * 0.28, 0.85),
			cf * CFrame.new(-3.2 + idx * 0.95, 4.65 + idx * 0.14, 3.1),
			GOLD_MAIN,
			Enum.Material.Metal,
			false
		)
	end

	-- Cash & monster supply crates flanking the stall
	for _, side in { -1, 1 } do
		makePart(
			stall,
			`CashCrate_{side}`,
			Vector3.new(2.4, 2.2, 2.4),
			cf * CFrame.new(side * 8.4, 1.1, 3.4),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		makePart(
			stall,
			`CashCrateTrim_{side}`,
			Vector3.new(2.55, 0.35, 2.55),
			cf * CFrame.new(side * 8.4, 1.7, 3.4),
			GOLD_MAIN,
			Enum.Material.Metal,
			false
		)
	end

	-- White sell pad
	local trigger = makePart(
		stall,
		"StallPad",
		Vector3.new(10.0, 0.4, 5.2),
		cf * CFrame.new(0, 0.2, 6.8),
		Color3.new(1, 1, 1),
		Enum.Material.Neon,
		false,
		false
	)
	trigger.Transparency = 0.3
	CollectionService:AddTag(trigger, "OpenSellStation")
	addFloatingHeader(base, "SELL", Color3.fromHex("FF404F"), 15, 12)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenSellMonstersPrompt"
	prompt.ActionText = "Sell Monsters"
	prompt.ObjectText = "Monster Buyer NPC"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 15
	prompt.Parent = trigger
end

local function buildMarketStall(
	parent: Instance,
	name: string,
	labelText: string,
	signColor: Color3,
	cf: CFrame,
	tag: string,
	iconAsset: string?,
	subtitleText: string?
)
	local stall = Instance.new("Model")
	stall.Name = name
	stall.Parent = parent

	local base = makePart(stall, "StoneBase", Vector3.new(14.5, 1.0, 9.2), cf * CFrame.new(0, 0.5, 0), STONE_B)
	stall.PrimaryPart = base
	makePart(
		stall,
		"BackWall",
		Vector3.new(13.6, 7.6, 0.9),
		cf * CFrame.new(0, 4.7, -3.8),
		WOOD_DARK,
		Enum.Material.Wood
	)
	makePart(stall, "Counter", Vector3.new(13.0, 3.2, 3.2), cf * CFrame.new(0, 2.5, 2.5), WOOD_MAIN, Enum.Material.Wood)
	makePart(
		stall,
		"CounterTop",
		Vector3.new(13.8, 0.55, 3.8),
		cf * CFrame.new(0, 4.2, 2.6),
		WOOD_DARK,
		Enum.Material.Wood
	)
	for _, sx in { -6.4, 6.4 } do
		for _, sz in { -3.8, 3.6 } do
			makePart(
				stall,
				"Post",
				Vector3.new(1.0, 8.8, 1.0),
				cf * CFrame.new(sx, 5.4, sz),
				WOOD_DARK,
				Enum.Material.Wood
			)
		end
	end
	-- Striped Awning Roof + Snow Cap
	for i = -3, 3 do
		makePart(
			stall,
			`Awning_{i}`,
			Vector3.new(2.2, 1.05, 9.4),
			cf * CFrame.new(i * 2.15, 10.2, 0) * CFrame.Angles(math.rad(12), 0, 0),
			if i % 2 == 0 then signColor else SNOW_WHITE
		)
	end
	makePart(
		stall,
		"RoofSnow",
		Vector3.new(15.4, 0.6, 9.2),
		cf * CFrame.new(0, 10.95, 0) * CFrame.Angles(math.rad(12), 0, 0),
		SNOW_WHITE,
		Enum.Material.Plastic,
		false
	)

	if iconAsset then
		attachStallSignboard(
			stall,
			"StallSignboard",
			cf * CFrame.new(0, 8.4, 4.15),
			labelText,
			subtitleText or "DISCOVER & CLAIM REWARDS",
			iconAsset,
			signColor,
			Color3.fromRGB(16, 26, 52)
		)
	end

	local trigger = makePart(
		stall,
		"StallPad",
		Vector3.new(9.6, 0.4, 5.2),
		cf * CFrame.new(0, 0.2, 6.6),
		signColor,
		Enum.Material.Neon,
		false,
		false
	)
	trigger.Transparency = 0.32
	CollectionService:AddTag(trigger, tag)
	addFloatingHeader(base, labelText, signColor, 13.6, 16)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = labelText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 15
	prompt.Parent = trigger
end

-- Dedicated Winter Voxel Blacksmith Weapon Shop Stall (matching Gemini Weapon Shop Booth reference!)
local function buildWeaponShopStall(parent: Instance, cf: CFrame)
	local stall = Instance.new("Model")
	stall.Name = "WeaponShopStall"
	stall.Parent = parent

	-- Stone cobblestone foundation + timber floor
	local base = makePart(stall, "StoneBase", Vector3.new(17, 1.0, 10.5), cf * CFrame.new(0, 0.5, 0), STONE_B)
	stall.PrimaryPart = base
	makePart(stall, "BackWall", Vector3.new(16, 8.2, 1.0), cf * CFrame.new(0, 5.0, -4.4), WOOD_DARK, Enum.Material.Wood)

	-- Rustic front wooden counter + plank top
	makePart(
		stall,
		"CounterBase",
		Vector3.new(14.6, 3.2, 3.0),
		cf * CFrame.new(0, 2.5, 3.0),
		WOOD_MAIN,
		Enum.Material.Wood
	)
	makePart(
		stall,
		"CounterTop",
		Vector3.new(15.4, 0.55, 3.6),
		cf * CFrame.new(0, 4.25, 3.1),
		WOOD_DARK,
		Enum.Material.Wood
	)

	-- Four corner heavy timber posts + stone corner blocks
	for _, sx in { -7.6, 7.6 } do
		for _, sz in { -4.4, 4.0 } do
			makePart(stall, "PostStone", Vector3.new(1.5, 1.4, 1.5), cf * CFrame.new(sx, 1.6, sz), STONE_A)
			makePart(
				stall,
				"TimberPost",
				Vector3.new(1.15, 9.2, 1.15),
				cf * CFrame.new(sx, 6.2, sz),
				WOOD_DARK,
				Enum.Material.Wood
			)
		end
	end

	marketCanopy(stall, cf, Color3.fromHex("16CA60"))

	-- Glowing Stone Blacksmith Forge in back-right corner
	makePart(stall, "ForgeBody", Vector3.new(4.2, 5.4, 3.0), cf * CFrame.new(4.8, 3.7, -2.5), STONE_B)
	makePart(stall, "ForgeChimney", Vector3.new(2.6, 5.0, 2.4), cf * CFrame.new(4.8, 8.5, -2.5), STONE_A)
	local embers = makePart(
		stall,
		"ForgeFire",
		Vector3.new(2.4, 1.6, 1.2),
		cf * CFrame.new(4.8, 3.4, -1.2),
		Color3.fromRGB(255, 128, 32),
		Enum.Material.Neon,
		false,
		false
	)
	local forgeLight = Instance.new("PointLight")
	forgeLight.Color = Color3.fromRGB(255, 162, 72)
	forgeLight.Brightness = 0.85
	forgeLight.Range = 11
	forgeLight.Shadows = false
	forgeLight.Parent = embers

	local emberEmit = Instance.new("ParticleEmitter")
	emberEmit.Texture = VoxelCore.SPARKLE_TEXTURE
	emberEmit.Color = ColorSequence.new(Color3.fromRGB(255, 224, 92), Color3.fromRGB(255, 86, 28))
	emberEmit.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	emberEmit.Lifetime = NumberRange.new(0.6, 1.2)
	emberEmit.Rate = 14
	emberEmit.Speed = NumberRange.new(2, 5)
	emberEmit.EmissionDirection = Enum.NormalId.Top
	emberEmit.LightEmission = 1
	emberEmit.Parent = embers

	-- Counter props: Glowing Lantern, Iron Anvil, Ingots & Gold Coin Bag
	local lantern = makePart(
		stall,
		"CounterLantern",
		Vector3.new(0.9, 1.2, 0.9),
		cf * CFrame.new(-5.6, 5.1, 3.2),
		Color3.fromRGB(255, 226, 122),
		Enum.Material.Neon,
		false,
		false
	)
	makePart(
		stall,
		"LanternCap",
		Vector3.new(1.15, 0.25, 1.15),
		cf * CFrame.new(-5.6, 5.8, 3.2),
		Color3.fromRGB(36, 40, 50),
		Enum.Material.Metal,
		false
	)
	local lLight = Instance.new("PointLight")
	lLight.Color = Color3.fromRGB(255, 214, 118)
	lLight.Brightness = 0.6
	lLight.Range = 14
	lLight.Shadows = false
	lLight.Parent = lantern

	makePart(
		stall,
		"AnvilBase",
		Vector3.new(1.6, 0.7, 1.1),
		cf * CFrame.new(-3.4, 4.85, 3.2),
		Color3.fromRGB(82, 88, 102),
		Enum.Material.Metal,
		false
	)
	makePart(
		stall,
		"AnvilTop",
		Vector3.new(2.4, 0.55, 1.25),
		cf * CFrame.new(-3.4, 5.4, 3.2),
		Color3.fromRGB(116, 124, 140),
		Enum.Material.Metal,
		false
	)
	makePart(
		stall,
		"Ingot_1",
		Vector3.new(1.1, 0.45, 0.65),
		cf * CFrame.new(4.2, 4.75, 3.2),
		STONE_A,
		Enum.Material.Metal,
		false
	)
	makePart(
		stall,
		"Ingot_2",
		Vector3.new(1.1, 0.45, 0.65),
		cf * CFrame.new(4.5, 5.15, 3.2) * CFrame.Angles(0, math.rad(18), 0),
		GOLD_MAIN,
		Enum.Material.Metal,
		false
	)

	-- Two Flanking Wooden Weapon Racks showcasing REAL 3D VoxelWeapons!
	local function buildWeaponRack(
		rackName: string,
		rackCF: CFrame,
		weaponIds: { string },
		rackLabel: string,
		labelCol: Color3
	)
		local rack = Instance.new("Model")
		rack.Name = rackName
		rack.Parent = stall
		makePart(
			rack,
			"RackFootL",
			Vector3.new(0.7, 0.6, 2.4),
			rackCF * CFrame.new(-3.2, 0.3, 0),
			WOOD_DARK,
			Enum.Material.Wood
		)
		makePart(
			rack,
			"RackFootR",
			Vector3.new(0.7, 0.6, 2.4),
			rackCF * CFrame.new(3.2, 0.3, 0),
			WOOD_DARK,
			Enum.Material.Wood
		)
		makePart(
			rack,
			"RackPostL",
			Vector3.new(0.65, 5.2, 0.65),
			rackCF * CFrame.new(-3.2, 2.9, 0),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		makePart(
			rack,
			"RackPostR",
			Vector3.new(0.65, 5.2, 0.65),
			rackCF * CFrame.new(3.2, 2.9, 0),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		makePart(
			rack,
			"RackBarTop",
			Vector3.new(7.2, 0.55, 0.7),
			rackCF * CFrame.new(0, 5.2, 0),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		makePart(
			rack,
			"RackBarBot",
			Vector3.new(7.2, 0.55, 0.7),
			rackCF * CFrame.new(0, 1.4, 0),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		local signBoard = makePart(
			rack,
			"RackSign",
			Vector3.new(4.4, 1.1, 0.4),
			rackCF * CFrame.new(0, 6.2, 0),
			WOOD_DARK,
			Enum.Material.Wood,
			false
		)
		addFloatingHeader(signBoard, rackLabel, labelCol, 1.7, 7, true)

		for idx, swId in weaponIds do
			local swModel = VoxelWeapons.CreateWeaponModel(swId, true)
			swModel.Name = `DisplayWeapon_{swId}`
			local offsetX = (idx - 2) * 2.0
			-- The grip is off-centre on axes and fans. Fit the complete silhouette.
			local size = swModel:GetExtentsSize()
			swModel:ScaleTo(math.min(1.8 / size.X, 4.2 / size.Y))
			local bounds = swModel:GetBoundingBox()
			swModel:PivotTo(rackCF * CFrame.new(offsetX, 3.25, 0.55) * bounds:ToObjectSpace(swModel:GetPivot()))
			swModel.Parent = rack
		end
	end

	buildWeaponRack(
		"LeftWeaponRack",
		cf * CFrame.new(-12.6, 0, 2.2) * CFrame.Angles(0, math.rad(22), 0),
		{ "wooden_katana", "dusk_mace", "gale_wind_katana" },
		"STARTER WEAPONS",
		Color3.fromRGB(168, 226, 255)
	)
	buildWeaponRack(
		"RightWeaponRack",
		cf * CFrame.new(12.6, 0, 2.2) * CFrame.Angles(0, math.rad(-22), 0),
		{ "dragon_halberd", "astral_chakram", "celestial_rail_blade" },
		"APEX WEAPONS",
		GOLD_MAIN
	)

	-- Wooden blade barrels beside the booth posts
	for _, side in { -1, 1 } do
		makePart(
			stall,
			`Barrel_{side}`,
			Vector3.new(2.2, 2.6, 2.2),
			cf * CFrame.new(side * 9.2, 1.3, 4.8),
			WOOD_MAIN,
			Enum.Material.Wood
		)
		makePart(
			stall,
			`BarrelBand_{side}`,
			Vector3.new(2.35, 0.35, 2.35),
			cf * CFrame.new(side * 9.2, 1.9, 4.8),
			STONE_B,
			Enum.Material.Metal,
			false
		)
	end

	-- Weapon shop approach
	local trigger = makePart(
		stall,
		"StallPad",
		Vector3.new(10.5, 0.4, 5.4),
		cf * CFrame.new(0, 0.2, 7.6),
		GOLD_MAIN,
		Enum.Material.Neon,
		false,
		false
	)
	trigger.Transparency = 0.32
	CollectionService:AddTag(trigger, "OpenWeaponShopStation")
	addFloatingHeader(base, "Weapon Shop", Color3.fromHex("74FF83"), 15, 18)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenWeaponShopPrompt"
	prompt.ActionText = "Open Weapon Shop"
	prompt.ObjectText = "Blacksmith Stall"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 15
	prompt.Parent = trigger
end

local function buildFrostMachine(parent: Instance, origin: CFrame)
	local machine = Instance.new("Model")
	machine.Name = "FrostMachine"
	local v, cf, hex = Vector3.new, CFrame.new, Color3.fromHex
	local navy, blue, cyan = hex("112E72"), hex("2566E9"), hex("46E8FF")
	local function block(name: string, size: Vector3, pose: CFrame, color: Color3, glow: boolean?): Part
		return ornament(machine, name, size, origin * pose, color, glow)
	end
	makePart(machine, "Foundation", v(17, 0.65, 12), origin * cf(0, 0.325, 0), navy)
	makePart(machine, "Snow", v(17.4, 0.4, 12.4), origin * cf(0, 0.85, 0), SNOW_WHITE)
	local pad = block("FrostPad", v(9.8, 0.22, 9.8), cf(0, 1.12, 0), cyan, true)
	block("Vault", v(12, 12, 1), cf(0, 7, -5), navy)
	for _, side in { -1, 1 } do
		local x = side * 6.4
		block("Tower", v(3, 10, 6), cf(x, 6, 0), blue)
		for _, y in { 1.8, 10.7 } do
			block("Capital", v(3.8, 1.2, 7), cf(x, y, 0), GOLD_MAIN)
		end
		block("Conduit", v(0.72, 7.9, 0.4), cf(x, 6, 3), cyan, true)
		block("Shoulder", v(4.6, 2.6, 6), cf(x * 0.77, 12, 0), navy)
		block("Snowcap", v(4.85, 0.5, 6.3), cf(x * 0.77, 13.45, 0), SNOW_WHITE)
		for i = 0, 2 do
			block(
				"Crystal",
				v(0.72, 3 + i, 0.72),
				cf(side * (5.9 + i), 2.4, 4.5) * CFrame.Angles(0, 0, -side * i * 0.14),
				cyan,
				true
			)
		end
	end
	local arch = block("Lintel", v(9, 3, 6), cf(0, 13.6, 0), blue)
	block("Snowcap", v(9.5, 0.68, 6.5), cf(0, 15.36, 0), SNOW_WHITE)
	block("Trim", v(10, 0.48, 6.55), cf(0, 12.1, 0), GOLD_MAIN)
	for i = 0, 5 do
		local arm = cf(0, 6.7, -4.2) * CFrame.Angles(0, 0, i * math.pi / 3)
		block("Flake", v(0.48, 4, 0.5), arm * cf(0, 2, 0), cyan, true)
		for _, s in { -1, 1 } do
			block("Branch", v(0.36, 1.6, 0.46), arm * cf(s * 0.55, 2.7, 0) * CFrame.Angles(0, 0, -s * 0.8), cyan, true)
		end
	end
	local crest = cf(0, 13.85, 3.4) * CFrame.Angles(0, 0, math.pi / 4)
	block("GoldSocket", v(3.1, 3.1, 0.7), crest, GOLD_MAIN)
	block("FrostCore", v(2, 2, 0.9), crest, cyan, true)
	addFloatingHeader(arch, "FROST MACHINE", cyan, 6.6, 19)
	addFloatingHeader(arch, "Select a monster • Roll Blizzard", SNOW_WHITE, 4.2, 17, true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RollBlizzard"
	prompt.ObjectText = "Frost Machine"
	prompt.ActionText = "Select a monster"
	prompt.HoldDuration = 0.2
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	machine.Parent = parent
end

local function buildPlayerPlot(parent: Instance, plotIndex: number, centerPos: Vector3, faceCenterYaw: number)
	local plot = Instance.new("Model")
	plot.Name = `Plot_{plotIndex}`
	plot:SetAttribute("PlotIndex", plotIndex)
	plot.Parent = parent

	local originCF = CFrame.new(centerPos) * CFrame.Angles(0, math.rad(faceCenterYaw), 0)

	-- Checkerboard-Green Voxel Lawn (52 x 44 studs)
	local tileW = 6.5
	local cols = 8
	local rows = 6
	for ix = 0, cols - 1 do
		for iz = 0, rows - 1 do
			local x = (ix - (cols - 1) * 0.5) * tileW
			local z = (iz - (rows - 1) * 0.5) * tileW
			makePart(
				plot,
				`Grass_{ix}_{iz}`,
				Vector3.new(tileW, 1.0, tileW),
				originCF * CFrame.new(x, -0.45, z),
				if (ix + iz) % 2 == 0 then GRASS_A else GRASS_B,
				Enum.Material.SmoothPlastic,
				true,
				false
			)
		end
	end

	-- Clean Dirt-Colored Retaining Perimeter Walls + Wooden Fence Cap + Tall Invisible Player Blockers
	-- (Leaves the 12-stud front entry archway open so players can walk into the farm plot freely)
	local halfW = cols * tileW * 0.5 + 0.6
	local halfD = rows * tileW * 0.5 + 0.6
	local fenceSegs = {
		{ size = Vector3.new(halfW * 2 + 1.8, 2.6, 1.8), off = Vector3.new(0, 1.3, -halfD) },
		{ size = Vector3.new(1.8, 2.6, halfD * 2 + 1.8), off = Vector3.new(-halfW, 1.3, 0) },
		{ size = Vector3.new(1.8, 2.6, halfD * 2 + 1.8), off = Vector3.new(halfW, 1.3, 0) },
		{ size = Vector3.new(halfW - 5.4, 2.6, 1.8), off = Vector3.new(-(halfW + 6.2) * 0.5, 1.3, halfD) },
		{ size = Vector3.new(halfW - 5.4, 2.6, 1.8), off = Vector3.new((halfW + 6.2) * 0.5, 1.3, halfD) },
	}
	-- Open timber rails keep the roaming monsters visible from the promenade.
	for i, seg in fenceSegs do
		local alongX = seg.size.X > seg.size.Z
		local length = math.max(seg.size.X, seg.size.Z)
		local center = originCF
			* CFrame.new(seg.off.X, 0, seg.off.Z)
			* CFrame.Angles(0, if alongX then 0 else math.pi / 2, 0)
		local spans = math.ceil(length / 7)
		for j = 1, spans - 1 do
			local post = center * CFrame.new((j / spans - 0.5) * length, 0, 0)
			makePart(plot, "Picket", Vector3.new(1, 3.25, 1), post * CFrame.new(0, 1.625, 0), WOOD_DARK)
			ornament(plot, "PostCap", Vector3.new(1.25, 0.4, 1.25), post * CFrame.new(0, 3.43, 0), SNOW_WHITE)
		end
		for _, y in { 0.85, 2.45 } do
			makePart(
				plot,
				`Fence_{i}`,
				Vector3.new(length, 0.65, 0.68),
				center * CFrame.new(0, y, 0),
				WOOD_MAIN,
				Enum.Material.Wood
			)
		end
	end
	-- Chunky dirt corner pillars sealing all four plot corners cleanly
	for cIdx, cPos in
		{
			Vector3.new(-halfW, 2.3, -halfD),
			Vector3.new(halfW, 2.3, -halfD),
			Vector3.new(-halfW, 2.3, halfD),
			Vector3.new(halfW, 2.3, halfD),
		}
	do
		makePart(
			plot,
			`DirtCorner_{cIdx}`,
			Vector3.new(1.65, 4.6, 1.65),
			originCF * CFrame.new(cPos),
			DIRT_B,
			Enum.Material.Plastic,
			true
		)
	end

	-- Plot Owner Archway & Signpost at entrance (high clearance so players walk underneath freely)
	for _, side in { -1, 1 } do
		makePart(
			plot,
			`GatePost_{side}`,
			Vector3.new(1.1, 8.6, 1.1),
			originCF * CFrame.new(side * 5.6, 4.3, halfD),
			WOOD_DARK,
			Enum.Material.Wood
		)
		makePart(
			plot,
			`GateSnow_{side}`,
			Vector3.new(1.3, 0.45, 1.3),
			originCF * CFrame.new(side * 5.6, 8.8, halfD),
			SNOW_WHITE,
			Enum.Material.Plastic,
			false
		)
	end
	local signPost = makePart(
		plot,
		"OwnerSign",
		Vector3.new(11.6, 1.8, 0.8),
		originCF * CFrame.new(0, 7.6, halfD),
		WOOD_DARK,
		Enum.Material.Wood
	)
	addFloatingHeader(signPost, `PLOT #{plotIndex} • AVAILABLE`, GOLD_MAIN, 2.2, 16)

	-- Open pasture yard: no fixed pedestals! Monsters roam freely inside these local bounds.
	plot:SetAttribute("GateCF", originCF * CFrame.new(0, 0, halfD))
	plot:SetAttribute("OriginCF", originCF)
	plot:SetAttribute("RoamMinX", -halfW + 4.2)
	plot:SetAttribute("RoamMaxX", halfW - 4.2)
	plot:SetAttribute("RoamMinZ", -halfD + 4.0)
	plot:SetAttribute("RoamMaxZ", halfD - 4.0)
	plot:SetAttribute("FloorY", 0.05)
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("PlotRosterJson", "[]")

	-- Subtle voxel corner pasture accents (kept tight to corners so >92% of grass is wide open)
	for _, corner in
		{
			{ x = -halfW + 3.0, z = halfD - 2.6, col = GREEN_PINE },
			{ x = halfW - 3.0, z = halfD - 2.6, col = GREEN_PINE },
			{ x = -halfW + 3.0, z = -halfD + 3.0, col = GREEN_PINE_DARK },
			{ x = halfW - 3.0, z = -halfD + 3.0, col = GREEN_PINE_DARK },
		}
	do
		makePart(
			plot,
			"PastureBush",
			Vector3.new(2.4, 1.5, 2.4),
			originCF * CFrame.new(corner.x, 0.75, corner.z),
			corner.col,
			Enum.Material.Plastic,
			false
		)
		makePart(
			plot,
			"PastureBushSnow",
			Vector3.new(2.5, 0.35, 2.5),
			originCF * CFrame.new(corner.x, 1.65, corner.z),
			SNOW_WHITE,
			Enum.Material.Plastic,
			false
		)
	end

	local startSlots = BalanceConfig.PlotSlots.STARTING_SLOTS
	local firstSlotCost = BalanceConfig.GetSlotUpgradeCost(startSlots) or 0
	local upgSignOffset = CFrame.new(10.8, 0, halfD + 2.5)

	local slotUpgPad = makePart(
		plot,
		"SlotUpgradePad",
		Vector3.new(4.6, 0.45, 4.6),
		originCF * upgSignOffset * CFrame.new(0, 0.22, 1.8),
		GOLD_MAIN,
		Enum.Material.Neon,
		false,
		false
	)
	slotUpgPad:SetAttribute("PlotIndex", plotIndex)
	Board.mount(slotUpgPad, true)
	Board.update(slotUpgPad, `0 / {startSlots}`, firstSlotCost)

	local slotPrompt = Instance.new("ProximityPrompt")
	slotPrompt.Name = "UpgradePlotSlotsPrompt"
	slotPrompt.ActionText =
		`Upgrade +{BalanceConfig.PlotSlots.SLOTS_PER_UPGRADE} Slots ({NumberFormat.Cash(firstSlotCost)})`
	slotPrompt.ObjectText = `Plot Slots 0/{startSlots}`
	slotPrompt.HoldDuration = 0
	slotPrompt.MaxActivationDistance = 14
	slotPrompt.UIOffset = Vector2.new(0, 65)
	slotPrompt.Parent = slotUpgPad
	CollectionService:AddTag(slotUpgPad, "UpgradePlotSlotsStation")

	-- Outside the left gatepost, opposite slot upgrades. Back edge clears fence by 0.8 studs.
	WorldBuilderService.BuildTrainingStation(plot, plotIndex, originCF * CFrame.new(-15.5, 0, halfD + 9))
end

local function buildBiomeTransitionBridge(
	parent: Instance,
	currBiome: BiomesConfig.BiomeConfig,
	nextBiome: BiomesConfig.BiomeConfig
)
	local borderZ = BiomesConfig.GetBarrierZ(nextBiome)
	local y0 = nextBiome.CenterPosition.Y
	local halfX = nextBiome.BoundsSize.X * 0.5
	local bridgeFolder = Instance.new("Model")
	bridgeFolder.Name = `Transition_{currBiome.Id}_to_{nextBiome.Id}`
	bridgeFolder.Parent = parent

	-- Flat glowing biome threshold strip across the valley floor (keeps sightlines 100% open!)
	local strip = makePart(
		bridgeFolder,
		"BiomeBorderStrip",
		Vector3.new(nextBiome.BoundsSize.X - 6, 0.35, 3.2),
		CFrame.new(0, y0 + 0.12, borderZ),
		nextBiome.AccentColor,
		Enum.Material.Neon,
		false,
		false
	)
	strip.Transparency = 0.25
	strip.CastShadow = false
	strip.CanQuery = false
	strip.CanTouch = false

	-- Flanking themed gateway pillars tucked cleanly against the valley cliff walls
	for _, side in { -1, 1 } do
		local archX = side * (halfX - 4)
		makePart(
			bridgeFolder,
			`BorderPillar_{side}`,
			Vector3.new(6.5, 24, 6.5),
			CFrame.new(archX, y0 + 12, borderZ),
			nextBiome.WallColorB
		)
		makePart(
			bridgeFolder,
			`BorderBeacon_{side}`,
			Vector3.new(7.6, 3.0, 7.6),
			CFrame.new(archX, y0 + 25.2, borderZ),
			nextBiome.AccentColor,
			Enum.Material.Neon,
			false
		)
	end
end

local function makeDecorPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?,
	studs: boolean?
): Part
	local p = makePart(parent, name, size, cf, color, mat, false, studs)
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function buildVoxelPresent(parent: Instance, pos: Vector3, rng: Random, idx: number)
	local m = Instance.new("Model")
	m.Name = `ValleyPresent_{idx}`
	m.Parent = parent

	local boxColors = {
		RED_HOLIDAY,
		Color3.fromRGB(56, 178, 255),
		Color3.fromRGB(250, 204, 36),
		Color3.fromRGB(192, 96, 255),
	}
	local ribColors = { GOLD_MAIN, SNOW_WHITE, RED_HOLIDAY, Color3.fromRGB(125, 249, 255) }
	local col = boxColors[rng:NextInteger(1, #boxColors)]
	local rib = ribColors[rng:NextInteger(1, #ribColors)]
	local sz = rng:NextNumber(2.2, 3.4)
	local yaw = math.rad(rng:NextNumber(0, 90))
	local cf = CFrame.new(pos + Vector3.new(0, sz * 0.5, 0)) * CFrame.Angles(0, yaw, 0)

	makeDecorPart(m, "Box", Vector3.new(sz, sz, sz), cf, col)
	makeDecorPart(m, "RibbonX", Vector3.new(sz + 0.18, sz + 0.18, 0.45), cf, rib, Enum.Material.Neon, false)
	makeDecorPart(m, "RibbonZ", Vector3.new(0.45, sz + 0.18, sz + 0.18), cf, rib, Enum.Material.Neon, false)
	makeDecorPart(
		m,
		"Bow",
		Vector3.new(1.1, 0.65, 1.1),
		cf * CFrame.new(0, sz * 0.5 + 0.35, 0),
		rib,
		Enum.Material.Neon,
		false
	)
end

local function buildVoxelMushroom(parent: Instance, pos: Vector3, scale: number, capColor: Color3?, idx: number)
	local m = Instance.new("Model")
	m.Name = `ValleyMushroom_{idx}`
	m.Parent = parent

	local capCol = capColor or MUSHROOM_RED
	makeDecorPart(
		m,
		"Stem",
		Vector3.new(1.3, 2.2, 1.3) * scale,
		CFrame.new(pos + Vector3.new(0, 1.1 * scale, 0)),
		MUSHROOM_STEM
	)
	makeDecorPart(
		m,
		"CapBase",
		Vector3.new(3.4, 1.4, 3.4) * scale,
		CFrame.new(pos + Vector3.new(0, 2.6 * scale, 0)),
		capCol
	)
	makeDecorPart(
		m,
		"CapTop",
		Vector3.new(2.2, 0.9, 2.2) * scale,
		CFrame.new(pos + Vector3.new(0, 3.55 * scale, 0)),
		capCol
	)
	-- White voxel spots on mushroom cap
	for _, off in
		{
			Vector3.new(1.1, 2.9, 0.8),
			Vector3.new(-1.0, 2.9, -0.9),
			Vector3.new(0.4, 3.9, -0.4),
		}
	do
		makeDecorPart(
			m,
			"Spot",
			Vector3.new(0.55, 0.55, 0.55) * scale,
			CFrame.new(pos + off * scale),
			SNOW_WHITE,
			Enum.Material.Plastic,
			false
		)
	end
end

local function buildValleyFloorDecor(parent: Instance, biome: BiomesConfig.BiomeConfig, rng: Random)
	local decorFolder = Instance.new("Folder")
	decorFolder.Name = "FloorDecor"
	decorFolder.Parent = parent

	local entryZ = BiomesConfig.GetEntryZ(biome)
	local y0 = biome.CenterPosition.Y
	local halfX = biome.BoundsSize.X * 0.5
	local placed: { Vector3 } = {}

	local function isSpotClear(px: number, pz: number, minSpacing: number): boolean
		-- Keep doorway thresholds cleanly open so monsters never walk through trees!
		for _, door in biome.Doors do
			if (Vector3.new(px, y0, pz) - door.WorldPosition).Magnitude < 24 then
				return false
			end
		end
		for _, prev in placed do
			if (Vector3.new(px, 0, pz) - Vector3.new(prev.X, 0, prev.Z)).Magnitude < minSpacing then
				return false
			end
		end
		return true
	end

	-- 1. Place 8-10 biome-themed floor props (preferring outer third of valley floor so center sightlines stay clean)
	local propTarget = 9
	local attempts = 0
	local count = 0
	while count < propTarget and attempts < 80 do
		attempts += 1
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		-- Keep the central 88 studs and the approaches to every cave clear.
		local px = side * rng:NextNumber(50, halfX - 14)
		local along = rng:NextNumber(16, biome.BoundsSize.Z - 16)
		local pz = entryZ - along

		if isSpotClear(px, pz, 18) then
			count += 1
			local pos = Vector3.new(px, y0, pz)
			table.insert(placed, pos)

			if biome.Order == 1 then
				-- Starter Meadow: lush green & pink voxel trees, presents, and red-white mushrooms (Screenshots 1-3!)
				if count % 3 == 1 then
					Landmarks.Orchard(decorFolder, pos, rng:NextNumber(0.72, 0.97), false)
				elseif count % 3 == 2 then
					buildVoxelPresent(decorFolder, pos, rng, count)
					if rng:NextNumber() < 0.6 then
						buildVoxelPresent(
							decorFolder,
							pos + Vector3.new(rng:NextNumber(2.6, 3.8), 0, rng:NextNumber(-2.2, 2.2)),
							rng,
							count * 10 + 1
						)
					end
				else
					buildVoxelMushroom(decorFolder, pos, rng:NextNumber(0.85, 1.2), MUSHROOM_RED, count)
				end
			elseif biome.Order == 2 then
				-- Desert Canyon: voxel cacti, sandstone rocks, desert crates/presents
				if count % 2 == 1 then
					local h = rng:NextNumber(7, 11)
					makeDecorPart(
						decorFolder,
						`CactusTrunk_{count}`,
						Vector3.new(2.2, h, 2.2),
						CFrame.new(pos + Vector3.new(0, h * 0.5, 0)),
						Color3.fromRGB(64, 174, 72)
					)
					makeDecorPart(
						decorFolder,
						`CactusArmL_{count}`,
						Vector3.new(2.6, 1.6, 1.8),
						CFrame.new(pos + Vector3.new(-2.1, h * 0.58, 0)),
						Color3.fromRGB(64, 174, 72)
					)
					makeDecorPart(
						decorFolder,
						`CactusArmUp_{count}`,
						Vector3.new(1.6, 3.2, 1.8),
						CFrame.new(pos + Vector3.new(-3.0, h * 0.72, 0)),
						Color3.fromRGB(76, 192, 84)
					)
				else
					makeDecorPart(
						decorFolder,
						`SandRock_{count}`,
						Vector3.new(5.2, 3.0, 4.6),
						CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
						biome.WallColorA
					)
				end
			elseif biome.Order == 3 then
				-- Snow Peak: ice crystals, mini snow pines, holiday presents
				if count % 3 == 1 then
					makeDecorPart(
						decorFolder,
						`IceCrystal_{count}`,
						Vector3.new(3.0, 7.5, 3.0),
						CFrame.new(pos + Vector3.new(0, 3.75, 0)) * CFrame.Angles(0, math.rad(45), math.rad(8)),
						biome.AccentColor,
						Enum.Material.Ice
					)
				elseif count % 3 == 2 then
					buildVoxelPresent(decorFolder, pos, rng, count)
				else
					Landmarks.Orchard(decorFolder, pos, 0.82, false)
				end
			elseif biome.Order == 4 then
				-- Robot City: neon circuit bollards & holographic crates
				makeDecorPart(
					decorFolder,
					`CyberBase_{count}`,
					Vector3.new(3.6, 3.6, 3.6),
					CFrame.new(pos + Vector3.new(0, 1.8, 0)),
					biome.WallColorB,
					Enum.Material.Metal
				)
				makeDecorPart(
					decorFolder,
					`CyberGlow_{count}`,
					Vector3.new(3.9, 0.8, 3.9),
					CFrame.new(pos + Vector3.new(0, 3.2, 0)),
					if count % 2 == 0 then biome.FloorColorA else biome.AccentColor,
					Enum.Material.Neon,
					false
				)
			else
				-- Alien Planet: bioluminescent glowing mushrooms & alien crystals
				if count % 2 == 1 then
					buildVoxelMushroom(decorFolder, pos, rng:NextNumber(1.0, 1.45), biome.BannerColor, count)
				else
					makeDecorPart(
						decorFolder,
						`AlienCrystalFloor_{count}`,
						Vector3.new(2.8, 7.2, 2.8),
						CFrame.new(pos + Vector3.new(0, 3.6, 0)) * CFrame.Angles(0, math.rad(35), math.rad(-10)),
						biome.AccentColor,
						Enum.Material.Neon,
						false
					)
				end
			end
		end
	end
end

local function buildBiomeArchedDoorway(
	parent: Instance,
	biome: BiomesConfig.BiomeConfig,
	door: BiomesConfig.BiomeDoorConfig
)
	local dm = Instance.new("Model")
	dm.Name = `Doorway_{biome.Id}_{door.Index}`
	dm:SetAttribute("BiomeId", biome.Id)
	dm:SetAttribute("DoorIndex", door.Index)
	dm:SetAttribute("AlongDist", door.AlongDist)
	dm:SetAttribute("Side", door.Side)
	dm.Parent = parent
	CollectionService:AddTag(dm, "BiomeDoorway")

	local side = door.Side -- -1 West wall, +1 East wall
	local inward = -side -- points into arena
	local halfX = biome.BoundsSize.X * 0.5
	local wallFaceX = side * halfX
	local y0 = biome.CenterPosition.Y
	local doorZ = door.WorldPosition.Z
	local w = door.Width -- 18 studs along Z
	local h = door.Height -- 20 studs tall
	local halfW = w * 0.5
	local tunnelDepth = 20

	local darkVoid = Color3.fromRGB(7, 9, 16)
	-- Iconic stepped icy-blue / biome-tinted stone arch frame standing out against brown dirt cliffs
	local frameStone = if biome.Order == 1
		then Color3.fromRGB(142, 206, 248)
		elseif biome.Order == 2 then Color3.fromRGB(236, 172, 92)
		elseif biome.Order == 3 then Color3.fromRGB(168, 228, 255)
		elseif biome.Order == 4 then Color3.fromRGB(118, 134, 198)
		else Color3.fromRGB(122, 224, 212)
	local glowCol = biome.AccentColor

	-- 1. Dark recessed tunnel chamber behind the doorway (monsters spawn & despawn inside!)
	makePart(
		dm,
		"DarkBackWall",
		Vector3.new(2.5, h + 4, w + 6),
		CFrame.new(wallFaceX + side * (tunnelDepth + 1), y0 + h * 0.5, doorZ),
		darkVoid,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	for _, zSign in { -1, 1 } do
		makePart(
			dm,
			`DarkSideWall_{zSign}`,
			Vector3.new(tunnelDepth + 2, h + 2, 2),
			CFrame.new(wallFaceX + side * (tunnelDepth * 0.5), y0 + h * 0.5, doorZ + zSign * (halfW + 1.2)),
			darkVoid,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	makePart(
		dm,
		"DarkCeiling",
		Vector3.new(tunnelDepth + 2, 2.5, w + 4),
		CFrame.new(wallFaceX + side * (tunnelDepth * 0.5), y0 + h + 0.5, doorZ),
		darkVoid,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makePart(
		dm,
		"DarkFloor",
		Vector3.new(tunnelDepth + 4, 2, w + 4),
		CFrame.new(wallFaceX + side * (tunnelDepth * 0.5), y0 - 1, doorZ),
		darkVoid,
		Enum.Material.SmoothPlastic,
		false,
		false
	)

	if biome.Order >= 6 then
		return
	end
	-- 2. Chunky outer stone arch frame + crisp glowing Neon stepped arch outline!
	local straightH = h - 6.0
	for _, zSign in { -1, 1 } do
		local jambZ = doorZ + zSign * (halfW + 1.8)
		local glowZ = doorZ + zSign * (halfW - 0.55)
		-- Outer blocky stone pillar protruding cleanly into corridor
		makePart(
			dm,
			`ArchPillar_{zSign}`,
			Vector3.new(5.2, h + 3.6, 3.6),
			CFrame.new(wallFaceX + inward * 1.4, y0 + (h + 3.6) * 0.5, jambZ),
			frameStone
		)
		-- Solid upper spandrel blocks closing the arch corners cleanly (zero gap!)
		makePart(
			dm,
			`ArchSpandrelLower_{zSign}`,
			Vector3.new(5.2, 6.2, 3.4),
			CFrame.new(wallFaceX + inward * 1.4, y0 + straightH + 3.1, doorZ + zSign * (halfW - 1.5)),
			frameStone
		)
		makePart(
			dm,
			`ArchSpandrelUpper_{zSign}`,
			Vector3.new(5.2, 3.4, 3.2),
			CFrame.new(wallFaceX + inward * 1.4, y0 + h - 1.4, doorZ + zSign * (halfW - 4.4)),
			frameStone
		)
		-- Crisp glowing Neon vertical jamb strip
		makePart(
			dm,
			`DoorGlow_Jamb_{zSign}`,
			Vector3.new(1.6, straightH, 1.15),
			CFrame.new(wallFaceX + inward * 2.2, y0 + straightH * 0.5, glowZ),
			glowCol,
			Enum.Material.Neon,
			false,
			false
		)
		-- Crisp stepped voxel arch inner glow bars (lower step + upper step)
		makePart(
			dm,
			`DoorGlow_Corner_{zSign}`,
			Vector3.new(1.6, 3.0, 2.2),
			CFrame.new(wallFaceX + inward * 2.2, y0 + straightH + 1.2, doorZ + zSign * (halfW - 1.7)),
			glowCol,
			Enum.Material.Neon,
			false,
			false
		)
		makePart(
			dm,
			`DoorGlow_UpperCorner_{zSign}`,
			Vector3.new(1.6, 2.0, 3.0),
			CFrame.new(wallFaceX + inward * 2.2, y0 + h - 2.2, doorZ + zSign * (halfW - 4.2)),
			glowCol,
			Enum.Material.Neon,
			false,
			false
		)
	end

	-- Stepped stone lintel + crisp glowing crown arch span
	makePart(
		dm,
		"ArchCrownStone",
		Vector3.new(5.6, 3.8, w + 7.2),
		CFrame.new(wallFaceX + inward * 1.4, y0 + h + 2.2, doorZ),
		frameStone
	)
	local crownGlow = makePart(
		dm,
		"DoorGlow_Crown",
		Vector3.new(1.8, 1.4, w - 10.6),
		CFrame.new(wallFaceX + inward * 2.25, y0 + h - 0.7, doorZ),
		glowCol,
		Enum.Material.Neon,
		false,
		false
	)
	-- Refined glowing keystone diamond above arch center
	makePart(
		dm,
		"DoorGlow_Keystone",
		Vector3.new(2.2, 2.4, 2.4),
		CFrame.new(wallFaceX + inward * 2.5, y0 + h + 2.2, doorZ),
		glowCol,
		Enum.Material.Neon,
		false,
		false
	)
	-- Crisp glowing threshold bar on the arena floor right in front of the dark opening
	makePart(
		dm,
		"DoorGlow_Threshold",
		Vector3.new(1.6, 0.30, w - 0.8),
		CFrame.new(wallFaceX + inward * 1.8, y0 + 0.12, doorZ),
		glowCol,
		Enum.Material.Neon,
		false,
		false
	)

	local light = Instance.new("PointLight")
	light.Name = "DoorGlowLight"
	light.Color = glowCol
	light.Brightness = 0.65
	light.Range = 19
	light.Shadows = false
	light.Parent = crownGlow

	dm.PrimaryPart = crownGlow
end

local function buildBiomeSideWallsAndDoors(bm: Instance, biome: BiomesConfig.BiomeConfig)
	local entry = BiomesConfig.GetEntryZ(biome)
	local y = biome.CenterPosition.Y
	for _, side in { -1, 1 } do
		local x = side * (biome.BoundsSize.X / 2 + 12)
		-- Cut solid walls around the spawn tunnels. The upper two studs are the coloured rim.
		local function span(a: number, b: number, bottom: number)
			if b <= a then
				return
			end
			local n = math.ceil((b - a) / 14)
			local width = (b - a) / n
			local height = (34 - bottom) / 3
			for col = 1, n do
				local along = a + (col - 0.5) * width
				local colors = Landmarks.Colors(biome.Order)
				for row = 0, 2 do
					makePart(
						bm,
						"Cliff",
						Vector3.new(24, height, width),
						CFrame.new(x, y + bottom + (row + 0.5) * height, entry - along),
						colors[3 + (row + col) % 2],
						Enum.Material.SmoothPlastic,
						true,
						false
					)
				end
			end
		end
		local doors: { BiomesConfig.BiomeDoorConfig } = {}
		for _, door in biome.Doors do
			if door.Side == side then
				table.insert(doors, door)
			end
		end
		table.sort(doors, function(a: BiomesConfig.BiomeDoorConfig, b: BiomesConfig.BiomeDoorConfig)
			return a.AlongDist < b.AlongDist
		end)
		local cursor = 0
		for _, door in doors do
			local left = door.AlongDist - door.Width / 2
			local right = left + door.Width
			span(cursor, left, 0)
			span(left, right, door.Height)
			buildBiomeArchedDoorway(bm, biome, door)
			cursor = right
		end
		span(cursor, biome.BoundsSize.Z, 0)
	end
end

local function buildBiomesAndWaypoints()
	local biomesFolder = Workspace:FindFirstChild("Biomes")
	if biomesFolder then
		biomesFolder:Destroy()
	end
	biomesFolder = Instance.new("Folder")
	biomesFolder.Name = "Biomes"
	biomesFolder.Parent = Workspace

	local wpFolder = Workspace:FindFirstChild("BiomeWaypoints")
	if wpFolder then
		wpFolder:Destroy()
	end
	wpFolder = Instance.new("Folder")
	wpFolder.Name = "BiomeWaypoints"
	wpFolder.Parent = Workspace

	local rng = Random.new(202612)

	-- Continuous connected valley canyon below the cliff-top lobby terrace
	for bIdx, biome in BiomesConfig.List do
		local bm = Instance.new("Folder")
		bm.Name = biome.Id
		bm.Parent = biomesFolder

		local nextBiome = if bIdx < #BiomesConfig.List then BiomesConfig.List[bIdx + 1] else nil

		local c = biome.CenterPosition
		local sz = biome.BoundsSize
		makePart(
			bm,
			"ValleyFloor",
			Vector3.new(sz.X, 8, sz.Z),
			CFrame.new(c.X, c.Y - 4, c.Z),
			Landmarks.Colors(biome.Order)[1],
			Enum.Material.SmoothPlastic,
			true,
			false
		)
		Landmarks.Checkers(bm, biome)
		buildBiomeSideWallsAndDoors(bm, biome)
		Landmarks.Valley(bm, biome)

		-- Sparse biome-themed valley floor decor (trees, presents, mushrooms, etc. — CanQuery=false)
		if biome.Order <= 5 then
			buildValleyFloorDecor(bm, biome, rng)
		end

		-- Northern backstop cliff at the end of the last biome
		if bIdx == #BiomesConfig.List then
			local endZ = c.Z - sz.Z * 0.5 - 8
			makePart(
				bm,
				"NorthEndCliff",
				Vector3.new(sz.X + 112, 68, 16),
				CFrame.new(0, c.Y + 34, endZ),
				Landmarks.Colors(biome.Order)[4],
				Enum.Material.SmoothPlastic,
				true,
				false
			)
			if biome.Order <= 5 then
				Landmarks.Summit(bm, biome)
			end
		end

		-- Build transition bridge/ramp between this biome and the next biome
		if nextBiome then
			buildBiomeTransitionBridge(bm, biome, nextBiome)
		end

		-- Subtle floating biome name marker high above center
		local beacon = makePart(
			bm,
			"BiomeBeacon",
			Vector3.new(4, 4, 4),
			CFrame.new(c + Vector3.new(0, 48, 0)),
			biome.AccentColor,
			Enum.Material.Neon,
			false,
			false
		)
		beacon.Transparency = 1
		beacon.CanQuery = false
		beacon.CanTouch = false
		addFloatingHeader(beacon, string.upper(biome.Name), biome.BannerColor, 2, 30)

		-- Exact Waypoint Part in workspace.BiomeWaypoints (Biome_1 .. Biome_N), centered in open starting zone
		local entryZ = BiomesConfig.GetEntryZ(biome)
		local wp = Instance.new("Part")
		wp.Name = biome.WaypointName
		wp.Size = Vector3.new(6, 2, 6)
		wp.CFrame = CFrame.new(Vector3.new(c.X, c.Y + BiomesConfig.HoverAltitudeOffset, entryZ - 56))
		wp.Anchored = true
		wp.CanCollide = false
		wp.CanQuery = false
		wp.CanTouch = false
		wp.Transparency = 1
		wp:SetAttribute("BiomeId", biome.Id)
		wp:SetAttribute("Order", biome.Order)
		wp:SetAttribute("BiomeName", biome.Name)
		wp.Parent = wpFolder

		task.wait() -- Yield cleanly per biome so Studio stays responsive
	end
end

local function buildLobbyDirtPerimeter(lobby: Instance)
	local perim = Instance.new("Model")
	perim.Name = "LobbyDirtPerimeter"
	perim.Parent = lobby

	-- Local -Z points into the plaza. Keep the first tier flush with the
	-- existing playable boundary so the east-wall scoreboards remain visible.
	local function ridge(base: CFrame, length: number, count: number)
		local span = length / count
		for i = 1, count do
			local column = base * CFrame.new((i - (count + 1) / 2) * span, 0, 0)
			for tier = 1, 3 do
				local h = 14 + 6 * (tier - 1) + ((i + tier) % 2) * 2
				local frame = column * CFrame.new(0, 0, 6 + 12 * (tier - 1))
				local grass = if (i + tier) % 2 == 0 then GRASS_A else GRASS_B
				local dirt = if i % 2 == 0 then DIRT_A else DIRT_B
				makePart(perim, "Bluff", Vector3.new(span, h, 12), frame * CFrame.new(0, h / 2, 0), dirt)
				ornament(perim, "Ochre", Vector3.new(span, 2, 0.6), frame * CFrame.new(0, h - 6, -6), WOOD_MAIN)
				makePart(perim, "Turf", Vector3.new(span, 2, 14.6), frame * CFrame.new(0, h + 1, 0), grass)
				ornament(
					perim,
					"Sod",
					Vector3.new(span * 0.38, 3, 1.5),
					frame * CFrame.new(if i % 2 == 0 then 3 else -3, h - 1.35, -6.45),
					grass
				)
				if tier == 2 and i % 3 == 1 then
					Landmarks.Orchard(perim, (frame * CFrame.new(0, h + 2, 0)).Position, 0.86, false)
				elseif tier == 3 and i % 2 == 0 then
					Landmarks.Orchard(perim, (frame * CFrame.new(0, h + 2, 0)).Position, 1.18, i % 4 == 0)
				end
			end
		end
	end
	for _, side in { -1, 1 } do
		ridge(CFrame.new(side * 83, 0, 47) * CFrame.Angles(0, side * math.pi / 2, 0), 222, 11)
	end
	ridge(CFrame.new(0, 0, 158), 238, 12)
end

local function buildMapBoundaries()
	local existing = Workspace:FindFirstChild("MapBoundaries")
	if existing then
		existing:Destroy()
	end
	local bounds = Instance.new("Folder")
	bounds.Name = "MapBoundaries"
	bounds.Parent = Workspace

	local wallThick = 24
	local wallHeight = 420 -- Spans Y = -60 .. +360 (impossible to jump or fly over)
	local wallCenterY = 150

	local function makeInvisibleWall(name: string, size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = false -- Do not block client mouse raycasts onto monsters
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = bounds
		return p
	end

	-- 1. South Wall (flush with South dirt perimeter wall inner face at Z = +158)
	makeInvisibleWall("Wall_South", Vector3.new(230, wallHeight, wallThick), Vector3.new(0, wallCenterY, 170))

	local last = BiomesConfig.List[#BiomesConfig.List]
	local northZ = last.CenterPosition.Z - last.BoundsSize.Z / 2 - 24
	makeInvisibleWall("Wall_North", Vector3.new(400, wallHeight, wallThick), Vector3.new(0, wallCenterY, northZ))

	-- 3. Tightened Lobby West & East Walls (flush with West/East dirt perimeter inner faces at X = ±83, Z = -64..+166)
	makeInvisibleWall("Wall_LobbyWest", Vector3.new(wallThick, wallHeight, 250), Vector3.new(-95, wallCenterY, 51))
	makeInvisibleWall("Wall_LobbyEast", Vector3.new(wallThick, wallHeight, 250), Vector3.new(95, wallCenterY, 51))

	-- 4. Lobby-to-Valley Shoulder Walls (seal snug north shoulders |X| = 80..107, zero gap with CliffSafetyRail!)
	makeInvisibleWall("Wall_ShoulderWest", Vector3.new(28, wallHeight, wallThick), Vector3.new(-93, wallCenterY, -67))
	makeInvisibleWall("Wall_ShoulderEast", Vector3.new(28, wallHeight, wallThick), Vector3.new(93, wallCenterY, -67))

	-- 5. Corridor walls outside the terraces
	local corrLen = -64 - northZ + 6
	local corrCenterZ = (northZ - 64) / 2
	makeInvisibleWall(
		"Wall_CorridorWest",
		Vector3.new(wallThick, wallHeight, corrLen),
		Vector3.new(-142, wallCenterY, corrCenterZ)
	)
	makeInvisibleWall(
		"Wall_CorridorEast",
		Vector3.new(wallThick, wallHeight, corrLen),
		Vector3.new(142, wallCenterY, corrCenterZ)
	)

	-- 6. High Invisible Ceiling so nobody can fling/fly over the walls
	makeInvisibleWall("Wall_Ceiling", Vector3.new(420, 16, 1520), Vector3.new(0, 368, -560))

	-- 7. Safety Kill-Plane well below the valley floor (Y = -100, valley floor is Y = -36)
	local killPlane = Instance.new("Part")
	killPlane.Name = "KillPlane"
	killPlane.Size = Vector3.new(900, 10, 2200)
	killPlane.CFrame = CFrame.new(0, -100, -560)
	killPlane.Anchored = true
	killPlane.CanCollide = false
	killPlane.CanQuery = false
	killPlane.CanTouch = true
	killPlane.CastShadow = false
	killPlane.Transparency = 1
	killPlane.Parent = bounds
end

local function buildLobbyLeaderboardBoard(
	parent: Instance,
	modelName: string,
	titleText: string,
	subtitleText: string,
	accentColor: Color3,
	cf: CFrame
)
	local m = Instance.new("Model")
	m.Name = modelName
	m.Parent = parent

	-- Wall-mount iron brackets anchoring the board flush into the lobby wall behind it
	for _, bx in { -4.6, 4.6 } do
		for _, by in { 3.2, 11.8 } do
			makePart(
				m,
				`WallBracket_{bx}_{by}`,
				Vector3.new(1.0, 0.9, 1.4),
				cf * CFrame.new(bx, by, 0.9),
				Color3.fromRGB(48, 56, 74),
				Enum.Material.Metal
			)
		end
	end

	-- Dark navy main board frame (#12162B) mounted cleanly on the wall (Y = 1.9 .. 13.3)
	makePart(m, "BoardFrame", Vector3.new(11.6, 11.4, 1.2), cf * CFrame.new(0, 7.6, 0), Color3.fromRGB(18, 22, 43))
	-- Gilded trim and enamel corner stones
	for _, x in { -6, 6 } do
		for _, y in { 1.65, 13.55 } do
			ornament(
				m,
				"Gem",
				Vector3.new(1.05, 1.05, 0.5),
				cf * CFrame.new(x, y, -1) * CFrame.Angles(0, 0, math.pi / 4),
				accentColor,
				true
			)
		end
	end
	makePart(m, "LeftPillar", Vector3.new(0.7, 11.8, 1.5), cf * CFrame.new(-6.0, 7.6, -0.05), GOLD_MAIN)
	makePart(m, "RightPillar", Vector3.new(0.7, 11.8, 1.5), cf * CFrame.new(6.0, 7.6, -0.05), GOLD_MAIN)
	-- Top & bottom accent trim beams
	makePart(m, "TopBeam", Vector3.new(12.8, 0.85, 1.7), cf * CFrame.new(0, 13.55, -0.05), GOLD_MAIN)
	makePart(
		m,
		"BottomBeam",
		Vector3.new(12.8, 0.7, 1.7),
		cf * CFrame.new(0, 1.65, -0.05),
		GOLD_MAIN,
		Enum.Material.Plastic,
		true,
		false
	)

	-- Front display screen with SurfaceGui
	local screen = makePart(
		m,
		"Screen",
		Vector3.new(10.8, 10.6, 0.2),
		cf * CFrame.new(0, 7.6, -0.65),
		Color3.fromRGB(14, 18, 36),
		Enum.Material.SmoothPlastic,
		false,
		false
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "LeaderboardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = screen

	local bg = Instance.new("Frame")
	bg.Name = "Root"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 96)
	header.BackgroundColor3 = accentColor
	header.BorderSizePixel = 0
	header.Parent = bg

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.fromScale(0.94, 0.56)
	titleLbl.Position = UDim2.fromScale(0.5, 0.08)
	titleLbl.AnchorPoint = Vector2.new(0.5, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.FredokaOne
	titleLbl.Text = titleText
	titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLbl.TextScaled = true
	titleLbl.Parent = header
	local tStroke = Instance.new("UIStroke")
	tStroke.Color = Color3.fromRGB(16, 20, 36)
	tStroke.Thickness = 3.5
	tStroke.Parent = titleLbl

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "Subtitle"
	subLbl.Size = UDim2.fromScale(0.94, 0.30)
	subLbl.Position = UDim2.fromScale(0.5, 0.66)
	subLbl.AnchorPoint = Vector2.new(0.5, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.FredokaOne
	subLbl.Text = subtitleText
	subLbl.TextColor3 = Color3.fromRGB(240, 246, 255)
	subLbl.TextScaled = true
	subLbl.Parent = header
	local sStroke = Instance.new("UIStroke")
	sStroke.Color = Color3.fromRGB(16, 20, 36)
	sStroke.Thickness = 2
	sStroke.Parent = subLbl

	local rowsContainer = Instance.new("Frame")
	rowsContainer.Name = "RowsContainer"
	rowsContainer.Size = UDim2.new(1, -24, 1, -112)
	rowsContainer.Position = UDim2.fromOffset(12, 104)
	rowsContainer.BackgroundTransparency = 1
	rowsContainer.Parent = bg

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = rowsContainer
end

local function buildLobbyLeaderboards(lobby: Instance)
	local lbFolder = Instance.new("Folder")
	lbFolder.Name = "Leaderboards"
	lbFolder.Parent = lobby

	-- 3 wall-mounted leaderboards on the East perimeter wall of the Final Lobby (Market Hub Plaza),
	-- flush against X = +83 facing West (-X) toward the plaza so the central promenade stays completely open.
	local wallX = 82.2
	local faceWest = CFrame.Angles(0, math.rad(90), 0)
	buildLobbyLeaderboardBoard(
		lbFolder,
		"MostMonstersBoard",
		"MOST MONSTERS",
		"TOP COLLECTORS",
		Color3.fromRGB(56, 189, 248),
		CFrame.new(wallX, 0, 151) * faceWest
	)
	buildLobbyLeaderboardBoard(
		lbFolder,
		"TopMoneyBoard",
		"TOP MONEY",
		"RICHEST HUNTERS",
		Color3.fromRGB(32, 206, 109),
		CFrame.new(wallX, 0, 137) * faceWest
	)
	buildLobbyLeaderboardBoard(
		lbFolder,
		"LuckiestMonsterBoard",
		"LUCKIEST MONSTER",
		"BEST MULTIPLIER",
		Color3.fromRGB(192, 132, 252),
		CFrame.new(wallX, 0, 123) * faceWest
	)
end

local WORLD_VERSION = 20

function WorldBuilderService:BuildWorld(forceRebuild: boolean?)
	local existingLobby = Workspace:FindFirstChild("Lobby")
	local existingWaypoints = Workspace:FindFirstChild("BiomeWaypoints")
	if
		not forceRebuild
		and existingLobby
		and existingWaypoints
		and existingLobby:GetAttribute("WorldVersion") == WORLD_VERSION
	then
		configureLighting()
		local stalls = existingLobby:FindFirstChild("MarketStalls")
		if stalls then
			MarketVendors.Populate(stalls)
		end
		if not Workspace:FindFirstChild("ActiveMonsterSpawns") then
			local sp = Instance.new("Folder")
			sp.Name = "ActiveMonsterSpawns"
			sp.Parent = Workspace
		end
		return
	end

	configureLighting()

	-- Remove legacy / previous world folders cleanly
	for _, n in { "Phase1TestFloor", "Phase1Spawn", "Lobby", "ActiveMonsters", "ActiveMonsterSpawns" } do
		local old = Workspace:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end

	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby:SetAttribute("WorldVersion", WORLD_VERSION)
	lobby.Parent = Workspace

	local spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "ActiveMonsterSpawns"
	spawnFolder.Parent = Workspace

	-- 1. Tightened Elevated Cliff-Top Lobby Terrace (Y = 0) fitting snugly around the 6 plots & End-of-Lobby Hub
	makePart(lobby, "LobbyFoundation", Vector3.new(186, 36, 222), CFrame.new(0, -18.5, 55), DIRT_B)
	makePart(lobby, "OuterGrassBase", Vector3.new(186, 1, 222), CFrame.new(0, -1, 55), GRASS_B)

	-- Vibrant checkerboard green voxel deck covering the tightened lobby (X: -92..+92, Z: -56..+160)
	local lobbyTile = 8
	for ix = -11, 11 do
		for iz = 0, 26 do
			local px = ix * lobbyTile
			local pz = -56 + (iz + 0.5) * lobbyTile
			makePart(
				lobby,
				`LobbyGrass_{ix}_{iz}`,
				Vector3.new(lobbyTile, 0.9, lobbyTile),
				CFrame.new(px, -0.5, pz),
				if (ix + iz) % 2 == 0 then GRASS_A else GRASS_B,
				Enum.Material.SmoothPlastic,
				true,
				false
			)
		end
	end

	-- Snug cliff-top shoulders beside the glowing orange strip (Z = -64..-56, |X| = 80..93)
	for _, side in { -1, 1 } do
		makePart(lobby, `CliffShoulder_{side}`, Vector3.new(13, 36, 8), CFrame.new(side * 86.5, -18.5, -60), DIRT_A)
		makePart(
			lobby,
			`CliffShoulderGrass_{side}`,
			Vector3.new(13, 1.2, 8),
			CFrame.new(side * 86.5, -0.52, -60),
			GRASS_A
		)
	end

	-- Main SpawnLocation facing north toward the glowing orange Hunting Zone & valley (-Z)
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "LobbySpawn"
	spawnLoc.Size = Vector3.new(12, 1, 12)
	spawnLoc.CFrame = CFrame.new(0, 0.1, 18)
	spawnLoc.Anchored = true
	spawnLoc.Color = GOLD_MAIN
	spawnLoc.Transparency = 1
	spawnLoc.Duration = 0
	spawnLoc.Parent = lobby
	Landmarks.Promenade(lobby)

	-- 2. Walk-in hunting deck
	buildHuntingZoneEdge(lobby)

	-- 2b. Tightened dirt-colored perimeter walls around the farm/lobby terrace edges
	buildLobbyDirtPerimeter(lobby)

	-- 3. 6 Player Plots flanking the central promenade (3 West, 3 East)
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = lobby

	-- Local +Z is the plot entrance (gate gap, OwnerSign, SlotUpgradePad), so yaw = 90 maps +Z -> +X (East, toward walkway)
	-- for West plots and yaw = -90 maps +Z -> -X (West, toward walkway) for East plots.
	local plotPositions = {
		{ pos = Vector3.new(-44, 0, -14), yaw = 90 },
		{ pos = Vector3.new(44, 0, -14), yaw = -90 },
		{ pos = Vector3.new(-44, 0, 40), yaw = 90 },
		{ pos = Vector3.new(44, 0, 40), yaw = -90 },
		{ pos = Vector3.new(-44, 0, 94), yaw = 90 },
		{ pos = Vector3.new(44, 0, 94), yaw = -90 },
	}
	for i, spec in plotPositions do
		buildPlayerPlot(plotsFolder, i, spec.pos, spec.yaw)
	end

	-- 4. End-of-Lobby Market Hub Plaza (South end of promenade, Z = 124..158, facing North)
	buildLobbyLeaderboards(lobby)

	local hubPlaza = Instance.new("Model")
	hubPlaza.Name = "LobbyMarketPlaza"
	hubPlaza.Parent = lobby
	local plazaTile = 8
	for ix = -7, 7 do
		for iz = 0, 2 do
			local px = ix * plazaTile
			local pz = 126 + iz * plazaTile
			makePart(
				hubPlaza,
				`PlazaStone_{ix}_{iz}`,
				Vector3.new(plazaTile - 0.15, 0.35, plazaTile - 0.15),
				CFrame.new(px, -0.02, pz),
				if (ix + iz) % 2 == 0 then STONE_A else STONE_B
			)
		end
	end
	-- Gold trim edging the north lip of the Market Hub Plaza
	makePart(
		hubPlaza,
		"PlazaNorthTrim",
		Vector3.new(120, 0.3, 0.9),
		CFrame.new(0, 0.05, 121.8),
		GOLD_MAIN,
		Enum.Material.Neon,
		false,
		false
	)

	-- Market Stalls aligned cleanly at the End of the Lobby (Monster Index | Weapon Shop | Monster Buyer NPC)
	local stallsFolder = Instance.new("Folder")
	stallsFolder.Name = "MarketStalls"
	stallsFolder.Parent = lobby
	buildMarketStall(
		stallsFolder,
		"IndexStall",
		"MONSTER INDEX",
		Color3.fromRGB(96, 208, 255),
		CFrame.new(-46, 0, 148) * CFrame.Angles(0, math.rad(180), 0),
		"OpenIndexStation",
		AssetsConfig.Icons.index or AssetsConfig.Icons.biome_card_starter_meadow,
		"DISCOVER & CLAIM TRAILS"
	)
	buildWeaponShopStall(stallsFolder, CFrame.new(0, 0, 148) * CFrame.Angles(0, math.rad(180), 0))
	buildMonsterBuyerStall(stallsFolder, CFrame.new(46, 0, 148) * CFrame.Angles(0, math.rad(180), 0))
	buildFrostMachine(stallsFolder, CFrame.new(27, 0, 148) * CFrame.Angles(0, math.pi, 0))
	-- Blizzard Exchange Stall (always open, wooden snow-roofed stall with snowman NPC & ice crystal jars)
	do
		local stall = Instance.new("Model")
		stall.Name = "BlizzardExchangeStall"
		local cf = CFrame.new(-27, 0, 148) * CFrame.Angles(0, math.rad(180), 0)
		local woodDark = Color3.fromRGB(108, 70, 40)
		local woodMid = Color3.fromRGB(138, 92, 54)
		local snowWhite = Color3.fromRGB(240, 248, 255)
		local iceCyan = Color3.fromRGB(95, 232, 255)

		local function sp(
			name: string,
			size: Vector3,
			localCF: CFrame,
			col: Color3,
			mat: Enum.Material?,
			trans: number?
		): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = cf * localCF
			p.Color = col
			p.Material = mat or Enum.Material.SmoothPlastic
			p.Transparency = trans or 0
			p.Anchored = true
			p.CanCollide = (trans or 0) < 0.8
			p.Parent = stall
			return p
		end

		-- Base platform & wooden counter
		local base = sp("Base", Vector3.new(18, 1, 12), CFrame.new(0, 0.5, 0), woodDark, Enum.Material.WoodPlanks)
		stall.PrimaryPart = base
		sp("Counter", Vector3.new(16, 3.6, 3), CFrame.new(0, 2.8, 3.8), woodMid, Enum.Material.WoodPlanks)
		sp("CounterTop", Vector3.new(16.6, 0.5, 3.6), CFrame.new(0, 4.85, 3.8), woodDark, Enum.Material.Wood)
		sp("BackWall", Vector3.new(16, 10, 1.2), CFrame.new(0, 6, -5.2), woodDark, Enum.Material.WoodPlanks)

		-- 4 Corner Posts
		for _, sx in { -7.2, 7.2 } do
			for _, sz in { -4.4, 4.4 } do
				sp("Post", Vector3.new(1.2, 10.5, 1.2), CFrame.new(sx, 6.2, sz), woodDark, Enum.Material.Wood)
			end
		end

		-- Snow-covered roof + icicle trim
		sp("RoofWood", Vector3.new(19.5, 1.2, 13.5), CFrame.new(0, 11.8, 0), woodDark, Enum.Material.Wood)
		sp("RoofSnow", Vector3.new(20.0, 1.0, 14.0), CFrame.new(0, 12.8, 0), snowWhite, Enum.Material.Snow)
		for i = -3, 3 do
			sp(
				"Icicle",
				Vector3.new(0.45, 1.8 + (i % 2) * 0.6, 0.45),
				CFrame.new(i * 2.6, 10.8, 6.4),
				iceCyan,
				Enum.Material.Neon,
				0.25
			)
		end

		-- Glowing "BLIZZARD EXCHANGE" Signboard
		local signBoard = sp(
			"SignBoard",
			Vector3.new(14, 3.8, 0.8),
			CFrame.new(0, 14.8, 5.4),
			Color3.fromRGB(24, 52, 92),
			Enum.Material.SmoothPlastic
		)
		sp("SignTrim", Vector3.new(14.6, 4.4, 0.5), CFrame.new(0, 14.8, 5.2), iceCyan, Enum.Material.Neon, 0.15)
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Back
		sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sgui.PixelsPerStud = 30
		sgui.Parent = signBoard
		local slbl = Instance.new("TextLabel")
		slbl.Size = UDim2.fromScale(1, 1)
		slbl.BackgroundTransparency = 1
		slbl.Font = Enum.Font.FredokaOne
		slbl.Text = "❄ BLIZZARD EXCHANGE ❄"
		slbl.TextColor3 = Color3.fromRGB(235, 250, 255)
		slbl.TextScaled = true
		slbl.Parent = sgui
		local sstroke = Instance.new("UIStroke")
		sstroke.Color = Color3.fromRGB(10, 24, 48)
		sstroke.Thickness = 4
		sstroke.Parent = slbl

		-- Glowing Ice Crystal Jars on the counter
		for _, cx in { -5.2, -3.6, 4.4 } do
			sp("IceCrystal", Vector3.new(1.1, 1.5, 1.1), CFrame.new(cx, 5.85, 3.8), iceCyan, Enum.Material.Neon, 0.1)
		end

		-- Glowing approach pad + ProximityPrompt
		local trigger =
			sp("ExchangeTrigger", Vector3.new(10, 0.3, 6), CFrame.new(0, 0.2, 8.6), iceCyan, Enum.Material.Neon, 0.45)
		trigger.CanCollide = false
		CollectionService:AddTag(trigger, "OpenBlizzardExchangeStation")

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "OpenBlizzardExchangePrompt"
		prompt.ActionText = "Blizzard Exchange"
		prompt.ObjectText = "❄ Spend Blizzard Gems"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = trigger

		stall.Parent = stallsFolder
	end
	MarketVendors.Populate(stallsFolder)

	-- 5. Festive Christmas Trees, Lampposts, Snowmen & Voxel Clouds (tightened to fit new perimeter)
	local deco = Instance.new("Folder")
	deco.Name = "Decorations"
	deco.Parent = lobby

	for _, lampPos in
		{
			Vector3.new(-10, 0, -35),
			Vector3.new(10, 0, 7),
			Vector3.new(-10, 0, 19),
			Vector3.new(10, 0, 61),
			Vector3.new(-10, 0, 73),
			Vector3.new(10, 0, 115),
			Vector3.new(-58, 0, 125),
			Vector3.new(58, 0, 125),
		}
	do
		buildCandyLamppost(deco, lampPos)
	end

	for _, treePos in
		{
			Vector3.new(-74, 0, 12),
			Vector3.new(74, 0, 12),
			Vector3.new(-74, 0, 66),
			Vector3.new(74, 0, 66),
			Vector3.new(-72, 0, 144),
			Vector3.new(72, 0, 110),
		}
	do
		Landmarks.Orchard(deco, treePos, 1.08, treePos.Z == 66)
	end

	buildSnowman(deco, Vector3.new(-64, 0, 136), 145)
	buildSnowman(deco, Vector3.new(68, 0, 114), -145)

	-- 6. Build all Biomes & workspace.BiomeWaypoints (Biome_1..Biome_N)
	buildBiomesAndWaypoints()

	-- 7. Enclose entire map with thick invisible CanCollide walls + safety kill-plane below
	buildMapBoundaries()
end

function WorldBuilderService:Init()
	self:BuildWorld()
end

function WorldBuilderService:Start()
	-- Ensure MapBoundaries exist even if world was cached
	if not Workspace:FindFirstChild("MapBoundaries") then
		buildMapBoundaries()
	end

	-- Bind safety KillPlane Touched + periodic Y-floor watchdog in case of fast-fall tunneling
	local bounds = Workspace:FindFirstChild("MapBoundaries")
	local killPlane = bounds and bounds:FindFirstChild("KillPlane")
	if killPlane and killPlane:IsA("BasePart") then
		killPlane.Touched:Connect(function(hit: BasePart)
			local char = hit.Parent
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				hum.Health = 0
			end
		end)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if root and root:IsA("BasePart") and hum and hum.Health > 0 and root.Position.Y < -90 then
					hum.Health = 0
				end
			end
		end
	end)
end

return WorldBuilderService
