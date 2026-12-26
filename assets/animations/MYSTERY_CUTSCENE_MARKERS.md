# Mystery Cutscene Animation & Marker Sheet (Role 05 — #71 ANTI-1222-MYS)

Cutscene module: `src/client/Modules/MysteryCutscene.luau`
VFX module: `src/client/Modules/VFX/MysteryVFX.luau`
Duration: **10.00 seconds** at normal speed (`1.0x`, independent of repeat-hunt speedup).
Sample rate reference: **30 FPS** (300 frames).

## Rig Contracts
- **Player Avatar**: R15 / R6 procedural Motor6D pose solver (`ProceduralAnim` + custom pose keyframes with guaranteed neutral reset via `Maid`).
- **Mystery Monster**: Articulated `MonsterRig` (`RootHip`, `Head`, `Arm_L/R`, `Leg_L/R`, `Wing_L/R`, `Tail1/2/Tip`). Every original `C0` is captured before animation and restored cleanly on exit or Skip.

## Timeline & Animation Markers

| Marker | Frame (30 FPS) | Time (s) | Camera & Movement | Player Pose | Monster Animation | VFX / Audio Cue |
|---|---:|---:|---|---|---|---|
| `RiftOpen` | 0 | 0.00 | Low Dutch-angle upward tilt (`FOV 62 -> 56`), target portal overhead | Guard-ready stance, blade held high across chest | Hidden inside overhead cosmic portal | Cosmic sky tint (`ColorCorrection` + `Bloom`), swirling dimensional vortex rings + rift lightning arcs, `WindWhoosh` |
| `AnomalyBanner` | 18 | 0.60 | Slow push-in past hunter's shoulder | Slight recoil + sword brace | Rift pulses brightly overhead | Top banner `??? ANOMALY DETECTED ???`, ground rune circle expands |
| `PortalDescent` | 78 | 2.60 | Sweeping 210° crane orbit (`Sine/Quad`) | Hunter steps back & tracks descending silhouette | Mystery monster descends smoothly from `+18 studs` to ground in dark-violet glowing cocoon silhouette, wings/limbs tucked | Prism cocoon shell + orbiting golden rune rings + starlight cascade |
| `AwakenCoil` | 138 | 4.60 | Tight dramatic zoom-in (`FOV 56 -> 38`) | Low anticipation crouch | Monster coils inward (`squash`), head dips, wings/arms fold tight | Energy draw-in motes converging into core, rising chime cue |
| `AwakenRoar` | 175 | 5.85 | **3-frame Impact Flash** (0.10s) -> quick pull-back (`FOV 38 -> 52`) | Heroic brace + blade sweep salute | Explosive stretch & roar: head rears back `+26°`, wings/arms fling wide `±48°`, body surges upward | Dimensional shatter dome + prism burst + **true 3D colored Mystery model revealed** + `HeroLand` + `RewardFanfare` |
| `TitleSlam` | 186 | 6.20 | Heroic low-angle framing both hunter & Mystery creature | Victory blade flourish (`Action` pose) | Majestic idle hover/breathing + gentle wing/tail sway | Banner slam `★ MYSTERY DISCOVERED ★` + Name + Rarity + Size/Mutation + `[1 IN 500]` |
| `ShowcaseOrbit` | 228 | 7.60 | Smooth 360° turntable showcase orbit (`FOV 50`) | Idle victory pose | Continuous smooth `MonsterRig` breathing, wing flap & tail wave | Peaceful orbiting rune rings + starlight motes within mobile ≤300 / PC ≤1000 budget |
| `Recover` | 300 | 10.00 | Fade & clean handoff | Neutral pose restored | Preview stage destroyed via `Maid` | Lighting, Camera (`CameraType`, `FOV`, `CFrame`), HUD, and character control 100% restored; `OnCommitResult()` invoked idempotently |

## Skip & Cleanup Guarantees
- `MysteryCutscene.RequestSkip()` / `Abort()` sets cancelled flag, exits timeline immediately, calls `Maid:DoCleaning()` (restoring Lighting, Camera, Player Motor6Ds, destroying all VFX/stage models/UI), and triggers `OnCommitResult()` exactly once.
