--!strict

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local RareSpawnBanner = {}
local FONT = Enum.Font.FredokaOne
local PINK = Color3.fromRGB(255, 102, 224)
local PURPLE = Color3.fromRGB(154, 102, 255)
local CYAN = Color3.fromRGB(78, 235, 255)

local function escape(value: string): string
	local escaped = value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return escaped
end

local function gradient(name: string): string
	local letters = {}
	local count = utf8.len(name) or 1
	for first, last in utf8.graphemes(name) do
		local t = #letters / math.max(1, count - 1)
		local color = if t < 0.5 then PINK:Lerp(PURPLE, t * 2) else PURPLE:Lerp(CYAN, t * 2 - 1)
		table.insert(letters, `<font color="#{color:ToHex()}">{escape(name:sub(first, last))}</font>`)
	end
	return table.concat(letters)
end

local function width(text: string): number
	return TextService:GetTextSize(text, 40, FONT, Vector2.new(4096, 100)).X
end

function RareSpawnBanner.Show(parent: Frame, responsive: UIScale, species: string, biome: string)
	local article = if species:match("^[AEIOUaeiou]") then "An" else "A"
	local widest = math.max(width(`{article} {species} is`), width(`spawning in {biome}!`))
	local label = Instance.new("TextLabel")
	label.Name = "RareSpawn"
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.RichText = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = `{article} {gradient(species)} is\nspawning in <font color="#FFDE77">{escape(biome)}</font>!`
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = label

	local function resize()
		local pixels = math.min(40, 40 * parent.AbsoluteSize.X / (widest + 16))
		local size = math.max(1, math.floor(pixels / responsive.Scale))
		label.TextSize = size
		label.Size = UDim2.new(1, 0, 0, math.ceil(size * 2.4))
		stroke.Thickness = math.max(1, size * 0.105)
	end
	label.Size = UDim2.fromScale(1, 0)
	label.Parent = parent
	local boundsChanged = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local scaleChanged = responsive:GetPropertyChangedSignal("Scale"):Connect(resize)
	label.Destroying:Once(function()
		boundsChanged:Disconnect()
		scaleChanged:Disconnect()
	end)
	resize()

	local scale = Instance.new("UIScale")
	scale.Scale = 0.9
	scale.Parent = label
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3.5, function()
		if label.Parent then
			local fade = TweenInfo.new(0.25)
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
			TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
			task.delay(0.25, function()
				label:Destroy()
			end)
		end
	end)
end

return RareSpawnBanner
