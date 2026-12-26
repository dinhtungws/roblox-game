--!strict

local RS = game:GetService("ReplicatedStorage")
local Config = RS:WaitForChild("Config")
local Dummies = require(Config:WaitForChild("Dummies"))
local Assets = require(Config:WaitForChild("Assets"))
local NumberFormat = require(RS:WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Core = require(script.Parent:WaitForChild("VoxelCore"))
local VoxelDummies = {}
local ink = Color3.fromHex("18152C")
local ivory = Color3.fromHex("FFF5CE")
local designVersion = 4
local neon = Enum.Material.Neon
local v = Vector3.new
local cf = CFrame.new
local rad = math.rad

local function part(
	parent: Instance,
	name: string,
	pose: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local block = Instance.new("Part")
	block.Name = name
	block.Anchored = true
	block.CanCollide = false
	block.CanTouch = false
	block.CanQuery = false
	block.CastShadow = material ~= neon and size.X * size.Y * size.Z > 0.3
	block.Material = material or Enum.Material.SmoothPlastic
	block.Size = size
	block.CFrame = pose
	block.Color = color
	block.Parent = parent
	return block
end

local function label(
	parent: Instance,
	text: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(w, h)
	lbl.Position = UDim2.fromScale(x, y)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Text = text
	lbl.TextColor3 = color
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2.3
	outline.Color = Color3.fromHex("100D1A")
	outline.Parent = lbl
	lbl.Parent = parent
	return lbl
end

local function sign(top: Part, cfg: Dummies.DummyTierConfig, position: Vector3)
	local anchor = Instance.new("Attachment")
	anchor.Name = "SignAnchor"
	anchor.Position = top.CFrame:PointToObjectSpace(position)
	anchor.Parent = top
	local bb = Instance.new("BillboardGui")
	bb.Name = "WorldSign"
	bb.Size = UDim2.fromScale(12, 2.85)
	bb.LightInfluence = 0
	bb.MaxDistance = 52
	bb.Parent = anchor
	label(bb, `T{cfg.Tier}  {cfg.Name}`, cfg.GlowColor, 0, 0, 1, 0.4)
	local gain = label(bb, "+" .. NumberFormat.Abbreviate(cfg.RangePerHit), Color3.new(1, 1, 1), 0, 0.4, 0.425, 0.6)
	gain.TextXAlignment = Enum.TextXAlignment.Right
	local icon = Instance.new("ImageLabel")
	icon.Name = "Range"
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(0.138, 0.58)
	icon.Position = UDim2.fromScale(0.435, 0.41)
	icon.ScaleType = Enum.ScaleType.Fit
	Assets.SetIcon(icon, "range_power")
	icon.Parent = bb
	local slash = label(bb, "/ slash", ivory, 0.58, 0.44, 0.41, 0.52)
	slash.TextXAlignment = Enum.TextXAlignment.Left
end

local function cylinder(
	parent: Instance,
	name: string,
	pose: CFrame,
	diameter: number,
	depth: number,
	color: Color3,
	material: Enum.Material
): Part
	local p = part(parent, name, pose, v(depth, diameter, diameter), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function pedestal(model: Model, origin: CFrame, cfg: Dummies.DummyTierConfig): Part
	local function disc(name: string, y: number, dia: number, h: number, color: Color3, mat: Enum.Material)
		return cylinder(model, name, origin * cf(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), dia, h, color, mat)
	end
	local metal = Enum.Material.Metal
	local trim = cfg.PedestalColor
	local dark = trim:Lerp(ink, 0.48)
	local highTier = cfg.Tier >= 9
	disc("Foot", 0.32, 4.86, 0.64, dark, metal)
	disc("LightRing", 0.69, 4.66, 0.16, cfg.GlowColor, neon)
	if cfg.Tier >= 12 then
		disc("UpperLightRing", 0.98, 4.34, 0.12, cfg.GlowColor, neon)
	end
	if cfg.Tier >= 14 then
		-- Four corner energy pylons framing the royal/sovereign plinth.
		for i = 0, 3 do
			local ang = rad(45 + i * 90)
			local px, pz = math.cos(ang) * 2.15, math.sin(ang) * 2.15
			local pose = origin * cf(px, 0.95, pz) * CFrame.Angles(0, -ang, 0)
			part(model, `PlinthPylon{i + 1}`, pose, v(0.36, 1.35, 0.36), dark, metal)
			part(model, `PlinthGem{i + 1}`, pose * cf(0, 0.78, 0), v(0.28, 0.32, 0.28), cfg.GlowColor, neon)
		end
	end
	local cap = disc("Cap", 0.88, 4.12, 0.24, trim, if highTier then neon else metal)
	disc("Collar", 1.075, 1.14, 0.15, dark, metal)
	disc("Post", 2.1, 0.76, 2, if highTier then trim else dark, metal)
	cap:SetAttribute("Tier", cfg.Tier)
	cap:AddTag("TrainingAura")
	return cap
end

local function buildArmor(dummy: Model, body: BasePart, cfg: Dummies.DummyTierConfig)
	local tier = cfg.Tier
	local base, trim, glow = cfg.BaseColor, cfg.PedestalColor, cfg.GlowColor
	local dark = base:Lerp(ink, 0.56)
	local material = if tier == 1
		then Enum.Material.SmoothPlastic
		elseif tier == 2 then Enum.Material.Wood
		elseif tier == 6 or tier == 10 then Enum.Material.Ice
		elseif tier == 12 then Enum.Material.SmoothPlastic
		else Enum.Material.Metal
	local edge = if tier >= 7 then neon else material
	local glove = if tier >= 9 then Color3.fromHex("CBD3EE") else dark
	body.Size = v(2.88, 2.88, 1.74)
	body.Color = base
	body.Material = material
	local frame = body.CFrame
	local function block(name: string, pose: CFrame, size: Vector3, color: Color3, mat: Enum.Material?)
		return part(dummy, name, frame * pose, size, color, mat or material)
	end
	block("Waist", cf(0, -1.7, 0), v(2.46, 0.54, 1.5), glove)
	block("Belt", cf(0, -1.34, 0), v(3.02, 0.31, 1.86), trim, edge)
	block("Neck", cf(0, 1.65, 0), v(0.85, 0.5, 0.86), dark)
	block("Head", cf(0, 2.77, 0), v(2.54, 1.86, 2.03), base)
	block("Brow", cf(0, 3.63, 0), v(2.76, 0.46, 2.21), trim, edge)
	block("VisorSocket", cf(0, 2.93, 1.02), v(2.33, 0.68, 0.16), ink)
	block("Visor", cf(0, 2.96, 1.12), v(2.16, 0.43, 0.1), glow, neon)
	block("FaceSeam", cf(0, 2.24, 1.02), v(0.22, 0.81, 0.1), trim)
	for _, side in { -1, 1 } do
		local shoulder = cf(side * 1.93, 1.06, 0) * CFrame.Angles(0, 0, side * rad(10))
		block("Arm", shoulder * cf(0, -1.31, 0), v(1.02, 2.46, 1.3), base)
		block("Gauntlet", shoulder * cf(0, -2.51, 0), v(1.14, 0.93, 1.48), glove)
		block("Shoulder", shoulder, v(1.56, 0.9, 2.02), trim, edge)
		block("ShoulderLip", shoulder * cf(0, -0.47, 0), v(1.26, 0.2, 1.82), trim, edge)
	end

	-- Tier 10..15 sculpted silhouettes (distinct crests, pauldrons, halos & wings).
	if tier == 10 then
		-- Coral Guardian: 3-pronged sea trident crown + swept reef fin pauldrons + pearl dorsal fin
		block("CoralCrownCenter", cf(0, 4.42, 0.1), v(0.32, 1.25, 0.28), glow, neon)
		for _, side in { -1, 1 } do
			block(
				"CoralCrownProng",
				cf(side * 0.72, 4.24, 0.1) * CFrame.Angles(0, 0, side * rad(-16)),
				v(0.26, 0.95, 0.26),
				trim,
				Enum.Material.Metal
			)
			block(
				"ReefFin",
				cf(side * 2.65, 1.55, -0.15) * CFrame.Angles(0, 0, side * rad(-28)),
				v(0.95, 0.24, 1.65),
				glow,
				neon
			)
		end
		block("DorsalCrest", cf(0, 1.2, -1.12) * CFrame.Angles(rad(-14), 0, 0), v(0.26, 2.2, 0.88), glow, neon)
	elseif tier == 11 then
		-- Emberforge: horned bull-anvil helm, spiked furnace shoulders & glowing forge core backplate
		for _, side in { -1, 1 } do
			block(
				"ForgeHornBase",
				cf(side * 1.42, 3.65, 0.15) * CFrame.Angles(0, 0, side * rad(-32)),
				v(0.45, 1.05, 0.45),
				dark,
				Enum.Material.Metal
			)
			block(
				"ForgeHornTip",
				cf(side * 1.78, 4.35, 0.25) * CFrame.Angles(0, 0, side * rad(-10)),
				v(0.32, 0.9, 0.32),
				glow,
				neon
			)
			block(
				"AnvilSpike",
				cf(side * 2.48, 1.78, 0) * CFrame.Angles(0, 0, side * rad(-18)),
				v(0.48, 0.95, 0.78),
				trim,
				Enum.Material.Metal
			)
			block("FurnaceVent", cf(side * 2.25, 1.06, 0.72), v(0.42, 0.32, 0.75), glow, neon)
		end
		block("ForgeFurnacePack", cf(0, 0.25, -1.25), v(2.1, 2.25, 0.85), dark, Enum.Material.Metal)
		block("ForgeCoreSlit", cf(0, 0.25, -1.68), v(1.35, 1.45, 0.16), glow, neon)
	elseif tier == 12 then
		-- Mooncap Sentinel: wide glowing mushroom-cap dome helm + floating spore orbs
		block("MushroomCapLower", cf(0, 3.88, 0), v(4.25, 0.58, 3.65), trim, Enum.Material.SmoothPlastic)
		block("MushroomCapTop", cf(0, 4.42, 0), v(3.35, 0.62, 2.85), base, Enum.Material.SmoothPlastic)
		block("MushroomCapRim", cf(0, 3.58, 0), v(3.85, 0.16, 3.25), glow, neon)
		for _, side in { -1, 1 } do
			block("CapSpot", cf(side * 1.15, 4.45, 0.85), v(0.55, 0.22, 0.55), glow, neon)
			block(
				"SporeOrb",
				cf(side * 2.85, 2.25, -0.35) * CFrame.Angles(rad(30), rad(45), 0),
				v(0.62, 0.62, 0.62),
				glow,
				neon
			)
		end
		block("CapSpotCenter", cf(0, 4.78, 0), v(0.75, 0.24, 0.75), glow, neon)
	elseif tier == 13 then
		-- Tempest Shogun: samurai kabuto crescent horns, layered sode shoulders & crossed back sashimono banners
		block("KabutoDisc", cf(0, 4.18, 1.05), v(0.72, 0.72, 0.2), glow, neon)
		for _, side in { -1, 1 } do
			block(
				"KuwagataHorn",
				cf(side * 0.96, 4.46, 0.86) * CFrame.Angles(0, 0, side * rad(-34)),
				v(0.26, 1.55, 0.18),
				trim,
				neon
			)
			block(
				"SodeTier1",
				cf(side * 2.42, 1.28, 0) * CFrame.Angles(0, 0, side * rad(-14)),
				v(0.32, 0.75, 2.15),
				base,
				Enum.Material.Metal
			)
			block(
				"SodeTier2",
				cf(side * 2.66, 0.62, 0) * CFrame.Angles(0, 0, side * rad(-18)),
				v(0.28, 0.68, 2.02),
				trim,
				Enum.Material.Metal
			)
			block(
				"ShogunBannerPole",
				cf(side * 1.35, 2.15, -1.18) * CFrame.Angles(rad(-10), 0, side * rad(-16)),
				v(0.18, 4.1, 0.18),
				trim,
				Enum.Material.Metal
			)
			block(
				"ShogunBannerCloth",
				cf(side * 1.62, 2.95, -1.32) * CFrame.Angles(rad(-10), 0, side * rad(-16)),
				v(0.85, 2.05, 0.1),
				glow,
				neon
			)
		end
	elseif tier == 14 then
		-- Eclipse Monarch: obsidian eclipse disc framed by an 8-ray solar corona halo + regal mantle
		cylinder(
			dummy,
			"EclipseDisc",
			frame * cf(0, 2.95, -1.35) * CFrame.Angles(0, math.pi / 2, 0),
			3.3,
			0.18,
			ink,
			Enum.Material.Metal
		)
		cylinder(
			dummy,
			"EclipseCoronaRing",
			frame * cf(0, 2.95, -1.42) * CFrame.Angles(0, math.pi / 2, 0),
			3.65,
			0.12,
			glow,
			neon
		)
		for i = 0, 7 do
			local ang = rad(i * 45)
			local rx, ry = math.cos(ang) * 2.15, math.sin(ang) * 2.15
			block(
				`CoronaRay{i + 1}`,
				cf(rx, 2.95 + ry, -1.42) * CFrame.Angles(0, 0, ang),
				v(0.85, 0.24, 0.14),
				trim,
				neon
			)
		end
		block("MonarchCrownCenter", cf(0, 4.22, 0.65), v(0.45, 0.92, 0.35), glow, neon)
		for _, side in { -1, 1 } do
			block(
				"MonarchCollar",
				cf(side * 1.48, 2.22, -0.72) * CFrame.Angles(rad(-16), side * rad(20), side * rad(-14)),
				v(0.95, 1.45, 0.28),
				base,
				Enum.Material.Metal
			)
		end
	elseif tier >= 15 then
		-- Celestial Sovereign: twin angular seraph wings, triple floating halos & crystal shoulder satellites
		for i, radius in { 2.4, 3.2, 4.0 } do
			local col = if i == 2 then trim else glow
			block(`SovereignHaloTop{i}`, cf(0, 4.35 + (i - 1) * 0.42, -0.4), v(radius, 0.16, 0.16), col, neon)
		end
		block("SovereignCrest", cf(0, 4.55, 0.45), v(0.42, 1.15, 0.42), glow, neon)
		for _, side in { -1, 1 } do
			-- Swept multi-blade seraph wing per side
			for blade = 1, 3 do
				local yOff = 1.95 - (blade - 1) * 0.82
				local xOff = side * (2.65 + (blade - 1) * 0.45)
				local tilt = side * rad(-24 - (blade - 1) * 14)
				local len = 2.85 - (blade - 1) * 0.35
				block(
					`SeraphWing{blade}`,
					cf(xOff, yOff, -1.15 - blade * 0.08) * CFrame.Angles(rad(-12), side * rad(-18), tilt),
					v(len, 0.44, 0.16),
					if blade == 2 then trim else glow,
					neon
				)
			end
			-- Floating prismatic crystal above each shoulder
			block(
				"SovereignCrystal",
				cf(side * 2.55, 2.65, 0.2) * CFrame.Angles(rad(35), rad(45), rad(20)),
				v(0.68, 0.68, 0.68),
				trim,
				neon
			)
		end
	end

	-- Keep the bullseye opaque so it stays readable against emissive armor.
	local target = frame * cf(0, 0.06, 0.9) * CFrame.Angles(0, math.pi / 2, 0)
	block("ChestPlate", cf(0, 0.06, 0.91), v(2.28, 2.08, 0.14), trim, edge)
	local red = Color3.fromHex("E31636")
	for i, color in { ink, red, Color3.new(1, 1, 1), red, Color3.fromHex("FFF4AC") } do
		cylinder(
			dummy,
			"Target" .. i,
			target * cf(-0.055 * i, 0, 0),
			({ 1.86, 1.75, 1.31, 0.88, 0.42 })[i],
			0.09,
			color,
			Enum.Material.SmoothPlastic
		)
	end
end

-- The torso is retained across upgrades. An in-progress hit reaction can keep
-- using the same dummy and rest pivot, while the plinth and sign stay still.
function VoxelDummies.SetTier(station: Model, tier: number)
	if station:GetAttribute("DummyTier") == tier and station:GetAttribute("DummyDesign") == designVersion then
		return
	end
	local origin = station:GetAttribute("DummyOrigin")
	assert(typeof(origin) == "CFrame", "Missing training station origin")
	local cfg = Dummies.Get(tier)
	local old = station:FindFirstChild("DummyPedestal")
	if old then
		old:Destroy()
	end
	local plinth = Instance.new("Model")
	plinth.Name = "DummyPedestal"
	local cap = pedestal(plinth, origin, cfg)
	local current = station:FindFirstChild("TrainingDummy")
	local dummy = if current and current:IsA("Model") then current else Instance.new("Model")
	dummy.Name = "TrainingDummy"
	local torso = dummy.PrimaryPart
	for _, child in dummy:GetChildren() do
		if child ~= torso then
			child:Destroy()
		end
	end
	local body = torso or part(dummy, "Torso", origin * cf(0, 5, 0), v(1, 1, 1), cfg.BaseColor)
	dummy.PrimaryPart = body
	buildArmor(dummy, body, cfg)
	sign(cap, cfg, origin * v(0, if cfg.Tier >= 12 then 11.6 else 10.76, 0))
	station:SetAttribute("DummyDesign", designVersion)
	dummy.Parent = station
	plinth.Parent = station
	station:SetAttribute("DummyTier", tier)
end

-- Only clients render continuous effects. Their lifetime follows the tagged step.
function VoxelDummies.AttachAura(step: Instance)
	if not step:IsA("BasePart") or step:FindFirstChild("Aura") then
		return
	end
	local tier = step:GetAttribute("Tier")
	if typeof(tier) ~= "number" then
		return
	end
	local cfg = Dummies.Get(tier)
	local aura = Instance.new("ParticleEmitter")
	aura.Name = "Aura"
	aura.Texture = Core.SPARKLE_TEXTURE
	aura.Color = ColorSequence.new(cfg.GlowColor, Color3.new(1, 1, 1))
	aura.LightEmission = 1
	aura.EmissionDirection = Enum.NormalId.Right
	aura.Rate = if tier < 3 then 0 else math.min(18, tier * 1.3)
	aura.Lifetime = NumberRange.new(1, 1.65)
	aura.Speed = NumberRange.new(3, 5)
	aura.SpreadAngle = Vector2.new(12, 12)
	aura.Size = NumberSequence.new(0.65, 0.08)
	aura.Parent = step
	if tier > 1 then
		aura:Emit(24)
	end
end

return VoxelDummies
