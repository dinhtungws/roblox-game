--!strict

-- Local strike, impact and preview effects. Reuse pooled geometry in the world.
-- Each shop WorldModel owns its preview geometry for the duration of the effect.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemotesRegistry = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Registry"))
local AssetsConfig = require(Config:WaitForChild("Assets"))
local WeaponMotion = require(Config:WaitForChild("WeaponMotion"))
local WeaponsConfig = require(Config:WaitForChild("Weapons"))
local Types = require(Shared:WaitForChild("Types"))
local Maid = require(Shared:WaitForChild("Maid"))

local WeaponAuraController = require(script.Parent:WaitForChild("WeaponAuraController"))

local VFXController = {
	Name = "VFXController",
}

local localPlayer = Players.LocalPlayer
local maid = Maid.new()
local rng = Random.new()

-- Camera shake state
local touchBudget = game:GetService("UserInputService").TouchEnabled
local shakeAmp = 0
local shakeDuration = 0
local shakeElapsed = 0

-- Ambient snow emitter following camera during Winter/Blizzard
local snowAnchor: Part? = nil

-- Screen-edge overlays (Void Reaper vignette pulse & Voltage Edge impact flash)
local vignetteEdges: { Frame } = {}
local screenFlashFrame: Frame? = nil

-- =============================================================================
-- VFX OBJECT POOLS (Slash Plates, Spark Anchors, Shockwaves, Segment/Debris Parts, Highlights)
-- =============================================================================
local poolCacheFolder: Folder? = nil
local activeVfxFolder: Folder? = nil

local function getPoolCache(): Folder
	if poolCacheFolder and poolCacheFolder.Parent then
		return poolCacheFolder
	end
	local existing = ReplicatedStorage:FindFirstChild("_VfxPoolCache")
	if existing and existing:IsA("Folder") then
		poolCacheFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "_VfxPoolCache"
	f.Parent = ReplicatedStorage
	poolCacheFolder = f
	return f
end

local function getActiveVfxFolder(): Folder
	if activeVfxFolder and activeVfxFolder.Parent then
		return activeVfxFolder
	end
	local existing = Workspace:FindFirstChild("ClientVFX")
	if existing and existing:IsA("Folder") then
		activeVfxFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "ClientVFX"
	f.Parent = Workspace
	activeVfxFolder = f
	return f
end

type PooledSlashPlate = {
	Part: Part,
	DecalTop: Decal,
	DecalBot: Decal,
	Light: PointLight,
}
local slashPlatePool: { PooledSlashPlate } = {}

type PooledSparkAnchor = {
	Part: Part,
	Emitter: ParticleEmitter,
	Light: PointLight,
}
local sparkAnchorPool: { PooledSparkAnchor } = {}

type PooledShockwave = {
	Part: Part,
	Mesh: CylinderMesh,
	DecalTop: Decal,
	DecalBot: Decal,
}
local shockwavePool: { PooledShockwave } = {}

local cubePartPool: { Part } = {}
local highlightPool: { Highlight } = {}

local MAX_POOL_SIZE = 36
local MAX_CUBE_POOL = 128

local function createPooledSlashPlate(): PooledSlashPlate
	local p = Instance.new("Part")
	p.Name = "WeaponSlashArcPlate"
	p.Size = Vector3.new(6.4, 0.05, 6.4)
	p.Material = Enum.Material.Neon
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false

	local decalTop = Instance.new("Decal")
	decalTop.Texture = AssetsConfig.VFX.SlashArc
	decalTop.Face = Enum.NormalId.Top
	decalTop.Transparency = 0.05
	decalTop.Parent = p

	local decalBot = Instance.new("Decal")
	decalBot.Texture = AssetsConfig.VFX.SlashArc
	decalBot.Face = Enum.NormalId.Bottom
	decalBot.Transparency = 0.05
	decalBot.Parent = p

	local light = Instance.new("PointLight")
	light.Shadows = false
	light.Parent = p

	return {
		Part = p,
		DecalTop = decalTop,
		DecalBot = decalBot,
		Light = light,
	}
end

local function acquireSlashPlate(): PooledSlashPlate
	local item = table.remove(slashPlatePool)
	if item then
		return item
	end
	return createPooledSlashPlate()
end

local function releaseSlashPlate(item: PooledSlashPlate)
	item.Part.Parent = getPoolCache()
	item.Light.Enabled = false
	if #slashPlatePool < MAX_POOL_SIZE then
		table.insert(slashPlatePool, item)
	else
		item.Part:Destroy()
	end
end

local function createPooledSparkAnchor(): PooledSparkAnchor
	local p = Instance.new("Part")
	p.Name = "WeaponSparkAnchor"
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false

	local em = Instance.new("ParticleEmitter")
	em.Texture = AssetsConfig.VFX.SparkStreak
	em.LightEmission = 1
	em.LightInfluence = 0
	em.Transparency = NumberSequence.new(0, 1)
	em.RotSpeed = NumberRange.new(-90, 90)
	em.Drag = 3.2
	em.SpreadAngle = Vector2.new(180, 180)
	em.Acceleration = Vector3.zero
	em.Enabled = false
	em.Rate = 0
	em.Parent = p

	local light = Instance.new("PointLight")
	light.Shadows = false
	light.Enabled = false
	light.Parent = p

	return { Part = p, Emitter = em, Light = light }
end

local function acquireSparkAnchor(): PooledSparkAnchor
	local item = table.remove(sparkAnchorPool)
	if item then
		item.Emitter.Acceleration = Vector3.zero
		item.Emitter.Drag = 3.2
		item.Emitter.LightEmission = 1
		item.Emitter.SpreadAngle = Vector2.new(180, 180)
		item.Emitter.RotSpeed = NumberRange.new(-90, 90)
		item.Emitter.Transparency = NumberSequence.new(0, 1)
		item.Light.Enabled = false
		return item
	end
	return createPooledSparkAnchor()
end

local function releaseSparkAnchor(item: PooledSparkAnchor)
	item.Emitter:Clear()
	item.Light.Enabled = false
	item.Part.Parent = getPoolCache()
	if #sparkAnchorPool < MAX_POOL_SIZE then
		table.insert(sparkAnchorPool, item)
	else
		item.Part:Destroy()
	end
end

local function createPooledShockwave(): PooledShockwave
	local p = Instance.new("Part")
	p.Name = "ShockwaveRing"
	p.Size = Vector3.new(1.2, 0.18, 1.2)
	p.Material = Enum.Material.Neon
	p.Transparency = 0.25
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false

	local mesh = Instance.new("CylinderMesh")
	mesh.Parent = p

	local decalTop = Instance.new("Decal")
	decalTop.Texture = AssetsConfig.VFX.ShockwaveRing
	decalTop.Face = Enum.NormalId.Top
	decalTop.Transparency = 0.1
	decalTop.Parent = p

	local decalBot = Instance.new("Decal")
	decalBot.Texture = AssetsConfig.VFX.ShockwaveRing
	decalBot.Face = Enum.NormalId.Bottom
	decalBot.Transparency = 0.1
	decalBot.Parent = p

	return {
		Part = p,
		Mesh = mesh,
		DecalTop = decalTop,
		DecalBot = decalBot,
	}
end

local function acquireShockwave(): PooledShockwave
	local item = table.remove(shockwavePool)
	if item then
		return item
	end
	return createPooledShockwave()
end

local function releaseShockwave(item: PooledShockwave)
	item.Part.Parent = getPoolCache()
	if #shockwavePool < MAX_POOL_SIZE then
		table.insert(shockwavePool, item)
	else
		item.Part:Destroy()
	end
end

local function acquireCubePart(): Part
	local p = table.remove(cubePartPool)
	if p then
		p.Transparency = 0
		p.Shape = Enum.PartType.Block
		p.Material = Enum.Material.Neon
		return p
	end
	local fresh = Instance.new("Part")
	fresh.Name = "VfxSegPart"
	fresh.Material = Enum.Material.Neon
	fresh.Anchored = true
	fresh.CanCollide = false
	fresh.CanQuery = false
	fresh.CanTouch = false
	fresh.CastShadow = false
	return fresh
end

local function releaseCubePart(p: Part)
	p.Parent = getPoolCache()
	if #cubePartPool < MAX_CUBE_POOL then
		table.insert(cubePartPool, p)
	else
		p:Destroy()
	end
end

local function acquireHighlight(): Highlight
	local hl = table.remove(highlightPool)
	if hl then
		return hl
	end
	local fresh = Instance.new("Highlight")
	fresh.Name = "VfxFlashHighlight"
	fresh.DepthMode = Enum.HighlightDepthMode.Occluded
	return fresh
end

local function releaseHighlight(hl: Highlight)
	hl.Adornee = nil
	hl.Enabled = false
	hl.Parent = getPoolCache()
	if #highlightPool < MAX_POOL_SIZE then
		table.insert(highlightPool, hl)
	else
		hl:Destroy()
	end
end

function VFXController:GetPoolStats()
	return {
		SlashPlates = #slashPlatePool,
		SparkAnchors = #sparkAnchorPool,
		Shockwaves = #shockwavePool,
		CubeParts = #cubePartPool,
		Highlights = #highlightPool,
	}
end

-- =============================================================================
-- SCREEN-SPACE VIGNETTE PULSE (Void Reaper) & IMPACT FLASH (Voltage Edge)
-- =============================================================================
local function ensureScreenOverlays()
	if #vignetteEdges > 0 and vignetteEdges[1].Parent then
		return
	end
	local pg = localPlayer:FindFirstChild("PlayerGui")
	if not pg then
		return
	end
	local gui = pg:FindFirstChild("VfxScreenOverlayGui")
	if not (gui and gui:IsA("ScreenGui")) then
		local sg = Instance.new("ScreenGui")
		sg.Name = "VfxScreenOverlayGui"
		sg.IgnoreGuiInset = true
		sg.ResetOnSpawn = false
		sg.DisplayOrder = 85
		sg.Parent = pg
		gui = sg
	end

	table.clear(vignetteEdges)
	local edgeSpecs = {
		{ Name = "VigTop", Size = UDim2.fromScale(1, 0.24), Pos = UDim2.fromScale(0, 0), Rot = 90 },
		{ Name = "VigBot", Size = UDim2.fromScale(1, 0.24), Pos = UDim2.fromScale(0, 0.76), Rot = -90 },
		{ Name = "VigLeft", Size = UDim2.fromScale(0.18, 1), Pos = UDim2.fromScale(0, 0), Rot = 0 },
		{ Name = "VigRight", Size = UDim2.fromScale(0.18, 1), Pos = UDim2.fromScale(0.82, 0), Rot = 180 },
	}
	for _, spec in edgeSpecs do
		local f = gui:FindFirstChild(spec.Name)
		if not (f and f:IsA("Frame")) then
			local nf = Instance.new("Frame")
			nf.Name = spec.Name
			nf.Size = spec.Size
			nf.Position = spec.Pos
			nf.BackgroundColor3 = Color3.fromRGB(36, 8, 56)
			nf.BackgroundTransparency = 1
			nf.BorderSizePixel = 0
			nf.Active = false
			nf.Parent = gui

			local grad = Instance.new("UIGradient")
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, Color3.fromRGB(22, 4, 38)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(168, 28, 178)),
				ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 88, 224)),
			})
			grad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.12),
				NumberSequenceKeypoint.new(0.55, 0.68),
				NumberSequenceKeypoint.new(1, 1),
			})
			grad.Rotation = spec.Rot
			grad.Parent = nf
			f = nf
		end
		table.insert(vignetteEdges, f :: Frame)
	end

	local flash = gui:FindFirstChild("ImpactScreenFlash")
	if not (flash and flash:IsA("Frame")) then
		local fl = Instance.new("Frame")
		fl.Name = "ImpactScreenFlash"
		fl.Size = UDim2.fromScale(1, 1)
		fl.BackgroundColor3 = Color3.fromRGB(255, 250, 200)
		fl.BackgroundTransparency = 1
		fl.BorderSizePixel = 0
		fl.Active = false
		fl.Parent = gui
		flash = fl
	end
	screenFlashFrame = flash :: Frame
end

