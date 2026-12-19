# Weapon redesign

All 15 imported weapons passed the Studio server equip test. Total ForgeGUI spend was zero. The Free account did not offer zero-credit mesh generation, so the twelve additional models use local Blender solids derived from the supplied concepts. No ForgeGUI generations or retries were submitted. The game remains unpublished.

[Studio collection](weapon-pilot/Index_studio.jpg) · [Dawn](weapon-pilot/01B_studio.jpg) · [Rime](weapon-pilot/08A_studio.jpg) · [Astral](weapon-pilot/13B_studio.jpg)

| Weapon and test record | Status | Triangles | Credits | Signature | Fix or limitation |
|---|---|---:|---:|---|---|
| [01B Dawn Katana](weapon-pilot/verified/01B.json) | Passed | 10248 | 0 | SolarCrown | Restored scale and facing |
| [02 Moonfang Dagger](weapon-pilot/verified/02.json) | Passed | 7580 | 0 | MoonOrbit | Shared front and back art |
| [03 Gale Rapier](weapon-pilot/verified/03.json) | Passed | 7596 | 0 | WindSpiral | Shared front and back art |
| [04 Dusk Claymore](weapon-pilot/verified/04.json) | Passed | 7460 | 0 | DuskPulse | Shared front and back art |
| [05 Sunfire Axe](weapon-pilot/verified/05.json) | Passed | 7816 | 0 | SolarWheel | Shared front and back art |
| [06 Tidal Cutlass](weapon-pilot/verified/06.json) | Passed | 7592 | 0 | PearlWake | Shared front and back art |
| [07 Frostfang](weapon-pilot/verified/07.json) | Passed | 7608 | 0 | Icefall | Centered grip |
| [08A Rime Fangs](weapon-pilot/verified/08A.json) | Passed | 9792 | 0 | WolfEyes | Separated hands and restored scale |
| [09 Storm Maul](weapon-pilot/verified/09.json) | Passed | 7808 | 0 | StormCore | Shared front and back art |
| [10 Rift Reaver](weapon-pilot/verified/10.json) | Passed | 7620 | 0 | RiftSplit | Centered grip |
| [11 Dragon Cleaver](weapon-pilot/verified/11.json) | Passed | 7820 | 0 | DragonEye | Centered grip |
| [12 Phoenix Flamberge](weapon-pilot/verified/12.json) | Passed | 8304 | 0 | PhoenixWings | Excluded chain from grip center |
| [13B Astral Chakram](weapon-pilot/verified/13B.json) | Passed | 11776 | 0 | Polaris | Fixed carrier and centered rotating layers |
| [14 Emerald Seraph](weapon-pilot/verified/14.json) | Passed | 8440 | 0 | SeraphHalo | Shared front and back art |
| [15 Glacial Sovereign](weapon-pilot/verified/15.json) | Passed | 7324 | 0 | BlizzardCrown | Shared front and back art |

## Changes and evidence

- Imported all files through Studio’s 3D Importer. Reversed its baked horizontal rotation and restored dimensions from the source. The three pilots use color, metalness and roughness maps. The twelve additional meshes use depth based on distance from the silhouette, a shared painting on both faces and a 1024 × 1024 color texture. Their projected silhouettes matched the concept masks at 98.1–99.5% intersection over union. This measures outline fidelity only.
- Kept the existing selected Tool, WeaponConfig records, VFX library, hit effects, motion sets, server authority and economy. Added per-weapon glints and corrected the stall name, tag and six display models. Added the weapon view to the Index and separated its ownership count from animal progress.
- Saved original assemblies and the stall under ServerStorage._Legacy in the Studio place. The Rojo project includes the 28 imported MeshParts under ReplicatedStorage.WeaponPilot. The Studio-only legacy folder is separate from this export.
- All 15 passed server attachment, palm and forward checks, preview creation, signature attachment, training hit, hunt hit, kill and completion callbacks, active trails, decay and cleanup. Verified the spinning ring and four dual trails. Fixed early sampling by waiting for the avatar and animation callbacks. All 15 shop previews loaded. The screenshots use Studio Play mode on an isolated backdrop for the pilots.
- Also tested the selected Dawn Tool from the backpack, Range Training pad, physical shop prompt, Index toggle and a Starter Meadow hunt through reward grant. The full live interaction path was sampled with Dawn only. No purchases or persistent saves were exercised. Studio fell back to a fresh profile because API access was disabled. The existing Blizzard sound 9112765315 reported an asset type mismatch. No API permissions or unrelated audio settings were changed.
- Lune weapon and migration tests, Blender geometry checks, concept comparisons and Rojo build passed. Verified mesh and texture references in the built place. No temporary test scripts remain in Studio. The test pair in tools/studio is for isolated Studio use only.
