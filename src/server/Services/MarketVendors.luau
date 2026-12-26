--!strict

-- Stall space faces +Z. Only the torso is anchored. The free arm and head
-- articulate independently of the hand carrying the vendor's wares.
local MarketVendors = {}

local V = Vector3.new
local CF = CFrame.new
local hex = Color3.fromHex
local INK = hex("211D2D")
local GOLD = hex("FFB938")
local CREAM = hex("FFF1CE")
local ICE = hex("71F3FF")
local RED = hex("E53545")
local SNOW = hex("EBF8FF")
local LEATHER = hex("603433")
local TEAL = hex("07866F")
local NAVY = hex("21315C")

local function roll(degrees: number): CFrame
	return CFrame.Angles(0, 0, math.rad(degrees))
end

local function block(model: Model, name: string, size: Vector3, color: Color3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = size.X * size.Y * size.Z > 0.25
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = cf
	p.Parent = model
	return p
end

local function detail(base: Part, name: string, size: Vector3, color: Color3, offset: CFrame): Part
	local p = block(base.Parent :: Model, name, size, color, base.CFrame * offset)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function joint(base: Part, name: string, size: Vector3, color: Color3, pivot: CFrame, center: CFrame): Part
	local p = block(base.Parent :: Model, name, size, color, base.CFrame * pivot * center)
	local motor = Instance.new("Motor6D")
	motor.Name = name .. "Joint"
	motor.Part0 = base
	motor.Part1 = p
	motor.C0 = pivot
	motor.C1 = center:Inverse()
	motor.Parent = base.Parent
	return p
end

local function arms(body: Part, sleeve: Color3, glove: Color3, cuff: Color3)
	local reach = body.Size.X / 2 + 0.31
	local upper =
		joint(body, "UpperArm", V(0.82, 1.36, 0.86), sleeve, CF(-reach, 0.87, 0.18) * roll(-12), CF(0, -0.4, 0))
	local forearm = joint(
		upper,
		"Forearm",
		V(0.69, 1.12, 0.72),
		sleeve,
		CF(0, -0.6, 0) * CFrame.Angles(math.rad(-96), 0, 0),
		CF(0, -0.44, 0)
	)
	detail(forearm, "Cuff", V(0.82, 0.32, 0.84), cuff, CF(0, -0.37, 0))
	local palm = joint(forearm, "Palm", V(0.76, 0.85, 0.53), glove, CF(0, -0.55, 0), CF(0, -0.4, 0))
	detail(palm, "Thumb", V(0.32, 0.46, 0.43), glove, CF(-0.4, 0.04, 0.03) * roll(-25))
	detail(palm, "Fingertips", V(0.54, 0.16, 0.5), glove, CF(0, -0.44, 0))

	detail(body, "Sleeve", V(0.86, 1.55, 0.9), sleeve, CF(reach, 0.4, 0.33) * CFrame.Angles(-0.38, 0, 0))
	detail(body, "OtherCuff", V(0.9, 0.88, 0.42), cuff, CF(reach, 0.03, 0.91))
	detail(body, "Grip", V(0.82, 0.82, 0.8), glove, CF(reach, 0.05, 1.45))
end

local function face(head: Part, smith: boolean)
	for _, side in { -1, 1 } do
		local x = side * 0.51
		detail(head, "Eye", V(0.27, 0.39, 0.09), INK, CF(x, 0.02, 1.02))
		detail(head, "Glint", V(0.105, 0.12, 0.05), SNOW, CF(x - 0.045, 0.105, 1.08))
		detail(head, "Cheek", V(0.34, 0.15, 0.06), hex("FF8977"), CF(side * 0.78, -0.21, 1.015))
		detail(head, "Smile", V(0.15, 0.11, 0.08), INK, CF(side * 0.24, -0.335, 1.03) * roll(side * 36))
		if smith then
			detail(head, "Brow", V(0.55, 0.15, 0.1), INK, CF(x, 0.37, 1.03) * roll(-side * 9))
		end
	end
	detail(head, "Smile", V(0.42, 0.12, 0.08), INK, CF(0, -0.39, 1.03))
end

local function blacksmith(body: Part, head: Part)
	arms(body, RED, hex("874530"), GOLD)
	detail(body, "Apron", V(1.94, 1.93, 0.21), LEATHER, CF(0, -0.2, 0.83))
	detail(head, "Beard", V(2.29, 0.53, 2.21), hex("472530"), CF(0, -0.83, 0))
	detail(head, "Chin", V(1.37, 0.38, 0.62), hex("603036"), CF(0, -1.11, 0.83))
	detail(head, "Hair", V(2.45, 0.58, 2.1), INK, CF(0, 1.1, -0.07))
	detail(head, "Quiff", V(1.4, 0.43, 1.3), INK, CF(-0.27, 1.42, 0.15) * roll(-9))
	detail(head, "Bandana", V(2.58, 0.48, 2.21), RED, CF(0, 0.78, 0))
	detail(head, "Bridge", V(0.65, 0.2, 0.22), LEATHER, CF(0, 0.94, 1.13))
	for _, s in { -1, 1 } do
		detail(body, "ApronStrap", V(0.35, 0.77, 0.22), LEATHER, CF(s * 0.8, 0.92, 0.8) * roll(-s * 12))
		detail(body, "Rivet", V(0.19, 0.19, 0.09), GOLD, CF(s * 0.76, 0.61, 0.98))
		detail(head, "Sideburn", V(0.33, 1.46, 1.76), hex("472530"), CF(s * 1.1, -0.1, 0.16))
		detail(head, "Goggle", V(0.86, 0.73, 0.29), GOLD, CF(s * 0.61, 0.95, 1.19))
		detail(head, "Lens", V(0.63, 0.51, 0.12), NAVY, CF(s * 0.61, 0.95, 1.36))
		detail(head, "Reflection", V(0.34, 0.13, 0.06), ICE, CF(s * 0.61 - 0.08, 1.04, 1.44) * roll(25))
	end
	local tool = CF(1.67, 0.13, 1.83) * roll(-16)
	detail(body, "HammerHandle", V(0.32, 1.34, 0.32), hex("C47A40"), tool * CF(0, 0.16, 0))
	detail(body, "HammerHead", V(1.58, 0.77, 0.86), hex("45506A"), tool * CF(0, 0.99, 0))
	detail(body, "HammerBand", V(0.43, 0.87, 0.93), GOLD, tool * CF(0, 0.99, 0))
	detail(body, "HammerFace", V(0.34, 0.87, 0.95), hex("AFC9DE"), tool * CF(0.77, 0.99, 0))
end

local function buyer(body: Part, head: Part)
	local hair = hex("8D4032")
	arms(body, TEAL, hex("FFC399"), CREAM)
	detail(body, "Scarf", V(2.49, 0.49, 1.94), GOLD, CF(0, 1.02, 0.06))
	detail(body, "ScarfTail", V(0.56, 1.15, 0.23), GOLD, CF(0.18, 0.34, 0.94) * roll(-10))
	detail(head, "Cap", V(2.63, 0.93, 2.22), TEAL, CF(0, 1, 0))
	detail(head, "Fleece", V(2.77, 0.34, 2.35), CREAM, CF(0, 0.69, 0))
	for _, s in { -1, 1 } do
		detail(head, "Hair", V(0.41, 1.58, 2.06), hair, CF(s * 1.19, -0.12, -0.01))
		detail(head, "Braid", V(0.43, 0.84, 0.5), hair, CF(s * 1.09, -1.14, 0.94) * roll(-s * 8))
		detail(head, "Ribbon", V(0.47, 0.21, 0.53), RED, CF(s * 1.04, -1.45, 0.94))
		local ear = CF(s * 0.97, 1.63, 0.67) * roll(-s * 16)
		detail(head, "BearEar", V(0.7, 0.69, 0.62), TEAL, ear)
		detail(head, "EarLining", V(0.39, 0.38, 0.14), CREAM, ear * CF(0, 0, 0.31))
	end
	detail(head, "PawPad", V(0.43, 0.26, 0.12), GOLD, CF(0, 1.02, 1.16))
	for i = -1, 1 do
		detail(head, "PawToe", V(0.15, 0.15, 0.12), GOLD, CF(i * 0.23, 1.34 - math.abs(i) * 0.08, 1.16))
	end
	local bag = CF(1.89, 0.12, 2.01)
	detail(body, "CoinPouch", V(1.15, 1, 0.91), GOLD, bag)
	detail(body, "Drawstring", V(0.76, 0.22, 0.73), RED, bag * CF(0, 0.58, 0))
	detail(body, "PouchTop", V(0.91, 0.28, 0.72), GOLD, bag * CF(0, 0.8, 0))
	detail(body, "Coin", V(0.52, 0.52, 0.12), CREAM, bag * CF(0, 0, 0.47) * roll(45))
end

local function snowman(body: Part, head: Part)
	arms(body, SNOW, RED, NAVY)
	detail(body, "Scarf", V(2.94, 0.52, 2.6), RED, CF(0, 1.03, 0))
	local tail = CF(-0.64, 0.47, 1.32) * roll(-12)
	detail(body, "ScarfTail", V(0.64, 1.54, 0.26), RED, tail)
	detail(body, "Stripe", V(0.65, 0.17, 0.27), CREAM, tail * CF(0, -0.48, 0))
	detail(body, "Button", V(0.29, 0.29, 0.16), INK, CF(0.16, 0.31, 1.18))
	detail(head, "Carrot", V(0.34, 0.31, 0.54), hex("F97818"), CF(0, -0.08, 1.25))
	detail(head, "Tip", V(0.21, 0.2, 0.37), hex("FFA42B"), CF(0, -0.08, 1.65))
	local hat = CF(0.08, 0.91, 0) * roll(-6)
	detail(head, "Brim", V(3.14, 0.27, 2.56), NAVY, hat)
	detail(head, "TopHat", V(2.19, 1.22, 2.04), NAVY, hat * CF(0, 0.68, 0))
	detail(head, "Band", V(2.26, 0.33, 2.12), ICE, hat * CF(0, 0.36, 0))
	detail(head, "IcePin", V(0.5, 0.5, 0.14), SNOW, hat * CF(0.55, 0.52, 1.09) * roll(45))
	local gem = detail(
		body,
		"BlizzardGem",
		V(0.92, 0.92, 0.92),
		ICE,
		CF(1.72, 0.98, 1.45) * roll(45) * CFrame.Angles(0.56, 0, 0)
	)
	gem.Material = Enum.Material.Neon
end

local function install(stall: Instance?, name: string, coat: Color3, skin: Color3, dress: (Part, Part) -> ())
	if not stall or not stall:IsA("Model") then
		return
	end
	local old = stall:FindFirstChild(name)
	if old and old:HasTag("MarketVendor") then
		return
	end

	local npc = Instance.new("Model")
	npc.Name = name
	npc.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local snow = name == "SnowmanNPC"
	local size = if snow then V(2.8, 2.6, 2.4) else V(2.45, 2.6, 1.6)
	-- Each stall pivots at its one-stud base. The exchange counter is taller.
	local origin = stall:GetPivot() * (if snow then CF(0, 5.15, 0.51) else CF(0, 4.5, 0))
	local body = block(npc, "Torso", size, coat, origin)
	body.Massless = false
	body.Anchored = true
	npc.PrimaryPart = body
	-- Fill the shadow under the canopy. The smith already has a lit forge.
	local fill = Instance.new("Attachment")
	fill.Name = "VendorLight"
	fill.Position = V(-0.6, 3.1, 4.4)
	fill.Parent = body
	local light = Instance.new("PointLight")
	light.Color = hex("FFECD3")
	light.Range = 9
	light.Brightness = if snow then 1.6 elseif name == "MonsterBuyerNPC" then 1.15 else 0.55
	light.Parent = fill
	if snow then
		detail(body, "SnowBase", V(3.25, 3.6, 3.1), SNOW, CF(0, -2.85, -0.13))
	else
		for _, side in { -1, 1 } do
			detail(body, "Boot", V(1, 2.72, 1.41), INK, CF(side * 0.57, -2.64, 0))
		end
	end
	local head = joint(body, "Head", V(2.31, 2.08, 2), skin, CF(0, 1.23, 0), CF(0, 0.94, 0))
	face(head, name == "BlacksmithNPC")
	dress(body, head)

	-- Older cached lobbies stored the exchange vendor as five loose parts.
	if snow then
		for _, piece in { "SnowmanBody", "SnowmanHead", "SnowmanScarf", "SnowmanHat", "SnowmanNose" } do
			local part = stall:FindFirstChild(piece)
			if part and part:IsA("BasePart") then
				part:Destroy()
			end
		end
	end
	if old then
		old:Destroy()
	end
	npc:AddTag("MarketVendor")
	npc.Parent = stall
end

function MarketVendors.Populate(stalls: Instance)
	install(stalls:FindFirstChild("WeaponShopStall"), "BlacksmithNPC", RED, hex("E99B69"), blacksmith)
	install(stalls:FindFirstChild("SellMonstersStall"), "MonsterBuyerNPC", TEAL, hex("FFC399"), buyer)
	install(stalls:FindFirstChild("BlizzardExchangeStall"), "SnowmanNPC", SNOW, SNOW, snowman)
end

return MarketVendors
