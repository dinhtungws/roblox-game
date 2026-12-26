---
name: roblox-map-builder
description: Quy trình sinh địa hình (Terrain), thiết kế tầm nhìn bắn tỉa/phóng kiếm, rải vật thể tự động theo Biome không chồng chéo và cấu hình Lighting/Atmosphere trong Roblox.
---

# Roblox Procedural Map & Biome Builder

## Khi nào sử dụng
Áp dụng khi dựng bản đồ game săn bắn tầm xa, tạo địa hình Smooth Terrain, bố trí khu Safe Zone, điểm đứng ngắm trên cao (vantage points), phân vùng spawn động vật và tinh chỉnh ánh sáng môi trường.

## 1. Nguyên tắc thiết kế Level cho game "Snipe bằng Kiếm"
Khác với game đi cảnh thông thường, map săn tầm xa phải ưu tiên **Tầm nhìn (Sightlines)** và **Chiều cao (Verticality)**:
- **Safe Zone Hub (Trung tâm):** Khu đất bằng phẳng có Shop Kiếm, Bảng Xếp Hạng, Quầy Bộ Sưu Tập (Animal Index) và cổng dịch chuyển/đường đi tới các Biome.
- **Vantage Points (Chòi ngắm / Vách đá):** Ở mỗi Biome, bố trí ít nhất 2-3 mỏm đá cao hoặc tháp gỗ hướng nhìn bao quát xuống thung lũng/bãi cỏ (khoảng cách nhìn rõ `100 - 300 studs`).
- **Open Sightlines:** Giữ khu vực giữa điểm ngắm và bãi động vật thông thoáng; rải cây cối dày hơn ở rìa bản đồ và thưa dần ở giữa để không che khuất đường ngắm kiếm.

## 2. Quy trình sinh Địa hình & Vật thể (Deterministic Procedural)
Viết script dựng map sử dụng `Random.new(SEED)` cố định để tái tạo map giống hệt nhau mỗi lần chạy:
1. **Smooth Terrain:**
   - Dùng `workspace.Terrain:FillBlock`, `FillBall`, `FillCylinder` kết hợp hàm nhiễu `math.noise(x, z)` để tạo đồi thoải, lòng suối và vách đá.
   - Đổ vật liệu đúng Biome:
     - *Starter Meadow:* `Enum.Material.Grass`, `LeafyGrass`, `Ground`, `Water`.
     - *Red Canyon:* `Enum.Material.Sandstone`, `Rock`, `Sand`, `CrackedLava` (trang trí rìa).
     - *Frost Peak:* `Enum.Material.Snow`, `Ice`, `Glacier`, `Rock`.
2. **Rải vật thể thông minh (Raycast Placement):**
   - Trước khi đặt cây/đá tại `(x, z)`, bắn Raycast từ `Y = 500` xuống `-100` chỉ nhận `workspace.Terrain`.
   - Kiểm tra độ dốc bề mặt (`rayResult.Normal.Y >= 0.85` cho cây, `>= 0.6` cho đá) để tránh cây mọc lơ lửng trên vách đứng.
   - Kiểm tra khoảng cách tối thiểu với các vật thể đã đặt (Poisson-disc hoặc grid jitter) và né vùng Safe Zone + Vantage Points.
   - Gán `Anchored = true` cho toàn bộ vật thể tĩnh.

## 3. Phân vùng Spawn Động vật & Tagging
- Tạo thư mục `workspace/Map/SpawnZones` chứa các `Part` vô hình (`Transparency = 1`, `CanCollide = false`, `Anchored = true`, `CanQuery = false`).
- Gắn `Attribute` cho từng vùng: `BiomeId` (string), `MaxAnimals` (number), `SpawnRadius` (number).
- Dùng `CollectionService:AddTag()` để đánh dấu các đối tượng tương tác (`ShopStation`, `VantagePoint`, `BiomeZone`) giúp code gameplay tự nhận diện mà không phụ thuộc đường dẫn cứng.

## 4. Ánh sáng & Không khí (Lighting & Atmosphere)
Tạo module `src/shared/Configs/BiomeLighting.luau` để Client chuyển đổi mượt bằng `TweenService` khi người chơi bước sang Biome mới:
- Thiết lập `Lighting.Technology = Enum.Technology.Future` (hoặc `ShadowMap` để tối ưu máy yếu).
- Chỉnh `Atmosphere.Density` thấp (`0.18 - 0.28`) và `Atmosphere.Haze` vừa phải để người chơi vẫn nhìn rõ bóng dáng động vật ở khoảng cách 250+ studs.
- Thêm `BloomEffect` nhẹ (`Intensity = 0.4`, `Threshold = 1.2`) để hiệu ứng kiếm khí `Neon` nổi bật mà không làm chói mắt.