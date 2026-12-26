--!strict

-- MonsterRig: Builds articulated Motor6D hierarchies on voxel monsters and provides
-- per-species procedural locomotion/spring profiles for MonsterAnimatorController.
-- RootPart stays Anchored at the ground/body rest frame while RootHip (RootPart -> Body)
-- and limb Motor6Ds (Head, Jaw, Legs, multi-segment Tail chains, Ears/Antennae,
-- Wings/WingTips, Arms/Pincers, Trunks) animate smoothly at 60Hz+ with zero detachment.

export type GaitKind =
	"Quadruped"
	| "Hop"
	| "Biped"
	| "Hexapod"
	| "Waddle"
	| "Slither"
	| "Swim"
	| "Glide"
	| "Crawl"
	| "Hover"
	| "Tread"
export type TailKind = "Fluffy" | "Whip" | "Short" | "Stinger" | "Plume" | "KitsuneFan" | "Mechanical"
export type EarKind = "LongFloppy" | "Pointy" | "Antler" | "Horn" | "Antenna" | "None"

export type SpeciesAnimProfile = {
	LegCount: number,
	Gait: GaitKind,
	Stride: number,
	Bob: number,
	SquashAmount: number,
	TailType: TailKind,
	EarType: EarKind,
	TurnRate: number,
	MaxAccel: number,
	MaxDecel: number,
	LeanAmount: number,
	PitchAmount: number,
	SpringStiffness: number,
	SpringDamping: number,
	WalkSpeed: number, -- Natural plot-roam speed (studs/s)
}

export type MotorSlot = {
	Motor: Motor6D,
	Sculpted: boolean,
	BaseC0: CFrame,
	BaseC1: CFrame,
	SideX: number, -- -1 left, 0 center, +1 right
	RowZ: number, -- -1 front, 0 mid, +1 back
	Index: number,
	ChainDepth: number, -- 1 = root limb/tail, 2 = mid segment, 3 = tip/stinger
}

export type SizePartRecord = {
	Part: BasePart,
	BaseSize: Vector3,
}

export type WeldSlot = {
	Weld: Weld,
	BaseC0: CFrame,
	BaseC1: CFrame,
}

export type RigHandles = {
	Model: Model,
	Species: string,
	Details: { MotorSlot },
	RootPart: BasePart,
	Body: BasePart,
	RootHip: Motor6D?,
	RootHipBaseC0: CFrame,
	RootHipBaseC1: CFrame,
	Head: MotorSlot?,
	Jaw: MotorSlot?,
	Legs: { MotorSlot },
	Tails: { MotorSlot },
	Ears: { MotorSlot },
	Wings: { MotorSlot },
	Arms: { MotorSlot },
	Trunks: { MotorSlot },
	AllMotors: { MotorSlot },
	AllWelds: { WeldSlot },
	AllParts: { SizePartRecord },
	SquashParts: { SizePartRecord },
	Profile: SpeciesAnimProfile,
	BaseScale: number,
	SizeScale: number,
	HipHeight: number,
}

local MonsterRig = {}

local function makeProfile(
	legCount: number,
	gait: GaitKind,
	stride: number,
	bob: number,
	squash: number,
	tailType: TailKind,
	earType: EarKind,
	turnRate: number,
	accel: number,
	lean: number,
	pitch: number,
	walkSpeed: number
): SpeciesAnimProfile
	local stiffness = if earType == "LongFloppy"
		then 34
		elseif earType == "Antenna" then 56
		elseif tailType == "Whip" or tailType == "KitsuneFan" then 40
		else 46
	local damping = if earType == "LongFloppy"
		then 4.4
		elseif tailType == "Whip" or tailType == "KitsuneFan" then 5.0
		else 6.0
	return {
		LegCount = legCount,
		Gait = gait,
		Stride = stride,
		Bob = bob,
		SquashAmount = squash,
		TailType = tailType,
		EarType = earType,
		TurnRate = turnRate,
		MaxAccel = accel,
		MaxDecel = accel * 1.32,
		LeanAmount = lean,
		PitchAmount = pitch,
		SpringStiffness = stiffness,
		SpringDamping = damping,
		WalkSpeed = walkSpeed,
	}
