--!strict

-- 10 Connected Hunting Biome Corridors mapped 1:1 to workspace.BiomeWaypoints (Biome_1 .. Biome_10).
-- Each biome is a long checkerboard corridor (160w x 240l) with tall blocky side walls and
-- three facing pairs of arched doorways whose positions come directly from this config.
-- Gradual unlock:
--   openFraction = clamp((Range - biome.UnlockRange) / (biome.FullRange - biome.UnlockRange), 0, 1)
--   accessibleLength = lerp(biome.MinOpenLength, biome.FullOpenLength, openFraction)
-- A doorway is active only if it lies inside the accessible open area.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))
local BalanceConfig = require(script.Parent:WaitForChild("Balance"))

export type BiomeDoorConfig = Types.BiomeDoorConfig
export type BiomeConfig = Types.BiomeConfig

export type SlidingEdgeState = {
	Biome: BiomeConfig,
	EdgeZ: number,
	OpenFraction: number,
	AccessibleLength: number,
	NextRange: number,
}

local CORRIDOR_WIDTH = 160
local CORRIDOR_LENGTH = 240
local MIN_OPEN_LENGTH = 116 -- The first two rows open immediately.
local DOOR_ROWS = { 42, 94, 186 }
local DOOR_WIDTH = 18
local DOOR_HEIGHT = 20

local function makeDoors(biomeId: string, center: Vector3, bounds: Vector3): { BiomeDoorConfig }
	local entryZ = center.Z + bounds.Z * 0.5
	local halfX = bounds.X * 0.5
	local doors: { BiomeDoorConfig } = {}
	for _, along in DOOR_ROWS do
		local doorZ = entryZ - along
		for _, side in { -1, 1 } do
			local i = #doors + 1
			table.insert(doors, {
				Id = `{biomeId}_door_{i}`,
				Index = i,
				Side = side,
				AlongDist = along,
				Width = DOOR_WIDTH,
				Height = DOOR_HEIGHT,
				WorldPosition = Vector3.new(side * halfX, center.Y, doorZ),
				ThresholdPos = Vector3.new(side * (halfX - 10), center.Y, doorZ),
				BehindPos = Vector3.new(side * (halfX + 16), center.Y, doorZ),
				InwardDir = Vector3.new(-side, 0, 0),
			})
		end
	end
	return doors
end

local function makeBiome(params: {
	Id: string,
	Order: number,
	Name: string,
	WaypointName: string,
	IconText: string,

	CenterPosition: Vector3,
	FloorColorA: Color3,
	FloorColorB: Color3,
	WallColorA: Color3,
	WallColorB: Color3,
	AccentColor: Color3,
	BannerColor: Color3,
	AtmosphereColor: Color3,
	TrailName: string,
	TrailCashBonus: number,
	TrailColor: Color3,
	MaxActiveMonsters: number,
	RespawnDelay: number,
}): BiomeConfig
	local bounds = Vector3.new(CORRIDOR_WIDTH, 4, CORRIDOR_LENGTH)
	local unlockRange = BalanceConfig.GetBiomeUnlockRange(params.Order)
	local fullRange = BalanceConfig.GetBiomeFullRange(params.Order)
	local baseValue = BalanceConfig.GetBiomeBaseValue(params.Order)
	return {
		Id = params.Id,
		Order = params.Order,
		Name = params.Name,
		WaypointName = params.WaypointName,
		IconText = params.IconText,
		UnlockRange = unlockRange,
		FullRange = fullRange,
		RequiredRange = unlockRange,
		MinOpenLength = MIN_OPEN_LENGTH,
		FullOpenLength = CORRIDOR_LENGTH,
		BaseValue = baseValue,
		RespawnDelay = params.RespawnDelay,
		CenterPosition = params.CenterPosition,
		BoundsSize = bounds,
		Doors = makeDoors(params.Id, params.CenterPosition, bounds),
		FloorColorA = params.FloorColorA,
		FloorColorB = params.FloorColorB,
		WallColorA = params.WallColorA,
		WallColorB = params.WallColorB,
		AccentColor = params.AccentColor,
		BannerColor = params.BannerColor,
		AtmosphereColor = params.AtmosphereColor,
		TrailName = params.TrailName,
		TrailCashBonus = params.TrailCashBonus,
		TrailColor = params.TrailColor,
		MaxActiveMonsters = params.MaxActiveMonsters,
	}
