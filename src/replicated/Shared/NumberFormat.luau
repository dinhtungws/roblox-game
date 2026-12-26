--!strict

-- Abbreviated number formatter (K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc),
-- comma-separated odds ("[1 in 2,880]"), and countdown clock formatters.

local SUFFIXES = {
	"",
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"Dc",
}

local NumberFormat = {}

function NumberFormat.Abbreviate(n: number): string
	if n ~= n or math.abs(n) == math.huge then
		return "0"
	end
	local neg = n < 0
	local v = math.abs(n)
	if v < 1000 then
		local text = if v == math.floor(v) then tostring(math.floor(v)) else string.format("%.1f", v)
		return if neg then "-" .. text else text
	end

	local tier = math.floor(math.log10(v) / 3)
	tier = math.clamp(tier, 1, #SUFFIXES - 1)
	local scaled = v / (10 ^ (tier * 3))
	local text: string
	if scaled >= 100 then
		text = string.format("%.0f%s", scaled, SUFFIXES[tier + 1])
	elseif scaled >= 10 then
		text = string.format("%.1f%s", scaled, SUFFIXES[tier + 1])
	else
		text = string.format("%.2f%s", scaled, SUFFIXES[tier + 1])
	end
	text = string.gsub(text, "%.0+([A-Za-z]+)$", "%1")
	text = string.gsub(text, "(%.%d-)0+([A-Za-z]+)$", "%1%2")
	return if neg then "-" .. text else text
end

function NumberFormat.Cash(n: number): string
	return "$" .. NumberFormat.Abbreviate(n)
end

function NumberFormat.CashPerSec(n: number): string
	return "$" .. NumberFormat.Abbreviate(n) .. "/s"
end

function NumberFormat.Range(n: number): string
	return NumberFormat.Abbreviate(n) .. "m"
end

function NumberFormat.Commas(n: number): string
	local rounded = math.floor(n + 0.5)
	local s = tostring(math.abs(rounded))
	local rev = string.reverse(s)
	local grouped = string.gsub(rev, "(%d%d%d)", "%1,")
	local formatted = string.gsub(string.reverse(grouped), "^,", "")
	return if rounded < 0 then "-" .. formatted else formatted
end

function NumberFormat.Odds(denom: number): string
	if denom <= 0 then
		return "[0%]"
	elseif denom ~= math.floor(denom) then
		return string.format("[%.0f%%]", 100 / denom)
	elseif denom <= 1 then
		return "[1 in 1]"
	end
	return `[1 in {NumberFormat.Commas(denom)}]`
end

function NumberFormat.TimerMMSS(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local mins = math.floor(s / 60)
	local rem = s % 60
	return string.format("%02d:%02d", mins, rem)
end

function NumberFormat.TimerHHMMSS(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local hrs = math.floor(s / 3600)
	local mins = math.floor((s % 3600) / 60)
	local rem = s % 60
	if hrs > 0 then
		return string.format("%02d:%02d:%02d", hrs, mins, rem)
	end
	return string.format("%02d:%02d", mins, rem)
end

return NumberFormat
