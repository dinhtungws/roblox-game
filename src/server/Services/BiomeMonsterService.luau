--!strict

-- BiomeMonsterService (World & Rules Overhaul):
--   - Spawns deterministic doorway-to-doorway monster records inside Workspace.ActiveMonsterSpawns
--     (ZERO server BaseParts, ZERO per-frame position replication!)
--   - Picks a RANDOM active door in the biome (door & species chosen independently);
--     a door is active ONLY if it lies inside the open accessible area!
--   - Species weighted per biome by configured spawn basis points.
--   - Caps concurrent monsters per biome with a clean respawn timer
--   - Evaluates exact deterministic position via shared MonsterPath.Evaluate(record, serverTime)
--     so server hit validation matches client rendering to the millimeter!

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Registry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local MonsterPath = require(Shared:WaitForChild("MonsterPath"))
local Types = require(Shared:WaitForChild("Types"))
local MonsterFactory = require(Shared:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))
local Maid = require(Shared:WaitForChild("Maid"))

local DataService = require(script.Parent:WaitForChild("DataService"))

export type LiveMonsterRecord = {
	InstanceId: string,
	Species: MonstersConfig.MonsterSpeciesConfig,
	Biome: BiomesConfig.BiomeConfig,
	SpawnRecord: Types.MonsterSpawnRecord,
	Marker: Configuration,
	EndTime: number,
	ReservedByUserId: number, -- 0 = free
	ReservedAt: number,
	IsBlizzardSpecial: boolean?,
}

local BiomeMonsterService = {
	Name = "BiomeMonsterService",
}

local rng = Random.new()
local serviceMaid = Maid.new()
local monstersById: { [string]: LiveMonsterRecord } = {}
local countByBiome: { [string]: number } = {}
local nextSpawnAtByBiome: { [string]: number } = {}
local hipHeightCache: { [string]: number } = {}
local spawnsFolder: Folder? = nil
local blizzardRemovedCallbacks: { (biomeId: string, instanceId: string) -> () } = {}

local LOCKED_BIOME_AMBIENT_CAP = BiomesConfig.LockedMonsterCap
local MAX_TOTAL_MONSTERS = 0
local announcementTier: { [string]: number } = {}
for _, biome in BiomesConfig.List do
	MAX_TOTAL_MONSTERS += biome.MaxActiveMonsters
	-- Only the final two biomes announce their highest naturally spawning rarity.
	if biome.Order > #BiomesConfig.List - 2 then
		local highest = 0
		for _, species in MonstersConfig.GetForBiome(biome.Id) do
			if species.Weight > 0 then
				highest = math.max(highest, RaritiesConfig.Get(species.Rarity).Order)
			end
		end
		announcementTier[biome.Id] = highest
	end
end

local function getTotalActiveCount(): number
	local total = 0
	for _, c in pairs(countByBiome) do
		total += c
	end
	return total
end

local function getSpeciesHipHeight(speciesId: string): number
	local cached = hipHeightCache[speciesId]
	if cached then
		return cached
	end
	local tempModel = MonsterFactory.Create(speciesId, "Normal", "Normal", {
		VisualScale = BiomesConfig.WildMonsterScale,
		AddOutline = false,
		IncludeMutationVFX = false,
		IncludeTierDetail = false,
	})
	local _, extSize = tempModel:GetBoundingBox()
	local hip = tonumber(tempModel:GetAttribute("HipHeight")) or (extSize.Y * 0.5 + 0.15)
	tempModel:Destroy()
	hipHeightCache[speciesId] = hip
	return hip
end