end

local List: { BiomeConfig } = {
	makeBiome({
		Id = "starter_meadow",
		Order = 1,
		Name = "Starter Meadow",
		WaypointName = "Biome_1",
		IconText = "MEADOW",

		CenterPosition = Vector3.new(0, -36, -184), -- Z: -64 .. -304
		FloorColorA = Color3.fromRGB(108, 216, 78),
		FloorColorB = Color3.fromRGB(92, 198, 64),
		WallColorA = Color3.fromRGB(136, 90, 54),
		WallColorB = Color3.fromRGB(118, 76, 44),
		AccentColor = Color3.fromRGB(74, 222, 128),
		BannerColor = Color3.fromRGB(56, 198, 88),
		AtmosphereColor = Color3.fromRGB(178, 232, 255),
		TrailName = "Emerald Breeze Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[1],
		TrailColor = Color3.fromRGB(74, 222, 128),
		MaxActiveMonsters = 10,
		RespawnDelay = 1.8,
	}),
	makeBiome({
		Id = "desert_canyon",
		Order = 2,
		Name = "Desert Canyon",
		WaypointName = "Biome_2",
		IconText = "DESERT",

		CenterPosition = Vector3.new(0, -36, -424), -- Z: -304 .. -544
		FloorColorA = Color3.fromRGB(246, 206, 108),
		FloorColorB = Color3.fromRGB(232, 188, 90),
		WallColorA = Color3.fromRGB(204, 102, 54),
		WallColorB = Color3.fromRGB(178, 84, 42),
		AccentColor = Color3.fromRGB(251, 168, 42),
		BannerColor = Color3.fromRGB(242, 162, 34),
		AtmosphereColor = Color3.fromRGB(255, 218, 158),
		TrailName = "Sunstorm Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[2],
		TrailColor = Color3.fromRGB(251, 191, 36),
		MaxActiveMonsters = 10,
		RespawnDelay = 2.0,
	}),
	makeBiome({
		Id = "snow_peak",
		Order = 3,
		Name = "Snow Peak",
		WaypointName = "Biome_3",
		IconText = "SNOW",

		CenterPosition = Vector3.new(0, -36, -664), -- Z: -544 .. -784
		FloorColorA = Color3.fromRGB(214, 230, 244),
		FloorColorB = Color3.fromRGB(186, 214, 236),
		WallColorA = Color3.fromRGB(116, 182, 234),
		WallColorB = Color3.fromRGB(92, 156, 214),
		AccentColor = Color3.fromRGB(56, 189, 248),
		BannerColor = Color3.fromRGB(52, 172, 242),
		AtmosphereColor = Color3.fromRGB(204, 238, 255),
		TrailName = "Frostbite Aurora Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[3],
		TrailColor = Color3.fromRGB(125, 211, 252),
		MaxActiveMonsters = 10,
		RespawnDelay = 2.1,
	}),
	makeBiome({
		Id = "robot_city",
		Order = 4,
		Name = "Robot City",
		WaypointName = "Biome_4",
		IconText = "ROBOT",

		CenterPosition = Vector3.new(0, -36, -904), -- Z: -784 .. -1024
		FloorColorA = Color3.fromRGB(68, 218, 244),
		FloorColorB = Color3.fromRGB(132, 92, 224),
		WallColorA = Color3.fromRGB(84, 92, 132),
		WallColorB = Color3.fromRGB(58, 66, 104),
		AccentColor = Color3.fromRGB(192, 132, 252),
		BannerColor = Color3.fromRGB(142, 76, 246),
		AtmosphereColor = Color3.fromRGB(172, 198, 255),
		TrailName = "Cyber Circuit Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[4],
		TrailColor = Color3.fromRGB(192, 132, 252),
		MaxActiveMonsters = 10,
		RespawnDelay = 2.2,
	}),
	makeBiome({
		Id = "alien_planet",
		Order = 5,
		Name = "Alien Planet",
		WaypointName = "Biome_5",
		IconText = "ALIEN",

		CenterPosition = Vector3.new(0, -36, -1144), -- Z: -1024 .. -1264
		FloorColorA = Color3.fromRGB(92, 54, 168),
		FloorColorB = Color3.fromRGB(68, 38, 132),
		WallColorA = Color3.fromRGB(48, 214, 178),
		WallColorB = Color3.fromRGB(32, 168, 144),
		AccentColor = Color3.fromRGB(45, 212, 191),
		BannerColor = Color3.fromRGB(236, 72, 153),
		AtmosphereColor = Color3.fromRGB(208, 152, 255),
		TrailName = "Starlight Nebula Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[5],
		TrailColor = Color3.fromRGB(45, 212, 191),
		MaxActiveMonsters = 10,
		RespawnDelay = 2.4,
	}),
	makeBiome({
		Id = "pearlwake_reef",
		Order = 6,
		Name = "Pearlwake Reef",
		WaypointName = "Biome_6",
		IconText = "REEF",
		CenterPosition = Vector3.new(0, -36, -1384),
		FloorColorA = Color3.fromHex("71d3ce"),
		FloorColorB = Color3.fromHex("f6edce"),
		WallColorA = Color3.fromHex("e3d2ab"),
		WallColorB = Color3.fromHex("b2ae8a"),
		AccentColor = Color3.fromHex("42efd9"),
		BannerColor = Color3.fromHex("ee8577"),
		AtmosphereColor = Color3.fromHex("7cdde9"),
		TrailColor = Color3.fromHex("42efd9"),
		TrailName = "Pearl Current Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[6],
		MaxActiveMonsters = 6,
		RespawnDelay = 2.4,
	}),
	makeBiome({
		Id = "emberbell_foundry",
		Order = 7,
		Name = "Emberbell Foundry",
		WaypointName = "Biome_7",
		IconText = "FORGE",
		CenterPosition = Vector3.new(0, -36, -1624),
		FloorColorA = Color3.fromHex("504b53"),
		FloorColorB = Color3.fromHex("393840"),
		WallColorA = Color3.fromHex("343340"),
		WallColorB = Color3.fromHex("252635"),
		AccentColor = Color3.fromHex("ff8b30"),
		BannerColor = Color3.fromHex("ab4a27"),
		AtmosphereColor = Color3.fromHex("ef9767"),
		TrailColor = Color3.fromHex("ff8b30"),
		TrailName = "Molten Bell Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[7],
		MaxActiveMonsters = 6,
		RespawnDelay = 2.4,
	}),
	makeBiome({
		Id = "mooncap_hollow",
		Order = 8,
		Name = "Mooncap Hollow",
		WaypointName = "Biome_8",
		IconText = "MOON",
		CenterPosition = Vector3.new(0, -36, -1864),
		FloorColorA = Color3.fromHex("ad97cb"),
		FloorColorB = Color3.fromHex("9175b4"),
		WallColorA = Color3.fromHex("724942"),
		WallColorB = Color3.fromHex("4b3240"),
		AccentColor = Color3.fromHex("70ffdc"),
		BannerColor = Color3.fromHex("8554ba"),
		AtmosphereColor = Color3.fromHex("b69cde"),
		TrailColor = Color3.fromHex("70ffdc"),
		TrailName = "Moonlit Spores Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[8],
		MaxActiveMonsters = 6,
		RespawnDelay = 2.4,
	}),
	makeBiome({
		Id = "kitewind_heights",
		Order = 9,
		Name = "Kitewind Heights",
		WaypointName = "Biome_9",
		IconText = "KITE",
		CenterPosition = Vector3.new(0, -36, -2104),
		FloorColorA = Color3.fromHex("f5e8cf"),
		FloorColorB = Color3.fromHex("e9bca5"),
		WallColorA = Color3.fromHex("edd8ab"),
		WallColorB = Color3.fromHex("bfa481"),
		AccentColor = Color3.fromHex("e44336"),
		BannerColor = Color3.fromHex("c03626"),
		AtmosphereColor = Color3.fromHex("93dafa"),
		TrailColor = Color3.fromHex("e44336"),
		TrailName = "Festival Wind Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[9],
		MaxActiveMonsters = 6,
		RespawnDelay = 2.4,
	}),
	makeBiome({
		Id = "eclipse_court",
		Order = 10,
		Name = "Eclipse Court",
		WaypointName = "Biome_10",
		IconText = "ECLIPSE",
		CenterPosition = Vector3.new(0, -36, -2344),
		FloorColorA = Color3.fromHex("494251"),
		FloorColorB = Color3.fromHex("393544"),
		WallColorA = Color3.fromHex("352f48"),
		WallColorB = Color3.fromHex("231e32"),
		AccentColor = Color3.fromHex("f6c05b"),
		BannerColor = Color3.fromHex("8b57bb"),
		AtmosphereColor = Color3.fromHex("b795a3"),
		TrailColor = Color3.fromHex("f6c05b"),
		TrailName = "Solar Corona Trail",
		TrailCashBonus = BalanceConfig.TrailBonuses[10],
		MaxActiveMonsters = 6,
		RespawnDelay = 2.4,
	}),
}

