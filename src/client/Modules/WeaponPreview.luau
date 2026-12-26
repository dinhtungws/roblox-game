--!strict
-- ViewportFrames omit world particles and bloom. Project the same contour
-- as the equipped aura onto the transparent backing of each shop viewport.
local storage = game:GetService("ReplicatedStorage")
local config = storage:WaitForChild("Config")
local assets = require(config:WaitForChild("Assets"))
local motion = require(config:WaitForChild("WeaponMotion"))
local auras = require(config:WaitForChild("WeaponAuras"))
local geometry = require(storage:WaitForChild("Shared"):WaitForChild("Voxels"):WaitForChild("VoxelWeapons"))

local WeaponPreview = {}
local flipbook = require(script.Parent.VFX.ArmoryFlipbook)
local FRAME_SIZE = 128

function WeaponPreview.Pose(action: motion.Action, phase: number, sign: number): CFrame
	local pulse = math.sin(math.pi * phase)
	local sweep = math.sin(phase * 2 * math.pi) * sign
	if action == "Thrust" then
		return CFrame.new(0, 0, pulse * 0.72) * CFrame.Angles(pulse * 1.15, 0, sweep * 0.20)
	elseif action == "Crush" or action == "Chop" then
		return CFrame.new(0, 0.3 * sweep, 0) * CFrame.Angles(-pulse * 0.64, 0, -pulse * 1.5 * sign)
	elseif action == "Spin" then
		return CFrame.Angles(0, 0.48 * pulse, 2 * math.pi * phase * sign)
	elseif action == "Rise" then
		return CFrame.new(0, -0.4 * sweep, 0) * CFrame.Angles(pulse * 0.52, 0, pulse * 1.3)
	elseif action == "Flick" then
		return CFrame.Angles(0, 0.64 * sweep, 0.84 * sweep)
	elseif action == "Cross" then
		return CFrame.Angles(pulse * 0.6, sweep, -pulse * sign)
	end
	local span = if action == "Sweep" then 1.75 else 1.14
	return CFrame.Angles(-0.28 * pulse, 0.45 * sweep, span * sweep)
end

function WeaponPreview.Glow(view: ViewportFrame, grip: BasePart, id: string): (number, boolean) -> ()
	local aura = auras.GetForWeaponId(id)
	local lights: { { Gui: ImageLabel, Point: Vector3 } } = {}
	local paired = geometry.IsDualWield(id)
	local model = grip.Parent
	local variant = model and model:GetAttribute("PilotVariant")
	local fit, texture = flipbook.preview(if typeof(variant) == "string" then variant else "")
	local sheets: { ImageLabel } = {}
	for side = 1, (if paired then 2 else 1) do
		if texture then
			local sheet = Instance.new("ImageLabel")
			sheet.Name = "Armory64"
			sheet.AnchorPoint = Vector2.new(0.5, 0.5)
			sheet.BackgroundTransparency = 1
			sheet.ImageRectSize = Vector2.new(FRAME_SIZE, FRAME_SIZE)
			sheet.Size = UDim2.fromScale(0.3, 0.3)
			sheet.Position = UDim2.fromScale(0.5, 0.5)
			sheet.ZIndex = view.ZIndex + 1
			sheet.Parent = view.Parent
			table.insert(sheets, sheet)
		end
		local count = if paired then 6 else 10
		for i = 1, count do
			local t = (i - 1) / (count - 1)
			local point = geometry.AuraPoint(id, t)
			if side == 2 then
				point = Vector3.new(-point.X - geometry.OffhandSpacing, point.Y, point.Z)
			end
			local glow = Instance.new("ImageLabel")
			glow.Name = "EdgeGlow"
			glow.AnchorPoint = Vector2.new(0.5, 0.5)
			glow.BackgroundTransparency = 1
			glow.Image = assets.VFX.SoftGlow
			glow.ImageColor3 = aura.Tints[1 + math.round(2 * t)]
			glow.Size = UDim2.fromScale(0.38, 0.43)
			glow.ZIndex = view.ZIndex - 1
			glow.Parent = view.Parent
			table.insert(lights, { Gui = glow, Point = point })
		end
	end
	return function(now: number, flashing: boolean)
		local camera = view.CurrentCamera
		local size = view.AbsoluteSize
		if not camera or size.X < 1 or size.Y < 1 then
			return
		end
		local localGrip = camera.CFrame:ToObjectSpace(grip.CFrame)
		local focal = 0.5 / math.tan(math.rad(camera.FieldOfView * 0.5))
		local aspect = size.Y / size.X
		local loaded = false
		if fit and texture then
			local frame = math.floor(now * 20) % 64
			for side, sheet in sheets do
				-- Load only when the card first scrolls into view.
				if sheet.Image == "" then
					sheet.Image = texture
				end
				loaded = sheet.IsLoaded
				local mirror = if side == 1 then 1 else -1
				local x = if side == 1 then fit.x else -fit.x - geometry.OffhandSpacing
				local p = localGrip * Vector3.new(x, fit.y, 0)
				local scale = focal / math.max(0.1, -p.Z)
				local tilt = math.rad(fit.tilt * mirror)
				local up = localGrip:VectorToWorldSpace(Vector3.new(math.sin(tilt), math.cos(tilt), 0))
				local extent = fit.size * scale * math.sqrt(up.X * up.X + up.Y * up.Y)
				sheet.Position = UDim2.fromScale(0.5 + p.X * scale * aspect, 0.5 - p.Y * scale)
				sheet.Size = UDim2.fromScale(extent * aspect, extent)
				sheet.Rotation = math.deg(math.atan2(up.X, up.Y))
				sheet.ImageRectOffset = Vector2.new(frame % 8, math.floor(frame / 8)) * FRAME_SIZE
				sheet.ImageTransparency = if flashing then 0 elseif variant == "08A" then 0.4 else 0.16
			end
		end
		for i, light in lights do
			local p = localGrip * light.Point
			local scale = focal / math.max(0.1, -p.Z)
			light.Gui.Position = UDim2.fromScale(0.5 + p.X * scale * aspect, 0.5 - p.Y * scale)
			local pulse = math.sin(now * 5 - i)
			local width = if loaded then 0.19 else 0.26 + pulse * 0.06
			light.Gui.Size = UDim2.fromScale(width * aspect, width)
			light.Gui.ImageTransparency = (if flashing then 0.32 elseif loaded then 0.81 else 0.57) + 0.1 * pulse
		end
	end
end

return WeaponPreview
