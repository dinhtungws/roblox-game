--!strict

-- CutsceneTimings: Shared slow-motion timings for the Hunt Slash hit frame.
-- Egg hatch cutscene timings live in client/Modules/EggHatchCutscene.luau (CONFIG table at top).

local CutsceneTimings = {}

CutsceneTimings.DIVE = {
	Duration = 0.94,
	RollCue = 0.56,
	RollStart = 0.52,
	RollEnd = 0.80,
	Orbit = 4.6,
	Ramp = 0.19,
}

-- Integrate the two speed ramps so crossing several cues in one frame
-- still lands at exactly the same time for every dice count.
function CutsceneTimings.DiveTrack(scale: number, rollSeconds: number)
	local cfg = CutsceneTimings.DIVE
	local duration = cfg.Duration * scale
	local ramp = cfg.Ramp * scale
	local cue = duration * cfg.RollCue
	local brake = cue - ramp / 2
	local roll = brake + ramp
	local resume = roll + rollSeconds
	local finish = duration + ramp + rollSeconds
	local slow = (cfg.RollEnd - cfg.RollStart) / rollSeconds
	local entry = (cfg.RollStart - slow * ramp / 2) / cue
	local exit = (1 - cfg.RollEnd - slow * ramp / 2) / (duration - cue)
	local function sample(seconds: number): number
		if seconds <= brake then
			return math.max(0, seconds) * entry
		elseif seconds < roll then
			local dt = seconds - brake
			return entry * seconds + (slow - entry) * dt * dt / (2 * ramp)
		elseif seconds < resume then
			return cfg.RollStart + slow * (seconds - roll)
		elseif seconds < resume + ramp then
			local dt = seconds - resume
			return cfg.RollEnd + slow * dt + (exit - slow) * dt * dt / (2 * ramp)
		end
		return 1 - exit * math.max(0, finish - seconds)
	end
	return { brake = brake, roll = roll, resume = resume, finish = finish, sample = sample }
end

CutsceneTimings.SLASH_SLOW = {
	HitTimeScale = 0.10,
	SlowInDuration = 0.055,
	SlowHoldDuration = 0.36,
	SlowOutDuration = 0.26,
	PushInDistance = 3.6,
	BaseFOV = 62,
	PushInFOV = 48,
}

return CutsceneTimings
