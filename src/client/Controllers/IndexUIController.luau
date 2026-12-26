--!strict

-- World collection, missing species, and legendary or higher species.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local Balance = require(Config:WaitForChild("Balance"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local MonsterFactory = require(Shared:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))
local Maid = require(Shared:WaitForChild("Maid"))

local Art = require(script.Parent.Parent.Modules.WinterArt)
local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

local IndexUIController = {
	Name = "IndexUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local modalRoot: Frame? = nil
local progressFill: Frame? = nil
local progressLbl: TextLabel? = nil
local collection: ScrollingFrame?
local category = "World"
local filters: { [string]: TextButton } = {}
-- Detail panel refs
local detailNameBanner: Frame? = nil
local detailNameLbl: TextLabel? = nil
local detailRarityPill: Frame? = nil
local detailRarityLbl: TextLabel? = nil
local detailRaysHolder: Frame? = nil
local detailGlowImg: ImageLabel? = nil
local detailVP: ViewportFrame? = nil
local detailStatIncome: TextLabel? = nil
local detailStatCaught: TextLabel? = nil
local detailStatBest: TextLabel? = nil
local detailStatRange: TextLabel? = nil
local trailRewardIconImg: ImageLabel? = nil
local trailNameLbl: TextLabel? = nil
local trailBonusLbl: TextLabel? = nil
local trailActionBtn: TextButton? = nil
local trailActionTitle: TextLabel? = nil

-- Animated 3D Viewport targets
local rotatingDetailModel: Model? = nil
local rotatingDetailBaseCF: CFrame = CFrame.identity
local selectedBiomeId = BiomesConfig.List[1].Id
local selectedSpeciesId: string? = nil

local BIOME_TRAIL_ICON_KEYS: { [string]: string } = {
	starter_meadow = "trail_starter_meadow",
	desert_canyon = "trail_desert_canyon",
	snow_peak = "trail_snow_peak",
	robot_city = "trail_robot_city",
	alien_planet = "trail_alien_planet",
}

type BiomeCardPalette = {
	SkyTop: Color3,
	SkyMid: Color3,
	SkyBot: Color3,
	Accent: Color3,
	OrbColor: Color3,
	OrbPos: UDim2,
	OrbSize: number,
	RimColor: Color3,
}

local BIOME_CARD_PALETTES: { [string]: BiomeCardPalette } = {
	starter_meadow = {
		SkyTop = Color3.fromRGB(56, 178, 255),
		SkyMid = Color3.fromRGB(168, 232, 255),
		SkyBot = Color3.fromRGB(48, 152, 68),
		Accent = Color3.fromRGB(108, 236, 98),
		OrbColor = Color3.fromRGB(255, 234, 118),
		OrbPos = UDim2.fromScale(0.80, 0.24),
		OrbSize = 26,
		RimColor = Color3.fromRGB(132, 245, 118),
	},
	desert_canyon = {
		SkyTop = Color3.fromRGB(242, 118, 42),
		SkyMid = Color3.fromRGB(255, 206, 112),
		SkyBot = Color3.fromRGB(168, 72, 34),
		Accent = Color3.fromRGB(255, 196, 68),
		OrbColor = Color3.fromRGB(255, 244, 168),
		OrbPos = UDim2.fromScale(0.76, 0.25),
		OrbSize = 32,
		RimColor = Color3.fromRGB(255, 190, 74),
	},
	snow_peak = {
		SkyTop = Color3.fromRGB(28, 86, 178),
		SkyMid = Color3.fromRGB(134, 224, 255),
		SkyBot = Color3.fromRGB(32, 84, 134),
		Accent = Color3.fromRGB(142, 242, 255),
		OrbColor = Color3.fromRGB(224, 252, 255),
		OrbPos = UDim2.fromScale(0.24, 0.24),
		OrbSize = 24,
		RimColor = Color3.fromRGB(146, 236, 255),
	},
	robot_city = {
		SkyTop = Color3.fromRGB(18, 28, 72),
		SkyMid = Color3.fromRGB(48, 86, 164),
		SkyBot = Color3.fromRGB(14, 20, 46),
		Accent = Color3.fromRGB(64, 232, 255),
		OrbColor = Color3.fromRGB(92, 244, 255),
		OrbPos = UDim2.fromScale(0.78, 0.24),
		OrbSize = 22,
		RimColor = Color3.fromRGB(88, 224, 255),
	},
	alien_planet = {
		SkyTop = Color3.fromRGB(48, 16, 108),
		SkyMid = Color3.fromRGB(148, 48, 214),
		SkyBot = Color3.fromRGB(26, 14, 58),
		Accent = Color3.fromRGB(54, 242, 208),
		OrbColor = Color3.fromRGB(255, 136, 214),
		OrbPos = UDim2.fromScale(0.78, 0.24),
		OrbSize = 26,
		RimColor = Color3.fromRGB(196, 118, 255),
	},
	pearlwake_reef = {
		SkyTop = Color3.fromRGB(18, 142, 182),
		SkyMid = Color3.fromRGB(108, 234, 226),
		SkyBot = Color3.fromRGB(14, 88, 112),
		Accent = Color3.fromRGB(88, 252, 232),
		OrbColor = Color3.fromRGB(255, 244, 214),
		OrbPos = UDim2.fromScale(0.24, 0.24),
		OrbSize = 24,
		RimColor = Color3.fromRGB(92, 246, 228),
	},
	emberbell_foundry = {
		SkyTop = Color3.fromRGB(42, 18, 22),
		SkyMid = Color3.fromRGB(168, 56, 24),
		SkyBot = Color3.fromRGB(28, 14, 16),
		Accent = Color3.fromRGB(255, 146, 48),
		OrbColor = Color3.fromRGB(255, 174, 62),
		OrbPos = UDim2.fromScale(0.50, 0.27),
		OrbSize = 30,
		RimColor = Color3.fromRGB(255, 138, 52),
	},
	mooncap_hollow = {
		SkyTop = Color3.fromRGB(32, 18, 68),
		SkyMid = Color3.fromRGB(112, 72, 172),
		SkyBot = Color3.fromRGB(24, 16, 48),
		Accent = Color3.fromRGB(112, 255, 220),
		OrbColor = Color3.fromRGB(228, 246, 255),
		OrbPos = UDim2.fromScale(0.76, 0.24),
		OrbSize = 28,
		RimColor = Color3.fromRGB(146, 248, 224),
	},
	kitewind_heights = {
		SkyTop = Color3.fromRGB(46, 174, 244),
		SkyMid = Color3.fromRGB(252, 222, 148),
		SkyBot = Color3.fromRGB(186, 68, 52),
		Accent = Color3.fromRGB(255, 92, 76),
		OrbColor = Color3.fromRGB(255, 242, 184),
		OrbPos = UDim2.fromScale(0.24, 0.24),
		OrbSize = 24,
		RimColor = Color3.fromRGB(255, 128, 96),
	},
	eclipse_court = {
		SkyTop = Color3.fromRGB(16, 12, 34),
		SkyMid = Color3.fromRGB(64, 38, 108),
		SkyBot = Color3.fromRGB(14, 10, 24),
		Accent = Color3.fromRGB(255, 204, 96),
		OrbColor = Color3.fromRGB(255, 206, 92),
		OrbPos = UDim2.fromScale(0.50, 0.25),
		OrbSize = 32,
		RimColor = Color3.fromRGB(255, 204, 98),
	},
}

local function decorateBiomeBackdrop(world: GuiObject, biome: BiomesConfig.BiomeConfig, pal: BiomeCardPalette)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, pal.SkyTop),
		ColorSequenceKeypoint.new(0.58, pal.SkyMid),
		ColorSequenceKeypoint.new(1, pal.SkyBot),
	})
	grad.Parent = world

	-- Celestial orb / sun / moon / eclipse halo in upper backdrop
	local halo = Instance.new("Frame")
	halo.Name = "SkyHalo"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = pal.OrbPos
	halo.Size = UDim2.fromOffset(pal.OrbSize * 1.9, pal.OrbSize * 1.9)
	halo.BackgroundColor3 = pal.OrbColor
	halo.BackgroundTransparency = 0.72
	halo.BorderSizePixel = 0
	halo.ZIndex = world.ZIndex + 1
	halo.Parent = world
	UITheme.AddCorner(halo, pal.OrbSize)

	local orb = Instance.new("Frame")
	orb.Name = "SkyOrb"
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.Position = pal.OrbPos
	orb.Size = UDim2.fromOffset(pal.OrbSize, pal.OrbSize)
	orb.BackgroundColor3 = if biome.Order == 10 then Color3.fromRGB(16, 12, 30) else pal.OrbColor
	orb.BackgroundTransparency = if biome.Order == 4 then 0.25 else 0.08
	orb.BorderSizePixel = 0
	orb.ZIndex = world.ZIndex + 2
	orb.Parent = world
	UITheme.AddCorner(orb, pal.OrbSize)
	if biome.Order == 10 then
		UITheme.AddStroke(orb, pal.OrbColor, 3)
	elseif biome.Order == 5 then
		local ring = Instance.new("Frame")
		ring.Name = "PlanetRing"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromOffset(pal.OrbSize * 1.65, 6)
		ring.Rotation = -18
		ring.BackgroundColor3 = pal.Accent
		ring.BackgroundTransparency = 0.22
		ring.BorderSizePixel = 0
		ring.ZIndex = world.ZIndex + 2
		ring.Parent = orb
		UITheme.AddCorner(ring, 4)
	end

	-- Biome-tailored subtle horizon & atmosphere motif
	if biome.Order == 1 or biome.Order == 9 then
		for i, pt in { { x = 0.24, y = 0.26, w = 36, h = 11 }, { x = 0.72, y = 0.34, w = 28, h = 9 } } do
			local cloud = Instance.new("Frame")
			cloud.Name = `Cloud_{i}`
			cloud.AnchorPoint = Vector2.new(0.5, 0.5)
			cloud.Position = UDim2.fromScale(pt.x, pt.y)
			cloud.Size = UDim2.fromOffset(pt.w, pt.h)
			cloud.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			cloud.BackgroundTransparency = 0.28
			cloud.BorderSizePixel = 0
			cloud.ZIndex = world.ZIndex + 2
			cloud.Parent = world
			UITheme.AddCorner(cloud, 8)
		end
	elseif biome.Order == 3 or biome.Order == 6 then
		for i = 1, 2 do
			local band = Instance.new("Frame")
			band.Name = `Ribbon_{i}`
			band.AnchorPoint = Vector2.new(0.5, 0.5)
			band.Position = UDim2.fromScale(0.5, 0.22 + i * 0.11)
			band.Size = UDim2.fromOffset(118, 9)
			band.Rotation = if biome.Order == 3 then -10 else -24
			band.BackgroundColor3 = pal.Accent
			band.BackgroundTransparency = 0.62
			band.BorderSizePixel = 0
			band.ZIndex = world.ZIndex + 1
			band.Parent = world
			UITheme.AddCorner(band, 6)
		end
	elseif biome.Order == 4 then
		for i = 1, 4 do
			local bar = Instance.new("Frame")
			bar.Name = `GridBar_{i}`
			bar.Position = UDim2.new(0, 6 + (i - 1) * 30, 0.62, 0)
			bar.Size = UDim2.fromOffset(18, 36 + (i % 2) * 18)
			bar.AnchorPoint = Vector2.new(0, 1)
			bar.BackgroundColor3 = Color3.fromRGB(18, 28, 56)
			bar.BackgroundTransparency = 0.45
			bar.BorderSizePixel = 0
			bar.ZIndex = world.ZIndex + 1
			bar.Parent = world
		end
	elseif biome.Order == 5 or biome.Order == 7 or biome.Order == 8 or biome.Order == 10 then
		for i, dotPos in
			{
				Vector2.new(0.16, 0.22),
				Vector2.new(0.38, 0.30),
				Vector2.new(0.84, 0.38),
				Vector2.new(0.22, 0.52),
				Vector2.new(0.86, 0.56),
			}
		do
			local mote = Instance.new("Frame")
			mote.Name = `Mote_{i}`
			mote.AnchorPoint = Vector2.new(0.5, 0.5)
			mote.Position = UDim2.fromScale(dotPos.X, dotPos.Y)
			mote.Size = UDim2.fromOffset(if i % 2 == 0 then 5 else 3, if i % 2 == 0 then 5 else 3)
			mote.BackgroundColor3 = if i % 2 == 0 then pal.Accent else pal.OrbColor
			mote.BackgroundTransparency = 0.18
			mote.BorderSizePixel = 0
			mote.ZIndex = world.ZIndex + 2
			mote.Parent = world
			UITheme.AddCorner(mote, 4)
		end
	end

	-- Distant rolling horizon silhouette behind the 3D diorama
	local horizon = Instance.new("Frame")
	horizon.Name = "Horizon"
	horizon.Position = UDim2.fromScale(0, 0.56)
	horizon.Size = UDim2.fromScale(1, 0.44)
	horizon.BackgroundColor3 = pal.SkyBot
	horizon.BackgroundTransparency = 0.52
	horizon.BorderSizePixel = 0
	horizon.ZIndex = world.ZIndex + 1
	horizon.Parent = world
