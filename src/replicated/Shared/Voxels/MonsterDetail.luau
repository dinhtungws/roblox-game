--!strict
-- Reuse a small number of full-resolution textures across species in camera range.
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Run = game:GetService("RunService")
local folder = script.Parent:WaitForChild("MonsterHD")
local SIDE = 768
local SIZE = Vector2.new(SIDE, SIDE)
-- Reserve enough for the renderer's staging copy and other game images.
local LIMIT = 3

type Actor = {
	key: string,
	parts: { [string]: MeshPart },
	base: EditableImage,
	current: EditableImage?,
}
type Slot = { key: string, image: EditableImage }
local actors: { [Model]: Actor } = {}
local slots: { Slot } = {}
local resident: { [string]: EditableImage } = {}
local rejected: { [string]: boolean } = {}
local retryAt = 0
local Detail = {}

local function apply(model: Model, actor: Actor, image: EditableImage?)
	if actor.current == image then
		return
	end
	local content = Content.fromObject(image or actor.base)
	for _, part in actor.parts do
		if part.Parent then
			part.TextureContent = content
		end
	end
	actor.current = image
	model:SetAttribute("TextureSide", (image or actor.base).Size.X)
end

local function pixels(key: string): buffer
	local module = folder:FindFirstChild(key)
	assert(module and module:IsA("ModuleScript"), "Missing monster detail")
	local data = Encoding:Base64Decode(buffer.fromstring(require(module)))
	local raw = Encoding:DecompressBuffer(data, Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(raw) == SIDE * SIDE * 4, "Invalid monster texture")
	return raw
end

local function promote(key: string, wanted: { [string]: boolean })
	local replace: number? = nil
	for i, candidate in slots do
		if not wanted[candidate.key] then
			replace = i
			break
		end
	end
	if not replace and (#slots >= LIMIT or os.clock() < retryAt) then
		return
	end
	local ok, raw = pcall(pixels, key)
	if not ok then
		rejected[key] = true
		warn("Detail texture unavailable", key, raw)
		return
	end
	-- Bind each upload to a new image. Rewriting a previously displayed image
	-- can leave black surfaces when the renderer has released the last copy.
	if replace then
		local slot = table.remove(slots, replace)
		resident[slot.key] = nil
		for model, actor in actors do
			if actor.current == slot.image then
				apply(model, actor, nil)
			end
		end
		slot.image:Destroy()
	end
	local image = Assets:CreateEditableImage({ Size = SIZE })
	if not image then
		retryAt = os.clock() + 15
		return
	end
	image:WritePixelsBuffer(Vector2.zero, SIZE, raw)
	table.insert(slots, { key = key, image = image })
	resident[key] = image
	for model, actor in actors do
		if actor.key == key then
			apply(model, actor, image)
		end
	end
end

local function refresh()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local scores: { [string]: number } = {}
	local order: { string } = {}
	for model, actor in actors do
		local body = actor.parts.Body
		if not model.Parent or not body.Parent then
			continue
		end
		local weight = 0
		if model:IsDescendantOf(workspace) then
			local projected, visible = camera:WorldToViewportPoint(body.Position)
			if visible then
				weight = body.Size.Magnitude / math.max(1, projected.Z)
			end
		else
			local viewport = model:FindFirstAncestorWhichIsA("ViewportFrame")
			if viewport and viewport.Visible and viewport.AbsoluteSize.Y >= 180 then
				weight = viewport.AbsoluteSize.Y / camera.ViewportSize.Y
			end
		end
		if weight < 0.035 or rejected[actor.key] then
			continue
		end
		if resident[actor.key] then
			weight *= 1.15
		end
		if not scores[actor.key] then
			table.insert(order, actor.key)
		end
		scores[actor.key] = math.max(scores[actor.key] or 0, weight)
	end
	table.sort(order, function(a, b)
		return scores[a] > scores[b]
	end)
	local wanted: { [string]: boolean } = {}
	local nextKey: string? = nil
	local capacity = if os.clock() < retryAt then #slots else LIMIT
	for i = 1, math.min(#order, capacity) do
		local key = order[i]
		wanted[key] = true
		if not resident[key] and not nextKey then
			nextKey = key
		end
	end
	if nextKey then
		promote(nextKey, wanted)
	end
end

function Detail.track(model: Model, key: string, parts: { [string]: MeshPart }, base: EditableImage)
	local actor: Actor = { key = key, parts = parts, base = base, current = nil }
	actors[model] = actor
	model:SetAttribute("TextureSide", base.Size.X)
	apply(model, actor, resident[key])
	model.Destroying:Once(function()
		actors[model] = nil
	end)
end

if Run:IsClient() then
	local elapsed = 0
	Run.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.15 then
			elapsed = 0
			refresh()
		end
	end)
end
return Detail
