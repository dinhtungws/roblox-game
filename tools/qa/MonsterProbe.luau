--!strict
-- Run on Play Client before opening the gallery. Measure existing live rigs only.
local folder = workspace:WaitForChild("ActiveMonsters", 5)
assert(folder, "No live monster folder")
local camera = assert(workspace.CurrentCamera, "Camera missing")
local target = assert(folder:FindFirstChildOfClass("Model"), "No active actor. Wait for spawn")
local previous, pose, focus = camera.CameraType, camera.CFrame, camera.Focus
local point = target:GetPivot().Position
camera.CameraType = Enum.CameraType.Scriptable
camera.CFrame = CFrame.lookAt(point + Vector3.new(8, 4, 10), point)
camera.Focus = CFrame.new(point)
local frames = 0
local conn = game:GetService("RunService").RenderStepped:Connect(function()
	frames += 1
end)
task.wait(0.35)
local initial: { [Motor6D]: CFrame } = {}
local moved: { [Motor6D]: boolean } = {}
local count = 0
for _, node in folder:GetDescendants() do
	if node:IsA("Motor6D") then
		initial[node] = node.C0
		count += 1
	end
end
local changed = 0
for _ = 1, 12 do
	task.wait(0.1)
	for motor, start in initial do
		if not moved[motor] and motor:IsDescendantOf(folder) and motor.C0 ~= start then
			moved[motor] = true
			changed += 1
		end
	end
end
conn:Disconnect()
camera.CFrame, camera.Focus, camera.CameraType = pose, focus, previous
return {
	sampled = count,
	changed = changed,
	actors = #folder:GetChildren(),
	frames = frames,
	target = target.Name,
	stillActive = target.Parent == folder,
}
