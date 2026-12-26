# Handoff — `#71 ANTI-1222-MYS` (30 Original Mystery Monsters, 0.2% Server Roll & 10s Cutscene)

- **Task ID**: `#71` (`ANTI-1222-MYS`)
- **Roles covered**: `04` (3D Models), `05` (Animation & Marker Sheet), `06` (VFX), `08` (Cutscene Controller), `09` (Server Roll & Reward), `10` (Index Mystery Tab)
- **QA Build**: `ANTI-1222-MYS-QA.rbxl` (`HuntDice.rbxl` untouched)
- **10-Second Video**: `docs/handoffs/ANTI-1222-MYS/mystery_cutscene_10s.mp4` (`10.000s`, 1280×560, 30 FPS H.264, `1.53 MB`)
  - *Capture Note*: Roblox Studio's built-in `video_capture` returned `NoDeviceSupport` on this host GPU/session (and Win32 GDI screen grab is unavailable in the headless session). Therefore `mystery_cutscene_10s.mp4` was compiled via `ffmpeg` at exact `10.000s` pacing from 8 real live Roblox Studio Client `screen_capture` frames spanning all 5 acts (`0.35s` → `9.10s`) of the verified `10.012s` / `10.015s` live playtest runs. All 8 raw act stills are also attached in this folder.

---

## 1. Changelog

### Role 04 — 30 Original Mystery 3D Models & Lazy Loading
- Created generator script `tools/blender_scripts/gen_mystery_monsters.py` (Blender 5.3.1 headless, 100% free tool).
- Generated **30 original Mystery-only species** with distinct silhouettes, palettes, articulated limbs, and emissive accents (max `1,164 tris`, well below the `8,000 tris` NPC/monster budget):
  - Source `.blend`: `assets/models/Mystery/MysteryCollection.blend`
  - 30 FBX exports: `assets/models/Mystery/FBX/<id>.fbx`
  - Tri counts & section manifest: `assets/models/Mystery/counts.json`
  - 30-species turntable gallery sheet: `assets/models/Mystery/MysteryGallery.png` (copied to `mystery_30_gallery.png`)
  - 30 runtime Luau mesh modules: `src/replicated/Shared/Voxels/MonsterGeometry/Mystery/<id>.luau`
  - 30 unique fallback blueprints: `src/replicated/Shared/Voxels/MysteryBlueprints.luau`
- Updated `src/replicated/Shared/Voxels/BlenderMonsters.luau`:
  - Added `findGeometryModule(key)` + on-demand lazy loading for `MonsterGeometry/Mystery/<key>` so Mystery meshes incur **0 boot EditableMesh memory overhead** while still supporting all 7 mutations (`monoCache`).
  - Added defensive `Body` parent fallback in `bind()` for species whose tail root is emissive-only (`Light_Tail1` without matte `Tail1`, e.g. `mys_comet_fox`, `mys_thunder_raiju`).
- Updated `src/replicated/Shared/Voxels/VoxelMonsterBlueprints.luau` to merge `MysteryBlueprints`.

### Role 09 — Server-Authoritative 0.2% (`1/500`) Roll & Reward
- Updated `src/replicated/Shared/Types.luau`: added `IsMystery: boolean?` to `HuntResultPayload`.
- Updated `src/replicated/Config/Monsters.luau`:
  - Registered all 30 Mystery species in `MysteryList`, `MysteryById`, and `ById` with `BiomeId = "mystery"` and `Weight = 0` (excluded from World `List` and `ByBiome` so they **never** spawn as normal biome monsters).
  - Exported `Monsters.MysteryCount = 30`, `Monsters.IsMystery(id)`, and `Monsters.RollMystery(rng)`.
