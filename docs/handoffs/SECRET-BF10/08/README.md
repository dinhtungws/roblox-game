# SECRET-BF10 · 08 Gameplay Programmer Handoff (V2 — Fierce Combat, Pass-Through Finisher & Impact Frames)

- **Task ID:** `SECRET-BF10` (blade_pair `#25`, updated per user feedback)
- **Role:** `08` (Gameplay Programmer)
- **Modified Source File (sole scope):** `src/client/Modules/SecretDuel.luau`
- **QA Build (separate from `HuntDice.rbxl`):** `HuntDice-SECRET-BF10-QA.rbxl`
- **Backup / Rollback Reference:** `HuntDice.rbxl` (untouched; previous `SecretDuel.luau` is in `HuntDice.rbxl` under `StarterPlayerScripts.Modules.SecretDuel`)
- **Publish Status:** Not published.

---

## 1. Changelog (V2 Upgrade)

Upgraded `src/client/Modules/SecretDuel.luau` to deliver fierce, high-intensity anime sword combat, a **pass-through iaijutsu finisher** (`chém xuyên qua quái`), **true multi-frame graphic Impact Frames**, and **3-stage realistic Black Flash detonations**, while preserving exact `DURATION = 10` seconds, `ReduceFlash`, `Skip`, camera/Maid cleanup, `chick` (Root Colossus) floor roots, and unchanged gameplay/rewards/egg-hatch flow.

### Fierce Sword Combat & Pass-Through Finisher
- **6 High-Amplitude Sword Strikes + Guard Parry Clash:**
  - Act 1 (`0.00–2.85s`): Instant blitz sprint → diagonal cleave (`0.85s`) → 360° pivot reverse cleave (`1.45s`) → monster counter-slam + sparking guard parry skid (`2.15s`).
  - Act 2 (`2.85–5.65s`): High aerial leap into crushing vertical helm-splitter (`3.55s`) → blink-step horizontal waist-cleave (`4.20s`) → rising dragon uppercut launch (`4.85s`) → back-vault into Act 3 mark.
  - Act 3 (`5.65–10.00s`): Razor-low iaijutsu coil (`5.65–6.65s`) → **lightning pass-through dash (`6.65–7.12s`)** slicing straight through the monster (`6.92s` core bisect) to `-16.2` studs behind it → cold low exit crouch with back turned (`7.12–8.85s`) while monster trembles bisected and detonates behind hero → sharp `chiburi` blade-flick (`9.05–9.32s`) & grounded victor recovery (`9.32–10.00s`).
- **3D Curved Crescent Blade Slash Ribbons (`createBladeSlashArc`):** 12-segment multi-layer 3D crescent arcs (outer blazing crimson `Neon`, inner pitch-black razor core, bright white leading edge) sweeping directly along every sword swing plane.
- **Dynamic Anime Camera:** Aggressive close-up whip-orbit during Acts 1–2 → low-angle over-the-blade `FOV` tighten (`70° -> 52°`) during iaido focus → side-profile blitz track on pass-through → iconic anime finisher framing with hero crouched cold in foreground and Black Flash explosions annihilating the monster behind.

### Multi-Frame Graphic Impact Frames (`createImpactOverlay` + `ColorCorrectionEffect` + Silhouette `Highlight`)
- Edge-framed radial manga speed-lines (strictly outside center 45% so fighters stay unobstructed) + diagonal white-crimson bisect line slicing across screen on pass-through & climax beats.
- Hitch-proof alternating 30-FPS Impact Frames (`Frame A`: stark B&W manga invert with pitch-black silhouettes & pure-white rim outlines; `Frame B`: blood-crimson & obsidian negative invert) synced at `0 frame lag` to contact/detonation frames.
- Completely disabled when `ReduceFlash == true` (smooth dark-crimson tint only, `maxBright <= 0`, zero shake).

### 3-Stage Realistic Black Flash Detonations (`7.62s`, `7.98s`, `8.32s`)
- **Spatial Cut Fissure (`createSpatialTear`):** Glowing 26-stud black-core/crimson-rim tear slicing through the monster from pass-through (`6.88s`) until detonation rupture (`8.10s`).
- **Multi-Layer Explosion System (`createBlackFlashExplosion`):**
  1. Pitch-black obsidian void core (`SmoothPlastic` ball) that snaps & collapses inward.
  2. Blazing scarlet `ForceField` spatial distortion dome (Fresnel edge glow, transparent center!).
  3. Faster white-hot `ForceField` outer pressure sphere.
  4. Vertical crimson-black spatial rupture pillar (`22–30` studs tall) erupting skyward out of the bisected monster.
  5. Ballistic obsidian & crimson razor energy shards (`14` mobile / `26` PC — zero blocky studs!).
