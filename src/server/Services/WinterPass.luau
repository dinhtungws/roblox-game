--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Q = require(ReplicatedStorage.Config.Quests)
local Types = require(ReplicatedStorage.Shared.Types)
local products = Q.WinterProducts
local WinterPass = {}
local pending: { [Player]: number } = {}

function WinterPass.recomputeLevel(profile: Types.PlayerData)
	local pass = profile.EventPass
	local level = 0
	for _, tier in Q.PassTiers do
		if pass.XP >= tier.XPRequired then
			level = tier.Level
		end
	end
	pass.Level = level
end

function WinterPass.isProduct(id: number): boolean
	return id == products.Premium or id == products.Plus or id == products.Upgrade
end

function WinterPass.offer(profile: Types.PlayerData, plus: boolean, upgrade: boolean): number?
	local pass = profile.EventPass
	if pass.SeasonId ~= Q.SeasonId or os.time() >= Q.EndsAt then
		return nil
	end
	if not plus then
		return if pass.IsPremium then nil else products.Premium
	end
	WinterPass.recomputeLevel(profile)
	if pass.PlusUsed or pass.Level >= #Q.PassTiers or upgrade ~= pass.IsPremium then
		return nil
	end
	return if pass.IsPremium then products.Upgrade else products.Plus
end

function WinterPass.prompt(
	player: Player,
	profile: Types.PlayerData,
	plus: boolean,
	upgrade: boolean
): { Ok: boolean, Message: string? }
	local id = WinterPass.offer(profile, plus, upgrade)
	if not id or pending[player] then
		return { Ok = false, Message = "Winter Pass purchase unavailable." }
	end
	pending[player] = id
	local ok = pcall(function()
		MarketplaceService:PromptProductPurchase(player, id)
	end)
	if not ok then
		pending[player] = nil
		return { Ok = false, Message = "Unable to open checkout." }
	end
	return { Ok = true }
end

function WinterPass.clearPrompt(player: Player, id: number)
	if pending[player] == id then
		pending[player] = nil
	end
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, id, purchased)
	if not purchased and WinterPass.isProduct(id) then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			WinterPass.clearPrompt(player, id)
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	pending[player] = nil
end)

-- Only ProcessReceipt grants rewards. A paid receipt may arrive after the checkout window closes.
function WinterPass.grant(profile: Types.PlayerData, id: number): boolean
	local pass = profile.EventPass
	if not WinterPass.isProduct(id) or pass.SeasonId ~= Q.SeasonId then
		return false
	end
	if id == products.Upgrade and not pass.IsPremium then
		return false
	end
	pass.IsPremium = true
	if id ~= products.Premium and not pass.PlusUsed then
		WinterPass.recomputeLevel(profile)
		local target = math.min(pass.Level + Q.PlusSkip, #Q.PassTiers)
		local previous = if pass.Level > 0 then Q.PassTiers[pass.Level].XPRequired else 0
		pass.XP += Q.PassTiers[target].XPRequired - previous
		pass.PlusUsed = true
		WinterPass.recomputeLevel(profile)
	end
	return true
end

return WinterPass