end

-- Explicit fallback profile for any custom/unknown species
local DEFAULT_PROFILE: SpeciesAnimProfile =
	makeProfile(4, "Quadruped", 4.6, 0.22, 0.08, "Fluffy", "Pointy", 7.8, 28, 0.24, 0.14, 5.4)

-- Dedicated profile for every single one of the 30 species in Config/Monsters.luau (+ canonical aliases)
local PROFILES: { [string]: SpeciesAnimProfile } = {
	chick = makeProfile(0, "Hover", 4.35, 0.24, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	wild_rabbit = makeProfile(2, "Biped", 4.70, 0.15, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
	red_fox = makeProfile(2, "Biped", 5.05, 0.09, 0.045, "Whip", "Horn", 8, 26, 0.21, 0.11, 5.2),
	meadow_boar = makeProfile(0, "Swim", 5.40, 0.3, 0.045, "Whip", "Horn", 9, 26, 0.21, 0.11, 5.2),
	forest_stag = makeProfile(0, "Slither", 5.75, 0.16, 0.045, "Whip", "Horn", 10, 26, 0.21, 0.11, 5.2),
	emerald_drake = makeProfile(2, "Biped", 6.10, 0.13, 0.045, "Whip", "Horn", 5, 26, 0.21, 0.11, 5.2),
	sand_viper = makeProfile(0, "Crawl", 4.00, 0.06, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	dune_coyote = makeProfile(2, "Biped", 4.35, 0.14, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
	canyon_ram = makeProfile(0, "Crawl", 4.70, 0.08, 0.045, "Whip", "Horn", 8, 26, 0.21, 0.11, 5.2),
	obsidian_scorpion = makeProfile(0, "Swim", 5.05, 0.31, 0.045, "Whip", "Horn", 9, 26, 0.21, 0.11, 5.2),
	sunfire_condor = makeProfile(0, "Hover", 5.40, 0.13, 0.045, "Whip", "Horn", 10, 26, 0.21, 0.11, 5.2),
	pharaoh_sphinx = makeProfile(0, "Glide", 5.75, 0.04, 0.045, "Whip", "Horn", 5, 26, 0.21, 0.11, 5.2),
	frost_penguin = makeProfile(0, "Hover", 6.10, 0.18, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	arctic_wolf = makeProfile(2, "Biped", 4.00, 0.17, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
	ice_grizzly = makeProfile(0, "Hover", 4.35, 0.22, 0.045, "Whip", "Horn", 8, 26, 0.21, 0.11, 5.2),
	frost_mammoth = makeProfile(2, "Biped", 4.70, 0.19, 0.045, "Whip", "Horn", 9, 26, 0.21, 0.11, 5.2),
	celestial_kitsune = makeProfile(2, "Biped", 5.05, 0.14, 0.045, "Whip", "Horn", 10, 26, 0.21, 0.11, 5.2),
	crystal_wyrm = makeProfile(0, "Slither", 5.40, 0.21, 0.045, "Whip", "Horn", 5, 26, 0.21, 0.11, 5.2),
	robo_pup = makeProfile(2, "Biped", 5.75, 0.07, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	drill_mole = makeProfile(0, "Hover", 6.10, 0.1, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
	neon_mantis = makeProfile(2, "Biped", 4.00, 0.08, 0.045, "Whip", "Horn", 8, 26, 0.21, 0.11, 5.2),
	mecha_gorilla = makeProfile(0, "Tread", 4.35, 0.02, 0.045, "Whip", "Horn", 9, 26, 0.21, 0.11, 5.2),
	mecha_rex = makeProfile(0, "Hover", 4.70, 0.14, 0.045, "Whip", "Horn", 10, 26, 0.21, 0.11, 5.2),
	overclock_dragon = makeProfile(0, "Glide", 5.05, 0.05, 0.045, "Whip", "Horn", 5, 26, 0.21, 0.11, 5.2),
	star_hopper = makeProfile(0, "Swim", 5.40, 0.29, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	void_panther = makeProfile(0, "Crawl", 5.75, 0.11, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
	cosmos_stag = makeProfile(0, "Hover", 6.10, 0.26, 0.045, "Whip", "Horn", 8, 26, 0.21, 0.11, 5.2),
	crystal_golem = makeProfile(2, "Biped", 4.00, 0.16, 0.045, "Whip", "Horn", 9, 26, 0.21, 0.11, 5.2),
	cosmic_drake = makeProfile(0, "Swim", 4.35, 0.32, 0.045, "Whip", "Horn", 10, 26, 0.21, 0.11, 5.2),
	nebula_leviathan = makeProfile(0, "Swim", 4.70, 0.24, 0.045, "Whip", "Horn", 5, 26, 0.21, 0.11, 5.2),
	blizzard_yeti = makeProfile(2, "Biped", 5.05, 0.18, 0.045, "Whip", "Horn", 6, 26, 0.21, 0.11, 5.2),
	aurora_stag = makeProfile(0, "Hover", 5.40, 0.23, 0.045, "Whip", "Horn", 7, 26, 0.21, 0.11, 5.2),
}
local ARCHETYPE_DEFAULTS: { [string]: SpeciesAnimProfile } = {
	Bird = makeProfile(2, "Hop", 3.0, 0.42, 0.20, "Plume", "None", 9.0, 30, 0.20, 0.15, 5.0),
	Quadruped = DEFAULT_PROFILE,
	Tall = makeProfile(4, "Quadruped", 5.6, 0.25, 0.07, "Short", "Antler", 7.0, 26, 0.22, 0.13, 6.2),
	Heavy = makeProfile(4, "Quadruped", 5.0, 0.16, 0.05, "Short", "Horn", 4.6, 17, 0.15, 0.10, 4.6),
	Reptile = makeProfile(6, "Hexapod", 3.8, 0.11, 0.05, "Stinger", "None", 9.0, 30, 0.20, 0.10, 5.8),
	Mecha = makeProfile(2, "Biped", 5.0, 0.22, 0.08, "Mechanical", "None", 6.4, 24, 0.20, 0.13, 5.4),
	Boss = makeProfile(2, "Biped", 6.0, 0.24, 0.06, "Whip", "Horn", 5.4, 22, 0.20, 0.12, 5.6),
	Alien = makeProfile(4, "Quadruped", 4.8, 0.28, 0.13, "Whip", "Antenna", 9.5, 34, 0.25, 0.15, 6.4),
}

MonsterRig.DefaultProfile = DEFAULT_PROFILE
MonsterRig.Profiles = PROFILES

function MonsterRig.HasExplicitProfile(speciesId: string): boolean
	local key = string.lower((string.gsub(speciesId, "%s+", "_")))
	return PROFILES[key] ~= nil
end

function MonsterRig.GetProfile(speciesId: string?, archetype: string?): SpeciesAnimProfile
	if speciesId then
		local key = string.lower((string.gsub(speciesId, "%s+", "_")))
		if PROFILES[key] then
			return PROFILES[key]
		end
	end
	if archetype and ARCHETYPE_DEFAULTS[archetype] then
		return ARCHETYPE_DEFAULTS[archetype]
	end
	return DEFAULT_PROFILE
end

-- =============================================================================
-- PART NAME CLASSIFIERS (Supports single limbs + multi-segment kinematic chains)
-- =============================================================================

local function isDetail(name: string): boolean
	return name:match("^Orbit") ~= nil
		or name:match("^Rotor") ~= nil
		or name:match("^Tendril") ~= nil
		or name:match("^Satellite") ~= nil
		or name == "Pulse"
		or name == "Chuck"
		or name == "Knot"
		or name == "Pennant"
		or name == "Sprout"
		or name == "Tongue"
		or name == "Inner_L"
		or name == "Inner_R"
		or name == "Scythe_L"
		or name == "Scythe_R"
		or name == "Star"
		or name == "Fluke_L"
		or name == "Fluke_R"
		or name == "Neck"
end

local function isHeadName(name: string): boolean
	return name == "Head" or name == "HeadUpper"
end

local function isJawName(name: string): boolean
	return name == "JawLower"
end

local function isLegName(name: string): boolean
	return string.sub(name, 1, 3) == "Leg"
		or name == "Rear_L"
		or name == "Rear_R"
		or name == "Thigh"
		or name:sub(1, 3) == "Paw"
		or name:sub(1, 6) == "Haunch"
end

local function getTailChainDepth(name: string): number
	if
		name == "Tail"
		or name == "Tail1"
		or name == "TailFeathers"
		or name == "TailSeg1"
		or string.match(name, "^Tail_%d+$") ~= nil
	then
		return 1
	elseif
		name == "Tail2"
		or name == "TailSeg2"
		or name == "TailPuff"
		or string.match(name, "^TailMid_%d+$") ~= nil
	then
		return 2
	elseif
		name == "Tail3"
		or name == "TailSeg3"
		or name == "TailTip"
		or name == "TailStinger"
		or string.match(name, "^TailTip_%d+$") ~= nil
	then
		return 3
	end
	return 0
end

local function isTailName(name: string): boolean
	return getTailChainDepth(name) > 0
end

local function isEarOrAntennaName(name: string): boolean
	return name == "Ear"
		or string.sub(name, 1, 4) == "Ear_"
		or name == "Antenna"
		or string.sub(name, 1, 8) == "Antenna_"
end

local function getWingChainDepth(name: string): number
	if name == "WingUpper" or (string.sub(name, 1, 4) == "Wing" and string.sub(name, 1, 7) ~= "WingTip") then
		return 1
	elseif string.sub(name, 1, 7) == "WingTip" then
		return 2
	end
	return 0
end

local function isWingName(name: string): boolean
	return getWingChainDepth(name) > 0
end

local function isArmName(name: string): boolean
	return name == "Arm"
		or string.sub(name, 1, 4) == "Arm_"
		or name == "PincerArm"
		or string.sub(name, 1, 9) == "PincerArm"
end

local function getTrunkChainDepth(name: string): number
	if name == "Trunk" or name == "TrunkSeg1" then
		return 1
	elseif name == "TrunkSeg2" then
		return 2
	elseif name == "TrunkSeg3" or name == "TrunkTip" then
		return 3
	end
	return 0
end

local function isTrunkName(name: string): boolean
	return getTrunkChainDepth(name) > 0
end

local function pivotOffsetForPart(name: string, size: Vector3, relCF: CFrame): Vector3
	if name == "Neck" or name == "Sprout" then
		return Vector3.new(0, -size.Y * 0.4, 0)
	elseif name == "Knot" then
		return Vector3.new(0, size.Y * 0.4, 0)
	elseif name == "Pennant" or string.sub(name, 1, 5) == "Fluke" then
		return Vector3.new(0, 0, -size.Z * 0.4)
	elseif string.sub(name, 1, 5) == "Inner" or string.sub(name, 1, 6) == "Scythe" then
		return Vector3.new(0, 0, size.Z * 0.4)
	elseif isLegName(name) then
		-- Rotate leg around top hip socket
		return Vector3.new(0, size.Y * 0.42, 0)
	elseif isHeadName(name) then
		-- Pivot around lower-back neck base
		return Vector3.new(0, -size.Y * 0.28, size.Z * 0.30)
	elseif isJawName(name) then
		return Vector3.new(0, 0, size.Z * 0.38)
	elseif isTailName(name) then
		-- Pivot at base nearest parent segment/rump (-Z is forward toward body)
		return Vector3.new(0, 0, -size.Z * 0.42)
	elseif isEarOrAntennaName(name) then
		-- Pivot from skull attachment
		return Vector3.new(0, -size.Y * 0.44, 0)
	elseif isWingName(name) then
		-- Pivot from inner shoulder nearest parent
		local sx = if relCF.X >= 0 then -1 else 1
		return Vector3.new(sx * size.X * 0.42, size.Y * 0.22, 0)
	elseif isArmName(name) then
		return Vector3.new(0, size.Y * 0.16, size.Z * 0.40)
	elseif isTrunkName(name) then
		-- Pivot mammoth trunk segments at upper base
		return Vector3.new(0, size.Y * 0.40, size.Z * 0.18)
	end
	return Vector3.zero
end

local function convertWeldToMotor(weld: Weld, motorName: string, partName: string, chainDepth: number): Motor6D?
	local p0 = weld.Part0
	local p1 = weld.Part1
	if not p0 or not p1 then
		return nil
	end

	local relCF = weld.C0
	-- A greedy mesh anchor can be offset from the anatomical joint.
	local extent = p1:GetAttribute("JointExtent")
	local center = p1:GetAttribute("JointCenter")
	local pivotLocal = if typeof(extent) == "Vector3" and typeof(center) == "Vector3"
		then center + pivotOffsetForPart(partName, extent, relCF)
		else pivotOffsetForPart(partName, p1.Size, relCF)

	local motor = Instance.new("Motor6D")
	motor.Name = motorName
	motor.Part0 = p0
	motor.Part1 = p1
	motor.C0 = relCF * CFrame.new(pivotLocal)
	motor.C1 = CFrame.new(pivotLocal)
	motor:SetAttribute("BaseRelX", relCF.X)
	motor:SetAttribute("BaseRelZ", relCF.Z)
	motor:SetAttribute("ChainDepth", chainDepth)
	motor.Parent = p1

	weld:Destroy()
	return motor
end

-- Converts Body + Limb welds on a built VoxelMonster model into a RootPart + RootHip + Motor6D rig.
-- Safe to call once; upgrades RigVersion 1 models cleanly if needed.
function MonsterRig.SetupRig(model: Model): BasePart?
	if model:GetAttribute("RigVersion") == 2 then
		return model.PrimaryPart
	end

	local body = model:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return model.PrimaryPart
	end

	-- Invisible anchored root sits at Body's rest CFrame so HipHeight & GetBoundingBox stay accurate
	local rootPart = model:FindFirstChild("RootPart")
	if not rootPart or not rootPart:IsA("BasePart") then
		local rp = Instance.new("Part")
		rp.Name = "RootPart"
		rp.Size = Vector3.new(0.4, 0.4, 0.4)
		rp.Transparency = 1
		rp.Anchored = true
		rp.CanCollide = false
		rp.CanQuery = false
		rp.CanTouch = false
		rp.CastShadow = false
		rp.CFrame = body.CFrame
		rp.Parent = model
		rootPart = rp
	end

	local rp = rootPart :: BasePart
	rp.Anchored = true
	rp.CanCollide = false
	rp.CanQuery = false
	model.PrimaryPart = rp

	-- Body attaches via RootHip so tilt/lean/bob/hop stay independent of RootPart.CFrame
	body.Anchored = false
	body.Massless = true
	local existingHip = body:FindFirstChild("RootHip")
	if not existingHip then
		local hip = Instance.new("Motor6D")
		hip.Name = "RootHip"
		hip.Part0 = rp
		hip.Part1 = body
		hip.C0 = CFrame.identity
		hip.C1 = CFrame.identity
		hip.Parent = body
	end

	-- Convert key articulated sub-assemblies & true parented chains from Weld -> Motor6D
	local jointIndex = 0
	for _, desc in model:GetDescendants() do
		if desc:IsA("Weld") and desc.Part0 and desc.Part1 and desc.Parent == desc.Part1 then
			local p0 = desc.Part0
			local p1 = desc.Part1
			local name = p1.Name

			local convert = false
			local depth = 1

			if
				isHeadName(name)
				or isDetail(name)
				or isJawName(name)
				or isLegName(name)
				or isEarOrAntennaName(name)
				or isArmName(name)
			then
				convert = true
			else
				local tailDepth = getTailChainDepth(name)
				if tailDepth == 1 then
					convert = true
					depth = 1
				elseif tailDepth >= 2 and p0 ~= body then
					-- Only convert child tail segments when genuinely parented to the previous tail link!
					convert = true
					depth = tailDepth
				else
					local wingDepth = getWingChainDepth(name)
					if wingDepth == 1 then
						convert = true
						depth = 1
					elseif wingDepth >= 2 and p0 ~= body then
						convert = true
						depth = wingDepth
					else
						local trunkDepth = getTrunkChainDepth(name)
						if trunkDepth == 1 then
							convert = true
							depth = 1
						elseif trunkDepth >= 2 and p0 ~= body then
							convert = true
							depth = trunkDepth
						end
					end
				end
			end

			if convert then
				jointIndex += 1
				convertWeldToMotor(desc, `Joint_{name}_{jointIndex}`, name, depth)
			end
		end
	end

	model:SetAttribute("RigVersion", 2)
	return rp
end

local function makeSlot(motor: Motor6D, idx: number, defaultDepth: number?): MotorSlot
	local relX = tonumber(motor:GetAttribute("BaseRelX")) or motor.C0.X
	local relZ = tonumber(motor:GetAttribute("BaseRelZ")) or motor.C0.Z
	local sideX = if math.abs(relX) < 0.08 then 0 elseif relX > 0 then 1 else -1
	local rowZ = if math.abs(relZ) < 0.15 then 0 elseif relZ > 0 then 1 else -1
	local limb = motor.Part1
	if limb and (limb.Name == "Rear_L" or limb.Name == "Rear_R") then
		rowZ = 1
	end
	local chainDepth = tonumber(motor:GetAttribute("ChainDepth")) or defaultDepth or 1
	return {
		Motor = motor,
		Sculpted = motor.Part1 ~= nil and motor.Part1:IsA("MeshPart"),
		BaseC0 = motor.C0,
		BaseC1 = motor.C1,
		SideX = sideX,
		RowZ = rowZ,
		Index = idx,
		ChainDepth = chainDepth,
	}
end

-- Collects fast direct references to every Motor6D and BasePart so RenderStepped needs zero searches.
function MonsterRig.ExtractHandles(model: Model): RigHandles?
	MonsterRig.SetupRig(model)

	local rootPart = model.PrimaryPart or model:FindFirstChild("RootPart")
	local body = model:FindFirstChild("Body")
	if not rootPart or not rootPart:IsA("BasePart") or not body or not body:IsA("BasePart") then
		return nil
	end

	local rootHipInst = body:FindFirstChild("RootHip")
	local rootHip: Motor6D? = if rootHipInst and rootHipInst:IsA("Motor6D") then rootHipInst else nil

	local speciesId = model:GetAttribute("SpeciesId")
	local archetype = model:GetAttribute("Archetype")
	local profile = MonsterRig.GetProfile(
		if type(speciesId) == "string" then speciesId else nil,
		if type(archetype) == "string" then archetype else nil
	)

	local handles: RigHandles = {
		Model = model,
		Species = tostring(speciesId),
		Details = {},
		RootPart = rootPart,
		Body = body,
		RootHip = rootHip,
		RootHipBaseC0 = if rootHip then rootHip.C0 else CFrame.identity,
		RootHipBaseC1 = if rootHip then rootHip.C1 else CFrame.identity,
		Head = nil,
		Jaw = nil,
		Legs = {},
		Tails = {},
		Ears = {},
		Wings = {},
		Arms = {},
		Trunks = {},
		AllMotors = {},
		AllWelds = {},
		AllParts = {},
		SquashParts = if body:IsA("MeshPart") or model:GetAttribute("IsVoxelModelGrid") == true
			then {}
			else {
				{ Part = body, BaseSize = body.Size },
			},
		Profile = profile,
		BaseScale = tonumber(model:GetAttribute("TotalScale")) or model:GetScale(),
		SizeScale = tonumber(model:GetAttribute("SizeScale")) or 1.0,
		HipHeight = tonumber(model:GetAttribute("HipHeight")) or 1.2,
	}

	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= rootPart then
			table.insert(handles.AllParts, {
				Part = desc,
				BaseSize = desc.Size,
			})
		elseif desc:IsA("Weld") and desc.Part0 and desc.Part1 then
			table.insert(handles.AllWelds, {
				Weld = desc,
				BaseC0 = desc.C0,
				BaseC1 = desc.C1,
			})
		end
	end

	local legIdx = 0
	local tailIdx = 0
	local earIdx = 0
	local wingIdx = 0
	local armIdx = 0
	local trunkIdx = 0

	for _, desc in model:GetDescendants() do
		if desc:IsA("Motor6D") and desc ~= rootHip and desc.Part1 then
			local pName = desc.Part1.Name
			if isHeadName(pName) and not handles.Head then
				local slot = makeSlot(desc, 1, 1)
				handles.Head = slot
				table.insert(handles.AllMotors, slot)
			elseif isJawName(pName) and not handles.Jaw then
				local slot = makeSlot(desc, 1, 1)
				handles.Jaw = slot
				table.insert(handles.AllMotors, slot)
			elseif isDetail(pName) then
				local slot = makeSlot(desc, #handles.Details + 1)
				table.insert(handles.Details, slot)
				table.insert(handles.AllMotors, slot)
			elseif isLegName(pName) then
				legIdx += 1
				local slot = makeSlot(desc, legIdx, 1)
				table.insert(handles.Legs, slot)
				table.insert(handles.AllMotors, slot)
			elseif isTailName(pName) then
				tailIdx += 1
				local slot = makeSlot(desc, tailIdx, getTailChainDepth(pName))
				table.insert(handles.Tails, slot)
				table.insert(handles.AllMotors, slot)
			elseif isEarOrAntennaName(pName) then
				earIdx += 1
				local slot = makeSlot(desc, earIdx, 1)
				table.insert(handles.Ears, slot)
				table.insert(handles.AllMotors, slot)
			elseif isWingName(pName) then
				wingIdx += 1
				local slot = makeSlot(desc, wingIdx, getWingChainDepth(pName))
				table.insert(handles.Wings, slot)
				table.insert(handles.AllMotors, slot)
			elseif isArmName(pName) then
				armIdx += 1
				local slot = makeSlot(desc, armIdx, 1)
				table.insert(handles.Arms, slot)
				table.insert(handles.AllMotors, slot)
			elseif isTrunkName(pName) then
				trunkIdx += 1
				local slot = makeSlot(desc, trunkIdx, getTrunkChainDepth(pName))
				table.insert(handles.Trunks, slot)
				table.insert(handles.AllMotors, slot)
			end
		end
	end

	-- Resolve movement from the assembled model, including alternate skins.
	local count = #handles.Legs
	local resolved = table.clone(profile)
	resolved.LegCount = count
	if count == 0 then
		if
			profile.Gait == "Biped"
			or profile.Gait == "Quadruped"
			or profile.Gait == "Hop"
			or profile.Gait == "Hexapod"
			or profile.Gait == "Waddle"
		then
			resolved.Gait = if #handles.Wings > 0 then "Hover" else "Glide"
		end
	elseif
		count ~= profile.LegCount
		or profile.Gait == "Hover"
		or profile.Gait == "Swim"
		or profile.Gait == "Glide"
		or profile.Gait == "Slither"
	then
		resolved.Gait = if count >= 6 then "Hexapod" elseif count >= 4 then "Quadruped" else "Biped"
		resolved.Bob = math.min(profile.Bob, 0.13)
	end
	handles.Profile = resolved
	return handles
end

-- Restores neutral rest pose (used when pooling or unloading a monster).
function MonsterRig.ResetPose(handles: RigHandles)
	if handles.RootHip then
		handles.RootHip.C0 = handles.RootHipBaseC0
		handles.RootHip.C1 = handles.RootHipBaseC1
	end
	for _, slot in handles.AllMotors do
		slot.Motor.C0 = slot.BaseC0
		slot.Motor.C1 = slot.BaseC1
	end
	for _, ws in handles.AllWelds do
		if ws.Weld.Parent then
			ws.Weld.C0 = ws.BaseC0
			ws.Weld.C1 = ws.BaseC1
		end
	end
	for _, pr in handles.AllParts do
		if pr.Part.Parent then
			pr.Part.Size = pr.BaseSize
		end
	end
	for _, sp in handles.SquashParts do
		if sp.Part.Parent then
			sp.Part.Size = sp.BaseSize
		end
	end
end

return MonsterRig
