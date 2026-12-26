--!strict
local Tags = game:GetService("CollectionService")
local Run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local Maid = require(game:GetService("ReplicatedStorage").Shared.Maid)
local Biomes = require(game:GetService("ReplicatedStorage").Config.Biomes)

type Gate = {
	base: BasePart,
	origin: CFrame,
	distance: number,
}
local function start(maid: Maid.Maid, mobile: boolean)
	local near = if mobile then 60 else 110
	local active: { [BasePart]: boolean } = {}
	local draw = require(script.Parent.GateArt).new(maid)

	local visible: { Gate } = {}
	local elapsed, refresh, distant = 0, 1, 0
	local fast = false
	maid:Connect(Run.Heartbeat, function(dt: number)
		elapsed += dt
		refresh += dt
		distant += dt
		if elapsed < 1 / 30 then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		local mode = player:GetAttribute("FastMode") == true
		if refresh >= 0.25 or not camera or mode ~= fast then
			fast = mode
			refresh = 0
			table.clear(visible)
			if camera then
				for _, door in Tags:GetTagged("BiomeDoorway") do
					if not door:IsDescendantOf(workspace) then
						continue
					end
					local base = door:FindFirstChild("DoorGlow_Threshold") or door:FindFirstChild("DarkFloor")
					if not base or not base:IsA("BasePart") then
						continue
					end
					local origin = base.CFrame
					if base.Name == "DarkFloor" then
						local biome = Biomes.Get(tostring(door:GetAttribute("BiomeId")))
						local index = tonumber(door:GetAttribute("DoorIndex"))
						local entry = biome and index and biome.Doors[index]
						if not biome or not entry then
							continue
						end
						-- Expansion arches live outside the tagged tunnel. Side points out of the valley.
						origin = CFrame.new(entry.WorldPosition + Vector3.new(-entry.Side * 2, 0.12, 0))
					end
					local distance = (camera.CFrame.Position - origin.Position).Magnitude
					table.insert(visible, {
						base = base,
						origin = origin,
						distance = distance,
					})
				end
				table.sort(visible, function(a: Gate, b: Gate)
					return a.distance < b.distance
				end)
			end
			local keep: { [BasePart]: boolean } = {}
			for _, gate in visible do
				keep[gate.base] = true
			end
			for base in active do
				if not keep[base] then
					draw(base, nil, "", 1, 0)
					active[base] = nil
				end
			end
		end

		local now = os.clock()
		local updateFar = distant >= 1 / (if fast then 8 else 10)
		if updateFar then
			distant = 0
		end
		-- Spread initial construction over frames, nearest first.
		local builds = 2
		for _, g in visible do
			local base = g.base
			if not base.Parent or not base:IsDescendantOf(workspace) then
				if active[base] then
					draw(base, nil, "", 1, 0)
					active[base] = nil
				end
				continue
			end
			if not active[base] then
				if builds == 0 then
					continue
				end
				builds -= 1
				active[base] = true
			elseif g.distance > near and not updateFar then
				continue
			end
			local direction = tonumber(base.Parent:GetAttribute("Side")) or 1
			draw(base, g.origin, tostring(base.Parent:GetAttribute("BiomeId")), direction, now)
		end
	end)
end
return { start = start }
