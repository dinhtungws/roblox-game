-- Temporary Studio playtest only. Run in StarterPlayerScripts on a fresh, unarmed character.
if not game:GetService("RunService"):IsStudio() then
	return
end
local function run()
	local rs = game.ReplicatedStorage
	local p = game.Players.LocalPlayer
	local c = p.Character
	local v = require(rs.Shared.Voxels.VoxelWeapons)
	local a = require(p.PlayerScripts.Controllers.WeaponAuraController)
	local anim = require(p.PlayerScripts.Modules.ProceduralAnim)
	local old = c:GetAttribute("EquippedWeaponId")
	assert(not c:FindFirstChild("EquippedWeaponModel"))
	local lib = rs:FindFirstChild("WeaponPilot")
	local fixture = not lib
	if fixture then
		lib = Instance.new("Folder", rs)
		lib.Name = "WeaponPilot"
	end
	local results = { fixtures = fixture }
	for _, row in
		{ { "wooden_katana", "01B", "SolarCrown" }, { "twin_fang_blades", "08A", "WolfEyes" }, {
			"astral_chakram",
			"13B",
			"Polaris",
		} }
	do
		local id, code, fx = unpack(row)
		local dual = code == "08A"
		local models = {}
		local ok, err = pcall(function()
			if fixture then
				local f = Instance.new("Folder", lib)
				f.Name = code
				for _, side in (dual and { "Right", "Left" } or { "Right" }) do
					local g = Instance.new("Folder", f)
					g.Name = side
					for j, name in { "Carrier", "Orbit", "Polaris", "StarTracks" } do
						local m = Instance.new("MeshPart", g)
						m.Name = name
						m.Size = Vector3.new(0.2, 0.5, 0.15)
						m.CFrame = CFrame.new(0, j * 0.5, 0)
					end
				end
			end
			local preview = v.CreateWeaponModel(id, true)
			assert(
				preview:GetAttribute("PilotVariant") == code and #preview:GetChildren() == (dual and 9 or 5),
				"preview"
			)
			preview:Destroy()
			c:SetAttribute("EquippedWeaponId", id)
			for _, side in (dual and { "Right", "Left" } or { "Right" }) do
				local hand = c[side .. "Hand"]
				local left = side == "Left"
				local m = if left
					then v.CreateOffhandWeaponModel(id, false, { HandleOnly = true })
					else v.CreateWeaponModel(id, false, { HandleOnly = true })
				table.insert(models, m)
				m.Name = left and "EquippedOffhandWeaponModel" or "EquippedWeaponModel"
				local joint = Instance.new("Motor6D", m.Handle)
				joint.Name = side .. "WeaponGripMotor"
				joint.Part0 = hand
				joint.Part1 = m.Handle
				joint.C0 = CFrame.new(hand[side .. "GripAttachment"].Position)
					* CFrame.Angles(math.rad(-51), 0, math.rad(left and 18 or -18))
					* CFrame.Angles(0, math.rad(left and -90 or 90), 0)
				m.Parent = c
			end
			-- Let the actual client watcher attach effects.
			task.wait(0.12)
			local h = models[1].Handle
			local spin = code == "13B" and h.BladeDetails.Orbit.VoxelWeld
			local start = spin and spin.C0
			for _, m in models do
				assert(m.Handle:FindFirstChild(fx), fx)
				assert(m.Handle.BladeDetails:GetAttribute("PilotVariant") == code, "variant")
				assert(#m.Handle.BladeDetails:GetChildren() == 4, "count")
			end
			local hit, kill, done, train = 0, 0, 0, 0
			local t = anim.PlayLoopingSlash(c, 0.65, 1, function()
				train += 1
			end)
			task.wait(0.81)
			t:Stop()
			a:SetSwinging(c, true, 0.45)
			anim.PlayOneShotSlash(c, 0.85, function()
				hit += 1
			end, function()
				kill += 1
			end, function()
				done += 1
			end, id)
			task.wait(0.17)
			local trails = 0
			for _, m in models do
				for _, item in m:GetDescendants() do
					if item:IsA("Trail") and item.Enabled then
						trails += 1
					end
				end
			end
			task.wait(0.96)
			results[code] = {
				train = train,
				hit = hit,
				kill = kill,
				done = done,
				trails = trails,
				off = not h:FindFirstChildOfClass("Trail").Enabled,
				spin = spin and start ~= spin.C0,
			}
		end)
		if not ok then
			results[code] = tostring(err)
		end
		a:SetSwinging(c, false)
		for _, m in models do
			local details = m.Handle:FindFirstChild("BladeDetails")
			m.Parent = nil
			task.wait(0.1)
			if details and details.Parent then
				results[code] = "cleanup failed"
			end
			m:Destroy()
		end
	end
	c:SetAttribute("EquippedWeaponId", old)
	if fixture then
		lib:Destroy()
	end
	return results
end
task.wait(6)
local ok, r = pcall(run)
script:SetAttribute("Report", game:GetService("HttpService"):JSONEncode({ ok, r }))
