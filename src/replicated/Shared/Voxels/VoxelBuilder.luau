--!strict

-- Shared Voxel + Classic Studs 3D Asset & Billboard Builder (Item 1 & Item 3 Visual Overhaul).
-- Lives in ReplicatedStorage.Shared.Modules so BOTH Server (World/Plots/Corridor) and
-- Client (ViewportFrame 3D Hotbar Icons, Weapon Shop 3D previews, Cinematics) share the exact same models!
--
-- Features:
--   - Uniform Classic Studs on all visible surfaces (Top/Bottom/Left/Right/Front/Back Studs option)
--   - High-detail multi-voxel Monsters (distinct snout, eyes+pupils, ears/horns/antlers, mane/spots, wings, claws, articulated legs & stepped tails)
--   - High-detail stepped Voxel Weapons (pommel gem, wrapped grip, winged crossguard, fuller ridge, glowing neon edge, stepped voxel tip)
--   - Visual Mutations: Gold, Frost, Luminous, Rainbow with sparkling ParticleEmitter & spinning star glint!
--   - Stud-scaled BillboardGui helper using actual Model:GetExtentsSize().Y + MaxDistance <= 90 so labels NEVER overlap or clip!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))
local VoxelWeapons = require(script.Parent:WaitForChild("VoxelWeapons"))
local VoxelMonsters = require(script.Parent:WaitForChild("VoxelMonsters"))
local VoxelEggs = require(script.Parent:WaitForChild("VoxelEggs"))

export type MutationId = Types.MutationId
export type SizeTierId = Types.SizeTierId
export type EggVariant = VoxelEggs.EggVariant

local VoxelBuilder = {}

-- Re-export core helpers (Studs 6 faces, Size Tier scale, Visual Mutation) for convenience
VoxelBuilder.Core = VoxelCore
VoxelBuilder.Weapons = VoxelWeapons
VoxelBuilder.Monsters = VoxelMonsters
VoxelBuilder.Eggs = VoxelEggs
VoxelBuilder.ApplyStuds6 = VoxelCore.ApplyStuds6
VoxelBuilder.GetSizeScale = VoxelCore.GetSizeScale
VoxelBuilder.NormalizeSizeTier = VoxelCore.NormalizeSizeTier
VoxelBuilder.ScaleModelToTier = VoxelCore.ScaleModelToTier
VoxelBuilder.ApplyVisualMutation = VoxelCore.ApplyVisualMutation

-- Applies uniform Classic Studs texture styling cleanly to any BasePart (delegates to VoxelCore)
function VoxelBuilder.ApplyStuds(p: BasePart, allSides: boolean?)
	VoxelCore.ApplyStuds(p, allSides)
end

function VoxelBuilder.MakeBlock(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	anchored: boolean?,
	canCollide: boolean?,
	studsAllSides: boolean?
): Part
	return VoxelCore.MakeBlock(parent, name, size, color, material, anchored, canCollide, studsAllSides)
end

-- =============================================================================
-- STUDS-BASED BILLBOARD HELPER (Item 3: ZERO OVERLAP, SCALES NATURALLY WITH DISTANCE)
-- =============================================================================

export type StudBillboardSpec = {
	Name: string?,
	WidthStuds: number,
	HeightStuds: number,
	ExtraHeightStuds: number?,
	MaxDistance: number?,
	AlwaysOnTop: boolean?,
	Lines: { { Text: string, Color: Color3, ScaleWeight: number? } },
}

