---
name: roblox-sword-vfx
description: Use for any sword swing/trail/hit VFX and sword previews.
---

Each sword config = {color, color2, trail, arc, impact, aura, sound}. Build from:
- Trail: 2 Attachments on blade, Lifetime ~0.25, color gradient, Transparency 0→1, LightEmission 1, taper width.
- Slash arc: crescent MeshPart (Neon, additive look) spawned on the "Hit" marker, scale up + fade 0.2s.
- Impact: ParticleEmitter burst (12-30), expanding shockwave ring, Highlight flash on target, hit-stop 0.08s, camera shake.
- Aura (higher rarity): ambient emitters on the blade + PointLight.
- Bloom in Lighting so glow reads. Pool VFX objects; reduced version for other players' swords. Every rarity clearly stronger than the one below.
