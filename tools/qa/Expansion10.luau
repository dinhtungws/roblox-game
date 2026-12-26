--!strict
-- Run in Studio Play Client after boot. No remotes or saved data are touched.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Run in Studio Play Client")
local rs = game:GetService("ReplicatedStorage")
local biomes = require(rs.Config.Biomes)
local monsters = require(rs.Config.Monsters)
local rarities = require(rs.Config.Rarities)
local sizes = require(rs.Config.Sizes)
local factory = require(rs.Shared.Voxels.MonsterFactory)
local points = assert(workspace:WaitForChild("BiomeWaypoints", 10))
local world = assert(workspace:WaitForChild("Biomes", 10))
assert(#points:GetChildren() == 10 and #biomes.List == 10 and #monsters.List == 60, "Expected 10 biomes and 60 species")
local unlocked: { [string]: boolean } = {}
local ranks = { "Legendary", "Mythic", "Secret", "Ascendant", "Divine", "Celestial" }
for i, biome in biomes.List do
	local point = points:FindFirstChild(`Biome_{i}`)
	assert(point and point:IsA("BasePart") and world:FindFirstChild(biome.Id), biome.Id)
	local roster = monsters.GetForBiome(biome.Id)
	assert(#roster == 6 and #biomes.GetActiveDoors(biome, biome.FullRange) == 6, biome.Id)
	local total = 0
	for j, sp in roster do
		assert(not unlocked[sp.Id] and monsters.ById[sp.Id] == sp and sp.Weight > 0, sp.Id)
		total += sp.Weight
		unlocked[sp.Id] = true
		if i >= 6 then
			local offsets = if i % 2 == 0 then { 1, 1, 2, 2, 3, 4 } else { 1, 2, 2, 3, 3, 4 }
			local rank = ranks[math.floor((i - 6) / 2) + offsets[j]]
			assert(sp.Rarity == rank and sp.Name == rarities.Progression[i][j].Name, sp.Id)
		end
	end
	assert(total == 10000, biome.Id)
	if i >= 5 then
		local cash, train = monsters.IndexBonuses(unlocked)
		assert(math.abs(cash - 0.22) < 1e-6 and math.abs(train - 0.22) < 1e-6, biome.Id)
	end
end
assert(monsters.ById.blizzard_yeti.Weight == 0 and monsters.ById.aurora_stag.Weight == 0, "Event spawn weight")
local count = 0
assert(#sizes.List == 8, "Expected 8 sizes")
for id in monsters.ById do
	local variants = 0
	for _, size in sizes.List do
		for mutation in sizes.Mutations do
			local model = factory.Create(id, size.Id, mutation, { AddOutline = false, IncludeTierDetail = false })
			local body = model:FindFirstChild("Body")
			local ok = model.PrimaryPart
				and body
				and body:IsA("MeshPart")
				and model:GetAttribute("BlenderMesh")
				and model:GetAttribute("SizeTier") == size.Id
				and model:GetAttribute("Mutation") == mutation
			model:Destroy()
			assert(ok, `{id}/{size.Id}/{mutation}`)
			variants += 1
		end
	end
	assert(variants == 64, id)
	count += 1
	task.wait()
end
assert(count == 62, "Expected 62 species")
return "PASS 10 biomes, 60+2 species, 3968 mesh variants, 22% legacy bonus"
