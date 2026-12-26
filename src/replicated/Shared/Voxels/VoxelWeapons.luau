--!strict
-- The FBX exports and these native assemblies share the same front-plane polygons.
local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))
type Blade = {
	Tier: number,
	Tip: Vector3,
	Spine: { Vector2 },
	AuraPath: { Vector2 },
	Palette: { Color3 },
	Shapes: { { number } },
}
local STYLES: { [string]: Blade } = require(script.Parent:WaitForChild("BladeGeometry"))
local VoxelWeapons = { OffhandSpacing = 1.65 }

export type CreateOptions = {
	SingleBlade: boolean?,
	MirrorOffhand: boolean?,
	HandleOnly: boolean?,
}

VoxelWeapons.Aliases = {
	wooden_blade = "wooden_katana",
	bandit_dagger = "iron_kunai_blade",
	bush_machete = "twin_fang_blades",
	ridge_claymore = "twin_fang_blades",
	riptide_blade = "gale_wind_katana",
	glacier_greatsword = "frostbite_greatsword",
	stormcaller_odachi = "stormbreaker_odachi",
	hexblade_katana = "void_rift_katana",
	overdrive_saber = "stormbreaker_odachi",
	magma_core_blade = "sunstone_cleaver",
	phoenix_blade = "sunstone_cleaver",
	dragonbone_slayer = "crimson_demon_blade",
	void_reaper_blade = "void_rift_katana",
	celestial_eclipse = "celestial_rail_blade",
} :: { [string]: string }

local DUAL_WIELD_STYLES: { [string]: boolean } = {
	twin_fang_blades = true,
}

function VoxelWeapons.ResolveStyle(weaponId: string): string
	if STYLES[weaponId] then
		return weaponId
	end
	return VoxelWeapons.Aliases[weaponId] or "wooden_katana"
end

function VoxelWeapons.IsDualWield(weaponId: string): boolean
	local styleId = VoxelWeapons.ResolveStyle(weaponId)
	return DUAL_WIELD_STYLES[styleId] == true
end

