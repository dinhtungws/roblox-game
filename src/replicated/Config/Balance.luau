--!strict

-- Balance.luau — Single Source of Truth for ALL progression formulas & tuning knobs.
-- Campaign ends at full Eclipse Court range and all permanent shop upgrades.
local Balance = {}

-- =============================================================================
-- 1. TRAINING & X2 BOOST CONFIG
-- =============================================================================
Balance.Training = {
	SLASH_INTERVAL = 1.0, -- 1 slash per second (server-enforced hit rate)
	BOOST_DURATION = 2.0, -- x2 slash speed duration on click (seconds)
	BOOST_WINDOW = 3,
	BOOST_REAPPEAR = 5.0, -- Time after click before x2 icon reappears (seconds)
	TapBoostMultiplier = 2.0,
	StartingRange = 25,
	StartingCash = 100,
	CAMERA_SHAKE_TRAINING = false,
}

-- =============================================================================
-- 2. MONSTER PLOT SLOTS CONFIG
-- =============================================================================
Balance.PlotSlots = {
	STARTING_SLOTS = 6,
	SLOTS_PER_UPGRADE = 2,
	MAX_SLOTS = 18,
	Costs = {
		1500,
		1500000,
		600000000,
		150000000000,
		200000000000000000,
		45000000000000000000,
	},
}

-- =============================================================================
-- 3. BIOME PROGRESSION FORMULAS (Linked Range, Strictly Monotonic Value)
-- =============================================================================
Balance.Biomes = {
	Count = 10,
	-- Each endpoint also opens the next biome (40h F2P campaign across 15 dummies).
	Endpoints = {
		1200,
		75000,
		900000,
		7500000,
		42000000,
		165000000,
		500000000,
		1350000000,
		3600000000,
		8400000000,
	},
	-- World income before rarity, size and mutation. See docs/design/campaign40.py.
	BaseValues = {
		6,
		300,
		18000,
		1000000,
		80000000,
		1100000000,
		18000000000,
		125000000000,
		2000000000000,
		13500000000000,
	},
}

-- =============================================================================
-- 4. TRAINING DUMMY FORMULAS (15 Exponential Tiers, Steep Cost)
-- =============================================================================
Balance.Dummies = {
	Count = 15,
	Ranges = {
		6,
		14,
		30,
		65,
		135,
		280,
		580,
		1200,
		2500,
		5200,
		10500,
		21000,
		42000,
		82000,
		150000,
	},
	Costs = {
		0,
		300,
		30000,
		900000,
		40000000,
		750000000,
		20000000000,
		350000000000,
		15000000000000,
		800000000000000,
		35000000000000000,
		700000000000000000,
		18000000000000000000,
		180000000000000000000,
		1200000000000000000000,
	},
}

-- =============================================================================
-- 5. WEAPON FORMULAS (Lucky and purchase requirements)
-- =============================================================================
-- Names and save IDs stay together when adding a tier between existing upgrades.
-- Save IDs stay stable across price adjustments.
local shop = {
	{ Id = "wooden_katana", Name = "Dawn Katana", Cost = 0, Range = 0, Lucky = 1, DiceRank = 1 },
	{ Id = "iron_kunai_blade", Name = "Moonfang Dagger", Cost = 500, Range = 0, Lucky = 1, DiceRank = 2 },
	{ Id = "gale_wind_katana", Name = "Gale Rapier", Cost = 24000, Range = 0, Lucky = 1, DiceRank = 3 },
	{ Id = "dusk_mace", Name = "Dusk Claymore", Cost = 2500000, Range = 0, Lucky = 1, DiceRank = 4 },
	{ Id = "sunstone_cleaver", Name = "Sunfire Axe", Cost = 60000000, Range = 0, Lucky = 1, DiceRank = 5 },
	{ Id = "coral_fan", Name = "Tidal Cutlass", Cost = 1200000000, Range = 0, Lucky = 1, DiceRank = 6 },
	{ Id = "frostbite_greatsword", Name = "Frostfang", Cost = 25000000000, Range = 0, Lucky = 1, DiceRank = 7 },
	{ Id = "twin_fang_blades", Name = "Rime Fangs", Cost = 450000000000, Range = 0, Lucky = 1, DiceRank = 8 },
	{
		Id = "stormbreaker_odachi",
		Name = "Storm Maul",
		Cost = 25000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 9,
	},
	{
		Id = "void_rift_katana",
		Name = "Rift Reaver",
		Cost = 2500000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 10,
	},
	{
		Id = "dragon_halberd",
		Name = "Dragon Cleaver",
		Cost = 90000000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 11,
	},
	{
		Id = "crimson_demon_blade",
		Name = "Phoenix Flamberge",
		Cost = 1800000000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 12,
	},
	{
		Id = "astral_chakram",
		Name = "Astral Chakram",
		Cost = 75000000000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 14,
	},
	{
		Id = "celestial_rail_blade",
		Name = "Emerald Seraph",
		Cost = 650000000000000000000,
		Range = 0,
		Lucky = 1,
		DiceRank = 15,
	},
}
Balance.Weapons = {
	Shop = shop,
	Count = #shop,
	Blizzard = {
		Id = "glacial_sovereign",
		Name = "Glacial Sovereign",
		Cost = 0,
		Range = 0,
		Lucky = 1,
		DiceRank = 13,
	},
}

