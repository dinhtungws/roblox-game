--!strict
-- Lune-only harness. Run from the repository root, outside the Rojo tree.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local source = fs.readFile("src/server/Services/DataService.luau")
local function section(first: string, after: string): string
	local start = assert(string.find(source, first, 1, true))
	local stop = assert(string.find(source, after, start, true))
	return string.sub(source, start, stop - 1)
end
local createSession = luau.load([[
local SESSION_JOB_ID, dataStore = ...
local RunService = { IsStudio = function() return true end }
local profiles, dirty = {}, {}
local task = {wait = function() end}
local Rewards = { checkpoint = function() end }
local function createDefaultProfile() return {Range=1} end
local migrateProfile, deepCopy = table.clone, table.clone
]] .. section("local STUDIO =", "local SESSION_JOB_ID =") .. section(
	"local function keyForPlayer",
	"function DataService:ComputeMultipliers"
) .. [[
local player = {UserId = 42, Name = "Fixture"}
local profile = assert(loadWithSessionLock(player))
profiles[42] = profile
return profile, function() return saveProfile(player, true) end
]])
local db = { offline = false }
function db:UpdateAsync(key, transform)
	if self.offline then
		error("simulated offline")
	end
	local value = transform(self[key])
	if value then
		self[key] = value
	end
	return value
end
local first, save = createSession("A", db)
first.Range = 42
assert(save())
assert(db.User_42.StudioWriter == "A" and db.User_42.SessionLock == nil, "A04 invariant 42 failed")
db.offline = true
local fallback, retry = createSession("F", db)
db.offline = false
fallback.Range = 99
assert(not retry(), "A04 invariant 47 failed")
local second, release = createSession("B", db)
assert(second.Range == 42 and db.User_42.StudioWriter == "A", "A04 invariant 49 failed")
assert(release() and db.User_42.StudioWriter == "B", "A04 invariant 50 failed")
print("PASS A04 mock only")
