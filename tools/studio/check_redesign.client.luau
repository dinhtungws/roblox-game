if not game:GetService("RunService"):IsStudio() then
	return
end
local function run()
	local rs = game.ReplicatedStorage
	local p = game.Players.LocalPlayer
	local c = p.Character or p.CharacterAdded:Wait()
	c:WaitForChild("RightHand")
	task.wait(2)
	local v = require(rs.Shared.Voxels.VoxelWeapons)
	local a = require(p.PlayerScripts.Controllers.WeaponAuraController)
	local anim = require(p.PlayerScripts.Modules.ProceduralAnim)
	local old = c:GetAttribute("EquippedWeaponId")
	assert(not c:FindFirstChild("EquippedWeaponModel"))
	local lib = rs:FindFirstChild("WeaponPilot")
	assert(lib, "Missing imported models")
	game:GetService("ContentProvider"):PreloadAsync(lib:GetDescendants())
	c:SetAttribute("HeldItemKind", "Weapon")
	local results = {}
	local root = c.HumanoidRootPart
	root.Anchored = true
	local previous = root.CFrame
	root.CFrame = CFrame.new(0, 700, 0)
	local shop = p.PlayerGui:WaitForChild("WeaponShopUI", 12)
	local previews = 0
	for _, m in shop:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("PilotVariant") then
			previews += 1
		end
	end
	script:SetAttribute("Shop", previews)
	for _, row in
		{
			{ "iron_kunai_blade", "02", "MoonOrbit" },
			{ "gale_wind_katana", "03", "WindSpiral" },
			{ "dusk_mace", "04", "DuskPulse" },
			{ "sunstone_cleaver", "05", "SolarWheel" },
			{ "coral_fan", "06", "PearlWake" },
			{ "frostbite_greatsword", "07", "Icefall" },
			{ "stormbreaker_odachi", "09", "StormCore" },
			{ "void_rift_katana", "10", "RiftSplit" },
			{ "dragon_halberd", "11", "DragonEye" },
			{ "crimson_demon_blade", "12", "PhoenixWings" },
			{ "celestial_rail_blade", "14", "SeraphHalo" },
			{ "glacial_sovereign", "15", "BlizzardCrown" },
			{ "wooden_katana", "01B", "SolarCrown" },
			{ "twin_fang_blades", "08A", "WolfEyes" },
			{ "astral_chakram", "13B", "Polaris" },
		}
	do
		local id, code, fx = unpack(row)
		local dual = code == "08A"
		local models = {}
		local ok, err = pcall(function()
			local preview = v.CreateWeaponModel(id, true)
			assert(
				preview:GetAttribute("PilotVariant") == code
					and #preview:GetChildren() == (dual and 9 or #code == 2 and 2 or 5),
				"preview"
			)
			preview:Destroy()
			assert(rs.ArmoryPlaytest:InvokeServer(id), "server grip")
			task.wait(1.5)
			table.insert(models, (assert(c:FindFirstChild("EquippedWeaponModel"))))
			if dual then
				table.insert(models, (assert(c:FindFirstChild("EquippedOffhandWeaponModel"))))
			end
			local h = models[1].Handle
			for _, model in models do
				for _, piece in model.Handle.BladeDetails:GetChildren() do
					local sa = piece:FindFirstChildOfClass("SurfaceAppearance")
					assert(
						piece:IsA("MeshPart") and piece.MeshId ~= "" and (piece.TextureID ~= "" or (sa ~= nil)),
						"missing mesh or texture"
					)
				end
			end
			for _, m in models do
				local j = m.Handle:FindFirstChildOfClass("Motor6D")
				assert((m.Handle.Position - (j.Part0.CFrame * j.C0).Position).Magnitude < 0.1, "grip")
				local dot = m.Handle.CFrame.UpVector:Dot(root.CFrame.LookVector)
				assert(j.C0.UpVector.Z < -0.5 and dot > 0, "forward " .. dot)
			end
			local spin = code == "13B" and h.BladeDetails.Orbit.VoxelWeld
			local start = spin and spin.C0
			for _, m in models do
				assert(m.Handle:FindFirstChild(fx), fx)
				assert(m.Handle.BladeDetails:GetAttribute("PilotVariant") == code, "variant")
				assert(#m.Handle.BladeDetails:GetChildren() == (if #code == 2 then 1 else 4), "count")
			end
			local hit, kill, done, train = 0, 0, 0, 0
			local t = anim.PlayLoopingSlash(c, 0.65, 1, function()
				train += 1
			end)
			local deadline = os.clock() + 2.5
			repeat
				task.wait(0.05)
			until train > 0 or os.clock() > deadline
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
			local untilTime = os.clock() + 4
			repeat
				task.wait(0.07)
			until (done > 0 and not h:FindFirstChildOfClass("Trail").Enabled) or os.clock() > untilTime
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
		script:SetAttribute("Progress", game:GetService("HttpService"):JSONEncode(results))
		a:SetSwinging(c, false)
		rs.ArmoryPlaytest:InvokeServer("")
		task.wait(0.25)
		for _, m in models do
			if m.Parent then
				results[code] = "cleanup failed"
			end
		end
	end

	root.CFrame = previous
	root.Anchored = false
	require(p.PlayerScripts.Controllers.StateController):OpenModal("Index")
	return results
end
task.wait(6)
local ok, r = pcall(run)
script:SetAttribute("Report", game:GetService("HttpService"):JSONEncode({ ok, r }))
