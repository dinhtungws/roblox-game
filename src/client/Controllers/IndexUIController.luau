--!strict

-- IndexUIController (Full Redesign matching Gemini Animal Index reference + roblox-ui-style):
--   - Top: Ornate gold "ANIMAL INDEX" banner, glossy progress bar "Unlocked X/30 • +Y% Range bonus", red X close button
--   - Left column: 5 Biome tabs with uploaded biome thumbnail PNG + "x/6" progress + active highlight
--   - Main center area:
--       Top: Wide Biome Banner with themed sky, biome name, and live 3D ViewportFrame of that biome's voxel island
--       Bottom: 3x2 Grid of Animal Cards with rarity-colored frame + glow, 3D ViewportFrame (full color when discovered,
--               solid black silhouette + lock icon when not), rarity pill, 6 small size-tier icons, selected card pops (scale 1.08)
--   - Right Detail Panel: Large slowly-rotating 3D ViewportFrame on a glowing pedestal with spinning rarity rays behind it,
--       name banner, rarity tag, Base $/s, Caught count, Best size, Required Range, and Biome Reward Trail + LOCKED/CLAIM/CLAIMED button
--   - Smooth tab switch animation (slide + fade) and UI sounds

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local AnimalsConfig = require(Config:WaitForChild("Animals"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local AnimalFactory = require(Shared:WaitForChild("Voxels"):WaitForChild("AnimalFactory"))
local Maid = require(Shared:WaitForChild("Maid"))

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
local tabsContainer: Frame? = nil
local mainAreaWrapper: CanvasGroup? = nil
local biomeBannerGrad: UIGradient? = nil
local biomeBannerTitle: TextLabel? = nil
local biomeBannerSub: TextLabel? = nil
local biomeProgFill: Frame? = nil
local biomeProgFillGrad: UIGradient? = nil
local biomeProgLbl: TextLabel? = nil
local biomeProgRewardIcon: ImageLabel? = nil
local biomeIslandVP: ViewportFrame? = nil
local gridFrame: Frame? = nil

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
local bobbingIslandModel: Model? = nil
local bobbingIslandBaseCF: CFrame = CFrame.identity
local currentIslandBiomeId = ""

local selectedBiomeId = BiomesConfig.List[1].Id
local selectedSpeciesId: string? = nil

local BIOME_TRAIL_ICON_KEYS: { [string]: string } = {
	starter_meadow = "trail_starter_meadow",
	desert_canyon = "trail_desert_canyon",
	snow_peak = "trail_snow_peak",
	robot_city = "trail_robot_city",
	alien_planet = "trail_alien_planet",
}

local BIOME_SKY_COLORS: { [string]: { Top: Color3, Bot: Color3 } } = {
	starter_meadow = { Top = Color3.fromRGB(92, 198, 255), Bot = Color3.fromRGB(204, 240, 255) },
	desert_canyon = { Top = Color3.fromRGB(255, 166, 72), Bot = Color3.fromRGB(255, 228, 164) },
	snow_peak = { Top = Color3.fromRGB(110, 188, 252), Bot = Color3.fromRGB(224, 246, 255) },
	robot_city = { Top = Color3.fromRGB(48, 72, 134), Bot = Color3.fromRGB(98, 152, 224) },
	alien_planet = { Top = Color3.fromRGB(94, 38, 178), Bot = Color3.fromRGB(178, 86, 244) },
}

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local function countUnlockedInBiome(data: StateController.PlayerData, biomeId: string): (number, number)
	local list = AnimalsConfig.GetForBiome(biomeId)
	local unlocked = 0
	for _, sp in list do
		if data.Index.Unlocked[sp.Id] ~= nil then
			unlocked += 1
		end
	end
	return unlocked, #list
end

-- Builds a charming floating voxel mini-island matching the selected biome for the wide banner!
local function createBiomeMiniIsland(biome: BiomesConfig.BiomeConfig): Model
	local m = Instance.new("Model")
	m.Name = `MiniIsland_{biome.Id}`

	local function part(name: string, sz: Vector3, pos: Vector3, col: Color3, mat: Enum.Material?, rotY: number?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = sz
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY or 0), 0)
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.Parent = m
		return p
	end

	-- 4x4 checkerboard top crust + tapered rocky underside
	local tile = 2.0
	for ix = -1.5, 1.5, 1 do
		for iz = -1.5, 1.5, 1 do
			local even = (math.floor(ix + 2) + math.floor(iz + 2)) % 2 == 0
			part(
				"TopTile",
				Vector3.new(tile, 0.9, tile),
				Vector3.new(ix * tile, 0.45, iz * tile),
				if even then biome.FloorColorA else biome.FloorColorB
			)
		end
	end
	part("UnderTier1", Vector3.new(6.8, 1.4, 6.8), Vector3.new(0, -0.7, 0), biome.WallColorA)
	part("UnderTier2", Vector3.new(4.8, 1.4, 4.8), Vector3.new(0, -2.0, 0), biome.WallColorB)
	part("UnderTip", Vector3.new(2.4, 1.2, 2.4), Vector3.new(0, -3.2, 0), biome.WallColorB)

	-- Floating satellite rock cube
	part("MiniCube", Vector3.new(1.1, 0.9, 1.1), Vector3.new(4.8, -0.5, 2.6), biome.FloorColorA)
	part("MiniCubeBot", Vector3.new(1.1, 0.6, 1.1), Vector3.new(4.8, -1.25, 2.6), biome.WallColorA)

	-- Biome-specific miniature voxel landmarks!
	if biome.Order == 1 then
		-- Starter Meadow: two lush voxel trees + stones + flowers
		for _, tPos in { Vector3.new(-2.2, 0.9, -2.0), Vector3.new(2.3, 0.9, -1.8) } do
			part("Trunk", Vector3.new(0.85, 2.2, 0.85), tPos + Vector3.new(0, 1.1, 0), Color3.fromRGB(116, 74, 42))
			part("LeafA", Vector3.new(2.5, 1.4, 2.5), tPos + Vector3.new(0, 2.6, 0), Color3.fromRGB(58, 178, 72))
			part("LeafB", Vector3.new(1.6, 1.1, 1.6), tPos + Vector3.new(0, 3.7, 0), Color3.fromRGB(98, 224, 92))
		end
		part("Rock", Vector3.new(1.2, 0.85, 1.1), Vector3.new(0.6, 1.3, -2.2), Color3.fromRGB(154, 162, 176))
		part(
			"Flower1",
			Vector3.new(0.45, 0.35, 0.45),
			Vector3.new(-1.2, 1.05, 1.8),
			Color3.fromRGB(255, 232, 82),
			Enum.Material.Neon
		)
		part(
			"Flower2",
			Vector3.new(0.45, 0.35, 0.45),
			Vector3.new(1.4, 1.05, 2.0),
			Color3.fromRGB(255, 118, 168),
			Enum.Material.Neon
		)
	elseif biome.Order == 2 then
		-- Desert Canyon: cacti + sandstone mesa arch + sun gem
		part("MesaA", Vector3.new(2.2, 2.8, 2.0), Vector3.new(-2.0, 2.3, -2.0), biome.WallColorA)
		part("MesaTop", Vector3.new(2.4, 0.6, 2.2), Vector3.new(-2.0, 3.9, -2.0), biome.FloorColorA)
		part("CactusTrunk", Vector3.new(0.75, 2.6, 0.75), Vector3.new(2.0, 2.2, -0.8), Color3.fromRGB(64, 186, 78))
		part("CactusArm", Vector3.new(1.6, 0.55, 0.6), Vector3.new(2.5, 2.4, -0.8), Color3.fromRGB(64, 186, 78))
		part("CactusTip", Vector3.new(0.55, 0.9, 0.55), Vector3.new(3.0, 2.9, -0.8), Color3.fromRGB(78, 212, 92))
		part(
			"DesertGold",
			Vector3.new(0.8, 0.8, 0.8),
			Vector3.new(0.2, 1.3, 1.4),
			Color3.fromRGB(255, 186, 48),
			Enum.Material.Neon,
			45
		)
	elseif biome.Order == 3 then
		-- Snow Peak: frosted spruce + glowing ice crystal spire
		part(
			"IceSpireA",
			Vector3.new(1.6, 3.8, 1.6),
			Vector3.new(-1.8, 2.8, -1.8),
			Color3.fromRGB(128, 232, 255),
			Enum.Material.Neon,
			20
		)
		part(
			"IceSpireB",
			Vector3.new(1.1, 2.4, 1.1),
			Vector3.new(-0.5, 2.1, -2.2),
			Color3.fromRGB(186, 246, 255),
			Enum.Material.Ice,
			-15
		)
		part("PineTrunk", Vector3.new(0.75, 1.6, 0.75), Vector3.new(2.1, 1.7, -1.0), Color3.fromRGB(108, 68, 38))
		part("PineTier1", Vector3.new(2.4, 1.1, 2.4), Vector3.new(2.1, 2.6, -1.0), Color3.fromRGB(48, 146, 152))
		part("PineSnow", Vector3.new(1.9, 0.7, 1.9), Vector3.new(2.1, 3.5, -1.0), Color3.fromRGB(244, 250, 255))
	elseif biome.Order == 4 then
		-- Robot City: metallic cyber towers with neon cyan rings
		part(
			"TowerA",
			Vector3.new(2.0, 3.6, 2.0),
			Vector3.new(-1.9, 2.7, -1.8),
			Color3.fromRGB(56, 68, 96),
			Enum.Material.Metal
		)
		part(
			"RingA",
			Vector3.new(2.2, 0.45, 2.2),
			Vector3.new(-1.9, 3.6, -1.8),
			Color3.fromRGB(56, 216, 255),
			Enum.Material.Neon
		)
		part(
			"TowerB",
			Vector3.new(1.6, 2.6, 1.6),
			Vector3.new(2.0, 2.2, -1.4),
			Color3.fromRGB(72, 86, 118),
			Enum.Material.Metal
		)
		part(
			"RingB",
			Vector3.new(1.8, 0.4, 1.8),
			Vector3.new(2.0, 3.1, -1.4),
			Color3.fromRGB(250, 204, 21),
			Enum.Material.Neon
		)
		part(
			"CorePad",
			Vector3.new(1.6, 0.35, 1.6),
			Vector3.new(0, 1.1, 1.2),
			Color3.fromRGB(56, 232, 255),
			Enum.Material.Neon
		)
	else
		-- Alien Planet: glowing neon violet & mint crystals + floating meteor
		part(
			"CrystalA",
			Vector3.new(1.3, 3.6, 1.3),
			Vector3.new(-2.0, 2.7, -1.8),
			Color3.fromRGB(192, 92, 255),
			Enum.Material.Neon,
			28
		)
		part(
			"CrystalB",
			Vector3.new(1.0, 2.5, 1.0),
			Vector3.new(1.8, 2.2, -1.6),
			Color3.fromRGB(45, 232, 198),
			Enum.Material.Neon,
			-24
		)
		part(
			"CrystalC",
			Vector3.new(0.8, 1.8, 0.8),
			Vector3.new(-0.6, 1.8, 1.6),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.Neon,
			12
		)
		part(
			"OrbitOrb",
			Vector3.new(1.1, 1.1, 1.1),
			Vector3.new(2.8, 3.8, 1.2),
			Color3.fromRGB(255, 168, 56),
			Enum.Material.Neon,
			45
		)
	end

	return m
end

local function updateBiomeIslandBanner(biome: BiomesConfig.BiomeConfig, unlockedCount: number, totalCount: number)
	if biomeBannerTitle then
		biomeBannerTitle.Text = string.upper(biome.Name)
	end
	if biomeBannerSub then
		local reqStr = if biome.UnlockRange > 0
			then `BIOME UNLOCK: {NumberFormat.Range(biome.UnlockRange)} RANGE`
			else "ALL SPECIES HUNTABLE"
		biomeBannerSub.Text = reqStr
	end

	-- Per-biome progress bar filling to 100% to unlock the biome trail + permanent cash buff!
	local bTotal = math.max(1, totalCount)
	local ratio = math.clamp(unlockedCount / bTotal, 0, 1)
	local isComplete = unlockedCount >= bTotal
	if biomeProgFill then
		TweenService:Create(biomeProgFill, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(if ratio > 0 then math.max(0.06, ratio) else 0, 1),
		}):Play()
	end
	if biomeProgFillGrad then
		if isComplete then
			biomeProgFillGrad.Color = ColorSequence.new(UITheme.Colors.GoldLight, UITheme.Colors.GoldDark)
		else
			biomeProgFillGrad.Color =
				ColorSequence.new(biome.TrailColor:Lerp(Color3.new(1, 1, 1), 0.25), biome.TrailColor)
		end
	end
	if biomeProgLbl then
		local pct = math.floor(ratio * 100 + 0.5)
		biomeProgLbl.Text = if isComplete
			then `{unlockedCount}/{bTotal} (100%)  •  COMPLETE!`
			else `{unlockedCount}/{bTotal} ({pct}%)`
	end
	if biomeProgRewardIcon then
		local tKey = BIOME_TRAIL_ICON_KEYS[biome.Id]
		local tAsset = if tKey then (AssetsConfig.Icons :: { [string]: string })[tKey] else ""
		biomeProgRewardIcon.Image = tAsset or ""
	end

	local sky = BIOME_SKY_COLORS[biome.Id] or { Top = biome.BannerColor, Bot = Color3.fromRGB(220, 240, 255) }
	if biomeBannerGrad then
		biomeBannerGrad.Color = ColorSequence.new(sky.Top, sky.Bot)
	end

	if biomeIslandVP and currentIslandBiomeId ~= biome.Id then
		currentIslandBiomeId = biome.Id
		local island = createBiomeMiniIsland(biome)
		local vp = biomeIslandVP
		vp:ClearAllChildren()
		vp.BackgroundTransparency = 1
		vp.Ambient = Color3.fromRGB(230, 240, 255)
		vp.LightColor = Color3.fromRGB(255, 252, 244)
		vp.LightDirection = Vector3.new(-0.7, -1.1, -0.8)

		local wm = Instance.new("WorldModel")
		wm.Parent = vp
		island.Parent = wm

		local cf, sz = island:GetBoundingBox()
		local pivot = Instance.new("Part")
		pivot.Name = "IslandPivot"
		pivot.Size = Vector3.new(0.2, 0.2, 0.2)
		pivot.CFrame = CFrame.new(0, 0, 0)
		pivot.Transparency = 1
		pivot.Anchored = true
		pivot.Parent = island
		island.PrimaryPart = pivot

		local shift = CFrame.new(-cf.Position)
		for _, d in island:GetDescendants() do
			if d:IsA("BasePart") and d ~= pivot then
				d.CFrame = shift * d.CFrame
			end
		end

		local baseCF = CFrame.Angles(0, math.rad(34), 0)
		island:PivotTo(baseCF)
		bobbingIslandModel = island
		bobbingIslandBaseCF = baseCF

		local maxDim = math.max(sz.X, sz.Y, sz.Z, 4)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 44
		cam.CFrame = CFrame.lookAt(Vector3.new(0, maxDim * 0.62, maxDim * 1.48), Vector3.new(0, -0.2, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
end

local function refreshDetailPanel(data: StateController.PlayerData)
	local biome = BiomesConfig.Get(selectedBiomeId) or BiomesConfig.List[1]
	local biomeSpecies = AnimalsConfig.GetForBiome(biome.Id)

	local sp: AnimalsConfig.AnimalSpeciesConfig? = if selectedSpeciesId
		then AnimalsConfig.Get(selectedSpeciesId)
		else nil
	if not sp or sp.BiomeId ~= biome.Id then
		sp = biomeSpecies[1]
		selectedSpeciesId = if sp then sp.Id else nil
	end

	if sp and detailVP then
		local entry = data.Index.Unlocked[sp.Id]
		local isUnlocked = entry ~= nil
		local rarity = RaritiesConfig.Get(sp.Rarity)

		local displayTier = if isUnlocked and entry then entry.BestSize else "Normal"
		local model = AnimalFactory.Create(sp.Id, displayTier, "Normal", {
			AddOutline = true,
			IncludeMutationVFX = false,
			IncludeTierDetail = isUnlocked,
		})
		local turnModel, baseCF = UITheme.PopulateTurntableViewport(detailVP, model, {
			PedestalColor = if isUnlocked then rarity.PrimaryColor else Color3.fromRGB(92, 104, 134),
			PedestalBaseColor = if isUnlocked then rarity.DarkColor else Color3.fromRGB(36, 44, 64),
			YawDeg = 28,
			PitchDeg = 16,
			ZoomMult = 1.46,
			HoverGap = 0.25,
			Silhouette = not isUnlocked,
		})
		rotatingDetailModel = turnModel
		rotatingDetailBaseCF = baseCF

		if detailNameLbl then
			detailNameLbl.Text = if isUnlocked then string.upper(sp.Name) else "??? UNDISCOVERED"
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
			detailStatRange.Text = `BIOME REQ: {NumberFormat.Range(biome.UnlockRange)}`
		end
	end

	-- Biome Reward Trail card (LOCKED -> CLAIM -> EQUIP TRAIL -> EQUIPPED, one trail at a time!)
	local bUnlocked, bTotal = countUnlockedInBiome(data, biome.Id)
	local isClaimed = data.Index.ClaimedTrails[biome.Id] == true
	local isEquipped = data.Index.EquippedTrail == biome.Id
	local bonusPct = math.floor(biome.TrailCashBonus * 100 + 0.5)

	if trailRewardIconImg then
		local tKey = BIOME_TRAIL_ICON_KEYS[biome.Id]
		local tAsset = if tKey then (AssetsConfig.Icons :: { [string]: string })[tKey] else ""
		trailRewardIconImg.Image = tAsset or ""
	end
	if trailNameLbl then
		trailNameLbl.Text = string.upper(biome.TrailName)
		trailNameLbl.TextColor3 = biome.TrailColor
	end
	if trailBonusLbl then
		local activeTag = if isClaimed then "ACTIVE" else `{bUnlocked}/{bTotal}`
		trailBonusLbl.Text = `+{bonusPct}% PERMANENT CASH  •  {activeTag}`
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

local function animateTabSwitch()
	local wrap = mainAreaWrapper
	if not wrap then
		return
	end
	wrap.GroupTransparency = 0.65
	wrap.Position = UDim2.fromOffset(188, 42)
	TweenService:Create(wrap, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
		Position = UDim2.fromOffset(172, 42),
	}):Play()
end

local function rebuildIndexView(data: StateController.PlayerData, playTabTransition: boolean?)
	-- Top overall progress bar ("Unlocked X/30 • +Y% Range bonus")
	local totalUnlocked = 0
	for _ in pairs(data.Index.Unlocked) do
		totalUnlocked += 1
	end
	local totalSpecies = math.max(1, AnimalsConfig.TotalCount)
	local ratio = math.clamp(totalUnlocked / totalSpecies, 0, 1)
	if progressFill then
		TweenService:Create(progressFill, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
	end
	if progressLbl then
		progressLbl.Text = `Collected {totalUnlocked}/{totalSpecies}  •  +{totalUnlocked * 2}% Range`
	end

	-- Left Column: 5 Biome Tabs with uploaded thumbnail picture + "x/6" progress
	local tabs = tabsContainer
	if tabs then
		for _, c in tabs:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end

		for _, biome in BiomesConfig.List do
			local bUnlocked, bTotal = countUnlockedInBiome(data, biome.Id)
			local isSelected = (biome.Id == selectedBiomeId)

			local tabBtn = Instance.new("TextButton")
			tabBtn.Name = "Tab_" .. biome.Id
			tabBtn.LayoutOrder = biome.Order
			tabBtn.Size = UDim2.new(1, 0, 0, 78)
			tabBtn.BackgroundColor3 = Color3.new(1, 1, 1)
			tabBtn.AutoButtonColor = false
			tabBtn.BorderSizePixel = 0
			tabBtn.Text = ""
			tabBtn.ZIndex = 23
			tabBtn.Parent = tabs
			UITheme.AddCorner(tabBtn, 14)

			local topCol = if isSelected
				then biome.BannerColor:Lerp(UITheme.Colors.White, 0.16)
				else biome.BannerColor:Lerp(Color3.fromRGB(30, 46, 76), 0.68)
			local botCol = if isSelected
				then biome.BannerColor:Lerp(Color3.fromRGB(16, 26, 48), 0.35)
				else Color3.fromRGB(20, 32, 56)
			UITheme.AddGradient(tabBtn, topCol, botCol, 90)
			UITheme.AddStroke(
				tabBtn,
				if isSelected then UITheme.Colors.GoldLight else Color3.fromRGB(92, 134, 186),
				if isSelected then 3.5 else 2,
				Enum.ApplyStrokeMode.Border
			)

			-- Inner gloss
			local g = Instance.new("Frame")
			g.Size = UDim2.fromScale(0.92, 0.36)
			g.Position = UDim2.fromScale(0.5, 0.06)
			g.AnchorPoint = Vector2.new(0.5, 0)
			g.BackgroundColor3 = Color3.new(1, 1, 1)
			g.BackgroundTransparency = if isSelected then 0.78 else 0.88
			g.BorderSizePixel = 0
			g.ZIndex = 24
			g.Parent = tabBtn
			UITheme.AddCorner(g, 10)

			local thumb = Instance.new("ViewportFrame")
			thumb.Name = "BiomeTile"
			thumb.Size = UDim2.fromOffset(60, 60)
			thumb.Position = UDim2.new(0, 2, 0.5, 0)
			thumb.AnchorPoint = Vector2.new(0, 0.5)
			thumb.ZIndex = 25
			thumb.Parent = tabBtn
			UITheme.PopulateViewportModel(thumb, createBiomeMiniIsland(biome), 38, 31, 1.8)

			local tabName = UITheme.CreateChunkyLabel(
				tabBtn,
				"BiomeTitle",
				biome.IconText,
				UITheme.Colors.White,
				UITheme.Colors.DarkOutline,
				2.4
			)
			tabName.Size = UDim2.new(1, -68, 0, 26)
			tabName.Position = UDim2.fromOffset(64, 12)
			tabName.TextXAlignment = Enum.TextXAlignment.Left
			tabName.ZIndex = 25

			local progTxt = UITheme.CreateChunkyLabel(
				tabBtn,
				"Progress",
				`{bUnlocked} / {bTotal}`,
				if bUnlocked >= bTotal and bTotal > 0 then UITheme.Colors.GreenLight else UITheme.Colors.GoldLight,
				UITheme.Colors.NearBlack,
				2
			)
			progTxt.Size = UDim2.new(1, -68, 0, 22)
			progTxt.Position = UDim2.fromOffset(64, 40)
			progTxt.TextXAlignment = Enum.TextXAlignment.Left
			progTxt.ZIndex = 25
			local meter = Instance.new("Frame")
			meter.Size = UDim2.new(1, -76, 0, 5)
			meter.Position = UDim2.fromOffset(64, 64)
			meter.BackgroundColor3 = Color3.fromRGB(10, 18, 38)
			meter.BorderSizePixel = 0
			meter.ZIndex = 25
			meter.Parent = tabBtn
			UITheme.AddCorner(meter, 3)
			local completed = Instance.new("Frame")
			completed.Size = UDim2.fromScale(bUnlocked / math.max(1, bTotal), 1)
			completed.BackgroundColor3 = biome.BannerColor
			completed.BorderSizePixel = 0
			completed.ZIndex = 26
			completed.Parent = meter
			UITheme.AddCorner(completed, 3)

			local sc = Instance.new("UIScale")
			sc.Scale = if isSelected then 1 else 1.0
			sc.Parent = tabBtn

			tabBtn.MouseEnter:Connect(function()
				onHover()
				TweenService
					:Create(sc, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.025 })
					:Play()
			end)
			tabBtn.MouseLeave:Connect(function()
				TweenService:Create(sc, TweenInfo.new(0.1), { Scale = if isSelected then 1 else 1.0 }):Play()
			end)
			tabBtn.Activated:Connect(function()
				if selectedBiomeId == biome.Id then
					return
				end
				onClick()
				selectedBiomeId = biome.Id
				selectedSpeciesId = nil
				local latest = StateController:GetData()
				if latest then
					rebuildIndexView(latest, true)
				end
			end)
		end
	end

	-- Wide Biome Banner at top of Main Area
	local activeBiome = BiomesConfig.Get(selectedBiomeId) or BiomesConfig.List[1]
	local bUnlocked, bTotal = countUnlockedInBiome(data, activeBiome.Id)
	updateBiomeIslandBanner(activeBiome, bUnlocked, bTotal)

	-- Center 3x2 Grid of Animal Cards
	local grid = gridFrame
	if grid then
		for _, c in grid:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end

		local speciesList = AnimalsConfig.GetForBiome(selectedBiomeId)
		for idx, sp in speciesList do
			local entry = data.Index.Unlocked[sp.Id]
			local unlocked = entry ~= nil
			local rarity = RaritiesConfig.Get(sp.Rarity)
			local isSel = (sp.Id == selectedSpeciesId) or (selectedSpeciesId == nil and idx == 1)
			if isSel and selectedSpeciesId == nil then
				selectedSpeciesId = sp.Id
			end

			local card = Instance.new("TextButton")
			card.Name = "Species_" .. sp.Id
			card.LayoutOrder = idx
			card.BackgroundColor3 = Color3.new(1, 1, 1)
			card.AutoButtonColor = false
			card.BorderSizePixel = 0
			card.Text = ""
			card.ZIndex = if isSel then 28 else 24
			card.Parent = grid
			UITheme.AddCorner(card, 14)

			if unlocked then
				UITheme.AddGradient(card, rarity.PrimaryColor:Lerp(Color3.new(1, 1, 1), 0.14), rarity.DarkColor, 90)
			else
				UITheme.AddGradient(card, Color3.fromRGB(38, 50, 82), Color3.fromRGB(20, 26, 42), 90)
			end
			UITheme.AddStroke(
				card,
				if isSel
					then UITheme.Colors.GoldLight
					elseif unlocked then rarity.LightColor
					else Color3.fromRGB(72, 86, 118),
				if isSel then 4 else 2.5,
				Enum.ApplyStrokeMode.Border
			)

			-- Rarity glow halo behind discovered animal
			if unlocked and AssetsConfig.VFX.SoftGlow ~= "" then
				local glow = Instance.new("ImageLabel")
				glow.Name = "RarityGlow"
				glow.Size = UDim2.fromScale(1.05, 0.8)
				glow.Position = UDim2.fromScale(0.5, 0.42)
				glow.AnchorPoint = Vector2.new(0.5, 0.5)
				glow.BackgroundTransparency = 1
				glow.Image = AssetsConfig.VFX.SoftGlow
				glow.ImageColor3 = rarity.LightColor
				glow.ImageTransparency = 0.48
				glow.ZIndex = card.ZIndex + 1
				glow.Parent = card
			end

			-- 3D ViewportFrame (full color when discovered, solid black silhouette when not!)
			local vp = Instance.new("ViewportFrame")
			vp.Name = "AnimalVP"
			vp.Size = UDim2.new(0.92, 0, 0, if unlocked then 74 else 98)
			vp.Position = UDim2.new(0.5, 0, 0, 5)
			vp.AnchorPoint = Vector2.new(0.5, 0)
			vp.ZIndex = card.ZIndex + 2
			vp.Parent = card
			local cardTier = if unlocked and entry then entry.BestSize else "Normal"
			local model = AnimalFactory.Create(sp.Id, cardTier, "Normal", {
				AddOutline = true,
				IncludeMutationVFX = false,
				IncludeTierDetail = unlocked,
			})
			UITheme.PopulateViewportModel(vp, model, 32, 14, 1.32, not unlocked)

			-- White padlock icon centered on undiscovered silhouette
			if not unlocked and AssetsConfig.Icons.lock_white ~= "" then
				local lock = Instance.new("ImageLabel")
				lock.Name = "LockBadge"
				lock.Size = UDim2.fromOffset(30, 30)
				lock.Position = UDim2.new(0.5, 0, 0, 54)
				lock.AnchorPoint = Vector2.new(0.5, 0.5)
				lock.BackgroundTransparency = 1
				lock.Image = AssetsConfig.Icons.lock_white
				lock.ImageTransparency = 0.08
				lock.ScaleType = Enum.ScaleType.Fit
				lock.ZIndex = card.ZIndex + 3
				lock.Parent = card
			end

			-- Animal Name (or "???")
			local nameL = UITheme.CreateChunkyLabel(
				card,
				"Name",
				if unlocked then string.upper(sp.Name) else "???",
				if unlocked then UITheme.Colors.White else UITheme.Colors.TextMuted,
				UITheme.Colors.DarkOutline,
				2
			)
			nameL.Size = UDim2.new(0.94, 0, 0, 18)
			nameL.Position = UDim2.new(0.5, 0, 0, 78)
			nameL.AnchorPoint = Vector2.new(0.5, 0)
			nameL.ZIndex = card.ZIndex + 2
			nameL.Visible = unlocked

			-- Small Size Icons Strip (6 mini tier pips lit up to BestSize!)
			local bestOrder = if unlocked and entry then SizesConfig.Get(entry.BestSize).Order else 0
			local sizeRow = Instance.new("Frame")
			sizeRow.Name = "SizeIcons"
			sizeRow.Size = UDim2.new(0.86, 0, 0, 12)
			sizeRow.Position = UDim2.new(0.5, 0, 0, 98)
			sizeRow.AnchorPoint = Vector2.new(0.5, 0)
			sizeRow.BackgroundTransparency = 1
			sizeRow.ZIndex = card.ZIndex + 2
			sizeRow.Parent = card
			sizeRow.Visible = unlocked

			local sLayout = Instance.new("UIListLayout")
			sLayout.FillDirection = Enum.FillDirection.Horizontal
			sLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			sLayout.Padding = UDim.new(0, 3)
			sLayout.Parent = sizeRow

			for _, sz in SizesConfig.List do
				local reached = sz.Order <= bestOrder
				local pip = Instance.new("Frame")
				pip.Name = `SizePip_{sz.Id}`
				pip.Size = UDim2.fromOffset(if reached then 11 else 8, if reached then 11 else 8)
				pip.BackgroundColor3 = if reached then sz.Color else Color3.fromRGB(30, 38, 56)
				pip.BackgroundTransparency = if reached then 0 else 0.35
				pip.BorderSizePixel = 0
				pip.ZIndex = card.ZIndex + 3
				pip.Parent = sizeRow
				UITheme.AddCorner(pip, 6)
				UITheme.AddStroke(pip, UITheme.Colors.DarkOutline, 1.2, Enum.ApplyStrokeMode.Border)
			end

			-- Rarity Tag Pill at bottom of card
			local rarPill = Instance.new("Frame")
			rarPill.Name = "RarityPill"
			rarPill.Size = UDim2.new(0.82, 0, 0, 18)
			rarPill.Position = UDim2.new(0.5, 0, 1, -5)
			rarPill.AnchorPoint = Vector2.new(0.5, 1)
			rarPill.BackgroundColor3 = if unlocked then rarity.DarkColor else Color3.fromRGB(26, 32, 48)
			rarPill.BorderSizePixel = 0
			rarPill.ZIndex = card.ZIndex + 2
			rarPill.Parent = card
			UITheme.AddCorner(rarPill, 8)
			UITheme.AddStroke(
				rarPill,
				if unlocked then rarity.LightColor else Color3.fromRGB(78, 92, 120),
				1.5,
				Enum.ApplyStrokeMode.Border
			)

			local rarTag = UITheme.CreateChunkyLabel(
				rarPill,
				"Rarity",
				if unlocked then string.upper(rarity.DisplayName) else "UNDISCOVERED",
				if unlocked then rarity.LightColor else UITheme.Colors.TextMuted,
				UITheme.Colors.DarkOutline,
				1.6
			)
			rarTag.Size = UDim2.fromScale(0.92, 0.86)
			rarTag.Position = UDim2.fromScale(0.5, 0.5)
			rarTag.AnchorPoint = Vector2.new(0.5, 0.5)
			rarTag.ZIndex = card.ZIndex + 3

			-- Selected card pops to Scale 1.025 with spring ease!
			local cardScale = Instance.new("UIScale")
			cardScale.Name = "CardPopScale"
			cardScale.Scale = 1
			cardScale.Parent = card
			if isSel then
				TweenService:Create(
					cardScale,
					TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1.025 }
				):Play()
			end

			card.MouseEnter:Connect(function()
				onHover()
				if not isSel then
					TweenService:Create(cardScale, TweenInfo.new(0.1), { Scale = 1.02 }):Play()
				end
			end)
			card.MouseLeave:Connect(function()
				TweenService:Create(cardScale, TweenInfo.new(0.1), { Scale = if isSel then 1.025 else 1.0 }):Play()
			end)
			card.Activated:Connect(function()
				onClick()
				selectedSpeciesId = sp.Id
				local latest = StateController:GetData()
				if latest then
					rebuildIndexView(latest, false)
				end
			end)
		end
	end

	if playTabTransition then
		animateTabSwitch()
	end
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
	local panel = UITheme.CreateStyledPanel(gui, {
		Name = "AnimalIndexModal",
		Title = "ANIMAL INDEX",
		Theme = "Blue",
		Size = UDim2.fromOffset(968, 584),
		ZIndex = 20,
		OnHover = onHover,
		OnClose = function()
			onClick()
			StateController:CloseModals()
		end,
	})
	modalRoot = panel.Root
	local body = panel.Body

	-- Top Progress Bar: "Unlocked X/30 • +Y% Range bonus"
	local progBg = Instance.new("Frame")
	progBg.Name = "ProgressBar"
	progBg.Size = UDim2.new(1, -152, 0, 32)
	local catalog = Instance.new("Frame")
	catalog.Name = "WeaponIndex"
	catalog.BackgroundColor3 = Color3.fromRGB(12, 26, 51)
	catalog.Position = UDim2.fromOffset(0, 40)
	catalog.Size = UDim2.new(1, 0, 1, -40)
	catalog.ZIndex = 50
	catalog.Visible = false
	catalog.Parent = body
	UITheme.AddCorner(catalog, 12)
	local toggle = Instance.new("TextButton")
	toggle.Name = "SwitchIndex"
	toggle.Size = UDim2.fromOffset(142, 32)
	toggle.Position = UDim2.new(1, -142, 0, 0)
	toggle.BackgroundColor3 = Color3.fromRGB(24, 108, 183)
	toggle.TextColor3 = Color3.new(1, 1, 1)
	toggle.Text = "WEAPONS"
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 15
	toggle.ZIndex = 51
	toggle.Parent = body
	UITheme.AddCorner(toggle, 10)
	local grid = Instance.new("UIGridLayout", catalog)
	grid.CellSize = UDim2.new(0.2, -5, 1 / 3, -5)
	grid.CellPadding = UDim2.fromOffset(5, 5)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	local labels: { [string]: TextLabel } = {}
	local summary = UITheme.CreateChunkyLabel(body, "WeaponCount", "", UITheme.Colors.White, UITheme.Colors.NearBlack, 2)
	summary.Size = progBg.Size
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
			if owned then count += 1 end
			label.Text = if equipped then "EQUIPPED" elseif owned then "OWNED" else "LOCKED"
			label.TextColor3 = if equipped
				then Color3.fromRGB(255, 217, 99)
				elseif owned then Color3.fromRGB(107, 255, 183)
				else Color3.fromRGB(177, 191, 216)
		end
		summary.Text = `Weapons owned {count}/{total}`
	end
	maid:GiveTask(StateController.DataChanged:Connect(refresh))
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
				local cam = Instance.new("Camera", vp)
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
		toggle.Text = if catalog.Visible then "ANIMALS" else "WEAPONS"
		panel.TitleLabel.Text = if catalog.Visible then "WEAPON INDEX" else "ANIMAL INDEX"
	end)
	progBg.Position = UDim2.fromOffset(0, 0)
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
	UITheme.AddGradient(fill, UITheme.Colors.GreenLight, UITheme.Colors.GreenDark, 0)
	progressFill = fill

	local pLbl = UITheme.CreateChunkyLabel(
		progBg,
		"Label",
		"Unlocked 0/30  •  +0% Range bonus",
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2.5
	)
	pLbl.Size = UDim2.fromScale(0.96, 0.84)
	pLbl.Position = UDim2.fromScale(0.5, 0.5)
	pLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	pLbl.ZIndex = 25
	progressLbl = pLbl

	-- =========================================================================
	-- LEFT COLUMN: 5 BIOME CARDS (framed biome island picture + name + x/6 (xx%))
	-- =========================================================================
	local tabsTray = Instance.new("Frame")
	tabsTray.Name = "BiomeTabsTray"
	tabsTray.Size = UDim2.fromOffset(162, 456)
	tabsTray.Position = UDim2.fromOffset(0, 42)
	tabsTray.BackgroundColor3 = UITheme.Colors.NavyDeep
	tabsTray.BackgroundTransparency = 0.15
	tabsTray.BorderSizePixel = 0
	tabsTray.ZIndex = 21
	tabsTray.Parent = body
	UITheme.AddCorner(tabsTray, 16)
	UITheme.AddStroke(tabsTray, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	local tabs = Instance.new("Frame")
	tabs.Name = "BiomeTabs"
	tabs.Size = UDim2.new(1, -12, 1, -14)
	tabs.Position = UDim2.fromScale(0.5, 0.5)
	tabs.AnchorPoint = Vector2.new(0.5, 0.5)
	tabs.BackgroundTransparency = 1
	tabs.ZIndex = 22
	tabs.Parent = tabsTray
	tabsContainer = tabs

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 10)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.Parent = tabs

	-- =========================================================================
	-- MAIN CENTER AREA (CanvasGroup for crisp slide + fade tab transitions!)
	-- =========================================================================
	local mainWrap = Instance.new("CanvasGroup")
	mainWrap.Name = "MainArea"
	mainWrap.Size = UDim2.fromOffset(476, 456)
	mainWrap.Position = UDim2.fromOffset(172, 42)
	mainWrap.BackgroundTransparency = 1
	mainWrap.BorderSizePixel = 0
	mainWrap.ZIndex = 21
	mainWrap.Parent = body
	mainAreaWrapper = mainWrap

	-- Top Wide Biome Banner with live 3D floating island ViewportFrame!
	local bBanner = Instance.new("Frame")
	bBanner.Name = "BiomeBanner"
	bBanner.Size = UDim2.new(1, 0, 0, 134)
	bBanner.Position = UDim2.fromOffset(0, 0)
	bBanner.BackgroundColor3 = Color3.new(1, 1, 1)
	bBanner.BorderSizePixel = 0
	bBanner.ClipsDescendants = true
	bBanner.ZIndex = 22
	bBanner.Parent = mainWrap
	UITheme.AddCorner(bBanner, 16)
	biomeBannerGrad = UITheme.AddGradient(bBanner, Color3.fromRGB(92, 198, 255), Color3.fromRGB(204, 240, 255), 90)
	UITheme.AddStroke(bBanner, Color3.fromRGB(224, 246, 255), 3, Enum.ApplyStrokeMode.Border)
	UITheme.AddSnowCap(bBanner, 7)

	-- Decorative soft clouds in banner background
	for _, cSpec in
		{
			{ x = 0.08, y = 0.72, w = 86, h = 24 },
			{ x = 0.84, y = 0.24, w = 74, h = 20 },
			{ x = 0.76, y = 0.82, w = 104, h = 26 },
		}
	do
		local cloud = Instance.new("Frame")
		cloud.Size = UDim2.fromOffset(cSpec.w, cSpec.h)
		cloud.Position = UDim2.fromScale(cSpec.x, cSpec.y)
		cloud.BackgroundColor3 = Color3.new(1, 1, 1)
		cloud.BackgroundTransparency = 0.35
		cloud.BorderSizePixel = 0
		cloud.ZIndex = 22
		cloud.Parent = bBanner
		UITheme.AddCorner(cloud, 12)
	end

	local bTitle = UITheme.CreateChunkyLabel(
		bBanner,
		"BiomeBannerTitle",
		"STARTER MEADOW",
		UITheme.Colors.White,
		Color3.fromRGB(20, 48, 86),
		3.5
	)
	bTitle.Size = UDim2.new(0.54, 0, 0, 38)
	bTitle.Position = UDim2.fromOffset(16, 16)
	bTitle.TextXAlignment = Enum.TextXAlignment.Left
	bTitle.TextWrapped = true
	bTitle.ZIndex = 25
	biomeBannerTitle = bTitle

	local bSub = UITheme.CreateChunkyLabel(
		bBanner,
		"BiomeBannerSub",
		"STARTER BIOME  •  ALL SPECIES HUNTABLE",
		UITheme.Colors.GoldLight,
		Color3.fromRGB(16, 28, 52),
		2.2
	)
	bSub.Size = UDim2.new(0.56, 0, 0, 20)
	bSub.Position = UDim2.fromOffset(16, 58)
	bSub.TextXAlignment = Enum.TextXAlignment.Left
	bSub.TextScaled = false
	bSub.TextSize = 13
	bSub.ZIndex = 25
	biomeBannerSub = bSub

	-- Per-Biome Discovery Progress Bar with Trail Reward Icon AT THE END!
	local bProgBg = Instance.new("Frame")
	bProgBg.Name = "BiomeProgressBar"
	bProgBg.Size = UDim2.new(0.45, 0, 0, 28)
	bProgBg.Position = UDim2.fromOffset(16, 86)
	bProgBg.BackgroundColor3 = Color3.fromRGB(10, 16, 34)
	bProgBg.BorderSizePixel = 0
	bProgBg.ClipsDescendants = true
	bProgBg.ZIndex = 25
	bProgBg.Parent = bBanner
	UITheme.AddCorner(bProgBg, 11)
	UITheme.AddStroke(bProgBg, UITheme.Colors.NearBlack, 2.5, Enum.ApplyStrokeMode.Border)

	local bProgFill = Instance.new("Frame")
	bProgFill.Name = "Fill"
	bProgFill.Size = UDim2.fromScale(0, 1)
	bProgFill.BackgroundColor3 = Color3.new(1, 1, 1)
	bProgFill.BorderSizePixel = 0
	bProgFill.ZIndex = 26
	bProgFill.Parent = bProgBg
	UITheme.AddCorner(bProgFill, 10)
	biomeProgFill = bProgFill
	biomeProgFillGrad = UITheme.AddGradient(bProgFill, UITheme.Colors.GreenLight, UITheme.Colors.GreenDark, 90)

	local bProgTxt = UITheme.CreateChunkyLabel(
		bProgBg,
		"BiomeProgressLabel",
		"0/6 (0%)",
		UITheme.Colors.White,
		UITheme.Colors.NearBlack,
		2
	)
	bProgTxt.Size = UDim2.fromScale(0.94, 0.82)
	bProgTxt.Position = UDim2.fromScale(0.5, 0.5)
	bProgTxt.AnchorPoint = Vector2.new(0.5, 0.5)
	bProgTxt.TextScaled = false
	bProgTxt.TextSize = 16
	bProgTxt.ZIndex = 27
	biomeProgLbl = bProgTxt

	-- Trail Reward Icon Badge seated right at the end of the Biome Progress Bar!
	local rewBadge = Instance.new("Frame")
	rewBadge.Name = "BiomeRewardEndBadge"
	rewBadge.Size = UDim2.fromOffset(40, 40)
	rewBadge.Position = UDim2.new(0.45, 22, 0, 80)
	rewBadge.BackgroundColor3 = UITheme.Colors.NavyDeep
	rewBadge.BorderSizePixel = 0
	rewBadge.ZIndex = 27
	rewBadge.Parent = bBanner
	UITheme.AddCorner(rewBadge, 11)
	UITheme.AddStroke(rewBadge, UITheme.Colors.GoldLight, 2.5, Enum.ApplyStrokeMode.Border)

	local rewIc = Instance.new("ImageLabel")
	rewIc.Name = "TrailEndIcon"
	rewIc.Size = UDim2.fromOffset(32, 32)
	rewIc.Position = UDim2.fromScale(0.5, 0.5)
	rewIc.AnchorPoint = Vector2.new(0.5, 0.5)
	rewIc.BackgroundTransparency = 1
	rewIc.Image = AssetsConfig.Icons.trail_starter_meadow
	rewIc.ScaleType = Enum.ScaleType.Fit
	rewIc.ZIndex = 28
	rewIc.Parent = rewBadge
	biomeProgRewardIcon = rewIc

	-- Live 3D Floating Biome Island ViewportFrame on right side of banner!
	local islandVP = Instance.new("ViewportFrame")
	islandVP.Name = "BiomeIslandVP"
	islandVP.Size = UDim2.fromOffset(198, 116)
	islandVP.Position = UDim2.new(1, -6, 0.5, 0)
	islandVP.AnchorPoint = Vector2.new(1, 0.5)
	islandVP.BackgroundTransparency = 1
	islandVP.ZIndex = 24
	islandVP.Parent = bBanner
	biomeIslandVP = islandVP

	-- Bottom Animal Cards Container (3x2 grid for all 6 biome species)
	local cardsTray = Instance.new("Frame")
	cardsTray.Name = "CardsTray"
	cardsTray.Size = UDim2.new(1, 0, 0, 310)
	cardsTray.Position = UDim2.fromOffset(0, 146)
	cardsTray.BackgroundColor3 = Color3.fromRGB(14, 30, 58)
	cardsTray.BackgroundTransparency = 0.22
	cardsTray.BorderSizePixel = 0
	cardsTray.ZIndex = 22
	cardsTray.Parent = mainWrap
	UITheme.AddCorner(cardsTray, 16)
	UITheme.AddStroke(cardsTray, Color3.fromRGB(64, 128, 196), 2, Enum.ApplyStrokeMode.Border)
	gridFrame = cardsTray

	local gPad = Instance.new("UIPadding")
	gPad.PaddingTop = UDim.new(0, 12)
	gPad.PaddingBottom = UDim.new(0, 12)
	gPad.PaddingLeft = UDim.new(0, 14)
	gPad.PaddingRight = UDim.new(0, 14)
	gPad.Parent = cardsTray

	local gLayout = Instance.new("UIGridLayout")
	gLayout.CellSize = UDim2.fromOffset(140, 136)
	gLayout.CellPadding = UDim2.fromOffset(14, 14)
	gLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	gLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gLayout.Parent = cardsTray

	-- =========================================================================
	-- RIGHT DETAIL PANEL (Rotating Animal on Pedestal + Sunburst Rays + Stats + Reward Trail)
	-- =========================================================================
	local detail = Instance.new("Frame")
	detail.Name = "DetailPanel"
	detail.Size = UDim2.fromOffset(286, 456)
	detail.Position = UDim2.new(1, 0, 0, 42)
	detail.AnchorPoint = Vector2.new(1, 0)
	detail.BackgroundColor3 = UITheme.Colors.NavyCard
	detail.BorderSizePixel = 0
	detail.ClipsDescendants = true
	detail.ZIndex = 22
	detail.Parent = body
	UITheme.AddCorner(detail, 16)
	UITheme.AddGradient(detail, Color3.fromRGB(24, 38, 72), UITheme.Colors.NavyDeep, 90)
	UITheme.AddStroke(detail, UITheme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)

	-- Name Ribbon Banner at top of detail panel
	local dBanner = Instance.new("Frame")
	dBanner.Name = "NameBanner"
	dBanner.Size = UDim2.new(0.88, 0, 0, 34)
	dBanner.Position = UDim2.new(0.5, 0, 0, 10)
	dBanner.AnchorPoint = Vector2.new(0.5, 0)
	dBanner.BackgroundColor3 = Color3.new(1, 1, 1)
	dBanner.BorderSizePixel = 0
	dBanner.ZIndex = 25
	dBanner.Parent = detail
	UITheme.AddCorner(dBanner, 10)
	UITheme.AddGradient(dBanner, UITheme.Colors.GoldLight, UITheme.Colors.GoldDark, 90)
	UITheme.AddStroke(dBanner, UITheme.Colors.DarkOutline, 2.5, Enum.ApplyStrokeMode.Border)
	detailNameBanner = dBanner

	local dName = UITheme.CreateChunkyLabel(
		dBanner,
		"DetailName",
		"MEADOW CHICK",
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
	dRarPill.Position = UDim2.new(0.5, 0, 0, 48)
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
	stage.Position = UDim2.new(0.5, 0, 0, 74)
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.BackgroundTransparency = 1
	stage.ClipsDescendants = true
	stage.ZIndex = 23
	stage.Parent = detail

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
	statList.Position = UDim2.new(0.5, 0, 0, 228)
	statList.AnchorPoint = Vector2.new(0.5, 0)
	statList.BackgroundTransparency = 1
	statList.ZIndex = 24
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
	trailBox.Size = UDim2.new(0.92, 0, 0, 102)
	trailBox.Position = UDim2.new(0.5, 0, 1, -8)
	trailBox.AnchorPoint = Vector2.new(0.5, 1)
	trailBox.BackgroundColor3 = UITheme.Colors.NavyDeep
	trailBox.BorderSizePixel = 0
	trailBox.ZIndex = 24
	trailBox.Parent = detail
	UITheme.AddCorner(trailBox, 12)
	UITheme.AddStroke(trailBox, UITheme.Colors.GoldLight, 2.2, Enum.ApplyStrokeMode.Border)

	local tIcon = Instance.new("ImageLabel")
	tIcon.Name = "TrailRewardIcon"
	tIcon.Size = UDim2.fromOffset(38, 38)
	tIcon.Position = UDim2.fromOffset(8, 6)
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
	tName.Size = UDim2.new(1, -56, 0, 20)
	tName.Position = UDim2.fromOffset(50, 6)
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
	tBonus.Size = UDim2.new(1, -56, 0, 16)
	tBonus.Position = UDim2.fromOffset(50, 26)
	tBonus.TextXAlignment = Enum.TextXAlignment.Left
	tBonus.ZIndex = 25
	trailBonusLbl = tBonus

	local tBtn, tBtnTitle = UITheme.CreateGlossyButton(trailBox, {
		Name = "TrailActionBtn",
		Text = "LOCKED (0/6)",
		Size = UDim2.new(0.9, 0, 0, 42),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		TopColor = UITheme.Colors.GoldLight,
		BottomColor = UITheme.Colors.GoldDark,
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			onClick()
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
	gui.Name = "AnimalIndexUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 18
	gui.Parent = playerGui
	maid:GiveTask(gui)
	UITheme.AttachResponsiveScale(gui, Vector2.new(1036, 660))

	buildIndexUI(gui)
end

function IndexUIController:Start()
	maid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		rebuildIndexView(data, false)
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

	-- Smoothly rotate detail animal on pedestal + spin sunburst rarity rays + gently bob mini-island!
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
			local spin = (now * 0.65) % (math.pi * 2)
			rotatingDetailModel:PivotTo(CFrame.new(0, bob, 0) * CFrame.Angles(0, spin, 0) * rotatingDetailBaseCF)
		end
		if bobbingIslandModel and bobbingIslandModel.Parent then
			local iBob = math.sin(now * 1.5) * 0.22
			local iSway = math.sin(now * 0.55) * math.rad(12)
			bobbingIslandModel:PivotTo(CFrame.new(0, iBob, 0) * CFrame.Angles(0, iSway, 0) * bobbingIslandBaseCF)
		end
	end)

	local initData = StateController:GetData()
	if initData then
		rebuildIndexView(initData, false)
	end
end

return IndexUIController
