--!strict
local Run = game:GetService("RunService")
local Art = require(script.Parent.DiceArt)
local Stage = {}
local timing = {
	drop = 0.48,
	pairDelay = 0.095,
	firstFlip = 1.02,
	flip = 0.64,
	beat = 0.245,
	bank = 0.53,
	totalHold = 0.98,
	exit = 0.46,
	impact = 0.53,
	repeatScale = 0.68,
}
local counts = { Low = 12, Med = 24, High = 40 }
local quality = if game:GetService("UserInputService").TouchEnabled then "Low" else "High"
local auto = false
local seen = false
local white = Color3.new(1, 1, 1)
local ink = Color3.fromRGB(11, 7, 23)
local green = Color3.fromRGB(157, 255, 100)
local tagColors = {
	white,
	Color3.fromRGB(78, 255, 172),
	Color3.fromRGB(124, 194, 255),
	Color3.fromRGB(255, 212, 86),
	Color3.fromRGB(206, 119, 255),
}
local xy = UDim2.fromScale
local px = UDim2.fromOffset
local function unit(t: number): number
	return math.clamp(t, 0, 1)
end
local function smooth(t: number): number
	local a = unit(t)
	return a * a * (3 - 2 * a)
end
local function box(parent: Instance, z: number): Frame
	return Art.box(parent, z, 0.5, 0.5, 1, 1, white)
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

