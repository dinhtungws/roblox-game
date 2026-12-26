--!strict

-- Client-side Blizzard Event Weather, Lighting, Wind Audio, and Banner Controller.
-- Server owns BlizzardActive via EventTimersSync; client only displays and cleans up cleanly.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Registry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetsConfig = require(Config:WaitForChild("Assets"))
local BiomesConfig = require(Config:WaitForChild("Biomes"))
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local Maid = require(Shared:WaitForChild("Maid"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local AudioController = require(script.Parent:WaitForChild("AudioController"))
local StateController = require(script.Parent:WaitForChild("StateController"))

local localPlayer = Players.LocalPlayer

local BlizzardController = {
	Name = "BlizzardController",
}

local maid = Maid.new()
local isActive = false
local activeTweens: { Tween } = {}

local snowAnchor: Part? = nil
local snowEmitter: ParticleEmitter? = nil
local windSound: Sound? = nil
local blizzardCC: ColorCorrectionEffect? = nil

local biomeMarkers: { [string]: Model } = {}
local announcedCycleId = -1

type SavedLightingState = {
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShift_Top: Color3,
	HasAtmosphere: boolean,
	AtmoDensity: number,
	AtmoOffset: number,
	AtmoColor: Color3,
	AtmoDecay: Color3,
	AtmoGlare: number,
	AtmoHaze: number,
}

local savedLighting: SavedLightingState? = nil

local function cancelTweens()
	for _, tw in activeTweens do
		tw:Cancel()
	end
	table.clear(activeTweens)
end

local function trackTween(inst: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local tw = TweenService:Create(inst, info, props)
	table.insert(activeTweens, tw)
	tw:Play()
	return tw
end

local function captureOriginalLighting()
	if savedLighting then
		return
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	savedLighting = {
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		ColorShift_Top = Lighting.ColorShift_Top,
		HasAtmosphere = atmo ~= nil,
		AtmoDensity = if atmo then atmo.Density else 0.12,
		AtmoOffset = if atmo then atmo.Offset else 0.1,
		AtmoColor = if atmo then atmo.Color else Color3.fromRGB(200, 220, 240),
		AtmoDecay = if atmo then atmo.Decay else Color3.fromRGB(140, 170, 200),
		AtmoGlare = if atmo then atmo.Glare else 0,
		AtmoHaze = if atmo then atmo.Haze else 0,
	}
end

local function ensureWeatherInstances()
	local w = BlizzardConfig.Weather
	if not snowAnchor then
		local part = Instance.new("Part")
		part.Name = "BlizzardCameraSnow"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = w.SnowBoxSize
		part.CFrame = CFrame.new(0, 40, 0)
		part.Parent = Workspace
		snowAnchor = part
		maid:GiveTask(part)

		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "BlizzardSnowEmitter"
		emitter.Texture = AssetsConfig.VFX.Sparkle
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 252, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 232, 255)),
		})
		emitter.Size = w.SnowSize
		emitter.Lifetime = w.SnowLifetime
		emitter.Rate = 0
		emitter.Speed = w.SnowSpeed
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.SpreadAngle = Vector2.new(28, 28)
		emitter.Acceleration = Vector3.new(10, -4, 4)
		emitter.RotSpeed = NumberRange.new(-90, 90)
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.15, 0.08),
			NumberSequenceKeypoint.new(0.85, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Enabled = false
		emitter.Parent = part
		snowEmitter = emitter
	end

	if not windSound then
		local snd = Instance.new("Sound")
		snd.Name = "BlizzardWindLoop"
		snd.SoundId = w.WindSoundId
		snd.Looped = true
		snd.Volume = 0
		snd.Parent = SoundService
		windSound = snd
		maid:GiveTask(snd)
	end
end

local function chat(message: string, color: string)
	task.spawn(function()
		local channels = game:GetService("TextChatService"):WaitForChild("TextChannels", 8)
		if not channels then
			return
		end
		local channel = channels:WaitForChild("RBXGeneral", 5) or channels:FindFirstChild("RBXSystem")
		if channel and channel:IsA("TextChannel") then
			channel:DisplaySystemMessage(`<font color="{color}"><b>[HUNT]</b> {message}</font>`)
		end
	end)
end

local function activateWeather()
	if isActive then
		return
	end
	isActive = true
	captureOriginalLighting()
	ensureWeatherInstances()
	cancelTweens()

	local w = BlizzardConfig.Weather
	local info = TweenInfo.new(w.TweenInSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	if snowEmitter then
		snowEmitter.Enabled = true
		snowEmitter.Rate = w.SnowRate
	end

	if windSound then
		local targetVol = if AudioController:IsMuted() then 0 else w.WindVolume * AudioController:GetSfxVolume()
		if not windSound.IsPlaying then
			pcall(function()
				windSound:Play()
			end)
		end
		trackTween(windSound, info, { Volume = targetVol })
	end

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmo then
		local newAtmo = Instance.new("Atmosphere")
		newAtmo.Name = "BlizzardAtmosphere"
		newAtmo.Parent = Lighting
		atmo = newAtmo
	end
	if atmo then
		trackTween(atmo, info, {
			Density = w.Atmosphere.Density,
			Offset = w.Atmosphere.Offset,
			Color = w.Atmosphere.Color,
			Decay = w.Atmosphere.Decay,
			Glare = w.Atmosphere.Glare,
			Haze = w.Atmosphere.Haze,
		})
	end

	trackTween(Lighting, info, {
		Ambient = w.Lighting.Ambient,
		OutdoorAmbient = w.Lighting.OutdoorAmbient,
		ColorShift_Top = w.Lighting.ColorShift_Top,
	})

	-- Dedicated ColorCorrectionEffect so player's Brightness slider (ExposureCompensation + base CC Brightness) is untouched
	if not blizzardCC or not blizzardCC.Parent then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "BlizzardColorCorrection"
		cc.Brightness = 0
		cc.Contrast = 0
		cc.Saturation = 0
		cc.TintColor = Color3.new(1, 1, 1)
		cc.Parent = Lighting
		blizzardCC = cc
	end
	if blizzardCC then
		trackTween(blizzardCC, info, {
			TintColor = w.ColorCorrection.TintColor,
			Saturation = w.ColorCorrection.Saturation,
			Contrast = w.ColorCorrection.Contrast,
		})
	end
end

local function deactivateWeather()
	if not isActive then
		return
	end
	isActive = false
	cancelTweens()

	local w = BlizzardConfig.Weather
	local info = TweenInfo.new(w.TweenOutSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	if snowEmitter then
		snowEmitter.Rate = 0
		snowEmitter.Enabled = false
	end

	if windSound then
		local tw = trackTween(windSound, info, { Volume = 0 })
		tw.Completed:Connect(function()
			if not isActive and windSound and windSound.IsPlaying then
				windSound:Stop()
			end
		end)
	end

	local orig = savedLighting
	if orig then
		trackTween(Lighting, info, {
			Ambient = orig.Ambient,
			OutdoorAmbient = orig.OutdoorAmbient,
			ColorShift_Top = orig.ColorShift_Top,
		})
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then
			local tw = trackTween(atmo, info, {
				Density = orig.AtmoDensity,
				Offset = orig.AtmoOffset,
				Color = orig.AtmoColor,
				Decay = orig.AtmoDecay,
				Glare = orig.AtmoGlare,
				Haze = orig.AtmoHaze,
			})
			if not orig.HasAtmosphere and atmo.Name == "BlizzardAtmosphere" then
				tw.Completed:Connect(function()
					if not isActive and atmo.Parent then
						atmo:Destroy()
					end
				end)
			end
		end
	end

	if blizzardCC and blizzardCC.Parent then
		local cc = blizzardCC
		local tw = trackTween(cc, info, {
			TintColor = Color3.new(1, 1, 1),
			Saturation = 0,
			Contrast = 0,
		})
		tw.Completed:Connect(function()
			if not isActive and cc.Parent then
				cc:Destroy()
			end
			if blizzardCC == cc then
				blizzardCC = nil
			end
		end)
	end
end

local function clearBiomeMarkers()
	for biomeId, mdl in pairs(biomeMarkers) do
		if mdl.Parent then
			mdl:Destroy()
		end
		biomeMarkers[biomeId] = nil
	end
end

local function createBiomeMarker(biomeId: string)
	if biomeMarkers[biomeId] then
		return
	end
	local biome = BiomesConfig.Get(biomeId)
	if not biome then
		return
	end
	local mdl = Instance.new("Model")
	mdl.Name = `BlizzardBiomeMarker_{biomeId}`

	local entryZ = biome.CenterPosition.Z + biome.BoundsSize.Z * 0.5 - 6
	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Shape = Enum.PartType.Cylinder
	beacon.Size = Vector3.new(64, 10, 10)
	beacon.CFrame = CFrame.new(biome.CenterPosition.X, biome.CenterPosition.Y + 32, entryZ)
		* CFrame.Angles(0, 0, math.rad(90))
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CanTouch = false
	beacon.CastShadow = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = Color3.fromRGB(95, 232, 255)
	beacon.Transparency = 0.72
	beacon.Parent = mdl

	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromOffset(250, 74)
	bb.StudsOffset = Vector3.new(0, 18, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 420
	bb.Parent = beacon

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, 0, 0, 38)
	txt.BackgroundTransparency = 1
	txt.Font = Enum.Font.FredokaOne
	txt.Text = `❄ SPECIAL MONSTERS`
	txt.TextColor3 = Color3.fromRGB(165, 242, 255)
	txt.TextScaled = true
	txt.Parent = bb

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(10, 22, 46)
	st.Thickness = 3
	st.Parent = txt

	local data = StateController:GetData()
	local playerRange = if data then (data.Range or 0) else 0
	if playerRange < biome.UnlockRange then
		local reqLbl = Instance.new("TextLabel")
		reqLbl.Name = "RequiresRange"
		reqLbl.Position = UDim2.fromOffset(0, 40)
		reqLbl.Size = UDim2.new(1, 0, 0, 28)
		reqLbl.BackgroundTransparency = 1
		reqLbl.Font = Enum.Font.FredokaOne
		reqLbl.Text = `Requires {NumberFormat.Abbreviate(biome.UnlockRange)} Range`
		reqLbl.TextColor3 = Color3.fromRGB(255, 214, 92)
		reqLbl.TextScaled = true
		reqLbl.Parent = bb

		local reqSt = Instance.new("UIStroke")
		reqSt.Color = Color3.fromRGB(10, 22, 46)
		reqSt.Thickness = 2.5
		reqSt.Parent = reqLbl
	end

	mdl.Parent = Workspace
	biomeMarkers[biomeId] = mdl
end

local function syncBiomeMarkers(biomeIds: { string }?)
	local wanted: { [string]: boolean } = {}
	if typeof(biomeIds) == "table" then
		for _, id in biomeIds do
			wanted[id] = true
			createBiomeMarker(id)
		end
	end
	for id, mdl in pairs(biomeMarkers) do
		if not wanted[id] then
			if mdl.Parent then
				mdl:Destroy()
			end
			biomeMarkers[id] = nil
		end
	end
end

function BlizzardController:Init()
	ensureWeatherInstances()
end

function BlizzardController:Start()
	local function applyTimers(timers: any)
		if typeof(timers) ~= "table" then
			return
		end
		if timers.BlizzardActive then
			activateWeather()
			local ids = timers.BlizzardBiomes
			syncBiomeMarkers(ids)
			local cycleId = timers.BlizzardCycleId
			if cycleId and cycleId ~= announcedCycleId and ids and #ids > 0 then
				local names: { string } = {}
				for _, id in ids do
					local biome = BiomesConfig.Get(id)
					if biome then
						table.insert(names, biome.Name)
					end
				end
				if #names > 0 then
					announcedCycleId = cycleId
					local detail = "Hunt special monsters in " .. table.concat(names, " and ")
					StateController.Announcement:Fire(BlizzardConfig.Weather.BannerTitle, detail, "blizzard")
					chat("Blizzard! " .. detail, "#7DEAFF")
				end
			end
		else
			deactivateWeather()
			clearBiomeMarkers()
		end
	end

	maid:GiveTask(StateController.TimersChanged:Connect(applyTimers))

	-- Handle mid-event joiners immediately
	applyTimers(StateController:GetTimers())
	maid:Connect(Registry.Get().Events.RareMonsterSpawned.OnClientEvent, function(species: string, biome: string)
		chat(species .. " spotted in " .. biome .. "!", "#FFDD61")
	end)
	local banner = require(script.Parent.Parent.Modules.CatchBanner)
	banner.bind(localPlayer, maid, Registry.Get().Events.RareCatchBroadcast, chat)

	-- Keep camera-local snow following the active camera (works during normal play and cutscenes)
	maid:Connect(RunService.RenderStepped, function()
		if not isActive or not snowAnchor then
			return
		end
		local cam = Workspace.CurrentCamera
		if cam then
			snowAnchor.CFrame =
				CFrame.new(cam.CFrame.Position + Vector3.new(0, BlizzardConfig.Weather.SnowHeightOffset, 0))
		end
		if windSound and windSound.IsPlaying then
			local targetVol = if AudioController:IsMuted()
				then 0
				else BlizzardConfig.Weather.WindVolume * AudioController:GetSfxVolume()
			if math.abs(windSound.Volume - targetVol) > 0.05 and #activeTweens == 0 then
				windSound.Volume = targetVol
			end
		end
	end)
end

return BlizzardController
