--!strict
-- Roblox-hosted 8x8 sheets shared by equipped weapons and shop previews.
local Flipbook = {}
type Fit = { texture: string, x: number, y: number, size: number, tilt: number }
-- Sheet, center X/Y in grip space, square size, tilt from local +Y.
local fits: { [string]: Fit } = {
	["01B"] = { texture = "rbxassetid://89724549797869", x = 0.055, y = 2.80, size = 2.22, tilt = 6 },
	["02"] = { texture = "rbxassetid://83807170266279", x = -0.04, y = 2.18, size = 1.58, tilt = 4 },
	["03"] = { texture = "rbxassetid://98409116916365", x = 0, y = 2.83, size = 2.56, tilt = 0 },
	["04"] = { texture = "rbxassetid://110572007158050", x = 0, y = 3.05, size = 2.75, tilt = 0 },
	["05"] = { texture = "rbxassetid://88008900043697", x = 0, y = 2.70, size = 1.8, tilt = 0 },
	["06"] = { texture = "rbxassetid://93916387162944", x = -0.09, y = 2.52, size = 2.10, tilt = 4 },
	["07"] = { texture = "rbxassetid://95968545346318", x = 0, y = 3.08, size = 2.84, tilt = 0 },
	["08A"] = { texture = "rbxassetid://82999826358765", x = 0.015, y = 2.50, size = 2.28, tilt = -4 },
	["09"] = { texture = "rbxassetid://110087301091096", x = 0, y = 2.63, size = 2.12, tilt = 0 },
	["10"] = { texture = "rbxassetid://121290545270646", x = 0, y = 2.85, size = 2.64, tilt = 0 },
	["11"] = { texture = "rbxassetid://78320431985728", x = 0, y = 2.76, size = 2.36, tilt = 0 },
	["12"] = { texture = "rbxassetid://126360200799820", x = 0, y = 2.95, size = 2.43, tilt = 0 },
	["13B"] = { texture = "rbxassetid://99331985479041", x = 0, y = 0.671, size = 2.62, tilt = 0 },
	["14"] = { texture = "rbxassetid://117022038535147", x = 0, y = 3.22, size = 2.94, tilt = 0 },
	["15"] = { texture = "rbxassetid://100450927176740", x = 0, y = 3.35, size = 3.10, tilt = 0 },
}
function Flipbook.preview(variant: string): (Fit?, string?)
	local fit = fits[variant]
	if not fit then
		return nil, nil
	end
	return fit, fit.texture
end

function Flipbook.attach(handle: BasePart, variant: string, mirror: number): Attachment?
	local fit, texture = Flipbook.preview(variant)
	if not fit or not texture then
		return nil
	end
	local socket = Instance.new("Attachment")
	socket.Name = "Armory64"
	socket.CFrame = CFrame.new(fit.x * mirror, fit.y, 0) * CFrame.Angles(0, 0, -math.rad(fit.tilt) * mirror)
	socket.Parent = handle
	local p = Instance.new("ParticleEmitter")
	p.Name = "Loop64"
	p.Texture = texture
	p.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
	p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	p.FlipbookFramerate = NumberRange.new(20)
	p.FlipbookStartRandom = false
	p.Orientation = Enum.ParticleOrientation.VelocityParallel
	-- VelocityParallel aligns the horizontal axis. Our sheets run bottom to top.
	p.Rotation = NumberRange.new(-90)
	p.LockedToPart = true
	p.Speed = NumberRange.new(0.001)
	p.LightEmission = 1
	p.Transparency =
		NumberSequence.new(if variant == "08A" then 0.4 elseif variant == "07" or variant == "15" then 0.22 else 0.04)
	p.LightInfluence = 0
	p.Size = NumberSequence.new(fit.size)
	p.Lifetime = NumberRange.new(16)
	p.Rate = 0
	p.ZOffset = if variant == "09" then 1.16 elseif variant == "05" then 0.85 else 0.38
	p.Parent = socket
	p:Emit(1)
	return socket
end
return Flipbook
