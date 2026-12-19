--!strict
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Stage = {}
local timing = { intro = 0.62, beat = 0.46, travel = 2, repeatScale = 0.42, impact = 0.53 }
local counts = { Low = 12, Med = 24, High = 40 }
local quality = if game:GetService("UserInputService").TouchEnabled then "Low" else "High"
local auto = false
local seen = false
local white = Color3.new(1, 1, 1)
local ink = Color3.fromRGB(21, 15, 48)
local xy = UDim2.fromScale
local function box(parent: Instance, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = white
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end
local function label(parent: Instance, z: number): TextLabel
	local f = Instance.new("TextLabel")
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.TextScaled = true
	f.Font = Enum.Font.FredokaOne
	f.TextColor3 = white
	f.ZIndex = z
	local stroke = Instance.new("UIStroke")
	stroke.Color = ink
	stroke.Thickness = 3
	stroke.Parent = f
	f.Parent = parent
	return f
end
local function gradient(parent: Instance): UIGradient
	local g = Instance.new("UIGradient")
	local keys = {}
	for j = 0, 6 do
		table.insert(keys, ColorSequenceKeypoint.new(j / 6, Color3.fromHSV((0.52 + j / 6) % 1, 0.76, 1)))
	end
	g.Color = ColorSequence.new(keys)
	g.Parent = parent
	return g
end

local faces = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }
local rotations = {
	CFrame.identity,
	CFrame.Angles(0, math.pi / 2, 0),
	CFrame.Angles(-math.pi / 2, 0, 0),
	CFrame.Angles(math.pi / 2, 0, 0),
	CFrame.Angles(0, -math.pi / 2, 0),
	CFrame.Angles(0, math.pi, 0),
}
local function enamel(tier: string, t: number): Color3
	if tier == "Rainbow" then
		return Color3.fromHSV((0.87 - t * 0.83) % 1, 0.62, 1)
	end
	if tier == "Gold" then
		return Color3.fromRGB(255, 145, 8):Lerp(Color3.fromRGB(255, 248, 116), t)
	end
	return Color3.fromRGB(191, 211, 240):Lerp(white, math.min(1, t * 1.6))
end

