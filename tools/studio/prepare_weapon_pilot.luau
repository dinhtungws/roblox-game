-- Run once in Studio Edit after inspecting imported GLBs. Input models live
-- under ServerStorage.WeaponPilotImports, named 01B, 08A, 13B.
-- Each GLB node is axis aligned. Normalize mesh centers rather than using
-- the importer's model pivot. Do not change source models or their textures.
local bounds = {
	["01B"] = {
		DawnFilament = { -0.029295, 0.960499, -0.082663, 0.313632, 4.488324, 0.082663 },
		Edge = { -0.199304, 0.960499, -0.07684, 0.393805, 4.617599, 0.07684 },
		Hilt = { -0.764821, -0.869252, -0.419018, 0.683178, 1.318285, 0.419018 },
		Sunstone = { -0.513867, -0.795636, -0.203001, 0.432225, 1.062042, 0.203001 },
	},
	["08A"] = {
		Left_Fang = { 1.316573, 0.526629, -0.113287, 2.284101, 4.36, 0.113287 },
		Left_Hilt = { 1.316573, -1.080815, -0.182973, 2.066714, 0.572556, 0.182973 },
		Left_WolfEyes = { 2.009305, 1.236392, -0.326326, 2.15474, 1.476361, 0.326326 },
		Left_WolfGuard = { 1.188492, 0.198162, -0.318427, 2.423352, 1.996381, 0.318427 },
		Right_Fang = { -0.447022, 0.526629, -0.113287, 0.520506, 4.36, 0.113287 },
		Right_Hilt = { -0.229635, -1.080815, -0.182973, 0.520506, 0.572556, 0.182973 },
		Right_WolfEyes = { -0.317662, 1.236392, -0.326326, -0.172226, 1.476361, 0.326326 },
		Right_WolfGuard = { -0.586273, 0.198162, -0.318427, 0.648586, 1.996381, 0.318427 },
	},
	["13B"] = {
		Carrier = { -1.313103, -0.642483, -0.159448, 1.313103, 1.983724, 0.159448 },
		Orbit = { -2.054069, -1.383448, -0.183459, 2.054069, 2.72469, 0.183459 },
		Polaris = { -0.436138, 0.234483, -0.300138, 0.436138, 1.106759, 0.300138 },
		StarTracks = { -1.613241, -0.942621, -0.120055, 1.613241, 2.283862, 0.120055 },
	},
}
local storage = game:GetService("ReplicatedStorage")
local inputs = game:GetService("ServerStorage"):FindFirstChild("WeaponPilotImports")
assert(inputs and not storage:FindFirstChild("WeaponPilot"), "Check staging folder and existing pilot library")
local library = Instance.new("Folder")
library.Name = "WeaponPilot"
for code, nodes in bounds do
	local input = assert(inputs:FindFirstChild(code), code)
	local variant = Instance.new("Folder", library)
	variant.Name = code
	for name, b in nodes do
		local mesh = assert(input:FindFirstChild(name, true), name)
		assert(mesh:IsA("MeshPart") and mesh.MeshId ~= "", name)
		local left = string.sub(name, 1, 5) == "Left_"
		local hand = if left then "Left" else "Right"
		local group = variant:FindFirstChild(hand) or Instance.new("Folder", variant)
		group.Name = hand
		local copy = mesh:Clone()
		for _, child in copy:GetChildren() do
			if not child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		local low = Vector3.new(b[1], b[2], b[3])
		local high = Vector3.new(b[4], b[5], b[6])
		local size = high - low
		local relative = copy.Size / size
		assert(
			math.abs(relative.X / relative.Y - 1) < 0.04 and math.abs(relative.Z / relative.Y - 1) < 0.04,
			"Check axes: " .. name
		)
		copy.Size = size
		copy.CFrame = CFrame.new((low + high) * 0.5 - Vector3.new(if left then 600 * 4.36 / 1424 else 0, 0, 0))
		-- Native GLB import bakes a half turn around vertical into vertex space.
		copy.CFrame *= CFrame.Angles(0, math.pi, 0)
		copy.PivotOffset = CFrame.identity
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.Parent = group
	end
end
library.Parent = storage
game:GetService("ChangeHistoryService"):SetWaypoint("Mount three pilot templates")
return #library:GetChildren()
