--!strict

-- Centralized Asset IDs registry (see ASSETS.md for full catalog & dimensions).
-- All Gemini PNGs were background-removed via tools/process_gemini_assets.py and uploaded to Roblox.

local Assets = {
	-- Optional R15 Animations (leave "" for procedural Motor6D/AnimationConstraint fallback)
	Animations = {
		TrainingSlashAnim = "", -- Needs marker: "Hit"
		HuntSlashAnim = "", -- Needs markers: "Hit", "Kill"
		HuntFallAnim = "",
		HuntLandAnim = "",
	},

	-- UI Icons & Gemini Sprites (transparent PNGs uploaded to Roblox)
	Icons = {
		-- Biome tab thumbnails & framed island cards (Monster Index)
		biome_starter_meadow = "rbxassetid://75571491263012",
		biome_desert_canyon = "rbxassetid://106734720103016",
		biome_snow_peak = "rbxassetid://117314733046259",
		biome_robot_city = "rbxassetid://123667263270630",
		biome_alien_planet = "rbxassetid://87596686284617",
		biome_card_starter_meadow = "rbxassetid://123541438641943",
		biome_card_desert_canyon = "rbxassetid://102569184141338",
		biome_card_snow_peak = "rbxassetid://100607268591679",
		biome_card_robot_city = "rbxassetid://82798213479907",
		biome_card_alien_planet = "rbxassetid://71158495418991",

		-- Common UI controls & festive shop value ribbons
		lock_white = "rbxassetid://106115978128309",
		close_red = "rbxassetid://79145120373752",
		btn_plus_green = "rbxassetid://91673712823260",
		ribbon_good_value = "rbxassetid://89229128115790",
		ribbon_great_value = "rbxassetid://76483406403288",
		ribbon_most_value = "rbxassetid://110992777385218",

		-- Dice tier icons (Normal / Gold / Rainbow / Void / Glitch)
		dice_normal = "rbxassetid://88400574962411",
		dice_gold_v2 = "rbxassetid://132322059143350",
		dice_rainbow_v2 = "rbxassetid://101317113130669",
		dice_void = "rbxassetid://117359972228571",
		dice_glitch = "rbxassetid://125765129330325",

		-- Mutation shield icons (Silver / Gold / Rainbow / Ruby)
		mut_silver = "rbxassetid://84140531485851",
		mut_gold = "rbxassetid://128832756416322",
		mut_rainbow = "rbxassetid://82058725413364",
		mut_ruby = "rbxassetid://82880087781354",

		-- Biome reward trail icons (Leaf / Sand / Ice / Cyber / Cosmic)
		trail_starter_meadow = "rbxassetid://102511616053621",
		trail_desert_canyon = "rbxassetid://111043461232572",
		trail_snow_peak = "rbxassetid://74421019936238",
		trail_robot_city = "rbxassetid://134689333154702",
		trail_alien_planet = "rbxassetid://113810912167706",

		-- Boost chip icons (x2 Money)
		badge_x2_money = "rbxassetid://73425699926556",

		-- Robux Shop artwork & tab icons
		robux_2x_money = "rbxassetid://121387890839900",
		robux_2x_range = "rbxassetid://94988924536955",
		robux_lucky_x5 = "rbxassetid://86640987982839",
		robux_vip_crown = "rbxassetid://95484511666418",
		tab_passes = "rbxassetid://74209790634403",
		tab_boosts = "rbxassetid://73156400801823",
		tab_gems = "rbxassetid://129825616611398",

		-- Stat & currency icons
		coin = "rbxassetid://124322838956364",
		slash = "rbxassetid://119000508762514",
		crosshair = "rbxassetid://124238356960588",
		dice_gold = "rbxassetid://86971046793923",
		dice_rainbow = "rbxassetid://91528289648394",
		gems = "rbxassetid://87267107161600",
		boost_2x_money = "rbxassetid://93505861474314",
		boost_2x_train = "rbxassetid://126515413743367",

		-- HUD & Mode icons (paste uploaded rbxassetid:// IDs from assets/textures/forgegui/ here)
		deal = "",
		shop = "rbxassetid://122696764153232", -- Generated via ForgeGUI: assets/textures/forgegui/icon_shop.png
		weapon_shop_tp = "rbxassetid://119000508762514", -- Weapon Shop quick-teleport icon (replace when ForgeGUI credits refill)
		sell_monsters = "rbxassetid://121387890839900", -- Monster Buyer NPC / Sell Monsters icon (replace when ForgeGUI credits refill)
		sell_coins = "rbxassetid://124322838956364", -- Sell Monsters cash/coins badge icon
		index = "rbxassetid://123541438641943", -- Monster Index icon
		settings = "",
		lucky_hunt = "rbxassetid://86640987982839",
		event_pass = "rbxassetid://74209790634403",
		monsters = "",
		range_power = "rbxassetid://124238356960588",
		cash = "rbxassetid://124322838956364",
		equip_best = "",
		blizzard = "rbxassetid://117314733046259",
		-- Optional Weapon Rarity Emblems (paste uploaded rbxassetid:// IDs when generated)
		rarity_common = "",
		rarity_uncommon = "",
		rarity_rare = "",
		rarity_epic = "",
		rarity_legendary = "",
		rarity_mythic = "",
		rarity_secret = "",
	},

	-- VFX Textures (512x512 transparent PNGs uploaded to Roblox + built-in fallbacks)
	VFX = {
		Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
		Smoke = "rbxasset://textures/particles/smoke_main.dds",
		Fire = "rbxasset://textures/particles/fire_main.dds",
		SlashArc = "rbxassetid://94745927456478",
		SparkStreak = "rbxassetid://84604931062119",
		SoftGlow = "rbxassetid://127870086862071",
		TrailRibbon = "rbxassetid://90752382967234",
		ShockwaveRing = "rbxassetid://139058889327790",
		-- Gemini themed slash badges (background removed)
		SlashBadgeWhite = "rbxassetid://97755494105676",
		SlashBadgeLeaf = "rbxassetid://82059741926454",
		SlashBadgeWind = "rbxassetid://129691982259912",
		SlashBadgeFire = "rbxassetid://89909491601717",
		SlashBadgeIce = "rbxassetid://138500396690907",
		SlashBadgeVoid = "rbxassetid://120489045321151",
		SlashBadgeLightning = "rbxassetid://108955468305475",
		SlashBadgeRainbow = "rbxassetid://114831121576887",
		-- Legacy aliases
		SlashArcWhite = "rbxassetid://94745927456478",
		SlashArcCyan = "rbxassetid://94745927456478",
		SlashArcFire = "rbxassetid://94745927456478",
		SlashArcVoid = "rbxassetid://94745927456478",
		SlashArcGold = "rbxassetid://94745927456478",
		SlashArcRainbow = "rbxassetid://94745927456478",
	},

	-- Audio SFX (AudioPlayer.Asset — built-in Roblox defaults included)
	Sounds = {
		UIClick = { Asset = "rbxasset://sounds/clickfast.wav", Volume = 0.55, Speed = 1.15 },
		UIHover = { Asset = "rbxasset://sounds/clickfast.wav", Volume = 0.22, Speed = 1.55 },
		CashRegister = { Asset = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.65, Speed = 1.2 },
		ErrorBuzz = { Asset = "rbxasset://sounds/uuhhh.mp3", Volume = 0.45, Speed = 1.35 },
		WeaponSlash = { Asset = "rbxasset://sounds/swordslash.wav", Volume = 0.72, Speed = 1.05 },
		WeaponEquip = { Asset = "rbxasset://sounds/unsheath.wav", Volume = 0.55, Speed = 1.05 },
		DummyHit = { Asset = "rbxasset://sounds/swordlunge.wav", Volume = 0.62, Speed = 1.22 },
		LandRumble = { Asset = "rbxasset://sounds/collide.wav", Volume = 0.85, Speed = 0.55 },
		WindWhoosh = { Asset = "rbxasset://sounds/Rocket whoosh 01.wav", Volume = 0.48, Speed = 0.9 },
		HeroLand = { Asset = "rbxasset://sounds/bass.wav", Volume = 0.9, Speed = 0.75 },
		KillBurst = { Asset = "rbxasset://sounds/splat.wav", Volume = 0.65, Speed = 1.35 },
		DiceRoll = { Asset = "rbxasset://sounds/clickfast.wav", Volume = 0.65, Speed = 1.4 },
		EggCrack = { Asset = "rbxasset://sounds/snap.wav", Volume = 0.8, Speed = 0.95 },
		RewardFanfare = { Asset = "rbxasset://sounds/victory.wav", Volume = 0.75, Speed = 1.05 },
	},
}

-- 4x4 transparent atlas, packed by tools/pack_cartoon_icons.py.
-- Keep the standalone IDs above for world decals and non-atlas artwork.
Assets.IconAtlas = "rbxassetid://119737547062073"
local cells: { [string]: number } = {
	home = 0,
	shop = 1,
	weapon_shop_tp = 2,
	slash = 2,
	index = 3,
	settings = 4,
	deal = 5,
	event_pass = 6,
	lucky_hunt = 7,
	monsters = 8,
	cash = 9,
	frost_gem = 10,
	range_power = 11,
	crosshair = 11,
	blizzard = 12,
	power = 13,
	capture_egg = 14,
	coin = 15,
	sell_coins = 15,
}

-- Keep existing icons until the matching Asset Manager image is available.
local diceImages: { [string]: string } = {
	dice_normal = "rbxgameasset://Images/NormalIcon",
	dice_gold_v2 = "rbxgameasset://Images/GoldIcon",
	dice_rainbow_v2 = "rbxgameasset://Images/RainbowIcon",
}
local ready: { [string]: boolean } = {}
if game.GameId ~= 0 and game:GetService("RunService"):IsClient() then
	task.spawn(function()
		for key, url in diceImages do
			local ok = pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ url }, function(_, status)
					ready[key] = status == Enum.AssetFetchStatus.Success
				end)
			end)
			if not ok then
				ready[key] = false
			end
		end
	end)
end

function Assets.IconId(key: string): string
	if ready[key] then
		return diceImages[key]
	end
	return if cells[key] then Assets.IconAtlas else (Assets.Icons :: { [string]: string })[key] or ""
end

function Assets.SetIcon(image: ImageLabel, key: string)
	local cell = cells[key]
	image.ImageRectSize = if cell then Vector2.new(256, 256) else Vector2.zero
	image.ImageRectOffset = if cell then Vector2.new(cell % 4, math.floor(cell / 4)) * 256 else Vector2.zero
	image.Image = Assets.IconId(key)
end

return Assets
