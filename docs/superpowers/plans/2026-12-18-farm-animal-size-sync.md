# Farm Animal Size Sync Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render animals on farm plots at the exact size tier they had when caught (per `Config/Sizes.luau`) while keeping farm animals non-colliding so they pass freely through each other.

**Architecture:** Make `Config/Sizes.luau` the single source of truth for size-tier scaling by removing the hardcoded mismatched `SIZE_SCALE` table in `Shared/Voxels/VoxelCore.luau`, then remove the `6.8 × 8.4` stud downscaling clamp in `PlotUIController.luau` while adjusting plot roam radius clamping and overhead `PlotRoamTag` positioning for large models. Pass-through behavior on plots (`CanCollide = false`, `FarmAnimals` collision group, zero pairwise separation in `AnimalAnimatorController.luau`) is preserved.

**Tech Stack:** Luau (`--!strict`), Roblox Studio / Rojo (`default.project.json`), Selene, StyLua.

**Spec:** Approved inline short design in conversation (small change).

## Global Constraints

- Every `.luau` file must start with `--!strict`.
- Size tier `ModelScale` values must come strictly from `src/replicated/Config/Sizes.luau`: `Normal = 1.0`, `Big = 1.4`, `Large = 1.9`, `Huge = 2.5`, `Gigantic = 3.2`, `Massive = 3.9`.
- Animals on plots must pass freely through each other without blocking (`CanCollide = false`, `FarmAnimals` collision group, zero pairwise separation).
- The `AllNormalSize` player setting in `PlotUIController.luau` must continue to override plot rendering to `"Normal"` when enabled.
- Verification must pass `selene src/`, `stylua --check src/`, and `rojo build -o build.rbxlx`.

## Review Focus

- Case-insensitive or unknown `SizeTier` strings (e.g., `"massive"`, `"GIGANTIC"`, `nil`, invalid string) passed into `VoxelCore.NormalizeSizeTier` / `VoxelCore.GetSizeScale` must safely normalize via `Sizes.List` and fall back to `"Normal"` (`1.0`).
- `Massive` (Order 6, `3.9×`) must stay strictly larger than `Gigantic` (Order 5, `3.2×`) across both `VoxelAnimals` and `VoxelBuilder` fallback builders.
- A `Massive` large-species animal (e.g. `mecha_rex` or `frost_mammoth` with `BaseScale ~2.0`) on a ~45×22 stud plot must have a bounded roam `radius` that never exceeds `(bounds.MaxZ - bounds.MinZ) * 0.35`, so `pickPlotGoal` and fence clamping never invert or trap it.
- Overhead `PlotRoamTag` `BillboardGui` on tall `Massive` models must sit above the true bounding-box top relative to `PrimaryPart` (`RootPart`) rather than assuming `extSize.Y * 0.5` from `RootPart`.
- `AllNormalSize == true` must still pool and render plot animals at `"Normal"` without mutating stored `OwnedAnimal.SizeId` or `PlotRosterJson`.

---

### Task 1: Unify `VoxelCore` Size Scaling with `Config/Sizes.luau`

**Files:**
- Modify: `src/replicated/Shared/Voxels/VoxelCore.luau:91-137`

**Interfaces:**
- Consumes: `SizesConfig.List`, `SizesConfig.Get(id: SizeTierId): SizeTierConfig` from `src/replicated/Config/Sizes.luau`
- Produces: `VoxelCore.NormalizeSizeTier(tier: string?): SizeTierId`, `VoxelCore.GetSizeScale(tier: string?): number`, `VoxelCore.ScaleModelToTier(model: Model, tier: string?): number`

- [ ] **Step 1: Replace hardcoded `SIZE_SCALE` / `SIZE_CANON` tables in `src/replicated/Shared/Voxels/VoxelCore.luau:91-137`**

Build a lowercase-to-canonical lookup map dynamically from `SizesConfig.List` so any tier in `Config/Sizes.luau` is automatically recognized case-insensitively:
- `VoxelCore.NormalizeSizeTier(tier: string?): SizeTierId` returns the matching canonical `SizeTierId` from the lookup or `"Normal"`.
- `VoxelCore.GetSizeScale(tier: string?): number` normalizes `tier` via `VoxelCore.NormalizeSizeTier(tier)` and returns `SizesConfig.Get(canon).ModelScale`.
- `VoxelCore.ScaleModelToTier(model: Model, tier: string?): number` uses the normalized tier and `SizesConfig.Get(canon).ModelScale`, applies `model:ScaleTo(model:GetScale() * factor)` when `factor ~= 1.0`, and sets `SizeTier` and `SizeScale` attributes.
- Update the header comment on lines 5-6 if needed to match `Sizes.luau` scales rather than stale `1.5x..6x` numbers.