-- A fixed six-sided die. Orbit its camera so no geometry changes during a roll.
local function die(parent: Instance, tier: string, face: number)
	local view = Instance.new("ViewportFrame")
	view.Name = tier .. "Die"
	view.BackgroundTransparency = 1
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.ZIndex = 11
	view.Ambient = Color3.fromRGB(196, 200, 222)
	view.LightColor = Color3.fromRGB(255, 249, 235)
	view.LightDirection = Vector3.new(0.55, -1, -0.72)
	view.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.Parent = view
	view.CurrentCamera = camera
	local function part(size: Vector3, cf: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Parent = view
		return p
	end
	local bands = if quality == "Low" then 12 else 28
	for j = 1, bands do
		local t = (j - 0.5) / bands
		local w = 2 - 0.12 * math.max(0, 1 - math.min(t, 1 - t) * 12)
		part(Vector3.new(w, 2 / bands + 0.001, w), CFrame.new(0, 2 * t - 1, 0), enamel(tier, t))
	end
	-- Rotate the pip layout so the rolled face always displays the full enamel gradient.
	local orient = rotations[face]:Inverse()
	for index, rotation in rotations do
		for _, k in faces[index] do
			local offset = CFrame.new(((k - 1) % 3 - 1) * 0.52, (1 - math.floor((k - 1) / 3)) * 0.52, 1)
			local pip = part(Vector3.new(0.325, 0.325, 0.09), orient * rotation * offset, Color3.fromRGB(18, 17, 36))
			pip.Shape = Enum.PartType.Ball
		end
	end
	local tag = label(parent, 16)
	local shadow = box(parent, 10)
	shadow.BackgroundColor3 = ink
	shadow.BackgroundTransparency = 0.66
	Instance.new("UICorner", shadow).CornerRadius = UDim.new(0.5, 0)
	return { body = view, camera = camera, tag = tag, shadow = shadow }
end
local pool: { Frame } = {}
local function particle(parent: Instance, i: number): Frame
	if not pool[i] then
		local f = box(parent, 7)
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
		pool[i] = f
	end
	local f = pool[i]
	f.Parent = parent
	local rounding = f:FindFirstChildOfClass("UICorner")
	if rounding then
		rounding.CornerRadius = UDim.new(0.5, 0)
	end
	f.Visible = true
	return f
end
function Stage.controls(gui: ScreenGui)
	local bar = Instance.new("Frame")
	bar.Name = "DiceOptions"
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.new(0, 12, 1, -66)
	bar.Size = UDim2.new(0.48, 0, 0, 44)
	bar.ZIndex = 36
	bar.Visible = false
	bar.Parent = gui
	local cap = Instance.new("UISizeConstraint")
	cap.Parent = bar
	cap.MaxSize = Vector2.new(262, 44)
	for i = 1, 2 do
		local b = Instance.new("TextButton")
		b.Font = Enum.Font.FredokaOne
		b.TextScaled = true
		b.TextColor3 = white
		b.BackgroundColor3 = ink
		b.BackgroundTransparency = 0.15
		b.Size = xy(if i == 1 then 0.59 else 0.37, 1)
		b.Position = xy(if i == 1 then 0 else 0.63, 0)
		b.ZIndex = 37
		Instance.new("UICorner").Parent = b
		Instance.new("UITextSizeConstraint", b).MaxTextSize = 18
		b.Parent = bar
		local function refresh()
			b.Text = if i == 1 then (if auto then "Auto skip ON" else "Auto skip OFF") else quality
		end
		refresh()
		b.Activated:Connect(function()
			if i == 1 then
				auto = not auto
			else
				quality = if quality == "High" then "Low" elseif quality == "Low" then "Med" else "High"
			end
			refresh()
		end)
	end
	return bar
end
function Stage.begin(gui: ScreenGui, result: any, maid: any)
	local root = box(gui, 5)
	root.Name = "LuckRush"
	root.BackgroundTransparency = 1
	root.Size = xy(1, 1)
	root.Position = xy(0.5, 0.5)
	local n = (counts :: { [string]: number })[quality]
	local scale = if seen then timing.repeatScale else 1
	seen = true
	local conn: RBXScriptConnection? = nil
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		if conn then
			conn:Disconnect()
		end
		for _, f in pool do
			if f.Parent == root then
				f.Parent = nil
			end
		end
		root:Destroy()
	end
	maid:GiveTask(close)
	local luck = label(root, 18)
	local spectrum = gradient(luck)
	local halo = label(root, 17)
	local glow = halo:FindFirstChildOfClass("UIStroke") :: UIStroke
	glow.Color = Color3.fromRGB(109, 242, 255)
	glow.Thickness = 9
	glow.Transparency = 0.45
	local zone = label(root, 15)
	zone.Size = xy(0.58, 0.065)
	zone.Position = xy(0.5, 0.25)
	zone.Text = ""
	local dice = {}
	local count = #result.DiceTiers
	local beat = timing.beat + math.max(0, 4 - count) * 0.082
	for i, tier in result.DiceTiers do
		local d = die(root, tier, result.DiceFaces[i])
		local mult = result.DiceRolls[i]
		d.tag.Text = "x"
			.. (if mult >= 1000 then tostring(math.round(mult)) else tostring(math.round(mult * 100) / 100))
		d.tag.TextColor3 = if tier == "Normal"
			then white
			elseif tier == "Gold" then Color3.fromRGB(255, 227, 71)
			else Color3.fromHSV(i * 0.16, 0.54, 1)
		dice[i] = d
	end
	for i = 1, n do
		particle(root, i)
	end
	local function play(cam: Camera, target: Vector3, map: any, audio: any, format: any, stop: () -> boolean)
		local origin = Vector3.new(0, map.ValleyFloorY + 17, map.CliffEdgeZ - 14)
		local dest = Vector3.new(target.X * 0.58, target.Y + 13, math.min(target.Z + 22, origin.Z - 4))
		local last = -1
		local elapsed = 0
		local rollEnd = timing.intro + (if count == 0 then 0.45 else 1.27 + beat * count)
		local lastZone = ""
		local previousZone = ""
		local zoneTime = 0
		while not closed and not stop() and elapsed < rollEnd + timing.travel do
			local t = elapsed - timing.intro
			local travel = math.clamp((elapsed - rollEnd) / timing.travel, 0, 1)
			local flying = elapsed >= rollEnd
			local u = Tween:GetValue(travel, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local pos = origin:Lerp(dest, u) + Vector3.yAxis * math.sin(u * math.pi) * 9
			local aim = pos + Vector3.new(0, -7, -42)
			cam.CFrame = CFrame.lookAt(pos, aim:Lerp(target, u * u))
			cam.Focus = CFrame.new(aim)
			cam.FieldOfView = 68 + 27 * math.sin(travel * math.pi)
			if flying then
				local biome = map.GetBiomeAtZ(pos.Z)
				if biome and biome.Name ~= lastZone then
					previousZone = lastZone
					lastZone = biome.Name
					zoneTime = elapsed
					zone.Text = string.upper(lastZone)
					if previousZone == "" then
						audio:Play2D("WindWhoosh", 1.17, 0.48)
					end
					zone.TextColor3 = biome.BannerColor
				end
				zone.TextTransparency = 1 - math.clamp(math.min((elapsed - zoneTime) * 14, (1 - travel) * 10), 0, 1);
				(zone:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = zone.TextTransparency
			end
			local step = math.clamp(math.floor((t - 0.47) / beat), 0, count)
			local final = step == count
			if step ~= last then
				last = step
				local total = 1
				for k = 1, step do
					total *= result.DiceRolls[k] or 1
				end
				luck.Text = if result.UseLucky
					then "LUCKY HUNT"
					else "Luck x" .. (if final
						then format.Commas(result.TotalLuck)
						else tostring(math.floor(total * 100 + 0.5) / 100))
				halo.Text = luck.Text
				audio:Play2D("DiceRoll", 0.78 + step * 1.2 / math.max(count, 1), 0.65)
				if final then
					audio:Play2D("RewardFanfare", 1.22, 0.38)
				end
			end
			local punch = math.max(0, 1 - math.abs(t - 0.47 - step * beat) * 3.5)
			local pop = Tween:GetValue(math.min(1, elapsed / 0.36), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local size = pop * (0.127 + punch * (if final then 0.09 else 0.039) + math.max(0, -t) * 0.09)
			luck.Size = xy(0.86, size)
			luck.Position = xy(0.5, 0.135 + 0.32 * math.clamp(-t * 3, 0, 1))
			luck.TextColor3 = if final
				then white
				elseif step < 2 then Color3.fromRGB(140, 255, 77)
				elseif step < 5 then Color3.fromRGB(255, 108, 214)
				else white
			spectrum.Enabled = final or step >= 5
			spectrum.Rotation = elapsed * 55
			halo.Visible = final
			halo.Position = luck.Position
			halo.Size = luck.Size
			local viewport = root.AbsoluteSize
			for i, d in dice do
				local a = math.clamp((t - (i - 1) * 0.044) / 0.41, 0, 1)
				local b = math.clamp((t - 0.47 - (i - 1) * beat) / beat, 0, 1)
				local jump = math.sin(math.pi * b)
				local bounce = math.sin(math.pi * math.clamp((t - 0.47 - i * beat) / 0.19, 0, 1))
				local spacing = math.min(viewport.X * 0.88 / count, viewport.Y * (if count == 1 then 0.315 else 0.245))
				local x = 0.5 + (i - (count + 1) * 0.5) * spacing / viewport.X
				local y = 0.59 - (1 - a) ^ 2 * 0.92 - (if count == 1 then 0.135 else 0.205) * jump - 0.032 * bounce
				local side = spacing * (1.26 + 0.38 * jump + 0.09 * bounce)
				d.body.Visible = a > 0 and not flying
				d.body.Position = xy(x, y)
				d.body.Size = UDim2.fromOffset(side, side)
				d.shadow.Visible = d.body.Visible
				d.shadow.Position = UDim2.new(x, 0, 0.59, spacing * 0.45)
				d.shadow.Size = UDim2.fromOffset(spacing * (0.78 - 0.24 * jump), spacing * 0.105)
				d.shadow.BackgroundTransparency = 0.68 + 0.29 * jump
				local spin = 1 - (1 - b) ^ 1.45
				d.camera.CFrame = CFrame.Angles(
					-0.21 + math.pi * 2 * spin,
					0.24 + math.pi * 2 * spin,
					(1 - a) * 1.6 + jump * 0.57
				) * CFrame.new(0, 0, 8.55)
				d.tag.Visible = b >= 1 and not flying
				d.tag.Position = UDim2.new(x, 0, 0.59, -spacing * 0.55 - viewport.Y * (0.047 + 0.04 * bounce))
				d.tag.Size =
					UDim2.fromOffset(spacing * 0.96, math.min(viewport.Y * 0.089, spacing * 0.44) * (1 + 0.3 * bounce))
			end
			for i = 1, n do
				local f = pool[i]
				local phase = (elapsed * (if flying then 2.6 else 0.54) + i * 0.618) % 1
				local angle = if flying then i * 2.4 else elapsed * 3 + phase * 3.8 + (i % 3) * math.pi * 2 / 3
				local radius = (if flying then 0.26 + phase * 0.53 else 0.08 + phase * 0.48) * viewport.Magnitude
				f.Position = UDim2.new(0.5, math.cos(angle) * radius, 0.52, math.sin(angle) * radius * 0.57)
				f.Size = UDim2.fromOffset(radius * (if flying then 0.65 else 0.48), 2 + phase * 6)
				f.Rotation = math.deg(math.atan2(0.57 * math.sin(angle), math.cos(angle))) + (if flying then 0 else 76)
				f.BackgroundTransparency = 1 - 0.58 * math.sin(phase * math.pi) * math.clamp(t * 3, 0, 1)
				f.BackgroundColor3 = white
			end
			elapsed += Run.RenderStepped:Wait() / scale
		end
		if not closed then
			zone.Visible = false
			for i = 1, n do
				pool[i].Visible = false
			end
		end
	end
	local function impact()
		if closed or conn then
			return
		end
		luck.Visible = false
		halo.Visible = false
		local streak = box(root, 20)
		streak.Rotation = -32
		streak.Position = xy(0.5, 0.5)
		local flash = box(root, 19)
		flash.Position = xy(0.5, 0.5)
		flash.Size = xy(1, 1)
		local elapsed = 0
		conn = Run.RenderStepped:Connect(function(dt)
			elapsed += dt
			local t = math.min(1, elapsed / timing.impact)
			flash.BackgroundTransparency = math.min(1, t * 4)
			streak.Size = xy(0.48 + t * 1.6, 0.035 * (1 - t))
			streak.BackgroundTransparency = math.min(1, t * 2.6)
			for i = 1, n do
				local f = pool[i]
				f.Visible = true
				local r = t * (0.42 + i % 7 * 0.085)
				local w = root.AbsoluteSize.Y * (0.02 + i % 5 * 0.026) * (0.4 + t * 2)
				f.Position = xy(0.5 + math.cos(i * 2.4) * r, 0.5 + math.sin(i * 2.4) * r + t * t * 0.12)
				f.Size = UDim2.fromOffset(w, w * 0.84)
				f.Rotation = i * 60 + t * 220
				f.BackgroundTransparency = t ^ 3
				f.BackgroundColor3 = white:Lerp(Color3.fromRGB(175, 213, 255), i % 3 * 0.28);
				(f:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, 2)
			end
			if t >= 1 then
				close()
			end
		end)
	end
	return { play = play, impact = impact, close = close, scale = scale, auto = auto, shake = quality ~= "Low" }
end
return Stage
