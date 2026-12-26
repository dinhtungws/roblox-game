--!strict

-- EmoteLockService (Server-Side Emote Disabler):
--   - Disables TextChatService /e and /emote commands (RBXEmoteCommand + any /e or /emote alias)
--   - Blocks Legacy Chat /e and /emote commands via ChatService ProcessCommandsFunction (when LegacyChatService is active)
--   - Strips all equipped & available emotes from each spawned character's HumanoidDescription so
--     Humanoid:PlayEmote() cannot trigger any emote
--   - Gameplay remains 100% independent of client animation state

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require(Shared:WaitForChild("Maid"))

local EmoteLockService = {
	Name = "EmoteLockService",
}

local serviceMaid = Maid.new()

local function isEmoteAlias(alias: string): boolean
	local lower = string.lower(alias)
	return lower == "/e" or lower == "/emote"
end

local function disableTextChatEmoteCommands()
	local function handleCmd(inst: Instance)
		if inst:IsA("TextChatCommand") then
			if
				inst.Name == "RBXEmoteCommand"
				or isEmoteAlias(inst.PrimaryAlias)
				or isEmoteAlias(inst.SecondaryAlias)
			then
				pcall(function()
					inst.Enabled = false
				end)
			end
		end
	end

	local folder = TextChatService:FindFirstChild("TextChatCommands")
	if folder then
		for _, child in folder:GetChildren() do
			handleCmd(child)
		end
		serviceMaid:Connect(folder.ChildAdded, handleCmd)
	else
		serviceMaid:Connect(TextChatService.ChildAdded, function(child: Instance)
			if child.Name == "TextChatCommands" then
				for _, c in child:GetChildren() do
					handleCmd(c)
				end
				serviceMaid:Connect(child.ChildAdded, handleCmd)
			end
		end)
	end
end

local function blockLegacyChatEmotes()
	task.spawn(function()
		local runner = ServerScriptService:WaitForChild("ChatServiceRunner", 8)
		if not runner then
			return
		end
		local chatServiceMod = runner:FindFirstChild("ChatService")
		if not (chatServiceMod and chatServiceMod:IsA("ModuleScript")) then
			return
		end
		local ok, chatService = pcall(require, chatServiceMod)
		if not ok or type(chatService) ~= "table" or type(chatService.RegisterProcessCommandsFunction) ~= "function" then
			return
		end
		pcall(function()
			chatService:RegisterProcessCommandsFunction("BlockEmoteCommands", function(_speakerName: string, message: string, _channelName: string)
				local trimmed = string.lower(string.match(message, "^%s*(.-)%s*$") or "")
				if
					trimmed == "/e"
					or string.sub(trimmed, 1, 3) == "/e "
					or trimmed == "/emote"
					or string.sub(trimmed, 1, 7) == "/emote "
				then
					return true -- Swallow legacy /e and /emote commands silently
				end
				return false
			end)
		end)
	end)
end

local function stripCharacterEmotes(char: Model)
	task.defer(function()
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
		if not (hum and hum:IsA("Humanoid")) then
			return
		end
		pcall(function()
			local desc = hum:GetAppliedDescription()
			if desc then
				desc:SetEmotes({})
				desc:SetEquippedEmotes({})
				hum:ApplyDescription(desc)
			end
		end)
	end)
end

local function bindPlayer(player: Player)
	if player.Character then
		stripCharacterEmotes(player.Character)
	end
	serviceMaid:Connect(player.CharacterAdded, stripCharacterEmotes)
end

function EmoteLockService:Init()
	pcall(function()
		StarterPlayer.UserEmotesEnabled = false
	end)
	disableTextChatEmoteCommands()
	blockLegacyChatEmotes()
end

function EmoteLockService:Start()
	for _, plr in Players:GetPlayers() do
		bindPlayer(plr)
	end
	serviceMaid:Connect(Players.PlayerAdded, bindPlayer)
end

return EmoteLockService