-- Species selection is independent of doorway choice.
local function pickWeightedSpecies(biomeId: string): MonstersConfig.MonsterSpeciesConfig?
	local list = MonstersConfig.GetForBiome(biomeId)
	if #list == 0 then
		return nil
	end
	local totalWeight = 0
	for _, sp in list do
		totalWeight += sp.Weight
	end
	local roll = rng:NextNumber(0, totalWeight)
	local acc = 0
	for _, sp in list do
		acc += sp.Weight
		if roll <= acc then
			return sp
		end
	end
	return list[#list]
end

local function getMaxConnectedPlayerRange(): number
	local best = 0
	for _, plr in Players:GetPlayers() do
		local profile = DataService:GetProfile(plr)
		if profile and profile.Range > best then
			best = profile.Range
		end
	end
	return best
end

-- Picks two distinct RANDOM doorways (doorIn ~= doorOut).
-- Open biomes prioritize active open doors (~70%) and also seed locked-section doors (~30%)
-- when partially open. Locked biomes pick freely across all six doors.
local function pickDoorPairForBiome(
	biome: BiomesConfig.BiomeConfig,
	effectiveRange: number
): (BiomesConfig.BiomeDoorConfig?, BiomesConfig.BiomeDoorConfig?)
	local allDoors = biome.Doors
	if #allDoors < 2 then
		return nil, nil
	end

	local active = BiomesConfig.GetActiveDoors(biome, effectiveRange)
	local pool: { BiomesConfig.BiomeDoorConfig } = allDoors
	if #active >= 2 and #active < #allDoors then
		-- Partially open biome: 70% spawn strictly between open doors (huntable), 30% include unopened doors (ambient)
		if rng:NextNumber() < 0.70 then
			pool = active
		else
			-- Ensure at least one unopened door is chosen so the locked back half stays lively
			local lockedDoors: { BiomesConfig.BiomeDoorConfig } = {}
			for _, d in allDoors do
				if not BiomesConfig.IsDoorActive(biome, d, effectiveRange) then
					table.insert(lockedDoors, d)
				end
			end
			if #lockedDoors >= 1 then
				local lockedDoor = lockedDoors[rng:NextInteger(1, #lockedDoors)]
				local otherPool: { BiomesConfig.BiomeDoorConfig } = {}
				for _, d in allDoors do
					if d.Index ~= lockedDoor.Index then
						table.insert(otherPool, d)
					end
				end
				local otherDoor = otherPool[rng:NextInteger(1, #otherPool)]
				if rng:NextNumber() < 0.5 then
					return lockedDoor, otherDoor
				else
					return otherDoor, lockedDoor
				end
			end
		end
	end

	local inIdx = rng:NextInteger(1, #pool)
	local doorIn = pool[inIdx]
	local outChoice = rng:NextInteger(1, #pool - 1)
	if outChoice >= inIdx then
		outChoice += 1
	end
	local doorOut = pool[outChoice]
	return doorIn, doorOut
end

local function spawnMonsterInBiome(
	biome: BiomesConfig.BiomeConfig,
	effectiveRange: number,
	prewarmOffsetSec: number?
): LiveMonsterRecord?
	local folder = spawnsFolder
	if not folder then
		return nil
	end
	if getTotalActiveCount() >= MAX_TOTAL_MONSTERS then
		return nil
	end
	local doorIn, doorOut = pickDoorPairForBiome(biome, effectiveRange)
	if not (doorIn and doorOut) then
		return nil
	end
	local sp = pickWeightedSpecies(biome.Id)
	if not sp then
		return nil
	end

	local instanceId = HttpService:GenerateGUID(false)
	local speed = sp.Speed * rng:NextNumber(0.68, 0.84)
	local seed = rng:NextInteger(1, 2147483640)
	local hipHeight = getSpeciesHipHeight(sp.Id)
	local nowServer = Workspace:GetServerTimeNow()

	local spawnRecord: Types.MonsterSpawnRecord = {
		MonsterId = instanceId,
		SpeciesId = sp.Id,
		BiomeId = biome.Id,
		DoorIn = doorIn.Index,
		DoorOut = doorOut.Index,
		StartTime = nowServer,
		Speed = speed,
		Seed = seed,
		HipHeight = hipHeight,
		ReservedByUserId = 0,
		FrozenAtTime = 0,
	}

	local totalDuration = MonsterPath.GetDuration(spawnRecord)
	if prewarmOffsetSec and prewarmOffsetSec > 0 then
		-- Stagger initial wave partway across the arena so it feels immediately alive on entry
		local shift = math.min(prewarmOffsetSec, totalDuration * 0.55)
		spawnRecord.StartTime = nowServer - shift
	end

	-- Replicate ONLY this lightweight immutable spawn record (ZERO per-frame network updates!)
	local marker = Instance.new("Configuration")
	marker.Name = `Spawn_{sp.Id}_{string.sub(instanceId, 1, 6)}`
	marker:SetAttribute("MonsterId", instanceId)
	marker:SetAttribute("SpeciesId", sp.Id)
	marker:SetAttribute("SpeciesName", sp.Name)
	marker:SetAttribute("BiomeId", biome.Id)
	marker:SetAttribute("Rarity", sp.Rarity)
	marker:SetAttribute("DoorIn", doorIn.Index)
	marker:SetAttribute("DoorOut", doorOut.Index)
	marker:SetAttribute("StartTime", spawnRecord.StartTime)
	marker:SetAttribute("Speed", speed)
	marker:SetAttribute("Seed", seed)
	marker:SetAttribute("HipHeight", hipHeight)
	marker:SetAttribute("ReservedByUserId", 0)
	marker:SetAttribute("FrozenAtTime", 0)
	marker:SetAttribute("Consumed", false)
	marker.Parent = folder

	local rec: LiveMonsterRecord = {
		InstanceId = instanceId,
		Species = sp,
		Biome = biome,
		SpawnRecord = spawnRecord,
		Marker = marker,
		EndTime = spawnRecord.StartTime + totalDuration,
		ReservedByUserId = 0,
		ReservedAt = 0,
	}

	monstersById[instanceId] = rec
	countByBiome[biome.Id] = (countByBiome[biome.Id] or 0) + 1
	if not prewarmOffsetSec and announcementTier[biome.Id] == RaritiesConfig.Get(sp.Rarity).Order then
		Registry.Get().Events.RareMonsterSpawned:FireAllClients(sp.Name, biome.Name)
	end
	return rec
end

local function notifyBlizzardRemoved(rec: LiveMonsterRecord)
	if not rec.IsBlizzardSpecial then
		return
	end
	for _, cb in blizzardRemovedCallbacks do
		task.spawn(cb, rec.Biome.Id, rec.InstanceId)
	end
end

local function despawnRecord(rec: LiveMonsterRecord, scheduleRespawnDelay: boolean)
	monstersById[rec.InstanceId] = nil
	local biome = rec.Biome
	if not rec.IsBlizzardSpecial then
		countByBiome[biome.Id] = math.max(0, (countByBiome[biome.Id] or 1) - 1)
	end
	if rec.Marker.Parent then
		rec.Marker:Destroy()
	end
	if scheduleRespawnDelay and not rec.IsBlizzardSpecial then
		local now = os.clock()
		local readyAt = now + biome.RespawnDelay
		if (nextSpawnAtByBiome[biome.Id] or 0) < now then
			nextSpawnAtByBiome[biome.Id] = readyAt
		end
	end
	notifyBlizzardRemoved(rec)
end

function BiomeMonsterService:OnBlizzardMonsterRemoved(cb: (biomeId: string, instanceId: string) -> ())
	table.insert(blizzardRemovedCallbacks, cb)
end

function BiomeMonsterService:SpawnBlizzardSpecial(
	biome: BiomesConfig.BiomeConfig,
	speciesId: string,
	cycleId: number
): LiveMonsterRecord?
	local folder = spawnsFolder
	if not folder then
		return nil
	end
	local sp = MonstersConfig.Get(speciesId)
	if not sp then
		return nil
	end

	local effRange = getMaxConnectedPlayerRange()
	local active = BiomesConfig.GetActiveDoors(biome, effRange)
	local pool = if #active >= 2 then active else biome.Doors
	if #pool < 2 then
		return nil
	end
	local inIdx = rng:NextInteger(1, #pool)
	local doorIn = pool[inIdx]
	local outChoice = rng:NextInteger(1, #pool - 1)
	if outChoice >= inIdx then
		outChoice += 1
	end
	local doorOut = pool[outChoice]

	local instanceId = HttpService:GenerateGUID(false)
	local speed = sp.Speed * rng:NextNumber(0.55, 0.70) -- Slightly slower so players have a fair window to spot & slash
	local seed = rng:NextInteger(1, 2147483640)
	local hipHeight = getSpeciesHipHeight(sp.Id)
	local nowServer = Workspace:GetServerTimeNow()

	local spawnRecord: Types.MonsterSpawnRecord = {
		MonsterId = instanceId,
		SpeciesId = sp.Id,
		BiomeId = biome.Id,
		DoorIn = doorIn.Index,
		DoorOut = doorOut.Index,
		StartTime = nowServer,
		Speed = speed,
		Seed = seed,
		HipHeight = hipHeight,
		ReservedByUserId = 0,
		FrozenAtTime = 0,
	}

	local totalDuration = MonsterPath.GetDuration(spawnRecord)
	local marker = Instance.new("Configuration")
	marker.Name = `BlizzardSpawn_{sp.Id}_{string.sub(instanceId, 1, 6)}`
	marker:SetAttribute("MonsterId", instanceId)
	marker:SetAttribute("SpeciesId", sp.Id)
	marker:SetAttribute("SpeciesName", sp.Name)
	marker:SetAttribute("BiomeId", biome.Id)
	marker:SetAttribute("Rarity", sp.Rarity)
	marker:SetAttribute("DoorIn", doorIn.Index)
	marker:SetAttribute("DoorOut", doorOut.Index)
	marker:SetAttribute("StartTime", spawnRecord.StartTime)
	marker:SetAttribute("Speed", speed)
	marker:SetAttribute("Seed", seed)
	marker:SetAttribute("HipHeight", hipHeight)
	marker:SetAttribute("ReservedByUserId", 0)
	marker:SetAttribute("FrozenAtTime", 0)
	marker:SetAttribute("Consumed", false)
	marker:SetAttribute("IsBlizzardSpecial", true)
	marker:SetAttribute("BlizzardCycleId", cycleId)
	marker.Parent = folder

	local rec: LiveMonsterRecord = {
		InstanceId = instanceId,
		Species = sp,
		Biome = biome,
		SpawnRecord = spawnRecord,
		Marker = marker,
		EndTime = spawnRecord.StartTime + totalDuration,
		ReservedByUserId = 0,
		ReservedAt = 0,
		IsBlizzardSpecial = true,
	}
	monstersById[instanceId] = rec
	return rec
end

function BiomeMonsterService:DespawnAllBlizzardMonsters()
	local toRemove: { LiveMonsterRecord } = {}
	for _, rec in pairs(monstersById) do
		if rec.IsBlizzardSpecial then
			table.insert(toRemove, rec)
		end
	end
	for _, rec in toRemove do
		despawnRecord(rec, false)
	end
end

function BiomeMonsterService:GetMonster(instanceId: string): LiveMonsterRecord?
	return monstersById[instanceId]
end

function BiomeMonsterService:EvaluateMonster(instanceId: string, serverTime: number?): MonsterPath.EvaluatedPose?
	local rec = monstersById[instanceId]
	if not rec then
		return nil
	end
	local t = serverTime or Workspace:GetServerTimeNow()
	return MonsterPath.Evaluate(rec.SpawnRecord, t)
end

function BiomeMonsterService:ReserveMonster(
	instanceId: string,
	userId: number,
	currentBiomeId: string,
	freezeAtServerTime: number?
): (boolean, string?)
	local rec = monstersById[instanceId]
	if not rec or not rec.Marker.Parent then
		return false, "Monster already left through the doorway!"
	end
	if rec.SpawnRecord.BiomeId ~= currentBiomeId then
		return false, "Monster is in another biome."
	end
	if rec.ReservedByUserId ~= 0 and rec.ReservedByUserId ~= userId then
		return false, "Another hunter is already targeting this monster!"
	end
	local freezeT = freezeAtServerTime or Workspace:GetServerTimeNow()
	rec.ReservedByUserId = userId
	rec.ReservedAt = os.clock()
	rec.SpawnRecord.ReservedByUserId = userId
	rec.SpawnRecord.FrozenAtTime = freezeT
	rec.Marker:SetAttribute("ReservedByUserId", userId)
	rec.Marker:SetAttribute("FrozenAtTime", freezeT)
	return true, nil
end

local function unfreezeRecord(rec: LiveMonsterRecord)
	local frozenT = rec.SpawnRecord.FrozenAtTime
	if frozenT and frozenT > 0 then
		local nowServer = Workspace:GetServerTimeNow()
		local pausedDur = math.max(0, nowServer - frozenT)
		rec.SpawnRecord.StartTime += pausedDur
		rec.EndTime += pausedDur
		rec.SpawnRecord.FrozenAtTime = 0
		if rec.Marker.Parent then
			rec.Marker:SetAttribute("StartTime", rec.SpawnRecord.StartTime)
			rec.Marker:SetAttribute("FrozenAtTime", 0)
		end
	end
	rec.ReservedByUserId = 0
	rec.ReservedAt = 0
	rec.SpawnRecord.ReservedByUserId = 0
	if rec.Marker.Parent then
		rec.Marker:SetAttribute("ReservedByUserId", 0)
	end
end

function BiomeMonsterService:ReleaseMonster(instanceId: string, userId: number)
	local rec = monstersById[instanceId]
	if rec and rec.ReservedByUserId == userId then
		unfreezeRecord(rec)
	end
end

function BiomeMonsterService:ReleaseAllForUser(userId: number)
	for _, rec in pairs(monstersById) do
		if rec.ReservedByUserId == userId then
			unfreezeRecord(rec)
		end
	end
end

function BiomeMonsterService:ConsumeMonster(instanceId: string)
	local rec = monstersById[instanceId]
	if not rec then
		return
	end
	monstersById[instanceId] = nil
	local biome = rec.Biome
	if not rec.IsBlizzardSpecial then
		countByBiome[biome.Id] = math.max(0, (countByBiome[biome.Id] or 1) - 1)
		nextSpawnAtByBiome[biome.Id] = math.max(nextSpawnAtByBiome[biome.Id] or 0, os.clock() + biome.RespawnDelay)
	end

	local doomedMarker = rec.Marker
	if doomedMarker.Parent then
		doomedMarker:SetAttribute("Consumed", true)
		task.delay(0.35, function()
			if doomedMarker.Parent then
				doomedMarker:Destroy()
			end
		end)
	end
	notifyBlizzardRemoved(rec)
end

function BiomeMonsterService:GetSpawnStats()
	local byBiome: { [string]: { Count: number, ActiveDoors: number } } = {}
	local effRange = getMaxConnectedPlayerRange()
	for _, biome in BiomesConfig.List do
		byBiome[biome.Id] = {
			Count = countByBiome[biome.Id] or 0,
			ActiveDoors = #BiomesConfig.GetActiveDoors(biome, effRange),
		}
	end
	return {
		EffectiveRange = effRange,
		ByBiome = byBiome,
	}
end

function BiomeMonsterService:Init()
	local existing = Workspace:FindFirstChild("ActiveMonsterSpawns")
	if existing and existing:IsA("Folder") then
		existing:ClearAllChildren()
		spawnsFolder = existing
	else
		local f = Instance.new("Folder")
		f.Name = "ActiveMonsterSpawns"
		f.Parent = Workspace
		spawnsFolder = f
	end

	for _, biome in BiomesConfig.List do
		countByBiome[biome.Id] = 0
		nextSpawnAtByBiome[biome.Id] = 0
	end
end

function BiomeMonsterService:Start()
	-- Populate unlocked biomes first, then ambient monsters in locked biomes so the entire valley feels alive!
	local initRange = getMaxConnectedPlayerRange()
	for _, biome in BiomesConfig.List do
		if initRange >= biome.UnlockRange then
			local cap = biome.MaxActiveMonsters
			for i = 1, cap do
				spawnMonsterInBiome(biome, initRange, (i - 1) * 1.15)
			end
		end
	end
	for _, biome in BiomesConfig.List do
		if initRange < biome.UnlockRange then
			for i = 1, LOCKED_BIOME_AMBIENT_CAP do
				if getTotalActiveCount() >= MAX_TOTAL_MONSTERS then
					break
				end
				spawnMonsterInBiome(biome, initRange, (i - 1) * 1.45)
			end
		end
	end

	-- Lightweight 4Hz lifecycle scheduler (despawn after DoorOut + respawn timer + global cap)
	local acc = 0
	serviceMaid:Connect(RunService.Heartbeat, function(dt: number)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0

		local nowClock = os.clock()
		local nowServer = Workspace:GetServerTimeNow()

		-- 1. Expire finished monsters (walked behind DoorOut) and stale reservations
		for _, rec in table.clone(monstersById) do
			if not rec.Marker.Parent then
				despawnRecord(rec, false)
				continue
			end

			if rec.ReservedByUserId ~= 0 then
				if nowClock - rec.ReservedAt > 75 then
					unfreezeRecord(rec)
				end
				continue
			end

			if nowServer >= rec.EndTime then
				despawnRecord(rec, true)
			end
		end

		-- 2. Spawn new monsters respecting global cap (unlocked biomes prioritized, locked biomes get ambient roamers)
		local maxRange = getMaxConnectedPlayerRange()
		for pass = 1, 2 do
			local wantUnlocked = (pass == 1)
			for _, biome in BiomesConfig.List do
				if getTotalActiveCount() >= MAX_TOTAL_MONSTERS then
					break
				end
				local isUnlocked = maxRange >= biome.UnlockRange
				if isUnlocked ~= wantUnlocked then
					continue
				end
				local biomeCap = if isUnlocked then biome.MaxActiveMonsters else LOCKED_BIOME_AMBIENT_CAP
				local curCount = countByBiome[biome.Id] or 0
				if curCount < biomeCap and nowClock >= (nextSpawnAtByBiome[biome.Id] or 0) then
					for _ = 1, math.min(BiomesConfig.SpawnBatchSize, biomeCap - curCount) do
						if not spawnMonsterInBiome(biome, maxRange) then
							break
						end
					end
					local delay = if curCount < 2 then 0.65 else biome.RespawnDelay
					nextSpawnAtByBiome[biome.Id] = nowClock + delay
				end
			end
		end
	end)
end

return BiomeMonsterService
