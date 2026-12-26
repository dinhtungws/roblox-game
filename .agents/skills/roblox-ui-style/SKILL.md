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

## Visual QA for a supplied video

1. Sample stable frames for each tab and the start, midpoint and end of transitions. Compare positions and sizes relative to the modal rectangle.
2. Record header, scroll area, card count, preview scale, actions and overflow decorations. Preserve the game’s real offers, odds and purchase routes.
3. Keep moving decorations on an unclipped layer separate from scrolling cards. Share an update loop for ViewportFrame scenes while visible. Check pivots, camera framing, leg motion and cleanup.
4. Run StyLua, Selene and Rojo. In Play, use the HUD to capture Index filters and details, store banners and scrolled offers, and every Pass tab. Check locked and claimed items, close/reopen and touch targets on supported orientations.
5. Compare Studio captures with the selected frames. Fix overlaps, spacing, truncation, clipped shadows or absent art and recapture changed states. Document differences and distinguish static checks from Play tests. Keep captures outside the Rojo source tree.
