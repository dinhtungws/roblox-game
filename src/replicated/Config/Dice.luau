--!strict

-- DiceConfig: Shared Dice System + Exact Mathematical Odds Tables for Mutations & Sizes.
--   - 5 Dice Types: Normal, Gold, Rainbow, Void, Glitch
--   - Each die rolls faces 1..6 using its own face probability distribution and maps each face
--     to a Luck multiplier; multiple dice multiply together!
--   - Lucky Hunt independently rolls the Lucky Hunt mutation and size tables.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local SizesConfig = require(script.Parent:WaitForChild("Sizes"))

export type DiceTier = Types.DiceTier
export type MutationId = Types.MutationId
export type SizeTierId = Types.SizeTierId

export type DiceTierConfig = {
	Id: DiceTier,
	Order: number,
	DisplayName: string,
	IconKey: string,
	Color: Color3,
	DarkColor: Color3,
	FaceWeights: { number }, -- 6 weights for faces 1..6
	FaceMults: { number }, -- 6 Luck multipliers for faces 1..6
	Description: string,
}

export type OddsTableRow = {
	Id: string,
	Label: string,
	MultLabel: string,
	Color: Color3,
	IconKey: string?,
	AvgPct: number,
	BestPct: number,
	LuckyPct: number,
}

local Weapons = require(script.Parent.Weapons)
local MAX_ACTIVE_DICE = 8

local TierList: { DiceTierConfig } = {
	{
		Id = "Normal",
		Order = 1,
		DisplayName = "Normal Dice",
		IconKey = "dice_normal",
		Color = Color3.fromRGB(226, 232, 240),
		DarkColor = Color3.fromRGB(100, 116, 139),
		FaceWeights = { 1, 1, 1, 1, 1, 1 },
		FaceMults = { 1, 2, 3, 4, 5, 6 },
		Description = "Luck equals the rolled face.",
	},
	{
		Id = "Gold",
		Order = 2,
		DisplayName = "Gold Dice",
		IconKey = "dice_gold_v2",
		Color = Color3.fromRGB(250, 204, 21),
		DarkColor = Color3.fromRGB(180, 116, 12),
		FaceWeights = { 0, 1, 1, 1, 1, 1 },
		FaceMults = { 1, 2, 3, 4, 5, 6 },
		Description = "Luck equals the rolled face.",
	},
	{
		Id = "Rainbow",
		Order = 3,
		DisplayName = "Rainbow Dice",
		IconKey = "dice_rainbow_v2",
		Color = Color3.fromRGB(232, 121, 249),
		DarkColor = Color3.fromRGB(56, 189, 248),
		FaceWeights = { 0, 0, 1, 1, 1, 1 },
		FaceMults = { 1, 2, 3, 4, 5, 6 },
		Description = "Luck equals the rolled face.",
	},
	{
		Id = "Void",
		Order = 4,
		DisplayName = "Void Dice",
		IconKey = "dice_void",
		Color = Color3.fromRGB(168, 85, 247),
		DarkColor = Color3.fromRGB(59, 7, 100),
		FaceWeights = { 4, 8, 12, 20, 26, 30 },
		FaceMults = { 4.0, 7.0, 12.0, 18.0, 26.0, 36.0 },
		Description = "Abyssal gravity die biased toward 5-6 (x4 to x36 Luck).",
	},
	{
		Id = "Glitch",
		Order = 5,
		DisplayName = "Glitch Dice",
		IconKey = "dice_glitch",
		Color = Color3.fromRGB(34, 211, 238),
		DarkColor = Color3.fromRGB(217, 70, 239),
		FaceWeights = { 5, 5, 8, 16, 26, 40 },
		FaceMults = { 5.0, 10.0, 20.0, 35.0, 60.0, 100.0 },
		Description = "Corrupted apex die with massive 6-face jackpots (up to x100 Luck!).",
	},
}

local ById: { [DiceTier]: DiceTierConfig } = {} :: { [DiceTier]: DiceTierConfig }
for _, cfg in TierList do
	ById[cfg.Id] = cfg
end

-- Normal hunt rows store weights in hundredths for the HUD. Only the
-- sampler divides by the total. Lucky tables already sum to one.
local function mutations(
	normal: number,
	silver: number,
	gold: number,
	frost: number,
	luminous: number,
	rainbow: number,
	ruby: number
): { [MutationId]: number }
	return {
		Normal = normal / 100,
		Silver = silver / 100,
		Gold = gold / 100,
		Frost = frost / 100,
		Luminous = luminous / 100,
		Rainbow = rainbow / 100,
		Ruby = ruby / 100,
	}
