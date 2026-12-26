--!strict

-- BlizzardShatterCutscene: timed-step cutscene for slashing a Blizzard special monster.
-- Follows roblox-cutscene-timeline: step list {duration, run, cleanup}, shared timeScale,
-- skippable, server-owned reward, and guaranteed cleanup.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BlizzardConfig = require(Config:WaitForChild("Blizzard"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Types = require(Shared:WaitForChild("Types"))

export type ShatterOptions = {
	Result: Types.HuntResultPayload,
	SpotPosition: Vector3,
	TargetModel: Model?,
	ParentGui: ScreenGui,
	OnCommitResult: () -> (),
	OnHideLuckBanner: (() -> ())?,
}

type TimelineStep = {
	duration: number,
	run: () -> (),
	cleanup: (() -> ())?,
}

local BlizzardShatterCutscene = {}

local playing = false
local skipRequested = false
local abortRequested = false

function BlizzardShatterCutscene.IsPlaying(): boolean
	return playing
end

function BlizzardShatterCutscene.RequestSkip()
	skipRequested = true
end

function BlizzardShatterCutscene.Abort()
	abortRequested = true
	skipRequested = true
end

function BlizzardShatterCutscene.Play(opts: ShatterOptions): boolean
	if playing then
		return false
	end
	playing = true
	skipRequested = false
	abortRequested = false

	local cfg = BlizzardConfig.Rewards.Cutscene
	local rewardGems = opts.Result.BlizzardGemsReward or 0
	local cleanupFns: { () -> () } = {}

	local function addCleanup(fn: () -> ())
		table.insert(cleanupFns, fn)
	end

	local function runAllCleanup()
		for i = #cleanupFns, 1, -1 do
			pcall(cleanupFns[i])
		end
		table.clear(cleanupFns)
	end

	-- Overlay container + Skip button
	local overlay = Instance.new("Frame")
	overlay.Name = "BlizzardShatterOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.Parent = opts.ParentGui
	addCleanup(function()
		if overlay.Parent then
			overlay:Destroy()
		end
	end)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipShatterBtn"
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	skipBtn.Position = UDim2.new(1, -24, 0, 24)
	skipBtn.Size = UDim2.fromOffset(110, 40)
	skipBtn.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
	skipBtn.Font = Enum.Font.FredokaOne
	skipBtn.Text = "SKIP >>"
	skipBtn.TextColor3 = Color3.fromRGB(235, 250, 255)
	skipBtn.TextScaled = true
	skipBtn.Parent = overlay
	Instance.new("UICorner", skipBtn).CornerRadius = UDim.new(0, 12)
	local skStroke = Instance.new("UIStroke", skipBtn)
	skStroke.Color = Color3.fromRGB(100, 232, 255)
	skStroke.Thickness = 3
	skipBtn.MouseButton1Click:Connect(function()
		skipRequested = true
	end)

	-- 3D Ice Crystal Shards folder
	local shardsFolder = Instance.new("Folder")
	shardsFolder.Name = "BlizzardShatterShards"
	shardsFolder.Parent = Workspace
	addCleanup(function()
		if shardsFolder.Parent then
			shardsFolder:Destroy()
		end
	end)

	local shards: { { Part: Part, Vel: Vector3 } } = {}
	local flyingIcons: { TextLabel } = {}
	local countLbl: TextLabel? = nil
	local rewardCard: Frame? = nil

	local steps: { TimelineStep } = {
		-- Step 1: Shatter the special monster into glowing ice crystals (slow-mo feel)
		{
			duration = cfg.ShatterDuration,
			run = function()
				if opts.OnHideLuckBanner then
					opts.OnHideLuckBanner()
				end
				if opts.TargetModel and opts.TargetModel.Parent then
					opts.TargetModel:Destroy()
				end
				local rng = Random.new()
				for i = 1, 18 do
					local shard = Instance.new("Part")
					shard.Name = `IceShard_{i}`
					shard.Size = Vector3.new(
						rng:NextNumber(0.45, 1.15),
						rng:NextNumber(0.7, 1.6),
						rng:NextNumber(0.45, 1.15)
					)
					shard.Color = if i % 2 == 0 then Color3.fromRGB(105, 236, 255) else Color3.fromRGB(228, 248, 255)
					shard.Material = Enum.Material.Neon
					shard.Anchored = true
					shard.CanCollide = false
					shard.CanQuery = false
					shard.CFrame = CFrame.new(opts.SpotPosition + Vector3.new(0, 2.2, 0))
						* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
					shard.Parent = shardsFolder

					local angle = (i / 18) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
					local spd = rng:NextNumber(10, 20) * cfg.TimeScale
					local vel = Vector3.new(math.cos(angle) * spd, rng:NextNumber(6, 14) * cfg.TimeScale, math.sin(angle) * spd)
					table.insert(shards, { Part = shard, Vel = vel })
				end

				local conn: RBXScriptConnection? = nil
				conn = RunService.RenderStepped:Connect(function(dt)
					for _, s in shards do
						if s.Part.Parent then
							s.Part.CFrame = s.Part.CFrame + s.Vel * dt
							s.Part.CFrame = s.Part.CFrame * CFrame.Angles(dt * 2, dt * 3, 0)
							s.Part.Transparency = math.min(1, s.Part.Transparency + dt * 0.9)
						end
					end
				end)
				addCleanup(function()
					if conn then
						conn:Disconnect()
					end
				end)
			end,
		},
		-- Step 2: 2D Ice Crystals fly from center toward the bottom-left Blizzard Gems counter
		{
			duration = cfg.FlyToCounterDuration,
			run = function()
				opts.OnCommitResult()
				local rng = Random.new()
				for i = 1, 10 do
					local crystal = Instance.new("TextLabel")
					crystal.Size = UDim2.fromOffset(36, 36)
					crystal.AnchorPoint = Vector2.new(0.5, 0.5)
					crystal.Position = UDim2.fromScale(0.5 + rng:NextNumber(-0.08, 0.08), 0.48 + rng:NextNumber(-0.06, 0.06))
					crystal.BackgroundTransparency = 1
					crystal.Font = Enum.Font.FredokaOne
					crystal.Text = "❄"
					crystal.TextColor3 = Color3.fromRGB(130, 240, 255)
					crystal.TextScaled = true
					crystal.Parent = overlay
					local st = Instance.new("UIStroke", crystal)
					st.Color = Color3.fromRGB(12, 24, 52)
					st.Thickness = 2
					table.insert(flyingIcons, crystal)

					task.delay((i - 1) * 0.04, function()
						if not crystal.Parent then
							return
						end
						TweenService:Create(
							crystal,
							TweenInfo.new(cfg.FlyToCounterDuration * 0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
							{
								Position = UDim2.new(0.06, 0, 0.84, 0),
								TextTransparency = 0.4,
							}
						):Play()
					end)
				end
			end,
		},
		-- Step 3: "+N Blizzard Gems" count-up card
		{
			duration = cfg.CountUpDuration + 0.65,
			run = function()
				local card = Instance.new("Frame")
				card.Name = "BlizzardGemRewardCard"
				card.AnchorPoint = Vector2.new(0.5, 0.5)
				card.Position = UDim2.fromScale(0.5, 0.42)
				card.Size = UDim2.fromOffset(420, 118)
				card.BackgroundColor3 = Color3.fromRGB(18, 22, 43)
				card.Parent = overlay
				rewardCard = card

				local uiScale = Instance.new("UIScale", card)
				uiScale.Scale = 0.7
				Instance.new("UICorner", card).CornerRadius = UDim.new(0, 16)
				local st = Instance.new("UIStroke", card)
				st.Color = Color3.fromRGB(110, 234, 255)
				st.Thickness = 4

				local title = Instance.new("TextLabel")
				title.Size = UDim2.new(1, -20, 0, 34)
				title.Position = UDim2.fromOffset(10, 10)
				title.BackgroundTransparency = 1
				title.Font = Enum.Font.FredokaOne
				title.Text = `{string.upper(opts.Result.SizeId)} {string.upper(opts.Result.SpeciesName)} SHATTERED!`
				title.TextColor3 = Color3.fromRGB(175, 242, 255)
				title.TextScaled = true
				title.Parent = card
				Instance.new("UIStroke", title).Thickness = 2

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -20, 0, 56)
				lbl.Position = UDim2.fromOffset(10, 48)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.FredokaOne
				lbl.Text = "+0 Blizzard Gems"
				lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
				lbl.TextScaled = true
				lbl.Parent = card
				local lblStroke = Instance.new("UIStroke", lbl)
				lblStroke.Color = Color3.fromRGB(12, 26, 56)
				lblStroke.Thickness = 3
				countLbl = lbl

				TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

				local elapsed = 0
				local countConn: RBXScriptConnection? = nil
				countConn = RunService.RenderStepped:Connect(function(dt)
					elapsed += dt
					local a = math.clamp(elapsed / math.max(0.1, cfg.CountUpDuration), 0, 1)
					local cur = math.round(rewardGems * a)
					if countLbl and countLbl.Parent then
						countLbl.Text = `❄ +{NumberFormat.Abbreviate(cur)} Blizzard Gems`
					end
					if a >= 1 and countConn then
						countConn:Disconnect()
						countConn = nil
					end
				end)
				addCleanup(function()
					if countConn then
						countConn:Disconnect()
					end
				end)
			end,
		},
	}

	-- Execute steps sequentially, allowing instant skip at any time
	for _, step in steps do
		if skipRequested or abortRequested then
			break
		end
		step.run()
		local t0 = os.clock()
		while (os.clock() - t0) < step.duration do
			if skipRequested or abortRequested then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if step.cleanup then
			step.cleanup()
		end
	end

	-- Guarantee server result is committed even on skip/abort
	opts.OnCommitResult()
	if rewardCard and countLbl and countLbl.Parent then
		countLbl.Text = `❄ +{NumberFormat.Abbreviate(rewardGems)} Blizzard Gems`
	end

	runAllCleanup()
	playing = false
	return not abortRequested
end

return BlizzardShatterCutscene
