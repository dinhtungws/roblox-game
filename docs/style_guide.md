# Hand-painted weapons · Art direction

Use the [current sheet](../assets/models/weapons/collection.png) to identify each item by type, palette and number. Draw new profiles, guards, grips and surface patterns. Use the [audit](weapon_audit.md) for the exact progression and gameplay constraints. The design targets below apply to future concepts and builds. The three images on this page are studies of the supplied references.

## What the idle video establishes

![At five seconds, the chain and hook, violet channel, blue pair and gold frame remain legible through their auras.](weapon-references/idle-05s.png)

*4 Stylised Swords – Roblox Studio*, 5.0 s, cropped to the weapon row. FFmpeg sampled the 11.56 s vertical clip at two frames per second. Full-width crops at 1, 5 and 9 s show stable silhouettes while smoke, glints and orbiting light change position. The clip supplies idle art direction only. Attack timing, chain simulation and cutscene motion cannot be inferred from it.

| Reference | What holds up at a glance | How to apply it |
| --- | --- | --- |
| Red chain | A dark chain bridges a large open space. The hook remains distinct from the blade. A skull-like socket surrounds the red heart. | Give Phoenix a bird-shaped guard and talon hook. Keep daylight inside each link and between hook and blade. Concentrate embers near the heart. |
| Violet blade | Bright silver shoulders surround a deep trough. Two slender rows of glyphs follow the metal inside the border. | Give Dusk a recessed amethyst channel with narrow lit engraving. A dark lip separates silver from the hottest violet. |
| Blue pair | Curved tips, silver ridges and two distinct wrapped grips frame a central gap. Blue travels along the edge. | Let each Rime blade work alone. Match the curve and scale across the pair. A glint in the gap can be temporary. Never join the two guards. |
| Green sword | A broad gold structure retains a precise outline around a saturated green interior. The brightest star sits at the guard. | Keep Seraph’s wing feathers sculpted and readable. Reserve the strongest green for a narrow internal seam and the chest jewel. |

## What the GLBs establish

| Curved lava katana | Thorned lava greatsword |
| --- | --- |
| ![Gold collars, dark diamond wrapping and red edge on a curved katana](weapon-references/lava-katana.png) | ![Thorn-shaped blade, branching orange veins, guard and pommel stones](weapon-references/lava-greatsword.png) |
| `Community 3D Game Asset.glb` | `Community 3D Game Asset (1).glb` |
| 9,990 triangles · 6,193 imported vertices · 4096² maps | 2,993 triangles · 3,459 imported vertices · 2048² maps |
| The long curve, rolled guard edges and stepped gold ferrules carry the form. Dark folds reveal red diamonds. A broken hot edge follows the taper. | Large recurved cutouts and hooked quillons carry the outline. Fine branching cracks, wrap seams and narrow hot borders read from the maps at a much lower triangle count. |

These are orthographic Blender inspection renders with separate lighting. Both imports have one smooth-shaded mesh, one material, one UV layer, a base-color texture, an OpenGL normal texture and a packed metallic-roughness texture. Neither material binds an emissive texture. The hot colors are visible in the base-color images. The katana material is single-sided and the greatsword material is double-sided. Both origins are at zero within 0.004 m of their bounding-box centers. Both weapons lie diagonally in their source frames. Use the art as a reference and measure the grip independently.

**Detail per triangle.** The lower-density example spends geometry on the deep negative spaces below the point. The hairline lava branches stay on the surface. The denser example carries a continuous curve from heel to tip. Give silhouette changes and visible bevels priority over mesh cuts for tiny runes.

## From the current collection to the target

| Feature | Do | Avoid |
| --- | --- | --- |
| Silhouette | At a thumbnail size, make 03 a needle with an open basket, 06 a broad rolling edge with a shell bow, 13 a circle with open space. | A shared straight blade with different colored spikes at its base. |
| Depth | Build a load-bearing spine, a recessed fuller, tapered bevels, a thin cutting lip and a guard that wraps around the tang. Show thickness along the back. | Stacks of flat wedges that disappear edge-on or intersect when the shop rotates them. |
| Guard and pommel | Repeat one motif at different scales. A sun emerging above a guard rim can return as a small half-disc end cap. Give the gem a bezel, rim shadow and contact point. | The same central diamond, starburst guard and pointed pommel on every item. |
| Grip | Leave space for a palm. Paint compression shadows below overlapping bands, raised seams on lit edges and slight wear near the collar. | A stripe pattern on an unshaded block or spikes through the hand. |
| Painted finish | Break a broad plane into cool shadow, saturated middle value and a short warm edge highlight. Paint nicks at the tip and outer corners. | Single-color faces, uniform white outlines, photographic noise or a repeated scratch texture over every surface. |
| Light | Keep the dark backing visible beside a narrow bright seam. Place the hottest highlight in one socket. Let the secondary glow fade toward quiet metal. | Full-face Neon, blown-out white gems, continuous fog around the silhouette or bloom that hides the cutouts. |

