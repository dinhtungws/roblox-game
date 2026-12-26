--!strict

-- Server clock driving Global Event Timers (Blizzard, Deal Rotation)
-- Broadcasts EventTimersSync every second.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local EventsConfig = require(Config:WaitForChild("Events"))
local Types = require(Shared:WaitForChild("Types"))

export type EventTimersState = Types.EventTimersState
export type BlizzardStateCallback = (isActive: boolean, cycleId: number) -> ()

local EventService = {
	Name = "EventService",
}

local remotes: RemotesRegistry.RemoteRegistry? = nil
local blizzardCallbacks: { BlizzardStateCallback } = {}
local lastBlizzardCycleId = -1
local activeBlizzardBiomes: { string } = {}
local activeBlizzardStatus: { { BiomeId: string, Alive: number, Max: number } } = {}
local activeBlizzardCycleId = 0
local currentState: EventTimersState = {
	BlizzardActive = false,
	BlizzardLeft = EventsConfig.BlizzardCycleSeconds,
	DealId = EventsConfig.Deals[1].Id,
	DealLeft = EventsConfig.DealRotationSeconds,
}

local function evalBlizzardCycle(serverNow: number): (boolean, number, number)
	local cycle = BlizzardConfig.Schedule.CYCLE
	local dur = BlizzardConfig.Schedule.DURATION
	local cycleId = math.floor(serverNow / cycle)
	local pos = serverNow % cycle
	if pos < dur then
		return true, dur - pos, cycleId
	end
	return false, cycle - pos, cycleId
end

local function computeState(now: number, serverNow: number): (EventTimersState, number)
	local bzActive, bzLeft, bzCycleId = evalBlizzardCycle(serverNow)

	local dealIdx = (math.floor(now / EventsConfig.DealRotationSeconds) % #EventsConfig.Deals) + 1
	local dealLeft = EventsConfig.DealRotationSeconds - (now % EventsConfig.DealRotationSeconds)

	return {
		BlizzardActive = bzActive,
		BlizzardLeft = math.ceil(bzLeft),
		BlizzardBiomes = activeBlizzardBiomes,
		BlizzardBiomeStatus = activeBlizzardStatus,
		BlizzardCycleId = activeBlizzardCycleId,
		DealId = EventsConfig.Deals[dealIdx].Id,
		DealLeft = math.ceil(dealLeft),
	},
		bzCycleId
end

function EventService:SetBlizzardBiomes(
	biomeIds: { string },
	cycleId: number,
	statusList: { { BiomeId: string, Alive: number, Max: number } }?
)
	activeBlizzardBiomes = biomeIds
	activeBlizzardStatus = statusList or {}
	activeBlizzardCycleId = cycleId
	currentState.BlizzardBiomes = biomeIds
	currentState.BlizzardBiomeStatus = activeBlizzardStatus
	currentState.BlizzardCycleId = cycleId
	local reg = remotes
	if reg then
		reg.Events.EventTimersSync:FireAllClients(currentState)
	end
end

function EventService:OnBlizzardChanged(callback: BlizzardStateCallback)
	table.insert(blizzardCallbacks, callback)
end

local function notifyBlizzard(isActive: boolean, cycleId: number)
	for _, cb in blizzardCallbacks do
		task.spawn(cb, isActive, cycleId)
	end
end

function EventService:GetTimersState(): EventTimersState
	return currentState
end

function EventService:IsBlizzardActive(): boolean
	return currentState.BlizzardActive
end

function EventService:Init()
	remotes = RemotesRegistry.Get()
	local state, bzCycleId = computeState(os.time(), Workspace:GetServerTimeNow())
	currentState = state
	lastBlizzardCycleId = bzCycleId
end

function EventService:Start()
	if currentState.BlizzardActive then
		notifyBlizzard(true, lastBlizzardCycleId)
	end

	task.spawn(function()
		while true do
			local now = os.time()
			local serverNow = Workspace:GetServerTimeNow()
			local prevBlizzard = currentState.BlizzardActive
			local prevCycleId = lastBlizzardCycleId
			local nextState, nextCycleId = computeState(now, serverNow)
			currentState = nextState
			lastBlizzardCycleId = nextCycleId

			local reg = remotes
			if reg then
				reg.Events.EventTimersSync:FireAllClients(currentState)
			end

			if
				(not prevBlizzard and currentState.BlizzardActive)
				or (currentState.BlizzardActive and nextCycleId ~= prevCycleId)
			then
				notifyBlizzard(true, nextCycleId)
			elseif prevBlizzard and not currentState.BlizzardActive then
				notifyBlizzard(false, prevCycleId)
			end

			task.wait(1)
		end
	end)
end

return EventService
