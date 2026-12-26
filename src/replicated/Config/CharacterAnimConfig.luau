--!strict

-- CharacterAnimConfig: Single Source of Truth for:
--   1. Allowlisted AnimationIds (locomotion + owned custom IDs from Config/Assets.luau)
--   2. Held monster visual scaling & chest-cradle pose offsets per SizeTierId
--   3. Weapon idle hold pose & platform ride pose tuning constants

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetsConfig = require(Config:WaitForChild("Assets"))
local SizesConfig = require(Config:WaitForChild("Sizes"))
local Types = require(Shared:WaitForChild("Types"))

export type SizeTierId = Types.SizeTierId

export type HeldTierSpec = {
	MaxExtent: number, -- Max bounding-box dimension in studs (capped at ~2.0 for Massive)
	VerticalOffset: number, -- Y offset relative to UpperTorso center
	ExtraClearanceZ: number, -- Extra forward clearance in studs beyond torso + monster half-depth
	PitchDeg: number, -- Subtle cradle tilt
	YawDeg: number, -- Slight showcase yaw angle so face & profile both read clearly
	ShoulderPitchDeg: number, -- Forward raise of shoulders
	ShoulderInwardDeg: number, -- Inward hug angle around monster sides
	ElbowBendDeg: number, -- Forearm cradle bend
}

export type AnimEntry = {
	Id: string,
	Weight: number,
}

local CharacterAnimConfig = {}

-- Standard Roblox default R15 locomotion animations (owned by Roblox, always valid in every place).
-- ZERO emotes, ZERO toolnone/toolslash/toollunge, ZERO mood tracks.
CharacterAnimConfig.R15Locomotion = {
	idle = {
		{ Id = "http://www.roblox.com/asset/?id=507766388", Weight = 9 },
		{ Id = "http://www.roblox.com/asset/?id=507766666", Weight = 1 },
	},
	walk = {
		{ Id = "http://www.roblox.com/asset/?id=913402848", Weight = 10 },
	},
	run = {
		{ Id = "http://www.roblox.com/asset/?id=913376220", Weight = 10 },
	},
	jump = {
		{ Id = "http://www.roblox.com/asset/?id=507765000", Weight = 10 },
	},
	fall = {
		{ Id = "http://www.roblox.com/asset/?id=507767968", Weight = 10 },
	},
	climb = {
		{ Id = "http://www.roblox.com/asset/?id=507765644", Weight = 10 },
	},
	swim = {
		{ Id = "http://www.roblox.com/asset/?id=913384386", Weight = 10 },
	},
	swimidle = {
		{ Id = "http://www.roblox.com/asset/?id=913389285", Weight = 10 },
	},
	sit = {
		{ Id = "http://www.roblox.com/asset/?id=2506281703", Weight = 10 },
	},
} :: { [string]: { AnimEntry } }

-- Standard Roblox default R6 locomotion animations (fallback if R6 rig ever spawns)
CharacterAnimConfig.R6Locomotion = {
	idle = {
		{ Id = "http://www.roblox.com/asset/?id=180435571", Weight = 9 },
		{ Id = "http://www.roblox.com/asset/?id=180435792", Weight = 1 },
	},
	walk = {
		{ Id = "http://www.roblox.com/asset/?id=180426354", Weight = 10 },
	},
	run = {
		{ Id = "http://www.roblox.com/asset/?id=180426354", Weight = 10 },
	},
	jump = {
		{ Id = "http://www.roblox.com/asset/?id=125750702", Weight = 10 },
	},
	fall = {
		{ Id = "http://www.roblox.com/asset/?id=180436148", Weight = 10 },
	},
	climb = {
		{ Id = "http://www.roblox.com/asset/?id=180436334", Weight = 10 },
	},
	sit = {
		{ Id = "http://www.roblox.com/asset/?id=178130996", Weight = 10 },
	},
} :: { [string]: { AnimEntry } }

-- Extracts the numeric asset ID from rbxassetid://123 or http(s)://www.roblox.com/asset/?id=123
function CharacterAnimConfig.ExtractNumericId(rawId: string?): string?
	if typeof(rawId) ~= "string" or rawId == "" then
		return nil
	end
	local digits = string.match(rawId, "(%d+)")
	if digits and digits ~= "0" then
		return digits
	end
	return nil
end

-- Build exact allowlist sets keyed by numeric asset ID
local ALLOWED_LOCOMOTION: { [string]: boolean } = {}
local ALLOWED_PLATFORM: { [string]: boolean } = {}
local ALLOWED_CUTSCENE: { [string]: boolean } = {}
local FALL_OR_JUMP_IDS: { [string]: boolean } = {}