end
local AVERAGE_MUTATIONS = mutations(40, 30, 15, 10, 5, 1, 0.5)
local BEST_MUTATIONS = mutations(35, 25, 10, 10, 6, 2, 1)
local LUCKY_MUTATION_PROBS = mutations(0, 0, 0, 0, 25, 35, 40)
local function sizes(
	normal: number,
	big: number,
	large: number,
	huge: number,
	gigantic: number,
	massive: number,
	colossal: number,
	titanic: number
): { [SizeTierId]: number }
	return {
		Normal = normal / 100,
		Big = big / 100,
		Large = large / 100,
		Huge = huge / 100,
		Gigantic = gigantic / 100,
		Massive = massive / 100,
		Colossal = colossal / 100,
		Titanic = titanic / 100,
	}
end
local SIZE_PROBS = sizes(40, 30, 20, 10, 5, 2, 1, 0.5)
local BEST_SIZES = sizes(35, 25, 15, 8, 6, 3, 2, 1)
local LUCKY_SIZE_PROBS = sizes(0, 0, 0, 0, 0, 25, 35, 40)

local DiceConfig = {
	List = TierList,
	ById = ById,
	MaxActiveDice = MAX_ACTIVE_DICE,
	LuckyMutationProbs = LUCKY_MUTATION_PROBS,
	LuckySizeProbs = LUCKY_SIZE_PROBS,
}

-- Row index is DiceRank. Columns: count, rainbow, gold.
local weaponRows = {
	{ 1, 0, 0 },
	{ 2, 0, 0 },
	{ 2, 0, 1 },
	{ 3, 0, 1 },
	{ 3, 0, 2 },
	{ 4, 0, 2 },
	{ 4, 0, 4 },
	{ 5, 0, 5 },
	{ 5, 1, 4 },
	{ 6, 1, 5 },
	{ 6, 2, 4 },
	{ 7, 2, 5 },
	{ 7, 3, 4 },
	{ 8, 4, 4 },
	{ 8, 5, 3 },
}
function DiceConfig.GetWeaponRow(rank: number): { DiceTier }
	local row = weaponRows[rank] or weaponRows[1]
	local tiers: { DiceTier } = {}
	for i = 1, row[1] do
		tiers[i] = if i <= row[2] then "Rainbow" elseif i <= row[2] + row[3] then "Gold" else "Normal"
	end
	return tiers
end

function DiceConfig.Get(tier: DiceTier): DiceTierConfig
	return ById[tier] or ById.Normal
end

function DiceConfig.GetAverageMult(tier: DiceTier): number
	local cfg = DiceConfig.Get(tier)
	local wSum = 0
	local vSum = 0
	for i = 1, 6 do
		local w = cfg.FaceWeights[i]
		wSum += w
		vSum += w * cfg.FaceMults[i]
	end
	return if wSum > 0 then (vSum / wSum) else 1
end

function DiceConfig.GetBestMult(tier: DiceTier): number
	local cfg = DiceConfig.Get(tier)
	return cfg.FaceMults[6] or 1
end

function DiceConfig.RollSingleDie(tier: DiceTier, rng: Random): (number, number)
	local cfg = DiceConfig.Get(tier)
	local totalW = 0
	for i = 1, 6 do
		totalW += cfg.FaceWeights[i]
	end
	local pick = rng:NextNumber(0, totalW)
	local acc = 0
	for face = 1, 6 do
		acc += cfg.FaceWeights[face]
		if pick < acc then
			return face, cfg.FaceMults[face]
		end
	end
	return 6, cfg.FaceMults[6]
end

-- Weapon dice and permanent bonus dice share the eight visible slots.
function DiceConfig.GetPlayerDiceLineup(profile: Types.PlayerData?): { DiceTier }
	local lineup =
		DiceConfig.GetWeaponRow(if profile then Weapons.GetOrDefault(profile.EquippedWeaponId).DiceRank else 1)

	if profile and profile.BonusDice then
		local bonusPool: { DiceTier } = {}
		local orderDesc: { DiceTier } = { "Glitch", "Void", "Rainbow", "Gold", "Normal" }
		for _, tier in orderDesc do
			local count = math.floor(profile.BonusDice[tier] or 0)
			for _ = 1, math.min(count, MAX_ACTIVE_DICE) do
				table.insert(bonusPool, tier)
			end
		end

		for _, bTier in bonusPool do
			if #lineup < MAX_ACTIVE_DICE then
				table.insert(lineup, bTier)
			else
				-- Replace lowest-order die if this bonus die is strictly stronger
				local minIdx = 1
				local minOrder = DiceConfig.Get(lineup[1]).Order
				for i = 2, #lineup do
					local o = DiceConfig.Get(lineup[i]).Order
					if o < minOrder then
						minOrder = o
						minIdx = i
					end
				end
				if DiceConfig.Get(bTier).Order > minOrder then
					lineup[minIdx] = bTier
				end
			end
		end
	end

	-- Sort highest tier first for crisp display
	table.sort(lineup, function(a, b)
		return DiceConfig.Get(a).Order > DiceConfig.Get(b).Order
	end)
	return lineup