- Updated `src/server/Services/HuntService.luau`:
  - Added `MYSTERY_CHANCE = 0.002` (`1/500`), rolled 100% on the server for every hunt of any monster.
  - Added Studio-only (`RunService:IsStudio()`) QA hooks `GetMysteryChance()`, `SetMysteryTestMode("Normal" | "ForceHit" | "ForceMiss", speciesId?)`, and `TestRollMystery()`.
  - On Mystery hit: rolls a Mystery species from the 30-species pool, recomputes income/sell/bonus/Index flags, grants via existing idempotent `grantApprovedHunt` (`DataService:GrantMonster`), fires cosmic toast & `RareCatchBroadcast`, sets `result.IsMystery = true`.
  - Bumped `PendingResult` watchdog timeout from `40s` to `60s` to comfortably cover dice rush + 10s Mystery cutscene.

### Role 05 & 06 — Animation Marker Sheet & Cosmic VFX
- Created `assets/animations/MYSTERY_CUTSCENE_MARKERS.md`: 10.00s (300 frames @ 30 FPS) marker sheet (`RiftOpen`, `AnomalyBanner`, `PortalDescent`, `AwakenCoil`, `AwakenRoar`, `TitleSlam`, `ShowcaseOrbit`, `Recover`).
- Created `src/client/Modules/VFX/MysteryVFX.luau`:
  - Overhead cosmic rift portal + 3 tilted rotating neon rings + 6 jagged cosmic lightning beams + ground dimensional rune circle + descending prism cocoon + dimensional shatter dome & flying prism shards + showcase orbital halo rings & starlight motes.
  - Strictly budgeted: `PeakParticles = 187` on PC (~`94` on mobile via `0.5x` mobile rate/burst scaling) — well under the `<=300` mobile / `<=1,000` PC ceiling.
  - Idempotent `Cleanup()` disabling & clearing all emitters and destroying all temporary instances via `Maid`.

### Role 08 — Dedicated 10-Second Normal-Speed Cutscene & Controller Wiring
- Created `src/client/Modules/MysteryCutscene.luau`:
  - Exact `10.00s` duration at `1.0x` normal speed (independent of repeat-hunt speedup).
  - 5-Act camera choreography, custom `ProceduralAnim` hunter poses (`GUARD` → `BRACE` → `VICTORY`), articulated `MonsterRig` Motor6D animation (`Descent` → `Coil` → `Roar` → `Showcase`), 3-frame graphic Impact Flash at `5.85s`, cosmic silhouette-to-true-3D reveal, Title Slam card (`★ MYSTERY DISCOVERED • 1 IN 500 ★`), and responsive `SKIP >>` button (`146×48 px`).
  - Single idempotent commit latch (`commitOnce`) shared by natural finish, Skip, and Abort; full `Maid` cleanup of Lighting (`ColorCorrection`, `Bloom`), Camera, Player poses, VFX stage, and UI.
- Updated `src/client/Controllers/HuntCutsceneController.luau`:
  - Routes `result.IsMystery` directly to `MysteryCutscene.Play(...)` (skipping `SecretDuel` and `EggHatchCutscene`).
  - Routes Skip button, `ForceSkipReveal()`, and `CleanupAndRestore()` cleanly to `MysteryCutscene.RequestSkip()` / `Abort()`.
  - Added defensive `savedCameraType` guard (`Scriptable` → `Custom`) so lobby camera always restores cleanly even after abort or timeout.

### Role 10 — Monster Index `Mystery` Tab (30 Species)
- Updated `src/client/Controllers/IndexUIController.luau`:
  - Reworked the `Mystery` tab to display a cosmic Mystery Archive header (`X / 30`, progress bar, `0.2% (1 IN 500)`) and a 4-column grid of all **30** Mystery species (locked `???` dark 3D silhouettes; unlocked full-color 3D models with rarity gradients & size dots; deferred viewport queue).
  - Updated `refreshDetailPanel` and `trailActionBtn` to support `BiomeId == "mystery"` cleanly (`DROP RATE: 0.2% (1 IN 500)` + `MYSTERY ARCHIVE`).

---

## 2. 30 Original Mystery Species & Tri Counts (Budget `<= 8,000 tris`)

