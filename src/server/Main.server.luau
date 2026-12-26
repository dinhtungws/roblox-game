--!strict

-- Single-entry Server Bootstrapper for Slash for Monster.
-- Loads all available services in deterministic order (Init -> Start).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonstersConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Monsters"))
local BalanceConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Balance"))
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))

type ServiceModule = Types.ServiceLifecycle

local SERVICE_ORDER = {
	"EmoteLockService",
	"WorldBuilderService",
	"DataService",
	"LeaderboardService",
	"EventService",
	"EconomyService",
	"PlotService",
	"TrainingService",
	"BiomeMonsterService",
	"BlizzardEventService",
	"BlizzardExchangeService",
	"HuntService",
	"IndexService",
	"QuestPassService",
	"AdminService",
}

local function bootstrap()
	local t0 = os.clock()
	-- Startup assertion: prints full biome monster value & weight table and errors if Biome N+1 min <= Biome N max
	MonstersConfig.AssertValueTable()
	print(BalanceConfig.SimulateTypicalPlayer(1.0))
	RemotesRegistry.InitServer()

	local servicesFolder = script.Parent:WaitForChild("Services")
	local loaded: { ServiceModule } = {}

	for _, name in SERVICE_ORDER do
		local mod = servicesFolder:FindFirstChild(name)
		if mod and mod:IsA("ModuleScript") then
			table.insert(loaded, require(mod) :: ServiceModule)
		end
	end

	for _, svc in loaded do
		if type(svc.Init) == "function" then
			svc:Init()
		end
	end

	for _, svc in loaded do
		if type(svc.Start) == "function" then
			task.spawn(function()
				svc:Start()
			end)
		end
	end

	print(`[FrostbladeWilds Server] Booted {#loaded} services in {math.floor((os.clock() - t0) * 1000)}ms`)
end

bootstrap()
