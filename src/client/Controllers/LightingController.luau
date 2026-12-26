--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Biomes = require(game:GetService("ReplicatedStorage").Config.Biomes)
local UserInputService = game:GetService("UserInputService")
local preset = require(script.Parent.Parent.Modules.Lighting.WinterAfternoon)

local LightingController = { Name = "LightingController" }

local grades = {
	pearlwake_reef = { tint = Color3.fromRGB(214, 249, 255), brightness = 0.035, contrast = 0.035 },
	emberbell_foundry = { tint = Color3.fromRGB(255, 225, 206), brightness = 0.012, contrast = 0.075 },
	mooncap_hollow = { tint = Color3.fromRGB(238, 220, 255), brightness = 0.015, contrast = 0.045 },
	kitewind_heights = { tint = Color3.fromRGB(255, 249, 237), brightness = 0.045, contrast = 0.025 },
	eclipse_court = { tint = Color3.fromRGB(255, 234, 221), brightness = 0.024, contrast = 0.06 },
}

local function startValleyGrade()
	local player = Players.LocalPlayer
	local effect: ColorCorrectionEffect? = nil
	local elapsed = 0
	local function reset()
		if effect then
			effect:Destroy()
			effect = nil
		end
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(reset)
	player:GetAttributeChangedSignal("HuntState"):Connect(reset)
	player:GetAttributeChangedSignal("FastMode"):Connect(reset)
	Lighting.ChildAdded:Connect(function(child)
		if child.Name == "BlizzardColorCorrection" then
			reset()
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.15 then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if
			not camera
			or player:GetAttribute("FastMode") == true
			or player:GetAttribute("HuntState") ~= "Selecting"
			or Lighting:FindFirstChild("BlizzardColorCorrection")
		then
			reset()
			return
		end
		local id = Biomes.GetHuntBiomeId(camera.CFrame.Position)
		local grade = if id then grades[id] else nil
		if not grade then
			reset()
			return
		end
		local cc = effect or Instance.new("ColorCorrectionEffect")
		if cc.Parent == camera and cc.TintColor == grade.tint then
			return
		end
		cc.Name = "ValleyGrade"
		cc.TintColor = grade.tint
		cc.Brightness = grade.brightness
		cc.Contrast = grade.contrast
		cc.Parent = camera
		effect = cc
	end)
end

function LightingController:Init()
	-- Only grade the winter world, before Blizzard captures its restoration values.
	if not Lighting:WaitForChild("WinterDaySky", 3) then
		return
	end

	Lighting.ClockTime = preset.clockTime
	Lighting.Ambient = preset.ambient
	Lighting.OutdoorAmbient = preset.outdoorAmbient
	Lighting.ColorShift_Top = preset.sunTint
end

function LightingController:Start()
	startValleyGrade()
	local player = Players.LocalPlayer
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local savedShadows: boolean? = nil
	local savedBloom: { [Instance]: boolean } = {}
	local function updateBloom(effect: Instance)
		if effect.Name ~= "SoftBloom" or not effect:IsA("BloomEffect") then
			return
		end
		if touch then
			effect.Enabled = false
		elseif savedShadows ~= nil then
			if savedBloom[effect] == nil then
				savedBloom[effect] = effect.Enabled
			end
			effect.Enabled = false
		elseif savedBloom[effect] ~= nil then
			effect.Enabled = savedBloom[effect]
			savedBloom[effect] = nil
		end
	end
	local function applyMode()
		if player:GetAttribute("FastMode") == true then
			if savedShadows == nil then
				savedShadows = Lighting.GlobalShadows
			end
			Lighting.GlobalShadows = false
		elseif savedShadows ~= nil then
			Lighting.GlobalShadows = savedShadows
			savedShadows = nil
		end
		for _, effect in Lighting:GetChildren() do
			updateBloom(effect)
		end
	end
	Lighting.ChildAdded:Connect(updateBloom)
	Lighting.ChildRemoved:Connect(function(effect)
		savedBloom[effect] = nil
	end)
	player:GetAttributeChangedSignal("FastMode"):Connect(applyMode)
	applyMode()
end

return LightingController
