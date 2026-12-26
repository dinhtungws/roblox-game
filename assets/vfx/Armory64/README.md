# Armory64 · VFX 06
Original local procedural animation for Blade Hunt by Codex, based on the 14 user-supplied Gemini GIFs (prefixes below). ParticleFX preset library consulted. No embedded GIF pixels, third-party textures or cloud uploads. Rebuild with Node 24 via node build.cjs.
Each PNG is a transparent 2048 square, 8×8 row-major, 64 frames. Studio client test uses ParticleEmitter Loop at 20 FPS, locked, zero speed, LightEmission 1. Each sheet lasts 3.2 s versus 3 s in source. One particle per mesh, two for Rime. Filenames and reference mapping follow Balance order.

| PNG | GIF | Mesh |
|---|---|---|
| Moonfang | a8a5 | iron_kunai_blade |
| Gale | b08f | gale_wind_katana |
| Dusk | f7d9 | dusk_mace |
| Sunfire | 13ad | sunstone_cleaver |
| Tidal | b1c3 | coral_fan |
| Frostfang | 125a | frostbite_greatsword |
| Rime | 6785 | twin_fang_blades |
| Storm | 5175 | stormbreaker_odachi |
| Rift | 97fc | void_rift_katana |
| Dragon | 9fcd | dragon_halberd |
| Phoenix | c3e5 | crimson_demon_blade |
| Astral | ae77 | astral_chakram |
| Seraph | 8e6b | celestial_rail_blade |
| Glacial | 88a3 | glacial_sovereign |

Windows Studio VIS40Preview local Play. PASS 15 emitter texture fetch callbacks and 14 visible previews. Studio video uses fixed front camera and display meshes. No combat, mobile, frame-time or persistence tests. Stop Play to restore camera and HUD. Local texture copies in Studio content/textures/BHArmory64 can be removed after testing. No source runtime edits or published IDs.
