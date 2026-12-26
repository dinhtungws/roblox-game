--!strict
local Rewards = {
	Daily = { 20, 30, 40, 50, 60, 80, 150 },
	Minutes = { 5, 15, 30, 60, 90, 120 },
	Online = { 5, 10, 15, 20, 30, 50 },
}
export type Progress = { LastDay: number, NextDay: number, OnlineCount: number, Seconds: number, Updated: number }

function Rewards.new(now: number): Progress
	return { LastDay = -1, NextDay = 1, OnlineCount = 0, Seconds = 0, Updated = now }
end

function Rewards.day(now: number): number
	return math.floor(now / 86400)
end

-- Read without mutating so the HUD can project the server snapshot.
function Rewards.online(p: Progress, now: number): (number, number)
	if Rewards.day(now) > Rewards.day(p.Updated) then
		return now % 86400, 0
	end
	return p.Seconds + math.max(0, now - p.Updated), p.OnlineCount
end

function Rewards.checkpoint(p: Progress, now: number, joining: boolean)
	if joining then
		if Rewards.day(now) > Rewards.day(p.Updated) then
			p.Seconds, p.OnlineCount = 0, 0
		end
	else
		p.Seconds, p.OnlineCount = Rewards.online(p, now)
	end
	p.Updated = now
end

function Rewards.claim(p: Progress, now: number, kind: string, slot: number, day: number): number
	if day ~= Rewards.day(now) then
		return 0
	end
	Rewards.checkpoint(p, now, false)
	if kind == "Daily" and p.LastDay < day and slot == p.NextDay then
		p.LastDay = day
		p.NextDay = slot % #Rewards.Daily + 1
		return Rewards.Daily[slot]
	elseif
		kind == "Online"
		and slot == p.OnlineCount + 1
		and Rewards.Minutes[slot]
		and p.Seconds >= Rewards.Minutes[slot] * 60
	then
		p.OnlineCount = slot
		return Rewards.Online[slot]
	end
	return 0
end
return Rewards