-- Brief dark-purple & pink edge vignette pulse (Void Reaper signature!)
function VFXController:PlayVoidVignettePulse(strength: number?)
	ensureScreenOverlays()
	local alpha = math.clamp(strength or 0.85, 0.25, 1)
	local peakTrans = 1 - alpha * 0.72
	for _, edge in vignetteEdges do
		if edge.Parent then
			edge.BackgroundTransparency = peakTrans
			TweenService:Create(edge, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()
		end
	end
end

-- Brief bright electric/prism impact flash (Voltage Edge signature!)
function VFXController:PlayImpactScreenFlash(color: Color3, peakAlpha: number?)
	ensureScreenOverlays()
	local fl = screenFlashFrame
	if not fl or not fl.Parent then
		return
	end
	fl.BackgroundColor3 = color
	fl.BackgroundTransparency = 1 - math.clamp(peakAlpha or 0.26, 0.08, 0.45)
	TweenService:Create(fl, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
end

local function makeVfxPart(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = Workspace
	return p
end

function VFXController:ShakeCamera(amplitude: number, duration: number)
	shakeAmp = math.max(shakeAmp, math.min(amplitude, if touchBudget then 0.22 else 0.48))
	shakeDuration = math.max(shakeDuration, math.min(duration, 0.26))
	shakeElapsed = 0
end

function VFXController:ClearCameraShake()
	shakeAmp = 0
	shakeDuration = 0
	shakeElapsed = 0
end

function VFXController:SetWeaponTrailEnabled(character: Model?, enabled: boolean)
	WeaponAuraController:SetSwinging(character, enabled)
end

-- =============================================================================
-- SHARED GENERIC HELPERS (Landing Dust, Floating Text, Power Aura, Voxel Shatter)
-- =============================================================================

function VFXController:SpawnSlashArc(
	originCF: CFrame,
	primaryColor: Color3,
	accentColor: Color3,
	scale: number?,
	isRainbow: boolean?
)
	local s = scale or 1.0
	local activeParent = getActiveVfxFolder()
	local segParts: { Part } = {}

	local segCount = 10
	local radius = 4.6 * s
	local startAng = math.rad(-75)
	local endAng = math.rad(75)

	for i = 1, segCount do
		local t = (i - 1) / (segCount - 1)
		local ang = startAng + (endAng - startAng) * t
		local thickness = math.sin(t * math.pi)
		local segLen = (radius * math.rad(150) / segCount) * 1.35
		local segWidth = (0.35 + thickness * 1.15) * s
		local col = if isRainbow
			then Color3.fromHSV(t * 0.85, 0.85, 1)
			else primaryColor:Lerp(accentColor, math.abs(t - 0.5) * 1.4)

		local localPos = Vector3.new(math.sin(ang) * radius, math.sin(ang * 0.5) * 0.4 * s, -math.cos(ang) * radius)
		local localCF = originCF * CFrame.new(localPos) * CFrame.Angles(0, -ang, math.rad(-14))

		local seg = acquireCubePart()
		seg.Name = `ArcSeg_{i}`
		seg.Size = Vector3.new(segLen, 0.16 * s, segWidth)
		seg.Color = col
		seg.Transparency = 0.08
		seg.CFrame = localCF
		seg.Parent = activeParent
		table.insert(segParts, seg)

		local expandCF = originCF * CFrame.new(localPos * 1.38) * CFrame.Angles(0, -ang, math.rad(-14))
		TweenService:Create(seg, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = expandCF,
			Size = Vector3.new(segLen * 1.2, 0.05, segWidth * 0.3),
			Transparency = 1,
		}):Play()
	end

	task.delay(0.30, function()
		for _, p in segParts do
			releaseCubePart(p)
		end
	end)
end

function VFXController:SpawnHitSparks(position: Vector3, color: Color3, count: number?)
	local anchor = acquireSparkAnchor()
	anchor.Part.CFrame = CFrame.new(position)
	anchor.Part.Parent = getActiveVfxFolder()

	local em = anchor.Emitter
	em.Texture = AssetsConfig.VFX.Sparkle
	em.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.16, 0.72),
		NumberSequenceKeypoint.new(0.52, 0.31),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.04),
		NumberSequenceKeypoint.new(0.50, 0.24),
		NumberSequenceKeypoint.new(1, 1),
	})
	em.Lifetime = NumberRange.new(0.20, 0.42)
	em.Speed = NumberRange.new(14, 28)
	em.Drag = 4
	em:Emit(math.clamp(count or 18, 0, if touchBudget then 18 else 32))

	local ring = acquireShockwave()
	ring.Part.Color = color
	ring.Part.Size = Vector3.new(1.2, 0.16, 1.2)
	ring.Part.CFrame = CFrame.new(position)
	ring.Part.Transparency = 0.25
	ring.DecalTop.Color3 = color
	ring.DecalTop.Transparency = 0.1
	ring.DecalBot.Color3 = color
	ring.DecalBot.Transparency = 0.1
	ring.Part.Parent = getActiveVfxFolder()
	TweenService:Create(ring.Part, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(8.5, 0.08, 8.5),
		Transparency = 1,
	}):Play()
	TweenService:Create(ring.DecalTop, TweenInfo.new(0.24), { Transparency = 1 }):Play()
	TweenService:Create(ring.DecalBot, TweenInfo.new(0.24), { Transparency = 1 }):Play()

	task.delay(0.30, function()
		releaseShockwave(ring)
	end)
	task.delay(0.50, function()
		releaseSparkAnchor(anchor)
	end)
end

function VFXController:SpawnDustRockBurst(position: Vector3, radiusScale: number?)
	local s = radiusScale or 1.0
	local anchor = acquireSparkAnchor()
	anchor.Part.CFrame = CFrame.new(position)
	anchor.Part.Parent = getActiveVfxFolder()

	local dust = anchor.Emitter
	dust.Texture = AssetsConfig.VFX.Smoke
	dust.LightEmission = 0.15
	dust.Color = ColorSequence.new(Color3.fromRGB(238, 226, 202), Color3.fromRGB(186, 168, 142))
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.8 * s),
		NumberSequenceKeypoint.new(0.6, 4.4 * s),
		NumberSequenceKeypoint.new(1, 5.5 * s),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(0.45, 0.9)
	dust.Speed = NumberRange.new(12 * s, 26 * s)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.Drag = 3.5
	dust:Emit(math.floor(24 * s))

	local chunkColors = {
		Color3.fromRGB(110, 214, 76),
		Color3.fromRGB(134, 88, 52),
		Color3.fromRGB(124, 132, 144),
	}
	local chunks: { Part } = {}
	for i = 1, 10 do
		local ang = (i / 10) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dist = rng:NextNumber(4, 10) * s
		local chunkSize = rng:NextNumber(0.8, 1.7) * s
		local startCF = CFrame.new(position + Vector3.new(math.cos(ang) * 2 * s, 0.6, math.sin(ang) * 2 * s))
		local chunk = acquireCubePart()
		chunk.Name = `RockChunk_{i}`
		chunk.Size = Vector3.new(chunkSize, chunkSize, chunkSize)
		chunk.CFrame = startCF
		chunk.Color = chunkColors[(i % #chunkColors) + 1]
		chunk.Material = Enum.Material.Plastic
		chunk.Parent = getActiveVfxFolder()
		table.insert(chunks, chunk)

		local peak = position + Vector3.new(math.cos(ang) * dist, rng:NextNumber(4, 9) * s, math.sin(ang) * dist)
		TweenService:Create(chunk, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(peak) * CFrame.Angles(rng:NextNumber(2, 6), rng:NextNumber(2, 6), 0),
			Transparency = 1,
		}):Play()
	end

	task.delay(0.62, function()
		for _, c in chunks do
			releaseCubePart(c)
		end
	end)
	task.delay(1.0, function()
		releaseSparkAnchor(anchor)
	end)
end

function VFXController:FlashModelWhite(model: Model?, duration: number?)
	if not model or not model.Parent then
		return
	end
	local hl = acquireHighlight()
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 0.05
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.Enabled = true
	hl.Adornee = model
	hl.Parent = model

	task.delay(duration or 0.09, function()
		releaseHighlight(hl)
	end)
end

function VFXController:ExplodeVoxelMonster(position: Vector3, primaryColor: Color3, accentColor: Color3, scale: number?)
	local s = scale or 1.2
	self:SpawnHitSparks(position, accentColor, 26)

	local colors = { primaryColor, accentColor, Color3.fromRGB(255, 255, 255) }
	local cubes: { Part } = {}
	for i = 1, 18 do
		local cSize = rng:NextNumber(0.45, 1.15) * s
		local offset = Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1, 2), rng:NextNumber(-1.5, 1.5)) * s
		local cube = acquireCubePart()
		cube.Name = `VoxelBurst_{i}`
		cube.Size = Vector3.new(cSize, cSize, cSize)
		cube.CFrame = CFrame.new(position + offset)
		cube.Color = colors[(i % #colors) + 1]
		cube.Material = if i % 3 == 0 then Enum.Material.Neon else Enum.Material.Plastic
		cube.Parent = getActiveVfxFolder()
		table.insert(cubes, cube)

		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.3, 1.4), rng:NextNumber(-1, 1)).Unit
		local dest = position + dir * rng:NextNumber(6, 16) * s
		TweenService
			:Create(cube, TweenInfo.new(0.62, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(dest)
					* CFrame.Angles(rng:NextNumber(2, 8), rng:NextNumber(2, 8), rng:NextNumber(2, 8)),
				Size = Vector3.new(0.05, 0.05, 0.05),
				Transparency = 1,
			})
			:Play()
	end
	task.delay(0.68, function()
		for _, c in cubes do
			releaseCubePart(c)
		end
	end)
end

function VFXController:SpawnFloatingText(position: Vector3, text: string, color: Color3, sizeStuds: number?)
	local w = sizeStuds or 7.5
	local jitter = Vector3.new(rng:NextNumber(-1.4, 1.4), rng:NextNumber(0.2, 1.0), rng:NextNumber(-1.4, 1.4))
	local anchor = makeVfxPart("FloatTextAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + jitter), color)
	anchor.Transparency = 1

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(w, w * 0.34)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Parent = bb
	local pop = Instance.new("UIScale")
	pop.Scale = 0.52
	pop.Parent = lbl
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Rotation = rng:NextNumber(-7, 7)
	TweenService:Create(pop, TweenInfo.new(0.19, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(lbl, TweenInfo.new(0.24), { Rotation = 0 }):Play()

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(16, 20, 30)
	stroke.Thickness = 3.5
	stroke.Parent = lbl

	TweenService:Create(anchor, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(position + jitter + Vector3.new(0, 4.8, 0)),
	}):Play()
	task.delay(0.4, function()
		if lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		end
	end)
	task.delay(0.92, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

function VFXController:SpawnPowerAura(position: Vector3, color: Color3?)
	local col = color or Color3.fromRGB(186, 98, 255)
	local ring = acquireShockwave()
	ring.Part.Color = col
	ring.Part.Size = Vector3.new(4.2, 0.25, 4.2)
	ring.Part.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0))
	ring.Part.Transparency = 0.25
	ring.DecalTop.Color3 = col
	ring.DecalTop.Transparency = 0.1
	ring.DecalBot.Color3 = col
	ring.DecalBot.Transparency = 0.1
	ring.Part.Parent = getActiveVfxFolder()
	TweenService:Create(ring.Part, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(9.5, 0.1, 9.5),
		CFrame = CFrame.new(position + Vector3.new(0, 2.2, 0)),
		Transparency = 1,
	}):Play()
	TweenService:Create(ring.DecalTop, TweenInfo.new(0.48), { Transparency = 1 }):Play()
	TweenService:Create(ring.DecalBot, TweenInfo.new(0.48), { Transparency = 1 }):Play()
	task.delay(0.55, function()
		releaseShockwave(ring)
	end)
end

-- =============================================================================
-- 10 UNIQUE CONFIG-DRIVEN WEAPON VFX SIGNATURES
-- =============================================================================

local function getPowerTier(sw: WeaponsConfig.WeaponConfig): number
	return sw.VfxPowerTier or 1
end

local function getEffectId(sw: WeaponsConfig.WeaponConfig): Types.WeaponVfxEffectId
	if sw.Vfx then
		return sw.Vfx.EffectId
	end
	return "WoodenDust"
end