end

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local function countUnlockedInBiome(data: StateController.PlayerData, biomeId: string): (number, number)
	local list = MonstersConfig.GetForBiome(biomeId)
	local unlocked = 0
	for _, sp in list do
		if data.Index.Unlocked[sp.Id] ~= nil then
			unlocked += 1
		end
	end
	return unlocked, #list
end

local function countUnlockedMystery(data: StateController.PlayerData): (number, number)
	local list = MonstersConfig.MysteryList
	local unlocked = 0
	for _, sp in list do
		if data.Index.Unlocked[sp.Id] ~= nil then
			unlocked += 1
		end
	end
	return unlocked, #list
end

-- Builds a distinct, high-contrast miniature 3D terrain diorama for each biome card in Monster Index > World.
local function createBiomeMiniIsland(biome: BiomesConfig.BiomeConfig): Model
	local m = Instance.new("Model")
	m.Name = `MiniIsland_{biome.Id}`
	local v = Vector3.new

	local function part(
		name: string,
		sz: Vector3,
		pos: Vector3,
		col: Color3,
		mat: Enum.Material?,
		rotY: number?,
		rotX: number?,
		rotZ: number?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = sz
		p.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(rotX or 0), math.rad(rotY or 0), math.rad(rotZ or 0))
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.Parent = m
		return p
	end

	local function orb(name: string, sz: Vector3, pos: Vector3, col: Color3, mat: Enum.Material?): Part
		local p = part(name, sz, pos, col, mat)
		p.Shape = Enum.PartType.Ball
		return p
	end

	local function wedge(
		name: string,
		sz: Vector3,
		pos: Vector3,
		col: Color3,
		mat: Enum.Material?,
		rotY: number?
	): WedgePart
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Size = sz
		w.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY or 0), 0)
		w.Color = col
		w.Material = mat or Enum.Material.SmoothPlastic
		w.Anchored = true
		w.CanCollide = false
		w.Parent = m
		return w
	end

	-- Sculpted stepped island base tailored with biome floor & cliff strata
	part("BaseMain", v(8.6, 1.0, 7.6), v(0, 0.3, 0), biome.FloorColorA)
	part("BaseRim", v(8.0, 0.55, 7.0), v(0, 0.85, 0), biome.FloorColorB)
	part("CliffMid", v(7.4, 1.5, 6.4), v(0, -0.8, 0), biome.WallColorA)
	part("CliffLow", v(5.0, 1.4, 4.4), v(0, -2.0, 0), biome.WallColorB)
	part("CliffTip", v(2.6, 1.0, 2.2), v(0, -3.0, 0), biome.WallColorB:Lerp(Color3.new(), 0.25))

	if biome.Order == 1 then
		-- Starter Meadow: terraced emerald hills, winding blue brook, lush hero oak & red-roof cottage accent
		part("HillBack", v(5.4, 1.3, 3.6), v(-1.3, 1.65, -1.6), Color3.fromRGB(92, 212, 74))
		part("Brook", v(2.0, 0.24, 6.8), v(1.7, 1.12, 0.4), Color3.fromRGB(56, 198, 255), Enum.Material.Neon, -18)
		part("Bridge", v(2.3, 0.28, 1.1), v(1.6, 1.32, 0.9), Color3.fromRGB(154, 98, 52), nil, -18)
		-- Hero layered oak tree
		part("Trunk", v(1.05, 3.0, 1.05), v(-1.6, 3.5, -1.3), Color3.fromRGB(118, 72, 38))
		orb("CanopyMain", v(4.4, 3.2, 4.2), v(-1.6, 5.5, -1.3), Color3.fromRGB(52, 186, 68))
		orb("CanopyHi", v(2.8, 2.2, 2.8), v(-0.7, 6.5, -0.7), Color3.fromRGB(118, 238, 92))
		-- Cozy meadow cabin landmark on right hill
		part("CabinWall", v(2.2, 1.7, 2.0), v(2.1, 1.95, -1.8), Color3.fromRGB(238, 222, 188))
		wedge("RoofL", v(2.5, 1.3, 1.35), v(2.1, 3.35, -2.35), Color3.fromRGB(224, 68, 56), nil, 0)
		wedge("RoofR", v(2.5, 1.3, 1.35), v(2.1, 3.35, -1.25), Color3.fromRGB(196, 52, 44), nil, 180)
		-- Wildflower pops
		orb("FlowerY", v(0.75, 0.55, 0.75), v(-2.3, 1.35, 1.8), Color3.fromRGB(255, 224, 64), Enum.Material.Neon)
		orb("FlowerP", v(0.7, 0.55, 0.7), v(-0.6, 1.35, 2.2), Color3.fromRGB(255, 108, 168), Enum.Material.Neon)
	elseif biome.Order == 2 then
		-- Desert Canyon: red-rock canyon arch, golden pyramid, vivid saguaro cactus & oasis gem
		part("SandDune", v(7.4, 0.9, 4.2), v(0.2, 1.35, 1.0), Color3.fromRGB(252, 212, 114))
		-- Terracotta canyon arch on left
		part("ArchL", v(1.5, 3.4, 1.8), v(-2.8, 2.8, -1.2), Color3.fromRGB(204, 92, 44))
		part("ArchR", v(1.5, 3.4, 1.8), v(-0.2, 2.8, -1.8), Color3.fromRGB(186, 82, 38))
		part("ArchSpan", v(4.5, 1.1, 2.0), v(-1.5, 4.7, -1.5), Color3.fromRGB(228, 122, 58), nil, -12)
		-- Stepped golden pyramid in back-right
		part("Pyr1", v(3.0, 1.1, 3.0), v(2.0, 1.65, -1.8), Color3.fromRGB(238, 184, 72))
		part("Pyr2", v(2.0, 1.0, 2.0), v(2.0, 2.7, -1.8), Color3.fromRGB(252, 206, 94))
		part("PyrCap", v(1.0, 0.9, 1.0), v(2.0, 3.65, -1.8), Color3.fromRGB(255, 236, 132), Enum.Material.Neon)
		-- Iconic saguaro cactus in front
		part("CactusBody", v(0.9, 3.1, 0.9), v(2.1, 2.9, 1.3), Color3.fromRGB(54, 178, 72))
		part("CactusArmL", v(1.1, 0.65, 0.65), v(1.3, 3.1, 1.3), Color3.fromRGB(54, 178, 72))
		part("CactusUpL", v(0.65, 1.2, 0.65), v(0.95, 3.65, 1.3), Color3.fromRGB(72, 206, 88))
		part("CactusArmR", v(1.0, 0.6, 0.6), v(2.8, 2.7, 1.3), Color3.fromRGB(54, 178, 72))
		part("CactusUpR", v(0.6, 1.1, 0.6), v(3.1, 3.2, 1.3), Color3.fromRGB(72, 206, 88))
	elseif biome.Order == 3 then
		-- Snow Peak: sharp snow-capped mountain peak, glacier pond, glowing ice crystals & frosted pine
		wedge("PeakL", v(3.6, 5.2, 3.4), v(-1.9, 3.7, -1.4), Color3.fromRGB(132, 182, 228), Enum.Material.Ice, -25)
		wedge("PeakCap", v(2.2, 2.2, 2.1), v(-1.8, 5.5, -1.3), Color3.fromRGB(244, 252, 255), nil, -25)
		part("GlacierLake", v(3.8, 0.25, 3.0), v(0.4, 1.12, 1.6), Color3.fromRGB(96, 224, 255), Enum.Material.Ice, 12)
		-- Glowing cyan ice crystal cluster
		part(
			"Crystal1",
			v(1.1, 3.4, 1.1),
			v(0.8, 2.8, -1.6),
			Color3.fromRGB(98, 234, 255),
			Enum.Material.Neon,
			18,
			0,
			-14
		)
		part(
			"Crystal2",
			v(0.85, 2.2, 0.85),
			v(1.8, 2.2, -1.2),
			Color3.fromRGB(184, 248, 255),
			Enum.Material.Neon,
			-12,
			0,
			16
		)
		-- Frosted alpine spruce
		part("PineTrunk", v(0.75, 1.5, 0.75), v(2.6, 1.85, 0.6), Color3.fromRGB(108, 68, 42))
		part("Pine1", v(2.5, 1.1, 2.5), v(2.6, 2.8, 0.6), Color3.fromRGB(36, 134, 142))
		part("Pine2", v(1.8, 1.0, 1.8), v(2.6, 3.8, 0.6), Color3.fromRGB(52, 162, 174))
		part("PineSnow", v(1.3, 0.8, 1.3), v(2.6, 4.6, 0.6), Color3.fromRGB(246, 252, 255))
	elseif biome.Order == 4 then
		-- Robot City: metallic cyber deck, neon skyline skyscrapers, energy dome & glowing circuit lanes
		part("CircuitX", v(7.4, 0.18, 0.45), v(0, 1.18, 1.2), Color3.fromRGB(56, 232, 255), Enum.Material.Neon)
		part("CircuitZ", v(0.45, 0.18, 6.4), v(0.2, 1.18, 0), Color3.fromRGB(196, 118, 255), Enum.Material.Neon)
		-- Tall cyber skyscraper A
		part("TowerA", v(2.3, 5.2, 2.3), v(-2.0, 3.7, -1.5), Color3.fromRGB(48, 58, 92), Enum.Material.Metal)
		part("RingA1", v(2.5, 0.4, 2.5), v(-2.0, 4.8, -1.5), Color3.fromRGB(56, 232, 255), Enum.Material.Neon)
		part("RingA2", v(2.5, 0.35, 2.5), v(-2.0, 3.2, -1.5), Color3.fromRGB(196, 118, 255), Enum.Material.Neon)
		part("Antenna", v(0.28, 1.5, 0.28), v(-2.0, 6.8, -1.5), Color3.fromRGB(255, 92, 146), Enum.Material.Neon)
		-- Cyber tower B
		part("TowerB", v(2.0, 3.8, 2.0), v(2.2, 3.0, -1.4), Color3.fromRGB(64, 76, 114), Enum.Material.Metal)
		part("RingB", v(2.2, 0.42, 2.2), v(2.2, 4.1, -1.4), Color3.fromRGB(250, 204, 21), Enum.Material.Neon)
		-- Glowing holographic reactor dome in center front
		orb("CoreDome", v(2.0, 1.6, 2.0), v(0.2, 1.7, 1.1), Color3.fromRGB(64, 240, 255), Enum.Material.Neon)
	elseif biome.Order == 5 then
		-- Alien Planet: cratered violet terrain, glowing mint plasma pool, magenta crystal spires & floating ringed orb
		orb("PlasmaPool", v(3.6, 0.35, 2.8), v(0.5, 1.15, 1.3), Color3.fromRGB(48, 244, 198), Enum.Material.Neon)
		-- Towering alien crystals
		part("CryA", v(1.3, 4.8, 1.3), v(-2.1, 3.4, -1.5), Color3.fromRGB(214, 86, 255), Enum.Material.Neon, 24, 0, -16)
		part("CryB", v(1.1, 3.6, 1.1), v(-0.7, 2.8, -2.0), Color3.fromRGB(255, 96, 188), Enum.Material.Neon, -18, 0, 14)
		part("CryC", v(1.0, 3.0, 1.0), v(2.3, 2.5, -1.2), Color3.fromRGB(48, 242, 204), Enum.Material.Neon, 15, 0, 18)
		-- Floating monolith orb with neon orbital ring
		orb("AlienOrb", v(1.7, 1.7, 1.7), v(1.6, 5.2, 0.4), Color3.fromRGB(255, 168, 62), Enum.Material.Neon)
		part(
			"OrbRing",
			v(3.1, 0.24, 3.1),
			v(1.6, 5.2, 0.4),
			Color3.fromRGB(92, 248, 255),
			Enum.Material.Neon,
			25,
			22,
			0
		)
	elseif biome.Order == 6 then
		-- Pearlwake Reef: turquoise water terrace, giant scalloped pearl clam & coral branches
		part("Lagoon", v(7.4, 0.35, 6.4), v(0, 1.15, 0), Color3.fromRGB(62, 226, 222), Enum.Material.Glass)
		local ivory = Color3.fromHex("FFF1CE")
		local coralPink = Color3.fromHex("FF7E79")
		for i = -3, 3 do
			local rib = part("Shell", v(0.95, 4.2, 0.75), v(-0.2, 1.4, -1.2), if i % 2 == 0 then ivory else coralPink)
			rib.CFrame *= CFrame.Angles(0, 0, i * 0.38) * CFrame.new(0, 1.9, 0)
		end
		orb("Pearl", v(2.6, 2.6, 2.6), v(-0.2, 2.8, 0.5), ivory, Enum.Material.Neon)
		-- Vivid branching coral spires
		part("CoralL", v(0.8, 2.4, 0.8), v(-2.8, 2.2, 1.4), Color3.fromRGB(255, 108, 134), nil, 0, 0, 18)
		part("CoralR", v(0.8, 2.8, 0.8), v(2.8, 2.4, 0.6), Color3.fromRGB(52, 246, 212), Enum.Material.Neon, 0, 0, -16)
	elseif biome.Order == 7 then
		-- Emberbell Foundry: basalt forge deck split by glowing lava river & giant hanging bronze bell
		part("LavaRiver", v(2.2, 0.28, 6.8), v(0, 1.16, 0.2), Color3.fromRGB(255, 118, 28), Enum.Material.Neon)
		part("GantryL", v(0.75, 5.6, 0.75), v(-2.9, 3.8, -0.6), Color3.fromRGB(58, 52, 66), Enum.Material.Metal)
		part("GantryR", v(0.75, 5.6, 0.75), v(2.9, 3.8, -0.6), Color3.fromRGB(58, 52, 66), Enum.Material.Metal)
		part("GantryTop", v(7.2, 0.85, 1.0), v(0, 6.4, -0.6), Color3.fromRGB(78, 66, 78), Enum.Material.Metal)
		local gold = Color3.fromHex("FFD567")
		for i = 1, 4 do
			local d = 2.0 + i * 0.56
			local bell = part(
				"Bell",
				v(0.82, d, d),
				v(0, 6.1 - i * 0.8, -0.6),
				if i == 4 then gold else Color3.fromHex("C46C34"),
				if i == 4 then Enum.Material.Neon else Enum.Material.Metal
			)
			bell.Shape = Enum.PartType.Cylinder
			bell.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		end
		orb("Clapper", v(1.1, 1.1, 1.1), v(0, 2.2, -0.6), Color3.fromRGB(255, 174, 56), Enum.Material.Neon)
	elseif biome.Order == 8 then
		-- Mooncap Hollow: twilight purple mound with giant spotted mushroom & glowing mint spore caps
		local ivory = Color3.fromHex("FFF1CE")
		part("Mound", v(5.8, 0.9, 4.8), v(0, 1.35, -0.4), Color3.fromRGB(118, 88, 168))
		-- Giant hero mooncap mushroom
		part("HeroStem", v(1.5, 3.4, 1.5), v(-0.5, 3.1, -0.9), ivory)
		orb("HeroCap", v(5.4, 2.8, 5.4), v(-0.5, 5.1, -0.9), Color3.fromRGB(148, 72, 224))
		orb("HeroSpot1", v(1.0, 0.7, 1.0), v(-1.6, 5.8, 0.6), Color3.fromRGB(118, 255, 224), Enum.Material.Neon)
		orb("HeroSpot2", v(0.85, 0.6, 0.85), v(0.9, 5.7, 0.4), ivory, Enum.Material.Neon)
		-- Glowing mint side mushrooms
		for i, pos in { v(-2.8, 1.2, 1.5), v(2.5, 1.2, 1.1) } do
			part(`Stem_{i}`, v(0.75, 1.6, 0.75), pos + v(0, 0.8, 0), ivory)
			orb(`Cap_{i}`, v(2.4, 1.3, 2.4), pos + v(0, 1.9, 0), Color3.fromRGB(98, 255, 218), Enum.Material.Neon)
		end
	elseif biome.Order == 9 then
		-- Kitewind Heights: stepped wind-cliff shrine with soaring crimson-gold diamond kite & cloud puffs
		local gold = Color3.fromHex("FFD567")
		part("ShrineBase", v(4.2, 0.7, 3.2), v(-1.6, 1.35, -1.4), Color3.fromRGB(238, 214, 172))
		part("ToriiL", v(0.45, 2.5, 0.45), v(-2.6, 2.8, -1.4), Color3.fromRGB(218, 54, 42))
		part("ToriiR", v(0.45, 2.5, 0.45), v(-0.6, 2.8, -1.4), Color3.fromRGB(218, 54, 42))
		part("ToriiTop", v(3.2, 0.5, 0.7), v(-1.6, 4.1, -1.4), Color3.fromRGB(238, 68, 48))
		-- Soaring festival diamond kite
		local kite = part("Kite", v(3.6, 3.6, 0.36), v(1.4, 5.1, 0.2), Color3.fromHex("ED4434"), nil, -14, 0, 45)
		kite.Material = Enum.Material.SmoothPlastic
		part("Spine", v(0.24, 5.2, 0.24), v(1.4, 5.1, 0.42), gold, Enum.Material.Neon, -14)
		part("Spar", v(5.2, 0.24, 0.24), v(1.4, 5.1, 0.42), gold, Enum.Material.Neon, -14)
		part("Tail1", v(0.45, 2.4, 0.24), v(2.6, 2.8, 0.2), Color3.fromRGB(255, 214, 86), Enum.Material.Neon, 0, 0, 14)
		orb("CloudPuff", v(2.6, 1.2, 1.8), v(-2.4, 1.6, 1.8), Color3.fromRGB(255, 250, 244))
	else
		-- Eclipse Court: obsidian temple steps, twin pillars & blazing golden-ringed eclipsed sun
		local gold = Color3.fromHex("FFD567")
		part("Step1", v(6.4, 0.65, 5.2), v(0, 1.25, -0.4), Color3.fromRGB(52, 44, 72))
		part("Step2", v(4.2, 0.65, 3.4), v(0, 1.85, -0.8), Color3.fromRGB(68, 56, 94))
		for _, sx in { -2.8, 2.8 } do
			part("Pillar", v(0.95, 3.8, 0.95), v(sx, 3.0, -1.4), Color3.fromRGB(44, 38, 64))
			part("Cap", v(1.15, 0.35, 1.15), v(sx, 5.0, -1.4), gold, Enum.Material.Neon)
		end
		orb("EclipseSun", v(3.6, 3.6, 3.6), v(0, 4.9, -0.6), Color3.fromHex("0D091D"))
		for i = 1, 16 do
			local ring = part("Corona", v(1.05, 0.42, 0.55), Vector3.zero, gold, Enum.Material.Neon)
			ring.CFrame = CFrame.new(0, 4.9, -0.6) * CFrame.Angles(0, 0, i * math.pi / 8) * CFrame.new(0, 2.45, 0)
		end
	end

	return m
