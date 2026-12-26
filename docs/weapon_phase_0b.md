# Weapon concepts · Phase 0b

**Ready for review.** No 3D jobs, uploads, remeshes, publications, or Studio edits. ForgeGUI credits used in this phase were **0**. The six proposed pilot requests remain on hold.

[Clean PNG folder](../assets/concepts_clean/) · [Originals](../assets/concepts/) · [Full preview](weapon-references/clean-concepts.png) · [MCP signatures](forge_mcp_capabilities.md)

## Source image problems only

| Affected originals | Finding | Handling |
| --- | --- | --- |
| 01–15 | The gray background is fully opaque despite the RGBA file mode. It varies slightly in tone. Some images have exterior particles or glows that would obscure the contour. | Removed the backdrop and detached effects. Kept the painted light on the weapons. |
| 01–13 and 15 | White Gemini sparkle at lower right. | Removed with the background. |
| 14 Emerald Seraph | The same sparkle is at upper left. | Removed with the background. |
| 09 Storm Maul and 12 Phoenix Flamberge | 1790 × 2240 is two pixels narrower than exact 4∶5 at this height. | Normalized the padded canvas to 4∶5 without stretching either design. |

## Clean files and verification

Pillow and NumPy were used locally. The output keeps the original filenames and subject pixel scale. Each canvas uses the intended 2∶3, 4∶5 or square aspect ratio. The weapon’s bounding box is centered within one pixel, including the chain for 12 and both hands for 08. Transparent margins are at least 6.2% on each side. The labeled preview below is for review only.

![The 15 transparent weapons displayed on dark backgrounds for contour review](weapon-references/clean-concepts.png)

I reopened the PNGs, checked both sparkle corners for zero alpha and verified that transparent pixels contain no hidden background RGB. I compared all 15 original SHA-256 digests with their pre-cleaning values. The pair retains two disconnected blades. The chain and ring retain their open spaces. The other 14 silhouettes each form a single connected subject. Exterior wisps and isolated flame flecks can be referenced in the originals when building idle effects later.

## Forge GUI MCP findings

These observations come from the current tool descriptions and the free `asset_capabilities` response, version `asset-capabilities-v6`. They describe available controls. No paid test was used to infer undocumented behavior.

| Question | Verified interface |
| --- | --- |
| Provider and version | `generation_model_3d` describes a “private provider pipeline”. No model name or version selector is exposed. The descriptions for `generation_status` and `generation_list` do not promise a provider version. Meshy 7.1 is unconfirmed. `animation_actions` reports a provider for a rigging job, which cannot identify the generator for these weapons. |
| Inputs | `generation_model_3d` requires `prompt` and optionally accepts `reference_asset_ids`. Prompt-only and prompt-with-references requests are available. A dedicated image-only conversion, guaranteed reconstruction, camera labels, and ordered front/side/back views are undocumented. A list of references alone does not establish multiview reconstruction. |
| Image intake | `image_upload_authorize` and `image_upload_register` are free. The former authorizes a PNG, JPEG or WebP transfer. After transferring the bytes, the latter verifies them and returns an owned image reference. A local path is insufficient. Use `reference_asset_ids` for the object. Keep `style_reference_asset_ids` for appearance. |
| Textures | `generation_model_3d` promises a textured model and offers `quality` values `standard` and `high`. It exposes no map selection, PBR switch, texture resolution, or guarantee of emissive, normal, metallic or roughness maps. `asset_capabilities` lists color, tangent normal, roughness and metalness for a separate tiled texture preparation route. Mesh UV validation is unavailable. Those roles are no guarantee about generated GLBs. |
| Geometry | No initial polycount setting. `generation_remesh_3d` accepts `source_job_id`, `request_id`, `target_polycount`, optional `topology` of `triangle` or `quad` and optional `run_id`. Its numeric range and UV or material preservation are unspecified. No remesh requests are budgeted. |
| Other controls | No symmetry toggle, negative prompt field, reference-count ceiling or numeric prompt-length limit is documented for the 3D tool. Its optional `pose_mode` supports A/T poses. The 450-character limit belongs to `generation_sound_effect` only. |
| Output | Omitted or direct delivery returns file results without publication. The model description explicitly identifies a finished GLB for Roblox publication. There is no format selector or promised FBX, OBJ, STL or separate texture bundle. `artifact_publish` supports an owned GLB as a Roblox Model with a selected Personal connection. |
| Cost | No numeric standard, high, reference-assisted, text-only or remesh rate appears in the tool descriptions. No quote tool was found. The free `generation_list` lookup returned no successful MCP model jobs for a historical comparison. |

**Recommended fallback.** For each variant use one clean front reference and a concise description of the depth, bevels, materials and reverse face. If object references are unsupported or ignored, use text-only generation as a starting shape and match the original silhouette in Blender. For the chakram, prioritize a circular rim and open spokes. For Rime, use one blade and mirror the selected result for the second hand. Inspect actual maps before planning any emissive work. Any extra jobs beyond six require a new decision.