-- Spawns a jagged zigzag lightning bolt connecting pA -> pB using pooled cube parts
local function spawnLightningBolt(
	parent: Instance,
	pA: Vector3,
	pB: Vector3,
	segments: number,
	jitterAmp: number,
	thickness: number,
	color: Color3,
	dur: number,
	collectPool: { Part }?
)
	local prev = pA
	for k = 1, segments do
		local frac = k / segments
		local nextPt = pA:Lerp(pB, frac)
		if k < segments then
			nextPt += Vector3.new(
				rng:NextNumber(-jitterAmp, jitterAmp),
				rng:NextNumber(-jitterAmp, jitterAmp),
				rng:NextNumber(-jitterAmp, jitterAmp)
			)
		end
		local delta = nextPt - prev
		local len = math.max(0.05, delta.Magnitude)
		local seg = if collectPool then acquireCubePart() else Instance.new("Part")
		seg.Name = `LightningBolt_{k}`
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = color
		seg.Transparency = 0
		seg.Size = Vector3.new(thickness, thickness, len + thickness * 0.6)
		seg.CFrame = CFrame.lookAt(prev:Lerp(nextPt, 0.5), nextPt)
		seg.Parent = parent
		if collectPool then
			table.insert(collectPool, seg)
		end
		TweenService:Create(seg, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(thickness * 0.25, thickness * 0.25, len),
			Transparency = 1,
		}):Play()
		prev = nextPt
	end
end

-- Draw the same pattern in an attack plane or a shop WorldModel. Geometry works
-- in both renderers, including the preview where particles aren't rendered.
local function drawPattern(
	parent: Instance,
	pieces: { Part }?,
	effect: Types.WeaponVfxEffectId,
	frame: CFrame,
	scale: number,
	duration: number,
	c1: Color3,
	c2: Color3,
	c3: Color3
)
	local function stroke(from: CFrame, to: CFrame, size: Vector3, color: Color3, ball: boolean?)
		local part = if pieces then acquireCubePart() else Instance.new("Part")
		if pieces then
			table.insert(pieces, part)
		end
		part.Name = effect
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
		part.Color = color
		part.Size = size * scale
		part.CFrame = frame * (from.Rotation + from.Position * scale)
		part.Parent = parent
		TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = frame * (to.Rotation + to.Position * scale),
			Size = size * (scale * 0.32),
			Transparency = 1,
		}):Play()
	end

	if effect == "DuskPulse" then
		-- Long axial flash and violet sparks from the split blade.
		for i = 1, 12 do
			local axis = CFrame.Angles(0, 0, i * math.pi / 6)
			local long = i % 6 == 0
			stroke(
				axis * CFrame.new(0, 0.44, 0),
				axis * CFrame.new(0, if long then 3.6 else 1.65, 0),
				Vector3.new(0.17, if long then 2.12 else 0.48, 0.17),
				if long then c1 else c3
			)
		end
		stroke(CFrame.identity, CFrame.new(0, 0, 1), Vector3.one * 1.16, c2, true)
	elseif effect == "TidalBloom" then
		-- The shell guard opens in a spray of pink pearls.
		for i = -4, 4 do
			local axis = CFrame.new(0, -1.12, 0) * CFrame.Angles(0, 0, i * 0.31)
			local finish = axis * CFrame.new(0, 3.2 + (i % 2) * 0.34, 0)
			stroke(axis * CFrame.new(0, 0.7, 0), finish, Vector3.new(0.12, 1.1, 0.12), if i % 2 == 0 then c1 else c3)
			stroke(axis * CFrame.new(0, 1.4, 0), finish * CFrame.new(0, 0.82, 0), Vector3.one * 0.3, c2, true)
		end
	elseif effect == "DragonFlare" then
		-- Three parallel claw marks with incandescent leading edges.
		for i = -1, 1 do
			local axis = CFrame.Angles(0, 0, -0.55) * CFrame.new(i * 0.62, 0, 0)
			local length = if i == 0 then 3.2 else 2.45
			stroke(axis * CFrame.new(0, -1.3, 0), axis * CFrame.new(0, length, 0), Vector3.new(0.28, length, 0.14), c1)
			stroke(
				axis * CFrame.new(0.16, -0.76, 0),
				axis * CFrame.new(0.16, length + 0.5, 0),
				Vector3.new(0.08, length, 0.08),
				c2
			)
			stroke(axis * CFrame.new(0, 0.24, 0), axis * CFrame.new(0, length + 1.1, 0), Vector3.one * 0.36, c3, true)
		end
	elseif effect == "AstralOrbit" then
		-- A spinning wheel breaks apart into blue and gold satellites.
		for i = 1, 16 do
			local axis = CFrame.Angles(0, 0, i * math.pi / 8)
			local dest = axis * CFrame.Angles(0, 0, 1.22) * CFrame.new(0, 2.8, 0)
			stroke(axis * CFrame.new(0, 1.3, 0), dest, Vector3.new(0.5, 0.14, 0.16), if i % 2 == 0 then c1 else c2)
			if i % 4 == 0 then
				stroke(axis * CFrame.new(0, 1.7, 0), dest * CFrame.new(0, 0.45, 0), Vector3.one * 0.32, c3)
			end
		end
	elseif effect == "Glacier" then
		for i = -1, 1 do
			local axis = CFrame.Angles(0, 0, i * 0.18) * CFrame.new(-i * 0.66, 0, 0)
			local length = if i == 0 then 2.65 else 2.05
			stroke(axis * CFrame.new(0, -1, 0), axis * CFrame.new(0, length, 0), Vector3.new(0.18, length, 0.15), c1)
			stroke(axis, axis * CFrame.new(0, length + 0.55, 0), Vector3.new(0.09, length, 0.24), c2)
		end
	elseif effect == "WoodenDust" then
		for i = 1, 10 do
			local axis = CFrame.Angles(0, 0, i * math.pi / 5)
			stroke(
				axis * CFrame.new(0, 0.65, 0),
				axis * CFrame.new(0, 1.8 + (i % 3) * 0.38, 0),
				Vector3.new(0.09, 0.54, 0.09),
				if i % 2 == 0 then c1 else c2
			)
		end
	end
end

-- A short energy blade travels along the approved strike line. It never reports a hit.
function VFXController:LaunchBlade(origin: Vector3, goal: Vector3, sw: WeaponsConfig.WeaponConfig, duration: number)
	local distance = (goal - origin).Magnitude
	if distance < 3 then
		return
	end
	local tier = getPowerTier(sw)
	local length = math.min(distance * 0.36, 3.4 + tier * 0.9)
	local style = WeaponMotion.Get(sw.Id)
	local basis = CFrame.lookAt(origin, goal) * CFrame.Angles(0, 0, math.rad(style.Hunt.Bank))
	local travel = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local thrust = style.Action == "Thrust"
	local crush = style.Action == "Crush"
	local spin = style.Action == "Spin"
	local cross = style.Action == "Cross"
	local prongs = getEffectId(sw) == "Glacier"
	local count = if spin then 12 elseif touchBudget and not prongs and not cross then 2 else 4
	for i = 1, count do
		local part = acquireCubePart()
		local side = if i == 3 then -1 elseif i == 4 then 1 else 0
		local offset = CFrame.new(side * 0.39, 0, if side == 0 then 0 else length * 0.29)
			* CFrame.Angles(0, side * 0.45, 0)
		local width = if i == 1 then 0.17 else 0.28 + tier * 0.055
		part.Name = "BladeWave"
		part.Size = Vector3.new(width, width, if side == 0 then length else 1.65)
		part.Color = if i == 1 then sw.SlashAccent:Lerp(Color3.new(1, 1, 1), 0.7) else sw.SlashColor
		part.Transparency = if i == 2 then 0.58 else 0.04
		if spin then
			offset = CFrame.Angles(0, 0, i * math.pi / 6) * CFrame.new(0, 1.25, 0)
			part.Size = Vector3.new(0.66, 0.14, 0.32)
			part.Color = if i % 2 == 0 then sw.SlashAccent else sw.SlashColor
		elseif crush then
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.one * (if i == 1 then 1.24 elseif i == 2 then 2.25 else 0.56)
			offset = CFrame.new(side * 0.8, 0, math.abs(side) * 0.65)
		elseif cross then
			offset = CFrame.Angles(0, 0, if i <= 2 then -0.84 else 0.84)
			part.Size = Vector3.new(2.8, width * 0.7, length * 0.38)
			part.Transparency = if i % 2 == 0 then 0.62 else 0.06
		elseif thrust then
			offset = CFrame.new(side * 0.66, 0, 0)
			part.Size = Vector3.new(
				width * 0.66,
				width * 0.66,
				length * (if side == 0 then 1 elseif prongs then 0.82 else 0.46)
			)
		end
		part.CFrame = basis * offset
		part.Parent = getActiveVfxFolder()
		TweenService:Create(part, travel, {
			CFrame = basis * CFrame.new(0, 0, -distance) * offset,
			Transparency = 1,
		}):Play()
		task.delay(duration + 0.04, releaseCubePart, part)
	end
end

