--!strict
-- Disposable Play Client session only. Stop Play to restore HUD and camera.
local page = 1
local rs = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local voxels = rs.Shared.Voxels
local factory = require(voxels.MonsterFactory)
local names: { string } = {}
for _, item in voxels.MonsterGeometry:GetChildren() do
	table.insert(names, item.Name)
end
table.sort(names, function(a: string, b: string): boolean
	return a > b
end)
assert(#names == 32 and page >= 1 and page <= 8, "Expected 32 monsters, page 1..8")
local old = workspace:FindFirstChild("VIS30Gallery")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "VIS30Gallery"
folder.Parent = workspace
for _, gui in player.PlayerGui:GetChildren() do
	if gui:IsA("ScreenGui") then
		gui.Enabled = false
	end
end
local camera = assert(workspace.CurrentCamera, "Need Play Client camera")
local center = Vector3.new(0, 1024, 0)
camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = 20
local viewport = camera.ViewportSize
local distance = math.max(21, 12 * viewport.Y / viewport.X / math.tan(math.rad(10)))
camera.CFrame = CFrame.lookAt(center + Vector3.new(0, distance * 0.12, -distance), center)
camera.Focus = CFrame.new(center)
local function slab(size: Vector3, offset: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Position = center + offset
	part.Parent = folder
end
slab(Vector3.new(100, 1, 100), Vector3.new(0, -2.85, 0), Color3.fromRGB(93, 104, 146))
slab(Vector3.new(100, 60, 1), Vector3.new(0, 0, 12), Color3.fromRGB(58, 85, 139))
local report = {}
for col = 1, 4 do
	local id = names[(page - 1) * 4 + col]
	local model: Model =
		factory.Create(id, nil, nil, { AddOutline = false, IncludeMutationVFX = false, IncludeTierDetail = false })
	model.Parent = folder
	task.wait()
	local _, size = model:GetBoundingBox()
	model:ScaleTo(model:GetScale() * 4.6 / math.max(size.X, size.Y, size.Z))
	model:PivotTo(CFrame.new(center) * CFrame.Angles(0, math.rad(-28), 0))
	task.wait()
	local cf, extent = model:GetBoundingBox()
	local target = center + Vector3.new((2.5 - col) * 5.6, extent.Y / 2 - 2.35, 0)
	model:PivotTo(model:GetPivot() + (target - cf.Position))
	table.insert(report, {
		id = id,
		mesh = model:GetAttribute("BlenderMesh") == true,
		texture = model:GetAttribute("SculptTexture") == true,
	})
end
return report
