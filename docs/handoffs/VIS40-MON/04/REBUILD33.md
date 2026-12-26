# VIS40-MON · 04 · Sửa 33 Quái (Task #22)

- **Chủ thực hiện**: Antigravity (04 — 3D Modeler)
- **Môi trường**: Windows, Blender 5.3.1, StyLua, Selene, Rojo
- **Phạm vi sửa**:
  - `tools/blender_scripts/monster_vis40.py`
  - `assets/models/VIS40/Bestiary/` (`FBX/`, `Mesh/`, `counts.json`, `Bestiary_Rebuilt.blend`, `Gallery.png`, `Rebuilt_Benchmark.png`, `Rebuilt_33_A.png`, `Rebuilt_33_B.png`)
  - `src/replicated/Shared/Voxels/MonsterGeometry/` (giữ nguyên `chick.luau` 100% giống `Before/chick.luau`)
  - Build QA riêng: `VIS40-MON-33QA.rbxl` (không ghi đè `HuntDice.rbxl`)

## Thay đổi chính (33 quái theo chuẩn `01. Root Colossus`)

1. **3 quái gốc P0 dựng mới hoàn toàn**:
   - `06. Treant Guardian` (`emerald_drake`): Bỏ thân trụ phẳng và cánh dơi; dựng mới dáng chiến binh cổ thụ song sinh chuẩn `Root Colossus` với mặt nạ vỏ cây + mắt/rune Neon (`Light_Head`), giáp lục giác ngực/vai/gối và tán cành lá (`Wing_L/R`).
   - `11. Pyramid Sentinel` (`sunfire_condor`): Bỏ khối chóp tĩnh; dựng mới hộ vệ kim tự tháp lơ lửng kiểu Pharaoh với mũ nemes + mắt visor Neon cyan, vòng rune xoay quanh eo và 4 vệ tinh khiên/trụ tinh thể (`Satellite0/1_L/R`).
   - `26. Xeno Behemoth` (`void_panther`): Bỏ dáng sâu đầu tròn/răng lược; dựng mới quái thú ngoại lai giáp chitin đồ sộ, đầu sừng vuốt ngược + 4 mắt Neon cyan (`Light_Head`) + hàm nanh 3D, tay lưỡi hái plasma, cánh màng chitin và đuôi bọc giáp.
2. **30 quái Expansion (33–62)**:
   - **Xóa 100% decal 2D raster mờ 48 px** (`texture`/`sections`/UV phủ mặt cũ) — xuất toàn bộ dưới dạng mesh 3D sRGB per-triangle sắc nét như nhóm 01–32, đồng thời giảm 30 `EditableImage` nạp lúc khởi động client.
   - **Dựng mới toàn bộ 30 đầu/mặt nạ 3D riêng biệt** cho từng loài thuộc 5 biome (`Pearlwake Reef`, `Emberbell Foundry`, `Mooncap Hollow`, `Kitewind Heights`, `Eclipse Court`), không trùng mặt, không chồng mắt 3D lên decal.
   - **Nâng cấp giáp, khớp và sửa lỗi hình khối**: Thêm giáp ngực/vai/cẳng tay/gối vát cạnh (`shield()`) + đổ bóng hướng mặt (`shade_facets`), bỏ quai chữ U trắng sau lưng `38. Abyssal Devourer` (thay bằng gai lưng), nâng cấp vũ khí cho `41. Chain Reaper`, `42. Molten Juggernaut`, `43. Bell Tyrant`, `49. Moonlit Reaper`, `60. Abyss Executioner` và bỏ móc cũ thừa ở đáy tay.

## Bảng nghiệm thu & bằng chứng

| Hạng mục | Trạng thái | Chi tiết |
|---|---|---|
| Giữ nguyên `chick.luau`, rig, tên khớp, biên XYZ, ID | **PASS** (kiểm tra tĩnh) | `chick.luau` khớp byte-for-byte với `Before/chick.luau`; 61/61 khớp tập tên khớp và biên XYZ gốc |
| Xóa 100% decal 2D nhóm Expansion (33–62) | **PASS** (kiểm tra tĩnh) | 30/30 module không còn `texture=` / `sections=`, 0 decal 2D |
| Ngân sách tam giác (≤8.000 nguồn) | **PASS** | 61 loài: tổng runtime **103.695** (giảm ~20.000 so với 123.636 trước đó), đỉnh nguồn **5.486**, đỉnh runtime **2.704**. Riêng 33 loài sửa lại: đỉnh nguồn **4.084**, đỉnh runtime **1.990** |
| Nhập ngược 62/62 FBX (`check.py`) | **PASS** | `PASS 62 FBX` đúng số tam giác nguồn và đủ `Head`, `Body` |
| Render đối chiếu trước/sau | **PASS** | [Gallery.png](../../../../assets/models/VIS40/Bestiary/Gallery.png), [Rebuilt_Benchmark.png](../../../../assets/models/VIS40/Bestiary/Rebuilt_Benchmark.png), [Rebuilt_33_A.png](../../../../assets/models/VIS40/Bestiary/Rebuilt_33_A.png), [Rebuilt_33_B.png](../../../../assets/models/VIS40/Bestiary/Rebuilt_33_B.png) |
| StyLua / Selene / Rojo | **PASS** | `stylua --check` 0 lỗi, `selene` 0 lỗi / 0 cảnh báo, `rojo build -o VIS40-MON-33QA.rbxl` thành công |
| Roblox Studio Play / FPS Mobile | **Chưa chạy** | Nhường Studio cho Codex 06 đang chụp cổng GATE63; cần QA chạy `VIS40-MON-33QA.rbxl` kiểm 62/62 `MonsterFactory.Create`, size, mutation và FPS mobile |

## Lưu ý & Hoàn tác

- File `Bestiary.blend` bị khóa file trên Windows khi lưu trực tiếp nên bản `.blend` mới được lưu tại `assets/models/VIS40/Bestiary/Bestiary_Rebuilt.blend` (đã qua kiểm chứng `check.py` 62/62 FBX).
- Hoàn tác: chép lại các file từ `assets/models/VIS40/Bestiary/Before/` vào `src/replicated/Shared/Voxels/MonsterGeometry/` và build lại Rojo, hoặc mở `HuntDice-before-VIS40-MON.rbxl`.
- Chưa publish.
