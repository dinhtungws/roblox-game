--!strict

-- MonsterPath: Deterministic constant-speed doorway-to-doorway arena path evaluator.
-- Shared identically by Server (BiomeMonsterService + HuntService hit validation) and
-- Client (MonsterAnimatorController) so monsters cross from DoorIn -> Arena -> DoorOut
-- with ZERO per-frame network replication!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local Types = require(Shared:WaitForChild("Types"))

export type MonsterSpawnRecord = Types.MonsterSpawnRecord
export type PathStage = "Entering" | "Crossing" | "Exiting" | "Finished"

export type EvaluatedPose = {
	Position: Vector3,
	Direction: Vector3,
	Yaw: number,
	Speed: number,
	Progress: number,
	Distance: number,
	TotalLength: number,
	TotalDuration: number,
	Stage: PathStage,
	Finished: boolean,
}

type BakedPath = {
	Points: { Vector3 },
	CumDist: { number },
	TotalLength: number,
	EnterDist: number,
	ExitStartDist: number,
}

local MonsterPath = {}

local SAMPLE_COUNT = 32
local pathCache: { [string]: BakedPath } = {}
local cacheOrder: { string } = {}
local MAX_CACHE_ENTRIES = 256

local function catmullRom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2 = t * t
	local t3 = t2 * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

