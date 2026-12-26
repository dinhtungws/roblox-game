--!strict
-- Run from the repository root with lune run tools/test_weapons.luau.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local balance = require("../src/replicated/Config/Balance")
local audio = require("../src/replicated/Config/WeaponAudio")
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
local smoke = loadModule("Config/WeaponAuras")
local catalogue = loadModule("Config/Weapons")
assert(#catalogue.List == 14 and catalogue.DefaultWeaponId == "wooden_katana", "Shop or default changed")
assert(not table.find(catalogue.List, catalogue.BlizzardReward), "Blizzard reward leaked into the cash shop")
assert(catalogue.Get("glacial_sovereign") == catalogue.BlizzardReward, "Missing Blizzard lookup")
local total = 0
local effects = {}
local tracks = {}
local samples = {}
local displayNames = {}
local generator = fs.readFile("tools/blender_scripts/gen_weapon_collection.py")
for id, geometry in shapes do
	local order = geometry.Tier
	local profile = smoke.Profiles[id]
	assert(profile and profile.Tier == order and #profile.Tints == 3, id)
	local spine = geometry.Spine
	assert(spine[1].Y == 0 and spine[#spine].Y == 1 and spine[#spine].X == geometry.Tip.X, id)
	for i = 2, #spine do
		assert(spine[i].Y > spine[i - 1].Y, id)
	end
	local item = catalogue.Get(id)
	assert(item and item.Order == order and item.Id == id and item.VoxelStyleId == id, id)
	assert(not displayNames[item.Name], item.Name)
	displayNames[item.Name] = true
	for _, word in { "staff", "scepter", "sceptre", "wand", "rod" } do
		assert(not string.find(string.lower(item.Name), "%f[%a]" .. word .. "%f[%A]"), item.Name)
	end
	assert(generator:find("('" .. id .. "', '" .. item.Name .. "',", 1, true), "Poster label mismatch for " .. id)
	assert(item.Vfx.Aura.Enabled and #geometry.AuraPath >= 2, id)
	assert(not effects[item.Vfx.EffectId], id)
	effects[item.Vfx.EffectId] = true
	assert(audio.Draws[id], id)
	local lucky = item.Lucky
	assert(lucky and lucky > 0, id)
	if order > 1 and order <= balance.Weapons.Count then
		local prev = catalogue.List[order - 1]
		assert(prev.Lucky < lucky and prev.Price < item.Price and prev.RequiredRange <= item.RequiredRange, id)
		assert(catalogue.List[order] == item and item.Price == balance.GetWeaponCost(order), id)
	end
	local score = audio.Scores[id]
	assert(score and #score >= 2, "Missing layers" .. " for " .. id)
	local style = motion.Get(id)
	assert(style.Train.Draw > 0 and style.Train.Draw < motion.TrainHit, id)
	assert(style.Hunt.Draw > 0 and style.Hunt.Draw < motion.HuntHit, id)
	for _, tone in score do
		assert(tone.Start > 0 and tone.Start <= 4 and tone.Finish > 0 and tone.Finish <= 4, id)
		assert(tone.Delay >= 0 and tone.Duration > 0 and tone.Gain > 0, id)
	end
	assert(not tracks[style] and style.Train.Lift ~= style.Hunt.Lift, id)
	tracks[style] = true
	assert(style.Opening.X * style.Impact.X > 0, "Camera crosses target " .. id)
	local wav = fs.readFile("assets/audio/weapons/" .. id .. ".wav")
	assert(
		wav:sub(1, 4) == "RIFF" and wav:sub(9, 12) == "WAVE" and not samples[wav],
		"Invalid or repeated audio" .. " for " .. id
	)
	samples[wav] = true
	assert(fs.isFile("assets/models/weapons/" .. id .. ".fbx"))
	assert(fs.isFile("assets/textures/weapons/" .. id .. ".png"))
	local tris = 0
	for _, shape in geometry.Shapes do
		assert(#shape == 10 or #shape == 8, "Bad polygon" .. " for " .. id)
		assert(geometry.Palette[shape[1]] and shape[2] > 0, "Invalid material or thickness" .. " for " .. id)
		tris += if #shape == 10 then 12 else 8
	end
	assert(tris < 1500 and geometry.Tip.Y > 2.4, id)
	local manifest = fs.readFile("assets/models/weapons/" .. id .. ".manifest.json")
	assert(tonumber(manifest:match('"triangles":%s*(%d+)')) == tris, "FBX does not match Roblox for " .. id)
	total += 1
end
assert(total == balance.Weapons.Count + 1, "Geometry count does not match the roster")
assert(
	motion.Get("twin_fang_blades").Action == "Cross" and smoke.Profiles.twin_fang_blades.Effect == "Rime",
	"Dual attack does not match its palette"
)
assert(
	catalogue.BlizzardReward.Vfx.EffectId == "Glacier" and motion.Get("glacial_sovereign").Action == "Chop",
	"Blizzard attack does not match its blade"
)
print("Verified", total, "weapons with unique motion, audio and geometry assets")

-- Execute the production reconciliation functions against isolated table fixtures.
-- No profile service or external persistence is started by this test.
local dataSource = fs.readFile("src/server/Services/DataService.luau")
local start = assert(dataSource:find("local function createDefaultProfile", 1, true))
local stop = assert(dataSource:find("local function keyForPlayer", start, true))
local migrate = luau.load(dataSource:sub(start, stop - 1) .. "\nreturn migrateProfile", {
	debugName = "DataService/migration",
	environment = {
		SCHEMA_VERSION = 2,
		BalanceConfig = balance,
		WeaponsConfig = catalogue,
		Rewards = {
			new = function()
				return {}
			end,
		},
		QuestsConfig = { SeasonId = "test", HourlyResetSeconds = 3600, DailyResetSeconds = 86400 },
	},
})()
local original = {
	OwnedSwords = { iron_kunai_blade = true, glacial_sovereign = true, frostbite_greatsword = true },
	EquippedSwordId = "glacial_sovereign",
	Currencies = { Cash = 250, Gems = 35 },
}
local v2 = migrate(original)
for _, profile in { v2, migrate(v2) } do
	assert(
		profile.EquippedWeaponId == "glacial_sovereign" and profile.HotbarSlots[1] == profile.EquippedWeaponId,
		"Lost equipped event weapon"
	)
	for id in original.OwnedSwords do
		assert(profile.OwnedWeapons[id], id)
	end
	assert(
		profile.OwnedWeapons[catalogue.DefaultWeaponId] and not profile.OwnedWeapons.astral_chakram,
		"Ownership changed during migration"
	)
	assert(profile.Currencies.Cash == 250 and profile.Currencies.Gems == 35, "Currency changed during migration")
end
assert(migrate(nil).EquippedWeaponId == catalogue.DefaultWeaponId, "Missing starter weapon")
assert(
	migrate({ EquippedSwordId = "invalid", OwnedSwords = { invalid = true } }).EquippedWeaponId
		== catalogue.DefaultWeaponId,
	"Unknown item did not fall back to default"
)
print("Verified new, migrated, reloaded, and invalid inventory profiles")
