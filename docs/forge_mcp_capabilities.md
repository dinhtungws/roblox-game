# Forge GUI MCP capabilities for the weapon collection

**Phase 0 · 40 callable tools · `asset-capabilities-v6` · 0 generation requests**

I queried `asset_capabilities` and checked MCP history with `generation_list` for “Dawn Katana”. The search returned no matching successful jobs. A search by that phrase cannot rule out older assets under a different title. No concept, GLB or video was uploaded. No job, style, project, publication or run was created.

## Decisions for this collection

- **Provider and quality.** `generation_model_3d` accepts `quality="high"`, text, owned image references and a style. ForgeGUI controls the provider. The interface cannot select or verify Meshy 7.1, request specific PBR channels, set a texture resolution or guarantee a grip pivot. Inspect actual output before accepting it. There is no reason to use a Meshy key or REST call here.
- **Image input.** Once concepts are ready and a later phase is authorized, authorize the image, transfer its bytes using the returned signed instructions, then register the upload. Use the resulting owned image ID or MCP artifact reference. A local path alone will not work. No general GLB upload or local mesh preparation tool is advertised in this session.
- **Review before publication.** Omitted delivery and `mode="direct"` return files only. For two or three variants the model tool needs two or three separate requests per weapon. State the count before each batch and log each generation in `assets/meshy_log.json`. No per-job credit price or balance enquiry is exposed. Phase 0 has no generation log entries.
- **Keep the original result.** Before remeshing, inspect silhouette, topology, UVs, maps and any connected elements. Remeshing has its own request. The account lists a GLB preparation route, but this tool inventory contains no callable `asset_prepare`. Plan for local Blender inspection and finishing. Mesh UV validation is unavailable.
- **Publishing is separate.** New Roblox publications require an eligible Personal `connection_id` and `publication:write`. Confirm the intended creator and permission before publishing. Processing, moderation, experience access and Studio placement are distinct checks. An asset ID alone proves none of the latter three.

## Reading the inventory

Names omit the connector prefix `mcp__forge_mcp__`. Each block gives the full input object. A question mark marks an optional field. Strings used as reference IDs must resolve to the expected owned asset type. Duplicate string unions are collapsed. Unlisted limits are unknown. Each `request_id` is a stable idempotency key for exactly one set of arguments.

