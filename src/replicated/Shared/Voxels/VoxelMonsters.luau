--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonstersConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Monsters"))
local Blueprints = require(script.Parent:WaitForChild("VoxelMonsterBlueprints"))
local VoxelModel = require(script.Parent:WaitForChild("VoxelModel"))

local Sculpt = require(script.Parent:WaitForChild("BlenderMonsters"))
local supported: { string } = {}
for id in Blueprints do
	table.insert(supported, id)
end
table.sort(supported)
local VoxelMonsters = { SupportedSpecies = supported }

function VoxelMonsters.CanonicalId(speciesId: string): string
	local key = string.gsub(string.lower(speciesId), "%s+", "_")
	return if key == "bunny" then "wild_rabbit" elseif key == "kitsune" then "celestial_kitsune" else key
end

function VoxelMonsters.HasSpecies(speciesId: string): boolean
	return Blueprints[VoxelMonsters.CanonicalId(speciesId)] ~= nil
end

function VoxelMonsters.BuildGeometry(
	model: Model,
	speciesId: string,
	totalScale: number,
	mutation: string?
): { HipHeight: number }
	local key = VoxelMonsters.CanonicalId(speciesId)
	local cfg = assert(MonstersConfig.Get(key), `Unknown monster {speciesId}`)
	model:SetAttribute("SpeciesId", cfg.Id)
	model:SetAttribute("Rarity", cfg.Rarity)
	model:SetAttribute("VisualRarity", cfg.Rarity)
	model:SetAttribute("Archetype", cfg.Archetype)
	if cfg.BiomeId == "mystery" then
		model:AddTag("MysteryAuraTarget")
	end
	local hip = Sculpt.build(model, key, totalScale, mutation)
	if hip then
		return { HipHeight = hip }
	end
	return VoxelModel.Build(model, Blueprints[key], totalScale)
end

return VoxelMonsters