end

function DiceConfig.ComputeAverageAndBestLuck(lineup: { DiceTier }, luckMult: number?): (number, number)
	local mult = luckMult or 1.0
	local avg = 1.0
	local best = 1.0
	for _, tier in lineup do
		avg *= DiceConfig.GetAverageMult(tier)
		best *= DiceConfig.GetBestMult(tier)
	end
	return math.max(1, avg * mult), math.max(1, best * mult)
end

function DiceConfig.FormatLineupSummary(lineup: { DiceTier }): string
	local counts: { [DiceTier]: number } = {}
	for _, t in lineup do
		counts[t] = (counts[t] or 0) + 1
	end
	local parts: { string } = {}
	local orderDesc: { DiceTier } = { "Glitch", "Void", "Rainbow", "Gold", "Normal" }
	for _, t in orderDesc do
		local c = counts[t]
		if c and c > 0 then
			table.insert(parts, `{c}x {t}`)
		end
	end
	return if #parts > 0 then table.concat(parts, " • ") else "No dice"
end

-- Each die reduces the remaining gap to the normal hunt ceiling.
-- A common exponent keeps odds tied to the product, irrespective of weapon.
local function dieGap(_tier: DiceTier, roll: number): number
	return roll ^ -0.08
end
local function equipmentGap(mult: number): number
	return math.max(1, mult) ^ -0.08
end
function DiceConfig.RollQuality(lineup: { DiceTier }, rolls: { number }, mult: number): number
	local gap = equipmentGap(mult)
	for i, tier in lineup do
		gap *= dieGap(tier, rolls[i])
	end
	return 1 - gap
end

-- Expected quality for independent dice.
function DiceConfig.QualityStats(lineup: { DiceTier }, mult: number): (number, number)
	local avgGap = equipmentGap(mult)
	local bestGap = avgGap
	for _, tier in lineup do
		local cfg = DiceConfig.Get(tier)
		local weight, weightedGap = 0, 0
		for i, w in cfg.FaceWeights do
			weight += w
			weightedGap += w * dieGap(tier, cfg.FaceMults[i])
		end
		avgGap *= weightedGap / weight
		bestGap *= dieGap(tier, cfg.FaceMults[6])
	end
	return 1 - avgGap, 1 - bestGap
end

local function rollProgress(quality: number, mean: number?, best: number?): number
	local low = mean or 0
	local high = best or 1
	if high <= low then
		return 0
	end
	return math.clamp((quality - low) / (high - low), 0, 1)
end

function DiceConfig.UpgradeChance(quality: number, mean: number, best: number, useLucky: boolean): number
	if useLucky then
		return 0.20
	end
	return 0.002 + (0.05 - 0.002) * rollProgress(quality, mean, best)
end

function DiceConfig.CanImprove(lineup: { DiceTier }, tier: DiceTier): boolean
	return #lineup < MAX_ACTIVE_DICE or DiceConfig.Get(tier).Order > DiceConfig.Get(lineup[#lineup]).Order
end

local function blend<K>(base: { [K]: number }, ceiling: { [K]: number }, quality: number): { [K]: number }
	local probs = table.clone(base)
	local total = 0
	for id, p in base do
		local weight = p + (ceiling[id] - p) * quality
		probs[id] = weight
		total += weight
	end
	assert(total > 0, "Empty Hunt reward table")
	for id, weight in probs do
		probs[id] = weight / total
	end
	return probs
end

function DiceConfig.ComputeMutationProbs(
	quality: number,
	_isBlizzard: boolean,
	useLucky: boolean,
	meanQuality: number?,
	bestQuality: number?
): { [MutationId]: number }
	if useLucky then
		return table.clone(LUCKY_MUTATION_PROBS)
	end
	return blend(AVERAGE_MUTATIONS, BEST_MUTATIONS, rollProgress(quality, meanQuality, bestQuality))
end

