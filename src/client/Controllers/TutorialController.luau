--!strict
local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local State = require(script.Parent.StateController)
local Theme = require(script.Parent.Parent.Modules.UITheme)
local Registry = require(storage.Remotes.Registry)
local Maid = require(storage.Shared.Maid)
local Weapons = require(storage.Config.Weapons)
local Balance = require(storage.Config.Balance)
local Format = require(storage.Shared.NumberFormat)
local Tutorial = { Name = "TutorialController" }

function Tutorial:Start()
	local player = Players.LocalPlayer
	local vi = player.LocaleId:sub(1, 2) == "vi"
	local maid = Maid.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FirstHuntGuide"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 15
	gui.Parent = player:WaitForChild("PlayerGui")
	maid:GiveTask(gui)

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.fromScale(0.5, 0.16)
	card.Size = UDim2.fromScale(0.88, 0.15)
	card.BackgroundColor3 = Theme.Colors.NavyBody
	card.Parent = gui
	local bounds = Instance.new("UISizeConstraint")
	bounds.MinSize = Vector2.new(0, 74)
	bounds.MaxSize = Vector2.new(460, 104)
	bounds.Parent = card
	Theme.AddCorner(card, 14)
	Theme.AddStroke(card, Theme.Colors.GoldLight, 2, Enum.ApplyStrokeMode.Border)
	local title = Theme.CreateChunkyLabel(card, "Step", "", Theme.Colors.GoldLight)
	title.Size = UDim2.fromScale(0.68, 0.26)
	title.Position = UDim2.fromScale(0.035, 0.08)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local body = Theme.CreateChunkyLabel(card, "Hint", "")
	body.Size = UDim2.fromScale(0.68, 0.53)
	body.Position = UDim2.fromScale(0.035, 0.39)
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	local closed = false
	local function dismiss()
		if closed then
			return
		end
		closed = true
		Registry.Get().Events.DismissTutorial:FireServer()
		maid:Destroy()
	end
	local button = Theme.CreateGlossyButton(card, {
		Name = "Skip",
		Text = if vi then "BỎ QUA" else "SKIP",
		Position = UDim2.fromScale(0.74, 0.21),
		Size = UDim2.fromScale(0.23, 0.58),
		TopColor = Color3.fromRGB(75, 160, 246),
		BottomColor = Color3.fromRGB(33, 75, 160),
		OnClick = dismiss,
	})
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(54, 42)
	limit.MaxSize = Vector2.new(110, 62)
	limit.Parent = button

	local function refresh()
		local data = State:GetData()
		if closed or not data then
			return
		end
		if data.TutorialDone then
			closed = true
			maid:Destroy()
			return
		end
		gui.Enabled = State:IsHUDVisible() and State:GetActiveModal() == nil
		local hits = data.Stats.TotalTrainedHits
		if hits < 5 then
			title.Text = if vi then `1/4 • Tập vũ khí {hits}/5` else `1/4 • Train {hits}/5`
			body.Text = if vi
				then "Đứng trên bệ cạnh hình nộm ở nhà. Nhấn x2 để tăng Range nhanh hơn."
				else "Stand on the pad by your dummy at home. Tap x2 for more Range."
		elseif data.Stats.TotalHunts == 0 then
			title.Text = if vi then "2/4 • Săn thú" else "2/4 • First hunt"
			body.Text = if vi
				then "Rời bệ bằng LEAVE. Đến vạch cam ở mép vực rồi chọn một con thú."
				else "Press LEAVE. Walk to the orange cliff edge and tap a monster."
		elseif data.DummyTier < 2 then
			local price = Format.Cash(Balance.GetDummyCost(2))
			title.Text = if vi then "3/4 • Nâng hình nộm" else "3/4 • Upgrade your dummy"
			body.Text = if vi
				then `Thú ở nhà tự kiếm tiền. Dùng {price} mua UPGRADE DUMMY tại bệ tập.`
				else `Monsters on your plot earn cash. Spend {price} on UPGRADE DUMMY at the pad.`
		elseif not data.OwnedWeapons[Weapons.List[2].Id] then
			local price = Format.Cash(Balance.GetWeaponCost(2))
			title.Text = if vi then "4/4 • Mua vũ khí" else "4/4 • Buy a weapon"
			body.Text = if vi
				then `Chọn WEAPONS và mua {Weapons.List[2].Name} ({price}) để tăng may mắn khi săn.`
				else `Open WEAPONS and buy {Weapons.List[2].Name} ({price}) for better hunting luck.`
		else
			local target = Format.Abbreviate(Balance.GetBiomeUnlockRange(2))
			State.ToastReceived:Fire(
				if vi
					then `Hoàn thành! Mở Desert Canyon ở {target} Range.`
					else `Guide complete! Reach {target} Range for Desert Canyon.`,
				Theme.Colors.GoldLight
			)
			dismiss()
		end
	end
	maid:GiveTask(State.DataChanged:Connect(refresh))
	maid:GiveTask(State.ModalChanged:Connect(refresh))
	maid:GiveTask(State.HUDVisibilityChanged:Connect(refresh))
	refresh()
end

return Tutorial
