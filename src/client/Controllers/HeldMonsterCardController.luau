--!strict

-- HeldMonsterCardController:
--   - Renders a compact, cartoon-voxel BillboardGui info card above any player holding a monster.
--   - Reads strictly server-authoritative Attributes set on the player's Character by EconomyService:
--       HeldItemKind, HeldMonsterName, HeldMonsterRarity, HeldMonsterSizeId,
--       HeldMonsterMutationId, HeldMonsterIncome
--   - Stacks cleanly above PlayerLobbyOverhead (Y = 5.25 vs 2.7) so there is zero overlap.
--   - Scales smoothly with distance, MaxDistance = 60 studs, fades in/out on equip/unequip.
--   - Respects Settings toggle "View Others' Monsters" live.
--   - Pools & reuses BillboardGui instances for zero-churn performance.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))

local HeldMonsterCardController = {
	Name = "HeldMonsterCardController",
}

type CardEntry = {
	Billboard: BillboardGui,
	Root: Frame,
	Shadow: Frame,
	Card: Frame,
	CardStroke: UIStroke,
	Gloss: Frame,
	Scale: UIScale,
	TitleLbl: TextLabel,
	TitleRainbowGrad: UIGradient,
	RarityLbl: TextLabel,
	DotLbl: TextLabel,
	SizeLbl: TextLabel,
	IncomeLbl: TextLabel,
	FadeGen: number,
}

local localPlayer = Players.LocalPlayer
local serviceMaid = Maid.new()

local MAX_DISTANCE = 60
local CARD_OFFSET_Y = 5.25 -- Stacked cleanly above PlayerLobbyOverhead (at Y = 2.7)
local FADE_IN_TIME = 0.20
local FADE_OUT_TIME = 0.16

local cardPool: { CardEntry } = {}
local activeCardsByUserId: { [number]: CardEntry } = {}
local playerMaids: { [number]: Maid.Maid } = {}
local viewOthersMonsters = true

local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 86, 128)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 214, 72)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(74, 242, 152)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(68, 206, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(212, 108, 255)),
})