local function buildPath(
	biome: BiomesConfig.BiomeConfig,
	doorInIdx: number,
	doorOutIdx: number,
	seed: number
): BakedPath
	local cacheKey = `{biome.Id}|{doorInIdx}|{doorOutIdx}|{seed}`
	local cached = pathCache[cacheKey]
	if cached then
		return cached
	end

	local dIn = biome.Doors[doorInIdx] or biome.Doors[1]
	local dOut = biome.Doors[doorOutIdx] or biome.Doors[2] or biome.Doors[1]
	local rng = Random.new(seed)

	local halfX = biome.BoundsSize.X * 0.5
	local safeHalfX = halfX - 18
	local entryZ = BiomesConfig.GetEntryZ(biome)
	local groundY = biome.CenterPosition.Y

	-- Keep mid-arena waypoints cleanly within the span of the two chosen active doors so
	-- a monster NEVER wanders into the unopened zone behind the sliding edge wall!
	local minAlong = math.max(18, math.min(dIn.AlongDist, dOut.AlongDist) - 10)
	local maxAlong = math.min(biome.BoundsSize.Z - 18, math.max(dIn.AlongDist, dOut.AlongDist) + 12)

	local p0 = dIn.BehindPos
	local p1 = dIn.ThresholdPos
	local p4 = dOut.ThresholdPos
	local p5 = dOut.BehindPos

	-- Two deterministic organic waypoints across the checkerboard arena
	local mid1Along = math.clamp(
		dIn.AlongDist + (dOut.AlongDist - dIn.AlongDist) * 0.34 + rng:NextNumber(-14, 14),
		minAlong,
		maxAlong
	)
	local mid2Along = math.clamp(
		dIn.AlongDist + (dOut.AlongDist - dIn.AlongDist) * 0.68 + rng:NextNumber(-14, 14),
		minAlong,
		maxAlong
	)

	-- If both doors are on the same wall, arc cleanly deep into the center of the arena
	local mid1X: number
	local mid2X: number
	if dIn.Side == dOut.Side then
		local inwardSign = -dIn.Side
		mid1X = inwardSign * rng:NextNumber(8, safeHalfX * 0.65)
		mid2X = inwardSign * rng:NextNumber(6, safeHalfX * 0.55)
	else
		mid1X = p1.X * 0.38 + p4.X * 0.12 + rng:NextNumber(-20, 20)
		mid2X = p1.X * 0.12 + p4.X * 0.38 + rng:NextNumber(-20, 20)
	end
	mid1X = math.clamp(mid1X, -safeHalfX, safeHalfX)
	mid2X = math.clamp(mid2X, -safeHalfX, safeHalfX)

	local p2 = Vector3.new(mid1X, groundY, entryZ - mid1Along)
	local p3 = Vector3.new(mid2X, groundY, entryZ - mid2Along)

	-- Piecewise polyline: straight entry P0->P1, smooth Catmull-Rom crossing P1->P2->P3->P4, straight exit P4->P5
	local pts: { Vector3 } = { p0, p1 }
	local curveCtrl = { p0, p1, p2, p3, p4, p5 }
	local spans = 3 -- (p1->p2), (p2->p3), (p3->p4)
	local stepsPerSpan = math.max(6, math.floor(SAMPLE_COUNT / spans))

	for seg = 1, spans do
		local c0 = curveCtrl[seg]
		local c1 = curveCtrl[seg + 1]
		local c2 = curveCtrl[seg + 2]
		local c3 = curveCtrl[seg + 3]
		for k = 1, stepsPerSpan do
			local t = k / stepsPerSpan
			local pt = catmullRom(c0, c1, c2, c3, t)
			-- Clamp interior crossing cleanly inside walls & active Z range
			local clampedX = math.clamp(pt.X, -halfX + 6, halfX - 6)
			local clampedZ = math.clamp(pt.Z, entryZ - maxAlong, entryZ - minAlong)
			table.insert(pts, Vector3.new(clampedX, groundY, clampedZ))
		end
	end
	table.insert(pts, p5)

	local cumDist: { number } = table.create(#pts, 0)
	local total = 0
	for i = 2, #pts do
		total += (pts[i] - pts[i - 1]).Magnitude
		cumDist[i] = total
	end

	local enterDist = (p1 - p0).Magnitude
	local exitLen = (p5 - p4).Magnitude

	local baked: BakedPath = {
		Points = pts,
		CumDist = cumDist,
		TotalLength = math.max(1, total),
		EnterDist = enterDist,
		ExitStartDist = math.max(enterDist, total - exitLen),
	}

	if #cacheOrder >= MAX_CACHE_ENTRIES then
		local oldest = table.remove(cacheOrder, 1)
		if oldest then
			pathCache[oldest] = nil
		end
	end
	pathCache[cacheKey] = baked
	table.insert(cacheOrder, cacheKey)

	return baked
end

local ENTRY_RAMP_DURATION = 0.85 -- Smooth deterministic doorway emergence acceleration (0.45x -> 1.0x speed)
local ENTRY_START_MULT = 0.45

local function computeDeterministicDistanceAndSpeed(
	elapsed: number,
	cruiseSpeed: number,
	totalLen: number
): (number, number, number)
	local rampDur = math.min(ENTRY_RAMP_DURATION, totalLen / math.max(1, cruiseSpeed) * 0.25)
	local rampDist = cruiseSpeed * (ENTRY_START_MULT + 0.5 * (1 - ENTRY_START_MULT)) * rampDur
	local totalDur = rampDur + math.max(0, totalLen - rampDist) / cruiseSpeed

	if elapsed <= 0 then
		return 0, cruiseSpeed * ENTRY_START_MULT, totalDur
	elseif elapsed < rampDur and rampDur > 0.001 then
		local frac = elapsed / rampDur
		local instSpeed = cruiseSpeed * (ENTRY_START_MULT + (1 - ENTRY_START_MULT) * frac)
		local dist = cruiseSpeed * (ENTRY_START_MULT * elapsed + 0.5 * (1 - ENTRY_START_MULT) * elapsed * frac)
		return dist, instSpeed, totalDur
	else
		local dist = rampDist + (elapsed - rampDur) * cruiseSpeed
		return dist, cruiseSpeed, totalDur
	end
end

function MonsterPath.GetDuration(record: MonsterSpawnRecord): number
	local biome = BiomesConfig.Get(record.BiomeId)
	if not biome then
		return 10
	end
	local baked = buildPath(biome, record.DoorIn, record.DoorOut, record.Seed)
	local _, _, totalDur = computeDeterministicDistanceAndSpeed(0, math.max(1, record.Speed), baked.TotalLength)
	return totalDur
end

-- Exact deterministic evaluator called identically on Server and Client!
function MonsterPath.Evaluate(record: MonsterSpawnRecord, serverTime: number): EvaluatedPose
	local biome = BiomesConfig.Get(record.BiomeId) or BiomesConfig.List[1]
	local baked = buildPath(biome, record.DoorIn, record.DoorOut, record.Seed)
	local speed = math.max(1, record.Speed)
	local totalLen = baked.TotalLength

	local isFrozen = record.FrozenAtTime ~= nil and record.FrozenAtTime > 0
	local evalTime = if isFrozen then record.FrozenAtTime :: number else serverTime
	local elapsed = evalTime - record.StartTime
	local rawDist, instSpeed, totalDur = computeDeterministicDistanceAndSpeed(elapsed, speed, totalLen)

	local finished = (not isFrozen) and rawDist >= totalLen
	local dist = math.clamp(rawDist, 0, totalLen)

	local pts = baked.Points
	local cum = baked.CumDist
	local n = #pts

	-- Binary search cumulative distance segment
	local lo = 1
	local hi = n - 1
	while lo < hi do
		local mid = math.floor((lo + hi + 1) * 0.5)
		if cum[mid] <= dist then
			lo = mid
		else
			hi = mid - 1
		end
	end

	local a = pts[lo]
	local b = pts[math.min(n, lo + 1)]
	local segLen = math.max(0.0001, cum[math.min(n, lo + 1)] - cum[lo])
	local alpha = math.clamp((dist - cum[lo]) / segLen, 0, 1)
	local groundPos = a:Lerp(b, alpha)
	local segVec = b - a
	local flatDir = Vector3.new(segVec.X, 0, segVec.Z)
	local dir = if flatDir.Magnitude > 0.001 then flatDir.Unit else Vector3.new(0, 0, -1)
	local yaw = math.atan2(-dir.X, -dir.Z)

	local stage: PathStage
	if finished then
		stage = "Finished"
	elseif dist < baked.EnterDist then
		stage = "Entering"
	elseif dist > baked.ExitStartDist then
		stage = "Exiting"
	else
		stage = "Crossing"
	end

	return {
		Position = Vector3.new(groundPos.X, groundPos.Y + record.HipHeight, groundPos.Z),
		Direction = dir,
		Yaw = yaw,
		Speed = if isFrozen or finished then 0 else instSpeed,
		Progress = dist / totalLen,
		Distance = dist,
		TotalLength = totalLen,
		TotalDuration = totalDur,
		Stage = stage,
		Finished = finished,
	}
end

return MonsterPath