function VFXController:SpawnWeaponSlash(
	originCF: CFrame,
	sw: WeaponsConfig.WeaponConfig,
	swingIndex: number,
	scale: number?,
	isReduced: boolean?,
	hunting: boolean?
)
	local style = WeaponMotion.Get(sw.Id)
	local cut = if hunting then style.Hunt else style.Train
	local vfx = sw.Vfx
	local effectId = getEffectId(sw)
	local c1 = if vfx then vfx.Color else sw.SlashColor
	local c2 = if vfx then vfx.Color2 else sw.SlashAccent
	local c3 = if vfx and vfx.Color3Accent then vfx.Color3Accent else c2
	local tier = getPowerTier(sw)
	local arcScale = (if vfx then vfx.Arc.Scale else (0.92 + tier * 0.14)) * (scale or 1)
	local fadeDur = if vfx then vfx.Arc.FadeDuration else 0.22
	if hunting and not isReduced then
		fadeDur += 0.34
	end
	local sweepDeg = if vfx then vfx.Arc.SweepDeg else (38 + tier * 4)
	local segCount = if isReduced
		then math.max(5, math.floor((if vfx then vfx.Arc.SegmentCount else 7) * 0.55))
		else (if vfx then vfx.Arc.SegmentCount else (6 + tier))
	local glowBright = if isReduced then 0 else (if vfx then vfx.Arc.GlowBrightness else (1.4 + tier * 0.55))

	local sign = if swingIndex % 2 == 0 then 1 else -1
	local isSeraph = effectId == "SeraphLight"
	local activeParent = getActiveVfxFolder()

	-- A. Additive Crescent Decal Plate (pooled)
	local plate = acquireSlashPlate()
	plate.Part.Size = Vector3.new(3.6 * arcScale, 0.05, 3.6 * arcScale)
	plate.Part.Color = if effectId == "VoidTear" then c2 else c1
	plate.Part.CFrame = originCF * CFrame.Angles(math.rad(90 + 9 * sign), 0, math.rad(cut.Bank))
	local decalTint = if isSeraph
		then Color3.fromRGB(255, 226, 148)
		elseif effectId == "VoidTear" then c2 -- Glowing hot-pink rim around the void tear!
		else c1
	plate.DecalTop.Color3 = decalTint
	plate.DecalTop.Transparency = 0.02
	plate.DecalBot.Color3 = decalTint
	plate.DecalBot.Transparency = 0.02
	plate.Light.Color = if effectId == "VoidTear" then c2 else c1
	plate.Light.Brightness = glowBright
	plate.Light.Range = 8 + tier * 2.2
	plate.Light.Enabled = glowBright > 0 and not touchBudget
	plate.Part.Parent = activeParent

	local startPlateCF = plate.Part.CFrame
	TweenService:Create(plate.Part, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(5.2 * arcScale, 0.05, 5.2 * arcScale),
		CFrame = startPlateCF * CFrame.Angles(0, math.rad(sweepDeg * sign), 0),
	}):Play()
	TweenService:Create(plate.DecalTop, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	TweenService:Create(plate.DecalBot, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	if plate.Light.Enabled then
		TweenService:Create(plate.Light, TweenInfo.new(fadeDur), { Brightness = 0 }):Play()
	end
	task.delay(fadeDur + 0.05, function()
		releaseSlashPlate(plate)
	end)

	-- B. Primary Curved Crescent Ribbon Segments (pooled, themed per weapon!)
	local radius = 1.85 + 0.68 * arcScale
	if touchBudget then
		segCount = math.min(segCount, 9)
	end
	local span = if style.Action == "Spin" then 360 else style.Span
	local startAng = math.rad(-span * 0.5)
	local endAng = -startAng
	local tiltCF = CFrame.Angles(0, 0, math.rad(cut.Bank))
	local segParts: { Part } = {}
	if not isReduced then
		-- Two cubic halves meet at a broad white-hot centre and taper to hairlines.
		local holder = acquireCubePart()
		holder.Name = "SlashEdge"
		holder.Transparency = 1
		holder.Size = Vector3.one * 0.05
		holder.CFrame = originCF * tiltCF
		holder.Parent = activeParent
		local previous: Attachment? = nil
		local edgeRadius = radius + 0.18 * arcScale
		local tangent = 4 / 3 * edgeRadius * math.tan(endAng / 4)
		for i = -1, 1 do
			local angle = i * endAng
			local node = Instance.new("Attachment")
			node.CFrame = CFrame.Angles(0, -angle, 0) * CFrame.new(0, 0, -edgeRadius)
			node.Parent = holder
			if previous then
				local beam = Instance.new("Beam")
				beam.Attachment0 = previous
				beam.Attachment1 = node
				beam.CurveSize0 = tangent
				beam.CurveSize1 = tangent
				beam.FaceCamera = true
				beam.Segments = 20
				beam.Width0 = if i == 0 then 0.008 else 0.22 * arcScale
				beam.Width1 = if i == 0 then 0.22 * arcScale else 0.008
				beam.Color = ColorSequence.new(
					if i == 0 then c2 else Color3.new(1, 1, 1),
					if i == 0 then Color3.new(1, 1, 1) else c2
				)
				beam.Transparency = NumberSequence.new(0.04)
				beam.LightEmission = 1
				beam.Parent = holder
				TweenService:Create(
					beam,
					TweenInfo.new(fadeDur),
					{ Width0 = 0, Width1 = 0, CurveSize0 = tangent * 1.42, CurveSize1 = tangent * 1.42 }
				):Play()
			end
			previous = node
			TweenService:Create(node, TweenInfo.new(fadeDur), { Position = node.Position * 1.42 }):Play()
		end
		task.delay(fadeDur + 0.04, function()
			holder:ClearAllChildren()
			releaseCubePart(holder)
		end)
	end

	for i = 1, segCount do
		local t = (i - 1) / math.max(1, segCount - 1)
		local ang = startAng + (endAng - startAng) * t
		local taper = math.sin(t * math.pi)
		local segLen = (radius * math.rad(span) / segCount) * 1.23
		local segWidth = (0.018 + taper ^ 1.6 * (0.34 + tier * 0.045)) * arcScale

		local col = if isSeraph
			then c1:Lerp(c2, math.abs(2 * t - 1))
			elseif effectId == "VoidTear" then Color3.fromRGB(10, 4, 18) -- Pitch-black obsidian spatial tear core!
			else c1:Lerp(c2, math.abs(t - 0.5) * 1.35)

		local waveY = if effectId == "RimeCross"
			then math.sin(t * math.pi * 4) * 0.42 * arcScale
			elseif effectId == "GaleWind" then math.sin(t * math.pi * 2) * 0.35 * arcScale
			elseif effectId == "TidalBloom" then math.sin(t * math.pi * 3) * 0.33 * arcScale
			elseif effectId == "DragonFlare" then math.sin(t * math.pi * 2.5) * 0.47 * arcScale
			else 0
		local localPos = Vector3.new(math.sin(ang) * radius, waveY, -math.cos(ang) * radius)
		local startCF = originCF * tiltCF * CFrame.new(localPos) * CFrame.Angles(0, -ang, 0)
		local expandCF = originCF * tiltCF * CFrame.new(localPos * 1.42) * CFrame.Angles(0, -ang, 0)

		local seg = acquireCubePart()
		seg.Name = `CrescentSeg_{i}`
		seg.Size = Vector3.new(segLen, (0.14 + tier * 0.026) * arcScale, segWidth)
		seg.Color = col
		seg.Material = if effectId == "VoidTear" then Enum.Material.SmoothPlastic else Enum.Material.Neon
		seg.Transparency = if isReduced then 0.25 elseif effectId == "VoidTear" then 0.02 else 0.06
		seg.CFrame = startCF
		seg.Parent = activeParent
		table.insert(segParts, seg)

		TweenService:Create(seg, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = expandCF,
			Size = Vector3.new(segLen * 1.24, 0.04, segWidth * 0.22),
			Transparency = 1,
		}):Play()

		if style.Action == "Cross" and not isReduced then
			local opposite = originCF * tiltCF:Inverse()
			local twin = acquireCubePart()
			twin.Name = "SecondHook"
			twin.Size = seg.Size
			twin.Color = c2:Lerp(c1, taper)
			twin.CFrame = opposite * CFrame.new(localPos) * CFrame.Angles(0, -ang, 0)
			twin.Parent = activeParent
			table.insert(segParts, twin)
			TweenService:Create(twin, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = opposite * CFrame.new(localPos * 1.42) * CFrame.Angles(0, -ang, 0),
				Size = Vector3.new(segLen * 1.24, 0.04, segWidth * 0.22),
				Transparency = 1,
			}):Play()
		end

		-- Void Reaper Signature: Neon Hot-Pink Outer Rim framing the dark obsidian spatial tear!
		if effectId == "VoidTear" then
			local rimPos = Vector3.new(
				math.sin(ang) * (radius + segWidth * 0.52),
				waveY,
				-math.cos(ang) * (radius + segWidth * 0.52)
			)
			local rim = acquireCubePart()
			rim.Name = `VoidPinkRim_{i}`
			rim.Size = Vector3.new(segLen * 1.05, 0.16 * arcScale, 0.34 * arcScale)
			rim.Color = c2 -- Neon hot-pink!
			rim.Material = Enum.Material.Neon
			rim.Transparency = 0
			rim.CFrame = originCF * tiltCF * CFrame.new(rimPos) * CFrame.Angles(0, -ang, 0)
			rim.Parent = activeParent
			table.insert(segParts, rim)

			TweenService:Create(rim, TweenInfo.new(fadeDur + 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = originCF * tiltCF * CFrame.new(rimPos * 1.45) * CFrame.Angles(0, -ang, 0),
				Size = Vector3.new(segLen * 1.28, 0.04, 0.08),
				Transparency = 1,
			}):Play()
		end
	end

	-- C. UNIQUE PER-WEAPON SLASH SIGNATURE DETAILS (Full mode; skipped/halved for other players)
	if not isReduced then
		local patternFrame = originCF * CFrame.new(0, 0, -radius)
		if style.Action == "Crush" then
			patternFrame *= CFrame.Angles(-1.18, 0, 0)
		elseif style.Action == "Thrust" then
			patternFrame *= CFrame.Angles(-math.pi / 2, 0, 0)
		else
			patternFrame *= tiltCF
		end
		drawPattern(activeParent, segParts, effectId, patternFrame, arcScale * 0.83, fadeDur + 0.14, c1, c2, c3)
		if effectId == "WoodenDust" then
			-- A scatter of gold motes on the opening draw.
			local anchor = acquireSparkAnchor()
			anchor.Part.CFrame = originCF * CFrame.new(0, 0, -radius * 0.85)
			anchor.Part.Parent = activeParent
			local em = anchor.Emitter
			em.Texture = AssetsConfig.VFX.Sparkle
			em.LightEmission = 1
			em.Color = ColorSequence.new(c2, c1)
			em.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.7),
				NumberSequenceKeypoint.new(0.5, 0.34),
				NumberSequenceKeypoint.new(1, 0),
			})
			em.Transparency = NumberSequence.new(0.32, 1)
			em.Lifetime = NumberRange.new(0.28, 0.48)
			em.Speed = NumberRange.new(4, 9)
			em:Emit(16)
			task.delay(0.55, function()
				releaseSparkAnchor(anchor)
			end)
		elseif effectId == "IronSparks" then
			-- Bright elongated steel ricochet sparks peeling off the iron arc
			for i = 1, 8 do
				local ang = rng:NextNumber(startAng, endAng)
				local p0 = originCF
					* tiltCF
					* CFrame.new(math.sin(ang) * radius, rng:NextNumber(-0.5, 0.5), -math.cos(ang) * radius)
				local spark = acquireCubePart()
				spark.Name = `IronSpark_{i}`
				spark.Size = Vector3.new(0.09, 0.09, 0.85 * arcScale)
				spark.Color = if i % 2 == 0 then c3 else Color3.new(1, 1, 1)
				spark.CFrame = p0
				spark.Parent = activeParent
				table.insert(segParts, spark)

				local outDir = (p0.Position - originCF.Position).Unit
				local dest = p0.Position + outDir * rng:NextNumber(4, 8) + Vector3.new(0, -1.6, 0)
				TweenService:Create(spark, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.lookAt(dest, dest + outDir),
					Size = Vector3.new(0.04, 0.04, 0.15),
					Transparency = 1,
				}):Play()
			end
		elseif effectId == "GaleWind" then
			-- Spiraling cyan wind-swirl ribbons curving around the slash arc
			for w = 1, 3 do
				local ringR = radius * (0.72 + w * 0.18)
				for s = 1, 6 do
					local t = (s - 1) / 5
					local ang = startAng * 0.9 + (endAng - startAng) * 0.9 * t + w * 0.15
					local yOff = math.sin(t * math.pi * 2 + w) * 1.15 * arcScale
					local lp = Vector3.new(math.sin(ang) * ringR, yOff, -math.cos(ang) * ringR)
					local swirl = acquireCubePart()
					swirl.Name = `WindSwirl_{w}_{s}`
					swirl.Size = Vector3.new(1.1 * arcScale, 0.10, 0.22 * arcScale)
					swirl.Color = if w % 2 == 0 then c2 else c1
					swirl.Transparency = 0.22
					swirl.CFrame = originCF * tiltCF * CFrame.new(lp) * CFrame.Angles(0, -ang, math.rad(18 * sign))
					swirl.Parent = activeParent
					table.insert(segParts, swirl)

					local endPos = Vector3.new(
						math.sin(ang + 0.35 * sign) * ringR * 1.35,
						yOff + 0.8,
						-math.cos(ang + 0.35 * sign) * ringR * 1.35
					)
					TweenService
						:Create(swirl, TweenInfo.new(fadeDur + 0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							CFrame = originCF * tiltCF * CFrame.new(endPos) * CFrame.Angles(0, -(ang + 0.35 * sign), 0),
							Size = Vector3.new(1.5 * arcScale, 0.03, 0.06),
							Transparency = 1,
						})
						:Play()
				end
			end
		elseif effectId == "SunfireFlame" then
			-- Orange-gold flame tongues + rising embers lifting off the fiery arc!
			for f = 1, 9 do
				local ang = startAng + (endAng - startAng) * ((f - 0.5) / 9)
				local p0 = originCF * tiltCF * CFrame.new(math.sin(ang) * radius, 0, -math.cos(ang) * radius)
				local ember = acquireCubePart()
				ember.Name = `SunEmber_{f}`
				local sz = rng:NextNumber(0.35, 0.65) * arcScale
				ember.Size = Vector3.new(sz, sz * 1.65, sz)
				ember.Color = if f % 3 == 0 then c2 elseif f % 2 == 0 then c1 else c3
				ember.CFrame = p0
				ember.Parent = activeParent
				table.insert(segParts, ember)

				local riseDest = p0.Position
					+ Vector3.new(
						rng:NextNumber(-1.4, 1.4),
						rng:NextNumber(3.5, 6.8) * arcScale,
						rng:NextNumber(-1.4, 1.4)
					)
				TweenService
					:Create(ember, TweenInfo.new(fadeDur + 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						CFrame = CFrame.new(riseDest) * CFrame.Angles(rng:NextNumber(0, 4), rng:NextNumber(0, 4), 0),
						Size = Vector3.new(0.05, 0.05, 0.05),
						Transparency = 1,
					})
					:Play()
			end
		elseif effectId == "FrostShard" then
			-- Jagged ice-crystal shards shooting out of the frost arc!
			for sh = 1, 10 do
				local ang = startAng + (endAng - startAng) * ((sh - 0.5) / 10)
				local p0 = originCF
					* tiltCF
					* CFrame.new(math.sin(ang) * radius, rng:NextNumber(-0.5, 0.6), -math.cos(ang) * radius)
				local outDir = (p0.Position - originCF.Position).Unit
				local shard = acquireCubePart()
				shard.Name = `FrostShard_{sh}`
				shard.Size = Vector3.new(0.24 * arcScale, 0.24 * arcScale, 1.45 * arcScale)
				shard.Color = if sh % 2 == 0 then c2 else c1
				shard.Material = if sh % 3 == 0 then Enum.Material.Ice else Enum.Material.Neon
				shard.CFrame = CFrame.lookAt(p0.Position, p0.Position + outDir)
				shard.Parent = activeParent
				table.insert(segParts, shard)

				local dest = p0.Position + outDir * rng:NextNumber(4.5, 8.5) * arcScale
				TweenService
					:Create(shard, TweenInfo.new(fadeDur + 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						CFrame = CFrame.lookAt(dest, dest + outDir) * CFrame.Angles(0, 0, rng:NextNumber(1, 3)),
						Size = Vector3.new(0.04, 0.04, 0.2),
						Transparency = 1,
					})
					:Play()
			end
		elseif effectId == "RimeCross" then
			-- Thin shards fly off the paired edges.
			for lf = 1, 12 do
				local ang = rng:NextNumber(startAng, endAng)
				local p0 = originCF
					* tiltCF
					* CFrame.new(math.sin(ang) * radius, rng:NextNumber(-0.6, 0.8), -math.cos(ang) * radius)
				local leaf = acquireCubePart()
				leaf.Name = `RimeChip_{lf}`
				leaf.Size = Vector3.new(0.115 * arcScale, 0.08, 0.69 * arcScale)
				leaf.Color = if lf % 3 == 0 then c2 elseif lf % 2 == 0 then c1 else c3
				leaf.Material = if lf % 2 == 0 then Enum.Material.Neon else Enum.Material.Plastic
				leaf.CFrame = p0 * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 6), rng:NextNumber(0, 3))
				leaf.Parent = activeParent
				table.insert(segParts, leaf)

				local outDir = (p0.Position - originCF.Position).Unit
				local dest = p0.Position
					+ outDir * rng:NextNumber(3.5, 7.5) * arcScale
					+ Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(1.2, 3.8), rng:NextNumber(-1.5, 1.5))
				TweenService
					:Create(leaf, TweenInfo.new(fadeDur + 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
						CFrame = CFrame.new(dest)
							* CFrame.Angles(rng:NextNumber(3, 9), rng:NextNumber(3, 9), rng:NextNumber(2, 7)),
						Size = Vector3.new(0.08, 0.03, 0.12),
						Transparency = 1,
					})
					:Play()
			end
		elseif effectId == "VoltageBolt" then
			-- Jagged zigzag yellow lightning bolts crackling across the entire arc!
			local pLeft = (originCF * tiltCF * CFrame.new(
				math.sin(startAng) * radius,
				0.4,
				-math.cos(startAng) * radius
			)).Position
			local pMid = (originCF * tiltCF * CFrame.new(0, 0.2, -radius * 1.08)).Position
			local pRight = (originCF * tiltCF * CFrame.new(math.sin(endAng) * radius, -0.3, -math.cos(endAng) * radius)).Position
			spawnLightningBolt(
				activeParent,
				pLeft,
				pMid,
				5,
				0.95 * arcScale,
				0.22 * arcScale,
				c1,
				fadeDur + 0.04,
				segParts
			)
			spawnLightningBolt(
				activeParent,
				pMid,
				pRight,
				5,
				0.95 * arcScale,
				0.22 * arcScale,
				c2,
				fadeDur + 0.04,
				segParts
			)
			spawnLightningBolt(
				activeParent,
				originCF.Position,
				pMid,
				4,
				0.85 * arcScale,
				0.16 * arcScale,
				c3,
				fadeDur,
				segParts
			)
		elseif effectId == "VoidTear" then
			-- Billowing dark purple/black smoke drifting out of the spatial tear
			local anchor = acquireSparkAnchor()
			anchor.Part.CFrame = originCF * CFrame.new(0, 0, -radius * 0.95)
			anchor.Part.Parent = activeParent
			local em = anchor.Emitter
			em.Texture = AssetsConfig.VFX.Smoke
			em.LightEmission = 0.22
			em.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, c2),
				ColorSequenceKeypoint.new(0.4, c3),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 4, 22)),
			})
			em.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1.1 * arcScale),
				NumberSequenceKeypoint.new(0.6, 2.6 * arcScale),
				NumberSequenceKeypoint.new(1, 0),
			})
			em.Transparency = NumberSequence.new(0.15, 1)
			em.Lifetime = NumberRange.new(0.35, 0.65)
			em.Speed = NumberRange.new(5, 12)
			em:Emit(14)
			task.delay(0.7, function()
				releaseSparkAnchor(anchor)
			end)
		elseif effectId == "PhoenixFeather" then
			-- Glowing red & orange fluttering phoenix feathers spinning off the flame crescent!
			for fe = 1, 14 do
				local ang = rng:NextNumber(startAng, endAng)
				local p0 = originCF
					* tiltCF
					* CFrame.new(math.sin(ang) * radius, rng:NextNumber(-0.7, 1.1), -math.cos(ang) * radius)
				local feather = acquireCubePart()
				feather.Name = `PhoenixFeather_{fe}`
				feather.Size = Vector3.new(0.36 * arcScale, 0.07, 1.25 * arcScale)
				feather.Color = if fe % 3 == 0 then c2 elseif fe % 2 == 0 then c1 else c3
				feather.CFrame = p0 * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 6), rng:NextNumber(0, 3))
				feather.Parent = activeParent
				table.insert(segParts, feather)

				local outDir = (p0.Position - originCF.Position).Unit
				local dest = p0.Position
					+ outDir * rng:NextNumber(4, 9) * arcScale
					+ Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(2.2, 5.5), rng:NextNumber(-1.5, 1.5))
				TweenService
					:Create(feather, TweenInfo.new(fadeDur + 0.26, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
						CFrame = CFrame.new(dest)
							* CFrame.Angles(rng:NextNumber(3, 8), rng:NextNumber(3, 8), rng:NextNumber(2, 6)),
						Size = Vector3.new(0.08, 0.03, 0.25),
						Transparency = 1,
					})
					:Play()
			end
		elseif effectId == "SeraphLight" then
			-- Gold glints follow the green arc.
			for sp = 1, 14 do
				local ang = rng:NextNumber(startAng, endAng)
				local p0 = originCF
					* tiltCF
					* CFrame.new(math.sin(ang) * radius, rng:NextNumber(-0.9, 1.2), -math.cos(ang) * radius)
				local star = acquireCubePart()
				star.Name = `SeraphSparkle_{sp}`
				local sz = rng:NextNumber(0.38, 0.72) * arcScale
				star.Size = Vector3.new(sz, sz, sz)
				star.Color = if sp % 3 == 0 then c2 else c3
				star.CFrame = p0 * CFrame.Angles(math.rad(45), math.rad(45), 0)
				star.Parent = activeParent
				table.insert(segParts, star)

				local outDir = (p0.Position - originCF.Position).Unit
				local dest = p0.Position
					+ outDir * rng:NextNumber(4.5, 9.5) * arcScale
					+ Vector3.new(0, rng:NextNumber(0.5, 3.2), 0)
				TweenService
					:Create(star, TweenInfo.new(fadeDur + 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						CFrame = CFrame.new(dest)
							* CFrame.Angles(rng:NextNumber(3, 8), rng:NextNumber(3, 8), rng:NextNumber(3, 8)),
						Size = Vector3.new(0.04, 0.04, 0.04),
						Transparency = 1,
					})
					:Play()
			end
		end
	end

	task.delay(fadeDur + 0.32, function()
		for _, p in segParts do
			releaseCubePart(p)
		end
	end)