- **Forked 3D Black Flash Lightning (`createForkedBlackFlashLightning`):** `10` mobile / `18` PC main trunks + secondary forked sub-branches using dual-layer camera-offset pitch-black `SmoothPlastic` core + crimson `Neon` rim halo.
- **Root Colossus (`chick`):** Preserved 6-beam `RootFanHub` firing on ground clashes & pass-through (`0.85s`, `2.15s`, `4.20s`, `6.92s`), cleaned atomically with `folder:Destroy()`.

---

## 2. Visual Evidence (V2 Studio Play)

![V2 4-Panel Storyboard](Storyboard_V2.jpg)

1. `V2_01_BlitzOpening.jpg` — Aggressive opening blitz lunge into Root Colossus (`t ≈ 1.07s`)
2. `V2_02_CloseClash.jpg` — Up-close fierce combat clash with tight dynamic camera (`t ≈ 1.5s`)
3. `V2_03_PassThrough_ImpactFrame.jpg` — **Pass-Through Bisect Manga Impact Frame:** blazing white-crimson cut line across screen, stark B&W silhouette hero crouched in foreground + shattering monster behind + edge-framed radial manga speed-lines!
4. `V2_04_BlackFlash_DetonationImpact.jpg` — **Black Flash Detonation Impact Frame:** stark B&W inverted battlefield, forked obsidian-crimson lightning, razor shards & force streaks ripping out of the monster!

*(Previous V1 silhouette/VFX-OFF proof frames `01_Vault_Landing.jpg` – `06_Grounded_Recovery.jpg` & `Storyboard.jpg` remain in this folder for comparison.)*

---

## 3. Verification & Test Matrix (V2 Final Build)

| Check | Status | Environment / Evidence |
|---|---|---|
| `stylua --check src/client/Modules/SecretDuel.luau` | **PASS** | Windows PC, StyLua 2.7.0, 0 diffs |
| `selene src/client/Modules/SecretDuel.luau` | **PASS** | Windows PC, Selene 0.33.0, **0 errors, 0 warnings, 0 parse errors** |
| `rojo build -o HuntDice-SECRET-BF10-QA.rbxl` | **PASS** | Windows PC, Rojo 7.8.1, `HuntDice.rbxl` untouched |
| Play: `Full10s_Chick` | **PASS** | `dur = 10.065s`, `impactOverlaySeen = true` (`maxContrast = 2.2`), `slashArcSeen = true`, `spatialTearSeen = true`, `minHeroAxis = -9.2` studs behind monster, `explosionDomeSeen = true`, `pillarSeen = true`, `rootActive = true` (6 beams), `cleanOk = true` |
| Play: `ReduceFlash = true` | **PASS** | `impactOverlaySeen = false`, `maxContrast = 0.18`, `maxBright = 0`, `slashArcSeen = true`, `cleanOk = true` |
| Play: `SecretDuelNoVFX = true` | **PASS** | `impactOverlaySeen = false`, `maxContrast = 0`, `sparks = 0`, `cleanOk = true` |
| Play: `Skip_Before` (`0.607s`) | **PASS** | `SecretDuel`, `BlackFlashGrade`, `BFImpactOverlay` destroyed; `DuelCounter`/`DuelFrame` cleared; `ProceduralAnimActive = false`; `CameraType`/`FOV` restored; `0` dirty joints |
| Play: `Skip_DuringImpactFrame` (`6.965s`) | **PASS** | Aborted right inside 3-frame Pass-Through Impact Frame -> `BFImpactOverlay` & all VFX/camera/joints 100% cleaned (`cleanOk = true`) |
| Play: `Skip_DuringDetonation` (`7.765s`) | **PASS** | Aborted mid-Black Flash explosion dome/pillar -> `cleanOk = true` |
| Play: `Skip_After` (`8.619s`) | **PASS** | `cleanOk = true` |
| Particle Budget | **PASS (Static + Play)** | Custom arcs/lightning/explosion domes/pillars/shards/afterimages use **0 particles**; cumulative sparks over entire 10s = `~95` mobile / `177` PC (spread across 9 beats, peak live well under `300` mobile / `1000` PC client cap) |
| Studio MCP `video_capture` / Real Mobile 60 FPS | **NOT RUN** | `video_capture` returned `NoDeviceSupport` in headless Studio session; physical mid-range mobile FPS/touch playtest & full server-committed `Portal -> EggHatch -> Reward` playthrough remain for QA |

---

## 4. Risks & Rollback

- **Risks:**
  - The pass-through exit point (`-16.2` studs behind `c.land`) can briefly clip into a biome corridor wall if a monster is hunted right against the back edge of an arena (purely visual; `HuntCutsceneController` & `cleanup()` restore player/monster cleanly).
  - R6 avatar rig uses the fallback `RootJoint` yaw blend (statically verified; live Play verified R15 `AnimationConstraint`).
- **Rollback:**
  - Restore `src/client/Modules/SecretDuel.luau` from `HuntDice.rbxl` (`StarterPlayerScripts.Modules.SecretDuel`) and rebuild `HuntDice.rbxl`. No other source files were modified.