local function createCardEntry(): CardEntry
	local bb = Instance.new("BillboardGui")
	bb.Name = "HeldMonsterInfoCard"
	bb.Size = UDim2.fromScale(5.8, 2.25)
	bb.StudsOffsetWorldSpace = Vector3.new(0, CARD_OFFSET_Y, 0)
	bb.MaxDistance = MAX_DISTANCE
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ClipsDescendants = false
	bb.ResetOnSpawn = false
	bb.Enabled = false

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = bb

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 0.85
	uiScale.Parent = root

	-- Fake drop shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.fromScale(0.96, 0.90)
	shadow.Position = UDim2.new(0.5, 0, 0.5, 4)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	shadow.BackgroundTransparency = 0.6
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	shadow.Parent = root
	UITheme.AddCorner(shadow, 12)

	-- Main compact card body (#12162B)
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.fromScale(0.96, 0.90)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3 = UITheme.Colors.NavyDeep
	card.BackgroundTransparency = 0.06
	card.BorderSizePixel = 0
	card.ZIndex = 2
	card.Parent = root
	UITheme.AddCorner(card, 12)
	local cardStroke = UITheme.AddStroke(card, UITheme.Colors.GoldLight, 3, Enum.ApplyStrokeMode.Border)

	-- Top 40% inner gloss highlight strip
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Size = UDim2.fromScale(0.94, 0.38)
	gloss.Position = UDim2.fromScale(0.5, 0.05)
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.85
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 3
	gloss.Parent = card
	UITheme.AddCorner(gloss, 9)

	-- Row 1: Mutation + Monster Name
	local titleLbl =
		UITheme.CreateChunkyLabel(card, "Title", "MONSTER", UITheme.Colors.White, UITheme.Colors.NearBlack, 2.5)
	titleLbl.Size = UDim2.fromScale(0.92, 0.34)
	titleLbl.Position = UDim2.fromScale(0.5, 0.08)
	titleLbl.AnchorPoint = Vector2.new(0.5, 0)
	titleLbl.ZIndex = 4

	local rainbowGrad = Instance.new("UIGradient")
	rainbowGrad.Color = RAINBOW_SEQ
	rainbowGrad.Enabled = false
	rainbowGrad.Parent = titleLbl

	-- Row 2: Rarity • Size Tier
	local midRow = Instance.new("Frame")
	midRow.Name = "MidRow"
	midRow.Size = UDim2.fromScale(0.92, 0.26)
	midRow.Position = UDim2.fromScale(0.5, 0.43)
	midRow.AnchorPoint = Vector2.new(0.5, 0)
	midRow.BackgroundTransparency = 1
	midRow.ZIndex = 4
	midRow.Parent = card

	local midLayout = Instance.new("UIListLayout")
	midLayout.FillDirection = Enum.FillDirection.Horizontal
	midLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	midLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	midLayout.Padding = UDim.new(0.03, 0)
	midLayout.SortOrder = Enum.SortOrder.LayoutOrder
	midLayout.Parent = midRow

	local rarityLbl =
		UITheme.CreateChunkyLabel(midRow, "Rarity", "COMMON", UITheme.Colors.White, UITheme.Colors.NearBlack, 2.2)
	rarityLbl.LayoutOrder = 1
	rarityLbl.Size = UDim2.fromScale(0.44, 1)
	rarityLbl.TextXAlignment = Enum.TextXAlignment.Right
	rarityLbl.ZIndex = 4

	local dotLbl =
		UITheme.CreateChunkyLabel(midRow, "Dot", "•", Color3.fromRGB(200, 212, 232), UITheme.Colors.NearBlack, 2)
	dotLbl.LayoutOrder = 2
	dotLbl.Size = UDim2.fromScale(0.06, 1)
	dotLbl.ZIndex = 4

	local sizeLbl =
		UITheme.CreateChunkyLabel(midRow, "Size", "NORMAL", UITheme.Colors.White, UITheme.Colors.NearBlack, 2.2)
	sizeLbl.LayoutOrder = 3
	sizeLbl.Size = UDim2.fromScale(0.44, 1)
	sizeLbl.TextXAlignment = Enum.TextXAlignment.Left
	sizeLbl.ZIndex = 4

	-- Row 3: Earnings ($X/s)
	local incomeLbl =
		UITheme.CreateChunkyLabel(card, "Income", "$0/s", Color3.fromRGB(92, 242, 108), UITheme.Colors.NearBlack, 2.4)
	incomeLbl.Size = UDim2.fromScale(0.88, 0.26)
	incomeLbl.Position = UDim2.fromScale(0.5, 0.70)
	incomeLbl.AnchorPoint = Vector2.new(0.5, 0)
	incomeLbl.ZIndex = 4

	return {
		Billboard = bb,
		Root = root,
		Shadow = shadow,
		Card = card,
		CardStroke = cardStroke,
		Gloss = gloss,
		Scale = uiScale,
		TitleLbl = titleLbl,
		TitleRainbowGrad = rainbowGrad,
		RarityLbl = rarityLbl,
		DotLbl = dotLbl,
		SizeLbl = sizeLbl,
		IncomeLbl = incomeLbl,
		FadeGen = 0,
	}
end

local function acquireCard(): CardEntry
	local entry = table.remove(cardPool)
	if entry then
		return entry
	end
	return createCardEntry()
end

local function setCardAlpha(entry: CardEntry, alpha: number)
	-- alpha = 0 (visible) .. 1 (hidden)
	entry.Card.BackgroundTransparency = math.clamp(0.06 + alpha * 0.94, 0, 1)
	entry.Shadow.BackgroundTransparency = math.clamp(0.60 + alpha * 0.40, 0, 1)
	entry.Gloss.BackgroundTransparency = math.clamp(0.85 + alpha * 0.15, 0, 1)
	entry.CardStroke.Transparency = alpha
	for _, lbl in { entry.TitleLbl, entry.RarityLbl, entry.DotLbl, entry.SizeLbl, entry.IncomeLbl } do
		lbl.TextTransparency = alpha
		local st = lbl:FindFirstChildOfClass("UIStroke")
		if st then
			st.Transparency = alpha
		end
	end
end

local function tweenCardVisibility(entry: CardEntry, show: boolean, onHidden: (() -> ())?)
	entry.FadeGen += 1
	local gen = entry.FadeGen
	local targetAlpha = if show then 0 else 1
	local dur = if show then FADE_IN_TIME else FADE_OUT_TIME
	local ti =
		TweenInfo.new(dur, if show then Enum.EasingStyle.Back else Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	if show then
		entry.Billboard.Enabled = true
		entry.Scale.Scale = 0.82
		setCardAlpha(entry, 1)
	end

	TweenService:Create(entry.Scale, ti, { Scale = if show then 1 else 0.84 }):Play()
	TweenService:Create(entry.Card, TweenInfo.new(dur), {
		BackgroundTransparency = math.clamp(0.06 + targetAlpha * 0.94, 0, 1),
	}):Play()
	TweenService:Create(entry.Shadow, TweenInfo.new(dur), {
		BackgroundTransparency = math.clamp(0.60 + targetAlpha * 0.40, 0, 1),
	}):Play()
	TweenService:Create(entry.Gloss, TweenInfo.new(dur), {
		BackgroundTransparency = math.clamp(0.85 + targetAlpha * 0.15, 0, 1),
	}):Play()
	TweenService:Create(entry.CardStroke, TweenInfo.new(dur), { Transparency = targetAlpha }):Play()

	for _, lbl in { entry.TitleLbl, entry.RarityLbl, entry.DotLbl, entry.SizeLbl, entry.IncomeLbl } do
		TweenService:Create(lbl, TweenInfo.new(dur), { TextTransparency = targetAlpha }):Play()
		local st = lbl:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(dur), { Transparency = targetAlpha }):Play()
		end
	end

	if not show and onHidden then
		task.delay(dur + 0.02, function()
			if entry.FadeGen == gen then
				onHidden()
			end
		end)
	end
end

local function releaseCardForUser(userId: number, immediate: boolean?)
	local entry = activeCardsByUserId[userId]
	if not entry then
		return
	end
	activeCardsByUserId[userId] = nil

	local function recycle()
		entry.Billboard.Enabled = false
		entry.Billboard.Adornee = nil
		entry.Billboard.Parent = nil
		table.insert(cardPool, entry)
	end

	if immediate then
		entry.FadeGen += 1
		recycle()
	else
		tweenCardVisibility(entry, false, recycle)
	end
end

local function refreshPlayerCard(player: Player)
	local userId = player.UserId
	local isOther = (player ~= localPlayer)
	if isOther and not viewOthersMonsters then
		releaseCardForUser(userId, false)
		return
	end

	local char = player.Character
	if not char then
		releaseCardForUser(userId, true)
		return
	end

	local heldKind = char:GetAttribute("HeldItemKind")
	if heldKind ~= "Monster" then
		releaseCardForUser(userId, false)
		return
	end

	local head = char:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		releaseCardForUser(userId, true)
		return
	end

	local speciesId = char:GetAttribute("HeldMonsterSpeciesId")
	local speciesCfg = if typeof(speciesId) == "string" then MonstersConfig.Get(speciesId) else nil

	local rawName = char:GetAttribute("HeldMonsterName")
	local monsterName = if typeof(rawName) == "string" and rawName ~= ""
		then rawName
		elseif speciesCfg then speciesCfg.Name
		else "Monster"

	local rawRarity = char:GetAttribute("HeldMonsterRarity")
	local rarityId = if typeof(rawRarity) == "string" and rawRarity ~= ""
		then rawRarity
		elseif speciesCfg then speciesCfg.Rarity
		else "Common"
	local rarityCfg = RaritiesConfig.Get(rarityId :: any)

	local sizeId = SizesConfig.Normalize(char:GetAttribute("HeldMonsterSizeId"))
	local sizeCfg = SizesConfig.Get(sizeId)

	local mutId = SizesConfig.NormalizeMutation(char:GetAttribute("HeldMonsterMutationId"))
	local mutCfg = SizesConfig.Mutations[mutId] or SizesConfig.Mutations.Normal

	local rawIncome = char:GetAttribute("HeldMonsterIncome")
	local income = if typeof(rawIncome) == "number" then rawIncome else 0

	local entry = activeCardsByUserId[userId]
	local isNew = false
	if not entry then
		entry = acquireCard()
		activeCardsByUserId[userId] = entry
		isNew = true
	end

	-- Update text & colors from authoritative attributes
	if mutId ~= "Normal" and mutCfg.DisplayName ~= "" then
		entry.TitleLbl.Text = `{mutCfg.DisplayName} {string.upper(monsterName)}`
		entry.TitleLbl.TextColor3 = if mutId == "Rainbow" then UITheme.Colors.White else mutCfg.Color
		entry.TitleRainbowGrad.Enabled = (mutId == "Rainbow")
	else
		entry.TitleLbl.Text = "NORMAL " .. string.upper(monsterName)
		entry.TitleLbl.TextColor3 = UITheme.Colors.White
		entry.TitleRainbowGrad.Enabled = false
	end

	entry.RarityLbl.Text = rarityCfg.DisplayName
	entry.RarityLbl.TextColor3 = if rarityId == "Secret" then rarityCfg.LightColor else rarityCfg.PrimaryColor
	entry.CardStroke.Color = if rarityId == "Secret" then rarityCfg.LightColor else rarityCfg.PrimaryColor

	entry.SizeLbl.Text = sizeCfg.DisplayName
	entry.SizeLbl.TextColor3 = sizeCfg.Color

	entry.IncomeLbl.Text = NumberFormat.CashPerSec(income)

	entry.Billboard.Adornee = head
	if entry.Billboard.Parent ~= head then
		entry.Billboard.Parent = head
	end

	if isNew or not entry.Billboard.Enabled then
		tweenCardVisibility(entry, true, nil)
	end
end

-- Server grip is authoritative. EditableMesh content is local to the renderer.
local Factory = require(Shared.Voxels.MonsterFactory)
local function dressGrip(grip: Instance)
	if grip.Name ~= "HeldMonsterModel" or not grip:IsA("Model") or grip:FindFirstChild("HeldSculpt") then
		return
	end
	local root = grip.PrimaryPart
	local id = grip:GetAttribute("SpeciesId")
	local extent = grip:GetAttribute("HeldVisualMaxExtent")
	if not root or not id or not extent then
		return
	end
	local visual = Factory.Create(
		id,
		"Normal",
		grip:GetAttribute("Mutation"),
		{ IncludeTierDetail = false, IncludeMutationVFX = true }
	)
	if not visual:GetAttribute("BlenderMesh") then
		visual:Destroy()
		return
	end
	visual.Name = "HeldSculpt"
	local size = visual:GetExtentsSize()
	visual:ScaleTo(extent / math.max(size.X, size.Y, size.Z))
	local bounds = visual:GetBoundingBox()
	local offset = visual:GetPivot():ToObjectSpace(bounds)
	local localCenter = grip:GetAttribute("HeldCenterOffset")
	local center = if localCenter then root.CFrame * CFrame.new(localCenter) else grip:GetBoundingBox()
	visual:PivotTo(center * offset:Inverse())
	local function hideBackup(old: Instance)
		if old == visual or old:IsDescendantOf(visual) then
			return
		end
		if old:IsA("BasePart") or old:IsA("Decal") then
			old.Transparency = 1
		elseif old:IsA("Highlight") or old:IsA("ParticleEmitter") or old:IsA("Trail") or old:IsA("Light") then
			old.Enabled = false
		end
	end
	for _, part in visual:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			part.CanQuery = false
			part.CanTouch = false
			part.CanCollide = false
		end
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = visual.PrimaryPart
	weld.Parent = visual
	visual.Parent = grip
	grip.DescendantAdded:Connect(hideBackup)
	for _, old in grip:GetDescendants() do
		hideBackup(old)
	end
end
local function watchCharacter(player: Player, char: Model, pMaid: Maid.Maid)
	local function watchGrip(item: Instance)
		if item.Name ~= "HeldMonsterModel" or not item:IsA("Model") then
			return
		end
		local function refresh()
			if item.Parent == char then
				dressGrip(item)
			end
		end
		item:GetPropertyChangedSignal("PrimaryPart"):Connect(refresh)
		item:GetAttributeChangedSignal("SpeciesId"):Connect(refresh)
		item:GetAttributeChangedSignal("HeldVisualMaxExtent"):Connect(refresh)
		refresh()
	end
	pMaid:Connect(char.ChildAdded, watchGrip)
	for _, item in char:GetChildren() do
		watchGrip(item)
	end
	local attrs = {
		"HeldItemKind",
		"HeldMonsterUID",
		"HeldMonsterSpeciesId",
		"HeldMonsterName",
		"HeldMonsterRarity",
		"HeldMonsterSizeId",
		"HeldMonsterMutationId",
		"HeldMonsterIncome",
	}
	for _, attr in attrs do
		pMaid:Connect(char:GetAttributeChangedSignal(attr), function()
			refreshPlayerCard(player)
		end)
	end
	refreshPlayerCard(player)
end

local function watchPlayer(player: Player)
	local existing = playerMaids[player.UserId]
	if existing then
		existing:Destroy()
	end
	local pMaid = Maid.new()
	playerMaids[player.UserId] = pMaid

	local charMaid = Maid.new()
	pMaid:GiveTask(charMaid)

	local function onChar(char: Model)
		charMaid:DoCleaning()
		watchCharacter(player, char, charMaid)
	end

	pMaid:Connect(player.CharacterAdded, onChar)
	pMaid:Connect(player.CharacterRemoving, function()
		charMaid:DoCleaning()
		releaseCardForUser(player.UserId, true)
	end)
	if player.Character then
		onChar(player.Character)
	end
end

local function refreshAllPlayers()
	for _, p in Players:GetPlayers() do
		refreshPlayerCard(p)
	end
end

function HeldMonsterCardController:Init()
	local data = StateController:GetData()
	if data and data.Settings and typeof(data.Settings.ViewOthersMonsters) == "boolean" then
		viewOthersMonsters = data.Settings.ViewOthersMonsters
	end
end

function HeldMonsterCardController:Start()
	serviceMaid:GiveTask(StateController.DataChanged:Connect(function(data: StateController.PlayerData)
		local nextVal = if data.Settings and typeof(data.Settings.ViewOthersMonsters) == "boolean"
			then data.Settings.ViewOthersMonsters
			else true
		if nextVal ~= viewOthersMonsters then
			viewOthersMonsters = nextVal
			refreshAllPlayers()
		end
	end))

	serviceMaid:Connect(Players.PlayerAdded, watchPlayer)
	serviceMaid:Connect(Players.PlayerRemoving, function(player: Player)
		local pm = playerMaids[player.UserId]
		if pm then
			pm:Destroy()
			playerMaids[player.UserId] = nil
		end
		releaseCardForUser(player.UserId, true)
	end)

	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end

	-- Animate rainbow shimmer on any active Rainbow mutation cards
	serviceMaid:Connect(RunService.RenderStepped, function(dt: number)
		for _, entry in activeCardsByUserId do
			if entry.TitleRainbowGrad.Enabled and entry.Billboard.Enabled then
				entry.TitleRainbowGrad.Rotation = (entry.TitleRainbowGrad.Rotation + dt * 90) % 360
			end
		end
	end)
end

return HeldMonsterCardController
