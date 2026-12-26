--!strict

-- MysteryVFX (Role 06 — Cosmic Rift, Prism Cocoon, Dimensional Shatter & Showcase Halo):
-- Client-only VFX stage for the dedicated 10-second Mystery Monster cutscene (#71 ANTI-1222-MYS).
-- Enforces strict mobile/PC live particle budgets (<= 300 mobile, <= 1,000 PC) and guaranteed Maid cleanup.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ConfigFolder = ReplicatedStorage:WaitForChild("Config")
local SharedFolder = ReplicatedStorage:WaitForChild("Shared")
local AssetsConfig = require(ConfigFolder:WaitForChild("Assets"))
local Maid = require(SharedFolder:WaitForChild("Maid"))

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local RATE_MULT = if IS_MOBILE then 0.5 else 1.0

local COSMIC_VOID = Color3.fromRGB(16, 10, 34)
local COSMIC_VIOLET = Color3.fromRGB(162, 84, 255)
local COSMIC_CYAN = Color3.fromRGB(92, 242, 255)
local COSMIC_GOLD = Color3.fromRGB(255, 214, 92)

type ShardRecord = {
	Part: Part,
	Pos: Vector3,
	Vel: Vector3,
	RotVel: Vector3,
	Rot: Vector3,
	Age: number,
	Life: number,
}

export type MysteryStageHandle = {
	Folder: Folder,
	UpdateRift: (self: MysteryStageHandle, t: number, intensity: number) -> (),
	UpdateDescent: (
		self: MysteryStageHandle,
		monsterPos: Vector3,
		cocoonAlpha: number,
		coilFactor: number,
		t: number
	) -> (),
	TriggerShatter: (self: MysteryStageHandle, burstCenter: Vector3) -> (),
	UpdateShowcase: (self: MysteryStageHandle, centerPos: Vector3, t: number, dt: number) -> (),
	GetEstimatedPeakParticles: (self: MysteryStageHandle) -> number,
	Cleanup: (self: MysteryStageHandle) -> (),
}

local MysteryVFX = {}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local portal = require(script.Parent.MysteryPortal)
local positionRing = portal.pose
function MysteryVFX.CreateStage(
	centerPos: Vector3,
	groundY: number,
	rarityColor: Color3,
	accentColor: Color3,
	maid: Maid.Maid
): MysteryStageHandle
	local rng = Random.new()
	local cleaned = false

	local folder = Instance.new("Folder")
	folder.Name = "MysteryVFXStage"
	folder.Parent = Workspace

	local emitters: { ParticleEmitter } = {}
	local function trackEmitter(e: ParticleEmitter): ParticleEmitter
		table.insert(emitters, e)
		return e
	end

	-- 1. OVERHEAD COSMIC RIFT PORTAL (+19 studs above ground)
	local riftCenter = Vector3.new(centerPos.X, groundY + 19.5, centerPos.Z)
	local riftCore =
		makePart(folder, "RiftCore", Vector3.new(12, 0.5, 12), COSMIC_VOID, Enum.Material.SmoothPlastic, 0.15)
	riftCore.Shape = Enum.PartType.Cylinder
	riftCore.CFrame = CFrame.new(riftCenter) * CFrame.Angles(0, 0, math.pi * 0.5)

	local riftInnerGlow =
		makePart(folder, "RiftGlow", Vector3.new(8.5, 0.35, 8.5), COSMIC_VIOLET, Enum.Material.Neon, 0.25)
	riftInnerGlow.Shape = Enum.PartType.Cylinder
	riftInnerGlow.CFrame = CFrame.new(riftCenter - Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)

	local riftLight = Instance.new("PointLight")
	riftLight.Color = COSMIC_VIOLET
	riftLight.Brightness = 3.2
	riftLight.Range = 36
	riftLight.Parent = riftInnerGlow

	-- Rift swirl & cascade particles (budgeted)
	local riftSwirl = trackEmitter(Instance.new("ParticleEmitter"))
	riftSwirl.Name = "RiftSwirlEmitter"
	riftSwirl.Texture = AssetsConfig.VFX.SoftGlow
	riftSwirl.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COSMIC_CYAN),
		ColorSequenceKeypoint.new(0.5, COSMIC_VIOLET),
		ColorSequenceKeypoint.new(1, COSMIC_GOLD),
	})
	riftSwirl.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.4, 2.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	riftSwirl.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.35, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	riftSwirl.Lifetime = NumberRange.new(0.8, 1.3)
	riftSwirl.Rate = math.floor(26 * RATE_MULT + 0.5)
	riftSwirl.Speed = NumberRange.new(3, 8)
	riftSwirl.SpreadAngle = Vector2.new(180, 35)
	riftSwirl.LightEmission = 1
	riftSwirl.Parent = riftInnerGlow

	local cascadeMotes = trackEmitter(Instance.new("ParticleEmitter"))
	cascadeMotes.Name = "CascadeMotesEmitter"
	cascadeMotes.Texture = AssetsConfig.VFX.Sparkle
	cascadeMotes.Color = ColorSequence.new(COSMIC_GOLD, COSMIC_CYAN)
	cascadeMotes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.7, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	cascadeMotes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.8, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	cascadeMotes.Lifetime = NumberRange.new(1.0, 1.5)
	cascadeMotes.Rate = math.floor(24 * RATE_MULT + 0.5)
	cascadeMotes.Speed = NumberRange.new(9, 14)
	cascadeMotes.EmissionDirection = Enum.NormalId.Bottom
	cascadeMotes.SpreadAngle = Vector2.new(26, 26)
	cascadeMotes.LightEmission = 1
	cascadeMotes.Parent = riftCore

	local groundCenter = Vector3.new(centerPos.X, groundY + 0.18, centerPos.Z)
	local groundAnchor =
		makePart(folder, "GroundRuneAnchor", Vector3.new(1, 0.2, 1), COSMIC_VIOLET, Enum.Material.Neon, 1)
	groundAnchor.CFrame = CFrame.new(groundCenter)
	local updatePortal, releasePortal = portal.new(folder, riftCenter, groundCenter)
	local groundMotes = trackEmitter(Instance.new("ParticleEmitter"))
	groundMotes.Name = "GroundRuneMotes"
	groundMotes.Texture = AssetsConfig.VFX.Sparkle
	groundMotes.Color = ColorSequence.new(COSMIC_VIOLET, rarityColor)
	groundMotes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.5, 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	groundMotes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	groundMotes.Lifetime = NumberRange.new(0.8, 1.3)
	groundMotes.Rate = math.floor(18 * RATE_MULT + 0.5)
	groundMotes.Speed = NumberRange.new(3.5, 7.5)
	groundMotes.EmissionDirection = Enum.NormalId.Top
	groundMotes.SpreadAngle = Vector2.new(45, 45)
	groundMotes.LightEmission = 1
	groundMotes.Parent = groundAnchor

	-- 3. PRISM COCOON + ORBITING RUNE RINGS (tracks descending Mystery silhouette)
	local cocoonCore =
		makePart(folder, "PrismCocoon", Vector3.new(5.6, 7.2, 5.6), COSMIC_VIOLET, Enum.Material.ForceField, 1)
	cocoonCore.Shape = Enum.PartType.Ball
	local cocoonShell = makePart(folder, "PrismCrystal", Vector3.new(4.4, 6.2, 4.4), COSMIC_CYAN, Enum.Material.Neon, 1)
	local cocoonRingA = portal.ring(folder, "CocoonRingA", 0.24, COSMIC_GOLD)
	local cocoonRingB = portal.ring(folder, "CocoonRingB", 0.20, COSMIC_CYAN)

	-- 4. SHATTER DOME, SHOCKWAVE RING, BURST SPARKS & FLYING PRISM SHARDS
	local burstAnchor = makePart(folder, "BurstAnchor", Vector3.new(0.5, 0.5, 0.5), COSMIC_GOLD, Enum.Material.Neon, 1)
	burstAnchor.CFrame = CFrame.new(centerPos + Vector3.new(0, 3, 0))

	local burstLight = Instance.new("PointLight")
	burstLight.Color = COSMIC_GOLD
	burstLight.Brightness = 0
	burstLight.Range = 46
	burstLight.Parent = burstAnchor

	local shatterDome = makePart(folder, "ShatterDome", Vector3.new(1, 1, 1), rarityColor, Enum.Material.ForceField, 1)
	shatterDome.Shape = Enum.PartType.Ball

	local shatterRing = portal.ring(folder, "ShatterRing", 0.55, COSMIC_GOLD)

	local awakenSparks = trackEmitter(Instance.new("ParticleEmitter"))
	awakenSparks.Name = "AwakenSparks"
	awakenSparks.Texture = AssetsConfig.VFX.SparkStreak
	awakenSparks.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.35, COSMIC_GOLD),
		ColorSequenceKeypoint.new(0.7, rarityColor),
		ColorSequenceKeypoint.new(1, COSMIC_VIOLET),
	})
	awakenSparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.35),
		NumberSequenceKeypoint.new(0.5, 0.75),
		NumberSequenceKeypoint.new(1, 0),
	})
	awakenSparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	awakenSparks.Lifetime = NumberRange.new(0.55, 1.05)
	awakenSparks.Rate = 0
	awakenSparks.Speed = NumberRange.new(18, 36)
	awakenSparks.Drag = 3.2
	awakenSparks.SpreadAngle = Vector2.new(180, 180)
	awakenSparks.LightEmission = 1
	awakenSparks.Parent = burstAnchor

	-- 5. SHOWCASE HALO RINGS + STARLIGHT MOTES (Act 5)
	local haloRingOuter = portal.ring(folder, "ShowcaseHaloA", 0.24, COSMIC_GOLD)
	local haloRingInner = portal.ring(folder, "ShowcaseHaloB", 0.20, accentColor)

	local showcaseStars = trackEmitter(Instance.new("ParticleEmitter"))
	showcaseStars.Name = "ShowcaseStars"
	showcaseStars.Texture = AssetsConfig.VFX.Sparkle
	showcaseStars.Color = ColorSequence.new(COSMIC_GOLD, rarityColor)
	showcaseStars.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.5, 0.65),
		NumberSequenceKeypoint.new(1, 0),
	})
	showcaseStars.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.8, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	showcaseStars.Lifetime = NumberRange.new(1.0, 1.6)
	showcaseStars.Rate = math.floor(20 * RATE_MULT + 0.5)
	showcaseStars.Speed = NumberRange.new(2.5, 5.5)
	showcaseStars.EmissionDirection = Enum.NormalId.Top
	showcaseStars.SpreadAngle = Vector2.new(55, 55)
	showcaseStars.LightEmission = 1
	showcaseStars.Enabled = false
	showcaseStars.Parent = groundAnchor

	local shards: { ShardRecord } = {}
	local shatteredAt: number? = nil
	local shatterCenter = centerPos + Vector3.new(0, 3.2, 0)

	local handle: MysteryStageHandle = {} :: any
	handle.Folder = folder

	function handle:UpdateRift(t: number, intensity: number)
		if cleaned then
			return
		end
		local scale = math.clamp(intensity, 0.05, 1.25)
		local pulse = 1 + math.sin(t * 7.5) * 0.08
		riftCore.Size = Vector3.new(0.5, 12.2 * scale * pulse, 12.2 * scale * pulse)
		riftCore.Transparency = math.clamp(1 - 0.88 * intensity, 0.08, 1)
		riftInnerGlow.Size = Vector3.new(0.35, 8.8 * scale * pulse, 8.8 * scale * pulse)
		riftInnerGlow.Transparency = math.clamp(1 - 0.78 * intensity, 0.18, 1)
		riftLight.Brightness = 3.6 * scale

		updatePortal(t, intensity)
		riftSwirl.Enabled = intensity > 0.15
		cascadeMotes.Enabled = t >= 2.6 and t < 5.85
		groundMotes.Enabled = t >= 2.6
	end

	function handle:UpdateDescent(monsterPos: Vector3, cocoonAlpha: number, coilFactor: number, t: number)
		if cleaned then
			return
		end
		local visible = cocoonAlpha > 0.02
		local squeeze = 1 - coilFactor * 0.34
		local jitter = if coilFactor > 0.05
			then Vector3.new(
				math.sin(t * 58) * 0.14 * coilFactor,
				math.cos(t * 64) * 0.10 * coilFactor,
				math.sin(t * 51) * 0.14 * coilFactor
			)
			else Vector3.zero
		local pos = monsterPos + jitter
		local cCF = CFrame.new(pos)

		cocoonCore.CFrame = cCF * CFrame.Angles(0, t * 2.2, 0)
		cocoonCore.Size = Vector3.new(6.0, 7.6, 6.0) * squeeze
		cocoonCore.Color = COSMIC_VIOLET:Lerp(COSMIC_GOLD, coilFactor * 0.65)
		cocoonCore.Transparency = if visible then math.clamp(1 - cocoonAlpha * 0.72, 0.18, 1) else 1

		cocoonShell.CFrame = cCF * CFrame.Angles(t * 1.8, t * 2.5, math.rad(45))
		cocoonShell.Size = Vector3.new(4.3, 5.8, 4.3) * squeeze
		cocoonShell.Color = COSMIC_CYAN:Lerp(Color3.new(1, 1, 1), coilFactor * 0.7)
		cocoonShell.Transparency = if visible then math.clamp(1 - cocoonAlpha * 0.42, 0.45, 1) else 1

		local ringTrans = if visible then math.clamp(1 - cocoonAlpha * 0.9, 0.08, 1) else 1
		local spinBoost = 1 + coilFactor * 3.4
		positionRing(
			cocoonRingA,
			cCF * CFrame.Angles(math.rad(28), t * 2.4 * spinBoost, math.rad(18)),
			4.8,
			squeeze,
			ringTrans
		)
		positionRing(
			cocoonRingB,
			cCF * CFrame.Angles(math.rad(-32), -t * 3.1 * spinBoost, math.rad(-22)),
			3.9,
			squeeze,
			ringTrans
		)
	end

	function handle:TriggerShatter(burstCenter: Vector3)
		if cleaned then
			return
		end
		shatteredAt = os.clock()
		shatterCenter = burstCenter

		-- Hide prism cocoon immediately
		cocoonCore.Transparency = 1
		cocoonShell.Transparency = 1
		positionRing(cocoonRingA, CFrame.new(burstCenter), 4.8, 1, 1)
		positionRing(cocoonRingB, CFrame.new(burstCenter), 3.9, 1, 1)

		-- Stop lightning & cascade, turn on showcase starlight
		cascadeMotes.Enabled = false
		showcaseStars.Enabled = true

		-- Flash light & burst sparks
		burstAnchor.CFrame = CFrame.new(burstCenter)
		burstLight.Color = rarityColor:Lerp(COSMIC_GOLD, 0.5)
		burstLight.Brightness = 8.5
		awakenSparks:Emit(if IS_MOBILE then 30 else 60)

		-- Spawn 18 flying neon prism shards
		local shardCount = if IS_MOBILE then 10 else 18
		for i = 1, shardCount do
			local theta = ((i - 1) / shardCount) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			local elev = rng:NextNumber(0.15, 0.72)
			local dir = Vector3.new(math.cos(theta), elev, math.sin(theta)).Unit
			local speed = rng:NextNumber(16, 30)
			local col = if i % 3 == 0 then COSMIC_GOLD elseif i % 3 == 1 then COSMIC_CYAN else rarityColor
			local shard = makePart(
				folder,
				`PrismShard_{i}`,
				Vector3.new(rng:NextNumber(0.45, 0.95), rng:NextNumber(0.9, 1.8), rng:NextNumber(0.22, 0.45)),
				col,
				Enum.Material.Neon,
				0.05
			)
			shard.CFrame = CFrame.new(burstCenter)
			table.insert(shards, {
				Part = shard,
				Pos = burstCenter,
				Vel = dir * speed,
				RotVel = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
				Rot = Vector3.zero,
				Age = 0,
				Life = rng:NextNumber(0.85, 1.35),
			})
		end
	end

	function handle:UpdateShowcase(center: Vector3, t: number, dt: number)
		if cleaned then
			return
		end
		-- Animate shatter dome, ground shockwave ring, burst light decay & flying shards
		if shatteredAt then
			local age = os.clock() - shatteredAt
			local domeAlpha = math.clamp(age / 0.72, 0, 1)
			local domeEase = 1 - (1 - domeAlpha) ^ 3
			local domeDiam = 3 + domeEase * 32
			shatterDome.CFrame = CFrame.new(shatterCenter)
			shatterDome.Size = Vector3.new(domeDiam, domeDiam, domeDiam)
			shatterDome.Transparency = math.clamp(0.15 + domeAlpha * 0.85, 0.15, 1)

			local ringAlpha = math.clamp(age / 0.85, 0, 1)
			local ringEase = 1 - (1 - ringAlpha) ^ 2
			positionRing(
				shatterRing,
				CFrame.new(groundCenter + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, t * 2.2, 0),
				2.5 + ringEase * 19,
				1,
				math.clamp(0.05 + ringAlpha * 0.95, 0.05, 1)
			)

			burstLight.Brightness = math.max(0, 8.5 * (1 - math.clamp(age / 0.9, 0, 1)))
		end

		for i = #shards, 1, -1 do
			local s = shards[i]
			s.Age += dt
			if s.Age >= s.Life then
				s.Part:Destroy()
				table.remove(shards, i)
			else
				s.Vel += Vector3.new(0, -18 * dt, 0)
				s.Vel *= math.exp(-dt * 1.4)
				s.Pos += s.Vel * dt
				s.Rot += s.RotVel * dt
				local u = s.Age / s.Life
				s.Part.CFrame = CFrame.new(s.Pos) * CFrame.Angles(s.Rot.X, s.Rot.Y, s.Rot.Z)
				s.Part.Transparency = math.clamp(u * u, 0.05, 1)
			end
		end

		-- Majestic orbiting cosmic halo rings behind/around awakened Mystery monster
		local hCF = CFrame.new(center)
		positionRing(haloRingOuter, hCF * CFrame.Angles(math.rad(16), t * 0.95, math.rad(8)), 6.4, 1.0, 0.22)
		positionRing(haloRingInner, hCF * CFrame.Angles(math.rad(-20), -t * 1.35, math.rad(-10)), 4.8, 1.0, 0.28)
	end

	function handle:GetEstimatedPeakParticles(): number
		local live = 0
		for _, e in emitters do
			live += math.ceil(e.Rate * e.Lifetime.Max)
		end
		live += if IS_MOBILE then 30 else 60 -- AwakenSparks burst
		return live
	end

	function handle:Cleanup()
		if cleaned then
			return
		end
		cleaned = true
		for _, e in emitters do
			if e.Parent then
				e.Enabled = false
				e:Clear()
			end
		end
		table.clear(emitters)
		for _, s in shards do
			if s.Part.Parent then
				s.Part:Destroy()
			end
		end
		table.clear(shards)
		releasePortal()
		if folder.Parent then
			folder:Destroy()
		end
	end

	maid:GiveTask(function()
		handle:Cleanup()
	end)

	return handle
end

return MysteryVFX
