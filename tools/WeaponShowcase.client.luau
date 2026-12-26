--!strict
-- Local viewing room. Uses the same geometry, motion, audio and aura as the game.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local lighting = game:GetService("Lighting")
local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player = players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local camera = workspace.CurrentCamera :: Camera
local weapons = require(storage.Config.Weapons)
local motion = require(storage.Config.WeaponMotion)
local factory = require(storage.Shared.Voxels.VoxelWeapons)
local aura = require(script.Parent:WaitForChild("WeaponAuraController"))
local preview = require(script.Parent:WaitForChild("WeaponPreview"))
local audio = require(script.Parent:WaitForChild("AudioController"))
aura:Init()
aura:Start()
audio:Init()
lighting.ClockTime = 15
lighting.Brightness = 2.2
lighting.Ambient = Color3.fromRGB(133, 132, 166)
lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 172)
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.34
bloom.Size = 24
bloom.Threshold = 1.7
bloom.Parent = lighting
local backdrop = Instance.new("Part")
backdrop.Anchored = true
backdrop.Size = Vector3.new(180, 100, 0.3)
backdrop.Position = Vector3.new(0, 32, -5)
backdrop.Color = Color3.fromRGB(24, 28, 51)
backdrop.Material = Enum.Material.SmoothPlastic
backdrop.Parent = workspace
-- Leave the centre dark so even low-intensity glints read at a distance.
local function inlay(x: number, y: number, w: number, h: number, roll: number)
	local stripe = backdrop:Clone()
	stripe.Size = Vector3.new(w, h, 0.03)
	stripe.CFrame = CFrame.new(x, 32 + y, -4.79) * CFrame.Angles(0, 0, roll)
	stripe.Color = Color3.fromRGB(139, 113, 75)
	stripe.Parent = workspace
end
for col = -3, 3 do
	local x = col * 5.99
	for _, y in { -4.32, 4.32 } do
		inlay(x, y, 5.99, 0.02, 0)
		inlay(x, y, 0.18, 0.18, math.pi / 4)
		for _, side in { -1, 1 } do
			inlay(x + side * 0.36, y - math.sign(y) * 0.36, 0.9, 0.018, math.sign(y) * side * math.pi / 4)
		end
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "WeaponGallery"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.TextStrokeTransparency = 0
title.Size = UDim2.fromScale(0.87, 0.05)
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.832)
title.Parent = gui
local function button(x: number, width: number, label: string)
	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = UDim2.fromScale(x, 0.922)
	btn.Size = UDim2.fromScale(width, 0.073)
	btn.Text = label
	btn.TextScaled = true
	btn.BackgroundColor3 = Color3.fromRGB(25, 34, 58)
	btn.TextColor3 = Color3.fromRGB(228, 236, 255)
	btn.TextStrokeTransparency = 0.1
	btn.Font = Enum.Font.FredokaOne
	btn.Parent = gui
	local size = Instance.new("UITextSizeConstraint")
	size.MaxTextSize = 19
	size.Parent = btn
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.27, 0)
	corner.Parent = btn
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.fromRGB(97, 119, 165)
	stroke.Parent = btn
	return btn
