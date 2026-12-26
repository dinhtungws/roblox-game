--!strict
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Run = game:GetService("RunService")
local sprites = require(script.Parent.InkFrames)
local DURATION = 0.4
local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 17, 39)
local INK = Color3.fromRGB(12, 0, 7)
local CLASH_DURATION = 0.26
local PRINT_TIME = 2 / 30
local InkImpact = {}
local textures: { [string]: EditableImage } = {}

local unavailable: { [string]: boolean } = {}
local function layer(gui: ScreenGui, name: string): Frame
	local root = Instance.new("Frame")
	root.Name = name
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ZIndex = 31
	root.Parent = gui
	return root
end

local function sprite(root: Frame, kind: string, color: Color3, z: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.BackgroundTransparency = 1
	img.ImageColor3 = color
	img.ZIndex = z
	local tex = textures[kind]
	if not tex and not unavailable[kind] then
		local spec = (sprites :: { [string]: { size: number, data: string } })[kind]
		local size = Vector2.new(spec.size, spec.size)
		local ok, new = pcall(function()
			local object = assert(Assets:CreateEditableImage({ Size = size }))
			object:WritePixelsBuffer(
				Vector2.zero,
				size,
				Encoding:DecompressBuffer(
					Encoding:Base64Decode(buffer.fromstring(spec.data)),
					Enum.CompressionAlgorithm.Zstd
				)
			)
			return object
		end)
		if ok then
			textures[kind] = new
			tex = new
		else
			unavailable[kind] = true
		end
	end
	if tex then
		img.ImageContent = Content.fromObject(tex)
	else
		img.BackgroundColor3 = color
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = img
	end
	img.Parent = root
	return img
end

local function place(img: ImageLabel, p: Vector2, w: number, h: number, angle: number, opacity: number)
	img.Position = UDim2.fromOffset(p.X, p.Y)
	img.Size = UDim2.fromOffset(w, h)
	img.Rotation = angle
	img.ImageTransparency = 1 - math.clamp(opacity, 0, 1)
	if img.ImageContent.SourceType == Enum.ContentSourceType.None then
		img.BackgroundTransparency = 1 - opacity * 0.35
	end
end

-- Camera projection is in physical pixels. Offset children inherit the HUD scale.
local function logicalSize(root: Frame): Vector2
	local scale = root.Parent and root.Parent:FindFirstChildOfClass("UIScale")
	return root.AbsoluteSize / (if scale then math.max(0.01, scale.Scale) else 1)
end

local function project(root: Frame, world: Vector3): Vector2
	local cam = workspace.CurrentCamera
	if cam then
		local p, shown = cam:WorldToViewportPoint(world)
		if shown then
			return Vector2.new(p.X, p.Y) / cam.ViewportSize * logicalSize(root)
		end
	end
	return logicalSize(root) * 0.5
end

local function run(root: Frame, step: (number) -> boolean): () -> ()
	local elapsed = 0
	local conn: RBXScriptConnection? = nil
	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
			root:Destroy()
		end
	end
	conn = Run.RenderStepped:Connect(function(dt)
		if not root.Parent or not step(elapsed) then
			stop()
		end
		elapsed += dt
	end)
	return stop
end

-- Black Lightning Impact and Lightning Arrow timing adapted for the local Hit.
function InkImpact.Play(gui: ScreenGui, position: Vector3, hand: number?, finisher: boolean?): () -> ()
	local sheet = layer(gui, "InkImpact")
	local duel = hand ~= nil
	local reduced = gui:GetAttribute("ReduceFlash") == true
	local heavy = finisher ~= false
	local duration = if heavy then DURATION else CLASH_DURATION
	local angle = 32 * (hand or -1)
	sheet.BackgroundColor3 = INK
	local shadow = sprite(sheet, "Glow", INK, 1)
	local red = sprite(sheet, "Glow", RED, 1)
	local bolts =
		{ sprite(sheet, "Bolt0", WHITE, 3), sprite(sheet, "Bolt1", WHITE, 3), sprite(sheet, "Bolt2", WHITE, 3) }
	local rims = { sprite(sheet, "Bolt0", RED, 2), sprite(sheet, "Bolt1", RED, 2), sprite(sheet, "Bolt2", RED, 2) }
	local ring = sprite(sheet, "Ring", RED, 2)
	local wave = sprite(sheet, "Ring", WHITE, 4)
	local core = sprite(sheet, "Glow", WHITE, 6)
	local cut = sprite(sheet, "Flare", WHITE, 7)
	local cutGlow = sprite(sheet, "Flare", RED, 5)
	local sparks = {}
	local rng = Random.new(197)
	for i = 1, (if heavy then 28 else 14) do
		local theta = rng:NextNumber(0, 2 * math.pi)
		local ray = sprite(sheet, "Flare", if i % 3 == 0 then INK elseif i % 2 == 0 then WHITE else RED, 4)
		sparks[i] = {
			art = ray,
			dir = Vector2.new(math.cos(theta), math.sin(theta)),
			speed = rng:NextNumber(0.34, 1.1),
			angle = math.deg(theta),
			length = rng:NextNumber(0.09, 0.38),
		}
	end
	local origin = project(sheet, position)
	return run(sheet, function(t)
		if t >= duration then
			return false
		end
		local u = t / duration
		local size = logicalSize(sheet)
		local h = math.min(size.Y, size.X * 1.1) * (if heavy then 1 else 0.73)
		local printPhase = duel and not reduced and t < PRINT_TIME
		local p = project(sheet, position)
		local center = p:Lerp(origin, 0.15)
		local burst = 1 - (1 - u) ^ 4
		local fade = math.clamp((1 - u) * 2.4, 0, 1)
		local echo = math.max(0, 1 - math.abs(t - 0.145) / 0.052)
		local energy = math.clamp(1 - t / 0.105, 0, 1) + 0.48 * echo
		local gain = if reduced then 0.35 elseif printPhase then 0.12 else 0.72
		sheet.BackgroundTransparency = if reduced or printPhase then 1 else 1 - energy * 0.22
		local extent = h * (0.6 + burst * 0.94 + 0.2 * echo)
		local pulse = math.min(1, fade * (0.85 + 0.15 * math.cos(t * 64)))
		local spread = Vector2.new(0.18, 0.02) * h * burst
		place(shadow, center + spread, h * 1.32, h * 0.94, 15, pulse * gain)
		place(red, center - spread, h * 1.23, h * 0.95, -21, pulse * gain)
		local phase = math.floor(t * 22) % 3 + 1
		for i, img in bolts do
			img.Visible = i == phase
			local rim = rims[i]
			rim.Visible = img.Visible
			if img.Visible then
				img.ImageColor3 = if printPhase and t < PRINT_TIME / 2 then WHITE else INK
				local rotation = angle + u * 15
				place(rim, center, extent * 1.38, extent * 1.025, rotation + 0.7, if printPhase then 0 else fade)
				place(img, center, extent * 1.35, extent, rotation, fade)
			end
		end
		place(ring, center, h * (0.1 + burst * 1.8), h * (0.1 + burst * 0.61), -13, fade * 0.94)
		place(wave, center, h * (0.2 + burst * 1.06), h * (0.2 + burst * 1.06), 0, (1 - u) ^ 2)
		local width = h * (0.46 + energy * 0.64)
		place(core, center, width, width, 0, fade * gain)
		place(cutGlow, center, h * (1.45 + burst * 0.65), h * 0.38, angle, fade * gain)
		place(
			cut,
			center,
			h * (1.38 + burst * 0.61),
			h * (0.025 + 0.13 * energy * gain),
			angle,
			fade * (if reduced then 0.4 else 1)
		)
		for _, spark in sparks do
			local pos = center + spark.dir * h * (0.045 + spark.speed * burst)
			place(spark.art, pos, h * spark.length * (1 - 0.78 * u), h * 0.036, spark.angle, fade)
		end
		return true
	end)
end
return InkImpact
