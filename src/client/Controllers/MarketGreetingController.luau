--!strict

-- Local greetings let each visitor see the wave as they approach the counter.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MarketGreetingController = { Name = "MarketGreetingController" }
local TAG = "MarketVendor"
local APPROACH = 22
local LEAVE = 27
local RAISE = 0.43
local SWING = 1.42
local LOWER = 0.53
local DURATION = RAISE + SWING + LOWER

type Vendor = {
	body: BasePart,
	shoulder: Motor6D,
	elbow: Motor6D,
	wrist: Motor6D,
	neck: Motor6D,
	near: boolean,
	started: number?,
	nextWave: number,
}

local vendors: { [Instance]: Vendor } = {}

local function register(npc: Instance)
	if not npc:IsA("Model") or not npc.PrimaryPart then
		return
	end
	local shoulder = npc:FindFirstChild("UpperArmJoint")
	local elbow = npc:FindFirstChild("ForearmJoint")
	local wrist = npc:FindFirstChild("PalmJoint")
	local neck = npc:FindFirstChild("HeadJoint")
	if
		not (
			shoulder
			and shoulder:IsA("Motor6D")
			and elbow
			and elbow:IsA("Motor6D")
			and wrist
			and wrist:IsA("Motor6D")
			and neck
			and neck:IsA("Motor6D")
		)
	then
		return
	end
	vendors[npc] = {
		body = npc.PrimaryPart,
		shoulder = shoulder,
		elbow = elbow,
		wrist = wrist,
		neck = neck,
		near = false,
		started = nil,
		nextWave = 0,
	}
end

local function ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

local function pose(v: Vendor, t: number)
	local lift = ease(t / RAISE) * ease((DURATION - t) / LOWER)
	local phase = math.clamp((t - RAISE) / SWING, 0, 1) * 5 * math.pi
	local sway = math.cos(phase)
	-- The elbow starts bent forward over the counter. Rotate into the
	-- waving plane relative to its authored bind pose, without accumulating drift.
	local raised = CFrame.Angles(0, 0, math.rad(-100 + 21 * sway))
	v.shoulder.Transform = CFrame.Angles(0, 0, math.rad(-68 * lift))
	v.elbow.Transform = CFrame.new():Lerp(v.elbow.C0.Rotation:Inverse() * raised, lift)
	v.wrist.Transform = CFrame.Angles(0, 0, math.rad(10 * math.cos(phase - 0.52) * lift))
	v.neck.Transform = CFrame.Angles(math.rad(6 * math.sin(math.pi * t / DURATION)), 0, math.rad(4 * lift))
end

function MarketGreetingController:Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(register)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(npc)
		vendors[npc] = nil
	end)
	for _, npc in CollectionService:GetTagged(TAG) do
		register(npc)
	end

	local nextCheck = 0
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		if now >= nextCheck then
			nextCheck = now + 0.15
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			for _, v in vendors do
				local offset = if root and root:IsA("BasePart")
					then v.body.CFrame:PointToObjectSpace(root.Position)
					else nil
				local nearby = offset ~= nil
					and offset.Z > 0
					and offset.Magnitude <= (if v.near then LEAVE else APPROACH)
				if nearby and not v.near and now >= v.nextWave then
					v.started = now
					v.nextWave = now + 4
				end
				v.near = nearby
			end
		end
		for _, v in vendors do
			local start = v.started
			if start then
				local elapsed = now - start
				if elapsed >= DURATION then
					pose(v, 0)
					v.started = nil
				else
					pose(v, elapsed)
				end
			end
		end
	end)
end

return MarketGreetingController
