# Prism Armory · Blender pilot

[Compare A and B](weapon-pilot/review.html) · [Open model folders](../assets/models/weapon_pilot/)

![Six Blender renders with paired A and B options](weapon-pilot/lineup.png)

Open `docs/weapon-pilot/review.html` after extracting the whole archive. Select a weapon and switch between front and angled views. Click the image to enlarge. These are offline Blender renders. The original PNG is the first column.

## Selection notes

I recommend **01B, 08A and 13B** for a first Studio test. All six were built locally from new geometry with the cleaned concepts as paint sources. Zero ForgeGUI credits were used.

- **Dawn Katana** · B makes the rising sun readable at shop scale. A preserves the compact circular guard in the painting and would be the better fit if the starter needs to look understated.
- **Rime Fangs** · A keeps the wolf profile clear when the weapons cross. B adds horn details along the side of each guard, with less clearance near the forearms. Check the training pose before choosing B.
- **Astral Chakram** · B lights the engraving and carries four secondary blades. A keeps the four large fins distinct, particularly on a small screen.

| Variant | Total triangles | Model | Renders |
| --- | ---: | --- | --- |
| 01A · First Light | 7,440 | [GLB](../assets/models/weapon_pilot/01A_dawn_katana/01A_dawn_katana.glb) · [Blend](../assets/models/weapon_pilot/01A_dawn_katana/01A_dawn_katana.blend) · [FBX](../assets/models/weapon_pilot/01A_dawn_katana/01A_dawn_katana.fbx) | [Front](weapon-pilot/01A_front.png) · [Angle](weapon-pilot/01A_angle.png) |
| 01B · Solar Crown | 10,248 | [GLB](../assets/models/weapon_pilot/01B_dawn_katana/01B_dawn_katana.glb) · [Blend](../assets/models/weapon_pilot/01B_dawn_katana/01B_dawn_katana.blend) · [FBX](../assets/models/weapon_pilot/01B_dawn_katana/01B_dawn_katana.fbx) | [Front](weapon-pilot/01B_front.png) · [Angle](weapon-pilot/01B_angle.png) |
| 08A · Wolf Song | 9,792 | [GLB](../assets/models/weapon_pilot/08A_rime_fangs/08A_rime_fangs.glb) · [Blend](../assets/models/weapon_pilot/08A_rime_fangs/08A_rime_fangs.blend) · [FBX](../assets/models/weapon_pilot/08A_rime_fangs/08A_rime_fangs.fbx) | [Front](weapon-pilot/08A_front.png) · [Angle](weapon-pilot/08A_angle.png) |
| 08B · Winter Hunt | 10,912 | [GLB](../assets/models/weapon_pilot/08B_rime_fangs/08B_rime_fangs.glb) · [Blend](../assets/models/weapon_pilot/08B_rime_fangs/08B_rime_fangs.blend) · [FBX](../assets/models/weapon_pilot/08B_rime_fangs/08B_rime_fangs.fbx) | [Front](weapon-pilot/08B_front.png) · [Angle](weapon-pilot/08B_angle.png) |
| 13A · Meridian | 9,408 | [GLB](../assets/models/weapon_pilot/13A_astral_chakram/13A_astral_chakram.glb) · [Blend](../assets/models/weapon_pilot/13A_astral_chakram/13A_astral_chakram.blend) · [FBX](../assets/models/weapon_pilot/13A_astral_chakram/13A_astral_chakram.fbx) | [Front](weapon-pilot/13A_front.png) · [Angle](weapon-pilot/13A_angle.png) |
| 13B · Eclipse | 11,776 | [GLB](../assets/models/weapon_pilot/13B_astral_chakram/13B_astral_chakram.glb) · [Blend](../assets/models/weapon_pilot/13B_astral_chakram/13B_astral_chakram.blend) · [FBX](../assets/models/weapon_pilot/13B_astral_chakram/13B_astral_chakram.fbx) | [Front](weapon-pilot/13B_front.png) · [Angle](weapon-pilot/13B_angle.png) |

## Geometry and textures

- Each folder contains a scene with packed textures, a GLB, an FBX, five PNGs and a manifest with the original inventory ID, triangle counts, part origins and tip placement. The grip is the authoring origin. Blender uses meters with +Z toward the tip. The GLB exports +Y up. Scale assumes 3.57 studs per meter.
- The blades have tapered solid sections and ridges. The guards, grip wraps, collars, gems and rotating assembly use separate modeled forms. The UVs reuse the supplied painting across opposite faces. The reverse repeats the front artwork. Side and trim colors use generated paint strips. This setup shares texture space and is unsuitable for a unique full-surface light bake without a second UV layout.
- **GLB is the preferred exchange file.** BaseColor and Emissive use sRGB. MetalRough uses linear data, with roughness in green and metalness in blue. Standalone Roughness and Metalness maps are supplied for separate material slots. All are 1024 × 1024. FBX reimport showed two linked images. Use the separate maps if the destination drops material channels.
- Rime totals include both hands. Objects prefixed `Right_` belong to the primary hand. `Left_` objects share a second local grip, offset for display. Move each group as a unit. Astral's `Carrier` uses the palm origin. `Orbit` rotates about the center, on Blender's local Y axis. Move `StarTracks` with it for B. `Polaris` is the center stone and compass.
- Mesh pieces form closed shells that overlap at mounting points. They are intended for game assembly. The cuts are static. No movement, live aura, particles, trails, animation, hit logic, Roblox uploads, Studio changes, or shop fixes are included.

## Verification

The [checker](../tools/blender_scripts/check_weapon_pilot.py) reopened all six Blender scenes, six GLBs and six FBXs. All 18 matched their expected part counts, triangle counts, local pivots and dimensions across formats. It checked UV bounds and rejected zero-area faces. Blender and GLB retained all three linked material textures. The six complete designs fit the requested 6,000–12,000 triangle budget.

From the repository root, use the following commands to check the files or rebuild the models from the [builder](../tools/blender_scripts/gen_weapon_pilot.py). The second command overwrites the pilot exports and the twelve individual preview renders. The lineup and comparison page are snapshots of this review round.

```powershell
blender --background --factory-startup --python-exit-code 1 --python tools/blender_scripts/check_weapon_pilot.py
blender --background --factory-startup --python-exit-code 1 --python tools/blender_scripts/gen_weapon_pilot.py -- --render
```

Before production use, verify the chosen variants' scale, emissive appearance, left/right grip alignment, ring clearance, mobile performance and shop thumbnails in Studio. These remain untested.
