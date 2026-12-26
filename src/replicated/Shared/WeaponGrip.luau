--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Config")
local WeaponMotion = require(Config:WaitForChild("WeaponMotion"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local Grip = {}

function Grip.hand(char: Model, side: "Right" | "Left"): BasePart?
	local primaryName = if side == "Right" then "RightHand" else "LeftHand"
	local r6Name = if side == "Right" then "Right Arm" else "Left Arm"
	local hand = char:FindFirstChild(primaryName)
		or char:FindFirstChild(r6Name)
		or (if side == "Right" then (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) else nil)
	if hand and hand:IsA("BasePart") then
		return hand
	end
	return nil
end

local function computeGripC0(hand: BasePart, side: "Right" | "Left", weaponId: string): CFrame
	-- Use the character's built-in GripAttachment position (works on all R15 bundles & R6 rigs)
	local attName = if side == "Right" then "RightGripAttachment" else "LeftGripAttachment"
	local gripAtt = hand:FindFirstChild(attName)
	local palmPos: Vector3
	if gripAtt and gripAtt:IsA("Attachment") then
		palmPos = gripAtt.Position
	elseif hand.Name == "Right Arm" or hand.Name == "Left Arm" then
		palmPos = Vector3.new(0, -1.0, 0)
	else
		palmPos = Vector3.new(0, -0.15, 0)
	end

	-- VoxelWeapons axis convention: +Y = handle->tip, +X = cutting edge (mirrored offhand: -X), +/-Z = blade flat.
	-- Keep the bevel forward on both hands. Cant moves the tip clear of the shoulder.
	local yawDeg = if side == "Right" then 90 else -90
	local cantDeg = if side == "Right" then -18 else 18
	-- Compensate the weapon-specific shoulder and elbow lift. A fixed grip
	-- lets the tip swing back toward the shoulder on high-elbow stances.
	local idle = WeaponMotion.Get(weaponId).Idle
	local pitch = -(idle.X + idle.Z - 12 + 38)
	return CFrame.new(palmPos)
		* CFrame.Angles(math.rad(pitch), 0, math.rad(cantDeg))
		* CFrame.Angles(0, math.rad(yawDeg), 0)
end

-- These meshes have their cutting edge on -X. Rotate on the model side
-- so wrist animations keep their original axes and the palm stays fixed.
local reversedEdges: { [string]: boolean } = {
	["01B"] = true, -- Solar Crown
	["06"] = true, -- Tidal Cutlass
	["07"] = true, -- Frostfang
	["10"] = true, -- Rift Reaver
}

function Grip.mount(
	char: Model,
	hand: BasePart,
	model: Model,
	modelName: string,
	swCfg: WeaponsConfig.WeaponConfig,
	side: "Right" | "Left"
): boolean
	model.Name = modelName
	model:SetAttribute("WeaponId", swCfg.Id)
	model:SetAttribute("HandSide", side)
	local handle = model.PrimaryPart
	if not handle then
		model:Destroy()
		return false
	end

	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.Massless = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
		end
	end

	local gripC0 = computeGripC0(hand, side, swCfg.Id)
	local variant = model:GetAttribute("PilotVariant")
	local gripC1 = if reversedEdges[variant] then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	model.Parent = char
	model:PivotTo(hand.CFrame * gripC0 * gripC1:Inverse())

	local motor = Instance.new("Motor6D")
	motor.Name = if side == "Right" then "RightWeaponGripMotor" else "LeftWeaponGripMotor"
	motor.Part0 = hand
	motor.Part1 = handle
	motor.C0 = gripC0
	motor.C1 = gripC1
	motor.Parent = handle
	return true
end

return Grip
