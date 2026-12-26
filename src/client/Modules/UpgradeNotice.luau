--!strict
local RS = game:GetService("ReplicatedStorage")
local Collection = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local UI = require(script.Parent.UITheme)
local State = require(script.Parent.Parent.Controllers.StateController)
local Training = require(script.Parent.Parent.Controllers.TrainingController)
local Weapons = require(RS.Config.Weapons)
local Dummies = require(RS.Config.Dummies)
local WeaponModels = require(RS.Shared.Voxels.VoxelWeapons)
local DummyModels = require(RS.Shared.Voxels.VoxelDummies)
local Format = require(RS.Shared.NumberFormat)
local Maid = require(RS.Shared.Maid)
local Notice = {}
local C = UI.Colors
type Offer = { key: string, name: string, price: number, tier: number?, style: string? }

local function candidates(data: State.PlayerData): { Offer }
	local items: { Offer } = {}
	local cash = data.Currencies.Cash
	local dummy = Dummies.GetNext(data.DummyTier)
	if dummy and cash >= dummy.Price then
		table.insert(items, { key = "Dummy" .. dummy.Tier, name = dummy.Name, price = dummy.Price, tier = dummy.Tier })
	end
	-- Show the strongest affordable upgrade, even if the player skipped an earlier weapon.
	for i = #Weapons.List, 1, -1 do
		local weapon = Weapons.List[i]
		if data.OwnedWeapons[weapon.Id] then
			break
		end
		if
			weapon.Currency == "Cash"
			and weapon.Price > 0
			and cash >= weapon.Price
			and data.Range >= (weapon.RequiredRange or 0)
		then
			table.insert(
				items,
				{ key = "Weapon" .. weapon.Id, name = weapon.Name, price = weapon.Price, style = weapon.VoxelStyleId }
			)
			break
		end
	end
	return items
end

local function preview(card: Frame, item: Offer)
	local view = Instance.new("ViewportFrame")
	view.Name = "Item"
	view.Position = UDim2.fromOffset(15, 78)
	view.Size = UDim2.fromOffset(92, 92)
	view.BackgroundColor3 = Color3.fromRGB(35, 141, 255)
	view.Ambient = Color3.fromRGB(200, 205, 225)
	view.Parent = card
	UI.AddCorner(view, 13)
	UI.AddStroke(view, C.NearBlack, 3, Enum.ApplyStrokeMode.Border)
	local model: Model
	if item.tier then
		local station = Instance.new("Model")
		station:SetAttribute("DummyOrigin", CFrame.identity)
		DummyModels.SetTier(station, item.tier)
		model = station:FindFirstChild("TrainingDummy") :: Model
		model.Parent = view
		station:Destroy()
	else
		model = WeaponModels.CreateWeaponModel(item.style :: string, true)
		model.Parent = view
	end
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	local direction = if item.tier then Vector3.new(0.35, 0.16, 1) else Vector3.new(0.35, 0.2, 1)
	cam.CFrame = CFrame.lookAt(cf.Position + direction.Unit * math.max(size.X, size.Y, size.Z) * 2.15, cf.Position)
		* CFrame.Angles(0, 0, if item.tier then 0 else math.rad(43))
	cam.Parent = view
	view.CurrentCamera = cam
end

local function visitDummy()
	local char = player.Character
	local index = player:GetAttribute("PlotIndex")
	if not char or not index then
		return
	end
	for _, pad in Collection:GetTagged("UpgradeDummyStation") do
		if pad:IsA("BasePart") and pad:GetAttribute("PlotIndex") == index then
			char:PivotTo(pad.CFrame * CFrame.new(0, 3.2, 2.8))
			return
		end
	end
	State.ToastReceived:Fire("Your dummy is still loading.", C.GoldLight)
end

