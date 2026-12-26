--!strict
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local Maid = require(game:GetService("ReplicatedStorage").Shared.Maid)
local TAG = "MysteryAuraTarget"

local art = require(script.Parent.MysteryAuraArt)
type Orbit = { root: BasePart, update: (Camera, number) -> (), destroy: () -> (), low: boolean }
type Candidate = { model: Model, root: BasePart, score: number }
local function start(maid: Maid.Maid, mobile: boolean)
	local active: { [Model]: Orbit } = {}
	local function clear(model: Model)
		local orbit = active[model]
		if orbit then
			active[model] = nil
			orbit.destroy()
		end
	end
	maid:GiveTask(function()
		for model in active do
			clear(model)
		end
	end)
	maid:Connect(tags:GetInstanceRemovedSignal(TAG), clear)
	local refresh, elapsed, time = 1, 0, 0
	maid:Connect(run.Heartbeat, function(dt: number)
		time += dt
		refresh += dt
		elapsed += dt
		if elapsed < 1 / 30 then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera and refresh >= 0.15 then
			refresh = 0
			local low = mobile or player:GetAttribute("FastMode") == true
			local candidates: { Candidate } = {}
			for _, model in tags:GetTagged(TAG) do
				if
					not model:IsA("Model")
					or not model:IsDescendantOf(workspace)
					or model:FindFirstChild("MysterySilhouetteHL")
					-- dressGrip hides the server model once the client sculpt is ready.
					or (model.Name == "HeldMonsterModel" and model:FindFirstChild("HeldSculpt"))
				then
					continue
				end
				local root = model.PrimaryPart
				if not root then
					continue
				end
				local distance = (root.Position - camera.CFrame.Position).Magnitude
				local _, visible = camera:WorldToViewportPoint(root.Position)
				if visible and distance <= (if low then 60 else 110) then
					local priority = if model.Name:match("^MysteryReveal_")
						then 300
						elseif art.isHeld(model) then 150
						else 0
					table.insert(candidates, { model = model, root = root, score = distance - priority })
				end
			end
			table.sort(candidates, function(a, b)
				return a.score < b.score
			end)
			local keep: { [Model]: boolean } = {}
			for i = 1, math.min(#candidates, if low then 6 else 14) do
				local item = candidates[i]
				local model = item.model
				keep[model] = true
				if not active[model] or active[model].root ~= item.root or active[model].low ~= low then
					clear(model)
					active[model] = art.create(model, item.root, low)
				end
			end
			for model in active do
				if not keep[model] then
					clear(model)
				end
			end
		end

		if camera then
			for model, orbit in active do
				if orbit.root:IsDescendantOf(workspace) then
					orbit.update(camera, time)
				else
					clear(model)
				end
			end
		end
	end)
end
return { start = start }
