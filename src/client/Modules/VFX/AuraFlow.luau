--!strict
local Assets = game:GetService("AssetService")
local viewer = game:GetService("Players").LocalPlayer
local Encoding = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Profiles = require(ReplicatedStorage.Config.WeaponAuras)
local Maid = require(ReplicatedStorage.Shared.Maid)
local sheets = script.Parent.AuraFlowArt
local Flow = {}
type Texture = { image: EditableImage, fps: number, users: number }
local cache: { [string]: Texture } = {}
local retry: { [string]: number } = {}
local function acquire(id: string): Texture?
	local existing = cache[id]
	if existing then
		existing.users += 1
		return existing
	end
	local module = sheets:FindFirstChild(id)
	if not module or not module:IsA("ModuleScript") or (retry[id] or 0) > os.clock() then
		return nil
	end
	local image: EditableImage? = nil
	local ok, texture = pcall(function(): Texture?
		local spec = require(module)
		local size = Vector2.new(384, 384)
		local img = Assets:CreateEditableImage({ Size = size })
		if not img then
			return nil
		end
		image = img
		local raw = Encoding:DecompressBuffer(
			Encoding:Base64Decode(buffer.fromstring(spec.data)),
			Enum.CompressionAlgorithm.Zstd
		)
		img:WritePixelsBuffer(Vector2.zero, size, raw)
		return { image = img, fps = spec.fps, users = 1 }
	end)
	if not ok or not texture then
		if image then
			image:Destroy()
		end
		retry[id] = os.clock() + 15
		return nil
	end
	cache[id] = texture
	return texture
end
local function release(id: string)
	local texture = cache[id]
	if texture then
		texture.users -= 1
		if texture.users == 0 then
			texture.image:Destroy()
			cache[id] = nil
		end
	end
end

local function face(gui: BillboardGui, texture: Texture): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.ImageContent = Content.fromObject(texture.image)
	label.ImageRectSize = Vector2.new(96, 96)
	label.ImageTransparency = 1
	label.Parent = gui
	return label
end

local function frame(label: ImageLabel, index: number, opacity: number)
	local tile = index % 16
	label.ImageRectOffset = Vector2.new(tile % 4, math.floor(tile / 4)) * 96
	label.ImageTransparency = 1 - opacity
end

-- One body per character even when both grips are equipped.
function Flow.bind(character: Model, owner: boolean, maid: Maid.Maid): (number, Camera) -> ()
	local id = ""
	local gui: BillboardGui? = nil
	local first: ImageLabel? = nil
	local second: ImageLabel? = nil
	local phase = math.random() * 16
	local opacity = 0
	local drift = Vector3.zero
	local elapsed = 0
	local fps = 0
	local function clear()
		if gui then
			gui:Destroy()
			release(id)
		end
		gui, first, second = nil, nil, nil
		id = ""
		opacity = 0
		drift = Vector3.zero
	end
	maid:GiveTask(clear)
	return function(dt: number, cam: Camera)
		if viewer:GetAttribute("HidePlayerAuras") == true then
			if gui then
				clear()
			end
			return
		end
		elapsed += dt
		if (not owner or viewer:GetAttribute("FastMode") == true) and elapsed < 1 / 24 then
			return
		end
		local step = elapsed
		elapsed = 0
		local root = character:FindFirstChild("HumanoidRootPart")
		local blade = character:FindFirstChild("EquippedWeaponModel")
		local weapon = if blade
			then blade:GetAttribute("WeaponId") or character:GetAttribute("EquippedWeaponId")
			else nil
		if not root or not root:IsA("BasePart") or typeof(weapon) ~= "string" or not Profiles.Profiles[weapon] then
			if gui then
				clear()
			end
			return
		end
		local distance = (cam.CFrame.Position - root.Position).Magnitude
		local limit = if owner then 90 else 55
		if distance > limit or distance < 1.5 then
			if gui then
				clear()
			end
			return
		end
		if weapon ~= id or (gui and gui.Parent ~= root) then
			if gui then
				clear()
			end
			local tex = acquire(weapon)
			if not tex then
				return
			end
			id = weapon
			fps = tex.fps
			local board = Instance.new("BillboardGui")
			board.Name = "WeaponFlow"
			board.Adornee = root
			board.AlwaysOnTop = false
			board.LightInfluence = 0
			board.MaxDistance = limit
			board:SetAttribute("WeaponId", weapon)
			first = face(board, tex)
			second = face(board, tex)
			gui = board
			board.Parent = root
		end
		local board, a, b = gui, first, second
		if not board or not a or not b then
			return
		end
		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local speed = velocity.Magnitude
		local motion = math.min(speed / 18, 1)
		local lag = if speed > 0.1 then -velocity.Unit * motion else Vector3.zero
		drift = drift:Lerp(lag, 1 - math.exp(-step * 6))
		local flow = drift.Magnitude
		local profile = Profiles.Profiles[id]
		phase = (phase + step * fps * (0.8 + 0.28 * flow)) % 16
		local angle = phase * math.pi / 8
		local breath = math.sin(angle)
		local width = 5.15 + profile.Radius + 0.14 * breath
		board.Size = UDim2.fromScale(width, 6.35 + 0.26 * breath + 0.38 * flow)
		board.StudsOffsetWorldSpace = drift * 1.12 + Vector3.yAxis * (-0.28 + 0.14 * math.sin(angle - 1))
		board.StudsOffset = Vector3.new(0.09 * math.cos(angle), 0, -0.72)
		local strength = (if owner then 0.76 else 0.54)
			* math.clamp((limit - distance) / 12, 0, 1)
			* math.clamp((distance - 1.5) / 3, 0, 1)
		opacity += (strength - opacity) * (1 - math.exp(-step * 8))
		local index = math.floor(phase)
		local mix = phase - index
		frame(a, index, opacity * (1 - mix))
		frame(b, index + 1, opacity * mix)
	end
end
return Flow
