--!strict

-- AudioController built on Roblox's modern Audio API:
--   AudioPlayer -> Wire -> AudioDeviceOutput (2D UI/feedback)
--   AudioPlayer -> Wire -> AudioEmitter (3D positional SFX)
-- Sets SoundService.DefaultListenerLocation = Camera so 3D audio works automatically.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local WeaponAudio = require(Config:WaitForChild("WeaponAudio"))
local TweenService = game:GetService("TweenService")
local AssetsConfig = require(Config:WaitForChild("Assets"))

local AudioController = {
	Name = "AudioController",
}

local rng = Random.new()
local deviceOutput: AudioDeviceOutput? = nil
local audioFolder: Folder? = nil
local muted = false
local musicVolume = 0.45
local sfxVolume = 0.85
local bgmSound: Sound? = nil
local voices: { [string]: { AudioPlayer } } = {}
local busy: { [AudioPlayer]: boolean } = {}
local MAX_LAYERS_PER_SAMPLE = 5

-- One warm player per sample, plus a bounded number of overlapping decays.
local function newVoice(asset: string, folder: Folder, output: AudioDeviceOutput): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local function silenceVoices()
	for _, group in voices do
		for _, voice in group do
			voice:Stop()
		end
	end
end

function AudioController:Init()
	pcall(function()
		SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera
	end)

	local folder = Instance.new("Folder")
	folder.Name = "FrostbladeAudio"
	folder.Parent = SoundService
	audioFolder = folder

	local ok, out = pcall(function()
		local d = Instance.new("AudioDeviceOutput")
		d.Name = "MainAudioOutput"
		d.Parent = folder
		return d
	end)
	if ok and out then
		deviceOutput = out
		for _, score in WeaponAudio.Scores do
			for _, note in score do
				if not voices[note.Asset] then
					voices[note.Asset] = { newVoice(note.Asset, folder, out) }
				end
			end
		end
		for _, asset in WeaponAudio.Recordings do
			voices[asset] = { newVoice(asset, folder, out) }
		end
	end

	-- Gentle ambient music channel controlled directly by the Settings Music slider
	local music = Instance.new("Sound")
	music.Name = "LobbyAmbienceMusic"
	music.SoundId = "rbxassetid://1848354536" -- Roblox official relaxed lounge/adventure BGM
	music.Looped = true
	music.Volume = musicVolume * 0.28
	music.Parent = SoundService
	bgmSound = music
end

function AudioController:Start()
	local music = bgmSound
	if music and musicVolume > 0.01 then
		pcall(function()
			music:Play()
		end)
	end
end

function AudioController:SetMuted(isMuted: boolean)
	muted = isMuted
	if muted then
		silenceVoices()
	end
	if bgmSound then
		bgmSound.Volume = if muted then 0 else musicVolume * 0.28
	end
end

function AudioController:IsMuted(): boolean
	return muted
end

function AudioController:SetMusicVolume(vol: number)
	musicVolume = math.clamp(vol, 0, 1)
	local music = bgmSound
	if music then
		music.Volume = if muted then 0 else musicVolume * 0.28
		if musicVolume > 0.01 and not music.IsPlaying then
			pcall(function()
				music:Play()
			end)
		elseif musicVolume <= 0.01 and music.IsPlaying then
			music:Pause()
		end
	end
end

function AudioController:GetMusicVolume(): number
	return musicVolume
end

function AudioController:SetSfxVolume(vol: number)
	sfxVolume = math.clamp(vol, 0, 1)
	if sfxVolume <= 0.01 then
		silenceVoices()
	end
end

function AudioController:GetSfxVolume(): number
	return sfxVolume
end

function AudioController:ApplySettings(musicVol: number?, sfxVol: number?)
	if typeof(musicVol) == "number" then
		self:SetMusicVolume(musicVol)
	end
	if typeof(sfxVol) == "number" then
		self:SetSfxVolume(sfxVol)
	end
end

local function playLayer(asset: string, gain: number, startPitch: number, endPitch: number, length: number)
	local folder, output = audioFolder, deviceOutput
	if muted or sfxVolume <= 0.01 or not folder or not output then
		return
	end
	local group = voices[asset]
	if not group then
		group = {}
		voices[asset] = group
	end
	local free: AudioPlayer? = nil
	for _, voice in group do
		if not busy[voice] then
			free = voice
			break
		end
	end
	if not free and #group >= MAX_LAYERS_PER_SAMPLE then
		return
	end
	local player = free or newVoice(asset, folder, output)
	if not free then
		table.insert(group, player)
	end
	busy[player] = true
	player.TimePosition = 0
	player.Volume = math.min(gain * sfxVolume, 10)
	player.PlaybackSpeed = math.clamp(startPitch, 0.1, 4)
	player:Play()
	if length > 0 then
		TweenService
			:Create(player, TweenInfo.new(length, Enum.EasingStyle.Quad), { Volume = 0, PlaybackSpeed = endPitch })
			:Play()
	end
	task.delay(if length > 0 then length + 0.03 else 1.35, function()
		player:Stop()
		busy[player] = nil
	end)
