--!strict
-- Camera faces -Z. Parts are local to a miniature display, never the play space.
local Parade = {}
local V = Vector3.new
local cf = CFrame.new
local rot = function(a: number)
	return CFrame.Angles(0, 0, math.rad(a))
end
local red, berry, gold, coal, cream, ice = "EE1935", "970D2E", "FFBF24", "271832", "FFF9E9", "CDEEFF"
local function piece(parent: Instance, color: string, size: Vector3, at: CFrame, round: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.Shape = if round then Enum.PartType.Ball else Enum.PartType.Block
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromHex(color)
	p.CFrame = at
	p.Parent = parent
	return p
end
local function ball(parent: Instance, c: string, x: number, y: number, z: number, d: number)
	return piece(parent, c, V(d, d, d), cf(x, y, z), true)
end
local function scene(root: GuiObject, name: string, x: number, y: number, w: number, h: number, height: number)
	local vp = Instance.new("ViewportFrame")
	vp.Name = name
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(w, h)
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromOffset(x, y)
	vp.Ambient = Color3.fromRGB(183, 176, 200)
	vp.LightColor = Color3.fromRGB(255, 240, 209)
	vp.LightDirection = V(0.55, -0.85, -0.6)
	vp.ZIndex = 28
	vp.Parent = root
	local cam = Instance.new("Camera")
	cam.FieldOfView = 14
	cam.CFrame = cf(0, 0, height / (2 * math.tan(math.rad(7))))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end
local function gift(parent: Instance, x: number, y: number, z: number, d: number, c: string)
	local base = cf(x, y, z)
	piece(parent, c, V(d, d, d), base)
	piece(parent, gold, V(d * 0.22, d * 1.06, d * 1.06), base)
	piece(parent, gold, V(d * 1.06, d * 0.18, d * 1.06), base)
	for _, s in { -1, 1 } do
		piece(parent, gold, V(d * 0.52, d * 0.25, d * 0.25), base * cf(s * d * 0.19, d * 0.6, 0) * rot(s * 30), true)
	end
end
local function snow(root: Frame, x: number, y: number, mirror: number, color: string)
	local vp = scene(root, "SnowFriends", x, y, 145, 140, 8.4)
	local function friend(cx: number, cy: number, k: number, hat: string)
		local model = Instance.new("Model")
		model.Parent = vp
		ball(model, ice, 0, -1.25, 0, 3.2)
		ball(model, "FAFFFF", 0, 0.83, 0, 2.55)
		piece(model, hat, V(2.75, 0.58, 2.6), cf(0, -0.22, 0) * rot(8), true)
		piece(model, hat, V(0.55, 1.48, 0.32), cf(0.68, -0.78, 1.32) * rot(13))
		for j = 1, 2 do
			ball(model, coal, 0, -0.45 - j * 0.67, 1.55, 0.28)
		end
		for _, s in { -1, 1 } do
			ball(model, coal, s * 0.48, 1, 1.17, 0.31)
			ball(model, "FF8395", s * 0.79, 0.64, 1, 0.34)
			piece(model, "753620", V(0.21, 2, 0.22), cf(s * 1.76, -0.52, 0) * rot(-s * 53))
		end
		piece(model, "FF7825", V(0.4, 0.42, 1.05), cf(0, 0.75, 1.51), true)
		for j = -2, 2 do
			ball(model, coal, j * 0.21, 0.28 + 0.04 * j * j, 1.12, 0.13)
		end
		piece(model, hat, V(2.32, 1.5, 2.34), cf(0, 1.94, 0), true)
		piece(model, cream, V(2.72, 0.55, 2.66), cf(0, 1.71, 0), true)
		ball(model, cream, 0.78, 2.64, 0, 0.71)
		model.WorldPivot = CFrame.identity
		model:ScaleTo(k)
		model:PivotTo(cf(cx, cy, 0) * CFrame.Angles(0, mirror * 0.36, 0))
	end
	friend(0, -0.3, 1, color)
	if mirror < 0 then
		friend(2.3, -1.54, 0.57, "16B9B0")
	else
		for i = 0, 2 do
			piece(
				vp,
				if i == 1 then "09845D" else "1FB04F",
				V(3 - i * 0.65, 1.9, 2),
				cf(-2.31, i * 1.1 - 1.5, -1),
				true
			)
		end
		piece(vp, gold, V(0.72, 0.72, 0.64), cf(-2.31, 1.85, -1) * rot(45))
	end
	gift(vp, -mirror * 1.95, -2.52, 1, 1.39, if mirror > 0 then red else "9128C9")
	gift(vp, mirror * 1.5, -2.73, 1.48, 1, "00AD8B")
end
function Parade.mount(root: Frame): (number) -> ()
	snow(root, -17, 560, 1, "00A78A")
	snow(root, 975, 560, -1, red)
	local vp = scene(root, "NorthPoleExpress", 0, -26, 225, 88, 9)
	local santa = Instance.new("Model")
	santa.Parent = vp
	piece(santa, gold, V(8, 0.34, 2.6), cf(-5, -3, 0))
	piece(santa, red, V(7, 1.95, 2.5), cf(-5, -1.91, 0))
	piece(santa, berry, V(1.1, 3, 2.6), cf(-8, -1.35, 0) * rot(19))
	piece(santa, gold, V(7.3, 0.3, 2.64), cf(-5, -1, 0))
	piece(santa, gold, V(2, 0.33, 2.5), cf(-1.1, -2.42, 0) * rot(48))
	gift(santa, -7.15, 0.03, 0, 1.82, "00BC7F")
	ball(santa, red, -4.24, -0.25, 0, 3.1)
	ball(santa, cream, -4.02, 1.06, 0.42, 2.74)
	ball(santa, "FFA879", -3.93, 1.44, 1.06, 1.87)
	for _, s in { -1, 1 } do
		ball(santa, coal, -3.77 + s * 0.39, 1.61, 1.87, 0.25)
		piece(santa, cream, V(0.97, 0.48, 0.56), cf(-3.8 + s * 0.38, 1, 1.96) * rot(-s * 15), true)
	end
	ball(santa, "FF7C62", -3.78, 1.22, 2.03, 0.46)
	piece(santa, red, V(2.65, 2.15, 2.66), cf(-4.45, 2.79, 0.57) * rot(27), true)
	piece(santa, cream, V(2.99, 0.72, 2.72), cf(-4.21, 2.28, 0.84) * rot(-7), true)
	ball(santa, cream, -5.86, 2.7, 0.62, 0.86)
	local sleeve = piece(vp, berry, V(0.77, 1.91, 0.8), cf(), true)
	local glove = ball(vp, red, 0, 0, 0, 0.93)
	local deer = Instance.new("Model")
	deer.Parent = vp
	piece(deer, "B66127", V(5.1, 2.3, 2.1), cf(4, -0.43, 0), true)
	ball(deer, cream, 1.74, 0, 0, 0.96)
	piece(deer, "BA682B", V(1.72, 3, 1.9), cf(5.62, 0.55, 0) * rot(-26), true)
	ball(deer, "C87A35", 6.27, 1.37, 0.08, 2.15)
	piece(deer, cream, V(1.95, 1.12, 1.34), cf(7.06, 1, 0.71), true)
	ball(deer, red, 7.91, 1.21, 1, 0.82)
	ball(deer, coal, 6.56, 1.66, 1.06, 0.39)
	ball(deer, cream, 6.6, 1.75, 1.24, 0.13)
	piece(deer, red, V(0.77, 2.47, 2.24), cf(4, -0.4, 0))
	piece(deer, gold, V(1.97, 0.38, 2.02), cf(5.76, 0.37, 0.18) * rot(-21))
	ball(deer, gold, 5.74, 0.04, 1.24, 0.58)
	for _, s in { -1, 1 } do
		piece(deer, "68331D", V(0.34, 2.12, 0.39), cf(6 + s * 0.51, 2.84, s * 0.47) * rot(-s * 22))
		piece(deer, "68331D", V(0.32, 1.22, 0.34), cf(6 + s * 1.02, 3.05, s * 0.47) * rot(-s * 58))
	end
	local legs = {}
	for i = 1, 4 do
		local col = if i <= 2 then "69321F" else "C47C3C"
		table.insert(
			legs,
			{ shin = piece(vp, col, V(0.57, 2.08, 0.55), cf()), hoof = piece(vp, coal, V(0.76, 0.52, 0.63), cf()) }
		)
	end
	local rein = piece(vp, gold, V(6.1, 0.13, 0.16), cf())
	santa.WorldPivot = CFrame.identity
	deer.WorldPivot = CFrame.identity
	local elapsed = 0.45
	return function(dt: number)
		elapsed = (elapsed + dt) % 11
		local u = elapsed / 8
		vp.Visible = u <= 1
		if not vp.Visible then
			return
		end
		vp.Position = UDim2.fromOffset(-107 + 1160 * u, -29 + 4 * math.sin(u * math.pi * 6))
		local beat = elapsed * 10
		local jump = 0.29 * math.sin(beat * 2)
		local bounce = 0.15 * math.sin(beat * 2 - 0.9)
		santa:PivotTo(cf(0, bounce, 0))
		deer:PivotTo(cf(0, jump, 0))
		local arm = cf(-5.1, bounce - 0.48, 1.75) * rot(44 + 26 * math.sin(elapsed * 6))
		sleeve.CFrame = arm * cf(0, 0.78, 0)
		glove.CFrame = arm * cf(0, 1.8, 0)
		rein.CFrame = cf(0.77, -0.61 + (jump + bounce) * 0.5, 1.26) * rot((jump - bounce) * 10)
		for i, leg in legs do
			local front = i % 2 == 0
			local pivot = cf(if front then 5.31 else 2.78, -1 + jump, if i <= 2 then -0.59 else 0.59)
				* rot(38 * math.sin(beat + (if i <= 2 then math.pi else 0) + (if front then 0 else math.pi)))
			leg.shin.CFrame = pivot * cf(0, -0.81, 0)
			leg.hoof.CFrame = pivot * cf(0.12, -1.9, 0)
		end
	end
end
return Parade