**Failure handling.** Check status before retrying. Never regenerate an `outcome_unknown` job. If ForgeGUI returns `insufficient_credits` or an upgrade URL, stop paid calls and direct the owner to [ForgeGUI plans](https://forgegui.com/plans). After replenishment the refused request needs a fresh ID.

## Capabilities and models

### asset_capabilities

Free account check for available routes, profiles and limits. The route snapshot below came from this call.

```ts
{}
```

### generation_model_3d

Text or owned image references plus a required prompt. Returns a textured model. Use direct delivery for review. No provider selector, output count, mesh budget, texture size, map switches or multi-part control is exposed.

```ts
{
  delivery?: { mode: "direct"; } | { connection_id?: string; mode: "publish"; platform: "roblox"; };
  game_style?: string;
  pose_mode?: "a-pose" | "t-pose";
  prompt: string;
  quality?: "standard" | "high";
  reference_asset_ids?: Array<string>;
  request_id: string;
  run_id?: string;
  style_brief?: string;
  style_id?: string;
  style_reference_asset_ids?: Array<string>;
  style_version?: number;
}
```

### generation_remesh_3d

Requires an owned 3D job. Specify the target polygon count and optionally topology. The numeric range and texture retention guarantees are unspecified. Count final triangles independently.

```ts
{
  request_id: string;
  run_id?: string;
  source_job_id: string;
  target_polycount: number;
  topology?: "quad" | "triangle";
}
```

### generation_rig_3d

An owned 3D result can receive a provider rig and preview walk/run clips. Roblox R15 retargeting is outside this operation.

```ts
{
  request_id: string;
  run_id?: string;
  source_job_id: string;
}
```

### animation_actions

Free lookup of validated actions, provider and immutable catalog version for a successful owned rig job.

```ts
{ source_job_id: string; }
```

### generation_animate_3d

Pass the rig job, action_key and matching catalog_version together. Omit the deprecated action_id and animation selectors in that case. The clip targets the provider rig.

```ts
{
  action_id?: number;
  action_key?: string;
  animation?: string;
  catalog_version?: string;
  request_id: string;
  run_id?: string;
  source_job_id: string;
}
```

## Images and audio

### image_upload_authorize

Free signed authorization for a bounded PNG, JPEG or WebP transfer. Supply the actual byte count. The accepted byte ceiling is unspecified in this declaration.

```ts
{ byte_size: number; content_type: "image/png" | "image/jpeg" | "image/webp"; }
```

### image_upload_register

Free verification of transferred bytes. Registers an immutable owned image. The upload ID comes from authorization.

```ts
{ upload_id: string; }
```

### generation_image

Use thumbnail for full-bleed 16∶9, icon_gfx for square art and mixed for one transparent GUI cutout. Multiple mixed results vary the same subject. Only thumbnail, icon_gfx, pixel_item, roblox_badge, roblox_gamepass and profile_icon support style images. Other families require text_only. A style pins its ID and version. Up to four extra style references, six content and style references combined. Style images apply by default when the style contains references. No numeric count ceiling is declared.

```ts
{
  count?: number;
  game_style?: string;
  prompt: string;
  reference_asset_ids?: Array<string>;
  request_id: string;
  run_id?: string;
  style_application?: "text_and_images" | "text_only";
  style_brief?: string;
  style_id?: string;
  style_reference_asset_ids?: Array<string>;
  style_version?: number;
  type: "thumbnail" | "icon_gfx" | "pixel_item" | "pixel_texture" | "roblox_badge" | "roblox_gamepass" | "profile_icon" | "clothing_shirt" | "clothing_pants" | "roblox_skin_template" | "mixed";
}
```

### generation_gui

Produces a GUI image. Studio insertion is separate. Count and reference limits are unspecified.

```ts
{
  count?: number;
  prompt: string;
  reference_asset_ids?: Array<string>;
  request_id: string;
  run_id?: string;
  type?: "gui_icon" | "gui_frame" | "gui_panel" | "gui_button" | "gui_asset";
}
```

### enhance_prompt

Prompt refinement for thumbnail or icon mode.

```ts
{
  game_style?: string;
  mode: "thumbnail" | "icon";
  prompt: string;
  request_id: string;
  run_id?: string;
}
```

### drawing_reference

Reinterprets an owned sketch. Geometry and identity may change.

```ts
{
  prompt?: string;
  request_id: string;
  run_id?: string;
  sketch_asset_id: string;
}
```

### remove_background

Requires an owned image.

```ts
{
  image_asset_id: string;
  request_id: string;
  run_id?: string;
}
```

### auto_separate

Splits owned composite images. Requires an existing owned asset separation project.

```ts
{
  image_asset_ids: Array<string>;
  project_id: string;
  request_id: string;
  run_id?: string;
}
```

### generation_music

Direct delivery allows up to 600 s. Roblox delivery requires less than 420 s. Loopable asks for a loop-friendly composition without seam verification. Each output has its own publication status.

```ts
{
  count?: number;
  delivery?: { mode: "direct"; } | { connection_id?: string; mode: "publish"; platform: "roblox"; };
  instrumental?: boolean;
  loopable?: boolean;
  music_length_seconds?: number;
  music_mood?: string;
  prompt: string;
  request_id: string;
  run_id?: string;
}
```

### generation_sound_effect

Prompts longer than 450 characters are shortened. Direct delivery returns files. Integrated publication tracks each retained MP3 independently.

```ts
{
  audio_category?: "ui" | "combat" | "ambient" | "movement" | "collectible" | "notification" | "default";
  count?: number;
  delivery?: { mode: "direct"; } | { connection_id?: string; mode: "publish"; platform: "roblox"; };
  duration_seconds?: number;
  loopable?: boolean;
  prompt: string;
  request_id: string;
  run_id?: string;
}
```

## History and discovery

### generation_list

Free MCP job history, newest first. Defaults to succeeded and 25 entries, maximum 100. Follow the cursor. The history filter includes asset_prepare even though this session exposes no such call.

```ts
{
  conversation_id?: string;
  created_after?: string;
  created_before?: string;
  cursor?: string;
  limit?: number;
  project_id?: string;
  query?: string;
  status?: "succeeded" | "failed" | "outcome_unknown" | "queued" | "running" | "any";
  tool?: Array<"generation_image" | "generation_gui" | "generation_model_3d" | "generation_rig_3d" | "generation_remesh_3d" | "generation_animate_3d" | "generation_sound_effect" | "generation_music" | "remove_background" | "enhance_prompt" | "drawing_reference" | "auto_separate" | "asset_prepare">;
}
```

### generation_status

Read an owned job for state and full result URLs. Keep signed URLs private.

```ts
{ job_id: string; }
```

### generation_retry

Only for a known retryable failure. Check status first and follow the credit and unknown-outcome rules above.

```ts
{ job_id: string; }
```

### personal_assets_search

Free search of completed website and chat generations by prompt or title. Returns reusable references and eligible publishing types. Use generation_list for MCP jobs.

```ts
{ asset_kind?: "model" | "image" | "audio"; cursor?: string; limit?: number; query?: string; }
```

### personal_asset_details

Free lookup of a completed website or chat generation by artifact reference. Includes prompt and owned output URLs.

```ts
{ artifact_ref: string; }
```

### library_search

Public published catalog. Interpret an empty result only when search_status is complete.

```ts
{ limit?: number; query: string; }
```

### library_details

Look up a public search-result slug. Private and moderation-ineligible assets are excluded.

```ts
{ slug: string; }
```

### toolbox_search

Roblox Toolbox search. Check search_status for complete, partial or stale coverage.

```ts
{ asset_type?: "Model" | "Decal" | "Audio" | "Mesh" | "Plugin" | "Animation"; query: string; role?: string; }
```

## Projects and styles

### project_create

Free private project creation or exact replay for asset separation. Requires generation:write.

```ts
{
  name: string;
  purpose: "asset_separation";
  request_id: string;
}
```

### project_list

Free paginated list of owned separation projects.

```ts
{ cursor?: string; limit?: number; }
```

### style_create

Free creation of an immutable owned style revision with owner-scoped reference deduplication.

```ts
{ detailed_brief: string; name: string; reference_asset_ids?: Array<string>; }
```

### style_revise

Free append of an immutable style revision. Pass the expected current version and reference list.

```ts
{ detailed_brief: string; expected_version: number; reference_asset_ids: Array<string>; style_id: string; }
```

### style_get

Read an owned style revision.

```ts
{ style_id: string; version?: number; }
```

### style_list

List owned styles. The page-size ceiling is unspecified.

```ts
{ limit?: number; }
```

### generations_by_style

List owned jobs pinned to the style.

```ts
{ limit?: number; style_id: string; }
```

## Roblox publishing

### publication_connections_list

Free lookup of verified creator destinations, eligibility and supported asset types. Credentials stay with ForgeGUI.

```ts
{}
```

### artifact_publish

Publish one owned immutable GLB, PNG or MP3. Select a Personal connection. The configured_shared_group form is legacy replay only. Publication does not rerun generation. Check processing and moderation separately. Audio limits are below.

```ts
{
  artifact_ref: string;
  asset_type: "Model" | "Image" | "Audio";
  destination: { creator: "configured_shared_group"; platform: "roblox"; } | { connection_id: string; platform: "roblox"; };
  request_id: string;
  run_id?: string;
}
```

### publication_status

Read an owned publication, destination, moderation and processing state. The asset ID is a decimal string only when Roblox has assigned one.

```ts
{ publication_id: string; }
```

### publication_retry

Retry a safe publication failure with publication:write. Integrated model jobs also need generation:write. Moderation rejection is final. Unknown submission state requires reconciliation. This call does not regenerate the file.

```ts
{ publication_id: string; }
```

## Run records

### run_create

Open a private build record at revision 1. Intended place and universe are declarations of intent only. An owned style revision can be pinned.

```ts
{
  description?: string;
  external_project_label?: string;
  intended_place_id?: string;
  intended_universe_id?: string;
  name: string;
  parent_run_id?: string;
  request_id: string;
  style?: { style_id: string; version: number; };
  tags?: Array<string>;
}
```

### run_append

Up to 25 typed events per call. Supply the expected revision. Replaying the identical request returns its original receipt. A stale revision can conflict. Linked IDs are resolved by the service. External URLs are never fetched and verification stays caller-reported.

```ts
{
  events: Array<{ job_id: string; role: string; type: "job_linked"; } | { bundle_id: string; role: string; type: "bundle_linked"; } | { publication_id: string; role: string; type: "publication_linked"; } | {
  asset_type: "Image" | "Model" | "Animation" | "Audio" | "MeshPart" | "Decal" | "Package" | "Other";
  note?: string;
  roblox_asset_id: string;
  role: string;
  source_url?: string;
  type: "external_asset_reported";
} | {
  asset_ids?: Array<string>;
  checks?: Array<{ metrics?: { [key: string]: number; }; name: string; outcome: "passed" | "failed" | "not_performed"; required?: boolean; }>;
  client_version?: string;
  evidence_refs?: Array<string>;
  metrics?: { [key: string]: number | string | boolean; };
  observed_at: string;
  outcome: "passed" | "failed" | "not_performed";
  studio_version?: string;
  target?: { place_id?: string; universe_id?: string; };
  test_profile: { id: string; version: number; };
  type: "verification_reported";
} | { text: string; type: "note"; }>;
  expected_revision: number;
  request_id: string;
  run_id: string;
}
```

### run_get

Read one event page and the summary. A closed run can return a private manifest download URL valid for 300 s. Keep it out of logs and run records.

```ts
{
  cursor?: string;
  limit?: number;
  manifest_link?: boolean;
  run_id: string;
}
```

### run_list

Filter newest-first runs using the same filters for each subsequent cursor. Defaults to 20 results, maximum 50.

```ts
{
  asset_kind?: "character" | "animation" | "texture" | "skybox" | "model" | "image" | "audio";
  created_after?: string;
  created_before?: string;
  creator_id?: string;
  cursor?: string;
  limit?: number;
  query?: string;
  reported_outcome?: "succeeded" | "partial" | "failed" | "abandoned";
  style_id?: string;
  style_version?: number;
  tag?: string;
  universe_id?: string;
}
```

### run_complete

Close the run, freeze its manifest and report the caller’s outcome. Closing leaves linked work and charges in place.

```ts
{
  expected_revision: number;
  reported_outcome: "succeeded" | "partial" | "failed" | "abandoned";
  request_id: string;
  run_id: string;
}
```

## Account routes and limits

The following availability applies to this account at inspection time. These service routes do not imply a same-named MCP tool. The preparation quotas are separate from paid generation. A limit on a disabled route does not enable the route.

| Route | Availability | Conditions or reason |
| --- | --- | --- |
| `prepare.model.glb` | enabled | Binary glTF, right-handed, +Y up, meters. Supports uniform scale, pivot and orientation in degrees. No inferred front or verified Studio import. |
| `prepare.image.deterministic` | enabled | PNG, JPEG or WebP. Color key, luminance to alpha and resize. Straight RGBA. |
| `prepare.skybox.equirectangular` | enabled | 2∶1 PNG, JPEG or WebP. Profile roblox-sky-cubemap v1. Studio orientation unverified. |
| `prepare.texture.tiled` | enabled | PNG, JPEG or WebP. Profile roblox-pbr-texture v1. Color, OpenGL tangent normal, roughness and metalness. No emissive role listed. |
| `prepare.texture.mesh_uv` | unavailable | `mesh_uv_validation_not_implemented` |
| `prepare.character` | enabled | roblox-r15-standard v1. Classic template v1 at 585 × 559. GLB accessories. Animation references require an available animation route. Attachments listed below. |
| `prepare.animation.studio_keyframe_sequence` | unavailable | `animation_intake_not_implemented` |
| `prepare.animation.provider_clip` | unavailable | `retarget_profile_not_validated` (planned tripo-humanoid-to-r15 v1) |
| `runs` | enabled | Private build records. |
| `upload.roblox_animation` | unavailable | `animation_intake_not_implemented` |
| `upload.run_evidence_json` | unavailable | `evidence_upload_not_implemented` |
| `publish.roblox.oauth_user` | enabled | Selected eligible OAuth connection. Model, Image and Audio. Experience access unverified. |
| `publish.roblox.oauth_group` | unavailable | `personal_publishing_only` |
| `publish.roblox.api_key_connection` | enabled | Selected eligible existing API-key connection. Model, Image and Audio. Experience access unverified. |
| `publish.roblox.shared_group` | unavailable | `shared_group_publication_disabled` |

Roblox Audio publication requires MP3, under 20,000,000 bytes, under 420 seconds, at most 48 kHz, mono or stereo. No automatic transcoding, audible playback check or loop-seam verification is provided.

Character accessory attachment names from the profile are `HatAttachment`, `HairAttachment`, `FaceFrontAttachment`, `FaceCenterAttachment`, `NeckAttachment`, `BodyFrontAttachment`, `BodyBackAttachment`, `LeftCollarAttachment`, `RightCollarAttachment`, `WaistFrontAttachment`, `WaistCenterAttachment`, `WaistBackAttachment`, `LeftShoulderAttachment`, `RightShoulderAttachment`, `LeftGripAttachment`, `RightGripAttachment`, `LeftFootAttachment`, `RightFootAttachment`.

### Numeric limits returned by the account

| Service field | Value |
| --- | ---: |
| `bundle_max_members` | 16 |
| `animation_upload_max_bytes` | 20,000,000 |
| `telemetry_upload_max_bytes` | 1,048,576 |
| `image_decoded_max_pixels` | 16,000,000 |
| `image_prepare_max_dimension` | 4,096 |
| `model_prepare_max_triangles` | 1,000,000 |
| `texture_max_dimension` | 2,048 |
| `texture_optional_roles_max` | 3 |
| `skybox_face_sizes` | 512 or 1024 |
| `skybox_panorama_max_width` | 4,096 |
| `skybox_panorama_max_height` | 2,048 |
| `skybox_contact_sheet_face_size` | 128 |
| `animation_max_duration_seconds` | 60 |
| `animation_max_source_joints` | 120 |
| `animation_max_joint_key_samples` | 300,000 |
| `animation_output_sample_hz` | 30 |
| `character_max_accessories` | 4 |
| `character_max_animations` | 6 |
| `accessory_max_triangles` | 20,000 |
| `accessory_max_offset_studs` | 4 |
| `run_append_max_events` | 25 |
| `run_append_max_event_json_bytes` | 65,536 |
| `run_list_default_limit` | 20 |
| `run_list_max_limit` | 50 |
| `run_query_max_length` | 200 |
| `run_name_max_length` | 120 |
| `run_description_max_length` | 2,000 |
| `run_tags_max` | 16 |
| `run_tag_max_length` | 40 |
| `run_note_max_length` | 4,000 |
| `run_event_page_default` | 50 |
| `run_event_page_max` | 100 |
| `run_manifest_max_bytes` | 4,194,304 |
| `run_manifest_link_seconds` | 300 |
| `preparation_max_active_per_owner` | 3 |
| `preparation_max_per_owner_per_day` | 100 |
