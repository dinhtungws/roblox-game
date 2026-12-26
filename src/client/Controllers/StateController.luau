--!strict

-- Client StateController: single source of truth on the client for PlayerData,
-- computed Multipliers, global Event Timers, active modal routing, and Toasts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Types = require(Shared:WaitForChild("Types"))
local Signal = require(Shared:WaitForChild("Signal"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))

export type PlayerData = Types.PlayerData
export type PlayerMultipliers = Types.PlayerMultipliers
export type EventTimersState = Types.EventTimersState

local StateController = {
	Name = "StateController",
	DataChanged = Signal.new() :: Signal.Signal<PlayerData, PlayerMultipliers>,
	TimersChanged = Signal.new() :: Signal.Signal<EventTimersState>,
	Announcement = Signal.new() :: Signal.Signal<string, string, string>,
	CatchReceived = Signal.new() :: Signal.Signal<Types.HuntResultPayload>,
	ToastReceived = Signal.new() :: Signal.Signal<string, Color3?>,
	OfflineEarningsReceived = Signal.new() :: Signal.Signal<number, number, boolean?, number?, number?>,
	ModalChanged = Signal.new() :: Signal.Signal<string?>,
	HUDVisibilityChanged = Signal.new() :: Signal.Signal<boolean>,
}

local maid = Maid.new()
local currentData: PlayerData? = nil
local currentMults: PlayerMultipliers = {
	Cash = 1,
	Range = 1,
	Luck = 1,
	PlotIncomePerSec = 0,
}
local currentTimers: EventTimersState = {
	BlizzardActive = false,
	BlizzardLeft = 0,
	DealId = "deal_winter_boost",
	DealLeft = 600,
}
local activeModal: string? = nil
local hudVisible = true
local luckySelected = false

function StateController:IsLuckySelected(): boolean
	return luckySelected
end

function StateController:ToggleLucky()
	if currentData and currentData.LuckyHunts.Charges > 0 then
		luckySelected = not luckySelected
	end
end

function StateController:GetData(): PlayerData?
	return currentData
end

function StateController:GetMultipliers(): PlayerMultipliers
	return currentMults
end

function StateController:GetTimers(): EventTimersState
	return currentTimers
end

function StateController:GetActiveModal(): string?
	return activeModal
end

local function syncModalBlurAndSound(nextModal: string?, prevModal: string?)
	UITheme.SetModalBlur(nextModal ~= nil and nextModal ~= "Monsters")
	if nextModal ~= nil and prevModal == nil then
		AudioController:Play2D("UIClick", 1.25, 0.4)
	elseif nextModal == nil and prevModal ~= nil then
		AudioController:Play2D("UIClick", 0.85, 0.35)
	end
end

function StateController:ToggleModal(modalName: string)
	local prev = activeModal
	if activeModal == modalName then
		activeModal = nil
	else
		activeModal = modalName
	end
	syncModalBlurAndSound(activeModal, prev)
	self.ModalChanged:Fire(activeModal)
end

function StateController.OpenModal(self: typeof(StateController), modalName: string)
	if activeModal ~= modalName then
		local prev = activeModal
		activeModal = modalName
		syncModalBlurAndSound(activeModal, prev)
		self.ModalChanged:Fire(activeModal)
	end
end

function StateController:CloseModals()
	if activeModal ~= nil then
		local prev = activeModal
		activeModal = nil
		syncModalBlurAndSound(nil, prev)
		self.ModalChanged:Fire(nil)
	end
end

function StateController:SetHUDVisible(visible: boolean)
	if hudVisible ~= visible then
		hudVisible = visible
		if not visible then
			self:CloseModals()
		end
		self.HUDVisibilityChanged:Fire(visible)
	end
end

function StateController:IsHUDVisible(): boolean
	return hudVisible
end

function StateController:Init()
	local reg = RemotesRegistry.Get()

	maid:Connect(reg.Events.PlayerDataSync.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.Data) ~= "table" then
			return
		end
		currentData = payload.Data :: PlayerData
		-- Keep the preference across HUD rebuilds and ordinary data syncs.
		if not currentData or currentData.LuckyHunts.Charges <= 0 then
			luckySelected = false
		elseif payload.AdminLuckyGranted == true then
			luckySelected = true
		end
		if currentData and currentData.Settings then
			AudioController:ApplySettings(currentData.Settings.MusicVolume, currentData.Settings.SfxVolume)
		end
		if typeof(payload.Multipliers) == "table" then
			currentMults = payload.Multipliers :: PlayerMultipliers
		end
		self.DataChanged:Fire(currentData :: PlayerData, currentMults)
	end)

	maid:Connect(reg.Events.EventTimersSync.OnClientEvent, function(timers: any)
		if typeof(timers) ~= "table" then
			return
		end
		currentTimers = timers :: EventTimersState
		self.TimersChanged:Fire(currentTimers)
	end)

	maid:Connect(reg.Events.ToastNotify.OnClientEvent, function(payload: any)
		if typeof(payload) == "table" and typeof(payload.Text) == "string" then
			self.ToastReceived:Fire(payload.Text, payload.Color)
		end
	end)

	maid:Connect(reg.Events.OfflineEarnings.OnClientEvent, function(payload: any)
		if typeof(payload) == "table" and typeof(payload.CashEarned) == "number" then
			self.OfflineEarningsReceived:Fire(
				payload.CashEarned,
				payload.SecondsOffline or 0,
				payload.WasClamped == true,
				payload.MaxHours or 4,
				payload.RatePerSec or 0
			)
		end
	end)
end

function StateController:Start()
	local reg = RemotesRegistry.Get()
	local ok, initial = pcall(function()
		return reg.Functions.GetInitialState:InvokeServer()
	end)
	if ok and typeof(initial) == "table" then
		if typeof(initial.Data) == "table" then
			currentData = initial.Data :: PlayerData
			if currentData and currentData.Settings then
				AudioController:ApplySettings(currentData.Settings.MusicVolume, currentData.Settings.SfxVolume)
			end
		end
		if typeof(initial.Multipliers) == "table" then
			currentMults = initial.Multipliers :: PlayerMultipliers
		end
		if typeof(initial.Timers) == "table" then
			currentTimers = initial.Timers :: EventTimersState
		end
		if currentData then
			self.DataChanged:Fire(currentData, currentMults)
		end
		self.TimersChanged:Fire(currentTimers)
	end
end

return StateController
