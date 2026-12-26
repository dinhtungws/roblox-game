-- Run in Studio Edit mode against the Rojo build. No player data or purchases required.
local config = game:GetService("ReplicatedStorage").Config
local dice = require(config.Dice)
local monsters = require(config.Monsters)
local rarities = require(config.Rarities)
local function sum(t)
	local total = 0
	for _, p in t do
		assert(p >= 0 and p <= 1, "Invalid probability")
		total += p
	end
	assert(math.abs(total - 1) < 1e-10, "Probabilities must sum to 1")
end
local function check(lineup, mult)
	local mean, best = dice.QualityStats(lineup, mult)
	local rolls = {}
	local actual, peak, joint = 0, 0, 0
	local function visit(index, weight)
		if index > #lineup then
			local q = dice.RollQuality(lineup, rolls, mult)
			actual += weight * q
			peak = math.max(q, peak)
			local s = dice.ComputeSizeProbs(q, false)
			local m = dice.ComputeMutationProbs(q, false, false)
			sum(s)
			sum(m)
			joint += weight * (s.Massive + s.Colossal + s.Titanic) * (m.Luminous + m.Rainbow + m.Ruby)
			return
		end
		local cfg = dice.Get(lineup[index])
		local total = 0
		for _, w in cfg.FaceWeights do
			total += w
		end
		for i, m in cfg.FaceMults do
			rolls[index] = m
			visit(index + 1, weight * cfg.FaceWeights[i] / total)
		end
	end
	visit(1, 1)
	assert(
		math.abs(actual - mean) < 1e-9 and math.abs(best - peak) < 1e-9,
		"Expected and enumerated probabilities differ"
	)
	local s = dice.ComputeSizeProbs(mean, false)
	local m = dice.ComputeMutationProbs(mean, false, false)
	return {
		upgrade = dice.UpgradeChance(best, mean, best, false),
		size = s.Massive + s.Colossal + s.Titanic,
		mutation = m.Luminous + m.Rainbow + m.Ruby,
		titanic = s.Titanic,
		ruby = m.Ruby,
		both = joint,
	}
end
local results = {}
for _, mult in { 1, 1.25, 650000 } do
	local last = nil
	for _, tier in { "Base", "Rainbow", "Void", "Glitch" } do
		local row = dice.GetPlayerDiceLineup({ BonusDice = if tier == "Base" then {} else { [tier] = 1 } })
		local odds = check(row, mult)
		if last then
			for k, v in odds do
				assert(v > last[k], tier .. k)
			end
		end
		if mult == 1.25 then
			results[tier] = odds
		end
		last = odds
	end
end
local full = dice.GetPlayerDiceLineup({ BonusDice = { Glitch = 9, Void = 1 } })
assert(#full == 8 and not dice.CanImprove(full, "Glitch"), "Active dice cap")
results.Full = check(full, 1.25)
local rng = Random.new(100)
local function order(sp)
	return rarities.Get(sp.Rarity).Order
end
for _, source in monsters.List do
	local expected = math.huge
	for _, candidate in monsters.GetForBiome(source.BiomeId) do
		if order(candidate) > order(source) then
			expected = math.min(expected, order(candidate))
		end
	end
	assert(monsters.RollUpgrade(source, 0, rng) == source, "Zero chance upgraded species")
	local upgraded = monsters.RollUpgrade(source, 1, rng)
	assert(upgraded.BiomeId == source.BiomeId, "Wrong biome")
	if expected == math.huge then
		assert(upgraded == source, "Max tier changed")
	else
		assert(order(upgraded) == expected, "Skipped rarity")
	end
end
assert(dice.ComputeSizeProbs(0, true).Titanic == 0.4, "Lucky size odds")
assert(dice.ComputeMutationProbs(1, false, true).Ruby == 0.4, "Lucky mutation odds")
for rank, expectedCount in { 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8 } do
	assert(#dice.GetWeaponRow(rank) == expectedCount, "Unexpected presentation row length")
end
for _, mult in { 1, 1.25, 650000 } do
	for glitch = 0, 6 do
		for void = 0, 6 - glitch do
			for rainbow = 0, 6 - glitch - void do
				local inventory = { Glitch = glitch, Void = void, Rainbow = rainbow }
				local active = dice.GetPlayerDiceLineup({ BonusDice = inventory })
				local prev = dice.QualityStats(active, mult)
				for _, tier in { "Rainbow", "Void", "Glitch" } do
					local nextInventory = table.clone(inventory)
					nextInventory[tier] += 1
					local nextRow = dice.GetPlayerDiceLineup({ BonusDice = nextInventory })
					local q = dice.QualityStats(nextRow, mult)
					if dice.CanImprove(active, tier) then
						assert(q > prev, "More expensive eligible die did not improve odds")
						prev = q
					else
						assert(q == prev, "Disabled purchase changed odds")
					end
				end
			end
		end
	end
end
return results