local function registerTable(tbl: { [string]: { AnimEntry } })
	for animName, entries in pairs(tbl) do
		for _, entry in entries do
			local numId = CharacterAnimConfig.ExtractNumericId(entry.Id)
			if numId then
				ALLOWED_LOCOMOTION[numId] = true
				if animName == "fall" or animName == "jump" then
					FALL_OR_JUMP_IDS[numId] = true
				elseif animName == "idle" then
					ALLOWED_PLATFORM[numId] = true
				end
			end
		end
	end
end

registerTable(CharacterAnimConfig.R15Locomotion)
registerTable(CharacterAnimConfig.R6Locomotion)

-- Also allow any owned custom animation IDs explicitly configured in Config/Assets.luau
for _, animId in pairs(AssetsConfig.Animations :: { [string]: string }) do
	local numId = CharacterAnimConfig.ExtractNumericId(animId)
	if numId then
		ALLOWED_LOCOMOTION[numId] = true
		ALLOWED_PLATFORM[numId] = true
		ALLOWED_CUTSCENE[numId] = true
	end
end

function CharacterAnimConfig.IsAllowedAnimation(rawId: string?, mode: "Normal" | "Platform" | "Cutscene"): boolean
	local numId = CharacterAnimConfig.ExtractNumericId(rawId)
	if not numId then
		return false
	end
	if mode == "Cutscene" then
		return ALLOWED_CUTSCENE[numId] == true
	elseif mode == "Platform" then
		return ALLOWED_PLATFORM[numId] == true
	end
	return ALLOWED_LOCOMOTION[numId] == true
end

function CharacterAnimConfig.IsFallOrJumpAnimation(rawId: string?): boolean
	local numId = CharacterAnimConfig.ExtractNumericId(rawId)
	return numId ~= nil and FALL_OR_JUMP_IDS[numId] == true
end

-- =============================================================================
-- HELD MONSTER VISUAL SCALE & CRADLE POSE CONFIG PER SIZE TIER
-- Caps Huge/Gigantic/Massive visual size cleanly at ~2.0 studs while keeping
-- species proportions & keeping the monster comfortably cradled in front of chest.
-- =============================================================================
CharacterAnimConfig.HeldMonsterBySize = {
	Normal = {
		MaxExtent = 1.20,
		VerticalOffset = 0.04,
		ExtraClearanceZ = 0.24,
		PitchDeg = 4,
		YawDeg = -22,
		ShoulderPitchDeg = 24,
		ShoulderInwardDeg = 22,
		ElbowBendDeg = 46,
	},
	Big = {
		MaxExtent = 1.40,
		VerticalOffset = 0.06,
		ExtraClearanceZ = 0.26,
		PitchDeg = 4,
		YawDeg = -20,
		ShoulderPitchDeg = 26,
		ShoulderInwardDeg = 18,
		ElbowBendDeg = 44,
	},
	Large = {
		MaxExtent = 1.60,
		VerticalOffset = 0.08,
		ExtraClearanceZ = 0.28,
		PitchDeg = 3,
		YawDeg = -18,
		ShoulderPitchDeg = 28,
		ShoulderInwardDeg = 14,
		ElbowBendDeg = 42,
	},
	Huge = {
		MaxExtent = 1.80,
		VerticalOffset = 0.12,
		ExtraClearanceZ = 0.30,
		PitchDeg = 2,
		YawDeg = -16,
		ShoulderPitchDeg = 30,
		ShoulderInwardDeg = 11,
		ElbowBendDeg = 40,
	},
	Gigantic = {
		MaxExtent = 1.92,
		VerticalOffset = 0.15,
		ExtraClearanceZ = 0.32,
		PitchDeg = 2,
		YawDeg = -15,
		ShoulderPitchDeg = 32,
		ShoulderInwardDeg = 8,
		ElbowBendDeg = 38,
	},
	Massive = {
		MaxExtent = 2.00,
		VerticalOffset = 0.18,
		ExtraClearanceZ = 0.34,
		PitchDeg = 2,
		YawDeg = -14,
		ShoulderPitchDeg = 34,
		ShoulderInwardDeg = 6,
		ElbowBendDeg = 36,
	},
} :: { [SizeTierId]: HeldTierSpec }

function CharacterAnimConfig.GetHeldTierSpec(sizeTier: any): HeldTierSpec
	local canon = SizesConfig.Normalize(sizeTier)
	if canon == "Colossal" or canon == "Titanic" then
		canon = "Massive"
	end
	return CharacterAnimConfig.HeldMonsterBySize[canon] or CharacterAnimConfig.HeldMonsterBySize.Normal
end

-- Smooth equip/unequip & mode transition blend times (seconds)
CharacterAnimConfig.EQUIP_BLEND_TIME = 0.18
CharacterAnimConfig.RIDE_BLEND_TIME = 0.28
CharacterAnimConfig.LEAN_RESPONSE = 10.5
CharacterAnimConfig.LOCOMOTION_FADE = 0.13

function CharacterAnimConfig.EasePose(t: number): number
	return t * t * (3 - 2 * t)
end

return CharacterAnimConfig