-- =============================================================================
-- 6. BOOST / PASS CAPS (Boosts speed up play but NEVER remove progression)
-- =============================================================================
Balance.Caps = {
	MaxExternalRangeMult = 3.0, -- Cap on combined passes + pills + tap boost
	MaxExternalCashMult = 3.0, -- Cap on combined passes + pills
	MaxIndexBonus = 0.30,
}
-- Alternating Cash (odd biomes) and Train Range (even biomes) per completed biome, +2%..+10% = +30% each.
Balance.TrailBonuses = { 0.02, 0, 0.04, 0, 0.06, 0, 0.08, 0, 0.10, 0 }
Balance.IndexTrainBonuses = { 0, 0.02, 0, 0.04, 0, 0.06, 0, 0.08, 0, 0.10 }
Balance.IndexLabels = {
	"+2% Cash",
	"+2% Train Range",
	"+4% Cash",
	"+4% Train Range",
	"+6% Cash",
	"+6% Train Range",
	"+8% Cash",
	"+8% Train Range",
	"+10% Cash",
	"+10% Train Range",
}
-- Range estimate for the progression simulator, assuming sequential completion (6 species per biome).
function Balance.GetIndexBonus(count: number): number
	local biomesDone = math.clamp(math.floor(count / 6), 0, Balance.Biomes.Count)
	local total = 0
	for i = 1, biomesDone do
		total += Balance.IndexTrainBonuses[i] or 0
	end
	return math.min(Balance.Caps.MaxIndexBonus, total)
end

-- =============================================================================
-- 7. OFFLINE EARNINGS CONFIG (Balanced cap & efficiency)
-- =============================================================================
Balance.Offline = {
	MinSeconds = 60, -- Ignore short disconnects (< 1 min)
	MaxHours = 4, -- Safe max cap (4 hours = 14,400s)
	Efficiency = 0.35, -- 35% of live Plot $/s while offline
}

-- =============================================================================
-- 8. NAVIGATION / TELEPORT CONFIG
-- =============================================================================
Balance.Navigation = {
	HOME_COOLDOWN = 5.0, -- Server-enforced cooldown (seconds) for Home button
}

-- =============================================================================
function Balance.GetBiomeUnlockRange(order: number): number
	return if order <= 1 then 0 else Balance.Biomes.Endpoints[order - 1]
end

function Balance.GetBiomeFullRange(order: number): number
	return Balance.Biomes.Endpoints[order]
end

function Balance.GetBiomeBaseValue(biomeOrder: number): number
	return Balance.Biomes.BaseValues[biomeOrder]
end

function Balance.GetDummyRangePerHit(tier: number): number
	local t = math.clamp(math.floor(tier), 1, Balance.Dummies.Count)
	return Balance.Dummies.Ranges[t]
end

function Balance.GetDummyCost(tier: number): number
	local t = math.clamp(math.floor(tier), 1, Balance.Dummies.Count)
	if t <= 1 then
		return 0
	end
	return Balance.Dummies.Costs[t]
end

function Balance.GetWeaponCost(order: number): number
	local s = math.max(1, math.floor(order))
	if s <= 1 then
		return 0
	end
	return shop[s].Cost
end

function Balance.GetWeaponRequiredRange(order: number): number
	return shop[order].Range
end

-- Precomputed Plot Slot Upgrade Cost Table (level 1 = 6->8, ..., level 6 = 16->18)
local SlotUpgradeCostsByLevel: { number } = {}
local SlotUpgradeCostsByCurrentSlots: { [number]: number } = {}
local maxLevels =
	math.ceil((Balance.PlotSlots.MAX_SLOTS - Balance.PlotSlots.STARTING_SLOTS) / Balance.PlotSlots.SLOTS_PER_UPGRADE)
