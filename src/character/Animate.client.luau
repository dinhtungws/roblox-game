--!strict

-- Custom Character Animate Script (StarterCharacterScripts/Animate)
--   - Replaces Roblox's default Animate script cleanly
--   - Handles ONLY allowlisted locomotion animations (idle, walk, run, jump, fall, climb, swim, sit)
--   - ZERO emotes: no emote table, no Player.Chatted /e handler, no PlayEmote BindableFunction
--   - ZERO default toolnone / toolslash / toollunge poses (handled by CharacterAnimationController)
--   - Respects PlatformRideActive & CutsceneAnimActive character attributes so FallAnim NEVER plays on platform

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Config")
local CharacterAnimConfig = require(Config:WaitForChild("CharacterAnimConfig"))

local character = script.Parent :: Model
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local animator = humanoid:WaitForChild("Animator") :: Animator

local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
local animSet = if isR15 then CharacterAnimConfig.R15Locomotion else CharacterAnimConfig.R6Locomotion

type LoadedTrackSet = {
	Tracks: { { Track: AnimationTrack, Weight: number } },
	TotalWeight: number,
}

local loadedSets: { [string]: LoadedTrackSet } = {}
local currentAnimName = ""
local currentTrack: AnimationTrack? = nil
local currentRunTrack: AnimationTrack? = nil
local jumpAnimTime = 0
local pose = "Standing"
local alive = true

-- Load only our allowlisted locomotion AnimationIds
local function loadAnimSet(name: string, entries: { CharacterAnimConfig.AnimEntry }): LoadedTrackSet
	local set: LoadedTrackSet = {
		Tracks = {},
		TotalWeight = 0,
	}
	for idx, entry in entries do
		local anim = Instance.new("Animation")
		anim.Name = `{name}_{idx}`
		anim.AnimationId = entry.Id
		local ok, track = pcall(function()
			return animator:LoadAnimation(anim)
		end)
		if ok and track then
			track.Priority = if name == "idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
			if name == "jump" or name == "fall" then
				track.Priority = Enum.AnimationPriority.Movement
			end
			table.insert(set.Tracks, { Track = track, Weight = entry.Weight })
			set.TotalWeight += entry.Weight
		end
		anim:Destroy()
	end
	return set
end

for name, entries in pairs(animSet) do
	loadedSets[name] = loadAnimSet(name, entries)
end

local function pickTrack(name: string): AnimationTrack?
	local set = loadedSets[name]
	if not set or #set.Tracks == 0 then
		return nil
	end
	if #set.Tracks == 1 then
		return set.Tracks[1].Track
	end
	local roll = math.random() * math.max(1, set.TotalWeight)
	local acc = 0
	for _, item in set.Tracks do
		acc += item.Weight
		if roll <= acc then
			return item.Track
		end
	end
	return set.Tracks[1].Track
end

local function stopAllLocomotion(fadeTime: number)
	if currentTrack then
		currentTrack:Stop(fadeTime)
		currentTrack = nil
	end
	if currentRunTrack then
		currentRunTrack:Stop(fadeTime)
		currentRunTrack = nil
	end
	currentAnimName = ""
end

local function isSpecialModeActive(): boolean
	return character:GetAttribute("PlatformRideActive") == true
		or character:GetAttribute("CutsceneAnimActive") == true
end

local function playAnimation(name: string, transitionTime: number)
	if isSpecialModeActive() then
		-- Never play fall/jump/walk/run while riding platform or inside a cutscene!
		if name ~= "idle" then
			stopAllLocomotion(0.05)
			return
		end
	end

	local nextTrack = pickTrack(name)
	if not nextTrack then
		return
	end

	if currentAnimName == name and currentTrack == nextTrack and nextTrack.IsPlaying then
		return
	end

	if currentTrack and currentTrack ~= nextTrack then
		currentTrack:Stop(transitionTime)
	end
	if currentRunTrack and currentRunTrack ~= nextTrack then
		currentRunTrack:Stop(transitionTime)
		currentRunTrack = nil
	end

	currentAnimName = name
	currentTrack = nextTrack
	nextTrack:Play(transitionTime)

	if name == "walk" and isR15 then
		local runTrack = pickTrack("run")
		if runTrack and runTrack ~= nextTrack then
			currentRunTrack = runTrack
			runTrack:Play(transitionTime, 0.01)
		end
	end
end