function Notice.mount(root: Frame, maid: typeof(Maid.new()), visitShop: () -> (), responsive: UIScale)
	local seen: { [string]: boolean } = {}
	local active: Offer? = nil
	local card = Instance.new("Frame")
	card.Name = "UpgradeNotice"
	card.BackgroundColor3 = Color3.fromRGB(16, 17, 28)
	card.BackgroundTransparency = 0.12
	card.Size = UDim2.fromOffset(444, 198)
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.fromScale(0.5, 0.035)
	card.ZIndex = 32
	card.Visible = false
	card.Parent = root
	UI.AddCorner(card, 20)
	UI.AddStroke(card, C.NearBlack, 4, Enum.ApplyStrokeMode.Border)
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function resize()
		local camera = workspace.CurrentCamera
		if camera then
			scale.Scale = math.min(
				1.9,
				camera.ViewportSize.X * 0.91 / (444 * math.max(0.1, responsive.Scale)),
				math.max(1, camera.ViewportSize.Y / camera.ViewportSize.X)
			)
		end
	end
	maid:GiveTask(responsive:GetPropertyChangedSignal("Scale"):Connect(resize))
	resize()
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 68)
	header.BackgroundColor3 = C.White
	header.Parent = card
	UI.AddCorner(header, 17)
	UI.AddGradient(header, Color3.fromRGB(248, 91, 255), Color3.fromRGB(160, 47, 217), 90)
	local title = UI.Caption(header, "Title", "", 12, 11, 355, 45)
	UI.Caption(card, "Hint", "YOU CAN NOW BUY", 119, 76, 174, 23)
	local name = UI.Caption(card, "Name", "", 119, 100, 309, 36, C.BlueLight)
	name.TextXAlignment = Enum.TextXAlignment.Left
	UI.PlaceIcon(card, "cash", 32, 137, 154)
	local price = UI.Caption(card, "Price", "", 158, 137, 141, 33, C.GreenLight)
	price.TextXAlignment = Enum.TextXAlignment.Left
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = C.GoldLight
	bar.BorderSizePixel = 0
	bar.Position = UDim2.fromOffset(14, 182)
	bar.Parent = card
	UI.AddCorner(bar, 5)
	local expires = 0
	local function hide()
		active = nil
		card.Visible = false
		local view = card:FindFirstChild("Item")
		if view then
			view:Destroy()
		end
	end
	UI.CreateGlossyButton(header, {
		Name = "Close",
		Text = "X",
		Size = UDim2.fromOffset(50, 50),
		Position = UDim2.fromOffset(383, 9),
		TopColor = C.RedLight,
		BottomColor = C.RedDark,
		OnClick = hide,
	})
	UI.CreateGlossyButton(card, {
		Name = "Buy",
		Text = "BUY",
		Size = UDim2.fromOffset(116, 45),
		Position = UDim2.fromOffset(313, 131),
		TopColor = C.GreenLight,
		BottomColor = C.GreenDark,
		OnClick = function()
			local item = active
			local hunt = player:GetAttribute("HuntState")
			if not item or (hunt and hunt ~= "Idle") then
				return
			end
			hide()
			Training:StopTraining()
			if item.tier then
				visitDummy()
			else
				visitShop()
			end
		end,
	})
	local function update()
		local data = State:GetData()
		if not data then
			return
		end
		card.Position = if Training:IsTraining() then UDim2.fromScale(0.5, 0.28) else UDim2.fromScale(0.5, 0.035)
		local list = candidates(data)
		local eligible: { [string]: boolean } = {}
		for _, item in list do
			eligible[item.key] = true
		end
		for key in seen do
			if not eligible[key] then
				seen[key] = nil
			end
		end
		if active and not eligible[active.key] then
			hide()
		end
		if not State:IsHUDVisible() or State:GetActiveModal() then
			if active then
				seen[active.key] = nil
				hide()
			end
			return
		end
		if active then
			return
		end
		for _, item in list do
			if seen[item.key] then
				continue
			end
			seen[item.key] = true
			active = item
			title.Text = if item.tier then "DUMMY UPGRADE READY!" else "NEW WEAPON UNLOCKED!"
			name.Text = item.name
			price.Text = Format.Cash(item.price)
			preview(card, item)
			expires = os.clock() + 6
			card.Visible = true
			break
		end
	end
	maid:GiveTask(State.DataChanged:Connect(update))
	local nextCheck = 0
	maid:GiveTask(game:GetService("RunService").Heartbeat:Connect(function()
		local now = os.clock()
		if active then
			bar.Size = UDim2.fromOffset(416 * math.clamp((expires - now) / 6, 0, 1), 6)
			if now >= expires then
				hide()
			end
		end
		if now >= nextCheck then
			nextCheck = now + 0.25
			update()
		end
	end))
end
return Notice