end

-- -----------------------------------------------------------------------------
-- 2. WEAPON IMPACT (Unique Particles, Mist/Smoke/Sparks, Flash, Vignette, Seraph Shockwave)
-- -----------------------------------------------------------------------------
function VFXController:SpawnWeaponImpact(
	targetModel: Model?,
	position: Vector3,
	sw: WeaponsConfig.WeaponConfig,
	isReduced: boolean?,
	suppressCameraShake: boolean?
)
	local vfx = sw.Vfx
	local effectId = getEffectId(sw)
	local c1 = if vfx then vfx.Color else sw.SlashColor
	local c2 = if vfx then vfx.Color2 else sw.SlashAccent
	local c3 = if vfx and vfx.Color3Accent then vfx.Color3Accent else c2
	local tier = getPowerTier(sw)
	local sparkCount = if vfx then vfx.Impact.SparkCount else math.clamp(10 + sw.Order * 2, 12, 30)
	sparkCount = math.clamp(sparkCount, 12, if touchBudget then 18 else 30)
	local waveScale = if vfx then vfx.Impact.ShockwaveScale else (0.85 + tier * 0.18)
	local waveDur = if vfx then vfx.Impact.ShockwaveDuration else 0.24
	local shakeA = if vfx then vfx.Impact.ShakeAmp else (0.22 + tier * 0.12)
	local shakeD = if vfx then vfx.Impact.ShakeDuration else (0.14 + tier * 0.02)

	if isReduced then
		sparkCount = math.max(4, math.floor(sparkCount * 0.35))
		waveScale *= 0.72
	end

	local activeParent = getActiveVfxFolder()

	-- Alternating ink and elemental forks radiating in the camera plane.
	if not isReduced and (effectId == "VoltageBolt" or effectId == "VoidTear") and workspace.CurrentCamera then
		local frame = workspace.CurrentCamera.CFrame
		local bolts: { Part } = {}
		local count = if touchBudget then 4 else 6 + sw.Order % 3
		for i = 1, count do
			local angle = i * math.pi * 2 / count + sw.Order * 0.53
			local dir = frame.RightVector * math.cos(angle) + frame.UpVector * math.sin(angle)
			local length = waveScale * (if i % 2 == 0 then 3.2 else 2.3) * (1 + 0.12 * math.sin(sw.Order * i))
			local tip = position + dir * length
			spawnLightningBolt(
				activeParent,
				position,
				tip,
				4,
				length * 0.15,
				0.12,
				if i % 2 == 0 then Color3.fromRGB(10, 2, 16) else c1,
				0.19,
				bolts
			)
			if i % 2 == 0 and not touchBudget then
				spawnLightningBolt(
					activeParent,
					tip,
					tip + dir * 0.85 + frame.UpVector * math.sin(angle + sw.Order),
					3,
					0.19,
					0.065,
					c2,
					0.15,
					bolts
				)
			end
		end
		task.delay(0.22, function()
			for _, seg in bolts do
				releaseCubePart(seg)
			end
		end)
	end
	-- 1. Primary ParticleEmitter Burst (themed texture, color & physics per weapon!)
	local anchor = acquireSparkAnchor()
	anchor.Part.CFrame = CFrame.new(position)
	anchor.Part.Parent = activeParent

	local em = anchor.Emitter
	if effectId == "WoodenDust" then
		em.Texture = AssetsConfig.VFX.Sparkle
		em.LightEmission = 1
		em.Color = ColorSequence.new(c2, c3)
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.85),
			NumberSequenceKeypoint.new(0.55, 0.48),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Transparency = NumberSequence.new(0.28, 1)
		em.Lifetime = NumberRange.new(0.28, 0.52)
		em.Speed = NumberRange.new(8, 16)
		em.Drag = 4.5
	elseif effectId == "DuskPulse" then
		em.Texture = AssetsConfig.VFX.SoftGlow
		em.Color = ColorSequence.new(c3, c1)
		em.Size = NumberSequence.new(1.4, 0)
		em.Lifetime = NumberRange.new(0.34, 0.6)
		em.Speed = NumberRange.new(9, 18)
		em.Drag = 2.3
		em.Acceleration = Vector3.new(0, -12, 0)
	elseif effectId == "TidalBloom" then
		em.Texture = AssetsConfig.VFX.ShockwaveRing
		em.Color = ColorSequence.new(c2, c1)
		em.Size = NumberSequence.new(0.32, 1.15)
		em.Lifetime = NumberRange.new(0.34, 0.72)
		em.Speed = NumberRange.new(10, 24)
		em.Acceleration = Vector3.new(0, 13, 0)
		em.Drag = 2.6
	elseif effectId == "AstralOrbit" then
		em.Texture = AssetsConfig.VFX.Sparkle
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c3),
			ColorSequenceKeypoint.new(0.36, c2),
			ColorSequenceKeypoint.new(1, c1),
		})
		em.Size = NumberSequence.new(1.75, 0)
		em.Lifetime = NumberRange.new(0.4, 0.68)
		em.Speed = NumberRange.new(18, 38)
		em.RotSpeed = NumberRange.new(180, 360)
		em.Drag = 3.9
	elseif effectId == "IronSparks" then
		em.Texture = AssetsConfig.VFX.SparkStreak
		em.LightEmission = 1
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.4, c1),
			ColorSequenceKeypoint.new(1, c3),
		})
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 0) })
		em.Lifetime = NumberRange.new(0.20, 0.42)
		em.Speed = NumberRange.new(22, 38)
		em.Acceleration = Vector3.new(0, -34, 0) -- Gravity ricochet sparks!
		em.Drag = 1.6
	elseif effectId == "SunfireFlame" or effectId == "DragonFlare" or effectId == "PhoenixFeather" then
		em.Texture = AssetsConfig.VFX.Fire
		em.LightEmission = 1
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 160)),
			ColorSequenceKeypoint.new(0.5, c1),
			ColorSequenceKeypoint.new(1, c3),
		})
		em.Size = NumberSequence.new(if effectId == "DragonFlare" then 2.14 else 1.35, 0)
		em.Lifetime = NumberRange.new(0.32, 0.62)
		em.Speed = NumberRange.new(14, 28)
		em.Acceleration = Vector3.new(0, 26, 0) -- Buoyant rising embers!
		em.Drag = 2.4
	elseif effectId == "FrostShard" or effectId == "Glacier" then
		-- Expanding cold Frost Mist cloud on impact!
		em.Texture = AssetsConfig.VFX.Smoke
		em.LightEmission = 0.55
		em.Color = ColorSequence.new(c2, c1)
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.4),
			NumberSequenceKeypoint.new(0.5, 3.4),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Transparency = NumberSequence.new(0.22, 1)
		em.Lifetime = NumberRange.new(0.38, 0.72)
		em.Speed = NumberRange.new(10, 22)
		em.Acceleration = Vector3.new(0, if effectId == "Glacier" then -16 else -4, 0)
		em.Drag = 3.6
	elseif effectId == "VoidTear" then
		em.Texture = AssetsConfig.VFX.Smoke
		em.LightEmission = 0.30
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c2),
			ColorSequenceKeypoint.new(0.4, c3),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 4, 24)),
		})
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.5),
			NumberSequenceKeypoint.new(0.55, 3.2),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Transparency = NumberSequence.new(0.14, 1)
		em.Lifetime = NumberRange.new(0.36, 0.68)
		em.Speed = NumberRange.new(12, 24)
		em.Drag = 3.2
	elseif effectId == "SeraphLight" then
		em.Texture = AssetsConfig.VFX.Sparkle
		em.LightEmission = 1
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, c2),
			ColorSequenceKeypoint.new(0.33, c3),
			ColorSequenceKeypoint.new(0.66, c1),
			ColorSequenceKeypoint.new(1.0, c1),
		})
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.55),
			NumberSequenceKeypoint.new(0.5, 0.9),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Lifetime = NumberRange.new(0.26, 0.56)
		em.Speed = NumberRange.new(22, 42)
		em.Drag = 2.6
	else
		em.Texture = AssetsConfig.VFX.SparkStreak
		em.LightEmission = 1
		em.Color = ColorSequence.new(Color3.new(1, 1, 1), c1)
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.90 + tier * 0.14),
			NumberSequenceKeypoint.new(0.5, 0.45 + tier * 0.06),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Lifetime = NumberRange.new(0.18, 0.28 + tier * 0.03)
		em.Speed = NumberRange.new(20, 32 + tier * 2.2)
		em.Drag = 3.0
	end
	em:Emit(sparkCount)

	-- Keep the electric peak at the contact point, especially for nearby spectators.
	if effectId == "VoltageBolt" and not (touchBudget and isReduced) then
		anchor.Light.Color = Color3.fromRGB(255, 248, 172)
		anchor.Light.Brightness = if isReduced then 1.5 else 5
		anchor.Light.Range = if isReduced then 8 else 14
		anchor.Light.Enabled = true
		TweenService:Create(anchor.Light, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Brightness = 0,
		}):Play()
		if not isReduced then
			self:PlayImpactScreenFlash(Color3.fromRGB(255, 248, 180), 0.10)
		end
	elseif effectId == "VoidTear" and not isReduced then
		self:PlayVoidVignettePulse(0.88)
	end

	task.delay(0.75, function()
		releaseSparkAnchor(anchor)
	end)

	-- 2. Expanding Shockwave Rings (Three emerald and gold rings for Seraph)
	local waveCount = if isReduced or touchBudget
		then 1
		elseif effectId == "SeraphLight" then 3
		elseif tier >= 4 or effectId == "DuskPulse" then 2
		else 1
	local waveColors = {
		c1,
		c2,
		c3,
	}

	for w = 1, waveCount do
		local ring = acquireShockwave()
		local rCol = if effectId == "SeraphLight"
			then waveColors[w]
			elseif effectId == "VoidTear" then (if w == 1 then c2 else c3)
			elseif w == 1 then c1
			else c2
		local startSz = (1.1 + (w - 1) * 0.4) * waveScale
		local endSz = (7.2 + (w - 1) * 3.4) * waveScale
		ring.Part.Color = rCol
		ring.Part.Size = Vector3.new(startSz, 0.18, startSz)
		local tilt = if effectId == "AstralOrbit"
			then (w * 2 - 3) * 53
			elseif effectId == "DuskPulse" then 0
			else (w - 1) * 20
		ring.Part.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(tilt), 0, math.rad((w - 1) * 16))
		-- A bright leading edge with softer echoes leaves the target readable.
		local edgeAlpha = if isReduced then 0.55 else 0.08 + (w - 1) * 0.22
		ring.Part.Transparency = if w == 1 and not isReduced then 0.84 else 0.97
		ring.DecalTop.Color3 = rCol
		ring.DecalTop.Transparency = edgeAlpha
		ring.DecalBot.Color3 = rCol
		ring.DecalBot.Transparency = edgeAlpha
		ring.Part.Parent = activeParent

		local dur = waveDur + (w - 1) * 0.07
		local expansion = if w == 1 then Enum.EasingStyle.Quart else Enum.EasingStyle.Quad
		TweenService:Create(ring.Part, TweenInfo.new(dur, expansion, Enum.EasingDirection.Out), {
			Size = Vector3.new(endSz, 0.06, endSz),
			Transparency = 1,
		}):Play()
		TweenService:Create(ring.DecalTop, TweenInfo.new(dur), { Transparency = 1 }):Play()
		TweenService:Create(ring.DecalBot, TweenInfo.new(dur), { Transparency = 1 }):Play()
		task.delay(dur + 0.05, function()
			releaseShockwave(ring)
		end)
	end

	-- 3. Pooled Highlight Flash on target
	if targetModel and targetModel.Parent then
		local hl = acquireHighlight()
		hl.FillColor = if effectId == "VoltageBolt" then Color3.new(1, 1, 0.85) else c2
		hl.FillTransparency = if isReduced then 0.35 elseif effectId == "VoltageBolt" then 0.02 else 0.08
		hl.OutlineColor = if effectId == "VoidTear" then c2 else c1
		hl.OutlineTransparency = 0
		hl.Enabled = true
		hl.Adornee = targetModel
		hl.Parent = targetModel
		-- Drop the solid flash first, then let the weapon-colored contour trail it.
		TweenService:Create(hl, TweenInfo.new(0.08), { FillTransparency = 1 }):Play()
		TweenService:Create(hl, TweenInfo.new(0.15), { OutlineTransparency = 1 }):Play()
		task.delay(0.18, function()
			releaseHighlight(hl)
		end)
	end

	if not isReduced and not suppressCameraShake then
		self:ShakeCamera(shakeA, math.min(shakeD, 0.12))
	end
