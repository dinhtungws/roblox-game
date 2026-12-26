--!strict

-- BlizzardExchangeService: server-authoritative shop for spending Blizzard Gems.
-- Stall is always open; Blizzard Gems never expire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local BlizzardExchangeService = {
	Name = "BlizzardExchangeService",
}

local function handlePurchase(player: Player, itemId: any): { Success: boolean, Message: string }
	if typeof(itemId) ~= "string" then
		return { Success = false, Message = "Invalid item." }
	end
	local item = BlizzardConfig.ExchangeById[itemId]
	if not item then
		return { Success = false, Message = "Item not found." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Success = false, Message = "Profile not loaded." }
	end

	local ownedMap = profile.OwnedBlizzardItems
	if not ownedMap then
		ownedMap = {}
		profile.OwnedBlizzardItems = ownedMap
	end

	if item.Kind == "DiceUpgrade" and (profile.BlizzardDiceUpgrades or 0) >= 15 then
		return { Success = false, Message = "Maximum Dice Luck reached" }
	end
	if item.Kind == "FrostTrail" and ownedMap[item.Id] then
		local id = if profile.Index.EquippedTrail == item.TrailId then nil else item.TrailId
		profile.Index.EquippedTrail = id
		require(script.Parent.EconomyService):AttachBiomeTrail(player, id)
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		return { Success = true, Message = if id then "Trail equipped" else "Trail removed" }
	end
	if item.OneTime and ownedMap[item.Id] then
		return { Success = false, Message = "Already owned!" }
	end

	if item.Kind == "FrostWeapon" and item.WeaponId and profile.OwnedWeapons[item.WeaponId] then
		ownedMap[item.Id] = true
		return { Success = false, Message = "Weapon already owned!" }
	end

	local bal = profile.Currencies.BlizzardGems or 0
	if bal < item.Cost then
		return { Success = false, Message = `Need {item.Cost} Blizzard Gems (have {bal}).` }
	end

	if not DataService:SpendBlizzardGems(player, item.Cost, true) then
		return { Success = false, Message = "Not enough Blizzard Gems." }
	end

	local now = os.time()
	if item.Kind == "BoostMoney" then
		local base = math.max(now, profile.Boosts.CashX2Until or 0)
		profile.Boosts.CashX2Until = base + item.Amount
	elseif item.Kind == "BoostTrain" then
		local base = math.max(now, profile.Boosts.RangeX2Until or 0)
		profile.Boosts.RangeX2Until = base + item.Amount
	elseif item.Kind == "DiceUpgrade" then
		profile.BlizzardDiceUpgrades = (profile.BlizzardDiceUpgrades or 0) + item.Amount
	elseif item.Kind == "FrostWeapon" and item.WeaponId then
		profile.OwnedWeapons[item.WeaponId] = true
		ownedMap[item.Id] = true
	elseif item.Kind == "FrostTrail" and item.TrailId then
		profile.Index.EquippedTrail = item.TrailId
		require(script.Parent.EconomyService):AttachBiomeTrail(player, item.TrailId)
		ownedMap[item.Id] = true
	end

	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	DataService:Toast(player, `Purchased {item.Name}!`, Color3.fromRGB(115, 234, 255))
	return { Success = true, Message = `Purchased {item.Name}!` }
end

function BlizzardExchangeService:Init()
	local reg = RemotesRegistry.Get()
	reg.Functions.BuyBlizzardExchangeItem.OnServerInvoke = function(player: Player, itemId: any)
		return handlePurchase(player, itemId)
	end
end

function BlizzardExchangeService:Start() end

return BlizzardExchangeService