function DiceConfig.RollMutation(
	quality: number,
	isBlizzard: boolean,
	useLucky: boolean,
	rng: Random,
	meanQuality: number,
	bestQuality: number
): MutationId
	local probs = DiceConfig.ComputeMutationProbs(quality, isBlizzard, useLucky, meanQuality, bestQuality)
	local order: { MutationId } = { "Ruby", "Rainbow", "Luminous", "Frost", "Gold", "Silver", "Normal" }
	local r = rng:NextNumber()
	local acc = 0
	for _, mutId in order do
		acc += probs[mutId] or 0
		if (probs[mutId] or 0) > 0 and r < acc then
			return mutId
		end
	end
	return if useLucky then "Luminous" else "Normal"
end

function DiceConfig.ComputeSizeProbs(
	quality: number,
	useLucky: boolean,
	meanQuality: number?,
	bestQuality: number?
): { [SizeTierId]: number }
	return if useLucky
		then table.clone(LUCKY_SIZE_PROBS)
		else blend(SIZE_PROBS, BEST_SIZES, rollProgress(quality, meanQuality, bestQuality))
end

function DiceConfig.RollSize(
	quality: number,
	useLucky: boolean,
	rng: Random,
	meanQuality: number,
	bestQuality: number
): (SizeTierId, { Types.SizeStepEntry })
	local probs = DiceConfig.ComputeSizeProbs(quality, useLucky, meanQuality, bestQuality)
	local roll = rng:NextNumber()
	local cumulative = 0
	local steps: { Types.SizeStepEntry } = {}
	for _, sz in SizesConfig.List do
		local p = probs[sz.Id] or 0
		cumulative += p
		table.insert(steps, { SizeId = sz.Id, OddsDenom = if p > 0 then 1 / p else 0 })
		if p > 0 and roll <= cumulative then
			return sz.Id, steps
		end
	end
	return "Titanic", steps
end

function DiceConfig.FormatPct(prob: number): string
	return string.format("%.2f%%", prob * 100)
end

function DiceConfig.BuildMutationOddsRows(
	_meanQuality: number,
	_bestQuality: number,
	_isBlizzard: boolean
): { OddsTableRow }
	local pAvg = AVERAGE_MUTATIONS
	local pBest = BEST_MUTATIONS
	local pLucky = LUCKY_MUTATION_PROBS

	local defs: { { Id: MutationId, Label: string, IconKey: string? } } = {
		{ Id = "Normal", Label = "No Mutation", IconKey = nil },
		{ Id = "Silver", Label = "Silver", IconKey = "mut_silver" },
		{ Id = "Gold", Label = "Gold", IconKey = "mut_gold" },
		{ Id = "Frost", Label = "Frost", IconKey = "biome_snow_peak" },
		{ Id = "Luminous", Label = "Luminous", IconKey = "mut_gold" },
		{ Id = "Rainbow", Label = "Rainbow", IconKey = "mut_rainbow" },
		{ Id = "Ruby", Label = "Ruby", IconKey = "mut_ruby" },
	}

	local rows: { OddsTableRow } = {}
	for _, d in defs do
		local mut = SizesConfig.GetMutation(d.Id)
		local multStr = if mut.IncomeMult == math.floor(mut.IncomeMult)
			then `x{math.floor(mut.IncomeMult)}`
			else string.format("x%.1f", mut.IncomeMult)
		table.insert(rows, {
			Id = d.Id,
			Label = d.Label,
			MultLabel = multStr,
			Color = mut.Color,
			IconKey = d.IconKey,
			AvgPct = pAvg[d.Id] or 0,
			BestPct = pBest[d.Id] or 0,
			LuckyPct = pLucky[d.Id] or 0,
		})
	end
	return rows
end

function DiceConfig.BuildSizeOddsRows(_meanQuality: number, _bestQuality: number): { OddsTableRow }
	local pAvg = SIZE_PROBS
	local pBest = BEST_SIZES
	local pLucky = DiceConfig.ComputeSizeProbs(1, true)

	local rows: { OddsTableRow } = {}
	for _, sz in SizesConfig.List do
		local multStr = if sz.IncomeMult == math.floor(sz.IncomeMult)
			then `x{math.floor(sz.IncomeMult)}`
			else string.format("x%.1f", sz.IncomeMult)
		table.insert(rows, {
			Id = sz.Id,
			Label = sz.DisplayName,
			MultLabel = multStr,
			Color = sz.Color,
			IconKey = nil,
			AvgPct = pAvg[sz.Id] or 0,
			BestPct = pBest[sz.Id] or 0,
			LuckyPct = pLucky[sz.Id] or 0,
		})
	end
	return rows
end

return DiceConfig
