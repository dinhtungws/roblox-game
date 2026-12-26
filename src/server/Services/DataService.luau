--!strict

-- Server-Authoritative DataStore manager with:
--   - Atomic Session Locking via UpdateAsync (prevents item/currency duping across servers)
--   - RTBF-compliant User_{UserId} keys + { player.UserId } key metadata
--   - Deep schema migration against DefaultProfile
--   - 120s autosave, PlayerRemoving save + lock release, and BindToClose parallel flush
--   - Maid cleanup per player (zero memory leaks)

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = ReplicatedStorage:WaitForChild("Config")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Types = require(Shared:WaitForChild("Types"))
local Signal = require(Shared:WaitForChild("Signal"))
local Maid = require(Shared:WaitForChild("Maid"))

local BalanceConfig = require(Config:WaitForChild("Balance"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))

local MonstersConfig = require(Config:WaitForChild("Monsters"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local EventsConfig = require(Config:WaitForChild("Events"))
local Rewards = require(Config:WaitForChild("Rewards"))
local QuestsConfig = require(Config:WaitForChild("Quests"))

export type PlayerData = Types.PlayerData
export type OwnedMonster = Types.OwnedMonster
export type PlayerMultipliers = Types.PlayerMultipliers

type SessionLock = {
	JobId: string,
	AcquiredAt: number,
	HeartbeatAt: number,
}

type StoredEnvelope = {
	StudioWriter: string?,
	SessionLock: SessionLock?,
	Data: PlayerData,
}

local STUDIO = RunService:IsStudio()
local LEGACY_STORE = if STUDIO then "QA_A04_FrostbladeWilds_PlayerData_v1" else "FrostbladeWilds_PlayerData_v1"
local STORE_NAME = (if STUDIO then "QA_A04_" else "") .. "FrostbladeWilds_PlayerData_v2"
local transientProfiles: { [PlayerData]: boolean } = setmetatable({}, { __mode = "k" })
local SCHEMA_VERSION = 2
local AUTO_SAVE_INTERVAL = 120
local LOCK_STALE_SECONDS = 1800 -- 30 minutes stale lock expiry
local MAX_RETRIES = 4
local SESSION_JOB_ID = if game.JobId ~= "" then game.JobId else `Studio_{HttpService:GenerateGUID(false)}`

local DataService = {
	Name = "DataService",
	ProfileLoaded = Signal.new() :: Signal.Signal<Player, PlayerData>,
	ProfileChanged = Signal.new() :: Signal.Signal<Player, PlayerData>,
	ProfileReleasing = Signal.new() :: Signal.Signal<Player, PlayerData>,
}

type PendingOfflineReward = {
	CashEarned: number,
	SecondsOffline: number,
	WasClamped: boolean,
	MaxHours: number,
	RatePerSec: number,
}

local dataStore: DataStore? = nil
local profiles: { [number]: PlayerData } = {}
local dirty: { [number]: boolean } = {}
local playerMaids: { [number]: Maid.Maid } = {}
local pendingOfflineRewards: { [number]: PendingOfflineReward } = {}
local remotes: RemotesRegistry.RemoteRegistry? = nil
local serviceMaid = Maid.new()
local running = true

local function createDefaultProfile(): PlayerData
	local now = os.time()
	return {
		SchemaVersion = SCHEMA_VERSION,
		Rewards = Rewards.new(now),
		TutorialDone = false,
		Currencies = {
			Cash = BalanceConfig.Training.StartingCash,
			Gems = 150,
			BlizzardGems = 50,
		},
		BlizzardDiceUpgrades = 0,
		OwnedBlizzardItems = {},
		Range = BalanceConfig.Training.StartingRange,
		PlotSlots = BalanceConfig.PlotSlots.STARTING_SLOTS,
		LuckyHunts = {
			Charges = 0,
			LastRechargeAt = now,
		},
		DummyTier = 1,
		Eggs = {},
		OwnedWeapons = {
			[WeaponsConfig.DefaultWeaponId] = true,
		},
		EquippedWeaponId = WeaponsConfig.DefaultWeaponId,
		HotbarSlots = {
			WeaponsConfig.DefaultWeaponId,
		},
		BonusDice = {},
		Monsters = {},
		Index = {
			Unlocked = {},
			ClaimedTrails = {},
			EquippedTrail = nil,
		},
		Boosts = {
			RangeX2Until = 0,
			CashX2Until = 0,
			TapBoostUntil = 0,
		},
		Settings = {
			MusicVolume = 0.45,
			SfxVolume = 0.85,
			Brightness = 1.0,
			ViewMyMonsters = true,
			ViewOthersMonsters = true,
			AllNormalSize = false,
			FastMode = false,
			HidePlayerAuras = false,
		},
		RedeemedCodes = {},
		Gamepasses = {},
		ProcessedReceipts = {},
		EventPass = {
			SeasonId = QuestsConfig.SeasonId,
			XP = 0,
			Level = 0,
			IsPremium = false,
			ClaimedFree = {},
			ClaimedPremium = {},
			ShopBought = {},
		},
		Quests = {
			HourlyResetAt = now + QuestsConfig.HourlyResetSeconds,
			DailyResetAt = now + QuestsConfig.DailyResetSeconds,
			Progress = {},
		},
		Stats = {
			TotalHunts = 0,
			TotalTrainedHits = 0,
			TotalCashEarned = 0,
		},
		LastLogoutTime = now,
	}
end

local function deepCopy<T>(value: T): T
	if typeof(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for k, v in pairs(value :: { [any]: any }) do
		copy[k] = deepCopy(v)
	end
	return (copy :: any) :: T
end

local function reconcile(target: { [any]: any }, template: { [any]: any })
	for k, v in pairs(template) do
		if target[k] == nil then
			target[k] = deepCopy(v)
		elseif typeof(v) == "table" and typeof(target[k]) == "table" then
			-- Only recurse into dictionary templates (skip empty/array templates)
			if next(v) ~= nil and v[1] == nil then
				reconcile(target[k], v)
			end
		end
	end
end

local function migrateProfile(raw: any): PlayerData
	local defaults = createDefaultProfile()
	if typeof(raw) ~= "table" then
		return defaults
	end
	local migrated = deepCopy(raw) :: { [any]: any }
	-- Consume the old pass wallet before reconciliation adds starter funds.
	local wallet = migrated.Currencies
	if typeof(wallet) == "table" and wallet.EventCurrency ~= nil then
		wallet.BlizzardGems = (wallet.BlizzardGems or 0) + wallet.EventCurrency
		wallet.EventCurrency = nil
	end
	-- Existing saves predate onboarding. Only new profiles opt in.
	if migrated.TutorialDone == nil then
		migrated.TutorialDone = true
	end
	-- Transfer v1 ownership before defaults can mask the equipped ID.
	-- The original keys inside each inventory are stable across redesigns.
	if typeof(migrated.OwnedWeapons) ~= "table" then
		migrated.OwnedWeapons = {}
	end
	if typeof(migrated.OwnedSwords) == "table" then
		for id, owned in migrated.OwnedSwords do
			if owned == true then
				migrated.OwnedWeapons[id] = true
			end
		end
	end
	migrated.EquippedWeaponId = migrated.EquippedWeaponId or migrated.EquippedSwordId
	migrated.OwnedSwords = nil
	migrated.EquippedSwordId = nil
	-- Upgrade legacy saves before defaults fill missing fields. Species IDs remain stable.
	if migrated.Monsters == nil and typeof(migrated.Animals) == "table" then
		migrated.Monsters = migrated.Animals
	end
	migrated.Animals = nil
	local preferences = migrated.Settings
	if typeof(preferences) == "table" then
		preferences.FastMode = preferences.FastMode == true
		preferences.HidePlayerAuras = preferences.HidePlayerAuras == true
		for _, prefix in { "ViewMy", "ViewOthers" } do
			if preferences[prefix .. "Monsters"] == nil then
				preferences[prefix .. "Monsters"] = preferences[prefix .. "Animals"]
			end
			preferences[prefix .. "Animals"] = nil
		end
	end
	reconcile(migrated, defaults :: any)
	migrated.SchemaVersion = SCHEMA_VERSION

	local p = migrated :: PlayerData
	p.BlizzardDiceUpgrades = math.clamp(math.floor(p.BlizzardDiceUpgrades or 0), 0, 15)
	p.OwnedWeapons[WeaponsConfig.DefaultWeaponId] = true
	if not p.OwnedWeapons[p.EquippedWeaponId] or not WeaponsConfig.Get(p.EquippedWeaponId) then
		p.EquippedWeaponId = WeaponsConfig.DefaultWeaponId
	end
	p.HotbarSlots = { p.EquippedWeaponId }
	if p.EventPass.SeasonId ~= QuestsConfig.SeasonId then
		p.EventPass = defaults.EventPass
	end

	-- Sparse numeric keys are unsafe across replication and DataStore serialization.
	for _, claims in { p.EventPass.ClaimedFree, p.EventPass.ClaimedPremium } do
		local normalized: { [string]: boolean } = {}
		for level, claimed in claims do
			if claimed then
				normalized[tostring(level)] = true
			end
		end
		table.clear(claims)
		for key in normalized do
			claims[key] = true
		end
	end

	-- Preserve all existing on-plot monsters while migrating PlotSlots cleanly (starts at 6, max 18)
	-- Migration: saved monsters without a valid size tier become "Normal"; normalize mutations & index BestSize too.
	local onPlotCount = 0
	for _, a in p.Monsters do
		a.SizeId = SizesConfig.Normalize(a.SizeId)
		a.MutationId = SizesConfig.NormalizeMutation(a.MutationId)
		if a.OnPlot then
			onPlotCount += 1
		end
	end
	for _, entry in pairs(p.Index.Unlocked) do
		if typeof(entry) == "table" then
			entry.BestSize = SizesConfig.Normalize(entry.BestSize)
		end
	end
	local startSlots = BalanceConfig.PlotSlots.STARTING_SLOTS
	local maxSlots = BalanceConfig.PlotSlots.MAX_SLOTS
	local savedSlots = if typeof(p.PlotSlots) == "number" then math.floor(p.PlotSlots) else startSlots
	p.PlotSlots = math.clamp(math.max(savedSlots, onPlotCount), startSlots, maxSlots)
	if not p.BonusDice then
		p.BonusDice = {}
	end
	if not p.RedeemedCodes then
		p.RedeemedCodes = {}
	end
	if not p.Settings then
		p.Settings = deepCopy(defaults.Settings)
	end
	return p
end

local function keyForPlayer(player: Player): string
	return "User_" .. tostring(player.UserId)
end

local function studioFallback(player: Player): PlayerData
	local profile = createDefaultProfile()
	transientProfiles[profile] = true
	warn(`[A04] FALLBACK key={keyForPlayer(player)} store={STORE_NAME} writes=disabled`)
	return profile
end

-- Read v1 only on first entry. Never write back to the pre-reset store.
local function resetProgress(previous: PlayerData?): PlayerData
	local fresh = createDefaultProfile()
	if previous then
		fresh.Gamepasses = previous.Gamepasses or {}
		fresh.ProcessedReceipts = previous.ProcessedReceipts or {}
		if previous.EventPass and previous.EventPass.SeasonId == fresh.EventPass.SeasonId then
			fresh.EventPass.IsPremium = previous.EventPass.IsPremium == true
			fresh.EventPass.PlusUsed = previous.EventPass.PlusUsed
		end
	end
	return fresh
end

local function loadWithSessionLock(player: Player): (PlayerData?, string?, boolean)
	if not dataStore then
		if STUDIO then
			return studioFallback(player), nil, true
		end
		return nil, "Data store unavailable. Please rejoin.", false
	end

	local ds = dataStore :: DataStore
	local key = keyForPlayer(player)
	local now = os.time()

	for attempt = 1, MAX_RETRIES do
		local lockBlocked = false
		local loadedData: PlayerData? = nil
		local isNewProfile = false

		local ok, err = pcall(function()
			local initial: PlayerData? = nil
			if ds:GetAsync(key) == nil then
				local old = DataStoreService:GetDataStore(LEGACY_STORE):GetAsync(key)
				if old ~= nil then
					assert(typeof(old) == "table", "Invalid legacy data")
					local lock = old.SessionLock
					if lock and os.time() - (lock.HeartbeatAt or lock.AcquiredAt or 0) < LOCK_STALE_SECONDS then
						lockBlocked = true
						return nil
					end
					initial = resetProgress(old.Data or old)
				else
					initial = resetProgress(nil)
				end
			end
			return ds:UpdateAsync(key, function(oldValue: any): (any, { number }?)
				local envelope: StoredEnvelope? = nil
				if typeof(oldValue) == "table" and oldValue.Data ~= nil then
					envelope = oldValue :: StoredEnvelope
				elseif typeof(oldValue) == "table" then
					envelope = {
						SessionLock = nil,
						Data = migrateProfile(oldValue),
					}
				end

				if envelope and envelope.SessionLock then
					local lock = envelope.SessionLock
					local age = now - (lock.HeartbeatAt or lock.AcquiredAt or 0)
					if lock.JobId ~= SESSION_JOB_ID and age < LOCK_STALE_SECONDS then
						lockBlocked = true
						return nil -- Abort write; another active server holds the lock
					end
				end

				isNewProfile = (envelope == nil)
				if not envelope and not initial then
					return nil
				end
				local profile = if envelope
					then migrateProfile(envelope.Data)
					else assert(initial, "Missing initial profile")
				loadedData = profile

				local newEnvelope: StoredEnvelope = {
					StudioWriter = if STUDIO and envelope then envelope.StudioWriter else nil,
					SessionLock = {
						JobId = SESSION_JOB_ID,
						AcquiredAt = now,
						HeartbeatAt = now,
					},
					Data = profile,
				}
				return newEnvelope, { player.UserId }
			end)
		end)

		if ok and loadedData ~= nil and err ~= nil then
			if STUDIO then
				print(
					`[A04] LOAD key={key} store={STORE_NAME} job={SESSION_JOB_ID} writer={err.StudioWriter} range={loadedData.Range} new={isNewProfile}`
				)
			end
			return loadedData, nil, isNewProfile
		end

		if lockBlocked then
			warn(`[DataService] Session lock busy for {player.Name} (attempt {attempt}/{MAX_RETRIES})`)
		elseif not ok then
			warn(`[DataService] Load error for {player.Name} (attempt {attempt}/{MAX_RETRIES}): {err}`)
		end

		if attempt < MAX_RETRIES then
			task.wait(attempt * 1.5)
		end
	end

	if STUDIO then
		return studioFallback(player), nil, true
	end

	return nil, "Your save data is still being released by another server. Please rejoin in a moment.", false
end

local function saveProfile(player: Player, releaseLock: boolean): boolean
	local profile = profiles[player.UserId]
	if not profile or transientProfiles[profile] then
		return false
	end
	profile.LastLogoutTime = os.time()
	Rewards.checkpoint(profile.Rewards, profile.LastLogoutTime, false)

	if not dataStore then
		dirty[player.UserId] = false
		return true
	end

	local ds = dataStore :: DataStore
	local key = keyForPlayer(player)
	local snapshot = deepCopy(profile)
	local now = os.time()

	for attempt = 1, MAX_RETRIES do
		local ok, err = pcall(function()
			return ds:UpdateAsync(key, function(oldValue: any): (any, { number }?)
				if typeof(oldValue) == "table" and oldValue.SessionLock then
					local lock = oldValue.SessionLock :: SessionLock
					if lock.JobId ~= SESSION_JOB_ID and (now - (lock.HeartbeatAt or 0)) < LOCK_STALE_SECONDS then
						-- Do not overwrite another server's active lock
						return nil
					end
				end

				local newEnvelope: StoredEnvelope = {
					StudioWriter = if STUDIO then SESSION_JOB_ID else nil,
					SessionLock = if releaseLock
						then nil
						else {
							JobId = SESSION_JOB_ID,
							AcquiredAt = now,
							HeartbeatAt = now,
						},
					Data = snapshot,
				}
				return newEnvelope, { player.UserId }
			end)
		end)

		if ok and err ~= nil then
			if STUDIO then
				print(
					`[A04] SAVE key={key} store={STORE_NAME} job={SESSION_JOB_ID} range={snapshot.Range} release={releaseLock}`
				)
			end
			dirty[player.UserId] = false
			return true
		end
		warn(`[DataService] Save error for {player.Name} (attempt {attempt}/{MAX_RETRIES}): {err}`)
		if attempt < MAX_RETRIES then
			task.wait(attempt)
		end
	end

	return false
end

function DataService:ComputeMultipliers(profile: PlayerData, _player: Player?): PlayerMultipliers
	local now = os.time()
	local indexCash, indexRange = MonstersConfig.IndexBonuses(profile.Index.Unlocked)
	local passes = profile.Gamepasses or {}
	local extCashMult = 1.0
	if passes["2x_money"] or passes["pass_2x_money"] then
		extCashMult *= 2.0
	end
	if passes["vip"] or passes["pass_vip"] then
		extCashMult *= 1.20
	end
	if profile.Boosts.CashX2Until > now then
		extCashMult *= 2.0
	end
	extCashMult = math.min(extCashMult, BalanceConfig.Caps.MaxExternalCashMult)
	local cashMult = (1 + indexCash) * extCashMult

	-- Range multiplier: capped Index bonus + capped external boosts/passes/tap-x2
	local weapon = WeaponsConfig.GetOrDefault(profile.EquippedWeaponId)
	local baseRangeMult = 1 + indexRange

	local extRangeMult = 1.0
	if passes["2x_range"] or passes["pass_2x_range"] then
		extRangeMult *= 2.0
	end
	if passes["vip"] or passes["pass_vip"] then
		extRangeMult *= 1.20
	end
	if profile.Boosts.RangeX2Until > now then
		extRangeMult *= 2.0
	end
	extRangeMult = math.min(extRangeMult, BalanceConfig.Caps.MaxExternalRangeMult)
	local rangeMult = baseRangeMult * extRangeMult

	-- Luck multiplier from weapon Lucky + Gamepasses
	local luckMult = weapon.Lucky
	if passes["lucky_x5"] then
		luckMult += 1.0
	end
	if passes["vip"] or passes["pass_vip"] then
		luckMult *= 1.15
	end

	-- Live Plot Income/sec
	local basePlotIncome = 0
	for _, monster in profile.Monsters do
		if monster.OnPlot then
			basePlotIncome += monster.IncomePerSec
		end
	end
	local plotIncomePerSec = math.floor(basePlotIncome * cashMult + 0.5)

	return {
		Cash = math.floor(cashMult * 100 + 0.5) / 100,
		Range = math.floor(rangeMult * 100 + 0.5) / 100,
		Luck = math.floor(luckMult * 100 + 0.5) / 100,
		PlotIncomePerSec = plotIncomePerSec,
	}
end

function DataService:IsStudioFallback(profile: PlayerData): boolean
	return transientProfiles[profile] == true
end

function DataService:GetProfile(player: Player): PlayerData?
	return profiles[player.UserId]
end

function DataService:GetPlayerMaid(player: Player): Maid.Maid?
	return playerMaids[player.UserId]
end

function DataService:MarkDirty(player: Player)
	dirty[player.UserId] = true
end

function DataService:BuildLeaderboardSnapshot(): {
	{
		UserId: number,
		Name: string,
		DisplayName: string,
		Range: number,
		Earning: number,
	}
}
	local rows = {}
	for _, player in Players:GetPlayers() do
		local profile = profiles[player.UserId]
		if profile then
			local mults = self:ComputeMultipliers(profile, player)
			table.insert(rows, {
				UserId = player.UserId,
				Name = player.Name,
				DisplayName = player.DisplayName,
				Range = math.floor(profile.Range + 0.5),
				Earning = mults.PlotIncomePerSec,
			})
		else
			table.insert(rows, {
				UserId = player.UserId,
				Name = player.Name,
				DisplayName = player.DisplayName,
				Range = 0,
				Earning = 0,
			})
		end
	end
	table.sort(rows, function(a, b)
		if a.Earning ~= b.Earning then
			return a.Earning > b.Earning
		end
		if a.Range ~= b.Range then
			return a.Range > b.Range
		end
		return a.DisplayName < b.DisplayName
	end)
	return rows
end

function DataService:BroadcastLeaderboard()
	local reg = remotes
	if not reg then
		return
	end
	reg.Events.LeaderboardSync:FireAllClients(self:BuildLeaderboardSnapshot())
end

function DataService:SyncPlayer(player: Player, adminLuckyGranted: boolean?)
	local profile = profiles[player.UserId]
	local reg = remotes
	if not profile or not reg then
		return
	end
	local mults = self:ComputeMultipliers(profile, player)
	player:SetAttribute("LiveRange", math.floor(profile.Range + 0.5))
	player:SetAttribute("LiveIncomePerSec", mults.PlotIncomePerSec)
	reg.Events.PlayerDataSync:FireClient(player, {
		Data = profile,
		Multipliers = mults,
		-- One-shot UI cue. Never store this flag in the profile or replay on reconnect.
		AdminLuckyGranted = if adminLuckyGranted then true else nil,
	})
	self.ProfileChanged:Fire(player, profile)
end

function DataService:Toast(player: Player, text: string, color: Color3?)
	local reg = remotes
	if reg then
		reg.Events.ToastNotify:FireClient(player, {
			Text = text,
			Color = color,
		})
	end
end

function DataService:AddCash(player: Player, amount: number, skipSync: boolean?): number
	local profile = profiles[player.UserId]
	if not profile or amount == 0 then
		return 0
	end
	local delta = math.floor(amount + 0.5)
	profile.Currencies.Cash = math.max(0, profile.Currencies.Cash + delta)
	if delta > 0 then
		profile.Stats.TotalCashEarned += delta
	end
	dirty[player.UserId] = true
	if not skipSync then
		self:SyncPlayer(player)
	end
	return delta
end

function DataService:AddGems(player: Player, amount: number, skipSync: boolean?): number
	local profile = profiles[player.UserId]
	if not profile or amount == 0 then
		return 0
	end
	local delta = math.floor(amount + 0.5)
	profile.Currencies.Gems = math.max(0, profile.Currencies.Gems + delta)
	dirty[player.UserId] = true
	if not skipSync then
		self:SyncPlayer(player)
	end
	return delta
end

function DataService:AddBlizzardGems(player: Player, amount: number, skipSync: boolean?): number
	local profile = profiles[player.UserId]
	if not profile or amount == 0 then
		return 0
	end
	local delta = math.floor(amount + 0.5)
	profile.Currencies.BlizzardGems = math.max(0, (profile.Currencies.BlizzardGems or 0) + delta)
	dirty[player.UserId] = true
	if not skipSync then
		self:SyncPlayer(player)
	end
	return delta
end

function DataService:SpendBlizzardGems(player: Player, cost: number, skipSync: boolean?): boolean
	local profile = profiles[player.UserId]
	if not profile or cost < 0 then
		return false
	end
	local bal = profile.Currencies.BlizzardGems or 0
	if bal < cost then
		return false
	end
	profile.Currencies.BlizzardGems = bal - cost
	dirty[player.UserId] = true
	if not skipSync then
		self:SyncPlayer(player)
	end
	return true
end

function DataService:AddRange(player: Player, amount: number, skipSync: boolean?): number
	local profile = profiles[player.UserId]
	if not profile or amount <= 0 then
		return 0
	end
	local delta = math.max(1, math.floor(amount + 0.5))
	profile.Range += delta
	dirty[player.UserId] = true
	if not skipSync then
		self:SyncPlayer(player)
	end
	return delta
end

function DataService:GrantMonster(
	player: Player,
	speciesId: string,
	sizeId: Types.SizeTierId,
	mutationId: Types.MutationId,
	autoPlaceOnPlot: boolean?
): (OwnedMonster?, boolean)
	local profile = profiles[player.UserId]
	if not profile then
		return nil, false
	end
	local sp = MonstersConfig.Get(speciesId)
	if not sp then
		return nil, false
	end

	local income, sell = SizesConfig.ComputeStats(sp.BaseIncome, sp.SellValue, sizeId, mutationId)

	-- Find free plot slot (1..PlotSlots) if auto-placing
	local maxSlots = math.clamp(profile.PlotSlots or EventsConfig.StartingPlotSlots, 1, EventsConfig.MaxPlotSlots)
	local slotIndex: number? = nil
	local onPlot = false
	if autoPlaceOnPlot ~= false then
		local occupied: { [number]: boolean } = {}
		for _, a in profile.Monsters do
			if a.OnPlot and a.SlotIndex then
				occupied[a.SlotIndex] = true
			end
		end
		for i = 1, maxSlots do
			if not occupied[i] then
				slotIndex = i
				onPlot = true
				break
			end
		end
	end

	local owned: OwnedMonster = {
		UID = HttpService:GenerateGUID(false),
		SpeciesId = sp.Id,
		SizeId = sizeId,
		MutationId = mutationId,
		IncomePerSec = income,
		SellValue = sell,
		OnPlot = onPlot,
		SlotIndex = slotIndex,
		CaughtAt = os.time(),
	}
	table.insert(profile.Monsters, owned)

	-- Event-only collectibles have no biome page and must not increase
	-- permanent discovery bonuses or push the regular index past 100%.
	if sp.BiomeId == "blizzard_event" then
		dirty[player.UserId] = true
		self:SyncPlayer(player)
		return owned, false
	end

	-- Update Monster Index
	local isNewIndex = false
	local existingEntry = profile.Index.Unlocked[sp.Id]
	if not existingEntry then
		isNewIndex = true
		profile.Index.Unlocked[sp.Id] = {
			Count = 1,
			BestSize = sizeId,
		}
	else
		existingEntry.Count += 1
		local oldOrder = SizesConfig.Get(existingEntry.BestSize).Order
		local newOrder = SizesConfig.Get(sizeId).Order
		if newOrder > oldOrder then
			existingEntry.BestSize = sizeId
		end
	end

	dirty[player.UserId] = true
	self:SyncPlayer(player)
	return owned, isNewIndex
end

local function onPlayerAdded(player: Player)
	local pMaid = Maid.new()
	playerMaids[player.UserId] = pMaid

	local profile, kickReason, isNewProfile = loadWithSessionLock(player)
	if not profile then
		player:Kick(kickReason or "Failed to load player data. Please rejoin.")
		return
	end

	if not player:IsDescendantOf(Players) then
		profiles[player.UserId] = profile
		saveProfile(player, true)
		profiles[player.UserId] = nil
		pMaid:Destroy()
		playerMaids[player.UserId] = nil
		return
	end

	-- Compute balanced offline earnings (stored as pending until player clicks server-validated CLAIM!)
	-- Handles edge cases: first-time players, missing/future timestamps, short disconnects (< MinSeconds), and max cap clamping.
	local now = os.time()
	local maxOfflineSec = BalanceConfig.Offline.MaxHours * 3600
	local lastLogout = if typeof(profile.LastLogoutTime) == "number" then profile.LastLogoutTime else now
	local rawElapsed = if isNewProfile or lastLogout <= 0 or lastLogout > now then 0 else (now - lastLogout)
	local wasClamped = rawElapsed > maxOfflineSec
	local secondsOffline = math.clamp(rawElapsed, 0, maxOfflineSec)
	local pendingReward: PendingOfflineReward? = nil

	if not isNewProfile and secondsOffline >= BalanceConfig.Offline.MinSeconds then
		local mults = DataService:ComputeMultipliers(profile)
		if mults.PlotIncomePerSec > 0 then
			local effectiveRate = mults.PlotIncomePerSec * BalanceConfig.Offline.Efficiency
			local offlineEarned = math.floor(effectiveRate * secondsOffline)
			if offlineEarned > 0 then
				pendingReward = {
					CashEarned = offlineEarned,
					SecondsOffline = secondsOffline,
					WasClamped = wasClamped,
					MaxHours = BalanceConfig.Offline.MaxHours,
					RatePerSec = math.max(1, math.floor(effectiveRate + 0.5)),
				}
				pendingOfflineRewards[player.UserId] = pendingReward
			end
		end
	end

	-- Ensure every new player gets a starter Root Colossus on pedestal 1 so the plot is alive right away
	if #profile.Monsters == 0 and profile.Stats.TotalHunts == 0 then
		local starterSp = MonstersConfig.Get("chick")
		if starterSp then
			local inc, sell = SizesConfig.ComputeStats(starterSp.BaseIncome, starterSp.SellValue, "Normal", "Normal")
			table.insert(profile.Monsters, {
				UID = HttpService:GenerateGUID(false),
				SpeciesId = starterSp.Id,
				SizeId = "Normal",
				MutationId = "Normal",
				IncomePerSec = inc,
				SellValue = sell,
				OnPlot = true,
				SlotIndex = 1,
				CaughtAt = now,
			})
			profile.Index.Unlocked[starterSp.Id] = {
				Count = 1,
				BestSize = "Normal",
			}
		end
	end

	Rewards.checkpoint(profile.Rewards, os.time(), true)
	profiles[player.UserId] = profile
	dirty[player.UserId] = false
	DataService.ProfileLoaded:Fire(player, profile)
	DataService:SyncPlayer(player)
	DataService:BroadcastLeaderboard()

	if pendingReward and remotes then
		local reg = remotes
		local payload = pendingReward
		task.delay(1.8, function()
			if player:IsDescendantOf(Players) and pendingOfflineRewards[player.UserId] ~= nil then
				reg.Events.OfflineEarnings:FireClient(player, payload)
			end
		end)
	end
end

local function onPlayerRemoving(player: Player)
	pendingOfflineRewards[player.UserId] = nil
	local profile = profiles[player.UserId]
	if profile then
		DataService.ProfileReleasing:Fire(player, profile)
		saveProfile(player, true)
		profiles[player.UserId] = nil
		dirty[player.UserId] = nil
	end
	local pMaid = playerMaids[player.UserId]
	if pMaid then
		pMaid:Destroy()
		playerMaids[player.UserId] = nil
	end
	task.defer(function()
		DataService:BroadcastLeaderboard()
	end)
end

function DataService:SavePurchase(player: Player): boolean
	return dataStore ~= nil and saveProfile(player, false)
end

function DataService:Init()
	remotes = RemotesRegistry.Get()
	local reg = remotes :: RemotesRegistry.RemoteRegistry
	reg.Events.DismissTutorial.OnServerEvent:Connect(function(player: Player)
		local profile = profiles[player.UserId]
		if profile and not profile.TutorialDone then
			profile.TutorialDone = true
			DataService:SyncPlayer(player)
		end
	end)
	local lastClaim: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	reg.Functions.ClaimReward.OnServerInvoke = function(player: Player, kind: string, slot: number, day: number): number
		local profile = profiles[player.UserId]
		local now = os.clock()
		if not running or not profile or player.Parent ~= Players or now - (lastClaim[player] or -1) < 0.2 then
			return 0
		end
		lastClaim[player] = now
		local amount = Rewards.claim(profile.Rewards, os.time(), kind, slot, day)
		if amount > 0 then
			return DataService:AddGems(player, amount)
		end
		return 0
	end
	reg.Functions.ClaimOfflineEarnings.OnServerInvoke = function(
		player: Player,
		double: any
	): {
		Ok: boolean,
		Claimed: number?,
		Message: string?,
		Prompt: boolean?,
	}
		local pending = pendingOfflineRewards[player.UserId]
		if not pending or pending.CashEarned <= 0 then
			return { Ok = false, Message = "No offline earnings available to claim." }
		end
		-- Clear atomically before crediting to prevent double-claim exploits
		pendingOfflineRewards[player.UserId] = nil
		local credited = DataService:AddCash(player, pending.CashEarned, false)
		-- The free claim is final even if checkout is cancelled. Persist its exact value before prompting.
		local profile = profiles[player.UserId]
		if double == true and profile and credited > 0 then
			profile.OfflineBonusDue = credited
			return { Ok = true, Claimed = credited, Prompt = DataService:SavePurchase(player) }
		end
		return { Ok = true, Claimed = credited }
	end

	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		dataStore = ds
	else
		warn(`[DataService] DataStore unavailable (Studio API off?): {ds}`)
	end
end

function DataService:Start()
	serviceMaid:Connect(Players.PlayerAdded, onPlayerAdded)
	serviceMaid:Connect(Players.PlayerRemoving, onPlayerRemoving)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Live Leaderboard broadcast every 2.5 seconds so Range & Earning ($/s) stay fresh for all players
	task.spawn(function()
		while running do
			task.wait(2.5)
			if #Players:GetPlayers() > 0 then
				DataService:BroadcastLeaderboard()
			end
		end
	end)

	-- Periodic autosave loop (refreshes SessionLock heartbeat)
	task.spawn(function()
		while running do
			task.wait(AUTO_SAVE_INTERVAL)
			for _, player in Players:GetPlayers() do
				if profiles[player.UserId] and (dirty[player.UserId] or dataStore ~= nil) then
					task.spawn(saveProfile, player, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		running = false
		local remaining = 0
		for _, player in Players:GetPlayers() do
			if profiles[player.UserId] then
				remaining += 1
				task.spawn(function()
					saveProfile(player, true)
					remaining -= 1
				end)
			end
		end
		local deadline = os.clock() + 25
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
