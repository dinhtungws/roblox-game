--!strict

-- Single-entry Client Bootstrapper for Slash for Monster.
-- Waits for ReplicatedStorage/Remotes, then runs Init -> Start in deterministic order.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

type ControllerModule = Types.ServiceLifecycle

local CONTROLLER_ORDER = {
	"LoadingController",
	"AudioController",
	"StateController",
	"CharacterAnimationController",
	"VFXController",
	"LightingController",
	"BlizzardController",
	"WeaponAuraController",
	"MonsterAnimatorController",
	"MarketGreetingController",
	"HeldMonsterCardController",
	"HUDController",
	"TutorialController",
	"PlotUIController",
	"SocialUIController",
	"TrainingController",
	"HuntCutsceneController",
	"RobuxShopUIController",
	"ShopUIController",
	"BlizzardExchangeUIController",
	"IndexUIController",
	"PassUIController",
	"BackpackController",
	"SettingsUIController",
}

local function bootstrap()
	local t0 = os.clock()
	RemotesRegistry.WaitForClient()

	local controllersFolder = script.Parent:WaitForChild("Controllers")
	local loaded: { ControllerModule } = {}

	for _, name in CONTROLLER_ORDER do
		local mod = controllersFolder:FindFirstChild(name)
		if mod and mod:IsA("ModuleScript") then
			table.insert(loaded, require(mod) :: ControllerModule)
		end
	end

	for _, ctrl in loaded do
		if type(ctrl.Init) == "function" then
			ctrl:Init()
		end
	end

	for _, ctrl in loaded do
		if type(ctrl.Start) == "function" then
			task.spawn(function()
				ctrl:Start()
			end)
		end
	end

	print(`[FrostbladeWilds Client] Booted {#loaded} controllers in {math.floor((os.clock() - t0) * 1000)}ms`)
end

bootstrap()
