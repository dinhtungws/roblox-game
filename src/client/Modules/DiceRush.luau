--!strict
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Stage = {}
local timing = { intro = 0.62, roll = 4.95, travel = 2, repeatScale = 0.42, impact = 0.53 }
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
local function gradient(parent: Instance, gold: boolean): UIGradient
	local g = Instance.new("UIGradient")
	local keys = {}
	for j = 0, 6 do
		local color = if gold
			then Color3.fromHSV(0.085 + 0.078 * math.sin(j * math.pi / 6), if j == 3 then 0.23 else 0.98, 1)
			else Color3.fromHSV((0.52 + j / 6) % 1, 0.76, 1)
		table.insert(keys, ColorSequenceKeypoint.new(j / 6, color))
	end
	g.Color = ColorSequence.new(keys)
	g.Rotation = 42
	g.Parent = parent
	return g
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
	local spectrum = gradient(luck, false)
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
	local pips = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }
	for i = 1, 8 do
		local d = box(root, 11)
		local g = gradient(d, i > 5)
		Instance.new("UICorner", d).CornerRadius = UDim.new(0.18, 0)
		local edge = Instance.new("UIStroke")
		edge.Parent = d
		edge.Thickness = 3
		edge.Color = ink
		local tag = label(root, 16)
		tag.Text = "x" .. tostring(result.DiceRolls[i] or 1)
		tag.TextColor3 = if result.DiceRolls[i] then Color3.fromHSV(i / 10, 0.48, 1) else white
		local dots = {}
		for k = 1, 9 do
			local dot = box(d, 13)
			dot.BackgroundColor3 = ink
			dot.Size = xy(0.165, 0.165)
			dot.Position = xy(0.24 + ((k - 1) % 3) * 0.26, 0.24 + math.floor((k - 1) / 3) * 0.26)
			Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
			dots[k] = dot
		end
		dice[i] = { body = d, tag = tag, dots = dots, g = g }
	end
	for i = 1, n do
		particle(root, i)
	end
	local function play(cam: Camera, target: Vector3, map: any, audio: any, format: any, stop: () -> boolean)
		local origin = Vector3.new(0, map.ValleyFloorY + 17, map.CliffEdgeZ - 14)
		local dest = Vector3.new(target.X * 0.58, target.Y + 13, math.min(target.Z + 22, origin.Z - 4))
		local last = -1
		local elapsed = 0
		local rollEnd = timing.intro + timing.roll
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
			local step = math.clamp(math.floor((t - 0.47) / 0.46), 0, 8)
			local final = step == 8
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
				audio:Play2D("DiceRoll", 0.78 + step * 0.15, 0.65)
				if final then
					audio:Play2D("RewardFanfare", 1.22, 0.38)
				end
			end
			local punch = math.max(0, 1 - math.abs(t - 0.47 - step * 0.46) * 3.5)
			local pop = Tween:GetValue(math.min(1, elapsed / 0.36), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local size = pop * (0.127 + punch * (if final then 0.09 else 0.039) + math.max(0, -t) * 0.09)
			luck.Size = xy(0.86, size)
			luck.Position = xy(0.5, 0.135 + 0.32 * math.clamp(-t * 3, 0, 1))
			luck.TextColor3 = if step < 2
				then Color3.fromRGB(140, 255, 77)
				elseif step < 5 then Color3.fromRGB(255, 108, 214)
				else white
			spectrum.Enabled = step >= 5
			spectrum.Rotation = elapsed * 55
			halo.Visible = final
			halo.Position = luck.Position
			halo.Size = luck.Size
			local viewport = root.AbsoluteSize
			for i, d in dice do
				local a = math.clamp((t - i * 0.048) / 0.43, 0, 1)
				local b = math.clamp((t - 0.47 - (i - 1) * 0.46) / 0.46, 0, 1)
				local jump = math.sin(math.pi * b)
				local x = 0.5 + (i - 4.5) * 0.109
				local y = 0.56 - (1 - a) ^ 2 * 0.83 - 0.186 * jump + 0.04 * math.sin(a * math.pi * 2)
				local side = math.min(viewport.X * 0.087, viewport.Y * 0.158) * (1 + 0.32 * jump)
				d.body.Visible = a > 0 and not flying
				d.body.Position = xy(x, y)
				d.body.Size = UDim2.fromOffset(side * (1 - 0.57 * math.abs(math.sin(b * math.pi * 3))), side)
				d.body.Rotation = (a - 1) * 130 + b * 360
				d.g.Rotation = 45 + jump * 120
				local face = if b == 1
					then (result.DiceFaces and result.DiceFaces[i]) or 1
					else 1 + (math.floor(t * 16) + i) % 6
				for k, dot in d.dots do
					dot.Visible = table.find(pips[face], k) ~= nil
				end
				d.tag.Visible = b == 1 and not flying
				d.tag.Position = xy(x, 0.395 - math.max(0, 1 - (t - 0.47 - i * 0.46) * 6) * 0.05)
				d.tag.Size = xy(0.106, 0.082)
			end
			for i = 1, n do
				local f = pool[i]
				local phase = (elapsed * (if flying then 2.6 else 0.54) + i * 0.618) % 1
				local angle = i * 2.4 + (if flying then 0 else elapsed * 3 + phase * 2)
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