-- Verify biome.FullRange == next biome.UnlockRange invariant across linked biomes
for i = 1, #List - 1 do
	assert(
		List[i].FullRange == List[i + 1].UnlockRange,
		`[BiomesConfig] Biome {List[i].Id}.FullRange ({List[i].FullRange}) must equal {List[i + 1].Id}.UnlockRange ({List[i + 1].UnlockRange})`
	)
end

local ById: { [string]: BiomeConfig } = {}
local ByWaypoint: { [string]: BiomeConfig } = {}
for _, b in List do
	ById[b.Id] = b
	ByWaypoint[b.WaypointName] = b
end

local Biomes = {
	WildMonsterScale = 3.75,
	LockedMonsterCap = 6,
	SpawnBatchSize = 2,
	List = List,
	ById = ById,
	ByWaypoint = ByWaypoint,
	LobbyFloorY = 0,
	ValleyFloorY = -36,
	CliffEdgeZ = -64,
	HoverAltitudeOffset = 34,
	MapMinX = -(CORRIDOR_WIDTH * 0.5 - 8), -- -72
	MapMaxX = (CORRIDOR_WIDTH * 0.5 - 8), -- +72
	MapMaxZ = -78,
	MapMinZ = List[#List].CenterPosition.Z - CORRIDOR_LENGTH * 0.5 + 12,
}

function Biomes.Get(id: string): BiomeConfig?
	return ById[id]
end

function Biomes.GetByOrder(order: number): BiomeConfig
	return List[math.clamp(order, 1, #List)]
end

function Biomes.GetEntryZ(biome: BiomeConfig): number
	-- Southern entry edge of this biome along the connected -Z corridor
	return biome.CenterPosition.Z + biome.BoundsSize.Z * 0.5
end

function Biomes.GetBarrierZ(biome: BiomeConfig): number
	return Biomes.GetEntryZ(biome)
end

function Biomes.GetOpenFraction(biome: BiomeConfig, playerRange: number): number
	if playerRange < biome.UnlockRange then
		return 0
	end
	local span = math.max(1, biome.FullRange - biome.UnlockRange)
	return math.clamp((playerRange - biome.UnlockRange) / span, 0, 1)
end

function Biomes.GetAccessibleLength(biome: BiomeConfig, playerRange: number): number
	if playerRange < biome.UnlockRange then
		return 0
	end
	local frac = Biomes.GetOpenFraction(biome, playerRange)
	return biome.MinOpenLength + (biome.FullOpenLength - biome.MinOpenLength) * frac
end

function Biomes.GetOpenEdgeZ(biome: BiomeConfig, playerRange: number): number
	local entryZ = Biomes.GetEntryZ(biome)
	if playerRange < biome.UnlockRange then
		return entryZ
	end
	return entryZ - Biomes.GetAccessibleLength(biome, playerRange)
end

function Biomes.IsDoorActive(biome: BiomeConfig, door: BiomeDoorConfig, playerRange: number): boolean
	if playerRange < biome.UnlockRange then
		return false
	end
	return door.AlongDist <= Biomes.GetAccessibleLength(biome, playerRange) + 0.01
end

function Biomes.GetActiveDoors(biome: BiomeConfig, playerRange: number): { BiomeDoorConfig }
	local out: { BiomeDoorConfig } = {}
	if playerRange < biome.UnlockRange then
		return out
	end
	local accLen = Biomes.GetAccessibleLength(biome, playerRange)
	for _, door in biome.Doors do
		if door.AlongDist <= accLen + 0.01 then
			table.insert(out, door)
		end
	end
	return out
end

function Biomes.GetRangeForAlongDist(biome: BiomeConfig, alongDist: number): number
	if alongDist <= biome.MinOpenLength then
		return biome.UnlockRange
	end
	local frac =
		math.clamp((alongDist - biome.MinOpenLength) / math.max(1, biome.FullOpenLength - biome.MinOpenLength), 0, 1)
	return math.ceil(biome.UnlockRange + (biome.FullRange - biome.UnlockRange) * frac)
end

function Biomes.GetNextOpenMoreRange(biome: BiomeConfig, playerRange: number): number
	if playerRange < biome.UnlockRange then
		return biome.UnlockRange
	end
	-- Prefer the nearest unopened doorway inside this biome, otherwise the biome's FullRange
	local best: number? = nil
	for _, door in biome.Doors do
		if not Biomes.IsDoorActive(biome, door, playerRange) then
			local req = Biomes.GetRangeForAlongDist(biome, door.AlongDist)
			if not best or req < best then
				best = req
			end
		end
	end
	if best and best > playerRange then
		return best
	end
	return biome.FullRange
end

function Biomes.GetNextLocked(playerRange: number): BiomeConfig?
	for _, b in List do
		if playerRange < b.UnlockRange then
			return b
		end
	end
	return nil
end

function Biomes.GetHighestUnlockedOrder(playerRange: number): number
	local best = 1
	for _, b in List do
		if playerRange >= b.UnlockRange then
			best = b.Order
		end
	end
	return best
end

function Biomes.GetSlidingEdgeState(playerRange: number): SlidingEdgeState?
	local highest = Biomes.GetByOrder(Biomes.GetHighestUnlockedOrder(playerRange))
	local frac = Biomes.GetOpenFraction(highest, playerRange)
	if frac >= 1.0 then
		return nil -- Fully opened all the way to the north end of the final biome!
	end
	local accLen = Biomes.GetAccessibleLength(highest, playerRange)
	local edgeZ = Biomes.GetEntryZ(highest) - accLen
	return {
		Biome = highest,
		EdgeZ = edgeZ,
		OpenFraction = frac,
		AccessibleLength = accLen,
		NextRange = Biomes.GetNextOpenMoreRange(highest, playerRange),
	}
end

function Biomes.GetMinAllowedZ(playerRange: number): number
	local edge = Biomes.GetSlidingEdgeState(playerRange)
	if edge then
		return math.max(Biomes.MapMinZ, edge.EdgeZ)
	end
	local nextLocked = Biomes.GetNextLocked(playerRange)
	if nextLocked then
		return math.max(Biomes.MapMinZ, Biomes.GetBarrierZ(nextLocked))
	end
	return Biomes.MapMinZ
end

function Biomes.GetBiomeAtZ(z: number): BiomeConfig
	for _, b in List do
		local zMax = b.CenterPosition.Z + b.BoundsSize.Z * 0.5
		local zMin = b.CenterPosition.Z - b.BoundsSize.Z * 0.5
		if z <= zMax and z >= zMin then
			return b
		end
	end
	if z > List[1].CenterPosition.Z then
		return List[1]
	end
	return List[#List]
end

-- Platform altitude varies. Use the same shared-edge priority as the flight banner.
function Biomes.GetHuntBiomeId(pos: Vector3): string?
	local biome = Biomes.GetBiomeAtZ(pos.Z)
	local delta = pos - biome.CenterPosition
	if math.abs(delta.X) <= biome.BoundsSize.X * 0.5 and math.abs(delta.Z) <= biome.BoundsSize.Z * 0.5 then
		return biome.Id
	end
	return nil
end

function Biomes.GetGroundYAtZ(z: number): number
	for i = 1, #List - 1 do
		local curr = List[i]
		local nxt = List[i + 1]
		local borderZ = Biomes.GetBarrierZ(nxt)
		if z <= borderZ + 16 and z >= borderZ - 16 then
			local alpha = math.clamp((borderZ + 16 - z) / 32, 0, 1)
			return curr.CenterPosition.Y + (nxt.CenterPosition.Y - curr.CenterPosition.Y) * alpha
		end
	end
	return Biomes.GetBiomeAtZ(z).CenterPosition.Y
end

return Biomes