### Material and paint sequence

1. **Block the values in grayscale.** Check the profile, grip and largest opening at 96 px. Save the broadest dark area for the structural metal. Give bright trim a clear border where it meets the core.
2. **Separate at least three material reads.** Use dark forged steel, polished gold or silver edging and an inset luminous stone or channel. Add matte leather, silk or cord at the grip. Material masks can share an atlas. Split geometry where movement or independent glow requires it.
3. **Paint large to small.** Lay in directional strokes along the forged planes. Darken under the quillons, around the gem seat and between overlapping plates. Add a reflected strip of core color to the innermost bevel. End bright strokes before the corner and resume on the next plane. Paint two or three purposeful wear marks near contact points.
4. **Make engraving follow structure.** Trace one short repeated glyph family along a fuller or rim, with a dark cut and a narrow catching edge. Keep a quiet stretch of blade beside it. Use shallow normal detail for seams and engraving. Reserve actual cutouts for shapes that must show background.
5. **Finish at delivery scale.** Target a maximum of 1024 × 1024 per final map. Retain base color, a separate emissive mask, metalness and roughness. Keep a tangent normal map for relief where useful. Check padding and seams after downsampling. Broaden features that break into dots. Preserve a darker, rougher grip beside polished metal and a visibly nonmetallic crystal.

### Emission and idle rules

- Paint the emission mask black on leather and structural metal. Use intermediate gray on subsidiary runes and the strongest value on the core. Keep a readable painted version underneath. The separate mask is an additional deliverable beyond the supplied GLBs.
- Check the asset in three passes. With emission off, the blade should still read as forged. With the mask alone, the motif should be recognizable. With aura on, the silhouette, hand opening and pommel should stay readable against both pale snow and a dark shop stage.
- Use one characteristic motion per item, such as a rising ember on Dawn, opposing frost wisps on Rime or a star following Astral’s rim. Save the brightest glints for brief peaks. Keep particles separate from the concept outline and painted textures.
- The existing preview uses projected glow along a contour. A new silhouette needs a matching contour. Verify the eventual emissive material path in Studio before relying on it. The [Forge GUI inventory](forge_mcp_capabilities.md) exposes no dedicated emissive-map control.

## Distinct silhouettes across the collection

| Slots | Keep the families distinct |
| --- | --- |
| 01–03 | Dawn has a curved edge and round sunrise guard. Moonfang is short, with a crescent cut through its guard. Gale has a long thrusting point and a spiral knuckle bow. |
| 04–06 | Dusk has parallel silver shoulders and a deep center. Sunfire has two opposed cutting faces and a central furnace. Tidal has one curved edge and a scallop-shell basket with small pink coral accents. |
| 07–09 | Frostfang is a single heavy, broken glacier. Rime is a matched pair of slim hooked fangs. Storm has squared striking faces and insulated coils around a lightning chamber. |
| 10–12 | Rift bends around an open fork. Dragon has a forward-heavy blade and one serrated spine. Phoenix has a continuous flame wave and a separate chain ending in a talon. |
| 13–15 | Astral surrounds open air with an orbital rim. Seraph spreads wings horizontally. Glacial rises vertically in a crown with long crystalline side prongs. |

Keep the starter as carefully painted as the reward. Increase the number of layers, secondary ornaments and idle intensity with rarity. Preserve 14 as Secret and 15 as the individual Mythic event design.

## Review before any future import

- Target **6,000–12,000 triangles per complete equipped design**. Count both Rime blades in the pair. Use the brief’s 20,000 per MeshPart ceiling as a project constraint. Check topology after triangulation. Do not add invisible triangles just to hit a number.
- Set the Blender origin at the palm center, with the blade along +Z. For a ring, keep the hand pivot and rotation center distinct. For the axe and hammer, center the head above the shaft. Convert to the game’s local +Y reach and compare the tip with the [measured offsets](weapon_audit.md#geometry-and-motion).
- Inspect front, three-quarter, edge and back views. Reject a fused chain, closed ring, joined pair, missing grip, floating trim without a mount, softened point or a blank reverse face. Require clean separation of the Rime hands, Astral rim and Phoenix chain for later movement.
- At shop scale compare the old sheet, the new concept and the 5 s reference. At hand scale verify the wrap, guard depth, jewel seating, fullers and edge wear. Reject variants that depend on glow to hide a flat face or unclear silhouette.