function Stage.begin(gui: ScreenGui, result: any, maid: any, audio: any, format: any)
	if result.IsBlizzardSpecial then
		-- Keep Skip and impact shake preferences without starting or counting a dice reveal.
		local function noop() end
		return {
			update = function(_seconds: number) end,
			duration = 0,
			impact = noop,
			close = noop,
			scale = if seen then timing.repeatScale else 1,
			auto = auto,
			shake = quality ~= "Low",
		}
	end
	local root = box(gui, 5)
	root.Name = "LuckRush"
	root.BackgroundTransparency = 1
	root.Visible = false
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
		root:Destroy()
	end
	maid:GiveTask(close)
	local count = #result.DiceTiers
	local beat = timing.beat + math.max(0, 4 - count) * 0.045
	local firstLand = timing.firstFlip + timing.flip
	local lastLand = firstLand + (count - 1) * beat
	local reveal = if count == 0 then 0.44 else lastLand + timing.bank
	local exitAt = reveal + timing.totalHold
	local duration = (exitAt + timing.exit) * scale
	local responsive = gui:FindFirstChildOfClass("UIScale")
	local function localSize(): Vector2
		-- UIScale applies again to offsets, so convert back to local coordinates.
		return root.AbsoluteSize / (if responsive then math.max(responsive.Scale, 0.01) else 1)
	end
	local stage = Art.box(root, 1, 0.5, 0.5, 1, 1, ink)
	local title = Art.box(root, 18, 0.5, 0.5, 1, 1)
	local luck = Art.label(title, 2)
	local spectrum = Art.spectrum(luck, 0.72, 0.8)
	local leaves = { Art.clover(title), Art.clover(title) }
	local total = Art.label(stage, 19)
	total.Name = "TotalLuck"
	total.Text = if count == 0 then "LUCKY HUNT" else "x" .. format.Commas(result.TotalLuck)
	total.TextScaled = false
	total.TextSize = 87
	local totalWidth = #total.Text * 52
	total.Size = px(totalWidth, 90)
	local totalScale = Instance.new("UIScale")
	totalScale.Parent = total
	local rainbow = Art.spectrum(total, 0.47, 0.86)
	local dice = {}
	local cumulative = { 1 }
	for i, tier in result.DiceTiers do
		local face = if result.DiceFaces then result.DiceFaces[i] else nil
		local d = Art.die(stage, tier, face or 1, i)
		local mult = result.DiceRolls[i]
		cumulative[i + 1] = cumulative[i] * mult
		d.tag.Text = "x" .. (if mult >= 1000 then format.Commas(mult) else tostring(math.round(mult * 100) / 100))
		d.tag.TextColor3 = tagColors[mult] or white
		if mult >= 6 then
			Art.spectrum(d.tag, 0.35, 0.74)
		end
		dice[i] = d
	end
	local pool = {}
	local n = (counts :: { [string]: number })[quality]
	for i = 1, n do
		local f = box(stage, 13)
		local stroke = Instance.new("UIStroke")
		stroke.Color = ink
		stroke.Parent = f
		f.Visible = false
		pool[i] = f
	end
	local last = -1
	local lastSound = -1
	local finished = false
	local function update(seconds: number)
		if closed or finished then
			return
		end
		if seconds >= duration then
			finished = true
			stage.Visible = false
			root.Visible = false
			return
		end
		root.Visible = true
		local t = seconds / scale
		local viewport = localSize()
		local w, h = viewport.X, viewport.Y
		local pitch = math.min(w * 0.79 / math.max(1, count), h * (if count <= 2 then 0.26 else 0.21))
		local side = pitch * 0.83
		local base = h * 0.674
		local out = smooth((t - exitAt) / timing.exit)
		stage.BackgroundTransparency = 1 - 0.44 * smooth(t / 0.2) * (1 - out)

		local landings = math.clamp(math.floor((t - firstLand) / beat) + 1, 0, count)
		local banked = math.clamp(math.floor((t - firstLand - timing.bank) / beat) + 1, 0, count)
		if lastSound ~= landings then
			lastSound = landings
			audio:Play2D("DiceRoll", 0.78 + landings * 1.12 / math.max(count, 1), 0.65)
		end
		local final = t >= reveal
		local step = if count == 0 and final then 1 else banked
		if last ~= step then
			last = step
			local value = cumulative[banked + 1]
			luck.Text = if count == 0
				then "LUCKY HUNT"
				elseif final then "Luck " .. total.Text
				else "Luck x" .. (if value >= 1000
					then format.Commas(value)
					else tostring(math.round(value * 100) / 100))
			if final then
				audio:Play2D("RewardFanfare", 1.22, 0.38)
			end
		end
		local intro = smooth((t - 0.23) / 0.22)
		local punch = if banked == 0 then 0 else 1 - unit((t - firstLand - timing.bank - (banked - 1) * beat) / 0.22)
		local titleLength = if final and count > 0 then #total.Text + 5 else #luck.Text
		local titleHeight = math.min(h * (0.19 - 0.085 * intro + 0.023 * punch), w * 0.69 / (titleLength * 0.49))
			* (0.65 + 0.35 * smooth(t / 0.15))
			* (1 - smooth((out - 0.6) / 0.4))
		local titleWidth = titleHeight * (titleLength * 0.49 + 0.2)
		title.Position = xy(0.5, 0.48 - intro * 0.334)
		title.Size = px(titleWidth, titleHeight)
		title.Rotation = (1 - intro) * math.sin(t * 13) * 7
		luck.Size = xy(1, 1)
		luck.Position = xy(0.5, 0.5)
		luck.TextColor3 = if banked == 0 and count > 0
			then green
			elseif banked == 1 and not final then tagColors[5]
			else white
		spectrum.Enabled = banked >= 2 or final
		spectrum.Rotation = math.sin(t * 4) * 48
		for i, c in leaves do
			c.body.Size = px(titleHeight * 0.83, titleHeight * 0.83)
			c.body.Position = UDim2.new(i - 1, (i * 2 - 3) * titleHeight * 0.48, 0.5, 0)
			local tint = if banked == 0 then green else Color3.fromHSV((t * 0.7) % 1, 0.72, 1)
			for _, leaf in c.leaves do
				leaf.BackgroundColor3 = tint
			end
		end

		local age = t - reveal
		local returnToTop = smooth((age - 0.77) / 0.21)
		total.Visible = final and returnToTop < 1
		if total.Visible then
			luck.Text = if count > 0 then "Luck" else ""
			luck.Size = xy(0.32, 0.78)
			luck.Position = xy(0.18, 0.5)
		elseif final then
			luck.Text = if count > 0 then "Luck " .. total.Text else total.Text
		end
		if total.Visible then
			local pop = smooth(age / 0.16) * (1 + 0.13 * math.sin(math.pi * unit(age / 0.27)))
			total.Position = xy(0.5, 0.39 - 0.244 * returnToTop)
			-- TextScaled caps the font size. Scale a fixed design height for desktop.
			totalScale.Scale =
				math.max(0.01, pop * math.min(h * (0.29 - 0.18 * returnToTop) / 90, w * 0.78 / totalWidth))
			rainbow.Rotation = 35 * math.sin(age * 6)
		end
		for i, d in dice do
			local dropTime = t - timing.drop - math.floor((i - 1) / 2) * timing.pairDelay
			local drop = unit(dropTime / 0.26)
			local since = t - firstLand - (i - 1) * beat
			local a = unit(1 + since / timing.flip)
			-- Slower at the apex. Project the rotating tile edge-on twice,
			-- revealing the rolled pips only on its final front-facing pass.
			local spin = a + 0.092 * math.sin(2 * math.pi * a)
			local flight = 4 * spin * (1 - spin)
			local angle = 2 * math.pi * spin
			local flip = math.cos(angle)
			local stretch = math.max(0.054, math.abs(flip))
			local squash = math.sin(math.pi * unit(since / 0.13))
			local bounce = math.sin(math.pi * unit((since - 0.13) / 0.15))
			local leave = smooth((out - 0.032 * (i - 1)) / 0.72)
			local size = side * (1 + 0.51 * flight + 0.08 * bounce) * (1 - leave)
			local x = w * 0.5 + (i - (count + 1) * 0.5) * pitch
			local height = size * (1 - 0.56 * squash)
			local y = base - h * (0.46 * (1 - drop * drop) + 0.294 * flight + 0.025 * bounce) + size * 0.28 * squash
			d.body.Visible = drop > 0 and leave < 1
			d.body.Position = px(x, y)
			d.body.Size = px(
				size * (1 + 0.18 * squash) * (if i % 2 == 0 then stretch else 1),
				height * (if i % 2 == 1 then stretch else 1)
			)
			d.body.Rotation = (if i % 2 == 0 then 1 else -1) * (flight * 32 + math.sin(angle) * 20 + (1 - drop) * 15)
			d.body.ZIndex = if flight > 0 then 12 else 10
			d.shadow.Visible = d.body.Visible
			d.shadow.Size = px(side * 0.83 * (1 - leave), side * 0.145)
			d.shadow.Position = px(x, base + side * 0.51)
			d.shadow.BackgroundTransparency = 0.48 + 0.45 * flight
			d.idle.Visible = flip > 0 and a < 0.5
			d.pips.Visible = flip > 0 and a >= 0.5
			d.flash.BackgroundTransparency = if since < 0 then 1 else unit(since / 0.16)
			d.glint.Offset = Vector2.new(((t * 0.94 - i * 0.124) % 1) * 2.7 - 1.35, 0)
			local bank = smooth((since - timing.bank + 0.19) / 0.19)
			local rise = smooth(since / 0.12)
			local tagH = math.min(pitch * 0.58, h * 0.134) * (rise + 0.15 * bounce) * (1 - bank * 0.78)
			d.tag.Visible = since >= 0 and bank < 1
			d.tag.Size = px(pitch * 0.98 * (1 - 0.65 * bank), tagH)
			d.tag.Position =
				px(x + (w * 0.5 - x) * bank, (base - side * (0.5 + 0.42 * rise)) * (1 - bank) + h * 0.146 * bank)
		end
		-- Alternate particle groups so a second landing never steals the first burst.
		for i, f in pool do
			local k = landings - (i % 2)
			local u = (t - firstLand - (k - 1) * beat) / 0.47
			f.Visible = k > 0 and u >= 0 and u < 1
			if f.Visible then
				local x = w * 0.5 + (k - (count + 1) * 0.5) * pitch
				local r = (i * 0.618) % 1
				local width = math.max(2, side * (0.035 + 0.055 * r)) * (1 - u)
				f.Size = px(width, width)
				f.Position = px(
					x + math.cos(i * 2.4) * side * (0.28 + u * 0.64),
					base - side * ((1.4 + r) * u * 2.2 - 2.4 * u * u)
				)
				f.Rotation = i * 41 + u * 190
				f.BackgroundColor3 = if i % 4 == 1 then tagColors[5] else white
			end
		end
	end
	local function impact()
		if closed or conn then
			return
		end
		root.Visible = true
		local streak = box(root, 20)
		streak.Rotation = -32
		local flash = box(root, 19)
		for _, f in pool do
			f.Parent = root
			f.Visible = false
			local stroke = f:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Enabled = false
			end
		end
		stage:Destroy()
		local elapsed = 0
		conn = Run.RenderStepped:Connect(function(dt)
			elapsed += dt
			local t = unit(elapsed / timing.impact)
			flash.BackgroundTransparency = unit(t * 4)
			streak.Size = xy(0.48 + t * 1.6, 0.035 * (1 - t))
			streak.BackgroundTransparency = unit(t * 2.6)
			local height = localSize().Y
			for i, f in pool do
				f.Visible = true
				local r = t * (0.42 + i % 7 * 0.085)
				local w = height * (0.02 + i % 5 * 0.026) * (0.4 + t * 2)
				f.Position = xy(0.5 + math.cos(i * 2.4) * r, 0.5 + math.sin(i * 2.4) * r + t * t * 0.12)
				f.Size = px(w, w * 0.84)
				f.Rotation = i * 60 + t * 220
				f.BackgroundTransparency = t ^ 3
				f.BackgroundColor3 = white:Lerp(Color3.fromRGB(175, 213, 255), i % 3 * 0.28)
			end
			if t >= 1 then
				close()
			end
		end)
	end
	return {
		update = update,
		duration = duration,
		impact = impact,
		close = close,
		scale = scale,
		auto = auto,
		shake = quality ~= "Low",
	}
end
return Stage
