--!strict

-- Auto-initialized typed Remote registry living inside ReplicatedStorage/Remotes.
-- Server creates all RemoteEvents, UnreliableRemoteEvents, and RemoteFunctions on startup;
-- Client waits cleanly for them during bootstrap.

local RunService = game:GetService("RunService")

local RELIABLE_EVENTS = {
	"PlayerDataSync",
	"DismissTutorial",
	"EventTimersSync",
	"LeaderboardSync",
	"ToastNotify",
	"OfflineEarnings",
	"TrainEnter",
	"TrainLeave",
	"TrainHit",
	"TrainFeedback",
	"TrainBoostSync",
	"EnterHuntZone",
	"SelectMonster",
	"HuntApproved",
	"HuntRejected",
	"HuntPositionCorrect",
	"CompleteHunt",
	"AbortHunt",
	"ActivateBoost",
	"RareMonsterSpawned",
	"RareCatchBroadcast",
}

local UNRELIABLE_EVENTS = {
	"WorldVFX",
	"HuntPositionUpdate",
}

local REMOTE_FUNCTIONS = {
	"GetInitialState",
	"BuyWeapon",
	"PurchaseDeal",
	"UpgradeDummy",
	"RollBlizzard",
	"MonsterPlotAction",
	"ClaimBiomeTrail",
	"QuestPassAction",
	"UpdateSettings",
	"RedeemCode",
	"UpgradePlotSlots",
	"RequestShopGift",
	"ClaimOfflineEarnings",
	"ClaimReward",
	"TeleportHome",
	"BuyBlizzardExchangeItem",
}

export type RemoteRegistry = {
	Folder: Instance,
	Events: {
		PlayerDataSync: RemoteEvent,
		DismissTutorial: RemoteEvent,
		EventTimersSync: RemoteEvent,
		LeaderboardSync: RemoteEvent,
		ToastNotify: RemoteEvent,
		OfflineEarnings: RemoteEvent,
		TrainEnter: RemoteEvent,
		TrainLeave: RemoteEvent,
		TrainHit: RemoteEvent,
		TrainFeedback: RemoteEvent,
		TrainBoostSync: RemoteEvent,
		EnterHuntZone: RemoteEvent,
		SelectMonster: RemoteEvent,
		HuntApproved: RemoteEvent,
		HuntRejected: RemoteEvent,
		HuntPositionCorrect: RemoteEvent,
		CompleteHunt: RemoteEvent,
		AbortHunt: RemoteEvent,
		ActivateBoost: RemoteEvent,
		RareMonsterSpawned: RemoteEvent,
		RareCatchBroadcast: RemoteEvent,
	},
	Unreliable: {
		WorldVFX: UnreliableRemoteEvent,
		HuntPositionUpdate: UnreliableRemoteEvent,
	},
	Functions: {
		GetInitialState: RemoteFunction,
		BuyWeapon: RemoteFunction,
		PurchaseDeal: RemoteFunction,
		UpgradeDummy: RemoteFunction,
		RollBlizzard: RemoteFunction,
		MonsterPlotAction: RemoteFunction,
		ClaimBiomeTrail: RemoteFunction,
		QuestPassAction: RemoteFunction,
		UpdateSettings: RemoteFunction,
		RedeemCode: RemoteFunction,
		UpgradePlotSlots: RemoteFunction,
		RequestShopGift: RemoteFunction,
		ClaimOfflineEarnings: RemoteFunction,
		ClaimReward: RemoteFunction,
		TeleportHome: RemoteFunction,
		BuyBlizzardExchangeItem: RemoteFunction,
	},
}

local cached: RemoteRegistry? = nil