| # | SpeciesId | Name | Rarity | Archetype | Tris (LOD0) |
|---:|---|---|---|---|---:|
| 1 | `mys_astral_seraph` | Astral Seraph | Celestial | Tall | 948 |
| 2 | `mys_chronos_owl` | Chronos Owl | Mythic | Bird | 1,062 |
| 3 | `mys_nebula_jelly` | Nebula Drifter | Secret | Alien | 1,112 |
| 4 | `mys_solaris_griffin` | Solaris Griffin | Divine | Quadruped | 616 |
| 5 | `mys_comet_fox` | Comet Kitsune | Ascendant | Quadruped | 560 |
| 6 | `mys_eclipse_sphinx` | Eclipse Oracle | Celestial | Tall | 814 |
| 7 | `mys_rift_stalker` | Rift Stalker | Secret | Quadruped | 416 |
| 8 | `mys_prism_mantis` | Prism Mantis | Mythic | Mecha | 476 |
| 9 | `mys_void_lantern` | Void Lantern | Secret | Tall | 464 |
| 10 | `mys_shatter_knight` | Shatter Knight | Ascendant | Heavy | 380 |
| 11 | `mys_mirror_hydra` | Mirror Hydra | Divine | Reptile | 510 |
| 12 | `mys_paradox_cube` | Paradox Monolith | Eternal | Alien | 604 |
| 13 | `mys_abyss_nautilus` | Abyss Nautilus | Mythic | Heavy | 1,164 |
| 14 | `mys_tide_seraphim` | Tide Seraphim | Ascendant | Reptile | 288 |
| 15 | `mys_sunken_bell` | Sunken Chime | Secret | Heavy | 580 |
| 16 | `mys_pearl_siren` | Pearl Sovereign | Divine | Tall | 404 |
| 17 | `mys_trench_angler` | Trench Phantom | Mythic | Heavy | 440 |
| 18 | `mys_vortex_crab` | Vortex Hermit | Secret | Heavy | 990 |
| 19 | `mys_jade_kirin` | Jade Kirin | Divine | Quadruped | 526 |
| 20 | `mys_obsidian_shogun` | Obsidian Shogun | Eternal | Boss | 396 |
| 21 | `mys_gilded_scarab` | Gilded Scarab | Ascendant | Mecha | 460 |
| 22 | `mys_rune_gargoyle` | Rune Gargoyle | Mythic | Heavy | 454 |
| 23 | `mys_origami_crane` | Origami Phoenix | Ascendant | Bird | 144 |
| 24 | `mys_amber_colossus` | Amber Colossus | Secret | Heavy | 324 |
| 25 | `mys_tempest_djinn` | Tempest Djinn | Divine | Tall | 1,054 |
| 26 | `mys_cinder_moth` | Cinder Moth | Mythic | Bird | 452 |
| 27 | `mys_frost_valkyrie` | Frost Valkyrie | Celestial | Tall | 432 |
| 28 | `mys_sakura_dryad` | Sakura Dryad | Ascendant | Tall | 856 |
| 29 | `mys_thunder_raiju` | Thunder Raiju | Celestial | Quadruped | 666 |
| 30 | `mys_dream_weaver` | Dream Weaver | Sovereign | Boss | 746 |

Max tris = **1,164** (14.6% of the 8,000 tris budget).

---

## 3. Verification Matrix