- [ ] **Step 2: Verify `VoxelBuilder` fallback and `VoxelAnimals` agree on scale**

Inspect `src/replicated/Shared/Voxels/VoxelBuilder.luau:193-196` and `src/replicated/Shared/Voxels/VoxelAnimals.luau:1393-1415` to confirm both resolve `ModelScale` identically from `Sizes.luau` for all 6 tiers (`1.0`, `1.4`, `1.9`, `2.5`, `3.2`, `3.9`).

- [ ] **Step 3: Run linter and formatter checks**

Run: `selene src/replicated/Shared/Voxels/VoxelCore.luau` and `stylua --check src/replicated/Shared/Voxels/VoxelCore.luau`
Expected: Exit code 0 with zero warnings/errors.

---

### Task 2: Remove Plot Size Clamp & Adapt Roam Bounds / Billboard in `PlotUIController`

**Files:**
- Modify: `src/client/Controllers/PlotUIController.luau:179-203` (`attachCompactRoamBillboard`)
- Modify: `src/client/Controllers/PlotUIController.luau:340-378` (`syncPlotRoster`)

**Interfaces:**
- Consumes: `VoxelBuilder.CreateAnimalModel(sp.Id, renderSizeId, mutId, true, true)` returning a `Model` scaled to `Sizes.luau` `ModelScale`, `bounds: PlotBounds` (`MinX`, `MaxX`, `MinZ`, `MaxZ`)
- Produces: Unclamped plot animal `Model` passed to `AnimalAnimatorController:RegisterPlotAgent` with bounded `Radius` and top-aligned `PlotRoamTag`

- [ ] **Step 1: Update `attachCompactRoamBillboard` in `src/client/Controllers/PlotUIController.luau:191-202`**

Compute `local boxCF, extSize = model:GetBoundingBox()`, `local topFromBox = (boxCF.Position.Y + extSize.Y * 0.5) - primary.Position.Y`, and `local topOffsetY = math.max(extSize.Y * 0.5, topFromBox, 1.0)` so `bb.StudsOffsetWorldSpace = Vector3.new(0, topOffsetY + 1.85, 0)` always clears tall `Massive` heads/antlers, and set `bb.MaxDistance = 90` so tall animals remain readable from outside the fence.

- [ ] **Step 2: Remove the `6.8 × 8.4` downscaling clamp in `syncPlotRoster` (`src/client/Controllers/PlotUIController.luau:340-354`)**

Simplify the `AnimalAnimatorController:AcquireModel(poolKey, function() ... end)` factory to return `VoxelBuilder.CreateAnimalModel(sp.Id, renderSizeId, mutId, true, true)` directly without clamping `rawExt.Y` to `6.8` or `rawExt.X/Z` to `8.4` or rescaling `HipHeight`.

- [ ] **Step 3: Bound roam `radius` safely for large animals (`src/client/Controllers/PlotUIController.luau:377`)**

Compute `local maxSafeRadius = math.max(3.6, math.min(bounds.MaxX - bounds.MinX, bounds.MaxZ - bounds.MinZ) * 0.35)` and set `local radius = math.clamp(math.max(extSize.X, extSize.Z) * 0.52, 1.35, maxSafeRadius)`. This keeps large animals away from fences where possible while guaranteeing positive interior roam width/depth inside `pickRandomPoint` and `AnimalAnimatorController`'s `pickPlotGoal` / `stepSingleActor`.

- [ ] **Step 4: Verify `AnimalAnimatorController` plot pass-through invariants**

Inspect `src/client/Controllers/AnimalAnimatorController.luau:451-472` and `776-799` to confirm `CanCollide = false`, `CollisionGroup = "FarmAnimals"`, and zero pairwise separation (`SepLocalX = 0`, `SepLocalZ = 0`) remain intact for all plot actors.

- [ ] **Step 5: Run full project verification**

Run:
- `selene src/`
- `stylua --check src/`
- `rojo build -o build.rbxlx`
Expected: All three commands exit with code 0 and zero errors.