end
local prevButton = button(0.18, 0.072, "<")
local swingButton = button(0.304, 0.148, "Vung")
local groupButton = button(0.5, 0.211, "Xem nhóm")
local autoButton = button(0.70, 0.16, "Tạm dừng")
local nextButton = button(0.832, 0.072, ">")
local catalogue = table.clone(weapons.List)
table.insert(catalogue, weapons.BlizzardReward)
-- A negative entry hangs point-down, as in the four-blade showcase.
local groups = { { -12, 4, -8, -14 }, { 1, 2, 3, 5 }, { 6, 7, 9, 10 }, { 11, 13, 15 } }
local grouped = camera.ViewportSize.X > camera.ViewportSize.Y
local displayed: { { Model: Model, Offset: Vector3, X: number, Side: number, Roll: number } } = {}
local index = 0
local automatic = true
local elapsed, swing, viewHeight = 0, 1, 8
local function show(n: number)
	aura:SetSwinging(character, false)
	for _, item in displayed do
		item.Model:Destroy()
	end
	table.clear(displayed)
	local count = if grouped then #groups else #catalogue
	index = (n - 1) % count + 1
	local row = if grouped then groups[index] else { index }
	elapsed, swing = 0, 1
	groupButton.Text = if grouped then "Xem từng món" else "Xem nhóm"
	swingButton.Visible = not grouped
	local labels = {}
	for slot, entry in row do
		local sw = catalogue[math.abs(entry)]
		table.insert(labels, sw.Name)
		local x = (slot - (#row + 1) / 2) * 4.8
		local dual = factory.IsDualWield(sw.Id)
		for i = 1, if dual then 2 else 1 do
			local model = if i == 1
				then factory.CreateWeaponModel(sw.Id, true, { SingleBlade = true })
				else factory.CreateOffhandWeaponModel(sw.Id, true)
			model.Name = if i == 1 then "EquippedWeaponModel" else "EquippedOffhandWeaponModel"
			local bounds, size = model:GetBoundingBox()
			if not grouped then
				viewHeight = math.max(size.Y * 1.62, size.X * 1.48, 6.55)
			end
			local side = if i == 1 then 1 else -1
			local gripX = x + (if dual then side * (if grouped then 0.9 else 1.03) else 0)
			local roll = if entry < 0 then math.pi else 0
			model:PivotTo(CFrame.new(gripX, 32, 0) * CFrame.Angles(0, 0, roll) * CFrame.new(-bounds.Position))
			model.Parent = character
			table.insert(displayed, { Model = model, Offset = bounds.Position, X = gripX, Side = side, Roll = roll })
		end
	end
	title.Text = if grouped
		then table.concat(labels, "    •    ")
		else string.format("%02d   /   %02d      %s", index, count, labels[1])
	title.TextColor3 = if grouped
		then Color3.fromRGB(255, 234, 181)
		else catalogue[index].SlashAccent:Lerp(Color3.new(1, 1, 1), 0.48)
end
local function strike()
	if grouped or swing < 1 then
		return
	end
	swing = 0
end
local function toggle()
	automatic = not automatic
	autoButton.Text = if automatic then "Tạm dừng" else "Tự chuyển"
	if automatic then
		elapsed = 0
	end
end
prevButton.Activated:Connect(function()
	show(index - 1)
end)
nextButton.Activated:Connect(function()
	show(index + 1)
end)
swingButton.Activated:Connect(strike)
local function switchView()
	local selection = if grouped then math.abs(groups[index][1]) else 1
	if not grouped then
		for page, row in groups do
			if table.find(row, index) or table.find(row, -index) then
				selection = page
				break
			end
		end
	end
	grouped = not grouped
	show(selection)
end
groupButton.Activated:Connect(switchView)
autoButton.Activated:Connect(toggle)
input.InputBegan:Connect(function(key: InputObject, processed: boolean)
	if processed then
		return
	end
	if key.KeyCode == Enum.KeyCode.Right then
		show(index + 1)
	elseif key.KeyCode == Enum.KeyCode.Left then
		show(index - 1)
	elseif key.KeyCode == Enum.KeyCode.P then
		toggle()
	elseif key.KeyCode == Enum.KeyCode.G then
		switchView()
	elseif key.KeyCode == Enum.KeyCode.Space then
		strike()
	end
end)
player.CharacterAdded:Connect(function(char: Model)
	character = char
	show(index)
end)
show(1)
run:BindToRenderStep("WeaponGallery", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local prev = elapsed
	elapsed += dt
	if automatic and elapsed >= 4.4 then
		show(index + 1)
	elseif automatic and prev < 2.58 and elapsed >= 2.58 then
		strike()
	end
	local sw = catalogue[index]
	local style = motion.Get(sw.Id)
	local old = swing
	swing = math.min(1, swing + dt / style.Duration)
	local draw = motion.HuntHit - style.Hunt.Draw
	if old < draw and swing >= draw then
		aura:SetSwinging(character, true)
		audio:PlayBlade(sw.Id, "Draw")
	end
	if old < motion.HuntHit and swing >= motion.HuntHit then
		audio:PlayBlade(sw.Id, "Preview")
	end
	if old < motion.HuntRelease and swing >= motion.HuntRelease then
		aura:SetSwinging(character, false)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 28
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local width = if grouped then #groups[index] * 4.95 else 6.6
	local height = math.max(if grouped then 9.6 else viewHeight, width / math.max(aspect, 0.1))
	camera.CFrame = CFrame.new(0, 32 - height * 0.083, height / (2 * math.tan(math.rad(14))))
	camera.Focus = CFrame.new(0, 32, 0)
	for _, item in displayed do
		local side = item.Side
		local x = item.X
		local pose = if swing < 1 then preview.Pose(style.Action, swing, side) else CFrame.identity
		item.Model:PivotTo(
			CFrame.new(x, 32 + 0.08 * math.sin(elapsed * 2 + x), 0)
				* CFrame.Angles(
					0,
					side * (if grouped then 0.24 else 0.44) * math.sin(elapsed * 1.75),
					if grouped then item.Roll else -side * 0.10
				)
				* pose
				* CFrame.new(-item.Offset)
		)
	end
end)
