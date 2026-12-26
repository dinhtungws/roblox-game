--!strict
local RS = game:GetService("ReplicatedStorage")
local Format = require(RS.Shared.NumberFormat)
local Core = require(RS.Shared.Voxels.VoxelCore)
local Board = {}

local function label(gui: SurfaceGui, name: string, x: number, y: number, w: number, h: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(w, h)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = ""
	local line = Instance.new("UIStroke")
	line.Thickness = 5
	line.Parent = t
	t.Parent = gui
	return t
end

function Board.mount(pad: BasePart, slots: boolean)
	pad.Transparency = 1
	pad.CanQuery = false
	local origin = pad.CFrame * CFrame.new(0, 2.35, -1.55)
	local trim = Color3.fromHex(if slots then "A46539" else "EF779A")
	local function piece(name: string, x: number, y: number, w: number, h: number, d: number, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = name == "Board"
		p.Size = Vector3.new(w, h, d)
		p.CFrame = origin * CFrame.new(x, y, 0)
		p.Color = color
		Core.ApplyStuds6(p)
		p.Parent = pad
		return p
	end
	for _, x in { -2.45, 2.45 } do
		piece("Post", x, -0.45, 0.48, 4.4, 0.64, trim)
	end
	piece("Cap", 0, 1.65, 5.76, 0.35, 0.76, trim:Lerp(Color3.new(1, 1, 1), 0.22))
	piece("Rail", 0, -1.48, 4.5, 0.3, 0.56, trim)
	local face = piece("Board", 0, 0.07, 4.44, 2.84, 0.46, Color3.fromHex("FF9C19"))
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = if slots then 28 else 15
	click.Parent = face
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(500, 320)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.LightInfluence = 0
	gui.ZOffset = 0.03
	gui.Parent = face
	label(gui, "Title", if slots then 0.26 else 0.04, 0.045, if slots then 0.68 else 0.92, 0.39)
	if slots then
		for i, pos in
			{ Vector2.new(0.15, 0.30), Vector2.new(0.073, 0.21), Vector2.new(0.14, 0.14), Vector2.new(0.215, 0.19) }
		do
			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(pos.X, pos.Y)
			dot.Size = if i == 1 then UDim2.fromOffset(57, 40) else UDim2.fromOffset(24, 32)
			dot.BackgroundColor3 = Color3.fromHex("22C9FF")
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			Instance.new("UIStroke", dot).Thickness = 4
			dot.Parent = gui
		end
	end
	local cost = label(gui, "Cost", 0.075, 0.51, 0.85, 0.38)
	cost.BackgroundTransparency = 0
	Instance.new("UICorner", cost).CornerRadius = UDim.new(0.25, 0)
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Thickness = 6
	border.Parent = cost
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("C4CADC"))
	gradient.Parent = cost
end

function Board.update(pad: Instance, title: string, price: number?)
	local face = pad:FindFirstChild("Board")
	local gui = face and face:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		return
	end
	local heading = gui:FindFirstChild("Title") :: TextLabel
	local cost = gui:FindFirstChild("Cost") :: TextLabel
	heading.Text = title:gsub(" DUMMY$", "")
	cost.Text = if price then Format.Cash(price) else "MAX"
	cost.BackgroundColor3 = Color3.fromHex(if price then "63FF86" else "D8D9E4")
end
return Board
