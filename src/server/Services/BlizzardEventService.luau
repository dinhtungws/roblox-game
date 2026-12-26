--!strict

-- BlizzardEventService: owns Blizzard Event special monster lifecycle.
-- Picks 2 non-adjacent biomes (index gap >= 2), spawns up to MAX_SPECIAL_PER_BIOME per biome
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))

local BiomeMonsterService = require(script.Parent:WaitForChild("BiomeMonsterService"))
local EventService = require(script.Parent:WaitForChild("EventService"))

local BlizzardEventService = {
	Name = "BlizzardEventService",
}

local rng = Random.new()
local currentCycleId = -1
local aliveByBiome: { [string]: number } = {}
local chosenBiomes: { BiomesConfig.BiomeConfig } = {}
local tracked: { [string]: BiomesConfig.BiomeConfig } = {}

local function syncActiveBiomes()
	local activeIds: { string } = {}
	local statusList: { { BiomeId: string, Alive: number, Max: number } } = {}
	local maxPerBiome = BlizzardConfig.SpecialMonsters.MAX_SPECIAL_PER_BIOME
	for _, biome in chosenBiomes do
		local alive = aliveByBiome[biome.Id] or 0
		table.insert(statusList, {
			BiomeId = biome.Id,
			Alive = alive,
			Max = maxPerBiome,
		})
		table.insert(activeIds, biome.Id)
	end
	EventService:SetBlizzardBiomes(activeIds, currentCycleId, statusList)
end

local function pickNonAdjacentBiomes(): { BiomesConfig.BiomeConfig }
	local list = BiomesConfig.List
	local gap = BlizzardConfig.SpecialMonsters.MIN_BIOME_INDEX_GAP
	local pairsList: { { BiomesConfig.BiomeConfig } } = {}
	for i = 1, #list do
		for j = i + 1, #list do
			if math.abs(list[i].Order - list[j].Order) >= gap then
				table.insert(pairsList, { list[i], list[j] })
			end
		end
	end
	if #pairsList == 0 then
		return {}
	end
	return pairsList[rng:NextInteger(1, #pairsList)]
end

local function refill(biome: BiomesConfig.BiomeConfig, cycleId: number)
	local schedule = BlizzardConfig.Schedule
	local now = workspace:GetServerTimeNow()
	if currentCycleId ~= cycleId or not EventService:IsBlizzardActive()
		or math.floor(now / schedule.CYCLE) ~= cycleId or now % schedule.CYCLE >= schedule.DURATION then
		return
	end

	local pool = BlizzardConfig.SpecialMonsters.SpeciesIds
	while aliveByBiome[biome.Id] < BlizzardConfig.SpecialMonsters.MAX_SPECIAL_PER_BIOME do
		local rec = BiomeMonsterService:SpawnBlizzardSpecial(biome, pool[rng:NextInteger(1, #pool)], cycleId)
		if not rec then
			task.delay(1, function()
				refill(biome, cycleId)
				if currentCycleId == cycleId then
					syncActiveBiomes()
				end
			end)
			return
		end
		tracked[rec.InstanceId] = biome
		aliveByBiome[biome.Id] += 1
	end
end

local function onBlizzardStart(cycleId: number)
	if cycleId == currentCycleId then
		return
	end
	currentCycleId = cycleId
	table.clear(tracked)
	table.clear(aliveByBiome)
	BiomeMonsterService:DespawnAllBlizzardMonsters()
	chosenBiomes = pickNonAdjacentBiomes()
	for _, biome in chosenBiomes do
		aliveByBiome[biome.Id] = 0
		refill(biome, cycleId)
	end
	syncActiveBiomes()
end

local function onBlizzardStop()
	table.clear(tracked)
	currentCycleId = -1
	table.clear(aliveByBiome)
	table.clear(chosenBiomes)
	BiomeMonsterService:DespawnAllBlizzardMonsters()
	EventService:SetBlizzardBiomes({}, 0)
end

function BlizzardEventService:Init()
	EventService:OnBlizzardChanged(function(isActive: boolean, cycleId: number)
		if isActive then
			onBlizzardStart(cycleId)
		else
			onBlizzardStop()
		end
	end)

	BiomeMonsterService:OnBlizzardMonsterRemoved(function(biomeId: string, instanceId: string)
		local biome = tracked[instanceId]
		if not biome then
			return
		end
		tracked[instanceId] = nil
		aliveByBiome[biomeId] -= 1
		refill(biome, currentCycleId)
		syncActiveBiomes()
	end)
end

function BlizzardEventService:Start()
	-- EventService:Start() fires OnBlizzardChanged if Blizzard is already active on boot
end

return BlizzardEventService
