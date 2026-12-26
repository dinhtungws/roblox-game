--!strict
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Assets = require(RS.Config.Assets)
local Format = require(RS.Shared.NumberFormat)
local Maid = require(RS.Shared.Maid)
local Banner = {}

local function odds(n: number): string
	if n >= 100 then
		return "1 in " .. Format.Commas(n)
	end
	local value = string.format("%.2f", n):gsub("0+$", ""):gsub("%.$", "")
	return "1 in " .. value
end

local function row(parent: Frame, y: number, h: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromScale(0.15, y)
	t.Size = UDim2.fromScale(0.82, h)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = t
	t.Parent = parent
	return t
end

function Banner.bind(player: Player, maid: Maid.Maid, remote: RemoteEvent, chat: (string, string) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "CatchBanner"
	gui.DisplayOrder = 45
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local playerGui = player:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	maid:GiveTask(gui)
	local root = Instance.new("Frame")
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Size = UDim2.fromScale(0.9, 0.23)
	root.BackgroundTransparency = 1
	root.Parent = gui
	Instance.new("UISizeConstraint", root).MaxSize = Vector2.new(520, 120)
	Instance.new("UIAspectRatioConstraint", root).AspectRatio = 4.3
	local function panel(shadow: boolean): Frame
		local p = Instance.new("Frame")
		p.Size = UDim2.fromScale(0.91, 0.91)
		p.Position = UDim2.new(0.09, 0, 0.04, if shadow then 5 else 0)
		p.BackgroundColor3 = if shadow then Color3.new() else Color3.new(1, 1, 1)
		p.BackgroundTransparency = if shadow then 0.38 else 0
		Instance.new("UICorner", p).CornerRadius = UDim.new(0.16, 0)
		p.Parent = root
		return p
	end
	panel(true)
	local card = panel(false)
	Instance.new("UIStroke", card).Thickness = 3
	local g = Instance.new("UIGradient")
	g.Rotation = 24
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("72DFFF")),
		ColorSequenceKeypoint.new(0.25, Color3.fromHex("A3F7F6")),
		ColorSequenceKeypoint.new(0.255, Color3.fromHex("62E3E4")),
		ColorSequenceKeypoint.new(0.8, Color3.fromHex("66F394")),
		ColorSequenceKeypoint.new(0.805, Color3.fromHex("92FF98")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("53EB77")),
	})
	g.Parent = card
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(0.246, 1.06)
	icon.Position = UDim2.fromScale(0, -0.03)
	icon.ScaleType = Enum.ScaleType.Fit
	Assets.SetIcon(icon, "lucky_hunt")
	icon.Parent = root
	local who = row(card, 0.055, 0.245)
	local monster = row(card, 0.357, 0.285)
	local chance = row(card, 0.70, 0.25)
	local pink = Instance.new("UIGradient")
	pink.Color = ColorSequence.new(Color3.fromHex("FFABCD"), Color3.fromHex("FF2366"))
	pink.Parent = monster
	local queue: { { who: string, monster: string, chance: string } } = {}
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local elapsed = 0
	local duration = 3.6
	maid:Connect(
		remote.OnClientEvent,
		function(
			_id: number,
			name: string,
			rarity: string,
			species: string,
			size: string,
			denom: number,
			mutation: string
		)
			local description = (if mutation == "Normal" then "" else mutation .. " ") .. size .. " " .. species
			local rate = odds(denom)
			if rarity == "Mythic" or rarity == "Secret" then
				chat(`{name} caught {description}! ({rarity} • {rate})`, "#8FFF84")
			end
			table.insert(queue, { who = name .. " CAUGHT", monster = string.upper(description), chance = rate })
		end
	)
	maid:Connect(RunService.RenderStepped, function(dt: number)
		if #queue == 0 then
			return
		end
		local state = player:GetAttribute("HuntState")
		if state and state ~= "Idle" then
			gui.Enabled = false
			return
		end
		if elapsed == 0 then
			local entry = queue[1]
			who.Text = entry.who
			monster.Text = entry.monster
			chance.Text = entry.chance
			duration = math.max(1.5, 3.6 - 0.45 * (#queue - 1))
		end
		elapsed += dt
		local slide = math.clamp(math.min(elapsed, duration - elapsed) / 0.32, 0, 1)
		local wave = math.sin(elapsed * 3)
		local guide = playerGui:FindFirstChild("FirstHuntGuide")
		local cardFrame = guide and guide:IsA("ScreenGui") and guide.Enabled and guide:FindFirstChildOfClass("Frame")
		if cardFrame then
			root.Position = UDim2.fromOffset(
				gui.AbsoluteSize.X * 0.5,
				cardFrame.AbsolutePosition.Y + cardFrame.AbsoluteSize.Y + 16 + 5 * wave
			)
			scale.Scale = slide
		else
			scale.Scale = 1
			root.Position = UDim2.new(0.5, 0, 0.035 - 0.42 * (1 - slide) ^ 3, 6 * wave)
		end
		icon.Rotation = -8 + 5 * wave
		gui.Enabled = true
		if elapsed >= duration then
			gui.Enabled = false
			elapsed = 0
			table.remove(queue, 1)
		end
	end)
end
return Banner