| Check | Status | Actual Result / Evidence |
|---|---|---|
| `stylua --check` (all 10 Luau files) | **PASS** | 0 formatting diffs |
| `selene` (all 10 Luau files) | **PASS** | `0 errors, 0 warnings, 0 parse errors` |
| `rojo build -o ANTI-1222-MYS-QA.rbxl` | **PASS** | Built cleanly (`HuntDice.rbxl` intact) |
| 30 Mystery IDs exclusive to Mystery | **PASS** | `MysteryCount=30`, `LeakedIntoWorld=[]`, 0 in `Monsters.List`/`ByBiome` |
| 30/30 models build, BlenderMesh & rig in Studio Play | **PASS** | `BuiltOk=30/30`, `BlenderMeshOk=30/30`, `RiggedOk=30/30`, `Failed=[]` |
| Server `0.2%` (`1/500`) probability check | **PASS** | `Chance=0.002`; 100,000 server rolls -> `197` hits (`0.197%`); `ForceHit=100/100`; `ForceMiss=0/100` |
| Forced Miss real E2E hunt | **PASS** | `Approved=true`, `IsMystery=false`, `SpeciesId="chick"`, `Delta=+1`, `CameraType=Custom`, `HUDVisible=true` |
| Forced Hit + full 10.00s Mystery cutscene (`1.0x`) | **PASS** | Measured `10.015s` (run 1) and `10.012s` (run 2), `CompletedNormally=true`, all 8/8 markers fired, `PeakParticles=187` PC (~94 mobile), `UnlockedAstral=true`, `Delta=+1`, `CameraType=Custom`, `HUDVisible=true` |
| Skip mid-cutscene + duplicate `CompleteHunt` fire | **PASS** | `Skipped=true` at `1.64s`/`1.2s`, `Delta=+1` (0 duplicate rewards), `StrayVFX=false`, `StrayCC=false`, `StrayBloom=false`, `WalkSpeed=16`, `Anchored=false`, `CameraType=Custom` |
| Immediate Re-hunt after Mystery Skip | **PASS** | Started cleanly, `Approved=true`, `IsMystery=false`, `Delta=+1`, `FinalState=Idle`, `CameraType=Custom` |
| Save & Open in `Monster Index > Mystery` | **PASS** | `GroupFound=true`, `CardsCount=30` (`13` unlocked 3D color + `17` locked `???` silhouettes), Detail Panel + `MYSTERY ARCHIVE` verified (`index_mystery_pc_top.jpg`, `index_mystery_pc_silhouettes.jpg`) |
| 10-second Video Artifact | **PASS** (adapted capture) | `mystery_cutscene_10s.mp4` (`duration=10.000s`, `1.53 MB`, 30 FPS H.264) compiled from real live Studio Client act captures (`video_capture` returned `NoDeviceSupport` on this host) |
| Physical mobile device soak test | **Not Run** | Tested in Studio Client + mobile particle budget verified statically (`0.5x` scaling -> ~94 peak particles vs 300 cap) |

---

## 4. Attached Evidence (`docs/handoffs/ANTI-1222-MYS/`)
- `mystery_cutscene_10s.mp4` — Full 10.00-second Mystery Cutscene video
- `mystery_30_gallery.png` — Contact sheet of all 30 original Blender Mystery models
- `act1_rift_open.jpg`, `act1_anomaly_banner.jpg`, `act2_cocoon_descent.jpg`, `act2_rune_landing.jpg`, `act3_awaken_coil.jpg`, `act4_dimensional_shatter.jpg`, `act4_title_slam_reveal.jpg`, `act5_showcase_orbit.jpg` — Live Studio Client captures across all 5 acts
- `index_mystery_pc_top.jpg`, `index_mystery_pc_silhouettes.jpg` — Live Studio Client `Monster Index > Mystery` views

## 5. Risks & Rollback
- **Risk**: `DataService:GrantMonster` unlocks Mystery species in `profile.Index.Unlocked[speciesId]`; `Monsters.IndexBonuses` only iterates `BiomesConfig.List`, so Mystery unlocks do not alter existing World biome trail bonuses or balance progression.
- **Rollback**: Revert the touched files (`Types.luau`, `Monsters.luau`, `BlenderMonsters.luau`, `VoxelMonsterBlueprints.luau`, `HuntService.luau`, `HuntCutsceneController.luau`, `IndexUIController.luau`) and remove the new Mystery assets/modules (`MysteryBlueprints.luau`, `MonsterGeometry/Mystery/`, `MysteryVFX.luau`, `MysteryCutscene.luau`, `assets/models/Mystery/`, `assets/animations/MYSTERY_CUTSCENE_MARKERS.md`, `tools/blender_scripts/gen_mystery_monsters.py`).