-- Attaches a crisp Stud-sized BillboardGui right above the true visual top of any Model or BasePart
function VoxelBuilder.AttachStudBillboard(target: Model | BasePart, spec: StudBillboardSpec): BillboardGui?
	local adornee: BasePart? = nil
	local topOffsetY = 2.0

	if target:IsA("Model") then
		adornee = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart")
		if adornee then
			local extentsSize = target:GetExtentsSize()
			local boxCF, boxSize = target:GetBoundingBox()
			local topFromBox = (boxCF.Position.Y + boxSize.Y * 0.5) - adornee.Position.Y
			topOffsetY = math.max(extentsSize.Y * 0.5, topFromBox, 1.0)
		end
	else
		adornee = target
		topOffsetY = target.Size.Y * 0.5
	end

	if not adornee then
		return nil
	end

	local bbName = spec.Name or "StudBillboard"
	local old = adornee:FindFirstChild(bbName)
	if old then
		old:Destroy()
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = bbName
	bb.Adornee = adornee
	-- Strictly Studs-based size: UDim2.fromScale(widthStuds, heightStuds) (equivalent to UDim2.new(w, 0, h, 0))
	bb.Size = UDim2.fromScale(spec.WidthStuds, spec.HeightStuds)
	bb.StudsOffset = Vector3.zero
	bb.StudsOffsetWorldSpace = Vector3.new(0, topOffsetY + (spec.ExtraHeightStuds or 1.4), 0)
	bb.MaxDistance = math.min(spec.MaxDistance or 90, 90)
	bb.AlwaysOnTop = if spec.AlwaysOnTop ~= nil then spec.AlwaysOnTop else false
	bb.LightInfluence = 0
	bb.ClipsDescendants = false
	bb.Parent = adornee

	local totalWeight = 0
	for _, line in spec.Lines do
		totalWeight += (line.ScaleWeight or 1)
	end
	totalWeight = math.max(0.01, totalWeight)

	local lineCount = #spec.Lines
	local gap = if lineCount > 1 then 0.03 else 0
	local usableScale = math.max(0.1, 1 - gap * (lineCount - 1))
	local curY = 0
	for idx, line in spec.Lines do
		local frac = ((line.ScaleWeight or 1) / totalWeight) * usableScale
		local lbl = Instance.new("TextLabel")
		lbl.Name = `Line_{idx}`
		lbl.Position = UDim2.fromScale(0, curY)
		lbl.Size = UDim2.fromScale(1, frac)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.Text = line.Text
		lbl.TextColor3 = line.Color
		lbl.TextScaled = true
		lbl.Parent = bb

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(12, 14, 20)
		stroke.Thickness = 2.8
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = lbl

		curY += frac + gap
	end

	return bb
end

-- =============================================================================
-- VISUAL MUTATION VFX (delegated to VoxelCore)
-- =============================================================================

function VoxelBuilder.AttachMutationVFX(root: BasePart, mutation: MutationId, modelScale: number)
	VoxelCore.AttachMutationVFX(root, mutation, modelScale)
end

-- =============================================================================
-- 1. DETAILED VOXEL WEAPON BUILDER (delegated to VoxelWeapons)
-- =============================================================================

function VoxelBuilder.CreateWeaponModel(weaponId: string, anchored: boolean): Model
	return VoxelWeapons.CreateWeaponModel(weaponId, anchored)
end

-- =============================================================================
-- 2. VOXEL EGG MODEL (delegated to VoxelEggs: VoxelEgg_Normal & VoxelEgg_Massive)
-- =============================================================================

function VoxelBuilder.CreateNormalEgg(primaryColor: Color3?, accentColor: Color3?, scale: number?): Model
	return VoxelEggs.CreateNormalEgg(primaryColor, accentColor, scale)
end

function VoxelBuilder.CreateMassiveEgg(primaryColor: Color3?, accentColor: Color3?, scale: number?): Model
	return VoxelEggs.CreateMassiveEgg(primaryColor, accentColor, scale)
end

function VoxelBuilder.CreateVoxelEgg(
	primaryColor: Color3?,
	accentColor: Color3?,
	scale: number?,
	variant: EggVariant?
): Model
	return VoxelEggs.CreateVoxelEgg(primaryColor, accentColor, scale, variant)
end

return VoxelBuilder