end

local detailKey = ""
local function refreshDetailPanel(data: StateController.PlayerData)
	local currentSp: MonstersConfig.MonsterSpeciesConfig? = if selectedSpeciesId
		then MonstersConfig.Get(selectedSpeciesId)
		else nil
	local isMysterySelection = category == "Mystery"

	local biome = BiomesConfig.Get(selectedBiomeId) or BiomesConfig.List[1]
	local sp: MonstersConfig.MonsterSpeciesConfig? = currentSp
	if isMysterySelection then
		if not sp or sp.BiomeId ~= "mystery" then
			sp = MonstersConfig.MysteryList[1]
			selectedSpeciesId = if sp then sp.Id else nil
		end
		selectedBiomeId = "mystery"
	else
		local biomeSpecies = MonstersConfig.GetForBiome(biome.Id)
		if not sp or sp.BiomeId ~= biome.Id then
			sp = biomeSpecies[1]
			selectedSpeciesId = if sp then sp.Id else nil
		end
	end

	if sp and detailVP then
		local entry = data.Index.Unlocked[sp.Id]
		local isUnlocked = entry ~= nil
		local rarity = RaritiesConfig.Get(sp.Rarity)

		local displayTier = if isUnlocked and entry then entry.BestSize else "Normal"
		local key = sp.Id .. ":" .. displayTier .. ":" .. tostring(isUnlocked)
		if key ~= detailKey then
			local model = MonsterFactory.Create(sp.Id, displayTier, "Normal", {
				AddOutline = true,
				IncludeMutationVFX = false,
				IncludeTierDetail = isUnlocked,
			})
			UITheme.PopulateViewportModel(detailVP, model, 159, 10, 1.28, not isUnlocked)
			rotatingDetailModel = model
			rotatingDetailBaseCF = model:GetPivot()
			detailKey = key
			local zoom = detailVP:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			zoom.Parent = detailVP
			zoom.Scale = 0.94
			TweenService:Create(zoom, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end
		if detailNameLbl then
			detailNameLbl.Text = if isUnlocked then sp.Name else "???"
			detailNameLbl.TextColor3 = if isUnlocked then UITheme.Colors.White else UITheme.Colors.TextMuted
		end
		if detailNameBanner then
			local g = detailNameBanner:FindFirstChildOfClass("UIGradient")
			if g then
				if isUnlocked then
					g.Color =
						ColorSequence.new(rarity.LightColor:Lerp(UITheme.Colors.GoldLight, 0.35), rarity.DarkColor)
				else
					g.Color = ColorSequence.new(Color3.fromRGB(78, 88, 114), Color3.fromRGB(38, 44, 62))
				end
			end
		end
		if detailRarityPill and detailRarityLbl then
			detailRarityPill.BackgroundColor3 = rarity.DarkColor
			local st = detailRarityPill:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = rarity.LightColor
			end
			detailRarityLbl.Text = string.upper(rarity.DisplayName)
			detailRarityLbl.TextColor3 = rarity.LightColor
		end
		if detailRaysHolder then
			for _, ray in detailRaysHolder:GetChildren() do
				if ray:IsA("Frame") then
					ray.BackgroundColor3 = if isUnlocked then rarity.RayColor else Color3.fromRGB(82, 92, 120)
				end
			end
		end
		if detailGlowImg then
			detailGlowImg.ImageColor3 = if isUnlocked then rarity.PrimaryColor else Color3.fromRGB(72, 82, 112)
		end

		if detailStatIncome then
			detailStatIncome.Text = if isUnlocked then `BASE: {NumberFormat.CashPerSec(sp.BaseIncome)}` else "BASE: ???"
		end
		if detailStatCaught then
			detailStatCaught.Text = if isUnlocked and entry
				then `CAUGHT: {NumberFormat.Commas(entry.Count)}`
				else "CAUGHT: 0"
		end
		if detailStatBest then
			detailStatBest.Text = if isUnlocked and entry
				then `BEST SIZE: {string.upper(entry.BestSize)}`
				else "BEST SIZE: —"
		end
		if detailStatRange then
			if isMysterySelection then
				detailStatRange.Text = "DROP RATE: 0.2% (1 IN 500)"
			else
				detailStatRange.Text = `BIOME REQ: {NumberFormat.Range(biome.UnlockRange)}`
			end
		end
	end

	if isMysterySelection then
		local mUnlocked, mTotal = countUnlockedMystery(data)
		local cosmicViolet = Color3.fromRGB(196, 118, 255)
		if trailRewardIconImg then
			trailRewardIconImg.Image = ""
			trailRewardIconImg:ClearAllChildren()
			for i = -1, 1 do
				local streak = Instance.new("Frame")
				streak.AnchorPoint = Vector2.new(0.5, 0.5)
				streak.Position = UDim2.fromScale(0.5 + i * 0.06, 0.5 + i * 0.14)
				streak.Size = UDim2.fromScale(if i == 0 then 0.78 else 0.54, 0.088)
				streak.Rotation = -26
				streak.BackgroundColor3 = if i == 0
					then Color3.fromRGB(255, 214, 92)
					elseif i == -1 then cosmicViolet
					else Color3.fromRGB(92, 242, 255)
				streak.ZIndex = trailRewardIconImg.ZIndex + 1
				streak.Parent = trailRewardIconImg
				UITheme.AddCorner(streak, 5)
			end
		end
		if trailNameLbl then
			trailNameLbl.Text = "MYSTERY ARCHIVE"
			trailNameLbl.TextColor3 = cosmicViolet
		end
		if trailBonusLbl then
			trailBonusLbl.Text = `0.2% ANY HUNT  •  {mUnlocked}/{mTotal}`
			trailBonusLbl.TextColor3 = UITheme.Colors.GoldLight
		end
		if trailActionBtn and trailActionTitle then
			local grad = trailActionBtn:FindFirstChildOfClass("UIGradient")
			if mUnlocked >= mTotal and mTotal > 0 then
				trailActionTitle.Text = "ALL 30 FOUND!"
				trailActionTitle.TextColor3 = UITheme.Colors.GoldLight
				if grad then
					grad.Color = ColorSequence.new(UITheme.Colors.GreenLight, UITheme.Colors.GreenDark)
				end
			else
				trailActionTitle.Text = `MYSTERY ({mUnlocked}/{mTotal})`
				trailActionTitle.TextColor3 = UITheme.Colors.White
				if grad then
					grad.Color = ColorSequence.new(Color3.fromRGB(168, 92, 255), Color3.fromRGB(82, 34, 158))
				end
			end
		end
		return
	end

	-- Biome Reward Trail card (LOCKED -> CLAIM -> EQUIP TRAIL -> EQUIPPED, one trail at a time!)
	local bUnlocked, bTotal = countUnlockedInBiome(data, biome.Id)
	local isClaimed = data.Index.ClaimedTrails[biome.Id] == true
	local isEquipped = data.Index.EquippedTrail == biome.Id
	local bonus = Balance.IndexLabels[biome.Order]

	if trailRewardIconImg then
		local tKey = BIOME_TRAIL_ICON_KEYS[biome.Id]
		local tAsset = if tKey then (AssetsConfig.Icons :: { [string]: string })[tKey] else ""
		trailRewardIconImg.Image = tAsset or ""
		trailRewardIconImg:ClearAllChildren()
		if not tAsset or tAsset == "" then
			for i = -1, 1 do
				local streak = Instance.new("Frame")
				streak.AnchorPoint = Vector2.new(0.5, 0.5)
				streak.Position = UDim2.fromScale(0.5 + i * 0.056, 0.5 + i * 0.13)
				streak.Size = UDim2.fromScale(if i == 0 then 0.77 else 0.52, 0.083)
				streak.Rotation = -26
				streak.BackgroundColor3 = if i == 0
					then biome.TrailColor
					else biome.TrailColor:Lerp(Color3.new(1, 1, 1), 0.4)
				streak.ZIndex = trailRewardIconImg.ZIndex + 1
				streak.Parent = trailRewardIconImg
				UITheme.AddCorner(streak, 5)
			end
		end
	end
	if trailNameLbl then
		trailNameLbl.Text = string.upper(biome.TrailName)
		trailNameLbl.TextColor3 = biome.TrailColor
	end
	if trailBonusLbl then
		local activeTag = if bUnlocked == bTotal then "ACTIVE" else `{bUnlocked}/{bTotal}`
		trailBonusLbl.Text = `{bonus}  •  {activeTag}`
		trailBonusLbl.TextColor3 = if isClaimed then UITheme.Colors.GreenLight else UITheme.Colors.GoldLight
	end
	if trailActionBtn and trailActionTitle then
		local grad = trailActionBtn:FindFirstChildOfClass("UIGradient")
		if isEquipped then
			trailActionTitle.Text = "EQUIPPED"
			trailActionTitle.TextColor3 = UITheme.Colors.GoldLight
			if grad then
				grad.Color = ColorSequence.new(UITheme.Colors.GreenLight, UITheme.Colors.GreenDark)
			end
		elseif isClaimed then
			trailActionTitle.Text = "EQUIP TRAIL"
			trailActionTitle.TextColor3 = UITheme.Colors.White
			if grad then
				grad.Color = ColorSequence.new(UITheme.Colors.CyanLight, UITheme.Colors.CyanDark)
			end
		elseif bUnlocked >= bTotal and bTotal > 0 then
			trailActionTitle.Text = "CLAIM REWARD!"
			trailActionTitle.TextColor3 = UITheme.Colors.White
			if grad then
				grad.Color = ColorSequence.new(UITheme.Colors.GoldLight, UITheme.Colors.GoldDark)
			end
		else
			trailActionTitle.Text = `LOCKED ({bUnlocked}/{bTotal})`
			trailActionTitle.TextColor3 = Color3.fromRGB(206, 214, 228)
			if grad then
				grad.Color = ColorSequence.new(Color3.fromRGB(92, 100, 120), Color3.fromRGB(52, 58, 72))
			end
		end
	end
end

local gridKey = ""
local statsKey = ""
local selection: { [string]: (boolean) -> () } = {}
local generation = 0

local function rebuildIndexView(data: StateController.PlayerData, playTabTransition: boolean?)
	local totalUnlocked = 0
	local keys = { category }
	for _, species in MonstersConfig.List do
		local entry = data.Index.Unlocked[species.Id]
		if entry then
			totalUnlocked += 1
		end
		table.insert(keys, if entry then entry.BestSize else "-")
	end
	local mysteryUnlocked = 0
	for _, species in MonstersConfig.MysteryList do
		local entry = data.Index.Unlocked[species.Id]
		if entry then
			mysteryUnlocked += 1
		end
		table.insert(keys, if entry then entry.BestSize else "-")
	end
	local nextGrid = table.concat(keys, ":")
	local selected = selectedSpeciesId and data.Index.Unlocked[selectedSpeciesId]
	local nextStats = table.concat({
		selectedSpeciesId or "",
		tostring(if selected then selected.Count else 0),
		tostring(data.Index.ClaimedTrails[selectedBiomeId]),
		data.Index.EquippedTrail or "",
	}, ":")
	if gridKey == nextGrid then
		if statsKey ~= nextStats then
			statsKey = nextStats
			refreshDetailPanel(data)
		end
		return
	end
	gridKey = nextGrid
	statsKey = nextStats
	generation += 1
	local current = generation
	table.clear(selection)
	local totalSpecies = math.max(1, MonstersConfig.TotalCount)
	local mysteryTotal = math.max(1, MonstersConfig.MysteryCount)
	local ratio = if category == "Mystery"
		then math.clamp(mysteryUnlocked / mysteryTotal, 0, 1)
		else math.clamp(totalUnlocked / totalSpecies, 0, 1)
	if progressFill then
		TweenService:Create(progressFill, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
	end
	if progressLbl then
		if category == "Mystery" then
			progressLbl.Text = `Mystery Discovered {mysteryUnlocked}/{mysteryTotal} • 0.2% (1/500) Any Hunt`
		else
			local cash, train = MonstersConfig.IndexBonuses(data.Index.Unlocked)
			progressLbl.Text =
				`Unlocked {totalUnlocked}/{totalSpecies} • +{math.round(cash * 100)}% Cash • +{math.round(
					train * 100
				)}% Train`
		end
	end

	local list = collection
	if not list then
		return
	end
	local saved = if playTabTransition then Vector2.zero else list.CanvasPosition
	list:ClearAllChildren()
	for key, tab in filters do
		tab.BackgroundColor3 = if category == key
			then (if key == "World"
				then Color3.fromHex("239FFF")
				elseif key == "Mystery" then Color3.fromHex("9A4DFF")
				else Color3.fromHex("FFB427"))
			else Color3.fromHex("272637")
	end
	local y = 6
	local queue: { () -> () } = {}

	if category == "Mystery" then
		local mysList = MonstersConfig.MysteryList
		if
			#mysList > 0
			and (playTabTransition or not (selectedSpeciesId and MonstersConfig.IsMystery(selectedSpeciesId)))
		then
			selectedSpeciesId = mysList[1].Id
			selectedBiomeId = "mystery"
		end

		local cols = 4
		local rows = math.ceil(#mysList / cols)
		local headerH = 82
		local totalH = headerH + rows * 126 + 14

		local group = Instance.new("Frame")
		group.Name = "MysteryArchiveGroup"
		group.Position = UDim2.fromOffset(5, y)
		group.Size = UDim2.fromOffset(626, totalH)
		group.BackgroundColor3 = Color3.fromHex("151226")
		group.Parent = list
		UITheme.AddCorner(group, 13)
		UITheme.AddStroke(group, Color3.fromRGB(168, 92, 255), 2.5, Enum.ApplyStrokeMode.Border)

		local header = Instance.new("Frame")
		header.Name = "MysteryHeader"
		header.Position = UDim2.fromOffset(6, 6)
		header.Size = UDim2.fromOffset(614, 72)
		header.BackgroundColor3 = Color3.new(1, 1, 1)
		header.ClipsDescendants = true
		header.ZIndex = 23
		header.Parent = group
		UITheme.AddCorner(header, 10)
		UITheme.AddGradient(header, Color3.fromRGB(64, 24, 128), Color3.fromRGB(22, 14, 52), 90)
		UITheme.AddStroke(header, Color3.fromRGB(255, 214, 92), 2, Enum.ApplyStrokeMode.Border)

		local hTitle = UITheme.Caption(
			header,
			"Title",
			"★ MYSTERY COLLECTION • 30 EXCLUSIVE SPECIES",
			10,
			5,
			594,
			22,
			Color3.fromRGB(255, 224, 112)
		)
		hTitle.ZIndex = 24
		local hSub = UITheme.Caption(
			header,
			"Sub",
			"0.2% (1 IN 500) CHANCE ON ANY MONSTER HUNT • DEDICATED 10s REVEAL",
			10,
			26,
			594,
			16,
			Color3.fromRGB(214, 186, 255)
		)
		hSub.ZIndex = 24

		local meter = Instance.new("Frame")
		meter.Name = "MysteryMeter"
		meter.Size = UDim2.fromOffset(594, 22)
		meter.Position = UDim2.fromOffset(10, 45)
		meter.BackgroundColor3 = Color3.fromHex("090716")
		meter.ZIndex = 24
		meter.Parent = header
		UITheme.AddCorner(meter, 8)
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		fill.ZIndex = 25
		fill.Parent = meter
		UITheme.AddCorner(fill, 8)
		UITheme.AddGradient(fill, Color3.fromRGB(196, 118, 255), Color3.fromRGB(112, 54, 224), 90)
		TweenService:Create(fill, TweenInfo.new(0.38), { Size = UDim2.fromScale(mysteryUnlocked / mysteryTotal, 1) })
			:Play()
		local mTxt = UITheme.Caption(
			meter,
			"Found",
			string.format(
				"%d / %d (%d%%)",
				mysteryUnlocked,
				mysteryTotal,
				math.round(mysteryUnlocked / mysteryTotal * 100)
			),
			2,
			0,
			590,
			21
		)
		mTxt.ZIndex = 26

		for idx, sp in mysList do
			local entry = data.Index.Unlocked[sp.Id]
			local rarity = RaritiesConfig.Get(sp.Rarity)
			local colIdx = (idx - 1) % cols
			local rowIdx = math.floor((idx - 1) / cols)

			local card = Instance.new("TextButton")
			card.Name = sp.Id
			card.Text = ""
			card.Size = UDim2.fromOffset(146, 118)
			card.Position = UDim2.fromOffset(6 + colIdx * 156, headerH + 4 + rowIdx * 126)
			card.BackgroundColor3 = Color3.new(1, 1, 1)
			card.Parent = group
			UITheme.AddCorner(card, 10)
			if entry then
				UITheme.AddGradient(card, rarity.LightColor, rarity.DarkColor, 90)
			else
				UITheme.AddGradient(card, Color3.fromRGB(56, 36, 94), Color3.fromRGB(20, 14, 38), 90)
			end
			local border = UITheme.AddStroke(card, Color3.new(), 3, Enum.ApplyStrokeMode.Border)
			local scale = Instance.new("UIScale")
			scale.Parent = card
			scale.Scale = 0.72
			TweenService:Create(
				scale,
				TweenInfo.new(
					0.24,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.Out,
					0,
					false,
					math.min(idx * 0.018, 0.38)
				),
				{ Scale = 1 }
			):Play()

			local function mark(active: boolean)
				border.Color = if active then UITheme.Colors.GoldLight else Color3.fromRGB(112, 68, 178)
				border.Thickness = if active then 4 else 2
			end
			selection[sp.Id] = mark
			mark(sp.Id == selectedSpeciesId)

			UITheme.Caption(card, "Name", if entry then sp.Name else "???", 3, 3, 140, 19)
			local vp = Instance.new("ViewportFrame")
			vp.BackgroundTransparency = 1
			vp.Position = UDim2.fromOffset(1, 21)
			vp.Size = UDim2.fromOffset(144, 77)
			vp.Parent = card
			table.insert(queue, function()
				if not vp.Parent then
					return
				end
				local model = MonsterFactory.Create(
					sp.Id,
					if entry then entry.BestSize else "Normal",
					"Normal",
					{ AddOutline = true, IncludeMutationVFX = false, IncludeTierDetail = false }
				)
				UITheme.PopulateViewportModel(vp, model, 159, 9, 1.17, not entry)
			end)
			UITheme.Caption(card, "Rarity", rarity.DisplayName, 4, 97, 138, 17, rarity.LightColor)
			if entry then
				for j = 1, SizesConfig.Get(entry.BestSize).Order do
					local dot = Instance.new("Frame")
					dot.Position = UDim2.fromOffset(6, 24 + 8 * j)
					dot.Size = UDim2.fromOffset(6, 6)
					dot.BackgroundColor3 = SizesConfig.List[j].Color
					dot.Parent = card
					UITheme.AddCorner(dot, 4)
				end
			end

			card.MouseEnter:Connect(function()
				onHover()
				TweenService:Create(scale, TweenInfo.new(0.13), { Scale = 1.05 }):Play()
			end)
			card.MouseLeave:Connect(function()
				TweenService:Create(scale, TweenInfo.new(0.13), { Scale = 1 }):Play()
			end)
			card.Activated:Connect(function()
				onClick()
				for id, highlight in selection do
					highlight(id == sp.Id)
				end
				selectedBiomeId = "mystery"
				selectedSpeciesId = sp.Id
				local latest = StateController:GetData()
				if latest then
					refreshDetailPanel(latest)
				end
			end)
		end

		y += totalH + 11
	else
		for _, biome in BiomesConfig.List do
			local species: { MonstersConfig.MonsterSpeciesConfig } = {}
			for _, sp in MonstersConfig.GetForBiome(biome.Id) do
				if
					category == "World"
					or (category == "Mystery" and not data.Index.Unlocked[sp.Id])
					or (category == "Special" and RaritiesConfig.Get(sp.Rarity).Order >= 5)
				then
					table.insert(species, sp)
				end
			end
			if #species > 0 and not next(selection) and playTabTransition then
				selectedSpeciesId = species[1].Id
				selectedBiomeId = biome.Id
			end
			if #species == 0 then
				continue
			end
			local h = math.ceil(#species / 3) * 128 + 43
			local group = Instance.new("Frame")
			group.Name = biome.Id
			group.Position = UDim2.fromOffset(5, y)
			group.Size = UDim2.fromOffset(626, h)
			group.BackgroundColor3 = Color3.fromHex("171622")
			group.Parent = list
			UITheme.AddCorner(group, 13)
			UITheme.AddStroke(group, Color3.fromHex("080813"), 3)
			local worldH = h - 10
			local world = Instance.new("TextButton")
			world.Name = "BiomeCard"
			world.Text = ""
			world.AutoButtonColor = false
			world.Size = UDim2.fromOffset(128, worldH)
			world.Position = UDim2.fromOffset(5, 5)
			world.BackgroundColor3 = Color3.new(1, 1, 1)
			world.ClipsDescendants = true
			world.ZIndex = 23
			world.Parent = group
			local pal = BIOME_CARD_PALETTES[biome.Id]
				or {
					SkyTop = biome.AtmosphereColor,
					SkyMid = biome.BannerColor,
					SkyBot = biome.WallColorB,
					Accent = biome.AccentColor,
					OrbColor = biome.TrailColor,
					OrbPos = UDim2.fromScale(0.75, 0.24),
					OrbSize = 24,
					RimColor = biome.AccentColor,
				}
			UITheme.AddCorner(world, 10)
			UITheme.AddStroke(world, pal.RimColor, 2.5, Enum.ApplyStrokeMode.Border)
			decorateBiomeBackdrop(world, biome, pal)

			-- Top header band protecting Biome Name from bright skies & 3D diorama
			local topBand = Instance.new("Frame")
			topBand.Name = "HeaderBand"
			topBand.Size = UDim2.new(1, 0, 0, 32)
			topBand.Position = UDim2.fromOffset(0, 0)
			topBand.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
			topBand.BackgroundTransparency = 0.28
			topBand.BorderSizePixel = 0
			topBand.ZIndex = world.ZIndex + 6
			topBand.Parent = world
			local worldName = UITheme.Caption(topBand, "World", biome.Name, 4, 3, 120, 26)
			worldName.TextWrapped = false
			local wnConstraint = Instance.new("UITextSizeConstraint")
			wnConstraint.MinTextSize = 4
			wnConstraint.MaxTextSize = 15
			wnConstraint.Parent = worldName

			-- Dedicated middle diorama frame (strictly between HeaderBand y=32 and FooterBand y=worldH-48)
			local footerH = 48
			local sceneTop = 32
			local sceneH = math.max(54, worldH - sceneTop - footerH)
			local island = Instance.new("ViewportFrame")
			island.Name = "BiomeScene"
			island.Size = UDim2.fromOffset(124, sceneH)
			island.Position = UDim2.fromOffset(2, sceneTop)
			island.BackgroundTransparency = 1
			island.Ambient = Color3.fromRGB(184, 194, 214)
			island.LightColor = Color3.fromRGB(255, 250, 238)
			island.LightDirection = Vector3.new(-1, -1.25, -0.9)
			island.ZIndex = world.ZIndex + 4
			island.Parent = world
			UITheme.PopulateViewportModel(island, createBiomeMiniIsland(biome), 28, 22, 1.06)

			-- Bottom footer scrim protecting Bonus & Progress from scene overlap
			local found, total = countUnlockedInBiome(data, biome.Id)
			local footer = Instance.new("Frame")
			footer.Name = "FooterBand"
			footer.Size = UDim2.new(1, 0, 0, footerH)
			footer.Position = UDim2.fromOffset(0, worldH - footerH)
			footer.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
			footer.BackgroundTransparency = 0.22
			footer.BorderSizePixel = 0
			footer.ZIndex = world.ZIndex + 6
			footer.Parent = world
			local accentLine = Instance.new("Frame")
			accentLine.Name = "AccentLine"
			accentLine.Size = UDim2.new(1, 0, 0, 2)
			accentLine.Position = UDim2.fromOffset(0, 0)
			accentLine.BackgroundColor3 = pal.Accent
			accentLine.BorderSizePixel = 0
			accentLine.ZIndex = footer.ZIndex + 1
			accentLine.Parent = footer
			local rewardLbl = UITheme.Caption(
				footer,
				"Reward",
				Balance.IndexLabels[biome.Order],
				4,
				4,
				120,
				19,
				UITheme.Colors.GoldLight
			)
			rewardLbl.TextWrapped = false
			rewardLbl.TextTruncate = Enum.TextTruncate.AtEnd
			local rConstraint = Instance.new("UITextSizeConstraint")
			rConstraint.MinTextSize = 8
			rConstraint.MaxTextSize = 13
			rConstraint.Parent = rewardLbl
			local compLbl = UITheme.Caption(
				footer,
				"Completion",
				string.format("(%d%%)", math.round(found / total * 100)),
				4,
				24,
				120,
				20
			)
			compLbl.TextWrapped = false
			local cConstraint = Instance.new("UITextSizeConstraint")
			cConstraint.MinTextSize = 8
			cConstraint.MaxTextSize = 14
			cConstraint.Parent = compLbl
			local meter = Instance.new("Frame")
			meter.Size = UDim2.fromOffset(472, 32)
			meter.Position = UDim2.fromOffset(144, h - 38)
			meter.BackgroundColor3 = Color3.fromHex("060816")
			meter.Parent = group
			UITheme.AddCorner(meter, 9)
			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(0, 1)
			fill.BackgroundColor3 = Color3.fromHex("A0F638")
			fill.Parent = meter
			UITheme.AddCorner(fill, 9)
			TweenService:Create(fill, TweenInfo.new(0.38), { Size = UDim2.fromScale(found / total, 1) }):Play()
			UITheme.Caption(meter, "Found", string.format("%d / %d", found, total), 1, 0, 470, 30)
			for idx, sp in species do
				local entry = data.Index.Unlocked[sp.Id]
				local rarity = RaritiesConfig.Get(sp.Rarity)
				local card = Instance.new("TextButton")
				card.Name = sp.Id
				card.Text = ""
				card.Size = UDim2.fromOffset(149, 117)
				card.Position = UDim2.fromOffset(144 + (idx - 1) % 3 * 159, 6 + math.floor((idx - 1) / 3) * 128)
				card.BackgroundColor3 = Color3.new(1, 1, 1)
				card.Parent = group
				UITheme.AddCorner(card, 10)
				UITheme.AddGradient(card, rarity.LightColor, rarity.DarkColor, 90)
				local border = UITheme.AddStroke(card, Color3.new(), 3, Enum.ApplyStrokeMode.Border)
				local scale = Instance.new("UIScale")
				scale.Parent = card
				scale.Scale = 0.6
				TweenService:Create(
					scale,
					TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, idx * 0.042),
					{ Scale = 1 }
				):Play()
				local function mark(active: boolean)
					border.Color = if active then UITheme.Colors.GoldLight else Color3.fromHex("070713")
					border.Thickness = if active then 4 else 2
				end
				selection[sp.Id] = mark
				mark(sp.Id == (selectedSpeciesId or "chick"))
				UITheme.Caption(card, "Name", if entry then sp.Name else "???", 3, 3, 143, 19)
				local vp = Instance.new("ViewportFrame")
				vp.BackgroundTransparency = 1
				vp.Position = UDim2.fromOffset(1, 21)
				vp.Size = UDim2.fromOffset(147, 77)
				vp.Parent = card
				table.insert(queue, function()
					if not vp.Parent then
						return
					end
					local model = MonsterFactory.Create(
						sp.Id,
						if entry then entry.BestSize else "Normal",
						"Normal",
						{ AddOutline = true, IncludeMutationVFX = false, IncludeTierDetail = false }
					)
					UITheme.PopulateViewportModel(vp, model, 159, 9, 1.17, not entry)
				end)
				UITheme.Caption(card, "Rarity", rarity.DisplayName, 4, 96, 141, 17)
				if entry then
					for j = 1, SizesConfig.Get(entry.BestSize).Order do
						local dot = Instance.new("Frame")
						dot.Position = UDim2.fromOffset(6, 24 + 8 * j)
						dot.Size = UDim2.fromOffset(6, 6)
						dot.BackgroundColor3 = SizesConfig.List[j].Color
						dot.Parent = card
						UITheme.AddCorner(dot, 4)
					end
				end
				card.MouseEnter:Connect(function()
					onHover()
					TweenService:Create(scale, TweenInfo.new(0.13), { Scale = 1.05 }):Play()
				end)
				card.MouseLeave:Connect(function()
					TweenService:Create(scale, TweenInfo.new(0.13), { Scale = 1 }):Play()
				end)
				local function choose()
					onClick()
					for id, highlight in selection do
						highlight(id == sp.Id)
					end
					selectedBiomeId = biome.Id
					selectedSpeciesId = sp.Id
					local latest = StateController:GetData()
					if latest then
						refreshDetailPanel(latest)
					end
				end
				card.Activated:Connect(choose)
				if idx == 1 then
					world.Activated:Connect(choose)
				end
			end
			y += h + 11
		end
	end
	if y == 6 then
		UITheme.Caption(list, "Completed", "All monsters discovered!", 18, 130, 602, 42, UITheme.Colors.GoldLight)
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
	list.CanvasPosition = saved
	if playTabTransition then
		list.Position = UDim2.fromOffset(0, 77)
		TweenService:Create(list, TweenInfo.new(0.22), { Position = UDim2.fromOffset(0, 59) }):Play()
	end
	task.defer(function()
		for i, build in queue do
			if i % 2 == 1 then
				RunService.Heartbeat:Wait()
			end
			if generation ~= current or not list.Parent then
				return
			end
			build()
		end
	end)
	refreshDetailPanel(data)
end

local function createDetailStatRow(
	parent: Instance,
	order: number,
	iconKey: string,
	initText: string,
	textCol: Color3
): TextLabel
	local row = Instance.new("Frame")
	row.Name = `DetailStat_{order}`
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 26)
	row.BackgroundColor3 = Color3.fromRGB(16, 28, 52)
	row.BackgroundTransparency = 0.16
	row.BorderSizePixel = 0
	row.ZIndex = 24
	row.Parent = parent
	UITheme.AddCorner(row, 8)
	UITheme.AddStroke(row, Color3.fromRGB(64, 114, 174), 1.5, Enum.ApplyStrokeMode.Border)

	local iconAsset = AssetsConfig.IconId(iconKey)
	if iconAsset and iconAsset ~= "" then
		local ic = Instance.new("ImageLabel")
		ic.Size = UDim2.fromOffset(18, 18)
		ic.Position = UDim2.new(0, 6, 0.5, 0)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.BackgroundTransparency = 1
		AssetsConfig.SetIcon(ic, iconKey)
		ic.ScaleType = Enum.ScaleType.Fit
		ic.ZIndex = 25
		ic.Parent = row
	end

	local lbl = UITheme.CreateChunkyLabel(row, "Val", initText, textCol, UITheme.Colors.DarkOutline, 1.8)
	lbl.Size = UDim2.new(1, -32, 0.84, 0)
	lbl.Position = UDim2.new(0, 28, 0.5, 0)
	lbl.AnchorPoint = Vector2.new(0, 0.5)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextScaled = false
	lbl.TextSize = 14
	lbl.ZIndex = 25
	return lbl
end

local function buildIndexUI(gui: ScreenGui)
	local panel = UITheme.CreateStorePanel(gui, {
		Name = "MonsterIndexModal",
		Title = "Monster Index",
		Theme = "Blue",
		Size = UDim2.fromOffset(968, 594),
		ZIndex = 20,
		OnHover = onHover,
		OnClose = function()
			onClick()
			StateController:CloseModals()
		end,
	})
	modalRoot = panel.Root
	local body = panel.Body

	-- Top progress bar uses the current roster size.
	local progBg = Instance.new("Frame")
	progBg.Name = "ProgressBar"
	progBg.Size = UDim2.fromOffset(644, 45)
	local catalog = Instance.new("Frame")
	catalog.Name = "WeaponIndex"
	catalog.BackgroundColor3 = Color3.fromRGB(12, 26, 51)
	catalog.Position = UDim2.fromOffset(0, 0)
	catalog.Size = UDim2.new(1, 0, 1, -40)
	catalog.ZIndex = 50
	catalog.Visible = false
	catalog.Parent = body
	UITheme.AddCorner(catalog, 12)
	local toggle = Instance.new("TextButton")
	toggle.Name = "SwitchIndex"
	toggle.Size = UDim2.fromOffset(142, 32)
	toggle.Position = UDim2.new(1, -252, 0.5, -16)
	toggle.BackgroundColor3 = Color3.fromRGB(24, 108, 183)
	toggle.TextColor3 = Color3.new(1, 1, 1)
	toggle.Text = "WEAPONS"
	toggle.Font = UITheme.FontBold
	UITheme.AttachButtonFeedback(toggle, onHover)
	toggle.TextSize = 15
	toggle.ZIndex = 51
	toggle.Parent = panel.Header
	UITheme.AddCorner(toggle, 10)
	local grid = Instance.new("UIGridLayout")
	grid.Parent = catalog
	grid.CellSize = UDim2.new(0.2, -5, 1 / 3, -5)
	grid.CellPadding = UDim2.fromOffset(5, 5)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	local labels: { [string]: TextLabel } = {}
	local summary =
		UITheme.CreateChunkyLabel(body, "WeaponCount", "", UITheme.Colors.White, UITheme.Colors.NearBlack, 2)
	summary.Size = progBg.Size
	summary.Position = UDim2.new(0, 0, 1, -36)
	summary.ZIndex = 49
	summary.Visible = false
	summary.TextScaled = false
	summary.TextSize = 18
	local function refresh(data: StateController.PlayerData)
		local count, total = 0, 0
		for id, label in labels do
			local equipped = data.EquippedWeaponId == id
			local owned = data.OwnedWeapons[id]
			total += 1
			if owned then
				count += 1
			end
			label.Text = if equipped then "EQUIPPED" elseif owned then "OWNED" else "LOCKED"
			label.TextColor3 = if equipped
				then Color3.fromRGB(255, 217, 99)
				elseif owned then Color3.fromRGB(107, 255, 183)
				else Color3.fromRGB(177, 191, 216)
		end
		summary.Text = `Weapons owned {count}/{total}`
	end
	maid:GiveTask(StateController.DataChanged:Connect(function(data)
		if catalog.Visible and StateController:GetActiveModal() == "Index" then
			refresh(data)
		end
	end))
	maid:GiveTask(StateController.ModalChanged:Connect(function(name)
		local data = StateController:GetData()
		if name == "Index" and catalog.Visible and data then
			refresh(data)
		end
	end))
	maid:Connect(toggle.Activated, function()
		onClick()
		if not catalog.Visible and not next(labels) then
			local weapons = require(Config:WaitForChild("Weapons"))
			local vox = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))
			local entries = table.clone(weapons.List)
			table.insert(entries, weapons.BlizzardReward)
			for order, item in entries do
				local card = Instance.new("Frame")
				card.Name = item.Id
				card.LayoutOrder = order
				card.BackgroundColor3 = Color3.fromRGB(23, 52, 87)
				card.Parent = catalog
				UITheme.AddCorner(card, 10)
				local vp = Instance.new("ViewportFrame")
				vp.BackgroundTransparency = 1
				vp.Size = UDim2.new(1, 0, 1, -42)
				vp.Ambient = Color3.fromRGB(212, 217, 230)
				vp.Parent = card
				local model = vox.CreateWeaponModel(item.Id, true)
				model.Parent = vp
				local box, size = model:GetBoundingBox()
				local cam = Instance.new("Camera")
				cam.Parent = vp
				cam.FieldOfView = 32
				cam.CFrame =
					CFrame.lookAt(box.Position + Vector3.new(0.15, 0, 1) * math.max(size.X, size.Y) * 2, box.Position)
				vp.CurrentCamera = cam
				local title = UITheme.CreateChunkyLabel(
					card,
					"NameLabel",
					item.Name,
					UITheme.Colors.White,
					UITheme.Colors.NearBlack,
					1.5
				)
				title.Position = UDim2.new(0.05, 0, 1, -42)
				title.Size = UDim2.fromScale(0.9, 0.135)
				title.TextScaled = true
				local status = Instance.new("TextLabel")
				status.BackgroundTransparency = 1
				status.Size = UDim2.new(1, 0, 0, 18)
				status.Position = UDim2.new(0, 0, 1, -21)
				status.TextSize = 12
				status.Font = Enum.Font.GothamBold
				status.Parent = card
				labels[item.Id] = status
			end
		end
		local data = StateController:GetData()
		if data then
			refresh(data)
		end
		catalog.Visible = not catalog.Visible
		summary.Visible = catalog.Visible
		progBg.Visible = not catalog.Visible
		toggle.Text = if catalog.Visible then "MONSTERS" else "WEAPONS"
		panel.TitleLabel.Text = if catalog.Visible then "Weapon Index" else "Monster Index"
	end)
	progBg.Position = UDim2.new(0, 0, 1, -49)
	progBg.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
	progBg.BorderSizePixel = 0
	progBg.ClipsDescendants = true
	progBg.ZIndex = 22
	progBg.Parent = body
	UITheme.AddCorner(progBg, 12)
	UITheme.AddStroke(progBg, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0.06, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 23
	fill.Parent = progBg
	UITheme.AddCorner(fill, 10)
	UITheme.AddGradient(fill, Color3.fromHex("CCFF65"), Color3.fromHex("55D70B"), 90)
	progressFill = fill

	local pLbl = UITheme.CreateChunkyLabel(
		progBg,
		"Label",
		`Unlocked 0/{MonstersConfig.TotalCount}  •  +0% Range bonus`,
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.5
	)
	pLbl.Size = UDim2.fromScale(0.80, 0.69)
	pLbl.Position = UDim2.fromScale(0.5, 0.5)
	pLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	pLbl.ZIndex = 25
	progressLbl = pLbl
	UITheme.PlaceIcon(progBg, "index", 43, 30, 23)

	-- =========================================================================
	for i, key in { "World", "Mystery", "Special" } do
		local tab = Instance.new("TextButton")
		tab.Size = UDim2.fromOffset(208, 48)
		tab.Position = UDim2.fromOffset(3 + (i - 1) * 215, 3)
		tab.Name = key
		tab.Text = ""
		tab.ZIndex = 23
		tab.Parent = body
		filters[key] = tab
		UITheme.AddCorner(tab, 10)
		UITheme.AddStroke(tab, Color3.new(), 2, Enum.ApplyStrokeMode.Border)
		UITheme.AddGradient(tab, Color3.new(1, 1, 1), Color3.fromHex("ACA3BF"), 90)
		Art.pattern(tab, 10, 2, 1)
		if i == 1 then
			UITheme.PlaceIcon(tab, "biome_starter_meadow", 38, 27, 24)
		else
			UITheme.Caption(
				tab,
				"Symbol",
				if i == 2 then "?" else "★",
				4,
				2,
				46,
				43,
				if i == 2 then Color3.fromHex("D16DFF") else UITheme.Colors.GoldLight
			)
		end
		UITheme.Caption(tab, "Title", key, 49, 9, 144, 30)
		UITheme.AttachButtonFeedback(tab, onHover)
		tab.Activated:Connect(function()
			local data = StateController:GetData()
			if not data or category == key then
				return
			end
			category = key
			onClick()
			rebuildIndexView(data, true)
		end)
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = "WorldCollection"
	list.Size = UDim2.fromOffset(648, 385)
	list.Position = UDim2.fromOffset(0, 59)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ZIndex = 22
	list.Parent = body
	collection = list
	-- RIGHT DETAIL PANEL (Rotating Monster on Pedestal + Sunburst Rays + Stats + Reward Trail)
	-- =========================================================================
	local detail = Instance.new("Frame")
	detail.Name = "DetailPanel"
	detail.Size = UDim2.fromOffset(286, 499)
	detail.Position = UDim2.fromScale(1, 0)
	detail.AnchorPoint = Vector2.new(1, 0)
	detail.BackgroundColor3 = Color3.new(1, 1, 1)
	detail.BorderSizePixel = 0
	detail.ClipsDescendants = true
	Art.pattern(detail, 11, 18, 1)
	detail.ZIndex = 22
	detail.Parent = body
	UITheme.AddCorner(detail, 16)
	UITheme.AddGradient(detail, Color3.fromHex("35363E"), Color3.fromHex("0A0B0F"), 90)
	UITheme.AddStroke(detail, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	-- Name Ribbon Banner at top of detail panel
	local dBanner = Instance.new("Frame")
	dBanner.Name = "NameBanner"
	dBanner.Size = UDim2.new(0.96, 0, 0, 37)
	dBanner.Position = UDim2.new(0.5, 0, 0, 161)
	dBanner.BackgroundTransparency = 1
	dBanner.AnchorPoint = Vector2.new(0.5, 0)
	dBanner.BackgroundColor3 = Color3.new(1, 1, 1)
	dBanner.BorderSizePixel = 0
	dBanner.ZIndex = 25
	dBanner.Parent = detail
	UITheme.AddCorner(dBanner, 10)
	UITheme.AddGradient(dBanner, UITheme.Colors.GoldLight, UITheme.Colors.GoldDark, 90)

	local dName = UITheme.CreateChunkyLabel(
		dBanner,
		"DetailName",
		"ROOT COLOSSUS",
		UITheme.Colors.White,
		UITheme.Colors.DarkOutline,
		2.6
	)
	dName.Size = UDim2.fromScale(0.92, 0.84)
	dName.Position = UDim2.fromScale(0.5, 0.5)
	dName.AnchorPoint = Vector2.new(0.5, 0.5)
	dName.ZIndex = 26
	detailNameLbl = dName

	-- Rarity Badge Pill directly beneath name banner
	local dRarPill = Instance.new("Frame")
	dRarPill.Name = "RarityBadge"
	dRarPill.Size = UDim2.fromOffset(122, 22)
	dRarPill.Position = UDim2.new(0.5, 0, 0, 201)
	dRarPill.AnchorPoint = Vector2.new(0.5, 0)
	dRarPill.BackgroundColor3 = Color3.fromRGB(28, 38, 62)
	dRarPill.BorderSizePixel = 0
	dRarPill.ZIndex = 25
	dRarPill.Parent = detail
	UITheme.AddCorner(dRarPill, 9)
	UITheme.AddStroke(dRarPill, UITheme.Colors.GoldLight, 1.8, Enum.ApplyStrokeMode.Border)
	detailRarityPill = dRarPill

	local dRar = UITheme.CreateChunkyLabel(
		dRarPill,
		"DetailRarity",
		"COMMON",
		UITheme.Colors.GoldLight,
		UITheme.Colors.DarkOutline,
		1.8
	)
	dRar.Size = UDim2.fromScale(0.92, 0.84)
	dRar.Position = UDim2.fromScale(0.5, 0.5)
	dRar.AnchorPoint = Vector2.new(0.5, 0.5)
	dRar.ZIndex = 26
	detailRarityLbl = dRar

	-- Pedestal Showcase Stage with Rotating Sunburst Rarity Rays!
	local stage = Instance.new("Frame")
	stage.Name = "ShowcaseStage"
	stage.Size = UDim2.new(0.92, 0, 0, 152)
	stage.Position = UDim2.new(0.5, 0, 0, 8)
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.BackgroundColor3 = UITheme.Colors.White
	UITheme.AddCorner(stage, 16)
	UITheme.AddStroke(stage, Color3.new(), 3)
	Art.pattern(stage, 10, 6, 1)
	stage.Size = UDim2.fromOffset(248, 152)
	Art.burst(stage, 126, 76)
	stage.ClipsDescendants = true
	stage.ZIndex = 23
	stage.Parent = detail
	detailNameBanner = stage
	UITheme.AddGradient(stage, UITheme.Colors.White, UITheme.Colors.TextMuted)

	-- Spinning Rarity Sunburst Rays behind the 3D Viewport!
	local rays = Instance.new("Frame")
	rays.Name = "RarityRays"
	rays.Size = UDim2.fromOffset(160, 160)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.BackgroundTransparency = 1
	rays.ZIndex = 23
	rays.Parent = stage
	detailRaysHolder = rays

	for i = 1, 10 do
		local beam = Instance.new("Frame")
		beam.Size = UDim2.fromOffset(12, 160)
		beam.Position = UDim2.fromScale(0.5, 0.5)
		beam.AnchorPoint = Vector2.new(0.5, 0.5)
		beam.Rotation = (i - 1) * 18
		beam.BackgroundColor3 = UITheme.Colors.GoldLight
		beam.BackgroundTransparency = 0.78
		beam.BorderSizePixel = 0
		beam.ZIndex = 23
		beam.Parent = rays
	end

	if AssetsConfig.VFX.SoftGlow ~= "" then
		local glow = Instance.new("ImageLabel")
		glow.Name = "StageGlow"
		glow.Size = UDim2.fromScale(0.95, 0.95)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.BackgroundTransparency = 1
		glow.Image = AssetsConfig.VFX.SoftGlow
		glow.ImageColor3 = UITheme.Colors.GoldLight
		glow.ImageTransparency = 0.42
		glow.ZIndex = 24
		glow.Parent = stage
		detailGlowImg = glow
	end

	local dVP = Instance.new("ViewportFrame")
	dVP.Name = "DetailVP"
	dVP.Size = UDim2.fromScale(1, 1)
	dVP.BackgroundTransparency = 1
	dVP.ZIndex = 25
	dVP.Parent = stage
	detailVP = dVP

	-- 4 Stat Rows with Icons (Base $/s, Caught Count, Best Size, Required Range)
	local statList = Instance.new("Frame")
	statList.Name = "StatRows"
	statList.Size = UDim2.new(0.9, 0, 0, 114)
	statList.Position = UDim2.new(0.5, 0, 0, 25)
	statList.Visible = false
	statList.ZIndex = 34
	local inspect = Instance.new("TextButton")
	inspect.Text = "i"
	inspect.Name = "Stats"
	inspect.Font = UITheme.FontBold
	inspect.TextSize = 20
	inspect.TextColor3 = Color3.new(1, 1, 1)
	inspect.BackgroundColor3 = Color3.fromHex("192341")
	inspect.Size = UDim2.fromOffset(28, 28)
	inspect.Position = UDim2.fromOffset(244, 166)
	inspect.ZIndex = 36
	inspect.Parent = detail
	UITheme.AddCorner(inspect, 15)
	inspect.Activated:Connect(function()
		statList.Visible = not statList.Visible
		stage.Visible = not statList.Visible
		inspect.Text = if statList.Visible then "×" else "i"
	end)
	statList.AnchorPoint = Vector2.new(0.5, 0)
	statList.BackgroundTransparency = 1
	statList.ZIndex = 34
	statList.Parent = detail

	local stLay = Instance.new("UIListLayout")
	stLay.Padding = UDim.new(0, 3)
	stLay.SortOrder = Enum.SortOrder.LayoutOrder
	stLay.Parent = statList

	detailStatIncome = createDetailStatRow(statList, 1, "coin", "BASE: $0/s", UITheme.Colors.GreenLight)
	detailStatCaught = createDetailStatRow(statList, 2, "dice_gold", "CAUGHT: 0", UITheme.Colors.White)
	detailStatBest = createDetailStatRow(statList, 3, "tab_boosts", "BEST SIZE: —", UITheme.Colors.GoldLight)
	detailStatRange = createDetailStatRow(statList, 4, "crosshair", "REQ RANGE: 0m", UITheme.Colors.CyanLight)

	-- Biome Reward Trail Section + Icon + CLAIM / EQUIP / LOCKED Button
	local trailBox = Instance.new("Frame")
	trailBox.Name = "BiomeTrailReward"
	trailBox.Size = UDim2.new(0.96, 0, 0, 246)
	trailBox.Position = UDim2.new(0.5, 0, 1, -8)
	trailBox.AnchorPoint = Vector2.new(0.5, 1)
	trailBox.BackgroundColor3 = Color3.fromHex("191724")
	Art.pattern(trailBox, 10, 9, 1)
	trailBox.BorderSizePixel = 0
	trailBox.ZIndex = 24
	trailBox.Parent = detail
	UITheme.AddCorner(trailBox, 12)
	UITheme.AddStroke(trailBox, UITheme.Colors.GoldLight, 2.2, Enum.ApplyStrokeMode.Border)

	local tIcon = Instance.new("ImageLabel")
	tIcon.Name = "TrailRewardIcon"
	tIcon.Size = UDim2.fromOffset(108, 108)
	tIcon.Position = UDim2.fromOffset(0, 25)
	tIcon.BackgroundTransparency = 1
	tIcon.Image = AssetsConfig.Icons.trail_starter_meadow
	tIcon.ScaleType = Enum.ScaleType.Fit
	tIcon.ZIndex = 25
	tIcon.Parent = trailBox
	trailRewardIconImg = tIcon

	local tName = UITheme.CreateChunkyLabel(
		trailBox,
		"TrailName",
		"EMERALD BREEZE TRAIL",
		UITheme.Colors.GreenLight,
		UITheme.Colors.NearBlack,
		2
	)
	tName.Size = UDim2.fromOffset(155, 63)
	tName.TextWrapped = true
	tName.Position = UDim2.fromOffset(108, 30)
	tName.TextXAlignment = Enum.TextXAlignment.Left
	tName.ZIndex = 25
	trailNameLbl = tName

	local tBonus = UITheme.CreateChunkyLabel(
		trailBox,
		"TrailBonus",
		"+5% PERMANENT CASH • 0/6",
		UITheme.Colors.GoldLight,
		UITheme.Colors.NearBlack,
		1.8
	)
	tBonus.Size = UDim2.fromOffset(252, 29)
	tBonus.Position = UDim2.fromOffset(12, 121)
	tBonus.TextXAlignment = Enum.TextXAlignment.Center
	tBonus.ZIndex = 25
	trailBonusLbl = tBonus

	local tBtn, tBtnTitle = UITheme.CreateGlossyButton(trailBox, {
		Name = "TrailActionBtn",
		Text = "LOCKED (0/6)",
		Size = UDim2.new(0.9, 0, 0, 70),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			onClick()
			if selectedBiomeId == "mystery" then
				StateController.ToastReceived:Fire(
					"★ Mystery species have a 0.2% (1 in 500) chance on ANY hunt!",
					Color3.fromRGB(196, 118, 255)
				)
				return
			end
			task.spawn(function()
				local res = RemotesRegistry.Get().Functions.ClaimBiomeTrail:InvokeServer(selectedBiomeId)
				if typeof(res) == "table" and res.Ok then
					AudioController:Play2D("RewardFanfare")
					if res.Message then
						StateController.ToastReceived:Fire(res.Message, UITheme.Colors.GoldLight)
					end
				else
					AudioController:Play2D("ErrorBuzz")
					StateController.ToastReceived:Fire(
						(typeof(res) == "table" and res.Message) or "Unlock all 6 species in this biome first!",
						UITheme.Colors.RedLight
					)
				end
			end)
		end,
	})
	tBtn.ZIndex = 26
	trailActionBtn = tBtn
	trailActionTitle = tBtnTitle
end

function IndexUIController:Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "MonsterIndexUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 46
	gui.Parent = playerGui
	maid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(1036, 730))

	buildIndexUI(gui)
end

function IndexUIController:Start()
	maid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		if StateController:GetActiveModal() == "Index" then
			rebuildIndexView(data, false)
		end
	end))

	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		local open = modalName == "Index"
		if modalRoot then
			if open then
				modalRoot.Visible = true
				local data = StateController:GetData()
				if data then
					rebuildIndexView(data, false)
				end
				UITheme.AnimateModalOpen(modalRoot)
			elseif modalRoot.Visible then
				UITheme.AnimateModalClose(modalRoot)
			end
		end
	end))

	-- Smoothly rotate detail monster on pedestal + spin sunburst rarity rays + gently bob mini-island!
	maid:Connect(RunService.RenderStepped, function(dt: number)
		if not (modalRoot and modalRoot.Visible) then
			return
		end
		local now = os.clock()
		if detailRaysHolder then
			detailRaysHolder.Rotation = (detailRaysHolder.Rotation + dt * 24) % 360
		end
		if rotatingDetailModel and rotatingDetailModel.Parent then
			local bob = math.sin(now * 2.1) * 0.12
			local spin = math.sin(now * 1.4) * 0.39 - 0.14
			rotatingDetailModel:PivotTo(CFrame.new(0, bob, 0) * CFrame.Angles(0, spin, 0) * rotatingDetailBaseCF)
		end
	end)
end

return IndexUIController
