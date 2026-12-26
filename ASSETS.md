# Frostblade Wilds — Uploaded PNG Assets (`ASSETS.md`)

All new PNG assets extracted from the Gemini reference sheets in `assets/references/` were processed with `tools/process_gemini_assets.py` (magenta `#FF00FF` chroma-key + border flood-fill background removal, connected-component cleanup, and edge despill), visually verified on a dark checkerboard (`assets/textures/gemini/_contact_sheet_qa.png`), uploaded to Roblox, and wired into `src/replicated/Config/Assets.luau`.

## Prism Armory melee weapons

[ForgeGUI concept sheet](docs/PrismArmory-ForgeGUI.png) · [All 15 weapons](assets/models/weapons/collection.png) · [Studio preview](docs/PrismArmory-Studio.jpg)

ForgeGUI created the style guide and concept sheet. The Blender generator constructs all 15 melee weapons and exports one FBX per inventory key. Rime Fangs uses a mirrored instance for the offhand. The red chain and hook are rigid ornaments. The client builds the glow, embers, trails and attacks at runtime.

The 15 models use local Roblox geometry generated from the same contours as the Blender exports. The game renders the shop previews, held models, particles and trails directly from the Rojo source. The IDs preserve inventory compatibility.

- Run `blender --background --python tools/blender_scripts/gen_weapon_collection.py` to regenerate the models in `assets/models/weapons`, the icons in `assets/textures/weapons` and the shared geometry module.
- The default Backpack shows weapon names. Map each uploaded icon to its matching file stem in `src/replicated/Config/BackpackIcons.luau` to show a portrait instead.
- `WeaponAudio.luau` plays layered Roblox samples. The alternate WAV files in `assets/audio/weapons` and the listening reel in `assets/audio/weapon-preview.wav` are local exports from `python tools/gen_weapon_audio.py`. The optional Recordings table accepts approved audio IDs by weapon key.
- Build the standalone gallery with `rojo build weapon-showcase.project.json -o WeaponShowcase.rbxl`. In Studio, press Play. G switches between the group and individual views. Arrow keys change the selection, Space previews a swing in the individual view and P pauses automatic cycling. The buttons also work on touch screens.
- Run `lune run tools/test_weapons.luau` to verify the assets, progression and migration.

## Cartoon voxel UI atlas

Roblox image `rbxassetid://119737547062073` uses four columns of 256 px tiles. Run `python tools/pack_cartoon_icons.py` with Pillow to rebuild `assets/textures/icons/cartoon_atlas.png` and its individual PNGs from `cartoon_source.png`. Use `Assets.SetIcon(image, key)` for the correct crop. Standalone legacy IDs remain available for world decals.

| Row | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| 1 | home | shop | weapon_shop_tp | index |
| 2 | settings | deal | event_pass | lucky_hunt |
| 3 | animals | cash | frost_gem | range_power |
| 4 | blizzard | power | capture_egg | coin |

## 1. Gemini UI & Biome Icons (Background Removed)

