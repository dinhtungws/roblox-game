--!strict
-- Studio client smoke test in Play. No inventory or save writes.
local v = game.ReplicatedStorage.Shared.Voxels
local factory = require(v.MonsterFactory)
local mutations = { "Normal", "Silver", "Gold", "Blizzard", "Frost", "Luminous", "Rainbow", "Ruby" }
local passed = 0
local failures = {}
for _, module in v.MonsterGeometry:GetChildren() do
	local base
	for _, tier in { "Normal", "Big", "Large", "Huge", "Gigantic", "Massive", "Colossal", "Titanic" } do
		for _, mutation in mutations do
			local model = factory.Create(module.Name, tier, mutation, { IncludeMutationVFX = true })
			local scale = factory.SIZE_SCALE[tier]
			base = base or model.Body.Size
			if
				model:GetAttribute("SculptTexture")
				and model:GetAttribute("BlenderMesh")
				and model.Body:IsA("MeshPart")
				and model.Head:IsA("MeshPart")
				and model:GetAttribute("Mutation") == mutation
				and model:GetAttribute("SizeTier") == tier
				and model.PrimaryPart
				and model:FindFirstChild("RootHip", true)
				and (model.Body.Size - base * scale).Magnitude < 0.01
			then
				passed += 1
			else
				failures[module.Name] = { tier, mutation, model.Body.ClassName }
			end
			model:Destroy()
		end
		task.wait()
	end
end
return { passed = passed, failures = failures }
