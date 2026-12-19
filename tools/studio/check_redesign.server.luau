if not game:GetService("RunService"):IsStudio() then
	return
end
local service = require(game.ServerScriptService.Services.EconomyService)
local test = Instance.new("RemoteFunction")
test.Name = "ArmoryPlaytest"
test.OnServerInvoke = function(player, id)
	if id == "" then
		service:UnequipWeapon(player)
		return true
	end
	if require(game.ReplicatedStorage.Config.Weapons).Get(id) then
		service:AttachEquippedWeapon(player, id)
		return player.Character:GetAttribute("EquippedWeaponId") == id
	end
	return false
end
test.Parent = game.ReplicatedStorage