end

-- -----------------------------------------------------------------------------
-- 3. WEAPON KILL BURST (Phoenix Brand signature Flame Burst on Kill + Apex Finisher!)
-- -----------------------------------------------------------------------------
function VFXController:SpawnWeaponKillBurst(position: Vector3, sw: WeaponsConfig.WeaponConfig, isReduced: boolean?)
	local vfx = sw.Vfx
	local effect = getEffectId(sw)
	local killStyle = if vfx then vfx.Impact.KillBurstStyle else "Standard"
	if killStyle == "Standard" then
		return
	end

	local activeParent = getActiveVfxFolder()
	local pieces: { Part } = {}

	if effect == "AstralOrbit" or effect == "DragonFlare" then
		local basis = CFrame.new(position)
		if effect == "AstralOrbit" then
			basis *= CFrame.Angles(-0.91, 0, 0)
		elseif Workspace.CurrentCamera then
			basis *= Workspace.CurrentCamera.CFrame.Rotation
		end
		if not isReduced then
			drawPattern(
				activeParent,
				pieces,
				effect,
				basis,
				2.5,
				0.62,
				sw.SlashColor,
				sw.SlashAccent,
				if vfx and vfx.Color3Accent then vfx.Color3Accent else sw.GlowColor
			)
		end
	elseif killStyle == "IceShatter" then
		local count = if isReduced then 5 else 12
		for i = 1, count do
			local axis = CFrame.new(position) * CFrame.Angles(0, i * math.pi * 2 / count, 0)
			local ice = acquireCubePart()
			ice.Name = "CrownSpire"
			ice.Color = if i % 2 == 0 then sw.SlashAccent else sw.SlashColor
			ice.Size = Vector3.new(0.16, if i % 2 == 0 then 2.4 else 1.2, 0.16)
			ice.CFrame = axis * CFrame.new(0, -0.7, -1.5) * CFrame.Angles(-0.47, 0, 0)
			ice.Parent = activeParent
			table.insert(pieces, ice)
			TweenService:Create(ice, TweenInfo.new(0.38), {
				CFrame = axis * CFrame.new(0, 2, -3.6) * CFrame.Angles(-0.83, 0, 0),
				Transparency = 1,
				Size = Vector3.one * 0.04,
			}):Play()
		end
	elseif killStyle == "PhoenixFlame" then
		-- Massive Phoenix Brand flame burst explosion + spiraling glowing feathers!
		local anchor = acquireSparkAnchor()
		anchor.Part.CFrame = CFrame.new(position)
		anchor.Part.Parent = activeParent
		local em = anchor.Emitter
		em.Texture = AssetsConfig.VFX.Fire
		em.LightEmission = 1
		em.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 248, 164)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 118, 28)),
			ColorSequenceKeypoint.new(1.0, Color3.fromRGB(220, 24, 24)),
		})
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 2.2),
			NumberSequenceKeypoint.new(0.45, 4.6),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Lifetime = NumberRange.new(0.55, 1.05)
		em.Speed = NumberRange.new(18, 36)
		em.Acceleration = Vector3.new(0, 24, 0)
		em.Drag = 2.4
		local flameCount = if isReduced then 14 else 38
		em:Emit(if touchBudget then math.floor(flameCount * 0.5) else flameCount)
		if not (touchBudget and isReduced) then
			anchor.Light.Color = Color3.fromRGB(255, 128, 36)
			anchor.Light.Brightness = 8
			anchor.Light.Range = if touchBudget then 12 else 28
			anchor.Light.Enabled = true
			TweenService:Create(anchor.Light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
		end
		task.delay(1.1, function()
			releaseSparkAnchor(anchor)
		end)

		local featherCount = if isReduced then 8 else 20
		for i = 1, featherCount do
			local ang = (i / featherCount) * math.pi * 2
			local f = acquireCubePart()
			f.Name = `KillPhoenixFeather_{i}`
			f.Size = Vector3.new(0.45, 0.08, 1.65)
			f.Color = if i % 3 == 0
				then Color3.fromRGB(255, 214, 62)
				elseif i % 2 == 0 then Color3.fromRGB(255, 96, 28)
				else Color3.fromRGB(246, 36, 44)
			f.CFrame = CFrame.new(position) * CFrame.Angles(rng:NextNumber(0, 3), ang, rng:NextNumber(0, 3))
			f.Parent = activeParent
			table.insert(pieces, f)

			local dist = rng:NextNumber(8, 18)
			local dest = position + Vector3.new(math.cos(ang) * dist, rng:NextNumber(5, 14), math.sin(ang) * dist)
			TweenService:Create(f, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(dest)
					* CFrame.Angles(rng:NextNumber(4, 9), rng:NextNumber(4, 9), rng:NextNumber(2, 6)),
				Size = Vector3.new(0.1, 0.04, 0.3),
				Transparency = 1,
			}):Play()
		end

		for w = 1, 2 do
			local ring = acquireShockwave()
			local rCol = if w == 1 then Color3.fromRGB(255, 86, 28) else Color3.fromRGB(255, 218, 72)
			ring.Part.Color = rCol
			ring.Part.Size = Vector3.new(2, 0.3, 2)
			ring.Part.CFrame = CFrame.new(position)
			ring.Part.Transparency = 0.1
			ring.DecalTop.Color3 = rCol
			ring.DecalTop.Transparency = 0
			ring.DecalBot.Color3 = rCol
			ring.DecalBot.Transparency = 0
			ring.Part.Parent = activeParent
			local dur = 0.42 + (w - 1) * 0.14
			TweenService:Create(ring.Part, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(18 + w * 6, 0.08, 18 + w * 6),
				Transparency = 1,
			}):Play()
			TweenService:Create(ring.DecalTop, TweenInfo.new(dur), { Transparency = 1 }):Play()
			TweenService:Create(ring.DecalBot, TweenInfo.new(dur), { Transparency = 1 }):Play()
			task.delay(dur + 0.05, function()
				releaseShockwave(ring)
			end)
		end

		if not isReduced then
			self:PlayImpactScreenFlash(Color3.fromRGB(255, 148, 56), 0.20)
			self:ShakeCamera(1.25, 0.34)
		end
	elseif killStyle == "SeraphNova" then
		-- Seraph nova and falling sparks.
		for w = 1, 3 do
			local ring = acquireShockwave()
			local col = if w == 2 then sw.SlashAccent else sw.SlashColor
			ring.Part.Color = col
			ring.Part.Size = Vector3.new(2, 0.25, 2)
			ring.Part.CFrame = CFrame.new(position) * CFrame.Angles(math.rad((w - 1) * 28), 0, math.rad((w - 1) * 22))
			ring.Part.Transparency = 0.12
			ring.DecalTop.Color3 = col
			ring.DecalTop.Transparency = 0
			ring.DecalBot.Color3 = col
			ring.DecalBot.Transparency = 0
			ring.Part.Parent = activeParent
			local dur = 0.44 + w * 0.08
			TweenService:Create(ring.Part, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(16 + w * 5.5, 0.08, 16 + w * 5.5),
				Transparency = 1,
			}):Play()
			TweenService:Create(ring.DecalTop, TweenInfo.new(dur), { Transparency = 1 }):Play()
			TweenService:Create(ring.DecalBot, TweenInfo.new(dur), { Transparency = 1 }):Play()
			task.delay(dur + 0.06, function()
				releaseShockwave(ring)
			end)
		end
		if not isReduced then
			self:PlayImpactScreenFlash(Color3.fromRGB(240, 210, 255), 0.22)
		end
	elseif killStyle == "VoidImplosion" and not isReduced then
		self:PlayVoidVignettePulse(1.0)
	elseif killStyle == "VoltFlash" and not isReduced then
		self:PlayImpactScreenFlash(Color3.fromRGB(255, 250, 180), 0.30)
	end

	task.delay(0.85, function()
		for _, p in pieces do
			releaseCubePart(p)
		end
	end)
