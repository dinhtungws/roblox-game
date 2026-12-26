--!strict
-- Run from the repository root with lune run tools/test_progression.luau.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local balance = require("../src/replicated/Config/Balance")
local proxy = {
	WaitForChild = function(_, key)
		return key
	end,
}
local function loadModule(name: string)
	local source = fs.readFile("src/replicated/" .. name .. ".luau")
	return luau.load(source, {
		debugName = name,
		environment = {
			DateTime = {
				fromUniversalTime = function()
					return { UnixTimestamp = 0 }
				end,
			},
			Vector2 = roblox.Vector2,
			Vector3 = roblox.Vector3,
			Color3 = roblox.Color3,
			script = { Parent = proxy },
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return proxy
						end,
					}
				end,
			},
			require = function(key: string)
				if key == "Balance" then
					return balance
				end
				if key == "Sizes" then
					return {}
				end
				if key == "Types" then
					return {}
				end
				error(key)
			end,
		},
	})()
end
local shapes = loadModule("Shared/Voxels/BladeGeometry")
local motion = loadModule("Config/WeaponMotion")

-- Exercise the production grip transform against the authored R15 rest poses.
-- No character, inventory grant or profile is needed.
local source = fs.readFile("src/server/Services/EconomyService.luau")
local gripSource = assert(source:match("(local function computeGripC0.-)local function mountBladeToHand"))
local grip = luau.load(gripSource .. "\nreturn computeGripC0", {
	environment = { WeaponMotion = motion, CFrame = roblox.CFrame, Vector3 = roblox.Vector3 },
})()
local dummyHand = {
	Name = "RightHand",
	FindFirstChild = function()
		return nil
	end,
}
local angles = roblox.CFrame.Angles
for id in shapes do
	local stance = motion.Get(id)
	local idle = stance.Idle
	for _, side in (if id == "twin_fang_blades" then { "Right", "Left" } else { "Right" }) do
		local sign = if side == "Right" then 1 else -1
		local wrist = if stance.Action == "Flick" then 28 elseif stance.Action == "Spin" then 19 else 0
		local rotation = angles(math.rad(idle.X), math.rad(8 * sign), math.rad(idle.Y * sign))
			* angles(math.rad(idle.Z), 0, 0)
			* angles(math.rad(-12), math.rad(wrist), math.rad(-6 * sign))
			* grip(dummyHand, side, id)
		assert(rotation.UpVector.Z < 0 and rotation.UpVector.Y > 0, id .. " " .. side .. " faces backward")
	end
end
print("Verified forward idle grips for all 15 weapons and mirrored Rime Fangs")
local cash = 0
for _, amount in balance.TrailBonuses do
	assert(amount >= 0 and amount <= 0.10, "Trail cash bonus out of range")
	cash += amount
end
assert(math.abs(cash - balance.Caps.MaxIndexBonus) < 1e-6, "Trail cash bonus sum mismatch")
local train = 0
for _, amount in balance.IndexTrainBonuses do
	assert(amount >= 0 and amount <= 0.10, "Index train bonus out of range")
	train += amount
end
assert(math.abs(train - balance.Caps.MaxIndexBonus) < 1e-6, "Index train bonus sum mismatch")
for count = 0, 60 do
	local bonus = balance.GetIndexBonus(count)
	assert(bonus >= 0 and bonus <= balance.Caps.MaxIndexBonus + 1e-6, "GetIndexBonus out of cap")
end
assert(
	balance.Dummies.Count == 15 and #balance.Dummies.Ranges == 15 and #balance.Dummies.Costs == 15,
	"Expected 15 dummy tiers in Balance"
)
local dummies = loadModule("Config/Dummies")
assert(#dummies.List == 15, "Expected 15 dummy tiers")
local summary = balance.SimulateTypicalPlayer()
local hours = tonumber(summary:match("Campaign complete: ([%d.]+)h"))
assert(hours and hours >= 38 and hours <= 42, summary)
print("Verified 15 dummies, Index bonuses and 40h campaign duration", hours)

local quests = loadModule("Config/Quests")
local function xpForSet(set)
	local result = 0
	for _, quest in set do
		result += quest.PassXP
	end
	return result
end
assert(xpForSet(quests.Hourly) * 30 + xpForSet(quests.Daily) == quests.PassTiers[50].XPRequired, "Quest XP mismatch")
for _, item in quests.EventShop do
	assert(item.Kind ~= "LuckyHunt", "Unexpected LuckyHunt in EventShop")
end
local dice = loadModule("Config/Dice")
local seen = {}
for _, item in balance.Weapons.Shop do
	local row = dice.GetWeaponRow(item.DiceRank)
	assert(#row >= 1 and #row <= 8, "Invalid weapon dice row length")
	seen[#row] = true
end
for i = 1, 8 do
	assert(seen[i], "Missing weapon dice row length " .. tostring(i))
end
assert(
	dice.FormatLineupSummary(dice.GetWeaponRow(balance.Weapons.Blizzard.DiceRank)) == "3x Rainbow • 4x Gold",
	"Blizzard dice lineup mismatch"
)
print("Verified all dice row lengths, Blizzard tiers and 30 hourly quest sets plus one daily set")
