--!strict
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Config = Storage:WaitForChild("Config")
local Biomes = require(Config:WaitForChild("Biomes"))
local Weapons = require(Config:WaitForChild("Weapons"))
local Balance = require(Config:WaitForChild("Balance"))
local Data = require(script.Parent:WaitForChild("DataService"))
local Economy = require(script.Parent:WaitForChild("EconomyService"))

local ADMIN_ID = 11305868152
local AdminService = {}
local nextRequest = 0
local saving: { [Player]: boolean } = {}
local resave: { [Player]: boolean } = {}

local function flushSave(target: Player, actor: Player)
	if saving[target] then
		resave[target] = true
		return
	end
	saving[target] = true
	task.spawn(function()
		repeat
			resave[target] = nil
			local ok, saved = pcall(Data.SavePurchase, Data, target)
			if (not ok or not saved) and actor.Parent == Players and target.Parent == Players then
				Data:Toast(
					actor,
					"Đã áp dụng cho @" .. target.Name .. ", chưa xác nhận lưu. Đừng cộng lại."
				)
			end
		until not resave[target] or target.Parent ~= Players
		saving[target] = nil
		resave[target] = nil
	end)
end

local function invoke(actor: Player, action: unknown, id: unknown, arg: unknown): string
	if actor.UserId ~= ADMIN_ID or actor.Parent ~= Players then
		return "Không có quyền."
	end
	local now = os.clock()
	if now < nextRequest then
		return "Thao tác quá nhanh, thử lại ngay."
	end
	nextRequest = now + 0.25
	if
		typeof(action) ~= "string"
		or #action > 20
		or typeof(arg) ~= "string"
		or #arg > 64
		or typeof(id) ~= "number"
		or not (id > 0 and id <= 9007199254740991 and id % 1 == 0)
	then
		return "Yêu cầu không hợp lệ."
	end
	local target = Players:GetPlayerByUserId(id)
	if not target or target.Parent ~= Players then
		return "Người chơi đã rời máy chủ."
	end
	local p = Data:GetProfile(target)
	if not p then
		return "Hồ sơ chưa tải xong."
	end
	local amount = action == "Cash"
		or action == "Range"
		or action == "Gems"
		or action == "BlizzardGems"
		or action == "LuckyHunt"
	if amount then
		local n = tonumber(arg)
		if not string.match(arg, "^%d+$") or not n or n < 1 or n > 1000000000 then
			return "Nhập số nguyên từ 1 đến 1 tỷ."
		end
		if action == "LuckyHunt" then
			p.LuckyHunts.Charges += n
		elseif action == "Cash" then
			p.Currencies.Cash += n
		elseif action == "Range" then
			p.Range += n
		elseif action == "Gems" then
			p.Currencies.Gems += n
		else
			p.Currencies.BlizzardGems += n
		end
	elseif action == "Pass" then
		if not Economy:GrantPass(target, arg, actor) then
			return "Pass không hợp lệ."
		end
	elseif arg ~= "" then
		return "Tham số không hợp lệ."
	elseif action == "Biomes" then
		for _, biome in Biomes.List do
			p.Range = math.max(p.Range, biome.FullRange)
		end
	elseif action == "Weapons" then
		for weaponId in Weapons.ById do
			p.OwnedWeapons[weaponId] = true
		end
	elseif action == "Slots" then
		p.PlotSlots = Balance.PlotSlots.MAX_SLOTS
	elseif action == "Premium" then
		p.EventPass.IsPremium = true
	elseif action == "MysteryOn" or action == "MysteryOnce" or action == "MysteryOff" then
		target:SetAttribute("AdminMystery", if action == "MysteryOff" then nil else action)
		print("[Admin]", actor.UserId, action, id)
		return "Đã áp dụng ngay cho @" .. target.Name
	elseif action == "Kick" and target ~= actor then
		print("[Admin]", actor.UserId, action, id)
		target:Kick("Admin đã mời bạn ra khỏi máy chủ.")
		return "Đã mời @" .. target.Name .. " ra."
	else
		return "Lệnh không hợp lệ hoặc bạn đã chọn chính mình."
	end
	print("[Admin]", actor.UserId, action, id, arg)
	if action ~= "Pass" then
		Data:MarkDirty(target)
		Data:SyncPlayer(target, action == "LuckyHunt")
		Data:Toast(target, "Admin • " .. action .. (if amount then " +" .. arg else ""))
	end
	if action == "Range" or action == "Biomes" or action == "Pass" or action == "Slots" then
		Data:BroadcastLeaderboard()
	end
	flushSave(target, actor)
	return "Đã áp dụng ngay cho @" .. target.Name
end

function AdminService:Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		saving[player] = nil
		resave[player] = nil
	end)
	local remote = Instance.new("RemoteFunction")
	remote.Name = "AdminAction"
	remote.OnServerInvoke = invoke
	remote.Parent = Storage
end
return AdminService
