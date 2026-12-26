--!strict

-- PlotUIController:
--   - Client-side free-roaming pasture controller for all player plots (zero server movement load!):
--       random target point, hop/bob walk animation, face movement direction, idle pauses,
--       and pairwise separation steering so monsters never overlap.
--   - Small overhead BillboardGui above each plot monster showing Name + Size only;
--       $/s income appears ONLY when hovered or clicked/tapped!
--   - "My Monsters" panel: PICK UP / EQUIP / SELL per monster + EQUIP BEST + SELL BACKPACK
--   - "Sell Monsters" popup: live Backpack Value + two-step SURE? confirmation
--   - Hooks Lobby Market Stall ProximityPrompts (Shop, Sell Monsters, Index)

local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local MonstersConfig = require(Config:WaitForChild("Monsters"))
local BalanceConfig = require(Config:WaitForChild("Balance"))
local RaritiesConfig = require(Config:WaitForChild("Rarities"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local EventsConfig = require(Config:WaitForChild("Events"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local MonsterFactory = require(Shared:WaitForChild("Voxels"):WaitForChild("MonsterFactory"))
local Maid = require(Shared:WaitForChild("Maid"))

local UITheme = require(script.Parent.Parent:WaitForChild("Modules"):WaitForChild("UITheme"))
local StateController = require(script.Parent:WaitForChild("StateController"))
local AudioController = require(script.Parent:WaitForChild("AudioController"))
local MonsterAnimatorController = require(script.Parent:WaitForChild("MonsterAnimatorController"))

local PlotUIController = {
	Name = "PlotUIController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local monstersModal: Frame? = nil
local monstersGrid: ScrollingFrame? = nil
local plotStatsLbl: TextLabel? = nil
local upgradeSlotBtnTitle: TextLabel? = nil
local drawerTween: Tween? = nil
local drawerSignature = ""
local sellPopup: Frame? = nil
local sellValueLbl: TextLabel? = nil
local sellConfirmTitle: TextLabel? = nil
local sellMonstersGrid: ScrollingFrame? = nil
local sellEmptyLbl: TextLabel? = nil
local sellFilter: "All" | "Backpack" | "Plot" = "Backpack"
local sellFilterBtns: { [string]: TextButton } = {}
local sellConfirmStep = false
local sellConfirmUID: string? = nil
local lastVisualSettingsSig = ""

-- =============================================================================
-- CLIENT-SIDE FREE-ROAMING PLOT MONSTERS
-- =============================================================================
type RosterEntry = {
	UID: string,
	SpeciesId: string,
	SizeId: SizesConfig.SizeTierId,
	MutationId: SizesConfig.MutationId,
	IncomePerSec: number,
	SlotIndex: number?,
}

type PlotBounds = {
	OriginCF: CFrame,
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
	FloorY: number,
}

type RoamAgent = {
	UID: string,
	PlotIndex: number,
	PoolKey: string,
	Model: Model,
	IncomeLabel: TextLabel?,
	RarityColor: Color3,
	ClickRevealUntil: number,
	IncomePerSec: number,
}

local roamFolder: Folder? = nil
local plotAgentsByIndex: { [number]: { [string]: RoamAgent } } = {}
local agentByModel: { [Model]: RoamAgent } = {}
local hoveredAgent: RoamAgent? = nil
local hoverHighlight: Highlight? = nil
local hoverMutedOutline: Highlight? = nil
local rng = Random.new()

local function onHover()
	AudioController:Play2D("UIHover")
end

local function onClick()
	AudioController:Play2D("UIClick")
end

local function pickRandomPoint(bounds: PlotBounds, radius: number, avoidX: number?, avoidZ: number?): (number, number)
	local minX = math.min(bounds.MinX + radius, bounds.MaxX - radius)
	local maxX = math.max(bounds.MinX + radius, bounds.MaxX - radius)
	local minZ = math.min(bounds.MinZ + radius, bounds.MaxZ - radius)
	local maxZ = math.max(bounds.MinZ + radius, bounds.MaxZ - radius)

	local bestX = rng:NextNumber(minX, maxX)
	local bestZ = rng:NextNumber(minZ, maxZ)
	if not (avoidX and avoidZ) then
		return bestX, bestZ
	end

	-- Try a few candidates so the monster walks a meaningful distance across the pasture
	for _ = 1, 5 do
		local cx = rng:NextNumber(minX, maxX)
		local cz = rng:NextNumber(minZ, maxZ)
		local d2 = (cx - avoidX) ^ 2 + (cz - avoidZ) ^ 2
		if d2 >= 49 then
			return cx, cz
		end
		bestX, bestZ = cx, cz
	end
	return bestX, bestZ
end

local function clearPlotHoverHighlight()
	if hoverHighlight then
		hoverHighlight:Destroy()
		hoverHighlight = nil
	end
	if hoverMutedOutline then
		if hoverMutedOutline.Parent then
			hoverMutedOutline.Enabled = true
		end
		hoverMutedOutline = nil
	end
end

local function setHoveredPlotAgent(nextAgent: RoamAgent?)
	if hoveredAgent == nextAgent then
		return
	end
	clearPlotHoverHighlight()
	hoveredAgent = nextAgent
	if not nextAgent or not nextAgent.Model.Parent then
		return
	end

	local existingOutline = nextAgent.Model:FindFirstChild("CartoonOutline")
	if existingOutline and existingOutline:IsA("Highlight") and existingOutline.Enabled then
		existingOutline.Enabled = false
		hoverMutedOutline = existingOutline
	end

	local hl = Instance.new("Highlight")
	hl.Name = "PlotHoverHighlight"
	hl.Adornee = nextAgent.Model
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillTransparency = 0.85
	hl.FillColor = nextAgent.RarityColor
	hl.OutlineColor = nextAgent.RarityColor
	hl.OutlineTransparency = 0
	hl.Parent = nextAgent.Model
	hoverHighlight = hl
end

local function attachCompactRoamBillboard(
	model: Model,
	speciesName: string,
	rarityColor: Color3,
	sizeLabel: string,
	sizeColor: Color3,
	incomePerSec: number
): TextLabel?
	local primary = model.PrimaryPart
	if not primary then
		return nil
	end
	local boxCF, extSize = model:GetBoundingBox()
	local topFromBox = (boxCF.Position.Y + extSize.Y * 0.5) - primary.Position.Y
	local topOffsetY = math.max(extSize.Y * 0.5, topFromBox, 1.0)
	local sizeScale = math.max(1.0, tonumber(model:GetAttribute("SizeScale")) or 1.0)
	local labelScale = math.clamp(math.pow(sizeScale, 0.45), 1.0, 1.95)

	-- Crisp overhead tag scaled with monster size tier (stays readable for Normal..Massive):
	-- Name + Size only by default; $/s shows ONLY on hover/click!
	local bb = Instance.new("BillboardGui")
	bb.Name = "PlotRoamTag"
	bb.Adornee = primary
	bb.Size = UDim2.fromScale(5.6 * labelScale, 2.15 * labelScale)
	bb.StudsOffsetWorldSpace = Vector3.new(0, topOffsetY + 1.4 + 0.55 * labelScale, 0)
	bb.MaxDistance = math.min(90 + 18 * (labelScale - 1), 125)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = primary

	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 1)
	layout.Parent = bb

	local function makeLine(name: string, order: number, text: string, color: Color3, hScale: number): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.LayoutOrder = order
		lbl.Size = UDim2.fromScale(1, hScale)
		lbl.BackgroundTransparency = 1
		lbl.Font = UITheme.FontBold
		lbl.Text = text
		lbl.TextColor3 = color
		lbl.TextScaled = true
		lbl.Parent = bb

		local st = Instance.new("UIStroke")
		st.Color = UITheme.Colors.DarkOutline
		st.Thickness = 2
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = lbl
		return lbl
	end

	makeLine("MonsterName", 1, speciesName, rarityColor, 0.36)
	makeLine("SizeTag", 2, sizeLabel, sizeColor, 0.27)
	local incomeLbl = makeLine("IncomeTag", 3, NumberFormat.CashPerSec(incomePerSec), UITheme.Colors.GreenLight, 0.31)
	incomeLbl.Visible = false
	return incomeLbl
end

local function destroyAgent(agent: RoamAgent, skipExitAnim: boolean?)
	if hoveredAgent == agent then
		setHoveredPlotAgent(nil)
	end
	agentByModel[agent.Model] = nil
	MonsterAnimatorController:UnregisterPlotAgent(agent.UID, agent.PoolKey, not skipExitAnim)
end

local function readPlotBounds(plot: Model): PlotBounds?
	local origin = plot:GetAttribute("OriginCF")
	if typeof(origin) ~= "CFrame" then
		return nil
	end
	return {
		OriginCF = origin :: CFrame,
		MinX = (plot:GetAttribute("RoamMinX") :: number?) or -21,
		MaxX = (plot:GetAttribute("RoamMaxX") :: number?) or 21,
		MinZ = (plot:GetAttribute("RoamMinZ") :: number?) or -5,
		MaxZ = (plot:GetAttribute("RoamMaxZ") :: number?) or 15,
		FloorY = (plot:GetAttribute("FloorY") :: number?) or 0.05,
	}
end

local function getClientPlotVisualSettings(): (boolean, boolean, boolean)
	local data = StateController:GetData()
	local s = if data then data.Settings else nil
	if not s then
		return true, true, false
	end
	return s.ViewMyMonsters ~= false, s.ViewOthersMonsters ~= false, s.AllNormalSize == true
end

-- Cache the rest footprint before animation. A rotating monster may have a
-- long tail or an off-center pivot, so measure corners relative to its root.
local function restRadius(model: Model): number
	local cached = model:GetAttribute("PlotRestRadius")
	if typeof(cached) == "number" then
		return cached
	end
	local pivot = model:GetPivot()
	local radius = 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("IsTierDetail") ~= true then
			local cf = pivot:ToObjectSpace(part.CFrame)
			local half = part.Size * 0.5
			for _, x in { -half.X, half.X } do
				for _, y in { -half.Y, half.Y } do
					for _, z in { -half.Z, half.Z } do
						local point = cf * Vector3.new(x, y, z)
						radius = math.max(radius, point.X * point.X + point.Z * point.Z)
					end
				end
			end
		end
	end
	radius = math.sqrt(radius)
	model:SetAttribute("PlotRestRadius", radius)
	return radius
end

type Occupant = { X: number, Z: number, R: number }

local function findSpawn(bounds: PlotBounds, radius: number, occupied: { Occupant }): (number?, number?)
	local function clear(x: number, z: number): boolean
		for _, peer in occupied do
			if (x - peer.X) ^ 2 + (z - peer.Z) ^ 2 < (radius + peer.R + 0.3) ^ 2 then
				return false
			end
		end
		return true
	end
	for _ = 1, 32 do
		local x, z = pickRandomPoint(bounds, radius)
		if clear(x, z) then
			return x, z
		end
	end
	for x = bounds.MinX + radius, bounds.MaxX - radius, 1 do
		for z = bounds.MinZ + radius, bounds.MaxZ - radius, 1 do
			if clear(x, z) then
				return x, z
			end
		end
	end
	return nil, nil
end

local function syncPlotRoster(plot: Model, compact: boolean?)
	local plotIdx = plot:GetAttribute("PlotIndex")
	if typeof(plotIdx) ~= "number" then
		return
	end
	local bounds = readPlotBounds(plot)
	if not bounds then
		return
	end

	local folder = roamFolder
	if not folder or not folder.Parent then
		return
	end

	local agents = plotAgentsByIndex[plotIdx]
	if not agents then
		agents = {}
		plotAgentsByIndex[plotIdx] = agents
	end

	-- Respect Settings toggles: ViewMyMonsters, ViewOthersMonsters, AllNormalSize!
	local viewMine, viewOthers, allNormal = getClientPlotVisualSettings()
	local ownerUserId = (plot:GetAttribute("OwnerUserId") :: number?) or 0
	local isMyPlot = (ownerUserId == localPlayer.UserId)
	local shouldRenderPlot = if ownerUserId == 0 then false elseif isMyPlot then viewMine else viewOthers

	if not shouldRenderPlot then
		for uid, agent in table.clone(agents) do
			agents[uid] = nil
			destroyAgent(agent)
		end
		return
	end

	local rawJson = (plot:GetAttribute("PlotRosterJson") :: string?) or "[]"
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, rawJson)
	local roster: { RosterEntry } = if ok and typeof(decoded) == "table" then decoded :: any else {}

	local seen: { [string]: boolean } = {}
	local occupiedLocal: { Occupant } = {}
	for _, entry in roster do
		local agent = if typeof(entry) == "table" then agents[entry.UID] else nil
		if agent then
			local pose = MonsterAnimatorController:GetPlotPose(agent.Model)
			if pose then
				table.insert(occupiedLocal, { X = pose.LocalX, Z = pose.LocalZ, R = pose.Radius })
			end
		end
	end
	for index, entry in roster do
		if typeof(entry) == "table" and typeof(entry.UID) == "string" and typeof(entry.SpeciesId) == "string" then
			local sp = MonstersConfig.Get(entry.SpeciesId)
			if sp then
				local realSizeId = entry.SizeId or "Normal"
				local renderSizeId: SizesConfig.SizeTierId = if allNormal then "Normal" else realSizeId
				local mutId = entry.MutationId or "Normal"
				local poolKey = `{sp.Id}|{renderSizeId}|{mutId}`
				seen[entry.UID] = true

				local existing = agents[entry.UID]
				if existing and existing.PoolKey == poolKey then
					existing.IncomePerSec = entry.IncomePerSec or existing.IncomePerSec
					if existing.IncomeLabel then
						existing.IncomeLabel.Text = NumberFormat.CashPerSec(existing.IncomePerSec)
					end
				else
					local previous: MonsterAnimatorController.PlotRoamState? = nil
					local yaw = 0
					if existing then
						previous, yaw = MonsterAnimatorController:GetPlotPose(existing.Model)
						agents[entry.UID] = nil
						destroyAgent(existing, true)
					end
					local rarity = RaritiesConfig.Get(sp.Rarity)
					local szCfg = SizesConfig.Get(realSizeId)
					local mutCfg = SizesConfig.GetMutation(mutId)
					local sizeText = if mutCfg.DisplayName ~= ""
						then `{mutCfg.DisplayName} {szCfg.DisplayName}`
						else szCfg.DisplayName

					local model = MonsterAnimatorController:AcquireModel(poolKey, function()
						return MonsterFactory.Create(sp.Id, renderSizeId, mutId, {
							AddOutline = true,
							IncludeMutationVFX = true,
							IncludeTierDetail = true,
						})
					end)
					model.Name = `RoamMonster_{plotIdx}_{entry.UID}`
					model:SetAttribute("MonsterUID", entry.UID)
					model:SetAttribute("PlotIndex", plotIdx)
					model:SetAttribute("SpeciesName", sp.Name)

					local rootPart = model.PrimaryPart
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") then
							local isRoot = rootPart ~= nil and d == rootPart and d.Name == "RootPart"
							local isTierDetail = d:GetAttribute("IsTierDetail") == true
							d.Anchored = isRoot
							d.Massless = not isRoot
							d.CanCollide = false
							d.CanQuery = not isRoot and not isTierDetail
							pcall(function()
								d.CollisionGroup = "FarmMonsters"
							end)
						end
					end

					-- Reserve the larger footprint across both settings, even when
					-- first joining with AllNormalSize enabled.
					local nativeRadius = math.max(restRadius(model), SizesConfig.GetFootprintRadius(renderSizeId))
					local fullRadius = nativeRadius
						* math.max(1, SizesConfig.GetScale(realSizeId))
						/ SizesConfig.GetScale(renderSizeId)
					local width, depth = bounds.MaxX - bounds.MinX, bounds.MaxZ - bounds.MinZ
					local radius = math.min(fullRadius, math.min(width, depth) * 0.5 - 0.5)
					local spawnX: number
					local spawnZ: number
					if previous then
						spawnX, spawnZ, radius = previous.LocalX, previous.LocalZ, previous.Radius
					elseif compact then
						-- Only when a roster addition cannot fit: distribute once, then
						-- resume movement using a smaller avoidance radius.
						local cols = math.min(#roster, math.ceil(math.sqrt(#roster * width / depth)))
						local rows = math.ceil(#roster / cols)
						local dx, dz = width / cols, depth / rows
						-- Leave room for a stride between neighboring oversized pets.
						radius = math.min(radius, math.min(dx, dz) * 0.35)
						spawnX = bounds.MinX + ((index - 1) % cols + 0.5) * dx
						spawnZ = bounds.MinZ + (math.floor((index - 1) / cols) + 0.5) * dz
					else
						local x, z = findSpawn(bounds, radius, occupiedLocal)
						if not x or not z then
							model:Destroy()
							for uid, agent in table.clone(agents) do
								destroyAgent(agent, true)
								agents[uid] = nil
							end
							syncPlotRoster(plot, true)
							return
						end
						spawnX, spawnZ = x, z
					end
					if not previous then
						table.insert(occupiedLocal, { X = spawnX, Z = spawnZ, R = radius })
					end
					-- Avoidance can shrink in a crowded pen. Geometry keeps its native tier.
					local halfH = tonumber(model:GetAttribute("HipHeight")) or 1.2

					local targetX, targetZ = pickRandomPoint(bounds, radius, spawnX, spawnZ)
					local initWorldDir =
						bounds.OriginCF:VectorToWorldSpace(Vector3.new(targetX - spawnX, 0, targetZ - spawnZ))
					local initYaw = if previous then yaw else math.atan2(-initWorldDir.X, -initWorldDir.Z)
					local doorWorldPos = (bounds.OriginCF * CFrame.new(0, bounds.FloorY + 0.35, bounds.MaxZ)).Position

					-- Attach billboard before RegisterPlotAgent (which shrinks the rig to 0.05x for spawn pop-in).
					local incomeLbl = attachCompactRoamBillboard(
						model,
						sp.Name,
						rarity.PrimaryColor,
						sizeText,
						szCfg.Color,
						entry.IncomePerSec or 0
					)

					MonsterAnimatorController:RegisterPlotAgent(entry.UID, model, poolKey, {
						PlotIndex = plotIdx,
						OriginCF = bounds.OriginCF,
						MinX = bounds.MinX,
						MaxX = bounds.MaxX,
						MinZ = bounds.MinZ,
						MaxZ = bounds.MaxZ,
						FloorY = bounds.FloorY,
						HalfHeight = halfH,
						Radius = radius,
						StartLocalX = spawnX,
						StartLocalZ = spawnZ,
						StartYaw = initYaw,
						DoorWorldPos = doorWorldPos,
						Resume = previous,
					})
					-- Publish only after the root is at its plot-local pose.
					model.Parent = folder

					local agent: RoamAgent = {
						UID = entry.UID,
						PlotIndex = plotIdx,
						PoolKey = poolKey,
						Model = model,
						IncomeLabel = incomeLbl,
						RarityColor = rarity.PrimaryColor,
						ClickRevealUntil = 0,
						IncomePerSec = entry.IncomePerSec or 0,
					}
					agents[entry.UID] = agent
					agentByModel[model] = agent
				end
			end
		end
	end

	-- Remove monsters that were picked up or sold
	for uid, agent in table.clone(agents) do
		if not seen[uid] then
			agents[uid] = nil
			destroyAgent(agent)
		end
	end
end

local function resyncAllPlots()
	local lobby = Workspace:FindFirstChild("Lobby")
	local plots = lobby and lobby:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, child in plots:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, 1, 5) == "Plot_" then
			syncPlotRoster(child)
		end
	end
end

local function watchLobbyPlots()
	task.spawn(function()
		local lobby = Workspace:WaitForChild("Lobby", 15)
		local plots = lobby and lobby:WaitForChild("Plots", 15)
		if not plots then
			return
		end

		local function bindPlot(inst: Instance)
			if inst:IsA("Model") and string.sub(inst.Name, 1, 5) == "Plot_" then
				syncPlotRoster(inst)
				maid:Connect(inst:GetAttributeChangedSignal("PlotRosterJson"), function()
					syncPlotRoster(inst)
				end)
				maid:Connect(inst:GetAttributeChangedSignal("OwnerUserId"), function()
					syncPlotRoster(inst)
				end)
			end
		end

		for _, child in plots:GetChildren() do
			bindPlot(child)
		end
		maid:Connect(plots.ChildAdded, bindPlot)
	end)
end

local function raycastPlotMonsterAt(screenPos: Vector2): RoamAgent?
	local folder = roamFolder
	local cam = Workspace.CurrentCamera
	if not (folder and cam) then
		return nil
	end
	local ray = cam:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 140, params)
	if not result or not result.Instance then
		return nil
	end
	local cur: Instance? = result.Instance
	while cur and cur ~= folder do
		if cur:IsA("Model") then
			local agent = agentByModel[cur]
			if agent then
				return agent
			end
		end
		cur = cur.Parent
	end
	return nil
end

local function updatePlotIncomeTags()
	local now = os.clock()
	for _, agents in plotAgentsByIndex do
		for _, ag in agents do
			if ag.IncomeLabel and ag.Model.Parent then
				-- Show $/s ONLY when hovered or clicked!
				local showIncome = (hoveredAgent == ag) or (now < ag.ClickRevealUntil)
				if ag.IncomeLabel.Visible ~= showIncome then
					ag.IncomeLabel.Visible = showIncome
				end
			end
		end
	end
end

-- =============================================================================
-- "MY MONSTERS" & "SELL MONSTERS" MODALS
-- =============================================================================
local function computeBackpackStats(
	data: StateController.PlayerData,
	mults: StateController.PlayerMultipliers
): (number, number)
	local count = 0
	local value = 0
	for _, a in data.Monsters do
		if not a.OnPlot then
			count += 1
			value += math.floor(a.SellValue * mults.Cash + 0.5)
		end
	end
	return count, value
end

local function updateSellFilterTabVisuals()
	for key, btn in pairs(sellFilterBtns) do
		local active = (key == sellFilter)
		local st = btn:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = if active then UITheme.Colors.GoldLight else UITheme.Colors.NearBlack
			st.Thickness = if active then 3.2 else 2.4
		end
		btn.BackgroundTransparency = if active then 0 else 0.25
	end
end

local function refreshSellPopup()
	local data = StateController:GetData()
	local mults = StateController:GetMultipliers()
	if not data or not sellValueLbl then
		return
	end
	local bpCount, bpVal = computeBackpackStats(data, mults)
	sellValueLbl.Text = NumberFormat.Cash(bpVal)

	if sellConfirmTitle then
		if bpCount == 0 then
			sellConfirmTitle.Text = "SELL ALL (0)"
		elseif sellConfirmStep then
			sellConfirmTitle.Text = `SURE? SELL {bpCount} FOR {NumberFormat.Cash(bpVal)}!`
		else
			sellConfirmTitle.Text = `SELL ALL ({bpCount})`
		end
	end
	updateSellFilterTabVisuals()

	local grid = sellMonstersGrid
	if not grid then
		return
	end
	for _, child in grid:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local filtered = {}
	for _, a in data.Monsters do
		if
			sellFilter == "All"
			or (sellFilter == "Backpack" and not a.OnPlot)
			or (sellFilter == "Plot" and a.OnPlot)
		then
			table.insert(filtered, a)
		end
	end

	-- Sort Backpack monsters first (most likely to sell), then lowest $/s first
	table.sort(filtered, function(a, b)
		if a.OnPlot ~= b.OnPlot then
			return not a.OnPlot
		end
		return a.SellValue < b.SellValue
	end)

	if sellEmptyLbl then
		sellEmptyLbl.Visible = (#filtered == 0)
		if #filtered == 0 then
			sellEmptyLbl.Text = if sellFilter == "Backpack"
				then "No monsters in your Backpack! Unequip or hunt more monsters to sell."
				elseif sellFilter == "Plot" then "No monsters currently roaming on your Plot."
				else "You don't own any monsters yet — head to the Hunting Zone!"
		end
	end

	local reg = RemotesRegistry.Get()
	for idx, monster in filtered do
		local sp = MonstersConfig.Get(monster.SpeciesId)
		if sp then
			local rarity = RaritiesConfig.Get(sp.Rarity)
			local szCfg = SizesConfig.Get(monster.SizeId)
			local mutCfg = SizesConfig.GetMutation(monster.MutationId)
			local sellAmt = math.floor(monster.SellValue * mults.Cash + 0.5)
			local incomeAmt = math.floor(monster.IncomePerSec * mults.Cash + 0.5)
			local isConfirmingThis = (sellConfirmUID == monster.UID)

			local card = Instance.new("Frame")
			card.Name = `SellCard_{idx}`
			card.LayoutOrder = idx
			card.BackgroundColor3 = Color3.new(1, 1, 1)
			card.BorderSizePixel = 0
			card.ZIndex = 28
			card.Parent = grid
			UITheme.AddCorner(card, 14)
			UITheme.AddGradient(card, Color3.fromHex("313137"), Color3.fromHex("09090B"), 90)
			UITheme.AddStroke(card, if monster.OnPlot then UITheme.Colors.GoldLight else Color3.new(1, 1, 1), 3)

			local tagText = if mutCfg.DisplayName ~= ""
				then `{mutCfg.DisplayName} {szCfg.DisplayName}`
				else szCfg.DisplayName
			local tagLbl = UITheme.CreateChunkyLabel(
				card,
				"MutSizeTag",
				tagText,
				if mutCfg.DisplayName ~= "" then mutCfg.Color else szCfg.Color,
				UITheme.Colors.NearBlack,
				1.8
			)
			tagLbl.Size = UDim2.fromOffset(350, 17)
			tagLbl.Position = UDim2.fromOffset(124, 54)

			tagLbl.TextXAlignment = Enum.TextXAlignment.Left
			tagLbl.ZIndex = 29
			local price = UITheme.CreateChunkyLabel(
				card,
				"Value",
				NumberFormat.Cash(sellAmt),
				Color3.fromHex("7DF153"),
				Color3.new(),
				3
			)
			price.Size = UDim2.fromOffset(168, 32)
			price.Position = UDim2.new(1, -16, 0, 15)
			price.AnchorPoint = Vector2.new(1, 0)
			price.TextXAlignment = Enum.TextXAlignment.Right
			price.ZIndex = 29

			local vp = Instance.new("ViewportFrame")
			vp.Name = "Preview"
			vp.Size = UDim2.fromOffset(100, 100)
			vp.Position = UDim2.fromOffset(10, 10)
			vp.AnchorPoint = Vector2.zero
			vp.BackgroundColor3 = rarity.PrimaryColor
			vp.BackgroundTransparency = 0
			vp.BorderSizePixel = 0
			vp.ZIndex = 29
			local tile = Instance.new("Frame")
			tile.Name = "Portrait"
			tile.Size = vp.Size
			tile.Position = vp.Position
			tile.ZIndex = vp.ZIndex
			tile.BackgroundColor3 = Color3.new(1, 1, 1)
			tile.Parent = card
			UITheme.AddGradient(tile, rarity.LightColor, rarity.DarkColor, 90)
			UITheme.AddCorner(tile, 14)
			UITheme.AddStroke(tile, Color3.new(), 3)
			vp.Position = UDim2.fromScale(0, 0)
			vp.Size = UDim2.fromScale(1, 1)
			vp.Parent = tile
			UITheme.AddCorner(vp, 14)

			local preview = MonsterFactory.Create(monster.SpeciesId, monster.SizeId, monster.MutationId, {
				AddOutline = false,
				IncludeMutationVFX = false,
				IncludeTierDetail = true,
			})
			UITheme.PopulateViewportModel(vp, preview, 180, 0, 1.45, false, false)

			local nameL =
				UITheme.CreateChunkyLabel(card, "Name", sp.Name, UITheme.Colors.White, UITheme.Colors.NearBlack, 2.2)
			nameL.Size = UDim2.fromOffset(365, 32)
			nameL.Position = UDim2.fromOffset(124, 14)
			nameL.TextXAlignment = Enum.TextXAlignment.Left
			if mutCfg.DisplayName ~= "" then
				nameL.TextColor3 = mutCfg.Color
			end

			nameL.ZIndex = 29

			local incL = UITheme.CreateChunkyLabel(
				card,
				"Income",
				`{NumberFormat.CashPerSec(incomeAmt)}`,
				Color3.fromHex("7DF153"),
				UITheme.Colors.NearBlack,
				1.8
			)
			incL.Size = UDim2.fromOffset(340, 24)
			incL.Position = UDim2.fromOffset(124, 80)
			incL.TextXAlignment = Enum.TextXAlignment.Left

			incL.ZIndex = 29

			local btnTop = if isConfirmingThis then UITheme.Colors.GoldLight else Color3.fromHex("FF8481")
			local btnBot = if isConfirmingThis then UITheme.Colors.GoldDark else Color3.fromHex("FD1717")
			local btnText = if isConfirmingThis then "SURE?" elseif monster.OnPlot then "SELL (PLOT)" else "SELL"

			local sellBtn = UITheme.CreateGlossyButton(card, {
				Name = "SellOneBtn",
				Text = btnText,
				Size = UDim2.fromOffset(116, 46),
				Position = UDim2.new(1, -14, 1, -12),
				AnchorPoint = Vector2.new(1, 1),

				TopColor = btnTop,
				BottomColor = btnBot,
				CornerRadius = 10,
				OnClick = function()
					-- Two-step "SURE?" confirmation before selling any monster
					if sellConfirmUID ~= monster.UID then
						onClick()
						sellConfirmUID = monster.UID
						refreshSellPopup()
						return
					end
					sellConfirmUID = nil
					AudioController:Play2D("CashRegister")
					task.spawn(function()
						local res = reg.Functions.MonsterPlotAction:InvokeServer("Sell", monster.UID)
						if typeof(res) == "table" and res.Message then
							StateController.ToastReceived:Fire(
								res.Message,
								if res.Ok then UITheme.Colors.GoldLight else UITheme.Colors.RedLight
							)
						end
					end)
				end,
				OnHover = onHover,
			})
			sellBtn.ZIndex = 30
		end
	end
end

local C = UITheme.Colors
local function actionButton(
	parent: Frame,
	name: string,
	label: string,
	x: number,
	y: number,
	w: number,
	h: number,
	top: Color3,
	bottom: Color3,
	callback: () -> ()
): TextLabel
	local _, title = UITheme.CreateGlossyButton(parent, {
		Name = name,
		Text = label,
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(x, y),
		TopColor = top,
		BottomColor = bottom,
		CornerRadius = 11,
		OnHover = onHover,
		OnClick = function()
			onClick()
			callback()
		end,
	})
	return title
end

local function plotAction(action: string, uid: string?)
	local response = RemotesRegistry.Get().Functions.MonsterPlotAction:InvokeServer(action, uid)
	if response and response.Message then
		StateController.ToastReceived:Fire(response.Message, if response.Ok then C.GreenLight else C.RedLight)
	end
end

local function rebuildMonstersGrid(data: StateController.PlayerData, mults: StateController.PlayerMultipliers)
	local grid = monstersGrid
	if not grid or StateController:GetActiveModal() ~= "Monsters" then
		return
	end
	local capacity = math.clamp(data.PlotSlots or EventsConfig.StartingPlotSlots, 1, EventsConfig.MaxPlotSlots)
	local keys = { tostring(capacity), tostring(mults.Cash) }
	local sorted = {}
	local count = 0
	for _, monster in data.Monsters do
		if monster.OnPlot then
			count += 1
			table.insert(sorted, monster)
			table.insert(keys, monster.UID)
		end
	end
	table.insert(keys, tostring(#data.Monsters))
	local signature = table.concat(keys, "|")
	if signature == drawerSignature then
		return
	end
	drawerSignature = signature
	if plotStatsLbl then
		plotStatsLbl.Text = `ON YOUR PLOT {count}/{capacity}`
	end
	if upgradeSlotBtnTitle then
		local cost = BalanceConfig.GetSlotUpgradeCost(capacity) or 0
		upgradeSlotBtnTitle.Text = if capacity >= EventsConfig.MaxPlotSlots
			then "MAX SLOTS"
			else `+{BalanceConfig.PlotSlots.SLOTS_PER_UPGRADE} SLOTS • {NumberFormat.Cash(cost)}`
	end
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	table.sort(sorted, function(a, b)
		if a.IncomePerSec == b.IncomePerSec then
			return a.UID < b.UID
		end
		return a.IncomePerSec > b.IncomePerSec
	end)
	if #sorted == 0 then
		UITheme.Caption(
			grid,
			"Empty",
			"Hold a monster and select PLACE, or use EQUIP BEST!",
			0,
			0,
			394,
			60,
			C.TextMuted
		)
	end
	for index, monster in sorted do
		local species = MonstersConfig.Get(monster.SpeciesId)
		if not species then
			continue
		end
		local rarity = RaritiesConfig.Get(species.Rarity)
		local size = SizesConfig.Get(monster.SizeId)
		local mutation = SizesConfig.GetMutation(monster.MutationId)
		local card = Instance.new("Frame")
		card.Name = `MonsterCard_{index}`
		card.LayoutOrder = index
		card.Size = UDim2.fromOffset(400, 112)
		card.BackgroundColor3 = C.White
		card.Parent = grid
		UITheme.AddCorner(card, 14)
		UITheme.AddGradient(card, C.NavyCard, C.NavyDeep)
		UITheme.AddStroke(card, C.White, 2.5)
		local tile = Instance.new("Frame")
		tile.Size = UDim2.fromOffset(90, 90)
		tile.Position = UDim2.fromOffset(10, 11)
		tile.BackgroundColor3 = C.White
		tile.Parent = card
		UITheme.AddCorner(tile, 14)
		UITheme.AddGradient(tile, rarity.LightColor, rarity.DarkColor)
		local rim = UITheme.AddStroke(tile, C.NearBlack, 3)
		if species.Rarity == "Secret" then
			rim.Color = C.White
			UITheme.AddRainbow(rim)
		end
		local vp = Instance.new("ViewportFrame")
		vp.Name = "Preview"
		vp.Size = UDim2.fromScale(1, 1)
		vp.Parent = tile
		local model = MonsterFactory.Create(
			species.Id,
			monster.SizeId,
			monster.MutationId,
			{ AddOutline = false, IncludeMutationVFX = false, IncludeTierDetail = true }
		)
		UITheme.PopulateViewportModel(vp, model, 180, 0, 1.5, false, false)
		for _, point in { Vector2.new(12, 13), Vector2.new(78, 77) } do
			for _, angle in { 0, 90 } do
				local glint = Instance.new("Frame")
				glint.Name = "Spark"
				glint.AnchorPoint = Vector2.new(0.5, 0.5)
				glint.Position = UDim2.fromOffset(point.X, point.Y)
				glint.Size = UDim2.fromOffset(4, if angle == 0 then 19 else 13)
				glint.Rotation = angle + 12
				glint.BorderSizePixel = 0
				glint.BackgroundColor3 = C.White
				glint.ZIndex = 4
				glint.Parent = tile
				UITheme.AddCorner(glint, 3)
			end
		end
		local function line(name: string, value: string, y: number, h: number, color: Color3): TextLabel
			local label = UITheme.Caption(card, name, value, 112, y, 162, h, color)
			label.TextXAlignment = Enum.TextXAlignment.Left
			return label
		end
		local tag = line(
			"Mutation",
			if mutation.DisplayName == "" then "NORMAL" else mutation.DisplayName,
			6,
			20,
			mutation.Color
		)
		if monster.MutationId == "Rainbow" then
			tag.TextColor3 = C.White
			UITheme.AddRainbow(tag)
		end
		line(
			"Species",
			species.Name,
			27,
			25,
			if species.Rarity == "Secret" then rarity.TextColor else rarity.PrimaryColor
		)
		line("Size", string.upper(size.Id), 54, 19, size.Color)
		line(
			"Income",
			NumberFormat.CashPerSec(math.floor(monster.IncomePerSec * mults.Cash + 0.5)),
			76,
			26,
			C.GreenLight
		)
		actionButton(
			card,
			"Move",
			if monster.OnPlot then "PICK UP" else "EQUIP",
			282,
			11,
			107,
			40,
			C.CyanLight,
			C.BlueMain,
			function()
				plotAction(if monster.OnPlot then "Pickup" else "Equip", monster.UID)
			end
		)
		actionButton(card, "Sell", "SELL", 282, 61, 107, 40, C.RedLight, C.RedDark, function()
			plotAction("Sell", monster.UID)
		end)
	end
end

local function bindWorldPrompts()
	local function wireTag(tagName: string, modalName: string)
		local function attach(inst: Instance)
			local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				maid:Connect(prompt.Triggered, function(plr: Player)
					if plr == localPlayer then
						onClick()
						sellConfirmStep = false
						StateController:OpenModal(modalName)
					end
				end)
			end
		end
		for _, inst in CollectionService:GetTagged(tagName) do
			attach(inst)
		end
		maid:Connect(CollectionService:GetInstanceAddedSignal(tagName), attach)
	end

	wireTag("OpenShopStation", "Shop")
	wireTag("OpenWeaponShopStation", "WeaponShop")
	wireTag("OpenSellStation", "SellMonsters")
	wireTag("OpenIndexStation", "Index")
end

function PlotUIController:Init()
	local existingFolder = Workspace:FindFirstChild("ClientPlotMonsters")
	if existingFolder then
		existingFolder:Destroy()
	end
	local rf = Instance.new("Folder")
	rf.Name = "ClientPlotMonsters"
	rf.Parent = Workspace
	roamFolder = rf
	maid:GiveTask(rf)

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlotMonstersUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 15
	gui.Parent = playerGui
	maid:GiveTask(gui)
	-- The narrow drawer can use more of a portrait phone's height than the sell modal.
	UITheme.AttachResponsiveScale(gui, Vector2.new(530, 664))

	local reg = RemotesRegistry.Get()
	local drawer = Instance.new("Frame")
	drawer.Name = "MyMonstersDrawer"
	drawer.Size = UDim2.fromOffset(438, 610)
	drawer.AnchorPoint = Vector2.new(1, 0.5)
	drawer.Position = UDim2.new(1, 502, 0.5, 0)
	drawer.BackgroundColor3 = C.NavyBody
	drawer.Active = true
	drawer.Visible = false
	drawer.Parent = gui
	monstersModal = drawer
	UITheme.AddCorner(drawer, 16)
	UITheme.AddStroke(drawer, C.NearBlack, 4)
	UITheme.AddPanelPolish(drawer, 16, false)
	local header = Instance.new("Frame")
	header.Size = UDim2.fromOffset(438, 61)
	header.Parent = drawer
	UITheme.AddCorner(header, 16)
	UITheme.DecorateHeaderBand(header, "Gold")
	UITheme.Caption(header, "Title", "My Monsters", 14, 7, 410, 44)
	actionButton(drawer, "Collapse", ">", -42, 266, 39, 76, C.RedLight, C.RedDark, function()
		StateController:CloseModals()
	end)
	plotStatsLbl = UITheme.Caption(drawer, "Count", "ON YOUR PLOT", 11, 73, 264, 29, C.GoldLight)
	actionButton(drawer, "Place", "PLACE", 289, 70, 134, 36, C.BlueLight, C.BlueDark, function()
		local char = localPlayer.Character
		local uid = char and char:GetAttribute("HeldMonsterUID")
		if typeof(uid) == "string" then
			plotAction("Equip", uid)
		else
			StateController.ToastReceived:Fire("Select a monster in Monsters first!", UITheme.Colors.GoldLight)
		end
	end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "MonstersList"
	scroll.BackgroundTransparency = 1
	scroll.Size = UDim2.fromOffset(428, 369)
	scroll.Position = UDim2.fromOffset(5, 114)
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = C.GoldLight
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = drawer
	monstersGrid = scroll
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 11)
	layout.Parent = scroll
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 5)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = scroll
	upgradeSlotBtnTitle = actionButton(
		drawer,
		"Upgrade",
		"SLOTS",
		14,
		493,
		200,
		37,
		C.PurpleLight,
		C.PurpleDark,
		function()
			local res = reg.Functions.UpgradePlotSlots:InvokeServer()
			if res and not res.Ok then
				StateController.ToastReceived:Fire(res.Message, C.RedLight)
			end
		end
	)
	actionButton(drawer, "SellMonsters", "SELL BAG", 224, 493, 200, 37, C.RedLight, C.RedDark, function()
		StateController:OpenModal("SellMonsters")
	end)
	actionButton(drawer, "PickupAll", "PICK UP ALL", 224, 541, 200, 55, C.BlueLight, C.BlueDark, function()
		plotAction("PickupAll")
	end)
	actionButton(drawer, "EquipBest", "EQUIP BEST", 14, 541, 200, 55, C.GreenLight, C.GreenDark, function()
		plotAction("EquipBest")
	end)

	-- =========================================================================
	-- "SELL MONSTERS" MONSTER BUYER NPC MODAL (VIEW ALL/BACKPACK/PLOT + SELL ONE / SELL ALL)
	-- =========================================================================
	local sellGui = Instance.new("ScreenGui")
	sellGui.Name = "SellMonstersUI"
	sellGui.ResetOnSpawn = false
	sellGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sellGui.IgnoreGuiInset = true
	sellGui.DisplayOrder = 46
	sellGui.Parent = playerGui
	maid:GiveTask(sellGui)
	UITheme.AttachResponsiveScale(sellGui, Vector2.new(792, 780))
	local sellPanel = UITheme.CreateStorePanel(sellGui, {
		Name = "SellMonstersPopup",
		Title = "Sell Monsters",
		Theme = "Red",
		HeaderHeight = 86,
		Size = UDim2.fromOffset(720, 638),
		ZIndex = 26,
		OnHover = onHover,
		OnClose = function()
			onClick()
			sellConfirmStep = false
			sellConfirmUID = nil
			StateController:CloseModals()
		end,
	})
	sellPopup = sellPanel.Root

	-- Top Summary Bar with stylized Monster Buyer icon + Cash & Backpack Value
	local valCard = Instance.new("Frame")
	valCard.Name = "SummaryBar"
	valCard.Size = UDim2.new(1, 0, 0, 114)
	valCard.Position = UDim2.fromOffset(0, 0)
	valCard.BackgroundColor3 = Color3.new(1, 1, 1)
	UITheme.AddGradient(valCard, Color3.fromHex("313137"), Color3.fromHex("09090B"), 90)
	valCard.BorderSizePixel = 0
	valCard.ZIndex = 27
	valCard.Parent = sellPanel.Body
	UITheme.AddCorner(valCard, 12)
	UITheme.AddStroke(valCard, Color3.new(1, 1, 1), 3, Enum.ApplyStrokeMode.Border)

	local sellIconAsset = AssetsConfig.Icons.coin or AssetsConfig.Icons.sell_monsters
	if sellIconAsset and sellIconAsset ~= "" then
		local sIc = Instance.new("ImageLabel")
		sIc.Name = "BuyerIcon"
		sIc.Size = UDim2.fromOffset(34, 34)
		sIc.Position = UDim2.new(0, 18, 0.68, 0)
		sIc.AnchorPoint = Vector2.new(0, 0.5)
		sIc.BackgroundTransparency = 1
		sIc.Image = sellIconAsset
		sIc.ScaleType = Enum.ScaleType.Fit
		sIc.ZIndex = 28
		sIc.Parent = valCard
	end

	local sVal = UITheme.CreateChunkyLabel(
		valCard,
		"Val",
		"CASH: $0   •   BACKPACK (0): $0",
		UITheme.Colors.GreenLight,
		UITheme.Colors.NearBlack,
		2.5
	)
	local heading =
		UITheme.CreateChunkyLabel(valCard, "Heading", "BACKPACK VALUE", Color3.new(1, 1, 1), Color3.new(), 2)
	heading.Position = UDim2.fromOffset(18, 15)
	heading.Size = UDim2.fromOffset(280, 24)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	sVal.Size = UDim2.fromOffset(278, 43)
	sVal.Position = UDim2.fromOffset(62, 77)

	sVal.AnchorPoint = Vector2.new(0, 0.5)
	sVal.TextXAlignment = Enum.TextXAlignment.Left
	sVal.ZIndex = 28
	sellValueLbl = sVal

	-- Filter Tabs Row (ALL / BACKPACK / ON PLOT) + Safe Note
	local filterRow = Instance.new("Frame")
	filterRow.Name = "FilterRow"
	filterRow.Size = UDim2.new(1, 0, 0, 36)
	filterRow.Position = UDim2.fromOffset(0, 124)
	filterRow.BackgroundTransparency = 1
	filterRow.ZIndex = 27
	filterRow.Parent = sellPanel.Body

	local tabSpecs: { { Key: "All" | "Backpack" | "Plot", Label: string, Top: Color3, Bot: Color3 } } = {
		{ Key = "All", Label = "ALL MONSTERS", Top = UITheme.Colors.BlueLight, Bot = UITheme.Colors.BlueDark },
		{ Key = "Backpack", Label = "BACKPACK", Top = UITheme.Colors.GreenLight, Bot = UITheme.Colors.GreenDark },
		{ Key = "Plot", Label = "ON PLOT", Top = UITheme.Colors.GoldLight, Bot = UITheme.Colors.GoldDark },
	}
	for ti, spec in tabSpecs do
		local tBtn = UITheme.CreateGlossyButton(filterRow, {
			Name = `Filter_{spec.Key}`,
			Text = spec.Label,
			Size = UDim2.fromOffset(140, 34),
			Position = UDim2.fromOffset((ti - 1) * 148, 1),
			TopColor = spec.Top,
			BottomColor = spec.Bot,
			CornerRadius = 10,
			OnClick = function()
				onClick()
				sellFilter = spec.Key
				sellConfirmUID = nil
				refreshSellPopup()
			end,
			OnHover = onHover,
		})
		tBtn.ZIndex = 28
		sellFilterBtns[spec.Key] = tBtn
	end

	local sNote = UITheme.CreateChunkyLabel(
		filterRow,
		"Note",
		"Plot monsters stay safe on Sell All!",
		UITheme.Colors.TextMuted,
		UITheme.Colors.NearBlack,
		1.8
	)
	sNote.Size = UDim2.new(1, -452, 1, 0)
	sNote.Position = UDim2.fromOffset(450, 0)
	sNote.TextXAlignment = Enum.TextXAlignment.Right
	sNote.ZIndex = 28

	-- Scrollable Grid of Owned & Equipped Monsters
	local sellScroll = Instance.new("ScrollingFrame")
	sellScroll.Name = "SellMonstersGrid"
	sellScroll.Size = UDim2.new(1, 0, 1, -166)
	sellScroll.Position = UDim2.fromOffset(0, 166)
	sellScroll.BackgroundTransparency = 1

	sellScroll.BorderSizePixel = 0
	sellScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	sellScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sellScroll.ScrollBarThickness = 8
	sellScroll.ScrollBarImageColor3 = UITheme.Colors.GreenLight
	sellScroll.ZIndex = 27
	sellScroll.Parent = sellPanel.Body
	UITheme.AddCorner(sellScroll, 14)
	sellMonstersGrid = sellScroll

	local sPad = Instance.new("UIPadding")
	sPad.PaddingTop = UDim.new(0, 10)
	sPad.PaddingBottom = UDim.new(0, 10)
	sPad.PaddingLeft = UDim.new(0, 10)
	sPad.PaddingRight = UDim.new(0, 10)
	sPad.Parent = sellScroll

	local sGridLayout = Instance.new("UIGridLayout")
	sGridLayout.CellSize = UDim2.fromOffset(665, 120)
	sGridLayout.CellPadding = UDim2.fromOffset(10, 10)
	sGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sGridLayout.Parent = sellScroll

	local emptyL = UITheme.CreateChunkyLabel(
		sellPanel.Body,
		"EmptyState",
		"No monsters to sell!",
		UITheme.Colors.TextMuted,
		UITheme.Colors.NearBlack,
		2.2
	)
	emptyL.Size = UDim2.new(0.85, 0, 0, 48)
	emptyL.Position = UDim2.new(0.5, 0, 0.5, 10)
	emptyL.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyL.TextWrapped = true
	emptyL.Visible = false
	emptyL.ZIndex = 29
	sellEmptyLbl = emptyL

	-- Backpack sale action inside the summary
	local sellAllBtn, confirmLbl = UITheme.CreateGlossyButton(sellPanel.Body, {
		Name = "SellConfirmBtn",
		Text = "SELL ALL BACKPACK ($0)",
		Size = UDim2.fromOffset(302, 78),
		Position = UDim2.new(1, -18, 0, 57),
		AnchorPoint = Vector2.new(1, 0.5),
		TopColor = Color3.fromHex("B5FF66"),
		BottomColor = Color3.fromHex("42F705"),

		CornerRadius = 14,
		OnClick = function()
			local data = StateController:GetData()
			local mults = StateController:GetMultipliers()
			if not data then
				return
			end
			local bpCount = computeBackpackStats(data, mults)
			if bpCount == 0 then
				AudioController:Play2D("ErrorBuzz")
				StateController.ToastReceived:Fire("No monsters in your Backpack to sell!", UITheme.Colors.RedLight)
				return
			end
			if not sellConfirmStep then
				onClick()
				sellConfirmStep = true
				refreshSellPopup()
				return
			end
			sellConfirmStep = false
			sellConfirmUID = nil
			AudioController:Play2D("CashRegister")
			task.spawn(function()
				local res = reg.Functions.MonsterPlotAction:InvokeServer("SellAllBackpack")
				if typeof(res) == "table" and res.Message then
					StateController.ToastReceived:Fire(
						res.Message,
						if res.Ok then UITheme.Colors.GoldLight else UITheme.Colors.RedLight
					)
				end
			end)
		end,
		OnHover = onHover,
	})
	sellAllBtn.ZIndex = 29
	sellConfirmTitle = confirmLbl
end

function PlotUIController:Start()
	bindWorldPrompts()
	watchLobbyPlots()

	maid:GiveTask(StateController.DataChanged:Connect(function(data, mults)
		rebuildMonstersGrid(data, mults)
		if sellPopup and sellPopup.Visible then
			refreshSellPopup()
		end

		-- Re-sync rendered plot monsters live whenever Settings toggles change!
		local vm, vo, an = getClientPlotVisualSettings()
		local sig = `{vm}|{vo}|{an}`
		if sig ~= lastVisualSettingsSig then
			lastVisualSettingsSig = sig
			resyncAllPlots()
		end
	end))

	maid:GiveTask(StateController.ModalChanged:Connect(function(modalName: string?)
		local drawer = monstersModal
		local open = modalName == "Monsters"
		if drawer and (open or drawer.Visible) then
			if drawerTween then
				drawerTween:Cancel()
			end
			if open then
				if monstersGrid then
					monstersGrid.CanvasPosition = Vector2.zero
				end
				local data = StateController:GetData()
				if data then
					rebuildMonstersGrid(data, StateController:GetMultipliers())
				end
				drawer.Visible = true
			end
			local slide = TweenService:Create(
				drawer,
				TweenInfo.new(
					0.32,
					if open then Enum.EasingStyle.Back else Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out
				),
				{
					Position = UDim2.new(1, if open then -5 else 502, 0.5, 0),
				}
			)
			drawerTween = slide
			slide.Completed:Once(function(status)
				if status == Enum.PlaybackState.Completed and drawerTween == slide and not open then
					drawer.Visible = false
				end
			end)
			slide:Play()
		end
		if sellPopup then
			local selling = modalName == "SellMonsters"
			if selling then
				sellConfirmStep = false
				sellConfirmUID = nil
				refreshSellPopup()
				sellPopup.Visible = true
				UITheme.AnimateModalOpen(sellPopup)
			elseif sellPopup.Visible then
				sellConfirmUID = nil
				UITheme.AnimateModalClose(sellPopup)
			end
		end
		if modalName ~= nil then
			setHoveredPlotAgent(nil)
		end
	end))

	-- Click/tap a roaming plot monster to reveal its $/s income & play a cute hop!
	maid:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			local huntState = localPlayer:GetAttribute("HuntState")
			if (huntState and huntState ~= "Idle") or StateController:GetActiveModal() ~= nil then
				return
			end
			local hitAgent = raycastPlotMonsterAt(UserInputService:GetMouseLocation())
			if hitAgent then
				local now = os.clock()
				if now < hitAgent.ClickRevealUntil then
					hitAgent.ClickRevealUntil = 0
				else
					hitAgent.ClickRevealUntil = now + 4.5
				end
				local char = localPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local fleeFrom: Vector3? = if hrp and hrp:IsA("BasePart") then hrp.Position else nil
				MonsterAnimatorController:TriggerPanic(hitAgent.Model, 2.2, fleeFrom)
				AudioController:Play2D("UIHover", 1.15)
			end
		end
	end)

	-- Hover $/s detection (movement & procedural animation run in unified RenderStepped MonsterAnimatorController)
	maid:Connect(RunService.Heartbeat, function(_dt: number)
		local huntState = localPlayer:GetAttribute("HuntState")
		local inLobby = (not huntState or huntState == "Idle") and StateController:GetActiveModal() == nil
		if inLobby then
			local hitAgent = raycastPlotMonsterAt(UserInputService:GetMouseLocation())
			setHoveredPlotAgent(hitAgent)
		else
			setHoveredPlotAgent(nil)
		end
		updatePlotIncomeTags()
	end)

	local data = StateController:GetData()
	if data then
		rebuildMonstersGrid(data, StateController:GetMultipliers())
	end
end

return PlotUIController
