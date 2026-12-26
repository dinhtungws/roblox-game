--!strict
local RS = game:GetService("ReplicatedStorage")
local Q = require(RS.Config.Quests)
local Types = require(RS.Shared.Types)
local UI = require(script.Parent.UITheme)
local Alerts = {}

function Alerts.count(data: Types.PlayerData): (number, number, number)
	local pass = data.EventPass
	local rewards = 0
	for _, tier in Q.PassTiers do
		if tier.Level <= pass.Level then
			local key = tostring(tier.Level)
			if not pass.ClaimedFree[key] then
				rewards += 1
			end
			if pass.IsPremium and not pass.ClaimedPremium[key] then
				rewards += 1
			end
		end
	end
	local function ready(hourly: boolean): number
		local n = 0
		for _, quest in (if hourly then Q.Hourly else Q.Daily) do
			quest = Q.Resolve(quest, data.Quests.DailyResetAt)
			local entry = data.Quests.Progress[quest.Id]
			if entry and not entry.Claimed and entry.Value >= quest.Target then
				n += 1
			end
		end
		return n
	end
	return rewards, ready(true), ready(false)
end

function Alerts.show(parent: GuiObject, count: number, summary: boolean?)
	local badge = parent:FindFirstChild("PassAlert") :: TextLabel?
	if not badge then
		badge = UI.Caption(parent, "PassAlert", "", 0, 0, 32, 32)
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.96, 0.09)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = Color3.new(1, 1, 1)
		badge.ZIndex = 20
		UI.AddCorner(badge, 32)
		UI.AddGradient(badge, Color3.fromRGB(255, 70, 81), Color3.fromRGB(182, 4, 29), 90)
		UI.AddStroke(badge, Color3.fromRGB(83, 5, 17), 3, Enum.ApplyStrokeMode.Border)
	end
	badge.Text = if summary then "!" else tostring(count)
	badge.Visible = count > 0
end
return Alerts