| Asset Name | Size | Local Path | Roblox Asset ID | Used In |
| --- | --- | --- | --- | --- |
| `biome_meadow_thumb` | 160×160 | `assets/textures/gemini/biome_meadow_thumb.png` | `rbxassetid://75571491263012` | Animal Index — Meadow tab |
| `biome_desert_thumb` | 160×160 | `assets/textures/gemini/biome_desert_thumb.png` | `rbxassetid://106734720103016` | Animal Index — Desert tab |
| `biome_snow_thumb` | 160×160 | `assets/textures/gemini/biome_snow_thumb.png` | `rbxassetid://117314733046259` | Animal Index — Snow tab |
| `biome_robot_thumb` | 160×160 | `assets/textures/gemini/biome_robot_thumb.png` | `rbxassetid://123667263270630` | Animal Index — Robot tab |
| `biome_alien_thumb` | 160×160 | `assets/textures/gemini/biome_alien_thumb.png` | `rbxassetid://87596686284617` | Animal Index — Alien tab |
| `icon_lock_white` | 128×128 | `assets/textures/gemini/icon_lock_white.png` | `rbxassetid://106115978128309` | Animal Index silhouettes & Weapon Shop locks |
| `btn_close_red` | 128×128 | `assets/textures/gemini/btn_close_red.png` | `rbxassetid://79145120373752` | Modal Close X buttons |
| `robux_2x_money` | 256×256 | `assets/textures/gemini/robux_2x_money.png` | `rbxassetid://121387890839900` | Robux Shop — 2x Money Gamepass |
| `robux_2x_range` | 256×256 | `assets/textures/gemini/robux_2x_range.png` | `rbxassetid://94988924536955` | Robux Shop — 2x Range Gamepass |
| `robux_lucky_x5` | 256×256 | `assets/textures/gemini/robux_lucky_x5.png` | `rbxassetid://86640987982839` | Robux Shop — Lucky Hunt x5 |
| `robux_vip_crown` | 256×256 | `assets/textures/gemini/robux_vip_crown.png` | `rbxassetid://95484511666418` | Robux Shop — VIP Pass |
| `icon_tab_passes` | 128×128 | `assets/textures/gemini/icon_tab_passes.png` | `rbxassetid://74209790634403` | Robux Shop — Passes tab |
| `icon_tab_boosts` | 128×128 | `assets/textures/gemini/icon_tab_boosts.png` | `rbxassetid://73156400801823` | Robux Shop — Boosts tab |
| `icon_tab_gems` | 128×128 | `assets/textures/gemini/icon_tab_gems.png` | `rbxassetid://129825616611398` | Robux Shop — Gems tab |

## 2. Gemini Weapon Slash VFX Art (Background Removed)

| Asset Name | Size | Local Path | Roblox Asset ID | Used In |
| --- | --- | --- | --- | --- |
| `vfx_slash_white` | 512×512 | `assets/textures/gemini/vfx_slash_white.png` | `rbxassetid://97755494105676` | Common Slash VFX preview / accent |
| `vfx_slash_leaf` | 512×512 | `assets/textures/gemini/vfx_slash_leaf.png` | `rbxassetid://82059741926454` | Nature / Emerald Fang VFX preview |
| `vfx_slash_wind` | 512×512 | `assets/textures/gemini/vfx_slash_wind.png` | `rbxassetid://129691982259912` | Gale Wind Katana VFX preview |
| `vfx_slash_fire` | 512×512 | `assets/textures/gemini/vfx_slash_fire.png` | `rbxassetid://89909491601717` | Fire / Sunstone / Crimson VFX preview |
| `vfx_slash_ice` | 512×512 | `assets/textures/gemini/vfx_slash_ice.png` | `rbxassetid://138500396690907` | Frostbite Greatsword VFX preview |
| `vfx_slash_void` | 512×512 | `assets/textures/gemini/vfx_slash_void.png` | `rbxassetid://120489045321151` | Void Rift Katana VFX preview |
| `vfx_slash_lightning` | 512×512 | `assets/textures/gemini/vfx_slash_lightning.png` | `rbxassetid://108955468305475` | Stormbreaker Odachi VFX preview |
| `vfx_slash_rainbow` | 512×512 | `assets/textures/gemini/vfx_slash_rainbow.png` | `rbxassetid://114831121576887` | Celestial Rail-Blade VFX preview |

## 3. Core VFX & Stat Icons (Uploaded)

