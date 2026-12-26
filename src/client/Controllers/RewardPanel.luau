--!strict
local RS = game:GetService("ReplicatedStorage")
local R = require(RS.Config.Rewards)
local Registry = require(RS.Remotes.Registry)
local Format = require(RS.Shared.NumberFormat)
local Theme = require(script.Parent.Parent.Modules.UITheme)
local State = require(script.Parent.StateController)
local Audio = require(script.Parent.AudioController)
local rgb = Color3.fromRGB
local function label(
	parent: GuiObject,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3
): TextLabel
	local l = Theme.CreateChunkyLabel(parent, "Caption", value, color, Theme.Colors.NearBlack, 2)
	l.Size = UDim2.fromOffset(w, h)
	l.Position = UDim2.fromOffset(x, y)
	l.ZIndex = parent.ZIndex + 3
	return l
end

return function(gui: ScreenGui, button: TextButton, maid: any, toast: (string, Color3?) -> ())
	local panel = Theme.CreateStyledPanel(gui, {
		Name = "Rewards",
		Title = "REWARDS",
		Theme = "Purple",
		Size = UDim2.fromOffset(720, 430),
		ZIndex = 45,
		OnClose = function()
			State:CloseModals()
		end,
	})
	local body = panel.Body
	local badge = label(button, "!", 63, -6, 26, 26, Theme.Colors.White)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = rgb(255, 51, 74)
	badge.ZIndex = 8
	Theme.AddCorner(badge, 16)
	Theme.AddStroke(badge, Theme.Colors.NearBlack, 2, Enum.ApplyStrokeMode.Border)
	Theme.PlaceIcon(panel.Header, "gems", 36, 32, 30)
	local balance = label(panel.Header, "", 56, 16, 146, 28, Theme.Colors.White)
	balance.TextXAlignment = Enum.TextXAlignment.Left
	local timer = label(body, "", 385, 6, 298, 24, Theme.Colors.GoldLight)
	local elapsed = label(body, "", 385, 180, 298, 24, Theme.Colors.GoldLight)
	local busy = false
	local updates: { (R.Progress, number, number, number) -> () } = {}
	local function row(kind: string, icon: string, amounts: { number }, y: number)
		local daily = kind == "Daily"
		Theme.PlaceIcon(body, icon, 36, 22, y + 18)
		label(body, if daily then "DAILY REWARD" else "ONLINE REWARD", 46, y + 5, 202, 26, Theme.Colors.White)
		local list = Instance.new("Frame")
		list.Name = kind .. "Row"
		list.BackgroundTransparency = 1
		list.Size = UDim2.new(1, 0, 0, 116)
		list.Position = UDim2.fromOffset(0, y + 44)
		list.Parent = body
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(1 / #amounts, -10, 1, 0)
		grid.CellPadding = UDim2.fromOffset(10, 0)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = list
		for i, amount in amounts do
			local card = Instance.new("TextButton")
			card.Name = kind .. i
			card.LayoutOrder = i
			card.Text = ""
			card.AutoButtonColor = false
			card.Parent = list
			Theme.AddCorner(card, 12)
			Theme.AddGradient(card, Color3.new(1, 1, 1), rgb(149, 146, 208), 90)
			local edge = Theme.AddStroke(card, Theme.Colors.NearBlack, 3, Enum.ApplyStrokeMode.Border)
			Theme.AttachButtonFeedback(card, nil, 1.04, 0.95)
			local x = math.floor(348 / #amounts - 5)
			label(card, if daily then `DAY {i}` else `{R.Minutes[i]} MIN`, 0, 6, x * 2, 19, Theme.Colors.White)
			Theme.PlaceIcon(card, "gems", 34, x, 44)
			label(card, `+{amount}`, 0, 61, x * 2, 23, Theme.Colors.GoldLight)
			local status = label(card, "", 4, 88, x * 2 - 8, 22, Theme.Colors.White)
			local ready = false
			local day = -1
			table.insert(updates, function(p: R.Progress, today: number, seconds: number, count: number)
				day = today
				local taken = if daily then i < p.NextDay or (p.NextDay == 1 and p.LastDay == day) else i <= count
				local left = if daily then 0 else R.Minutes[i] * 60 - seconds
				ready = if daily then p.LastDay < day and i == p.NextDay else i == count + 1 and left <= 0
				card.BackgroundColor3 = if ready
					then rgb(55, 225, 123)
					elseif taken then rgb(59, 76, 105)
					elseif i == #amounts then rgb(174, 92, 240)
					else rgb(63, 143, 232)
				edge.Color = if ready then Theme.Colors.GoldLight else Theme.Colors.NearBlack
				status.Text = if taken
					then "CLAIMED"
					elseif ready then "CLAIM"
					elseif not daily and i == count + 1 then Format.TimerMMSS(left)
					else "LOCKED"
			end)
			card.Activated:Connect(function()
				if busy or not ready then
					return
				end
				busy = true
				local ok, result = pcall(function()
					return Registry.Get().Functions.ClaimReward:InvokeServer(kind, i, day)
				end)
				if ok and typeof(result) == "number" and result > 0 then
					Audio:Play2D("RewardFanfare", 1, 0.55)
					toast(`+{result} Gems`, Theme.Colors.GoldLight)
				else
					toast("Reward unavailable. Try again.", Theme.Colors.RedLight)
				end
				task.wait(0.22)
				busy = false
			end)
		end
	end
	row("Daily", "deal", R.Daily, 0)
	row("Online", "event_pass", R.Online, 174)
	local function refresh()
		local data = State:GetData()
		if not data or not data.Rewards then
			badge.Visible = false
			return
		end
		local p = data.Rewards
		local now = math.floor(workspace:GetServerTimeNow())
		local seconds, count = R.online(p, now)
		local today = R.day(now)
		badge.Visible = p.LastDay < today or (count < #R.Minutes and seconds >= R.Minutes[count + 1] * 60)
		if not panel.Root.Visible then
			return
		end
		balance.Text = Format.Abbreviate(data.Currencies.Gems) .. " Gems"
		timer.Text = "Resets in " .. Format.TimerHHMMSS(86400 - now % 86400)
		elapsed.Text = "Played today  " .. Format.TimerHHMMSS(seconds)
		for _, update in updates do
			update(p, today, seconds, count)
		end
	end
	maid:GiveTask(State.ModalChanged:Connect(function(name: string?)
		panel.Root.Visible = name == "Rewards"
		if panel.Root.Visible then
			refresh()
			Theme.AnimateModalOpen(panel.Root)
		end
	end))
	maid:GiveTask(State.DataChanged:Connect(refresh))
	task.spawn(function()
		while gui.Parent do
			refresh()
			task.wait(1)
		end
	end)
end