for lvl = 1, maxLevels do
	local cost = Balance.PlotSlots.Costs[lvl]
	SlotUpgradeCostsByLevel[lvl] = cost
	local curSlots = Balance.PlotSlots.STARTING_SLOTS + (lvl - 1) * Balance.PlotSlots.SLOTS_PER_UPGRADE
	SlotUpgradeCostsByCurrentSlots[curSlots] = cost
end

Balance.SlotUpgradeCostsByLevel = SlotUpgradeCostsByLevel
Balance.SlotUpgradeCosts = SlotUpgradeCostsByCurrentSlots

-- Works cleanly even for migrated odd slot counts (e.g., 13 -> 15)
function Balance.GetSlotUpgradeCost(currentSlots: number): number?
	if currentSlots >= Balance.PlotSlots.MAX_SLOTS then
		return nil
	end
	local direct = SlotUpgradeCostsByCurrentSlots[currentSlots]
	if direct then
		return direct
	end
	local lvl = math.clamp(
		math.floor((currentSlots - Balance.PlotSlots.STARTING_SLOTS) / Balance.PlotSlots.SLOTS_PER_UPGRADE) + 1,
		1,
		#SlotUpgradeCostsByLevel
	)
	return SlotUpgradeCostsByLevel[lvl]
end

-- =============================================================================
-- TYPICAL PLAYER PROGRESSION SIMULATOR (call on server boot or Studio cmd bar)
-- =============================================================================
local function fmtTime(sec: number?): string
	if not sec then
		return ">120h"
	end
	if sec < 60 then
		return string.format("%.0fs", sec)
	elseif sec < 3600 then
		return string.format("%.1fm", sec / 60)
	end
	return string.format("%.2fh", sec / 3600)
end

local function fmtNum(n: number): string
	if n >= 1e21 then
		return string.format("%.2fSx", n / 1e21)
	elseif n >= 1e18 then
		return string.format("%.2fQi", n / 1e18)
	elseif n >= 1e15 then
		return string.format("%.2fQa", n / 1e15)
	elseif n >= 1e12 then
		return string.format("%.2fT", n / 1e12)
	elseif n >= 1e9 then
		return string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return string.format("%.0f", n)
end

-- Median per-slot income in units of biome base for representative Plot fills.
-- Quick deterministic preview only. Use docs/design/campaign40.py for percentiles.
local PLOT_FACTORS = { 22.125, 26.8125, 56.20, 90.21, 185.27, 481.43, 650.63, 1220.31, 1607.42, 3104.17 }

