--!strict

-- A blueprint stores already-merged rectangular voxels in joint-local coordinates.
-- Each named block can itself be a parent, so rotating a jaw also rotates its teeth.
local VoxelCore = require(script.Parent:WaitForChild("VoxelCore"))

export type Block = {
	Name: string,
	Parent: string,
	Key: string,
	Size: Vector3,
	Offset: CFrame,
}

export type VoxelMonsterBlueprint = {
	VoxelSize: number,
	Palette: { [string]: Color3 },
	Assemblies: { Block },
}

local VoxelModel = {}

function VoxelModel.Build(model: Model, blueprint: VoxelMonsterBlueprint, scale: number): { HipHeight: number }
	local unit = blueprint.VoxelSize * scale
	local parts: { [string]: Part } = {}
	local low = 0
	for _, block in blueprint.Assemblies do
		local size = block.Size * unit
		local key = block.Key
		local isBody = block.Name == "Body"
		local part = VoxelCore.MakeBlock(
			model,
			block.Name,
			size,
			blueprint.Palette[key],
			if key == "G" then Enum.Material.Neon else Enum.Material.Plastic,
			isBody,
			false,
			false
		)
		if block.Name:match("^Orbit") then
			part.Shape = Enum.PartType.Cylinder
			part.Transparency = 0.28
		elseif block.Name:match("^Wheel") then
			part.Shape = Enum.PartType.Cylinder
		elseif block.Name == "Bell" or block.Name == "Dome" or block.Name == "Jelly" or block.Name == "Cranium" then
			part.Shape = Enum.PartType.Ball
		end
		part.Massless = not isBody
		part.CanTouch = false
		if key == "K" or key == "W" or key == "G" then
			part:SetAttribute("KeepColor", true)
		end
		if isBody then
			model.PrimaryPart = part
		else
			local offset = block.Offset
			VoxelCore.WeldTo(parts[block.Parent], part, CFrame.new(offset.Position * unit) * offset.Rotation)
		end
		parts[block.Name] = part

		-- Project all three oriented half axes onto Y, including chained joint rotations.
		local cf = part.CFrame
		local height = math.abs(cf.RightVector.Y) * size.X
			+ math.abs(cf.UpVector.Y) * size.Y
			+ math.abs(cf.LookVector.Y) * size.Z
		low = math.min(low, cf.Y - height * 0.5)
	end
	model:SetAttribute("IsVoxelModelGrid", true)
	return { HipHeight = -low + 0.06 * scale }
end

return VoxelModel