end

-- -----------------------------------------------------------------------------
-- 4. WEAPON SHOP 3D PEDESTAL PREVIEW
-- -----------------------------------------------------------------------------
function VFXController:PlayShopPedestalPreview(
	wm: WorldModel,
	sw: WeaponsConfig.WeaponConfig,
	swingSign: number,
	isReduced: boolean?
)
	if not wm.Parent then
		return
	end
	local vfx = sw.Vfx
	local effectId = getEffectId(sw)
	local c1 = if vfx then vfx.Color else sw.SlashColor
	local c2 = if vfx then vfx.Color2 else sw.SlashAccent
	local c3 = if vfx and vfx.Color3Accent then vfx.Color3Accent else c2
	local tier = getPowerTier(sw)
	local arcScale = if vfx then vfx.Arc.Scale else (0.92 + tier * 0.14)
	local fadeDur = math.max(0.55, (if vfx then vfx.Arc.FadeDuration else 0.24) + 0.36)
	local segCount = if isReduced then 6 else math.max(7, if vfx then vfx.Arc.SegmentCount else (6 + tier))
	local sparkCount = math.clamp(if vfx then vfx.Impact.SparkCount else (12 + sw.Order * 2), 12, 30)

	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "PedestalSlashFX"
	fxFolder.Parent = wm

	local isSeraph = effectId == "SeraphLight"
	local radius = 1.95 + tier * 0.12
	local tiltRad = math.rad(28 * swingSign)

	local function makeLocalPart(
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		mat: Enum.Material?,
		tr: number?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or Enum.Material.Neon
		p.Transparency = tr or 0.04
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = cf
		p.Parent = fxFolder
		return p
	end

	-- 1. Crescent Arc Segments (Void Reaper = pitch-black core + glowing hot-pink rim; Seraph = gold rim)
	for i = 1, segCount do
		local t = (i - 1) / math.max(1, segCount - 1)
		local ang = math.rad(-76 + t * 152)
		local thick = math.sin(t * math.pi)
		local col = if isSeraph
			then c1:Lerp(c2, math.abs(2 * t - 1))
			elseif effectId == "VoidTear" then Color3.fromRGB(10, 4, 18)
			else c1:Lerp(c2, math.abs(t - 0.5) * 1.35)

		local waveOff = if effectId == "RimeCross" then math.sin(t * math.pi * 4) * 0.22 else 0
		local localPos =
			Vector3.new(math.sin(ang) * radius, math.cos(ang) * radius * 0.45 + waveOff, math.cos(ang) * 0.85)
		local startCF = CFrame.Angles(0, 0, tiltRad)
			* CFrame.new(localPos * 0.72)
			* CFrame.Angles(0, -ang, math.rad(12))
		local endCF = CFrame.Angles(0, 0, tiltRad) * CFrame.new(localPos * 1.28) * CFrame.Angles(0, -ang, math.rad(12))

		local seg = makeLocalPart(
			`Arc_{i}`,
			Vector3.new(0.45 + thick * 0.52 * arcScale, 0.14 + tier * 0.02, 0.62 * arcScale),
			startCF,
			col,
			if effectId == "VoidTear" then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			0.02
		)
		TweenService:Create(seg, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = endCF,
			Size = Vector3.new(seg.Size.X * 1.32, 0.04, seg.Size.Z * 0.28),
			Transparency = 1,
		}):Play()

		if effectId == "VoidTear" then
			-- Glowing hot-pink outer rim on pedestal!
			local rimPos = Vector3.new(
				math.sin(ang) * (radius + 0.36),
				math.cos(ang) * (radius + 0.36) * 0.45,
				math.cos(ang) * 0.88
			)
			local rim = makeLocalPart(
				`VoidRim_{i}`,
				Vector3.new(0.55 + thick * 0.48 * arcScale, 0.18, 0.24),
				CFrame.Angles(0, 0, tiltRad) * CFrame.new(rimPos * 0.75) * CFrame.Angles(0, -ang, math.rad(12)),
				c2,
				Enum.Material.Neon,
				0
			)
			TweenService:Create(rim, TweenInfo.new(fadeDur + 0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.Angles(0, 0, tiltRad)
					* CFrame.new(rimPos * 1.32)
					* CFrame.Angles(0, -ang, math.rad(12)),
				Transparency = 1,
			}):Play()
		end
	end

	-- 2. Unique Signature 3D Preview Elements per Weapon!
	drawPattern(
		fxFolder,
		nil,
		effectId,
		CFrame.new(0, 0, 0.48) * CFrame.Angles(0, 0, tiltRad * 0.5),
		0.91,
		fadeDur + 0.12,
		c1,
		c2,
		c3
	)
	if effectId == "IronSparks" then
		-- Hot glowing metallic ricochet spark needles falling downward
		for s = 1, 14 do
			local a = (s / 14) * math.pi * 2
			local sp = makeLocalPart(
				`MetalSpark_{s}`,
				Vector3.new(0.08, 0.08, 0.65),
				CFrame.new(0, 0.2, 0.3) * CFrame.Angles(0, a, 0),
				if s % 2 == 0 then c3 else Color3.new(1, 1, 1),
				Enum.Material.Neon,
				0
			)
			local dest = Vector3.new(math.cos(a) * 2.5, 0.6 - (s % 4) * 0.65, math.sin(a) * 1.4 + 0.4)
			TweenService:Create(sp, TweenInfo.new(fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.lookAt(dest, dest + Vector3.new(math.cos(a), -0.8, math.sin(a))),
				Size = Vector3.new(0.03, 0.03, 0.14),
				Transparency = 1,
			}):Play()
		end
	elseif effectId == "GaleWind" then
		-- Spiraling cyan wind-swirl helices climbing up the pedestal!
		for h = 1, 14 do
			local t = h / 14
			local a = t * math.pi * 4 * swingSign
			local r = 1.2 + t * 1.1
			local y = -1.4 + t * 3.1
			local ribbon = makeLocalPart(
				`WindHelix_{h}`,
				Vector3.new(0.75, 0.10, 0.18),
				CFrame.new(math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, -a, math.rad(16 * swingSign)),
				if h % 2 == 0 then c2 else c1,
				Enum.Material.Neon,
				0.18
			)
			local a2 = a + 1.2 * swingSign
			TweenService
				:Create(ribbon, TweenInfo.new(fadeDur + 0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(math.cos(a2) * (r * 1.35), y + 0.85, math.sin(a2) * (r * 1.35))
						* CFrame.Angles(0, -a2, 0),
					Transparency = 1,
				})
				:Play()
		end
	elseif effectId == "SunfireFlame" then
		-- Rising orange-gold flame tongues & buoyant glowing embers!
		for f = 1, 16 do
			local a = (f / 16) * math.pi * 2
			local r = 0.6 + (f % 3) * 0.55
			local ember = makeLocalPart(
				`FlameEmber_{f}`,
				Vector3.new(0.24, 0.58, 0.24),
				CFrame.new(math.cos(a) * r, -1.3 + (f % 4) * 0.3, math.sin(a) * r),
				if f % 3 == 0 then c2 elseif f % 2 == 0 then c1 else c3,
				Enum.Material.Neon,
				0.04
			)
			TweenService
				:Create(ember, TweenInfo.new(fadeDur + 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(math.cos(a) * (r * 1.25), 1.9 + (f % 3) * 0.6, math.sin(a) * (r * 1.25))
						* CFrame.Angles(2, 3, 1),
					Size = Vector3.new(0.05, 0.1, 0.05),
					Transparency = 1,
				})
				:Play()
		end
	elseif effectId == "FrostShard" then
		-- Jagged flying ice crystal shards + expanding frosty mist balls around pedestal base!
		for sh = 1, 12 do
			local a = (sh / 12) * math.pi * 2
			local dir = Vector3.new(math.cos(a), ((sh % 3) - 1) * 0.35, math.sin(a) * 0.6).Unit
			local shard = makeLocalPart(
				`IceShard_{sh}`,
				Vector3.new(0.18, 0.18, 0.95),
				CFrame.lookAt(Vector3.new(0, 0, 0.3), dir),
				if sh % 2 == 0 then c2 else c1,
				if sh % 3 == 0 then Enum.Material.Ice else Enum.Material.Neon,
				0.05
			)
			local dest = dir * (2.2 + (sh % 3) * 0.45)
			TweenService
				:Create(shard, TweenInfo.new(fadeDur + 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.lookAt(dest, dest + dir),
					Size = Vector3.new(0.05, 0.05, 0.2),
					Transparency = 1,
				})
				:Play()
		end
		for m = 1, 8 do
			local a = (m / 8) * math.pi * 2
			local mist = makeLocalPart(
				`FrostMist_{m}`,
				Vector3.new(0.65, 0.45, 0.65),
				CFrame.new(math.cos(a) * 0.8, -1.4, math.sin(a) * 0.8),
				Color3.fromRGB(220, 248, 255),
				Enum.Material.SmoothPlastic,
				0.34
			)
			mist.Shape = Enum.PartType.Ball
			TweenService:Create(mist, TweenInfo.new(fadeDur + 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(math.cos(a) * 2.4, -0.8, math.sin(a) * 2.4),
				Size = Vector3.new(1.5, 0.9, 1.5),
				Transparency = 1,
			}):Play()
		end
	elseif effectId == "RimeCross" then
		-- Ice chips fly out from the crossing blades.
		for lf = 1, 16 do
			local a = (lf / 16) * math.pi * 2
			local leaf = makeLocalPart(
				`ShopRime_{lf}`,
				Vector3.new(0.087, 0.07, 0.48),
				CFrame.new(math.cos(a) * 0.6, -0.4 + (lf % 5) * 0.35, 0.3) * CFrame.Angles(lf, a, 0.5),
				if lf % 3 == 0 then c2 elseif lf % 2 == 0 then c1 else c3,
				if lf % 2 == 0 then Enum.Material.Neon else Enum.Material.Plastic,
				0.02
			)
			local dest = Vector3.new(math.cos(a + 0.8) * 2.5, (lf % 5) * 0.55 - 0.6, math.sin(a + 0.8) * 1.4 + 0.5)
			TweenService:Create(leaf, TweenInfo.new(fadeDur + 0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(dest) * CFrame.Angles(5, 7, 4),
				Size = Vector3.new(0.08, 0.03, 0.12),
				Transparency = 1,
			}):Play()
		end
	elseif effectId == "VoltageBolt" then
		-- Zigzag yellow lightning arcs crackling across the weapon + bright center flash orb!
		spawnLightningBolt(
			fxFolder,
			Vector3.new(-2.4, 1.4, 0.5),
			Vector3.new(2.4, -1.2, 0.5),
			6,
			0.45,
			0.14,
			c1,
			fadeDur,
			nil
		)
		spawnLightningBolt(
			fxFolder,
			Vector3.new(-2.1, -1.3, 0.6),
			Vector3.new(2.2, 1.5, 0.6),
			6,
			0.45,
			0.11,
			c2,
			fadeDur,
			nil
		)
		spawnLightningBolt(
			fxFolder,
			Vector3.new(0, 2.2, 0.4),
			Vector3.new(0.2, -1.6, 0.4),
			5,
			0.42,
			0.12,
			c3,
			fadeDur,
			nil
		)
		local orb = makeLocalPart(
			"VoltFlashOrb",
			Vector3.new(1.2, 1.2, 1.2),
			CFrame.new(0, 0.1, 0.6),
			Color3.fromRGB(255, 252, 200),
			Enum.Material.Neon,
			0.1
		)
		orb.Shape = Enum.PartType.Ball
		TweenService:Create(orb, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(3.6, 3.6, 3.6),
			Transparency = 1,
		}):Play()
	elseif effectId == "VoidTear" then
		-- Billowing dark purple/black smoke spheres + pink sparks + subtle local vignette pulse!
		for sm = 1, 10 do
			local a = (sm / 10) * math.pi * 2
			local smoke = makeLocalPart(
				`VoidSmoke_{sm}`,
				Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(math.cos(a) * 0.7, math.sin(a) * 0.7, 0.2),
				if sm % 2 == 0 then Color3.fromRGB(16, 4, 28) else c3,
				Enum.Material.SmoothPlastic,
				0.2
			)
			smoke.Shape = Enum.PartType.Ball
			TweenService
				:Create(smoke, TweenInfo.new(fadeDur + 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(math.cos(a) * 2.4, math.sin(a) * 2.0, 0.4),
					Size = Vector3.new(1.5, 1.5, 1.5),
					Transparency = 1,
				})
				:Play()
		end
		if not isReduced then
			self:PlayVoidVignettePulse(0.55)
		end
	elseif effectId == "PhoenixFeather" then
		-- Fluttering red-orange glowing feathers + fiery kill-burst plume preview!
		for fe = 1, 18 do
			local a = (fe / 18) * math.pi * 2
			local feather = makeLocalPart(
				`ShopFeather_{fe}`,
				Vector3.new(0.28, 0.06, 0.92),
				CFrame.new(0, -0.2, 0.4) * CFrame.Angles(fe, a, 0.4),
				if fe % 3 == 0 then c2 elseif fe % 2 == 0 then c1 else c3,
				Enum.Material.Neon,
				0.02
			)
			local dest = Vector3.new(math.cos(a) * 2.6, 0.6 + math.sin(a) * 2.0, 0.7)
			TweenService
				:Create(feather, TweenInfo.new(fadeDur + 0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(dest) * CFrame.Angles(4, 6, 3),
					Size = Vector3.new(0.06, 0.03, 0.18),
					Transparency = 1,
				})
				:Play()
		end
	elseif effectId == "SeraphLight" then
		-- Gold spangles on the pedestal.
		for sp = 1, sparkCount do
			local a = (sp / sparkCount) * math.pi * 2
			local star = makeLocalPart(
				`SeraphStar_{sp}`,
				Vector3.new(0.28, 0.28, 0.28),
				CFrame.new(0, 0, 0.5) * CFrame.Angles(math.rad(45), math.rad(45), 0),
				if sp % 3 == 0 then c2 else c3,
				Enum.Material.Neon,
				0
			)
			local rOut = 1.9 + (sp % 3) * 0.65
			TweenService:Create(star, TweenInfo.new(fadeDur + 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(math.cos(a) * rOut, math.sin(a) * rOut * 0.82, 0.7) * CFrame.Angles(4, 5, 3),
				Size = Vector3.new(0.04, 0.04, 0.04),
				Transparency = 1,
			}):Play()
		end
	end

	-- 3. Pedestal Shockwave Ring(s) (Seraph gets three rings)
	local ringCount = if effectId == "SeraphLight" then 3 elseif tier >= 5 then 2 else 1
	local seraphColors = {
		c1,
		c2,
		c3,
	}
	for r = 1, ringCount do
		local ring = makeLocalPart(
			`PedestalShockwave_{r}`,
			Vector3.new(0.75 + (r - 1) * 0.35, 0.11, 0.75 + (r - 1) * 0.35),
			CFrame.new(0, -1.75 + (r - 1) * 0.18, 0),
			if effectId == "SeraphLight"
				then seraphColors[r]
				elseif effectId == "VoidTear" then (if r == 1 then c2 else c3)
				elseif r == 1 then c1
				else c2,
			Enum.Material.Neon,
			0.12
		)
		local cyl = Instance.new("CylinderMesh")
		cyl.Parent = ring
		local endR = 3.8 + tier * 0.38 + (r - 1) * 1.05
		TweenService:Create(ring, TweenInfo.new(fadeDur + r * 0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(endR, 0.04, endR),
			Transparency = 1,
		}):Play()
	end

	task.delay(fadeDur + 0.30, function()
		if fxFolder.Parent then
			fxFolder:Destroy()
		end
	end)