function Balance.SimulateTypicalPlayer(externalBoostMult: number?): string
	local boostMult = math.clamp(externalBoostMult or 1.0, 1.0, Balance.Caps.MaxExternalRangeMult)
	local biomeNames = {
		"Starter Meadow",
		"Desert Canyon",
		"Snow Peak",
		"Robot City",
		"Alien Planet",
		"Pearlwake Reef",
		"Emberbell Foundry",
		"Mooncap Hollow",
		"Kitewind Heights",
		"Eclipse Court",
	}

	local t = 0
	local rangeVal = Balance.Training.StartingRange
	local cash = Balance.Training.StartingCash
	local dummyTier = 1
	local weaponIdx = 1
	local slots = Balance.PlotSlots.STARTING_SLOTS
	local highestBiome = 1
	local plotMonsters: { number } = { Balance.GetBiomeBaseValue(1) }

	local biomeTimes: { [number]: number } = { [1] = 0 }
	local weaponTimes: { [number]: number } = { [1] = 0 }
	local slotTimes: { [number]: number } = {}

	local huntTimer = 0
	local needBiomeHunt = slots
	local tapAvg = 1.0 + 0.65 * (Balance.Training.BOOST_DURATION / Balance.Training.BOOST_REAPPEAR)

	-- Fraction of non-hunting time spent training. Other time includes
	-- navigation, shopping, quests and additional hunts.
	local trainingShare = 0.725
	local finish: number? = nil
	local dummyTimes: { [number]: number } = { [1] = 0 }
	while t < 3600 * 120 do
		t += 1

		local plotInc = 0
		for _, inc in plotMonsters do
			plotInc += inc
		end
		cash += plotInc * math.min(Balance.Caps.MaxExternalCashMult, boostMult)

		if dummyTier < Balance.Dummies.Count then
			local nxt = dummyTier + 1
			if cash >= Balance.GetDummyCost(nxt) then
				cash -= Balance.GetDummyCost(nxt)
				dummyTier = nxt
				dummyTimes[nxt] = t
			end
		end

		if slots < Balance.PlotSlots.MAX_SLOTS then
			local cost = Balance.GetSlotUpgradeCost(slots)
			if cost and cash >= cost then
				cash -= cost
				slots = math.min(Balance.PlotSlots.MAX_SLOTS, slots + Balance.PlotSlots.SLOTS_PER_UPGRADE)
				slotTimes[slots] = t
				needBiomeHunt += Balance.PlotSlots.SLOTS_PER_UPGRADE
			end
		end

		if weaponIdx < Balance.Weapons.Count then
			local nxt = weaponIdx + 1
			if rangeVal >= Balance.GetWeaponRequiredRange(nxt) and cash >= Balance.GetWeaponCost(nxt) then
				cash -= Balance.GetWeaponCost(nxt)
				weaponIdx = nxt
				weaponTimes[weaponIdx] = t
			end
		end

		if needBiomeHunt > 0 then
			huntTimer += 1
			if huntTimer >= 14 then
				huntTimer = 0
				local newInc = Balance.GetBiomeBaseValue(highestBiome) * PLOT_FACTORS[highestBiome]
				cash += newInc * 21 * math.min(Balance.Caps.MaxExternalCashMult, boostMult)
				if #plotMonsters < slots then
					table.insert(plotMonsters, newInc)
				else
					table.sort(plotMonsters)
					if newInc > plotMonsters[1] then
						plotMonsters[1] = newInc
					end
				end
				needBiomeHunt -= 1
			end
		else
			local extRange = math.min(Balance.Caps.MaxExternalRangeMult, tapAvg * boostMult)
			local gain = Balance.GetDummyRangePerHit(dummyTier) * extRange * trainingShare
			rangeVal += gain / Balance.Training.SLASH_INTERVAL
		end

		for b = 2, Balance.Biomes.Count do
			if not biomeTimes[b] and rangeVal >= Balance.GetBiomeUnlockRange(b) then
				biomeTimes[b] = t
				highestBiome = b
				needBiomeHunt = slots
			end
		end

		if
			rangeVal >= Balance.GetBiomeFullRange(Balance.Biomes.Count)
			and weaponIdx == Balance.Weapons.Count
			and dummyTier == Balance.Dummies.Count
			and slots == Balance.PlotSlots.MAX_SLOTS
		then
			finish = t
			break
		end
	end

	local lines: { string } = {}
	table.insert(lines, string.format("================ BALANCE SIMULATION (boost=%.1fx) ================", boostMult))
	table.insert(lines, "--- BIOMES ---")
	for b = 1, Balance.Biomes.Count do
		table.insert(
			lines,
			string.format(
				"%-16s | Unlock=%-7s | Full=%-7s | Base=$%-8s | Time=%s",
				biomeNames[b],
				fmtNum(Balance.GetBiomeUnlockRange(b)),
				fmtNum(Balance.GetBiomeFullRange(b)),
				fmtNum(Balance.GetBiomeBaseValue(b)),
				fmtTime(biomeTimes[b])
			)
		)
	end
	table.insert(lines, "--- WEAPONS ---")
	for s = 1, Balance.Weapons.Count do
		table.insert(
			lines,
			string.format(
				"%-17s | Req=%-7s | Cost=$%-8s | Lucky=%.2fx | Time=%s",
				shop[s].Name,
				fmtNum(Balance.GetWeaponRequiredRange(s)),
				fmtNum(Balance.GetWeaponCost(s)),
				shop[s].Lucky,
				fmtTime(weaponTimes[s])
			)
		)
	end
	table.insert(lines, "--- MONSTER SLOT UPGRADES ---")
	for lvl = 1, #SlotUpgradeCostsByLevel do
		local target = Balance.PlotSlots.STARTING_SLOTS + lvl * Balance.PlotSlots.SLOTS_PER_UPGRADE
		table.insert(
			lines,
			string.format(
				"%2d -> %2d Slots    | Cost=$%-8s | Time=%s",
				target - Balance.PlotSlots.SLOTS_PER_UPGRADE,
				target,
				fmtNum(SlotUpgradeCostsByLevel[lvl]),
				fmtTime(slotTimes[target])
			)
		)
	end
	for tier = 2, Balance.Dummies.Count do
		table.insert(lines, `Dummy {tier}: {fmtTime(dummyTimes[tier])}`)
	end
	table.insert(lines, `Campaign complete: {fmtTime(finish)}`)
	return table.concat(lines, "\n")
end

return Balance