end

function AudioController:PlayBlade(id: string, mode: "Hunt" | "Train" | "Preview" | "Draw" | "TrainDraw")
	if muted or sfxVolume <= 0.01 then
		return
	end
	if mode == "Draw" or mode == "TrainDraw" then
		local draw = WeaponAudio.Draws[id] or WeaponAudio.Draws.wooden_katana
		local train = mode == "TrainDraw"
		playLayer(
			draw.Asset,
			draw.Gain * (if train then 0.54 else 1),
			draw.Start,
			draw.Finish,
			draw.Duration * (if train then 0.72 else 1)
		)
		return
	end
	local volume = if mode == "Hunt" then 1 elseif mode == "Train" then 0.74 else 0.56
	local pitch = if mode == "Hunt" then 0.91 elseif mode == "Train" then rng:NextNumber(0.96, 1.04) else 1
	local asset = WeaponAudio.Recordings[id]
	if asset then
		playLayer(asset, volume, pitch, pitch, 0)
		return
	end
	for _, tone in WeaponAudio.Scores[id] or WeaponAudio.Scores.wooden_katana do
		if tone.Delay == 0 then
			playLayer(tone.Asset, tone.Gain * volume, tone.Start * pitch, tone.Finish * pitch, tone.Duration / pitch)
		else
			task.delay(
				tone.Delay / pitch,
				playLayer,
				tone.Asset,
				tone.Gain * volume,
				tone.Start * pitch,
				tone.Finish * pitch,
				tone.Duration / pitch
			)
		end
	end
end

function AudioController:Play2D(soundKey: string, speedOverride: number?, volumeOverride: number?)
	if muted or sfxVolume <= 0.01 then
		return
	end
	local cfg = (AssetsConfig.Sounds :: { [string]: { Asset: string, Volume: number, Speed: number } })[soundKey]
	if not cfg or cfg.Asset == "" then
		return
	end

	local jitter = 1 + (rng:NextNumber() - 0.5) * 0.08
	local vol = (volumeOverride or cfg.Volume) * sfxVolume
	local spd = (speedOverride or cfg.Speed) * jitter

	local out = deviceOutput
	local folder = audioFolder
	if out and folder then
		local ok = pcall(function()
			local player = Instance.new("AudioPlayer")
			player.Asset = cfg.Asset
			player.Volume = vol
			player.PlaybackSpeed = spd
			player.Parent = folder

			local wire = Instance.new("Wire")
			wire.SourceInstance = player
			wire.TargetInstance = out
			wire.Parent = player

			player:Play()
			player.Ended:Once(function()
				player:Destroy()
			end)
			task.delay(6, function()
				if player.Parent then
					player:Destroy()
				end
			end)
		end)
		if ok then
			return
		end
	end

	-- Graceful fallback if AudioDeviceOutput is unavailable in headless environment
	local snd = Instance.new("Sound")
	snd.SoundId = cfg.Asset
	snd.Volume = vol
	snd.PlaybackSpeed = spd
	snd.Parent = SoundService
	snd:Play()
	snd.Ended:Once(function()
		snd:Destroy()
	end)
	task.delay(6, function()
		if snd.Parent then
			snd:Destroy()
		end
	end)
end

function AudioController:Play3D(soundKey: string, position: Vector3, speedOverride: number?, volumeOverride: number?)
	if muted or sfxVolume <= 0.01 then
		return
	end
	local cfg = (AssetsConfig.Sounds :: { [string]: { Asset: string, Volume: number, Speed: number } })[soundKey]
	if not cfg or cfg.Asset == "" then
		return
	end

	local jitter = 1 + (rng:NextNumber() - 0.5) * 0.1
	local vol = (volumeOverride or cfg.Volume) * sfxVolume
	local spd = (speedOverride or cfg.Speed) * jitter

	local anchor = Instance.new("Part")
	anchor.Name = "SFX3D_" .. soundKey
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.Position = position
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = Workspace

	local ok = pcall(function()
		local emitter = Instance.new("AudioEmitter")
		emitter.Parent = anchor

		local player = Instance.new("AudioPlayer")
		player.Asset = cfg.Asset
		player.Volume = vol
		player.PlaybackSpeed = spd
		player.Parent = anchor

		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		wire.TargetInstance = emitter
		wire.Parent = player

		player:Play()
		player.Ended:Once(function()
			if anchor.Parent then
				anchor:Destroy()
			end
		end)
	end)

	if not ok then
		local snd = Instance.new("Sound")
		snd.SoundId = cfg.Asset
		snd.Volume = vol
		snd.PlaybackSpeed = spd
		snd.RollOffMaxDistance = 160
		snd.Parent = anchor
		snd:Play()
	end

	task.delay(6, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

return AudioController