end

-- -----------------------------------------------------------------------------
-- 5. BLADE IDLE GLOW & AMBIENT AURA (Delegated to modular WeaponAuraController)
-- -----------------------------------------------------------------------------
function VFXController:ApplyWeaponIdleGlow(character: Model?, _isReduced: boolean?)
	WeaponAuraController:RefreshCharacter(character)
end

function VFXController:Init()
	-- Pre-warm VFX pools so first combat swings incur zero allocation spikes
	for _ = 1, 6 do
		releaseSlashPlate(createPooledSlashPlate())
		releaseSparkAnchor(createPooledSparkAnchor())
		releaseShockwave(createPooledShockwave())
		releaseHighlight(acquireHighlight())
	end
	for _ = 1, 32 do
		releaseCubePart(acquireCubePart())
	end

	-- Guarantee Bloom + crisp ColorCorrection exist in Lighting so Neon weapon glow pops without washing out snow
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "SoftBloom"
		bloom.Parent = Lighting
	end
	if bloom then
		bloom.Intensity = 0.34
		bloom.Size = 24
		bloom.Threshold = 1.7
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "VibrantCartoon"
		cc.Saturation = 0.16
		cc.Contrast = 0.14
		cc.Brightness = -0.02
		cc.Parent = Lighting
	end

	-- Ambient winter snow emitter following the camera (intensifies during Blizzard!)
	local anchor = makeVfxPart("WinterSnowBox", Vector3.new(90, 2, 90), CFrame.new(0, 40, 0), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	snowAnchor = anchor
	maid:GiveTask(anchor)

	local snow = Instance.new("ParticleEmitter")
	snow.Name = "WinterSnow"
	snow.Texture = AssetsConfig.VFX.Sparkle
	snow.Color = ColorSequence.new(Color3.fromRGB(245, 252, 255))
	snow.Size = NumberSequence.new(0.28, 0.45)
	snow.Lifetime = NumberRange.new(3.5, 5.5)
	snow.Rate = if touchBudget then 10 else 28
	snow.Speed = NumberRange.new(7, 13)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(18, 18)
	snow.RotSpeed = NumberRange.new(-40, 40)
	snow.Parent = anchor

	local otherSwingIndex = 0
	local reg = RemotesRegistry.Get()
	maid:Connect(reg.Unreliable.WorldVFX.OnClientEvent, function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.Position) ~= "Vector3" then
			return
		end
		if payload.OriginUserId == localPlayer.UserId then
			return -- Local player already played instant full client-side VFX
		end
		-- Only cull distant spectator swings. Keep summons and monster outcomes visible.
		if touchBudget and (payload.Kind == "DummyHit" or payload.Kind == "SlashImpact") then
			local camera = Workspace.CurrentCamera
			if camera and (camera.CFrame.Position - payload.Position).Magnitude > 60 then
				return
			end
		end
		local col = if typeof(payload.Color) == "Color3" then payload.Color else Color3.fromRGB(110, 232, 255)
		local swCfg = if typeof(payload.WeaponId) == "string"
			then WeaponsConfig.GetOrDefault(payload.WeaponId)
			else WeaponsConfig.GetOrDefault(WeaponsConfig.DefaultWeaponId)

		-- Reduced weapon VFX for other players' swings/impacts + brief aura surge
		if payload.Kind == "DummyHit" then
			otherSwingIndex += 1
			local originCF = if typeof(payload.OriginCF) == "CFrame"
				then payload.OriginCF :: CFrame
				else CFrame.new(payload.Position)
			self:SpawnWeaponSlash(originCF, swCfg, otherSwingIndex, 0.85, true)
			self:SpawnWeaponImpact(nil, payload.Position, swCfg, true)
			if typeof(payload.OriginUserId) == "number" then
				local originPlr = Players:GetPlayerByUserId(payload.OriginUserId)
				if originPlr and originPlr.Character then
					WeaponAuraController:SetSwinging(originPlr.Character, true, 0.3)
				end
			end
		elseif payload.Kind == "SlashImpact" then
			otherSwingIndex += 1
			self:SpawnWeaponSlash(CFrame.new(payload.Position), swCfg, otherSwingIndex, 1.0, true, true)
			self:SpawnWeaponImpact(nil, payload.Position, swCfg, true)
			if typeof(payload.OriginUserId) == "number" then
				local originPlr = Players:GetPlayerByUserId(payload.OriginUserId)
				if originPlr and originPlr.Character then
					WeaponAuraController:SetSwinging(originPlr.Character, true, 0.35)
				end
			end
		elseif payload.Kind == "MonsterDissolve" then
			self:ExplodeVoxelMonster(payload.Position, col, Color3.new(1, 1, 1), 1.1)
			self:SpawnWeaponKillBurst(payload.Position, swCfg, true)
		elseif payload.Kind == "PlatformSummon" then
			self:SpawnDustRockBurst(payload.Position, 1.3)
		end
	end)
end

function VFXController:Start()
	require(script.Parent.Parent.Modules.VFX.MysteryAura).start(maid, touchBudget)
	require(script.Parent.Parent.Modules.VFX.SpawnGate).start(maid, touchBudget)
	ensureScreenOverlays()

	-- Blizzard dense snow is owned by BlizzardController; keep ambient winter snow gentle here.

	-- Camera shake + snow follow loop
	maid:Connect(RunService.RenderStepped, function(dt: number)
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		if snowAnchor then
			snowAnchor.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 32, 0))
		end
		if shakeDuration > 0 and shakeElapsed < shakeDuration then
			shakeElapsed += dt
			local decay = 1 - math.clamp(shakeElapsed / shakeDuration, 0, 1)
			local mag = shakeAmp * decay * decay
			local offset = Vector3.new((rng:NextNumber() - 0.5) * 2 * mag, (rng:NextNumber() - 0.5) * 2 * mag, 0)
			cam.CFrame = cam.CFrame * CFrame.new(offset)
			if shakeElapsed >= shakeDuration then
				shakeAmp = 0
				shakeDuration = 0
			end
		end
	end)
end

return VFXController