local function ensure(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = parent
	return inst
end

local function buildRegistry(folder: Instance, shouldWait: boolean): RemoteRegistry
	local function get(name: string): Instance
		if shouldWait then
			return folder:WaitForChild(name, 20) or error(`[Remotes] Missing remote: {name}`)
		end
		return folder:FindFirstChild(name) or error(`[Remotes] Missing remote: {name}`)
	end

	return {
		Folder = folder,
		Events = {
			PlayerDataSync = get("PlayerDataSync") :: RemoteEvent,
			DismissTutorial = get("DismissTutorial") :: RemoteEvent,
			EventTimersSync = get("EventTimersSync") :: RemoteEvent,
			LeaderboardSync = get("LeaderboardSync") :: RemoteEvent,
			ToastNotify = get("ToastNotify") :: RemoteEvent,
			OfflineEarnings = get("OfflineEarnings") :: RemoteEvent,
			TrainEnter = get("TrainEnter") :: RemoteEvent,
			TrainLeave = get("TrainLeave") :: RemoteEvent,
			TrainHit = get("TrainHit") :: RemoteEvent,
			TrainFeedback = get("TrainFeedback") :: RemoteEvent,
			TrainBoostSync = get("TrainBoostSync") :: RemoteEvent,
			EnterHuntZone = get("EnterHuntZone") :: RemoteEvent,
			SelectMonster = get("SelectMonster") :: RemoteEvent,
			HuntApproved = get("HuntApproved") :: RemoteEvent,
			HuntRejected = get("HuntRejected") :: RemoteEvent,
			HuntPositionCorrect = get("HuntPositionCorrect") :: RemoteEvent,
			CompleteHunt = get("CompleteHunt") :: RemoteEvent,
			AbortHunt = get("AbortHunt") :: RemoteEvent,
			ActivateBoost = get("ActivateBoost") :: RemoteEvent,
			RareMonsterSpawned = get("RareMonsterSpawned") :: RemoteEvent,
			RareCatchBroadcast = get("RareCatchBroadcast") :: RemoteEvent,
		},
		Unreliable = {
			WorldVFX = get("WorldVFX") :: UnreliableRemoteEvent,
			HuntPositionUpdate = get("HuntPositionUpdate") :: UnreliableRemoteEvent,
		},
		Functions = {
			GetInitialState = get("GetInitialState") :: RemoteFunction,
			BuyWeapon = get("BuyWeapon") :: RemoteFunction,
			PurchaseDeal = get("PurchaseDeal") :: RemoteFunction,
			UpgradeDummy = get("UpgradeDummy") :: RemoteFunction,
			RollBlizzard = get("RollBlizzard") :: RemoteFunction,
			MonsterPlotAction = get("MonsterPlotAction") :: RemoteFunction,
			ClaimBiomeTrail = get("ClaimBiomeTrail") :: RemoteFunction,
			QuestPassAction = get("QuestPassAction") :: RemoteFunction,
			UpdateSettings = get("UpdateSettings") :: RemoteFunction,
			RedeemCode = get("RedeemCode") :: RemoteFunction,
			UpgradePlotSlots = get("UpgradePlotSlots") :: RemoteFunction,
			RequestShopGift = get("RequestShopGift") :: RemoteFunction,
			ClaimOfflineEarnings = get("ClaimOfflineEarnings") :: RemoteFunction,
			ClaimReward = get("ClaimReward") :: RemoteFunction,
			TeleportHome = get("TeleportHome") :: RemoteFunction,
			BuyBlizzardExchangeItem = get("BuyBlizzardExchangeItem") :: RemoteFunction,
		},
	}
end

local Registry = {}

function Registry.InitServer(): RemoteRegistry
	assert(RunService:IsServer(), "Registry.InitServer must run on the server")
	if cached then
		return cached
	end
	local folder = script.Parent
	assert(folder, "Registry must be parented inside ReplicatedStorage/Remotes")

	for _, name in RELIABLE_EVENTS do
		ensure(folder, "RemoteEvent", name)
	end
	for _, name in UNRELIABLE_EVENTS do
		ensure(folder, "UnreliableRemoteEvent", name)
	end
	for _, name in REMOTE_FUNCTIONS do
		ensure(folder, "RemoteFunction", name)
	end

	local reg = buildRegistry(folder, false)
	cached = reg
	return reg
end

function Registry.WaitForClient(): RemoteRegistry
	if cached then
		return cached
	end
	local folder = script.Parent
	assert(folder, "Registry must be parented inside ReplicatedStorage/Remotes")
	local reg = buildRegistry(folder, true)
	cached = reg
	return reg
end

function Registry.Get(): RemoteRegistry
	if cached then
		return cached
	end
	if RunService:IsServer() then
		return Registry.InitServer()
	end
	return Registry.WaitForClient()
end

return Registry
