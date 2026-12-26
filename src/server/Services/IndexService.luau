--!strict

-- IndexService (Phase 5 — Server-Authoritative Monster Index & Biome Reward Trails):
--   - Validates 100% biome species unlock before claiming a Biome Reward Trail
--   - Grants permanent Cash multiplier bonus (computed in DataService:ComputeMultipliers)
--   - Equips the 3D biome trail onto the player's character via EconomyService:AttachBiomeTrail

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

local IndexService = {
	Name = "IndexService",
}

local function handleClaimBiomeTrail(player: Player, biomeId: any): { Ok: boolean, Message: string?, Action: string? }
	if typeof(biomeId) ~= "string" then
		return { Ok = false, Message = "Invalid biome." }
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	local biome = BiomesConfig.Get(biomeId)
	if not biome then
		return { Ok = false, Message = "Unknown biome." }
	end

	-- Step 2: Already claimed -> EQUIP / UNEQUIP trail cosmetic (strictly one trail equipped at a time)
	if profile.Index.ClaimedTrails[biome.Id] then
		if profile.Index.EquippedTrail == biome.Id then
			profile.Index.EquippedTrail = nil
			EconomyService:AttachBiomeTrail(player, nil)
			DataService:MarkDirty(player)
			DataService:SyncPlayer(player)
			return { Ok = true, Action = "Unequipped", Message = `Unequipped {biome.TrailName}.` }
		end
		profile.Index.EquippedTrail = biome.Id
		EconomyService:AttachBiomeTrail(player, biome.Id)
		DataService:MarkDirty(player)
		DataService:SyncPlayer(player)
		return { Ok = true, Action = "Equipped", Message = `Equipped {biome.TrailName}!` }
	end

	-- Verify player unlocked 100% of species belonging to this biome
	local speciesList = MonstersConfig.GetForBiome(biome.Id)
	local unlocked = 0
	for _, sp in speciesList do
		if profile.Index.Unlocked[sp.Id] ~= nil then
			unlocked += 1
		end
	end

	if #speciesList == 0 or unlocked < #speciesList then
		return {
			Ok = false,
			Message = `Unlock all {biome.Name} monsters first ({unlocked}/{#speciesList})!`,
		}
	end

	-- Claim the cosmetic. Completed collections already grant their bonuses.
	profile.Index.ClaimedTrails[biome.Id] = true
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)

	local bonus = require(Config.Balance).IndexLabels[biome.Order]
	DataService:Toast(player, `Claimed {biome.TrailName} ({bonus})!`, biome.TrailColor)
	return {
		Ok = true,
		Action = "Claimed",
		Message = `Claimed {biome.TrailName} ({bonus})! Click EQUIP to wear it.`,
	}
end

function IndexService:Init()
	local reg = RemotesRegistry.Get()
	reg.Functions.ClaimBiomeTrail.OnServerInvoke = handleClaimBiomeTrail
end

function IndexService:Start()
	-- Nothing extra needed; EconomyService already attaches EquippedTrail on CharacterAdded.
end

return IndexService