| Asset Name | Size | Local Path | Roblox Asset ID | Used In |
| --- | --- | --- | --- | --- |
| `slash_arc` | 512×512 | `assets/textures/vfx/slash_arc.png` | `rbxassetid://94745927456478` | Additive Neon Crescent Slash Decal |
| `spark_streak` | 512×512 | `assets/textures/vfx/spark_streak.png` | `rbxassetid://84604931062119` | Weapon Impact ParticleEmitter Sparks |
| `soft_glow` | 512×512 | `assets/textures/vfx/soft_glow.png` | `rbxassetid://127870086862071` | Pedestal Aura & Ambient Weapon Glow |
| `trail_ribbon` | 512×512 | `assets/textures/vfx/trail_ribbon.png` | `rbxassetid://90752382967234` | Blade Swing Trail Texture |
| `shockwave_ring` | 512×512 | `assets/textures/vfx/shockwave_ring.png` | `rbxassetid://139058889327790` | Impact Shockwave / Pedestal Ring |
| `icon_coin` | 256×256 | `assets/textures/icons/icon_coin.png` | `rbxassetid://124322838956364` | Cash / Base $/s stat rows |
| `icon_slash` | 256×256 | `assets/textures/icons/icon_slash.png` | `rbxassetid://119000508762514` | Damage stat bar icon |
| `icon_crosshair` | 256×256 | `assets/textures/icons/icon_crosshair.png` | `rbxassetid://124238356960588` | Range stat bar icon |
| `dice_gold` | 256×256 | `assets/textures/icons/dice_gold.png` | `rbxassetid://86971046793923` | Dice stat bar icon |
| `dice_rainbow` | 256×256 | `assets/textures/icons/dice_rainbow.png` | `rbxassetid://91528289648394` | Rainbow Dice / Lucky Boost icon |
| `frost_gem` | 256×256 | `assets/textures/icons/frost_gem.png` | `rbxassetid://87267107161600` | Robux Shop Gems packs |
| `boost_2x_money` | 256×256 | `assets/textures/icons/boost_2x_money.png` | `rbxassetid://93505861474314` | Robux Shop 2x Money Boost |
| `boost_2x_train` | 256×256 | `assets/textures/icons/boost_2x_train.png` | `rbxassetid://126515413743367` | Robux Shop 2x Range Boost |

## 4. Gemini v2 UI Parity Icons, Ribbons & Biome Island Cards (Background Removed)

Extracted with `tools/process_v2_assets.py` (border-seeded `#FF00FF` magenta flood-fill + perimeter-only despill protecting all interior purples/pinks), verified on `assets/textures/gemini_v2/_contact_sheet_v2.png`, and uploaded to Roblox:

