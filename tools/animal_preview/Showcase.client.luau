--!strict
-- Standalone preview. No server gameplay, saves, spawners or purchases.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Animals = require(ReplicatedStorage.Config.Animals)
local Factory = require(ReplicatedStorage.Shared.Voxels.AnimalFactory)
local Animator = require(script.Parent:WaitForChild("AnimalAnimatorController"))

local ids: { string } = {}
local seen: { [string]: boolean } = {}
for _, sp in Animals.List do
	table.insert(ids, sp.Id)
	seen[sp.Id] = true
end
for id in Animals.ById do
	if not seen[id] then
		table.insert(ids, id)
	end
end

local floor = Instance.new("Part")
floor.Size = Vector3.new(512, 1, 512)
floor.Position = Vector3.new(0, -0.5, 0)
floor.Anchored = true
floor.Color = Color3.fromRGB(159, 196, 220)
floor.Material = Enum.Material.SmoothPlastic
floor.Parent = workspace

local gui = Instance.new("ScreenGui")
gui.Name = "AnimalShowcase"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local function control(label: string, x: number, width: number, top: boolean): TextButton
	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = UDim2.fromScale(x, if top then 0.095 else 0.89)
	btn.Size = UDim2.fromScale(width, 0.08)
	btn.Text = label
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.BackgroundColor3 = Color3.fromRGB(24, 41, 75)
	btn.Font = Enum.Font.GothamBold
	btn.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = btn
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn
	btn.Parent = gui
	return btn
end
local title = control("", 0.5, 0.54, true)
title.AutoButtonColor = false
local prev = control("◀", 0.16, 0.1, true)
local nextBtn = control("▶", 0.84, 0.1, true)
local move = control("Đi bộ", 0.245, 0.235, false)
local panic = control("Chạy", 0.5, 0.235, false)
local hit = control("Trúng đòn", 0.755, 0.235, false)

Animator:Init()
Animator:Start()
local current = 0
local model: Model
local distance = 10
local centerY = 2
local walking = false
local angle = 0.58
local function show(index: number)
	if current > 0 then
		Animator:UnregisterPlotAgent(ids[current], ids[current], false)
	end
	current = (index - 1) % #ids + 1
	local id = ids[current]
	model = Animator:AcquireModel(id, function()
		return Factory.Create(id, "Normal", "Normal")
	end)
	local _, extent = model:GetBoundingBox()
	distance = math.max(extent.Y * 2.5, extent.X * 1.65, extent.Z * 1.62, 5)
	centerY = extent.Y * 0.47
	model.Parent = workspace
	title.Text = string.format("%02d / %02d    %s", current, #ids, Animals.ById[id].Name)
	walking = false
	move.Text = "Đi bộ"
	angle = 0.58
	Animator:RegisterPlotAgent(id, model, id, {
		PlotIndex = 1,
		OriginCF = CFrame.identity,
		FloorY = 0,
		HalfHeight = model:GetAttribute("HipHeight"),
		StartLocalX = 0,
		StartLocalZ = 0,
		StartYaw = 0,
		Radius = 1,
		MinX = -80,
		MaxX = 80,
		MinZ = -80,
		MaxZ = 80,
	})
end
prev.Activated:Connect(function()
	show(current - 1)
end)
nextBtn.Activated:Connect(function()
	show(current + 1)
end)
move.Activated:Connect(function()
	walking = not walking
	move.Text = if walking then "Đứng yên" else "Đi bộ"
end)
panic.Activated:Connect(function()
	Animator:TriggerPanic(model, 2.5)
end)
hit.Activated:Connect(function()
	Animator:ReactToHit(model)
end)
Input.InputBegan:Connect(function(key, processed)
	if processed then
		return
	end
	if key.KeyCode == Enum.KeyCode.Left then
		show(current - 1)
	elseif key.KeyCode == Enum.KeyCode.Right then
		show(current + 1)
	end
end)
show(1)
RunService:BindToRenderStep("ShowcaseCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local pose = Animator:GetPlotPose(model)
	local cam = workspace.CurrentCamera
	if not pose or not cam then
		return
	end
	if pose.GoalLocalZ == 0 or math.abs(pose.GoalLocalZ - pose.LocalZ) < 4 then
		pose.GoalLocalZ = if pose.LocalZ < 0 then 55 else -55
	end
	pose.RoamTimer = 5
	pose.RoamState = if walking then "Walking" else "Idle"
	angle += dt * 0.22
	local target = Vector3.new(pose.LocalX, centerY, pose.LocalZ)
	local radius = distance * math.max(1, cam.ViewportSize.Y / math.max(1, cam.ViewportSize.X))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(target + Vector3.new(math.sin(angle), 0.28, -math.cos(angle)) * radius, target)
end)
