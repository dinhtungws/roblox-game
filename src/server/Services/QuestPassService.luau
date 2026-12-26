--!strict

-- QuestPassService (Phase 5 — Server-Authoritative Event Pass, Quests & Limited Event Shop):
--   - Tracks Hourly & Daily quests automatically via server hooks from Economy, Training, and Hunt services
--   - Handles hourly/daily timer resets safely on server time
--   - Validates and awards ClaimQuest, ClaimPassTier (Free & Premium), UnlockPremium, and BuyEventItem

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))

local QuestsConfig = require(Config:WaitForChild("Quests"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local Types = require(Shared:WaitForChild("Types"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local TrainingService = require(script.Parent:WaitForChild("TrainingService"))
local HuntService = require(script.Parent:WaitForChild("HuntService"))

local QuestPassService = {
	Name = "QuestPassService",
}

local lastQuestSyncAt: { [number]: number } = {}

local WinterPass = require(script.Parent:WaitForChild("WinterPass"))
local recomputePassLevel = WinterPass.recomputeLevel

local function ensureQuestResets(profile: DataService.PlayerData): boolean
	local now = os.time()
	local changed = false

	if now >= (profile.Quests.HourlyResetAt or 0) then
		for _, q in QuestsConfig.Hourly do
			profile.Quests.Progress[q.Id] = nil
		end
		profile.Quests.HourlyResetAt = now + QuestsConfig.HourlyResetSeconds
		changed = true
	end

	if now >= (profile.Quests.DailyResetAt or 0) then
		for _, q in QuestsConfig.Daily do
			profile.Quests.Progress[q.Id] = nil
		end
		for _, item in QuestsConfig.EventShop do
			if item.Daily then
				profile.EventPass.ShopBought[item.Id] = nil
			end
		end
		profile.Quests.DailyResetAt = now + QuestsConfig.DailyResetSeconds
		changed = true
	end

	return changed
end

local function advanceQuestAction(player: Player, action: Types.QuestActionType, delta: number, mutation: string?)
	if delta <= 0 or os.time() >= QuestsConfig.EndsAt then
		return
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	local resetChanged = ensureQuestResets(profile)
	local anyChanged = resetChanged
	local completedNow: Types.QuestConfig? = nil

	for _, template in QuestsConfig.All do
		if
			template.Action == action
			and (action ~= "CatchMutation" or mutation == QuestsConfig.Mutation(profile.Quests.DailyResetAt))
		then
			local q = QuestsConfig.Resolve(template, profile.Quests.DailyResetAt)
			local entry = profile.Quests.Progress[q.Id]
			if not entry then
				entry = { Value = 0, Claimed = false }
				profile.Quests.Progress[q.Id] = entry
			end
			if not entry.Claimed and entry.Value < q.Target then
				local prev = entry.Value
				entry.Value = math.min(q.Target, prev + delta)
				if entry.Value ~= prev then
					anyChanged = true
					if prev < q.Target and entry.Value >= q.Target then
						completedNow = q
					end
				end
			end
		end
	end

	if not anyChanged then
		return
	end

	DataService:MarkDirty(player)
	local now = os.clock()
	if completedNow then
		lastQuestSyncAt[player.UserId] = now
		DataService:SyncPlayer(player)
		DataService:Toast(player, `Quest Ready to Claim: {completedNow.Title}!`, Color3.fromRGB(250, 204, 21))
	elseif now - (lastQuestSyncAt[player.UserId] or 0) >= 2.5 then
		lastQuestSyncAt[player.UserId] = now
		DataService:SyncPlayer(player)
	end
end

local function grantPassReward(
	player: Player,
	profile: DataService.PlayerData,
	rewardType: "Cash" | "Gems" | "EventCurrency" | "LuckyHunt" | "BoostRangeX2" | "GrandPrize",
	amount: number
)
	local now = os.time()
	if rewardType == "GrandPrize" then
		DataService:GrantMonster(player, QuestsConfig.GrandPrize, "Massive", "Frost", false)
	elseif rewardType == "Cash" then
		DataService:AddCash(player, amount, true)
	elseif rewardType == "Gems" then
		DataService:AddGems(player, amount, true)
	elseif rewardType == "EventCurrency" then
		DataService:AddBlizzardGems(player, amount, true)
	elseif rewardType == "LuckyHunt" then
		profile.LuckyHunts.Charges += amount
	elseif rewardType == "BoostRangeX2" then
		profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until) + amount
	end
end

local function handleClaimQuest(
	player: Player,
	profile: DataService.PlayerData,
	questId: any
): { Ok: boolean, Message: string? }
	if typeof(questId) ~= "string" then
		return { Ok = false, Message = "Invalid quest." }
	end
	ensureQuestResets(profile)
	local q = QuestsConfig.ById[questId]
	if not q then
		return { Ok = false, Message = "Unknown quest." }
	end
	q = QuestsConfig.Resolve(q, profile.Quests.DailyResetAt)
	local prog = profile.Quests.Progress[q.Id]
	if not prog or prog.Value < q.Target then
		return { Ok = false, Message = "Quest not complete yet!" }
	end
	if prog.Claimed then
		return { Ok = false, Message = "Quest already claimed." }
	end

	prog.Claimed = true
	profile.EventPass.XP += q.PassXP
	recomputePassLevel(profile)
	DataService:AddBlizzardGems(player, q.EventCoins, true)
	DataService:AddGems(player, q.GemsReward, true)
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(
		player,
		`Claimed +{q.PassXP} Pass XP, +{q.EventCoins} {QuestsConfig.CurrencyName}, +{q.GemsReward} Gems!`,
		Color3.fromRGB(92, 242, 108)
	)
	return { Ok = true, Message = "Quest claimed!" }
end

local function handleClaimPassTier(
	player: Player,
	profile: DataService.PlayerData,
	levelNum: any,
	track: any
): { Ok: boolean, Message: string? }
	if typeof(levelNum) ~= "number" or (track ~= "Free" and track ~= "Premium") then
		return { Ok = false, Message = "Invalid tier request." }
	end

	local tierCfg: Types.PassTierReward? = nil
	for _, t in QuestsConfig.PassTiers do
		if t.Level == levelNum then
			tierCfg = t
			break
		end
	end
	if not tierCfg then
		return { Ok = false, Message = "Unknown Pass tier." }
	end

	recomputePassLevel(profile)
	if profile.EventPass.Level < tierCfg.Level then
		return { Ok = false, Message = `Reach Pass Level {tierCfg.Level} first!` }
	end

	local premium = track == "Premium"
	if premium and not profile.EventPass.IsPremium then
		return { Ok = false, Message = "Unlock the Premium Winter Pass first!" }
	end
	local claimed = if premium then profile.EventPass.ClaimedPremium else profile.EventPass.ClaimedFree
	local key = tostring(tierCfg.Level)
	if claimed[key] then
		return { Ok = false, Message = "Already claimed!" }
	end
	local kind = if premium then tierCfg.PremiumType else tierCfg.FreeType
	local amount = if premium then tierCfg.PremiumAmount else tierCfg.FreeAmount
	local label = if premium then tierCfg.PremiumLabel else tierCfg.FreeLabel
	if kind == "Cash" then
		amount = QuestsConfig.PassCash(DataService:ComputeMultipliers(profile).PlotIncomePerSec, premium)
		if amount <= 0 then
			local minimum = if premium then 2 else 3
			return { Ok = false, Message = `Raise your plot income to at least ${minimum}/s to claim this reward.` }
		end
		label = `${amount}`
	end
	claimed[key] = true
	grantPassReward(player, profile, kind, amount)
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(
		player,
		`Claimed {track} Tier {tierCfg.Level}: {label}!`,
		if premium then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(96, 208, 255)
	)
	return { Ok = true, Message = `Claimed {label}!` }
end

local function handleBuyEventItem(
	player: Player,
	profile: DataService.PlayerData,
	itemId: any
): { Ok: boolean, Message: string? }
	if typeof(itemId) ~= "string" then
		return { Ok = false, Message = "Invalid shop item." }
	end
	local item = QuestsConfig.ShopById[itemId]
	if not item then
		return { Ok = false, Message = "Unknown event item." }
	end

	ensureQuestResets(profile)
	local bought = profile.EventPass.ShopBought[item.Id] or 0
	if bought >= item.Limit then
		return { Ok = false, Message = if item.Daily then "Sold out today!" else "Sold out for this season!" }
	end
	if item.Kind == "ExclusiveWeapon" and item.WeaponId and profile.OwnedWeapons[item.WeaponId] then
		return { Ok = false, Message = "You already own this weapon!" }
	end
	if item.Kind == "PassXP" and profile.EventPass.Level >= #QuestsConfig.PassTiers then
		return { Ok = false, Message = "Already at max tier!" }
	end

	if not DataService:SpendBlizzardGems(player, item.Cost, true) then
		return { Ok = false, Message = "Not enough Blizzard Gems." }
	end
	profile.EventPass.ShopBought[item.Id] = bought + 1

	local now = os.time()
	local message = `Purchased {item.Name}!`
	if item.Kind == "Egg" then
		profile.Eggs[item.Id] = (profile.Eggs[item.Id] or 0) + 1
		message = `{item.Name} added! Equip it in Eggs and place it in your pen.`
	elseif item.Kind == "PassXP" then
		profile.EventPass.XP += item.Amount
		recomputePassLevel(profile)
	elseif item.Kind == "RangePack" then
		DataService:AddRange(player, item.Amount, true)
	elseif item.Kind == "MoneyPack" then
		DataService:AddCash(player, item.Amount, true)
	elseif item.Kind == "BoostRangeX2" then
		profile.Boosts.RangeX2Until = math.max(now, profile.Boosts.RangeX2Until) + item.Amount
	elseif item.Kind == "BoostCashX2" then
		profile.Boosts.CashX2Until = math.max(now, profile.Boosts.CashX2Until) + item.Amount
	elseif item.Kind == "GemsPack" then
		DataService:AddGems(player, item.Amount, true)
	elseif item.Kind == "ExclusiveWeapon" and item.WeaponId then
		local sw = WeaponsConfig.Get(item.WeaponId)
		if sw then
			profile.OwnedWeapons[sw.Id] = true
			EconomyService:SelectWeapon(player, sw.Id)
		end
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(player, message, Color3.fromRGB(124, 242, 255))
	return { Ok = true, Message = `Bought {item.Name}!` }
end

local function handleQuestPassAction(player: Player, payload: any): { Ok: boolean, Message: string? }
	if typeof(payload) ~= "table" then
		return { Ok = false, Message = "Invalid action." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end

	if os.time() >= QuestsConfig.EndsAt then
		return { Ok = false, Message = "Season ended." }
	end
	local action = payload.Action
	if action == "ClaimQuest" then
		return handleClaimQuest(player, profile, payload.QuestId)
	elseif action == "ClaimPassTier" then
		return handleClaimPassTier(player, profile, payload.Level, payload.Track)
	elseif action == "UnlockPremium" or action == "UnlockPlus" then
		return WinterPass.prompt(player, profile, action == "UnlockPlus", payload.Upgrade == true)
	elseif action == "BuyEventItem" then
		return handleBuyEventItem(player, profile, payload.ItemId)
	end
	return { Ok = false, Message = "Unknown action." }
end

function QuestPassService:Init()
	local reg = RemotesRegistry.Get()
	reg.Functions.QuestPassAction.OnServerInvoke = handleQuestPassAction

	-- Wire server-authoritative quest progression hooks across Economy, Training, and Hunting
	TrainingService:SetQuestTrainHook(function(player: Player, hits: number)
		advanceQuestAction(player, "TrainHits", hits)
	end)

	EconomyService:SetQuestCashHook(function(player: Player, earnedCash: number)
		advanceQuestAction(player, "EarnCash", earnedCash)
	end)

	HuntService:SetQuestHuntHook(function(player: Player, rarity: Types.RarityId, mutation: Types.MutationId)
		advanceQuestAction(player, "HuntMonsters", 1)
		local rCfg = RaritiesConfig.Get(rarity)
		if rCfg.Order >= 3 then
			advanceQuestAction(player, "CatchRarePlus", 1)
		end
		advanceQuestAction(player, "CatchMutation", 1, mutation)
	end)
end

function QuestPassService:Start()
	DataService.ProfileLoaded:Connect(function(player: Player, profile: DataService.PlayerData)
		local changed = ensureQuestResets(profile)
		recomputePassLevel(profile)
		if changed then
			DataService:MarkDirty(player)
			DataService:SyncPlayer(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastQuestSyncAt[player.UserId] = nil
	end)

	-- Periodic 30-second reset check so quests refresh live if a player crosses the hourly/daily boundary
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				local profile = DataService:GetProfile(player)
				if profile and ensureQuestResets(profile) then
					DataService:MarkDirty(player)
					DataService:SyncPlayer(player)
				end
			end
		end
	end)
end

return QuestPassService
