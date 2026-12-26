--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local UI = require(script.Parent.Parent.Modules.UITheme)
local Hatch = require(script.Parent.Parent.Modules.EggHatchCutscene)
local State = require(script.Parent.StateController)
local Registry = require(RS.Remotes.Registry)
local Monsters = require(RS.Shared.Voxels.MonsterFactory)
local Eggs = require(RS.Shared.Voxels.VoxelEggs)
local Maid = require(RS.Shared.Maid)
local NumberFormat = require(RS.Shared.NumberFormat)
local Weapons = require(RS.Config.Weapons)
local Species = require(RS.Config.Monsters)
local Biomes = require(RS.Config.Biomes)
local Sizes = require(RS.Config.Sizes)
local Types = require(RS.Shared.Types)
type OwnedMonster = Types.OwnedMonster
local Icons = require(RS.Config.BackpackIcons)
local Controller = { Name = "BackpackController" }
local C = UI.Colors
local busy = false

local function sellPayout(monster: OwnedMonster, cashMult: number): number
	local mult = if cashMult > 0 then cashMult else 1
	return math.floor(monster.SellValue * mult + 0.5)
end

local function dataSignature(data: Types.PlayerData, cashMult: number): string
	local parts = { tostring(#data.Monsters), tostring(math.floor(cashMult * 100 + 0.5)) }
	for _, monster in data.Monsters do
		table.insert(parts, `{monster.UID}:{monster.SellValue}:{monster.MutationId}:{monster.SizeId}`)
	end
	return table.concat(parts, "|")
end
local function button(
	parent: Instance,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	fn: () -> ()
)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.Size = UDim2.fromOffset(w, h)
	b.Position = UDim2.fromOffset(x, y)
	b.BackgroundColor3 = color
	b.Parent = parent
	UI.AddCorner(b, 11)
	UI.AddStroke(b, C.NearBlack, 3)
	if title ~= "" then
		UI.Caption(b, "Label", title, 5, 5, w - 10, h - 10)
	end
	b.Activated:Connect(fn)
	return b
end

local function equip(tool: Tool)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or busy or not State:IsHUDVisible() then
		return
	end
	if tool.Parent == char then
		hum:UnequipTools()
	elseif tool.Parent == player:FindFirstChildOfClass("Backpack") then
		hum:EquipTool(tool)
	end
	State:CloseModals()
end

local function tile(
	parent: Instance,
	tool: Tool,
	x: number,
	y: number,
	size: number,
	index: number?,
	weaponId: string?,
	monster: OwnedMonster?,
	cashMult: number?
)
	local key = tool:GetAttribute("InventoryKey")
	local mutation = tool:GetAttribute("MutationId")
	local mutId = if typeof(mutation) == "string" then Sizes.NormalizeMutation(mutation) else nil
	local mutCfg = if mutId then Sizes.GetMutation(mutId) else nil
	local data = State:GetData()
	local weapon = if weaponId then Weapons.Get(weaponId) else nil
	local isMonsterCard = monster ~= nil and index == nil
	local cardHeight = if index then size elseif isMonsterCard then 109 else size + 27
	local selected = tool.Parent == player.Character and (not weaponId or (data and data.EquippedWeaponId == weaponId))
	local card = button(parent, "", x, y, size, cardHeight, if selected then C.BlueLight else C.NavyCard, function()
		if weaponId and data and data.EquippedWeaponId ~= weaponId then
			if busy or not data.OwnedWeapons[weaponId] then
				return
			end
			busy = true
			local char = player.Character
			local ok, res = pcall(function()
				return Registry.Get().Functions.BuyWeapon:InvokeServer(weaponId)
			end)
			busy = false
			if char ~= player.Character or not State:IsHUDVisible() then
				return
			end
			if not ok or not res.Ok then
				State.ToastReceived:Fire("Could not equip weapon", C.RedLight)
				return
			end
			if tool.Parent == char then
				State:CloseModals()
				return
			end
		end
		equip(tool)
	end)
	card.ClipsDescendants = true
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		if selected then
			stroke.Color = C.GoldLight
		elseif mutId and mutId ~= "Normal" and mutCfg then
			if mutId == "Rainbow" then
				stroke.Color = C.White
				UI.AddRainbow(stroke)
			else
				stroke.Color = mutCfg.Color
			end
		else
			stroke.Color = C.NearBlack
		end
	end
	if tool:GetAttribute("SpeciesId") or string.sub(key, 1, 4) == "Egg:" then
		local vp = Instance.new("ViewportFrame")
		vp.Name = "Preview"
		if isMonsterCard then
			vp.Size = UDim2.fromOffset(size - 8, 60)
			vp.Position = UDim2.fromOffset(4, 3)
		else
			vp.Size = UDim2.fromOffset(size - 4, size - 4)
			vp.Position = UDim2.fromOffset(2, 2)
		end
		vp.BackgroundTransparency = 1
		vp.ZIndex = card.ZIndex + 1
		vp.Parent = card
		local model = if mutation
			then Monsters.Create(
				tool:GetAttribute("SpeciesId"),
				tool:GetAttribute("SizeId"),
				mutation,
				{ IncludeMutationVFX = false, IncludeTierDetail = true, AddOutline = false }
			)
			else Eggs.CreateShopEgg(string.sub(key, 5))
		if mutation then
			UI.PopulateViewportModel(vp, model, 180, 0, 1.5, false, false)
		else
			UI.PopulateViewportModel(vp, model, 30, 14, 1.65, false, false)
		end
	else
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Image = if weapon then Icons[weapon.IconKey] or "" else tool.TextureId
		icon.Size = UDim2.fromOffset(size - 6, size - 6)
		icon.Position = UDim2.fromOffset(3, 3)
		icon.Parent = card
	end
	if index then
		UI.Caption(card, "Slot", tostring(index), 2, 1, 16, 17)
	elseif isMonsterCard and monster then
		local sp = Species.Get(monster.SpeciesId)
		local nameLbl = UI.Caption(card, "Name", if sp then sp.Name else tool.Name, 4, 65, size - 8, 18)
		nameLbl.TextWrapped = false
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		local nameConstraint = Instance.new("UITextSizeConstraint")
		nameConstraint.MinTextSize = 8
		nameConstraint.MaxTextSize = 14
		nameConstraint.Parent = nameLbl

		local sellBadge = Instance.new("Frame")
		sellBadge.Name = "SellBadge"
		sellBadge.Size = UDim2.fromOffset(size - 8, 20)
		sellBadge.Position = UDim2.fromOffset(4, 85)
		sellBadge.BackgroundColor3 = Color3.fromRGB(34, 24, 8)
		sellBadge.BackgroundTransparency = 0.14
		sellBadge.BorderSizePixel = 0
		sellBadge.ZIndex = card.ZIndex + 4
		sellBadge.Parent = card
		UI.AddCorner(sellBadge, 6)
		UI.AddStroke(sellBadge, C.GoldDark, 1.5)

		local sellLbl = UI.CreateChunkyLabel(
			sellBadge,
			"SellPrice",
			"SELL " .. NumberFormat.Cash(sellPayout(monster, cashMult or 1)),
			C.GoldLight,
			C.NearBlack,
			2
		)
		sellLbl.Size = UDim2.new(1, -6, 1, -2)
		sellLbl.Position = UDim2.fromOffset(3, 1)
		sellLbl.TextWrapped = false
		sellLbl.TextTruncate = Enum.TextTruncate.AtEnd
		sellLbl.ZIndex = sellBadge.ZIndex + 1
		local sellConstraint = Instance.new("UITextSizeConstraint")
		sellConstraint.MinTextSize = 7
		sellConstraint.MaxTextSize = 13
		sellConstraint.Parent = sellLbl
	else
		UI.Caption(card, "Name", if weapon then weapon.Name else tool.Name, 3, size, size - 6, 23)
	end
	local count = tool:GetAttribute("Count")
	local tag = if count then "x" .. count elseif mutId and mutId ~= "Normal" then mutId else ""
	if tag ~= "" then
		if isMonsterCard and mutId and mutCfg then
			local pill = Instance.new("Frame")
			pill.Name = "MutationBadge"
			pill.Size = UDim2.fromOffset(size - 8, 15)
			pill.Position = UDim2.fromOffset(4, 3)
			pill.BackgroundColor3 = C.NavyDeep
			pill.BackgroundTransparency = 0.24
			pill.BorderSizePixel = 0
			pill.ZIndex = card.ZIndex + 4
			pill.Parent = card
			UI.AddCorner(pill, 5)
			local mutLbl = UI.CreateChunkyLabel(
				pill,
				"Variant",
				string.upper(tag),
				if mutId == "Rainbow" then C.White else mutCfg.Color,
				C.NearBlack,
				2
			)
			mutLbl.Size = UDim2.new(1, -4, 1, 0)
			mutLbl.Position = UDim2.fromOffset(2, 0)
			mutLbl.TextWrapped = false
			mutLbl.TextTruncate = Enum.TextTruncate.AtEnd
			mutLbl.ZIndex = pill.ZIndex + 1
			local mutConstraint = Instance.new("UITextSizeConstraint")
			mutConstraint.MinTextSize = 7
			mutConstraint.MaxTextSize = 11
			mutConstraint.Parent = mutLbl
			if mutId == "Rainbow" then
				UI.AddRainbow(mutLbl)
			end
		else
			local tagColor = if mutId and mutCfg and mutId ~= "Normal" then mutCfg.Color else C.CyanLight
			UI.Caption(card, "Variant", string.upper(tag), 1, size - 18, size - 2, 17, tagColor)
		end
	end
end

local function place(point: Vector2)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local key = tool and tool:GetAttribute("InventoryKey")
	if busy or not key or string.sub(key, 1, 4) ~= "Egg:" or Hatch.IsPlaying() or not State:IsHUDVisible() then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera or not char then
		return
	end
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 512, params)
	if not hit or hit.Normal.Y < 0.99 or not hit.Instance.Name:match("^Grass_%d+_%d+$") then
		return
	end
	busy = true
	local cleanup = Maid.new()
	local ok, err = pcall(function()
		local response = Registry.Get().Functions.MonsterPlotAction
			:InvokeServer("PlaceEgg", string.sub(key, 5), hit.Instance, hit.Position)
		if char ~= player.Character or not char or not char.Parent or not State:IsHUDVisible() or Hatch.IsPlaying() then
			return
		end
		if not response.Ok then
			State.ToastReceived:Fire(response.Message, C.GoldLight)
			return
		end
		local cam = workspace.CurrentCamera
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not cam or not hum or hum.Health <= 0 then
			return
		end
		local cf, fov, kind = cam.CFrame, cam.FieldOfView, cam.CameraType
		local gui = Instance.new("ScreenGui")
		gui.Name = "PenHatch"
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 90
		gui.ResetOnSpawn = false
		gui.Parent = player.PlayerGui
		cleanup:GiveTask(gui)
		State:SetHUDVisible(false)
		cleanup:GiveTask(function()
			cam.CameraType = kind
			cam.CFrame = cf
			cam.FieldOfView = fov
			State:SetHUDVisible(true)
		end)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local anchored = root.Anchored
			root.Anchored = true
			cleanup:GiveTask(function()
				if root.Parent then
					root.Anchored = anchored
				end
			end)
		end
		-- The server has already consumed the egg and saved the pet before this reveal.
		Hatch.Play({
			Result = response.Result,
			PenEgg = response.Result.EggName,
			SpotPosition = response.Spot,
			GroundY = response.Spot.Y,
			ParentGui = gui,
			OnCommitResult = function() end,
		})
	end)
	cleanup:DoCleaning()
	busy = false
	if not ok then
		warn(err)
	end
end

function Controller:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Inventory"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	UI.AttachResponsiveScale(gui, Vector2.new(612, 468))
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -9)
	bar.Parent = gui
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(572, 410)
	panel.BackgroundColor3 = C.NavyBody
	panel.Visible = false
	panel.Parent = gui
	UI.AddCorner(panel, 18)
	UI.AddStroke(panel, C.NearBlack, 4)
	local chosen, page = 1, 1
	local filters: { string } = { "All", "All", "All" }
	local options: { { string } } = { {}, { "All" }, { "All" } }
	for _, mutation in Sizes.Mutations do
		table.insert(options[1], mutation.Id)
	end
	table.sort(options[1])
	table.insert(options[1], 1, "All")
	for _, size in Sizes.List do
		table.insert(options[2], size.Id)
	end
	for _, biome in Biomes.List do
		table.insert(options[3], biome.Name)
	end
	table.insert(options[3], "Mystery")
	local slots: { Tool } = {}
	local function toggle()
		State:ToggleModal("Backpack")
	end
	local function draw()
		local modal = State:GetActiveModal()
		gui.Enabled = State:IsHUDVisible() and (modal == nil or modal == "Backpack")
		local opening = not panel.Visible and modal == "Backpack"
		panel.Visible = modal == "Backpack"
		bar.Visible = modal == nil
		bar:ClearAllChildren()
		for _, child in panel:GetChildren() do
			if child.Name ~= "ModalPopScale" and not child:IsA("UICorner") and not child:IsA("UIStroke") then
				child:Destroy()
			end
		end
		if opening then
			UI.AnimateModalOpen(panel)
		end
		if not gui.Enabled then
			return
		end
		local tools: { [string]: Tool } = {}
		for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
			if container then
				for _, child in container:GetChildren() do
					local key = child:GetAttribute("InventoryKey")
					if key and child:IsA("Tool") then
						tools[key] = child
					end
				end
			end
		end
		local data = State:GetData()
		local pets: { Tool } = {}
		local eggs: { Tool } = {}
		if data then
			for _, a in data.Monsters do
				local pet = tools["Monster:" .. a.UID]
				if pet then
					table.insert(pets, pet)
				end
			end
		end
		local held: Tool? = nil
		for key, tool in tools do
			if tool.Parent == player.Character then
				held = tool
			end
			if string.sub(key, 1, 4) == "Egg:" then
				table.insert(eggs, tool)
			end
		end
		table.sort(eggs, function(a, b)
			return a.Name < b.Name
		end)
		local weapon = tools["Weapon:Selected"]
		local owned: { string } = {}
		if chosen == 2 and panel.Visible and data and weapon then
			for id, unlocked in data.OwnedWeapons do
				if unlocked and Weapons.Get(id) then
					table.insert(owned, id)
				end
			end
			table.sort(owned, function(a, b)
				return Weapons.GetOrDefault(a).Order < Weapons.GetOrDefault(b).Order
			end)
		end
		slots = {}
		if weapon then
			table.insert(slots, weapon)
		end
		for _, list in { eggs, pets } do
			for _, tool in list do
				if #slots < 5 then
					table.insert(slots, tool)
				end
			end
		end
		if held and not table.find(slots, held) then
			slots[5] = held
		end
		if bar.Visible then
			bar.Size = UDim2.fromOffset(#slots * 64 + 75, 56)
			for i, tool in slots do
				tile(bar, tool, (i - 1) * 64, 0, 56, i)
			end
			button(bar, "BAG", #slots * 64, 0, 75, 56, C.GoldDark, toggle)
			return
		end
		for i, name in { "Monsters", "Weapon", "Eggs" } do
			button(
				panel,
				name,
				14 + (i - 1) * 168,
				14,
				158,
				44,
				if i == chosen then C.BlueLight else C.NavyCard,
				function()
					chosen = i
					page = 1
					draw()
				end
			)
		end
		button(panel, "X", 515, 14, 44, 44, C.RedLight, toggle)
		local records: { [Tool]: OwnedMonster } = {}
		local cashMult = State:GetMultipliers().Cash
		if chosen == 1 and data then
			local traits: { [Tool]: { string } } = {}
			for _, monster in data.Monsters do
				local tool = tools["Monster:" .. monster.UID]
				if tool then
					local species = Species.Get(monster.SpeciesId)
					local biome = if species then Biomes.Get(species.BiomeId) else nil
					local group = if Species.IsMystery(monster.SpeciesId)
						then "Mystery"
						elseif biome then biome.Name
						else "Unknown"
					local values = { monster.MutationId, monster.SizeId, group }
					traits[tool] = values
					records[tool] = monster
				end
			end
			for j, label in { "Mutation", "Size", "Biome" } do
				local choices = options[j]
				local current = table.find(choices, filters[j]) or 1
				filters[j] = choices[current]
				button(
					panel,
					label .. " · " .. filters[j],
					14 + (j - 1) * 184,
					68,
					176,
					44,
					if current == 1 then C.NavyCard else C.BlueLight,
					function()
						filters[j] = choices[current % #choices + 1]
						page = 1
						draw()
					end
				)
			end
			pets = {}
			for tool, values in traits do
				local matches = true
				for j, value in values do
					if filters[j] ~= "All" and filters[j] ~= value then
						matches = false
						break
					end
				end
				if matches then
					table.insert(pets, tool)
				end
			end
			table.sort(pets, function(a, b)
				local left, right = records[a], records[b]
				return if left.SellValue == right.SellValue
					then left.UID < right.UID
					else left.SellValue > right.SellValue
			end)
		end
		local list = if chosen == 1 then pets else eggs
		local count = if chosen == 2 then #owned else #list
		local pages = math.max(1, math.ceil(count / 10))
		page = math.min(page, pages)
		for i = 0, 9 do
			local offset = (page - 1) * 10 + i + 1
			local id = owned[offset]
			local tool = if chosen == 2 then (if id then weapon else nil) else list[offset]
			if tool then
				if chosen == 1 then
					tile(
						panel,
						tool,
						18 + i % 5 * 110,
						119 + math.floor(i / 5) * 115,
						98,
						nil,
						id,
						records[tool],
						cashMult
					)
				else
					tile(panel, tool, 15 + i % 5 * 110, 72 + math.floor(i / 5) * 137, 100, nil, id)
				end
			end
		end
		if count == 0 then
			UI.Caption(panel, "Empty", if chosen == 1 then "No matching monsters" else "No items yet", 50, 179, 472, 35)
		end
		UI.Caption(panel, "Page", tostring(page) .. " / " .. pages, 210, 353, 152, 36)
		if page > 1 then
			button(panel, "PREV", 16, 351, 120, 42, C.BlueDark, function()
				page -= 1
				draw()
			end)
		end
		if page < pages then
			button(panel, "NEXT", 436, 351, 120, 42, C.BlueDark, function()
				page += 1
				draw()
			end)
		end
	end
	local queued = false
	local function schedule()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			draw()
		end)
	end
	local connections = Maid.new()
	local watched = Maid.new()
	local function watchTools()
		watched:DoCleaning()
		for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
			if container then
				for _, tool in container:GetChildren() do
					if tool:IsA("Tool") then
						watched:Connect(tool:GetAttributeChangedSignal("Count"), schedule)
						watched:Connect(tool:GetPropertyChangedSignal("TextureId"), schedule)
					end
				end
			end
		end
		schedule()
	end
	local function bind()
		connections:DoCleaning()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
			if container then
				connections:Connect(container.ChildAdded, watchTools)
				connections:Connect(container.ChildRemoved, watchTools)
			end
		end
		watchTools()
	end
	player.CharacterAdded:Connect(bind)
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			bind()
		end
	end)
	State.ModalChanged:Connect(schedule)
	State.HUDVisibilityChanged:Connect(schedule)
	local lastSignature = ""
	State.DataChanged:Connect(function(data, mults)
		local sig = dataSignature(data, mults.Cash)
		if lastSignature ~= sig then
			lastSignature = sig
			schedule()
		end
	end)
	Input.TouchTap:Connect(function(points, processed)
		if not processed and gui.Enabled and bar.Visible and #points == 1 then
			place(points[1])
		end
	end)
	Input.InputBegan:Connect(function(input, processed)
		if processed or not gui.Enabled or busy then
			return
		end
		if input.KeyCode == Enum.KeyCode.Backquote then
			toggle()
		elseif bar.Visible and input.UserInputType == Enum.UserInputType.MouseButton1 then
			place(Input:GetMouseLocation())
		elseif bar.Visible then
			local tool = slots[input.KeyCode.Value - Enum.KeyCode.One.Value + 1]
			if tool then
				equip(tool)
			end
		end
	end)
	bind()
end
return Controller
