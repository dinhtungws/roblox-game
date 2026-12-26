---
name: roblox-ui-style
description: Use whenever creating or editing ANY Roblox UI (panels, buttons, HUD, shops, index) or sword/hit VFX, so the result matches a polished cartoon voxel mobile-game look.
---

DESIGN TOKENS
- Font: FredokaOne (fallback LuckiestGuy). Text = white, UIStroke black thickness 2-3.
- Panel: body #12162B, UICorner 16, outer UIStroke 4px (gold or rarity color), inner highlight strip on top 40% (white, transparency 0.85), fake drop shadow (same frame offset (0,6), black, transparency 0.6).
- Buttons: UIGradient (light top → dark bottom), 3D bottom lip (darker frame 6px), hover scale 1.06 / press 0.94 via TweenService (Back/Quad easing), click sound.
- Rarity colors: Common #9AA3B2, Uncommon #4ADE80, Rare #38BDF8, Epic #A855F7, Legendary #FACC15, Mythic #F43F5E, Divine = gold rainbow gradient, Secret = black + rainbow stroke.
- Use ImageLabels with SliceCenter (9-slice) for frames when I provide PNGs in /assets. Use ViewportFrame to show real 3D models (animals, swords, biome minis) instead of flat icons.
- Always use UIScale/UIAspectRatio so it works on phone + PC. Never show raw numbers: abbreviate (K, M, B, T).

RULES
- Never use default grey Roblox frames, default fonts, or text without stroke.
- Tooltips must be small and never cover the thing they describe.
- After every UI change, run the Visual QA workflow before reporting done.