| Asset Name | Size | Local Path | Roblox Asset ID | Used In |
| --- | --- | --- | --- | --- |
| `dice_normal` | 256×256 | `assets/textures/gemini_v2/dice_normal.png` | `rbxassetid://88400574962411` | Dice System & Lucky Hunt Odds |
| `dice_gold_v2` | 256×256 | `assets/textures/gemini_v2/dice_gold_v2.png` | `rbxassetid://132322059143350` | Dice System & Lucky Hunt Odds |
| `dice_rainbow_v2` | 256×256 | `assets/textures/gemini_v2/dice_rainbow_v2.png` | `rbxassetid://101317113130669` | Robux Shop Dice & Reveal Cutscene |
| `dice_void` | 256×256 | `assets/textures/gemini_v2/dice_void.png` | `rbxassetid://117359972228571` | Robux Shop Void Dice & Reveal |
| `dice_glitch` | 256×256 | `assets/textures/gemini_v2/dice_glitch.png` | `rbxassetid://125765129330325` | Robux Shop Glitch Dice & Reveal |
| `mut_silver` | 256×256 | `assets/textures/gemini_v2/mut_silver.png` | `rbxassetid://84140531485851` | Silver x1.5 Mutation Badge & Odds |
| `mut_gold` | 256×256 | `assets/textures/gemini_v2/mut_gold.png` | `rbxassetid://128832756416322` | Gold x3 Mutation Badge & Odds |
| `mut_rainbow` | 256×256 | `assets/textures/gemini_v2/mut_rainbow.png` | `rbxassetid://82058725413364` | Rainbow x10 Mutation Badge & Odds |
| `mut_ruby` | 256×256 | `assets/textures/gemini_v2/mut_ruby.png` | `rbxassetid://82880087781354` | Ruby x15 Mutation Badge & Odds |
| `trail_leaf` | 256×256 | `assets/textures/gemini_v2/trail_leaf.png` | `rbxassetid://102511616053621` | Starter Meadow Index Trail Reward |
| `trail_sand` | 256×256 | `assets/textures/gemini_v2/trail_sand.png` | `rbxassetid://111043461232572` | Desert Canyon Index Trail Reward |
| `trail_ice` | 256×256 | `assets/textures/gemini_v2/trail_ice.png` | `rbxassetid://74421019936238` | Snow Peak Index Trail Reward |
| `trail_cyber` | 256×256 | `assets/textures/gemini_v2/trail_cyber.png` | `rbxassetid://134689333154702` | Robot City Index Trail Reward |
| `trail_cosmic` | 256×256 | `assets/textures/gemini_v2/trail_cosmic.png` | `rbxassetid://113810912167706` | Alien Planet Index Trail Reward |
| `badge_x2_money` | 256×256 | `assets/textures/gemini_v2/badge_x2_money.png` | `rbxassetid://73425699926556` | My Animals x2 Money Boost Chip |
| `ribbon_good_value` | 320×96 | `assets/textures/gemini_v2/ribbon_good_value.png` | `rbxassetid://89229128115790` | Robux Shop +3 Lucky Pack Ribbon |
| `ribbon_great_value` | 320×96 | `assets/textures/gemini_v2/ribbon_great_value.png` | `rbxassetid://76483406403288` | Robux Shop +10 Lucky Pack Ribbon |
| `ribbon_most_value` | 320×96 | `assets/textures/gemini_v2/ribbon_most_value.png` | `rbxassetid://110992777385218` | Robux Shop +25 Lucky Pack Ribbon |
| `btn_plus_green` | 128×128 | `assets/textures/gemini_v2/btn_plus_green.png` | `rbxassetid://91673712823260` | Plot Slot Upgrade + Action |
| `biome_card_meadow` | 256×256 | `assets/textures/gemini_v2/biome_card_meadow.png` | `rbxassetid://123541438641943` | Animal Index Starter Meadow Card |
| `biome_card_desert` | 256×256 | `assets/textures/gemini_v2/biome_card_desert.png` | `rbxassetid://102569184141338` | Animal Index Desert Canyon Card |
| `biome_card_snow` | 256×256 | `assets/textures/gemini_v2/biome_card_snow.png` | `rbxassetid://100607268591679` | Animal Index Snow Peak Card |
| `biome_card_robot` | 256×256 | `assets/textures/gemini_v2/biome_card_robot.png` | `rbxassetid://82798213479907` | Animal Index Robot City Card |
| `biome_card_alien` | 256×256 | `assets/textures/gemini_v2/biome_card_alien.png` | `rbxassetid://71158495418991` | Animal Index Alien Planet Card |

## 5. Optional Custom PNGs You May Provide Later (Nice-to-Have Upgrades)

All screens already render with uploaded PNGs + live 3D `ViewportFrame`s, so zero assets are missing at runtime. If you want bespoke 2D painted art to replace the live 3D Biome Banner islands or ornate ribbon headers later:

| Recommended Name | Recommended Size | Purpose |
| --- | --- | --- |
| `banner_biome_meadow.png` | 1024×320 | Painted wide banner for Starter Meadow (currently live 3D floating island ViewportFrame) |
| `banner_biome_desert.png` | 1024×320 | Painted wide banner for Desert Canyon |
| `banner_biome_snow.png` | 1024×320 | Painted wide banner for Snow Peak |
| `banner_biome_robot.png` | 1024×320 | Painted wide banner for Robot City |
| `banner_biome_alien.png` | 1024×320 | Painted wide banner for Alien Planet |
| `icon_speed_clock.png` | 128×128 | Dedicated Speed stat clock icon (currently uses `icon_tab_boosts` lightning icon) |
