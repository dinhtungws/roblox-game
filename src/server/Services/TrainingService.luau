--!strict

-- TrainingService (Phase 3 — Server-Authoritative Range Training):
--   - Tracks active training pad sessions per player
--   - All weapons share the same training interval.
--     (prevents macro/exploit spam!)
--   - Calculates authoritative Range gain, updates player profile + Quest progress hook
--   - Handles UpgradeDummy RemoteFunction and dynamically restyles the player's Plot Training Dummy!

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local DummiesConfig = require(Config:WaitForChild("Dummies"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local Board = require(script.Parent:WaitForChild("UpgradeBoard"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local VoxelDummies = require(Shared:WaitForChild("Voxels"):WaitForChild("VoxelDummies"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))

local TrainingService = {
	Name = "TrainingService",
}

type TapBoostState = { Expires: number, Ready: number, BoostEnd: number }
local remotes: RemotesRegistry.RemoteRegistry? = nil
local serviceMaid = Maid.new()
local trainingActive: { [number]: boolean } = {}
local lastHitAt: { [number]: number } = {}
local tapBoostStates: { [number]: TapBoostState } = {}
local questTrainHook: ((Player, number) -> ())? = nil

local settings = BalanceConfig.Training
local function syncWindow(player: Player, state: TapBoostState)
	local id = player.UserId
	if tapBoostStates[id] ~= state or not trainingActive[id] then
		return
	end
	local now = os.clock()
	if now >= state.Ready then
		state.Expires = now + settings.BOOST_WINDOW
		state.Ready = state.Expires + settings.BOOST_REAPPEAR
	end
	local visible = now < state.Expires
	local boosted = now < state.BoostEnd
	if remotes then
		remotes.Events.TrainBoostSync:FireClient(
			player,
			{ IconVisible = visible, BoostActive = boosted, Remaining = math.max(0, state.BoostEnd - now) }
		)
	end
	local deadline = if visible then state.Expires elseif boosted then state.BoostEnd else state.Ready
	task.delay(deadline - now, syncWindow, player, state)
end

local function nearOwnPad(player: Player, name: string, distance: number): boolean
	local station = PlotService:GetTrainingStation(player)
	local pad = station and station:FindFirstChild(name)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (pad and pad:IsA("BasePart") and root and root:IsA("BasePart") and hum and hum.Health > 0) then
		return false
	end
	return (root.Position - pad.Position).Magnitude <= distance
end

function TrainingService:HandleTapBoost(player: Player)
	if not trainingActive[player.UserId] or not nearOwnPad(player, "TrainingPad", 9) then
		return
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	local id = player.UserId
	local old = tapBoostStates[id]
	local now = os.clock()
	if not old or now >= old.Expires then
		return
	end
	local state = { Expires = 0, Ready = now + settings.BOOST_REAPPEAR, BoostEnd = now + settings.BOOST_DURATION }
	tapBoostStates[id] = state
	syncWindow(player, state)
end

function TrainingService:SetQuestTrainHook(fn: (Player, number) -> ())
	questTrainHook = fn
end

function TrainingService:IsPlayerTraining(player: Player): boolean
	return trainingActive[player.UserId] == true
end

function TrainingService:StopTraining(player: Player)
	trainingActive[player.UserId] = nil
end

function TrainingService:UpdateDummyVisuals(player: Player)
	local station = PlotService:GetTrainingStation(player)
	local profile = DataService:GetProfile(player)
	if not station or not profile then
		return
	end
	local tierCfg = DummiesConfig.Get(profile.DummyTier)
	local nextCfg = DummiesConfig.GetNext(profile.DummyTier)

	VoxelDummies.SetTier(station, tierCfg.Tier)

	local upgPad = station:FindFirstChild("UpgradeDummyPad")
	if upgPad then
		Board.update(upgPad, tierCfg.Name, if nextCfg then nextCfg.Price else nil)
		local prompt = upgPad:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = nextCfg ~= nil
			prompt.ActionText = if nextCfg then `Upgrade ({NumberFormat.Cash(nextCfg.Price)})` else "Max Tier!"
			prompt.ObjectText = if nextCfg then `Tier {nextCfg.Tier}: {nextCfg.Name}` else tierCfg.Name
		end
	end
end

local function handleUpgradeDummy(player: Player): { Ok: boolean, NewTier: number?, Message: string? }
	local profile = DataService:GetProfile(player)
	if not profile then
		return { Ok = false, Message = "Profile not loaded." }
	end
	if not nearOwnPad(player, "UpgradeDummyPad", 15) then
		return { Ok = false, Message = "Move closer to your dummy!" }
	end
	local nextTier = DummiesConfig.GetNext(profile.DummyTier)
	if not nextTier then
		return { Ok = false, Message = "Your Training Dummy is already MAX tier!" }
	end
	if profile.Currencies.Cash < nextTier.Price then
		return { Ok = false, Message = `Need {NumberFormat.Cash(nextTier.Price)} to upgrade dummy!` }
	end

	profile.Currencies.Cash -= nextTier.Price
	profile.DummyTier = nextTier.Tier
	DataService:MarkDirty(player)
	DataService:SyncPlayer(player)
	TrainingService:UpdateDummyVisuals(player)
	DataService:Toast(player, `Upgraded Dummy to Tier {nextTier.Tier}: {nextTier.Name}!`, nextTier.GlowColor)
	return { Ok = true, NewTier = nextTier.Tier, Message = `Upgraded to {nextTier.Name}!` }
end

local function onTrainEnter(player: Player)
	local profile = DataService:GetProfile(player)
	if not player.Character or player.Character:GetAttribute("HeldItemKind") ~= "Weapon" or not profile then
		return
	end
	-- Touch can arrive before the character's physics update. Validate
	-- proximity on each hit instead; re-entering must not reset hit timing.
	local id = player.UserId
	if trainingActive[id] then
		return
	end
	trainingActive[id] = true
	local old = tapBoostStates[id]
	local state = if old then table.clone(old) else { Expires = 0, Ready = 0, BoostEnd = 0 }
	tapBoostStates[id] = state
	syncWindow(player, state)
end

local function onTrainLeave(player: Player)
	trainingActive[player.UserId] = nil
end

local function onTrainHit(player: Player, _payload: any)
	if
		not player.Character
		or player.Character:GetAttribute("HeldItemKind") ~= "Weapon"
		or not trainingActive[player.UserId]
	then
		return
	end
	local profile = DataService:GetProfile(player)
	if not profile then
		return
	end

	if not nearOwnPad(player, "TrainingPad", 9) then
		return
	end
	local dummyCfg = DummiesConfig.Get(profile.DummyTier)
	local weaponCfg = WeaponsConfig.GetOrDefault(profile.EquippedWeaponId)

	-- Credit only the portion of this swing inside the speed window.
	local now = os.clock()
	local prev = lastHitAt[player.UserId] or -math.huge
	local state = tapBoostStates[player.UserId]
	local accelerated = if state
		then math.max(0, math.min(now, state.BoostEnd) - math.max(prev, state.BoostEnd - settings.BOOST_DURATION))
		else 0
	local minInterval = settings.SLASH_INTERVAL * 0.85 - accelerated * (settings.TapBoostMultiplier - 1)
	if now - prev < minInterval then
		return -- Silently reject exploit/macro spam
	end
	lastHitAt[player.UserId] = now

	local mults = DataService:ComputeMultipliers(profile, player)
	-- Carry sub-unit gains so a 2% reward still works on a one-point dummy.
	local exact = dummyCfg.RangePerHit * mults.Range + (profile.TrainingFraction or 0)
	local gain = math.max(1, math.floor(exact + 1e-8))
	profile.TrainingFraction = math.max(0, exact - gain)
	profile.Stats.TotalTrainedHits += 1
	DataService:AddRange(player, gain, false)

	if questTrainHook then
		questTrainHook(player, 1)
	end

	local reg = remotes
	if reg then
		local isX2 = profile.Boosts.RangeX2Until > os.time()
		reg.Events.TrainFeedback:FireClient(player, {
			Gain = gain,
			NewRange = profile.Range,
			IsX2 = isX2,
			DummyTier = profile.DummyTier,
		})

		local station = PlotService:GetTrainingStation(player)
		local dummy = station and station:FindFirstChild("TrainingDummy")
		local torso = dummy and dummy:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local originCF = if root and root:IsA("BasePart")
				then root.CFrame * CFrame.new(0, 0.5, -2.2)
				else CFrame.new(torso.Position)
			reg.Unreliable.WorldVFX:FireAllClients({
				Kind = "DummyHit",
				Position = torso.Position,
				OriginCF = originCF,
				WeaponId = weaponCfg.Id,
				Color = weaponCfg.SlashColor,
				OriginUserId = player.UserId,
			})
		end
	end
end

local function bindUpgradePrompts()
	local function attach(inst: Instance)
		local function trigger(player: Player)
			local plotIdx = inst:GetAttribute("PlotIndex")
			if PlotService:GetPlayerPlotIndex(player) ~= plotIdx then
				DataService:Toast(player, "Upgrade the dummy on your own plot!", Color3.fromRGB(255, 198, 72))
				return
			end
			local res = handleUpgradeDummy(player)
			if not res.Ok and res.Message then
				DataService:Toast(player, res.Message, Color3.fromRGB(255, 108, 112))
			end
		end
		local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
		local click = inst:FindFirstChildWhichIsA("ClickDetector", true)
		if prompt then
			serviceMaid:Connect(prompt.Triggered, trigger)
		end
		if click then
			serviceMaid:Connect(click.MouseClick, trigger)
		end
	end
	for _, inst in CollectionService:GetTagged("UpgradeDummyStation") do
		attach(inst)
	end
	serviceMaid:Connect(CollectionService:GetInstanceAddedSignal("UpgradeDummyStation"), attach)
end

function TrainingService:Init()
	remotes = RemotesRegistry.Get()
	local reg = remotes :: RemotesRegistry.RemoteRegistry

	serviceMaid:Connect(reg.Events.TrainEnter.OnServerEvent, onTrainEnter)
	serviceMaid:Connect(reg.Events.TrainLeave.OnServerEvent, onTrainLeave)
	serviceMaid:Connect(reg.Events.TrainHit.OnServerEvent, onTrainHit)
	reg.Functions.UpgradeDummy.OnServerInvoke = handleUpgradeDummy
end

function TrainingService:Start()
	bindUpgradePrompts()
	for _, player in Players:GetPlayers() do
		if DataService:GetProfile(player) then
			task.defer(TrainingService.UpdateDummyVisuals, TrainingService, player)
		end
	end

	serviceMaid:GiveTask(DataService.ProfileLoaded:Connect(function(player: Player)
		task.defer(function()
			TrainingService:UpdateDummyVisuals(player)
		end)
	end))

	serviceMaid:Connect(Players.PlayerRemoving, function(player: Player)
		trainingActive[player.UserId] = nil
		lastHitAt[player.UserId] = nil
		tapBoostStates[player.UserId] = nil
	end)
end

return TrainingService