-- Interpolate the same centreline used for the metal and its moving glints.
function VoxelWeapons.SpineX(id: string, t: number): number
	local points = STYLES[VoxelWeapons.ResolveStyle(id)].Spine
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if t <= b.Y then
			return a.X + (b.X - a.X) * math.clamp((t - a.Y) / (b.Y - a.Y), 0, 1)
		end
	end
	return points[#points].X
end

-- Parameterize by distance so long arcs, hooks and rings have uniform density.
local lengths: { [string]: { number } } = {}
function VoxelWeapons.AuraPoint(id: string, t: number): Vector3
	local styleId = VoxelWeapons.ResolveStyle(id)
	local points = STYLES[styleId].AuraPath
	local distances = lengths[styleId]
	if not distances then
		distances = { 0 }
		for i = 2, #points do
			distances[i] = distances[i - 1] + (points[i] - points[i - 1]).Magnitude
		end
		lengths[styleId] = distances
	end
	local target = math.clamp(t, 0, 1) * distances[#points]
	for i = 2, #points do
		if target <= distances[i] then
			local span = distances[i] - distances[i - 1]
			local p = points[i - 1]:Lerp(points[i], if span > 0 then (target - distances[i - 1]) / span else 0)
			return Vector3.new(p.X, p.Y, 0)
		end
	end
	local last = points[#points]
	return Vector3.new(last.X, last.Y, 0)
end

-- Each imported template is a four-piece assembly in palm coordinates.
-- Only use complete sets. A missing or late template leaves the native blade intact.
local variants: { [string]: string } = {
	wooden_katana = "01B",
	twin_fang_blades = "08A",
	astral_chakram = "13B",
	iron_kunai_blade = "02",
	gale_wind_katana = "03",
	dusk_mace = "04",
	sunstone_cleaver = "05",
	coral_fan = "06",
	frostbite_greatsword = "07",
	stormbreaker_odachi = "09",
	void_rift_katana = "10",
	dragon_halberd = "11",
	crimson_demon_blade = "12",
	celestial_rail_blade = "14",
	glacial_sovereign = "15",
}
local function mountPilot(
	id: string,
	model: Model,
	handle: BasePart,
	anchored: boolean,
	left: boolean,
	pair: boolean
): boolean
	local variant = variants[id]
	if not variant then
		return false
	end
	local library = game:GetService("ReplicatedStorage"):FindFirstChild("WeaponPilot")
	local template = library and library:FindFirstChild(variant)
	if not template then
		return false
	end
	local hands = { if left then "Left" else "Right" }
	if pair then
		table.insert(hands, if left then "Right" else "Left")
	end
	for _, side in hands do
		local group = template:FindFirstChild(side)
		if not group or #group:GetChildren() ~= (if #variant == 2 then 1 else 4) then
			return false
		end
		for _, piece in group:GetChildren() do
			if not piece:IsA("MeshPart") then
				return false
			end
		end
	end
	for i, side in hands do
		for _, source in (template:FindFirstChild(side) :: Instance):GetChildren() do
			local piece = source:Clone() :: MeshPart
			local cf = CFrame.new(if i == 2 then -VoxelWeapons.OffhandSpacing else 0, 0, 0) * piece.CFrame
			piece.Massless = true
			piece.Anchored = anchored
			piece.CanQuery = false
			piece.CanTouch = false
			piece.CanCollide = false
			piece.CastShadow = false
			if anchored then
				piece.CFrame = cf
			else
				VoxelCore.WeldTo(handle, piece, cf)
			end
			piece.Parent = model
		end
	end
	handle.Transparency = 1
	model:SetAttribute("PilotVariant", variant)
	return true
end

local function assemble(weaponId: string, anchored: boolean, options: CreateOptions?, existingGrip: BasePart?): Model
	local styleId = VoxelWeapons.ResolveStyle(weaponId)
	local style = STYLES[styleId]
	local model = Instance.new("Model")
	model.Name = `Weapon_{weaponId}`
	model:SetAttribute("WeaponId", weaponId)
	model:SetAttribute("WeaponStyle", styleId)
	model:SetAttribute("WeaponTier", style.Tier)
	local handle = existingGrip or Instance.new("Part")

	local function mount(part: BasePart, size: Vector3, cf: CFrame, slot: number)
		part.Size = size
		part.Color = style.Palette[slot]
		part.Material = if slot >= 4
			then Enum.Material.Neon
			elseif slot == 1 and part == handle then Enum.Material.SmoothPlastic
			else Enum.Material.Metal
		part.Anchored = anchored
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
		if part ~= handle then
			part.Name = if slot >= 4 then "Lumen" elseif slot == 3 then "Inlay" else "Facet"
			if anchored then
				part.CFrame = cf
			else
				VoxelCore.WeldTo(handle, part, cf)
			end
		end
	end
	if not existingGrip then
		mount(handle, Vector3.new(0.22, 1.04, 0.21), CFrame.identity, 1)
		handle.Name = "Handle"
		handle.CFrame = CFrame.identity
		model.PrimaryPart = handle
	end

	-- Split a triangle on the altitude to its longest side. A wedge rises towards +Z.
	local function triangle(a: Vector3, b: Vector3, c: Vector3, depth: number, slot: number)
		local ab, bc, ca = (a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude
		if bc >= ab and bc >= ca then
			a, b, c = b, c, a
		elseif ca >= ab then
			a, b, c = c, a, b
		end
		local axis = (b - a).Unit
		local foot = a + axis * (c - a):Dot(axis)
		local rise = c - foot
		if rise.Magnitude < 0.001 then
			return
		end
		for _, endPoint in { a, b } do
			local run = foot - endPoint
			if run.Magnitude > 0.001 then
				local cf = CFrame.fromMatrix((endPoint + c) * 0.5, rise.Unit:Cross(run.Unit), rise.Unit, run.Unit)
				mount(Instance.new("WedgePart"), Vector3.new(depth, rise.Magnitude, run.Magnitude), cf, slot)
			end
		end
	end

	local function forge(mirror: number, offset: number)
		for i, shape in style.Shapes do
			-- Shape 1 is the grip, already represented by the primary part.
			if i == 1 and offset == 0 then
				continue
			end
			local slot, depth = shape[1], shape[2]
			local a = Vector3.new(shape[3] * mirror + offset, shape[4], 0)
			local b = Vector3.new(shape[5] * mirror + offset, shape[6], 0)
			local c = Vector3.new(shape[7] * mirror + offset, shape[8], 0)
			if #shape == 10 then
				local d = Vector3.new(shape[9] * mirror + offset, shape[10], 0)
				local edge, width = b - a, d - a
				if math.abs(edge.Unit:Dot(width.Unit)) < 0.001 and (a + c - b - d).Magnitude < 0.001 then
					local cf = CFrame.fromMatrix((a + c) * 0.5, edge.Unit, Vector3.new(-edge.Unit.Y, edge.Unit.X, 0))
					mount(Instance.new("Part"), Vector3.new(edge.Magnitude, width.Magnitude, depth), cf, slot)
					continue
				end
				triangle(a, c, d, depth, slot)
			end
			triangle(a, b, c, depth, slot)
		end
	end
	local mirror = if options and options.MirrorOffhand then -1 else 1
	if options and options.HandleOnly then
		model:SetAttribute("ClientBlade", true)
		-- Grip.mount needs the variant before the client attaches the visible mesh.
		model:SetAttribute("PilotVariant", variants[weaponId])
	else
		local pair = anchored and VoxelWeapons.IsDualWield(styleId) and not (options and options.SingleBlade)
		if not mountPilot(weaponId, model, handle, anchored, mirror < 0, pair) then
			forge(mirror, 0)
			if pair then
				forge(-mirror, -VoxelWeapons.OffhandSpacing)
			end
		end
	end
	if existingGrip then
		return model
	end
	local tip = style.Tip * Vector3.new(mirror, 1, 1)
	local hilt = Vector3.new(0, 0.56, 0)
	for name, pos in
		{
			GripAttachment = Vector3.zero,
			HiltAttachment = hilt,
			BladeMidAttachment = Vector3.new(VoxelWeapons.SpineX(styleId, 0.5) * mirror, (hilt.Y + tip.Y) * 0.5, 0),
			TipAttachment = tip,
		}
	do
		local att = Instance.new("Attachment")
		att.Name = name
		att.Position = pos
		att.Parent = handle
	end
	return model
end

function VoxelWeapons.CreateWeaponModel(weaponId: string, anchored: boolean, options: CreateOptions?): Model
	return assemble(weaponId, anchored, options, nil)
end

-- The server replicates the equipped grip and its attachments only.
function VoxelWeapons.MountDetails(weaponId: string, handle: BasePart, left: boolean): Model
	local details = assemble(weaponId, false, { MirrorOffhand = left }, handle)
	details.Name = "BladeDetails"
	details.Parent = handle
	return details
end

function VoxelWeapons.CreateOffhandWeaponModel(weaponId: string, anchored: boolean, options: CreateOptions?): Model
	local merged: CreateOptions = {
		SingleBlade = true,
		MirrorOffhand = true,
		HandleOnly = if options then options.HandleOnly else false,
	}
	local model = VoxelWeapons.CreateWeaponModel(weaponId, anchored, merged)
	model:SetAttribute("HandSide", "Left")
	return model
end

return VoxelWeapons
