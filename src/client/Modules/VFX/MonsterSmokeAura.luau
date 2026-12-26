--!strict
-- Ambient effects for live models only. The animator owns the lifetime of each track.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Rarities = require(ReplicatedStorage.Config.Rarities)
local Monsters = require(ReplicatedStorage.Config.Monsters)

local MonsterSmokeAura = {}
local mobile = UserInputService.TouchEnabled
local MAX_VISIBLE = if mobile then 4 else 10

local INTERVAL = 0.22
local LEGACY = { VortexAura = true, ScarletMantle = true, VoidMantle = true }
local rgb = Color3.fromRGB

type Palette = { base: Color3, plume: Color3, spark: Color3 }
type State = {
	onScreen: boolean,
	body: BasePart,
	palette: Palette,
	original: { [ParticleEmitter]: boolean },
	mounts: { Attachment },
	scale: number,
	distance: number,
	selected: boolean,
	halo: ImageLabel?,
	destroying: RBXScriptConnection?,
}
local active: { [Model]: State } = {}
local running = false

local function paletteFor(model: Model): Palette?
	local id = model:GetAttribute("SpeciesId")
	if id == "aurora_stag" then
		return { base = rgb(91, 54, 196), plume = rgb(73, 255, 206), spark = rgb(239, 191, 255) }
	elseif id == "blizzard_yeti" or model:GetAttribute("IsBlizzardSpecial") == true then
		return { base = rgb(38, 92, 227), plume = rgb(161, 248, 255), spark = rgb(255, 94, 131) }
	end
	local species = if typeof(id) == "string" then Monsters.Get(id) else nil
	local rarity = model:GetAttribute("Rarity") or (if species then species.Rarity else nil)
	for _, r in Rarities.List do
		if r.Id == rarity and r.Order >= Rarities.ById.Mythic.Order then
			if r.Id == "Secret" then
				return { base = r.DarkColor, plume = rgb(124, 62, 218), spark = r.LightColor }
			end
			return { base = r.DarkColor, plume = r.PrimaryColor, spark = r.LightColor }
		end
	end
	return nil
end

-- Overflow actors keep a moving smoke layer without extra particle slots.
local function updateHalo(state: State, scale: number)
	local halo = state.halo
	if not halo then
		local gui = Instance.new("BillboardGui")
		gui.Name = "MonsterMist"
		gui.Archivable = false
		gui.Size = UDim2.fromScale(scale * 2, scale * 2)
		gui.StudsOffset = Vector3.new(0, -scale * 0.2, 0)
		halo = Instance.new("ImageLabel")
		halo.BackgroundTransparency = 1
		halo.Size = UDim2.fromScale(1, 1)
		halo.Image = "rbxasset://textures/particles/smoke_main.dds"
		halo.ImageColor3 = state.palette.plume
		halo.Parent = gui
		gui.Parent = state.body
		state.halo = halo
	end
	local t = os.clock()
	halo.Rotation = (t * 32) % 360
	halo.ImageTransparency = 0.39 + 0.12 * math.sin(t * 3)
end

local function clear(state: State)
	local halo = state.halo
	if halo then
		if halo.Parent then
			halo.Parent:Destroy()
		end
		state.halo = nil
	end
	for _, mount in state.mounts do
		for _, child in mount:GetChildren() do
			if child:IsA("ParticleEmitter") then
				child.Enabled = false
				child:Clear()
			end
		end
		mount:Destroy()
	end
	table.clear(state.mounts)
	state.scale = 0
end