## Saved shop versus current code

Read-only inspection of **Slash an Animal (Alpha)**, place `81409222206955`, in Edit mode. The parent is `Workspace.Lobby.MarketStalls`. [WorldBuilderService](../src/server/Services/WorldBuilderService.luau#L982) creates the names in the last column.

| Object | Saved in Studio | Expected by current code or fresh builder |
| --- | --- | --- |
| Model | `SwordShopStall` | `WeaponShopStall` |
| Tag on `StallPad` | `OpenSwordShopStation` | `OpenWeaponShopStation` |
| Prompt name and action | `OpenSwordShopPrompt` · Open Sword Shop | `OpenWeaponShopPrompt` · Open Weapon Shop |
| Left rack | `LeftSwordRack` · `wooden_katana`, `iron_kunai_blade`, `gale_wind_katana` | `LeftWeaponRack` · `wooden_katana`, `dusk_mace`, `gale_wind_katana` |
| Right rack | `RightSwordRack` · `stormbreaker_odachi`, `crimson_demon_blade`, `celestial_rail_blade` | `RightWeaponRack` · `dragon_halberd`, `astral_chakram`, `celestial_rail_blade` |
| Display model and attribute | `DisplaySword_<id>` with `SwordId` | `DisplayWeapon_<id>` with `WeaponId` |

**Why this matters.** The saved lobby has WorldVersion 19 and BiomeWaypoints exists. The [normal startup branch](../src/server/Services/WorldBuilderService.luau#L2451) can reuse that lobby. The enabled 15-stud prompt has the wrong parent tag for [PlotUIController](../src/client/Controllers/PlotUIController.luau#L1078). The controller locates a prompt by class on a tagged pad. The prompt name itself is cosmetic. [HUD teleport](../src/client/Controllers/HUDController.luau#L1327) looks for the new model name. The [walk-away check](../src/client/Controllers/ShopUIController.luau#L797) returns false if the model is missing.

Even if the UI opens, [ShopUIController](../src/client/Controllers/ShopUIController.luau#L599) sends the catalog ID to `BuyWeapon`. [EconomyService](../src/server/Services/EconomyService.luau#L559) looks for the exact new stall name before checking distance. A missing model returns false and blocks new cash purchases with “Walk up to the Weapon Shop stall to buy weapons!” even on the pad. The pad is about 7.6 studs from the existing model pivot, inside the 28-stud server threshold. Selecting an already owned item returns before that check. The separate Blizzard and Snowflake exchanges use other paths.

**Smallest fix, proposed only.** Rename the saved stall to `WeaponShopStall` and replace the tag on its `StallPad` with `OpenWeaponShopStation`. Those two edits restore the lookup and prompt binding. Prompt text and display names can be aligned separately. Keep the saved weapon IDs, server checks, prices and world version intact. No rebuild is needed for these two edits.

**Later verification.** In a disposable test copy, confirm the HUD finds the stall, the pad opens the modal, a funded test profile can buy an eligible item near the pad, the server still rejects a new purchase outside 28 studs, and owned equipment still works. No playtest or transaction was run here.

## Proposed pilot · approval pending

Use `generation_model_3d` with high quality and direct file delivery. The schema has no count parameter. Each variant requires a unique request. No paid remesh, rig, animation, publication or retry is included.

| Reference | Variant A | Variant B | Requests | Rough credits |
| --- | --- | --- | ---: | ---: |
| [01 Dawn Katana](../assets/concepts_clean/01_dawn_katana.png) | Match the curve, sunrise disc and wrap | Give the guard more depth and the bevel a sharper transition | 2 | ~6,000 |
| [08 Rime Fangs](../assets/concepts_clean/08_rime_fangs.png) | Isolate one blade for the reference and preserve the hooked profile | Emphasize the layered wolf guard and carved frost channel on one blade | 2 | ~6,000 |
| [13 Astral Chakram](../assets/concepts_clean/13_astral_chakram.png) | Match the ring and spoke openings | Emphasize the bearing gap and beveled rotating rim | 2 | ~6,000 |
| **Total** | | | **6** | **~18,000** |

The [ForgeGUI plans calculator](https://forgegui.com/plans) estimates 90,000 credits monthly for “3D models” at “About one a day”. Assuming 30 outputs in 30 days gives **about 3,000 per model**. This is a generic planning figure. The calculator does not distinguish MCP quality tiers or input modes. The actual high-quality charge can differ. This estimate is neither a rate quote nor a spending cap.

After approval, compare the two variants per weapon for clean front and back geometry, openings, grip proportions, paint and map quality. Keep the original GLBs and record requests and outcomes in `assets/meshy_log.json`. No generation is authorized by this plan.