local function setWalkRunBlend(speed: number)
	if not currentTrack or currentAnimName ~= "walk" then
		return
	end
	local scale = math.max(0.5, character:GetScale())
	local normSpeed = speed / scale
	if isR15 and currentRunTrack then
		local runBlend = math.clamp((normSpeed - 6.5) / 7.0, 0, 1)
		runBlend = CharacterAnimConfig.EasePose(runBlend)
		local walkWeight = math.max(0.01, 1 - runBlend)
		local runWeight = math.max(0.01, runBlend)
		currentTrack:AdjustWeight(walkWeight, CharacterAnimConfig.LOCOMOTION_FADE)
		currentRunTrack:AdjustWeight(runWeight, CharacterAnimConfig.LOCOMOTION_FADE)
		local animSpd = math.clamp(normSpeed / 12.5, 0.55, 1.85)
		currentTrack:AdjustSpeed(animSpd)
		currentRunTrack:AdjustSpeed(animSpd)
	else
		currentTrack:AdjustSpeed(math.clamp(normSpeed / 14.5, 0.55, 1.85))
	end
end

-- Humanoid state listeners
local connections: { RBXScriptConnection } = {}

local function connect(sig: RBXScriptSignal, fn: (...any) -> ())
	table.insert(connections, sig:Connect(fn))
end

connect(humanoid.Running, function(speed: number)
	if isSpecialModeActive() then
		stopAllLocomotion(0.05)
		pose = "Standing"
		return
	end
	if speed > 0.75 then
		playAnimation("walk", 0.14)
		setWalkRunBlend(speed)
		pose = "Running"
	else
		playAnimation("idle", 0.16)
		pose = "Standing"
	end
end)

connect(humanoid.Jumping, function()
	if isSpecialModeActive() then
		stopAllLocomotion(0)
		return
	end
	playAnimation("jump", 0.08)
	jumpAnimTime = 0.32
	pose = "Jumping"
end)

connect(humanoid.FreeFalling, function()
	if isSpecialModeActive() then
		stopAllLocomotion(0)
		pose = "Standing"
		return
	end
	if jumpAnimTime <= 0 then
		playAnimation("fall", 0.14)
	end
	pose = "FreeFall"
end)

connect(humanoid.Climbing, function(speed: number)
	if isSpecialModeActive() then
		stopAllLocomotion(0)
		return
	end
	playAnimation("climb", 0.12)
	if currentTrack then
		currentTrack:AdjustSpeed(speed / 5.0)
	end
	pose = "Climbing"
end)

connect(humanoid.Seated, function()
	if isSpecialModeActive() then
		stopAllLocomotion(0)
		return
	end
	playAnimation("sit", 0.2)
	pose = "Seated"
end)

connect(humanoid.Swimming, function(speed: number)
	if isSpecialModeActive() then
		stopAllLocomotion(0)
		return
	end
	if speed > 1.0 then
		playAnimation("swim", 0.2)
		if currentTrack then
			currentTrack:AdjustSpeed(math.clamp(speed / 10.0, 0.5, 1.8))
		end
		pose = "Swimming"
	else
		playAnimation("swimidle", 0.2)
		pose = "Swimming"
	end
end)

connect(humanoid.PlatformStanding, function()
	stopAllLocomotion(0.1)
	pose = "PlatformStanding"
end)

connect(humanoid.Died, function()
	alive = false
	stopAllLocomotion(0.1)
	pose = "Dead"
end)

-- React immediately whenever PlatformRideActive or CutsceneAnimActive toggles
local function onSpecialModeChanged()
	if isSpecialModeActive() then
		stopAllLocomotion(0.05)
		pose = "Standing"
	elseif alive and humanoid.Health > 0 then
		playAnimation("idle", 0.16)
		pose = "Standing"
	end
end

connect(character:GetAttributeChangedSignal("PlatformRideActive"), onSpecialModeChanged)
connect(character:GetAttributeChangedSignal("CutsceneAnimActive"), onSpecialModeChanged)

-- Frame step for jump -> fall transition & cleanup
connect(RunService.Heartbeat, function(dt: number)
	if not alive or not character.Parent then
		return
	end
	if isSpecialModeActive() then
		if currentTrack and currentTrack.IsPlaying then
			stopAllLocomotion(0.04)
		end
		return
	end
	if jumpAnimTime > 0 then
		jumpAnimTime = math.max(0, jumpAnimTime - dt)
		if jumpAnimTime <= 0 and pose == "FreeFall" then
			playAnimation("fall", 0.14)
		end
	end
end)

connect(character.AncestryChanged, function()
	if not character:IsDescendantOf(game) then
		alive = false
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
	end
end)

-- Start cleanly in idle (unless already in special mode)
local localPlayer = Players.LocalPlayer
if localPlayer and localPlayer.Character == character and not isSpecialModeActive() then
	playAnimation("idle", 0.1)
end