local function attach(state: State, scale: number)
	local palette = state.palette
	-- Each side curls away from the torso. Keep the face and overhead label clear.
	for side = -1, 1, 2 do
		local vent = Instance.new("Attachment")
		vent.Name = "MonsterSmokeVent"
		vent.Archivable = false
		vent.Position = Vector3.new(side * scale * 0.43, -scale * 0.29, scale * 0.07)
		vent.Parent = state.body
		table.insert(state.mounts, vent)
		local mist = Instance.new("ParticleEmitter")
		mist.Name = "MonsterSmoke"
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.LockedToPart = true
		mist.LightInfluence = 0
		mist.LightEmission = 0.18
		mist.Color = ColorSequence.new(palette.base, palette.plume)
		mist.Rate = if mobile then 4 else 8
		mist.Lifetime = NumberRange.new(0.78, 1.12)
		mist.Speed = NumberRange.new(0.37 * scale, 0.69 * scale)
		mist.Acceleration = Vector3.new(side * 0.29, 0.14, 0) * scale
		mist.SpreadAngle = Vector2.new(22, 18)
		mist.Rotation = NumberRange.new(-180, 180)
		mist.RotSpeed = NumberRange.new(68 * side)
		mist.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.24 * scale),
			NumberSequenceKeypoint.new(0.54, 0.76 * scale),
			NumberSequenceKeypoint.new(1, 0.96 * scale),
		})
		mist.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.19, 0.29),
			NumberSequenceKeypoint.new(0.56, 0.51),
			NumberSequenceKeypoint.new(1, 1),
		})
		mist.Parent = vent
		local spark = Instance.new("ParticleEmitter")
		spark.Name = "MonsterEmbers"
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.LockedToPart = true
		spark.LightEmission = 0.92
		spark.Color = ColorSequence.new(palette.spark, palette.plume)
		spark.Rate = if mobile then 2 else 4
		spark.Lifetime = NumberRange.new(0.49, 0.88)
		spark.Speed = NumberRange.new(0.62 * scale, 1.18 * scale)
		spark.SpreadAngle = Vector2.new(23, 18)
		spark.RotSpeed = NumberRange.new(-100, 100)
		spark.Size = NumberSequence.new(0.15 * scale, 0.025 * scale)
		spark.Transparency = NumberSequence.new(0.09, 1)
		spark.Parent = vent
	end
	state.scale = scale
end

local function nearer(a: State, b: State): boolean
	if a.onScreen ~= b.onScreen then
		return a.onScreen
	end
	return a.distance < b.distance
end

local function refresh()
	local camera = workspace.CurrentCamera
	local candidates: { State } = {}
	for model, state in active do
		state.selected = false
		local body = state.body
		if
			camera
			and model:IsDescendantOf(workspace)
			and body.Parent
			and body.Transparency < 0.94
			and body.LocalTransparencyModifier < 0.94
		then
			local distance = (body.Position - camera.CFrame.Position).Magnitude
			do
				local _, visible = camera:WorldToViewportPoint(body.Position)
				state.onScreen = visible
				-- Hysteresis within a visibility group prevents slot churn at the cutoff.
				state.distance = distance * (if state.scale > 0 then 0.9 else 1)
				table.insert(candidates, state)
			end
		end
	end
	table.sort(candidates, nearer)
	local count = math.min(MAX_VISIBLE, #candidates)
	for i, candidate in candidates do
		candidate.selected = true
		if i > count and candidate.scale > 0 then
			clear(candidate)
		end
	end
	-- Clear outgoing particles before spending their slots on new models.
	for _, state in active do
		if not state.selected and (state.scale > 0 or state.halo) then
			clear(state)
		end
	end
	for i, state in candidates do
		local size = state.body.Size
		local scale = math.clamp(math.max(size.X, size.Y), 0.45, 13)
		if i > count then
			updateHalo(state, scale)
		elseif math.abs(scale - state.scale) > 0.14 * scale then
			clear(state)
			attach(state, scale)
		end
	end
end

function MonsterSmokeAura.untrack(model: Model)
	local state = active[model]
	if not state then
		return
	end
	active[model] = nil
	if state.destroying then
		state.destroying:Disconnect()
	end
	clear(state)
	for emitter, enabled in state.original do
		if emitter.Parent then
			emitter.Enabled = enabled
		end
	end
end

function MonsterSmokeAura.track(model: Model)
	if active[model] or model:HasTag("MysteryAuraTarget") then
		return
	end
	local palette = paletteFor(model)
	local body = model:FindFirstChild("Body")
	if not palette or not body or not body:IsA("BasePart") then
		return
	end
	local state: State = {
		onScreen = false,
		body = body,
		palette = palette,
		original = {},
		mounts = {},
		scale = 0,
		distance = 0,
		selected = false,
		halo = nil,
		destroying = nil,
	}
	for _, effect in body:GetDescendants() do
		if effect:IsA("ParticleEmitter") and LEGACY[effect.Name] then
			state.original[effect] = effect.Enabled
			effect.Enabled = false
			effect:Clear()
		end
	end
	active[model] = state
	state.destroying = model.Destroying:Connect(function()
		MonsterSmokeAura.untrack(model)
	end)
	if running then
		return
	end
	running = true
	task.defer(function()
		while next(active) do
			refresh()
			task.wait(INTERVAL)
		end
		running = false
	end)
end
return MonsterSmokeAura
