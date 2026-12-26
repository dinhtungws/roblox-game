---
name: blender-roblox-assets
description: Quy trình viết script Python (bpy) chạy Blender headless để tự dựng model 3D Low-Poly (kiếm, động vật, vật thể map) và xuất file FBX đúng tỷ lệ, đúng trục, có hitbox chuẩn cho Roblox Studio.
---

# Blender Low-Poly 3D Asset Pipeline for Roblox

## Khi nào sử dụng
Áp dụng khi cần tạo mới hoặc chỉnh sửa model 3D (kiếm, động vật, cây cối, đá, quầy shop) dưới dạng file `.fbx` hoặc `.glb` để nhập vào Roblox Studio.

## 1. Quy trình chạy Headless Blender
Luôn viết script Python độc lập lưu tại `tools/blender_scripts/gen_<ten_asset>.py` và chạy tự động bằng lệnh:
```bash
blender --background --python tools/blender_scripts/gen_<ten_asset>.py
```
- Bắt đầu mọi script bằng cách xóa sạch scene mặc định (`bpy.ops.wm.read_factory_settings(use_empty=True)`).
- Xuất thành phẩm vào `assets/models/<loai>/<ten_asset>.fbx`.

## 2. Quy chuẩn Tỷ lệ, Trục tọa độ & Pivot cho Roblox
Tuân thủ nghiêm ngặt để không bị lỗi lật ngược hoặc khổng lồ khi import vào Roblox:
- **Đơn vị & Tỷ lệ:** Thiết kế theo tỷ lệ thực (`1 Blender meter ≈ 3.57 Roblox studs`), hoặc dùng quy ước nhất quán:
  - Kiếm 1 tay / Katana: dài khoảng `1.2m - 1.5m` (tương đương `4.3 - 5.3 studs`).
  - Đại kiếm (Greatsword): dài khoảng `1.8m - 2.2m`.
  - Động vật nhỏ (Thỏ, Cáo): cao `0.4m - 0.7m`; Trung bình (Hươu, Sói): cao `1.0m - 1.4m`; Lớn (Gấu, Voi ma mút): cao `2.0m - 3.2m`.
- **Áp dụng Transform trước khi export:** Bắt buộc áp dụng Rotation & Scale (`bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)`).
- **Vị trí Pivot (Origin):**
  - **Kiếm:** Đặt điểm gốc `(0, 0, 0)` ngay chính giữa tay cầm (`Handle`), lưỡi kiếm hướng thẳng lên trục `+Z` (hoặc hướng `+Y` nếu dùng cho vũ khí phóng) và sống lưng/mặt cắt đối xứng qua trục `X`.
  - **Động vật & Cây/Đá:** Đặt điểm gốc `(0, 0, 0)` tại chính giữa mặt đất dưới chân (`Z = 0`), mặt hướng về `-Y` (để sau khi export FBX sẽ hướng đúng `-Z` / `LookVector` của Roblox).
- **Cấu hình Export FBX chuẩn Roblox:**
```python
bpy.ops.export_scene.fbx(
    filepath=output_path,
    use_selection=False,
    global_scale=0.01, # Điều chỉnh tùy chế độ Import Unit của Studio (hoặc dùng 1.0 nếu import Scale=Studs)
    apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_ALL',
    axis_forward='-Z',
    axis_up='Y',
    mesh_smooth_type='FACE',
    bake_space_transform=True
)
```

## 3. Phong cách nghệ thuật & Giới hạn Polycount
- **Phong cách:** Stylized Low-Poly sắc nét (Flat Shading), các khối hình học rõ ràng, dễ nhìn thấy từ khoảng cách xa 150-300 studs (silhouette rõ ràng là yếu tố sống còn của game săn bắn tầm xa).
- **Giới hạn số tam giác (Triangle Budget):**
  - Kiếm: dưới `1.500` tris.
  - Động vật: dưới `2.500` tris.
  - Cây cối / Đá / Đạo cụ: dưới `800` tris.
- **Màu sắc:** Gán Material màu phẳng (`Principled BSDF`, `Roughness = 0.75` cho gỗ/lông/đá, `Metallic = 0.8` & `Roughness = 0.25` cho lưỡi kiếm kim loại) hoặc dùng Vertex Colors để không phải quản lý nhiều file texture UV phức tạp.

## 4. Phân tách Mesh cho Động vật (Hỗ trợ Hitbox & Animation)
Không gộp toàn bộ động vật thành 1 mesh duy nhất. Tách các object con rõ ràng theo tên để Roblox nhận diện Hitbox ngay lập tức:
- `Head` (Dùng tính sát thương Headshot x2)
- `Body` (Thân chính - làm `PrimaryPart`)
- `Leg_FL`, `Leg_FR`, `Leg_BL`, `Leg_BR` (Để dễ viết animation chạy bằng code/Motor6D)
- `Tail` / `Antlers` (Chi tiết nhận diện độ hiếm của loài)

## 5. Phương án dự phòng (Fallback)
Nếu máy người dùng chưa cài Blender hoặc không gọi được Blender CLI, tạo script Luau sinh model tạm (Procedural Assembly bằng `Part`/`WedgePart`/`SpecialMesh`) nằm trong `src/server/Generators/ProceduralModels.luau` để game vẫn chạy test được ngay lập tức trong Roblox Studio.