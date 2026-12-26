# ANTI-1222-MUT (#72) — Handoff (Roles 04, 06, 09)

## Nguyên nhân gốc đã xử lý
- Các model Blender (`BlenderMonsters.luau`) nướng màu loài trực tiếp vào vertex/face colors (`EditableMesh:SetFaceColors`) và giữ `MeshPart.Color = white`. Khi `VoxelCore.ApplyVisualMutation` nhân `Part.Color` sáng (ví dụ bạc `RGB(242, 248, 255)`) với vertex colors màu xanh lá của *Leaf Wyrm*, thân vẫn hiển thị xanh lá.

## Thay đổi
- **04 `src/replicated/Shared/Voxels/BlenderMonsters.luau`**:
  - Giữ nguyên `cache[key]` cho bản `Normal` (không đổi màu/texture/chi tiết).
  - Thêm `monoCache[key]` sinh lười (lazy) cho mọi loài khi xuất hiện với mutation khác `Normal`, chuyển vertex colors sang thang xám giữ độ tương phản mắt/khối (`toNeutralShade`), bỏ texture màu gốc và `Detail.track` khi `usingMono = true`, gắn attribute `MutationMono = true`. Tự động fallback an toàn nếu hết bộ nhớ `EditableMesh`.
- **04 `src/replicated/Shared/Voxels/VoxelMonsters.luau` & `MonsterFactory.luau`**:
  - Truyền `mutation` xuống `Sculpt.build`, áp bảng Highlight viền/fill đặc trưng từng mutation, nhuộm `EnergyArc` và `VortexAura` theo bảng màu mutation (giữ nguyên `Normal`), gắn VFX sau `MonsterRig.SetupRig`.
- **04 `src/replicated/Shared/Voxels/VoxelCore.luau`**:
  - Thiết kế riêng bảng màu 2 tầng (thân + chi/cánh/đuôi), vật liệu và `Reflectance` cho đủ 7 mutation (`Silver` kim loại bạc sáng `0.28`, `Gold` vàng 24k `0.26`, `Frost` băng xanh `0.16`, `Blizzard` tuyết bão trắng-cyan `0.24`, `Luminous` vàng sáng rực, `Rainbow` cầu vồng đa phần 24 Hz đồng bộ cả viền `CartoonOutline`, `Ruby` hồng ngọc đỏ thẫm `0.22`).
  - Ủy quyền VFX client cho `M/VFX/MutationAura`, thêm `ClearMutationVFX` dọn sạch.
- **06 `src/client/Modules/VFX/MutationAura.luau` (mới)**:
  - Nguồn duy nhất cho VFX đặc trưng từng mutation (Silver glint/sheen, Gold sparkle/dust, Frost falling flakes/chill, Blizzard swirling gale/squall, Luminous 8-ray solar halo/motes, Rainbow prism confetti/mist + light đổi màu, Ruby rising shards/crimson glow).
  - Tự động co giãn theo `GetExtentsSize()` (đồng nhất cầm tay & chuồng), culling theo khoảng cách (`60 studs` mobile / `110 studs` PC), hệ số hạt mobile `0.55`, tự tắt/Clear/hủy khi rời Workspace hoặc bị hủy.
- **09 `src/server/Services/PlotService.luau`**:
  - Chuẩn hóa `MutationId` không phân biệt hoa/thường trước khi ghi `PlotRosterJson` ở `RenderPlot`, bảo toàn mutation khi đặt/nhấc và vào lại.

## Kiểm tra tĩnh & Build
- `stylua --check` & `selene` trên cả 6 file: **PASS** (0 errors, 0 warnings)
- `rojo build -o ANTI-1222-MUT-QA.rbxl`: **PASS**

## Kiểm thử Studio Play (Windows PC)
- **PASS đồng nhất Cầm tay vs Chuồng (`Silver Leaf Wyrm`)**:
  - Cầm tay (`HeldSculpt`): `MutationMono = true`, `BodyColor = [220, 231, 246]`, `BodyMat = Metal`, `Reflectance = 0.28`, `MutEmitters = [SilverGlint, SilverSheen]`, `MutLights = 1`.
  - Chuồng (`RoamMonster`): thông số trùng khớp 100% với bản cầm tay.
- **PASS giữ nguyên bản `Normal`**: `MutationMono = false`, `BodyColor = [255, 255, 255]`, `MutEmitters = []`, `MutLights = 0`, giữ nguyên màu xanh lá gốc.
- **PASS đổi thú, đặt/nhấc và vào lại (`RenderPlot`)**:
  - Đổi cầm `Silver` → `Ruby` → `Normal` → bỏ cầm: `NormalHeldMutationFx = 0`, `AfterUnequipMutationFx = 0` (0 hiệu ứng sót).
  - `Pickup` → biến mất khỏi chuồng (`RemovedFromPlotAfterPickup = true`) → `Equip` lại → phục hồi đúng `Silver` (`RestoredSilverMonoAfterReEquip = true`).
- **PASS ngân sách hạt**: 8 quái (7 mutation trong chuồng + 1 cầm tay) ước tính `117` hạt PC (~`64` hạt mobile theo `BUDGET_MULT = 0.55`), dưới xa ngưỡng `300` mobile / `1.000` PC.
- **Chưa chạy**: Playtest trên thiết bị mobile thật và kiểm tra lưu DataStore thật qua phiên nối lại server cloud (place cục bộ chạy fallback).

## Bằng chứng hình ảnh so sánh
- Cầm tay `Silver Leaf Wyrm` + thanh Hotbar (Normal xanh / Silver bạc / Gold vàng / Frost xanh băng): [held_silver_leaf_wyrm.jpg](held_silver_leaf_wyrm.jpg)
- Đội hình so sánh đủ 8 trạng thái (`Normal`, `Silver`, `Gold`, `Frost`, `Blizzard`, `Luminous`, `Rainbow`, `Ruby`) trên 2 loài *Leaf Wyrm* & *Root Colossus*: [mutation_lineup_full8.jpg](mutation_lineup_full8.jpg)
- Chuồng Plot với cả 8 biến thể *Leaf Wyrm* đi lại: [plot_pen_all8.jpg](plot_pen_all8.jpg)

## Hoàn tác (Rollback)
- Xóa `src/client/Modules/VFX/MutationAura.luau`, khôi phục 5 file còn lại về revision trước `#72` và build lại Rojo.
