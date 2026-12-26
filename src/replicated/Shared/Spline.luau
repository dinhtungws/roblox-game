--!strict

-- Spline & Bezier math utilities for Phase 4 Hunting Zone Cutscene:
--   - Catmull-Rom smooth biome flyover spline with tangent & curvature banking
--   - Quadratic & Cubic Bezier curves for parabolic JumpDown arc

local Spline = {}

-- Evaluates a single uniform Catmull-Rom segment between p1 and p2 for t in [0, 1].
function Spline.CatmullRom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2 = t * t
	local t3 = t2 * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

-- Derivative (tangent velocity vector) of Catmull-Rom at t in [0, 1].
function Spline.CatmullRomTangent(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2 = t * t
	return 0.5 * ((-p0 + p2) + 2 * (2 * p0 - 5 * p1 + 4 * p2 - p3) * t + 3 * (-p0 + 3 * p1 - 3 * p2 + p3) * t2)
end

export type WaypointPath = {
	Points: { Vector3 },
	SegmentLengths: { number },
	TotalLength: number,
	SampleAtDistance: (self: WaypointPath, dist: number) -> (Vector3, Vector3, number),
	GetWaypointDistance: (self: WaypointPath, index: number) -> number,
}

local function clampIndex(points: { Vector3 }, i: number): Vector3
	return points[math.clamp(i, 1, #points)]
end

-- Builds a piecewise Catmull-Rom path through waypoints with approximate arc-length lookup.
function Spline.BuildPath(points: { Vector3 }): WaypointPath
	assert(#points >= 2, "Spline.BuildPath requires at least 2 points")

	local segmentCount = #points - 1
	local segmentLengths: { number } = {}
	local cumulative: { number } = { 0 }
	local totalLen = 0
	local SUBSTEPS = 16

	for seg = 1, segmentCount do
		local p0 = clampIndex(points, seg - 1)
		local p1 = clampIndex(points, seg)
		local p2 = clampIndex(points, seg + 1)
		local p3 = clampIndex(points, seg + 2)
		local segLen = 0
		local prev = p1
		for step = 1, SUBSTEPS do
			local u = step / SUBSTEPS
			local cur = Spline.CatmullRom(p0, p1, p2, p3, u)
			segLen += (cur - prev).Magnitude
			prev = cur
		end
		segmentLengths[seg] = math.max(segLen, 0.001)
		totalLen += segmentLengths[seg]
		cumulative[seg + 1] = totalLen
	end

	local path: WaypointPath
	path = {
		Points = points,
		SegmentLengths = segmentLengths,
		TotalLength = math.max(totalLen, 0.001),
		GetWaypointDistance = function(_self: WaypointPath, index: number): number
			local clamped = math.clamp(index, 1, #points)
			return cumulative[clamped] or 0
		end,
		SampleAtDistance = function(_self: WaypointPath, dist: number): (Vector3, Vector3, number)
			local d = math.clamp(dist, 0, totalLen)
			local seg = segmentCount
			for i = 1, segmentCount do
				if d <= cumulative[i + 1] then
					seg = i
					break
				end
			end
			local segStart = cumulative[seg]
			local localT = math.clamp((d - segStart) / segmentLengths[seg], 0, 1)
			local p0 = clampIndex(points, seg - 1)
			local p1 = clampIndex(points, seg)
			local p2 = clampIndex(points, seg + 1)
			local p3 = clampIndex(points, seg + 2)

			local pos = Spline.CatmullRom(p0, p1, p2, p3, localT)
			local rawTan = Spline.CatmullRomTangent(p0, p1, p2, p3, localT)
			local forward = if rawTan.Magnitude > 0.001 then rawTan.Unit else Vector3.new(0, 0, -1)

			-- Estimate lateral curvature for subtle platform banking on turns
			local nextTan = Spline.CatmullRomTangent(p0, p1, p2, p3, math.min(1, localT + 0.05))
			local nextFwd = if nextTan.Magnitude > 0.001 then nextTan.Unit else forward
			local crossY = forward:Cross(nextFwd).Y
			local bankRad = math.clamp(crossY * 6.5, -math.rad(16), math.rad(16))

			return pos, forward, bankRad
		end,
	}

	return path
end

-- Quadratic Bezier evaluation for parabolic JumpDown trajectory.
function Spline.QuadBezier(p0: Vector3, p1: Vector3, p2: Vector3, t: number): Vector3
	local u = 1 - t
	return (u * u) * p0 + (2 * u * t) * p1 + (t * t) * p2
end

function Spline.QuadBezierTangent(p0: Vector3, p1: Vector3, p2: Vector3, t: number): Vector3
	return 2 * (1 - t) * (p1 - p0) + 2 * t * (p2 - p1)
end

-- Builds a heroic parabolic JumpDown control point between launch and landing positions.
function Spline.BuildJumpApex(startPos: Vector3, landPos: Vector3, extraArcHeight: number?): Vector3
	local mid = startPos:Lerp(landPos, 0.42)
	local peakY = math.max(startPos.Y, landPos.Y) + (extraArcHeight or 14)
	return Vector3.new(mid.X, peakY, mid.Z)
end

return Spline
