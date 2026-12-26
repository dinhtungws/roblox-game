--!strict
local Art = require(script.Parent.DiceArt)
local box = Art.box
local px = UDim2.fromOffset
local ice = Color3.fromRGB(96, 244, 255)
local gold = Color3.fromRGB(255, 211, 76)
local ink = Color3.fromRGB(8, 8, 32)
local white = Color3.new(1, 1, 1)
local Storm = {}

-- Rebuild the exposed faces as separate pieces so they can tumble independently.
function Storm.fracture(parent: Frame, die: Frame, index: number, tier: string)
	local pieces = {}
	for j = 1, 6 do
		local chip = j > 4
		local part = box(parent, 16, 0, 0, 0, 0, if chip then (if j == 5 then gold else ice) else ink)
		part.Visible = false
		if not chip then
			local face = box(part, 17, 0.5, 0.5, 0.89, 0.88, white)
			local gradient = die:FindFirstChildWhichIsA("UIGradient", true)
			if gradient then
				gradient:Clone().Parent = face
			end
			box(part, 18, 0.5, if j <= 2 then 0.94 else 0.06, 0.96, 0.12, if tier == "Gold" then gold else ice)
			box(part, 19, 0.5, if j <= 2 then 0.9 else 0.1, 0.9, 0.05, white)
		end
		pieces[j] = part
	end
	return function(age: number, x: number, y: number, side: number)
		if age < 0 then
			return
		end
		local t = math.min(1, age / 0.49)
		local size = side * (1 - math.clamp((t - 0.36) / 0.64, 0, 1) ^ 1.45)
		for j, f in pieces do
			local dx = if j % 2 == 1 then -1 else 1
			local dy = if j <= 2 or j == 5 then -1 else 1
			local k = math.sin(index * 17 + j * 9)
			local chip = j > 4
			local speed = if chip then 2.9 else 1.35 + k * 0.39
			f.Visible = t < 1
			f.Position = px(
				x + side * (dx * (0.22 + t * speed * 0.56) + dy * t * 0.24),
				y + side * (dy * (0.23 + t * speed) + t * (1.23 * t - 0.64))
			)
			f.Size =
				px(size * (if chip then 0.12 else 0.47 + dy * 0.065), size * (if chip then 0.27 else 0.46 + dx * 0.045))
			f.Rotation = dx * dy * (t * (139 + 66 * k) + 5)
		end
	end
end

function Storm.arc(root: Frame, low: boolean)
	local bolts = {}
	for i = 1, if low then 2 else 4 do
		local segments = {}
		for j = 1, 8 do
			local f = box(root, 20, 0, 0, 0, 0, Color3.fromRGB(25, 130, 255))
			f.Visible = false
			local core = box(f, 21, 0.5, 0.5, 1, 0.34, white)
			segments[j] = { f, core }
		end
		bolts[i] = segments
	end
	return function(t: number, x: number, y: number, length: number, height: number, hit: boolean)
		local fade = math.clamp((t - 0.34) / 0.36, 0, 1)
		for i, segments in bolts do
			local dir = if i % 2 == 1 then -1 else 1
			local rise = if i <= 2 then -1 else 1
			local point = Vector2.new(x, y)
			for j, pair in segments do
				local f, core = pair[1], pair[2]
				f.Visible = t >= 0 and t < 0.7 and t * 45 >= j - 1
				if not f.Visible then
					continue
				end
				local u = j / 8
				local wobble = math.sin(j * 29 + i * 8 + math.floor(t * 13) * 2)
				local target = Vector2.new(
					x + dir * length * (u * 0.43 + wobble * 0.026),
					y + height * (rise * (u * 0.43 + wobble * 0.12) - (if hit then dir * u * 0.52 else 0))
				)
				local delta = target - point
				local mid = point + delta / 2
				f.Position = px(mid.X, mid.Y)
				f.Size = px(delta.Magnitude + 2, math.max(2, height * 0.032 * (1 - 0.7 * u)))
				f.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				f.BackgroundTransparency = 0.26 + 0.74 * fade
				core.BackgroundTransparency = fade
				point = target
			end
		end
	end
end
return Storm
