# Weapon audit · Phase 0

**Keep the existing 01–15 order and all 15 saved IDs.** Every printed name and slot on the [current collection sheet](../assets/models/weapons/collection.png) agrees with the balance rows, registered order, geometry tier and aura tier. No remapping is needed. Art direction is in the [style guide](style_guide.md) and [concept prompts](gemini_concept_prompts.md).

**Before replacing any assets, check the shop stall.** The saved Studio lobby and the scripts use different stall names, tags and display sets. See [the Studio findings](#studio-findings). The game, source, economy and assets were left untouched.

## Identity and progression

The number is the collection order and the tier on the geometry and aura records. Rarity and VFX power are separate. A higher collection number does not guarantee better stats. Type describes the visible weapon, since the [current config type](../src/replicated/Shared/Types.luau#L143) has no weapon class field. Select a name for its balance row or a rarity for its art record.

| # | Name | Persistent ID | Type | Rarity · VFX power | Cash | Required Range | Lucky × |
| --- | --- | --- | --- | --- | ---: | ---: | ---: |
| 01 | [Dawn Katana](../src/replicated/Config/Balance.luau#L57) | `wooden_katana` | Katana | [Common · 1](../src/replicated/Config/Weapons.luau#L91) | 0 | 0 | 1.25 |
| 02 | [Moonfang Dagger](../src/replicated/Config/Balance.luau#L58) | `iron_kunai_blade` | Dagger | [Uncommon · 2](../src/replicated/Config/Weapons.luau#L106) | 500 | 0 | 5 |
| 03 | [Gale Rapier](../src/replicated/Config/Balance.luau#L59) | `gale_wind_katana` | Rapier | [Rare · 3](../src/replicated/Config/Weapons.luau#L121) | 24,000 | 600 | 22 |
| 04 | [Dusk Claymore](../src/replicated/Config/Balance.luau#L60) | `dusk_mace` | Greatsword | [Rare · 3](../src/replicated/Config/Weapons.luau#L136) | 450,000 | 900 | 34 |
| 05 | [Sunfire Axe](../src/replicated/Config/Balance.luau#L61) | `sunstone_cleaver` | Double axe | [Rare · 3](../src/replicated/Config/Weapons.luau#L151) | 9,000,000 | 1,200 | 50 |
| 06 | [Tidal Cutlass](../src/replicated/Config/Balance.luau#L62) | `coral_fan` | Cutlass | [Epic · 4](../src/replicated/Config/Weapons.luau#L166) | 45,000,000 | 12,000 | 105 |
| 07 | [Frostfang](../src/replicated/Config/Balance.luau#L63) | `frostbite_greatsword` | Ice greatsword | [Epic · 4](../src/replicated/Config/Weapons.luau#L181) | 230,000,000 | 45,000 | 220 |
| 08 | [Rime Fangs](../src/replicated/Config/Balance.luau#L64) | `twin_fang_blades` | Dual blades | [Epic · 4](../src/replicated/Config/Weapons.luau#L196) | 22,000,000,000 | 95,000 | 500 |
| 09 | [Storm Maul](../src/replicated/Config/Balance.luau#L65) | `stormbreaker_odachi` | Hammer | [Legendary · 5](../src/replicated/Config/Weapons.luau#L211) | 125,000,000,000 | 550,000 | 5,500 |
| 10 | [Rift Reaver](../src/replicated/Config/Balance.luau#L66) | `void_rift_katana` | Forked blade | [Legendary · 5](../src/replicated/Config/Weapons.luau#L227) | 2,800,000,000,000 | 1,100,000 | 22,000 |
| 11 | [Dragon Cleaver](../src/replicated/Config/Balance.luau#L67) | `dragon_halberd` | Cleaver | [Legendary · 5](../src/replicated/Config/Weapons.luau#L244) | 6,800,000,000,000 | 1,950,000 | 36,500 |
| 12 | [Phoenix Flamberge](../src/replicated/Config/Balance.luau#L68) | `crimson_demon_blade` | Flamberge + chain | [Mythic · 6](../src/replicated/Config/Weapons.luau#L260) | 16,000,000,000,000 | 3,000,000 | 60,000 |
| 13 | [Astral Chakram](../src/replicated/Config/Balance.luau#L69) | `astral_chakram` | Ring blade | [Mythic · 6](../src/replicated/Config/Weapons.luau#L276) | 200,000,000,000,000 | 6,400,000 | 195,000 |
| 14 | [Emerald Seraph](../src/replicated/Config/Balance.luau#L70) | `celestial_rail_blade` | Winged sword | [Secret · 7](../src/replicated/Config/Weapons.luau#L292) | 2,600,000,000,000,000 | 10,500,000 | 650,000 |
| 15 | [Glacial Sovereign](../src/replicated/Config/Balance.luau#L75) | `glacial_sovereign` | Royal greatsword | [Mythic · 6](../src/replicated/Config/Weapons.luau#L308) | Exchange only | 0 | 120,000 |

- **01** is granted by default. **01–14** constitute the cash list. **14** is the Secret shop cap. [Registration](../src/replicated/Config/Weapons.luau#L327) also places **15** in `ById` as `BlizzardReward` outside that list.
- **07** also appears in the [event shop](../src/replicated/Config/Quests.luau#L318) as `ev_frostbite_blade` for **450 Snowflakes**, limit one. [QuestPassService](../src/server/Services/QuestPassService.luau#L282) validates the alternate purchase and selects the weapon. The event path has no cash-shop Range check. The description and heavy chop identify Frostfang as a greatsword.
- **15** is Mythic with VFX power 6. Its cash placeholder is 0. [Blizzard](../src/replicated/Config/Blizzard.luau#L149) prices the one-time `bz_frost_sword` unlock at **180 Blizzard Gems**. [BlizzardExchangeService](../src/server/Services/BlizzardExchangeService.luau#L42) grants ownership. The shop enables equip after ownership. Preserve Lucky 120,000 even though it falls below 13 and 14.
- **Lucky** is the only weapon bonus. [DataService](../src/server/Services/DataService.luau#L456) starts the luck calculation with the equipped Lucky value plus 0.01 per unlocked Index entry, then applies other modifiers. Required Range is a purchase gate. There are no per-weapon damage, reach-stat or attack-rate fields in this registry.

## Geometry and motion

Each numbered link opens the corresponding [BladeGeometry](../src/replicated/Shared/Voxels/BladeGeometry.luau) record. The triangle links open individual export manifests. Each records one FBX mesh. Size is the manifest’s expected length in studs. Tip is the current local attachment offset in studs, with Z = 0. The last column is the [motion](../src/replicated/Config/WeaponMotion.luau) action and hunt shot duration, independent of training speed.

| # | Sheet colors | FBX tris | Size | Tip (X, Y) | Action · seconds |
| --- | --- | ---: | ---: | --- | --- |
| [01](../src/replicated/Shared/Voxels/BladeGeometry.luau#L4) | Amber, gold, red | [888](../assets/models/weapons/wooden_katana.manifest.json) | 5.70 | 0.80, 4.62 | Slice · 0.80 |
| [02](../src/replicated/Shared/Voxels/BladeGeometry.luau#L120) | Ice blue, violet | [772](../assets/models/weapons/iron_kunai_blade.manifest.json) | 4.26 | 0.00, 3.42 | Thrust · 0.64 |
| [03](../src/replicated/Shared/Voxels/BladeGeometry.luau#L215) | Teal, cyan | [588](../assets/models/weapons/gale_wind_katana.manifest.json) | 5.70 | 0.00, 4.86 | Thrust · 0.71 |
| [04](../src/replicated/Shared/Voxels/BladeGeometry.luau#L300) | Purple, silver | [1,364](../assets/models/weapons/dusk_mace.manifest.json) | 6.09 | 0.00, 5.25 | Chop · 0.96 |
| [05](../src/replicated/Shared/Voxels/BladeGeometry.luau#L446) | Orange, red | [764](../assets/models/weapons/sunstone_cleaver.manifest.json) | 4.72 | 0.79, 3.88 | Chop · 0.92 |
| [06](../src/replicated/Shared/Voxels/BladeGeometry.luau#L544) | Teal, gold, coral pink | [820](../assets/models/weapons/coral_fan.manifest.json) | 5.06 | 1.22, 4.22 | Flick · 0.77 |
| [07](../src/replicated/Shared/Voxels/BladeGeometry.luau#L656) | Ice blue, cobalt | [736](../assets/models/weapons/frostbite_greatsword.manifest.json) | 6.20 | 0.36, 5.36 | Chop · 1.03 |
| [08](../src/replicated/Shared/Voxels/BladeGeometry.luau#L758) | Blue, white | [820](../assets/models/weapons/twin_fang_blades.manifest.json) | 5.38 | -0.14, 4.36 | Cross · 0.84 |
| [09](../src/replicated/Shared/Voxels/BladeGeometry.luau#L873) | Navy, gold, blue | [568](../assets/models/weapons/stormbreaker_odachi.manifest.json) | 4.22 | 0.00, 3.377 | Crush · 1.08 |
| [10](../src/replicated/Shared/Voxels/BladeGeometry.luau#L947) | Purple, magenta | [784](../assets/models/weapons/void_rift_katana.manifest.json) | 5.76 | 0.28, 4.92 | Sweep · 0.97 |
| [11](../src/replicated/Shared/Voxels/BladeGeometry.luau#L1044) | Crimson, gold | [724](../assets/models/weapons/dragon_halberd.manifest.json) | 5.47 | 1.21, 4.63 | Sweep · 0.99 |
| [12](../src/replicated/Shared/Voxels/BladeGeometry.luau#L1147) | Red, blackened steel | [1,356](../assets/models/weapons/crimson_demon_blade.manifest.json) | 5.76 | 0.76, 4.92 | Rise · 0.94 |
| [13](../src/replicated/Shared/Voxels/BladeGeometry.luau#L1312) | Blue, gold, cyan | [1,056](../assets/models/weapons/astral_chakram.manifest.json) | 3.92 | 0.00, 2.72 | Spin · 0.88 |
| [14](../src/replicated/Shared/Voxels/BladeGeometry.luau#L1452) | Green, gold | [1,232](../assets/models/weapons/celestial_rail_blade.manifest.json) | 6.50 | 0.00, 5.54 | Slice · 0.98 |
| [15](../src/replicated/Shared/Voxels/BladeGeometry.luau#L1592) | Cyan, white | [916](../assets/models/weapons/glacial_sovereign.manifest.json) | 6.62 | 0.00, 5.78 | Chop · 1.12 |

**What actually renders.** [VoxelWeapons](../src/replicated/Shared/Voxels/VoxelWeapons.luau) builds Parts and WedgeParts from colored XY outlines with depth. It uses SmoothPlastic for the grip, Metal and Neon for the layered faces. The FBX files are parallel exports. Their triangle totals describe those files only. The client builds the equipped detail locally. No runtime FBX mesh IDs or painted surface maps are assigned by this assembly path.

- **08** uses 820 triangles per exported blade. The equipped second hand has a separate mirrored model. Anchored previews use the same style twice, with 1.65 studs of offhand spacing. Keep both hands and the gap visible.
- **12** includes the rigid hook and chain in its single export. **13** has a single ring assembly and a spin action. A jointed chain and an independently rotating rim would be new work.
- All IDs have matching files under `assets/models/weapons/<id>.fbx`, `assets/textures/weapons/<id>.png` and `assets/audio/weapons/<id>.wav`. The PNGs are portraits. [BackpackIcons](../src/replicated/Config/BackpackIcons.luau) has no mapped weapon portraits in the workspace. [WeaponAudio](../src/replicated/Config/WeaponAudio.luau) supplies keyed draws and layered scores. Its custom recording table is empty. [AudioController](../src/client/Controllers/AudioController.luau#L199) reads both.

## Current visual effects

The idle column is the general style in [Weapons](../src/replicated/Config/Weapons.luau). The adjacent profile names come from the separate [WeaponAuras](../src/replicated/Config/WeaponAuras.luau) table. Preserve both lookups. The effect ID drives attack-specific branches.

| # | Slash shape | Idle style | Aura profile | Trail · lifetime in seconds | Effect ID |
| --- | --- | --- | --- | --- | --- |
| 01 | Crescent | Embers | Embers | Clean · 0.24 | `WoodenDust` |
| 02 | Crescent | ElectricSparks | Steel | Metallic · 0.19 | `IronSparks` |
| 03 | Wind | WindSwirls | Gust | Airy · 0.40 | `GaleWind` |
| 04 | Void | VoidSmoke | Dusk | Metallic · 0.29 | `DuskPulse` |
| 05 | Fire | Embers | Flame | Heat · 0.33 | `SunfireFlame` |
| 06 | Wind | WindSwirls | Tide | FrostRibbon · 0.36 | `TidalBloom` |
| 07 | Ice | IceCrystals | Frost | Ice · 0.32 | `FrostShard` |
| 08 | Ice | IceCrystals | Rime | Ice · 0.31 | `RimeCross` |
| 09 | Lightning | ElectricSparks | Bolt | Lightning · 0.27 | `VoltageBolt` |
| 10 | Void | VoidSmoke | Void | Void · 0.41 | `VoidTear` |
| 11 | Fire | Embers | Dragon | Metallic · 0.39 | `DragonFlare` |
| 12 | Fire | PhoenixFeathers | Phoenix | Phoenix · 0.38 | `PhoenixFeather` |
| 13 | Wind | ElectricSparks | Astral | FrostRibbon · 0.43 | `AstralOrbit` |
| 14 | Crescent | SunGlints | Seraph | Clean · 0.45 | `SeraphLight` |
| 15 | Ice | IceCrystals | Blizzard | FrostRibbon · 0.44 | `Glacier` |

[WeaponAuraController](../src/client/Controllers/WeaponAuraController.luau#L148) samples the contour, mounts details and builds the hilt-to-tip trail. Owner effects include a light and moving glints. The distance cutoff for remote auras is 94 studs. Dusk, Rift and Astral have explicit orbital offsets. [VFXController](../src/client/Controllers/VFXController.luau#L929) handles visual blade travel, arcs, impacts and kill bursts. The traveling effect never reports a hit.

## Studio findings

Read-only inspection of **Slash an Animal (Alpha)**, place `81409222206955`, in Edit mode. The open place and local project matched on normalized source length and checksum for Balance, Weapons, BladeGeometry, VoxelWeapons, WeaponAuras, WeaponMotion, WeaponAudio and ShopUIController. Some other scripts differed, including EconomyService, DataService and WorldBuilderService. I checked their relevant lookups directly. A full source sync was outside this audit.

| Surface | Saved Edit model | Current scripts and fresh builder |
| --- | --- | --- |
| Under `Workspace.Lobby.MarketStalls` | `SwordShopStall` | `WeaponShopStall` |
| Station tag and prompt | `OpenSwordShopStation`, `OpenSwordShopPrompt` | `OpenWeaponShopStation`, `OpenWeaponShopPrompt` |
| Left rack | `LeftSwordRack` · 01, 02, 03 | `LeftWeaponRack` · 01, 04, 03 |
| Right rack | `RightSwordRack` · 09, 12, 14 | `RightWeaponRack` · 11, 13, 14 |
| Display model names | `DisplaySword_<id>` | `DisplayWeapon_<id>` |

All six saved displays contain Parts, WedgeParts, welds and four attachments each. ServerStorage, StarterPack and StarterGui were empty in Edit mode. No static weapon Tool, weapon ViewportFrame or `ServerStorage/_Legacy` collection was present there.

**Likely effect.** The saved lobby has `WorldVersion = 19` and `BiomeWaypoints` exists. The normal [BuildWorld reuse branch](../src/server/Services/WorldBuilderService.luau#L2449) can retain this layout. [Rack construction](../src/server/Services/WorldBuilderService.luau#L1192) runs on a fresh build. No compatibility lookup for the old stall name or tag surfaced in the scanned scripts. [HUD teleport](../src/client/Controllers/HUDController.luau#L1327), [station activation](../src/client/Controllers/PlotUIController.luau#L1098), [vendor placement](../src/server/Services/MarketVendors.luau#L229) and server proximity checks can therefore fail on the existing lobby. This is a static finding. No play session or forced rebuild was run.

## Integration paths shared by all 15

| Surface | Current contract |
| --- | --- |
| Saved inventory | [DataService](../src/server/Services/DataService.luau#L195) migrates `OwnedSwords` and `EquippedSwordId` to `OwnedWeapons` and `EquippedWeaponId`, restores the starter and rebuilds `HotbarSlots`. Keep historical keys such as `dusk_mace` and `stormbreaker_odachi` even when their names suggest another shape. |
| Backpack and equip | [EconomyService](../src/server/Services/EconomyService.luau#L450) provides one reusable `Weapon:Selected` Tool with `RequiresHandle = false`. [Attachment code](../src/server/Services/EconomyService.luau#L225) replicates a grip model called `EquippedWeaponModel`, plus `EquippedOffhandWeaponModel` for 08. Preserve hand side, equipped ID, held kind, grip motors and cleanup on unequip. |
| Shop | [BuyWeapon](../src/server/Services/EconomyService.luau#L575) selects an owned item first. New purchases require list membership, proximity within 28 studs, Range and currency. [Shop cards](../src/client/Controllers/ShopUIController.luau#L791) include the separate Blizzard card. |
| Viewports | [WeaponVP](../src/client/Controllers/ShopUIController.luau#L436) uses a full anchored model, its primary grip and UITheme’s turntable. [WeaponPreview](../src/client/Modules/WeaponPreview.luau) projects glow along the aura path with 10 samples or 6 per side for 08 and animates by action. Update contour data with any future silhouette. |
| Index | [IndexUIController](../src/client/Controllers/IndexUIController.luau#L386) renders animals and biomes. [IndexService](../src/server/Services/IndexService.luau#L36) handles biome reward trails. The Index affects luck indirectly. No weapon gallery or weapon-specific Index ViewportFrame was found. |
| Training | [TrainingService](../src/server/Services/TrainingService.luau#L229) checks held kind, own pad within 9 studs and a 0.85 s minimum interval around the shared 1.0 s cadence. Gain uses dummy Range per hit and player multipliers. [TrainingController](../src/client/Controllers/TrainingController.luau#L390) positions the player from tip magnitude. |
| Hunting | [HuntService](../src/server/Services/HuntService.luau#L296) resolves the ID and luck for the server roll. [HuntCutsceneController](../src/client/Controllers/HuntCutsceneController.luau#L1237) reads tip Y for spacing and uses the keyed shot. [ProceduralAnim](../src/client/Modules/ProceduralAnim.luau#L464) uses training hit 0.52, hunting hit 0.48 and release 0.66 as fractions. [CharacterAnimationController](../src/client/Controllers/CharacterAnimationController.luau#L857) reads the idle pose. |

The current local grip frame has **+Y toward the tip**, +X toward the cutting edge on the right and ±Z normal to the blade. Preserve `GripAttachment`, `HiltAttachment`, `BladeMidAttachment` and `TipAttachment`. Convert the requested Blender +Z convention at the import boundary. A centered reference pivot would move the hands, trails, training distance and hunt framing.

## Verification and remaining checks

1. From the repository root, run `.\.mapcheck\lune\lune.exe run tools/test_weapons.luau`. **Passed** for the 15-weapon set and new, migrated, reloaded and invalid profile fixtures. The test uses local data. No player records were read or written.
2. Compare the numbered names with the [sheet](../assets/models/weapons/collection.png) and follow the balance, art, geometry and manifest links. **Passed** for all 15. The existing [test](../tools/test_weapons.luau) assumes fewer than 1,500 triangles and checks the old polygon representation. It cannot certify a future 6,000–12,000 triangle replacement.
3. **Pending a later playtest** in a disposable copy, try HUD teleport and station activation on the saved lobby, then compare the six displays with a fresh build. Check a locked card, an owned card, both event routes, 08 in both hands and 13 in the turntable. Verify dummy spacing, hunt contact and unequip cleanup. No transactions or gameplay tests were performed in Phase 0.
