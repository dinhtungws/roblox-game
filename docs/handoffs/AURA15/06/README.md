# Handoff — AURA15 (#131 · V3 Pure Smoke + Rising Light Dust) · Vai 06 (VFX Artist)

- **Task ID:** `AURA15` (Blade Pair `#131` — **V3 theo chốt cuối cùng của người dùng**)
- **Chủ thực hiện:** Antigravity — Vai `06 VFX Artist`
- **Phạm vi sở hữu:** Chỉ tạo ảnh asset, preview & manifest trong `assets/vfx/AURA15/` và hồ sơ bàn giao `docs/handoffs/AURA15/06/`. **Không sửa code runtime, không build place, không publish.**
- **Yêu cầu nghệ thuật V3 (chốt bởi người dùng):**
  - **Chỉ giữ hiệu ứng khói tỏa bồng bềnh xung quanh người chơi** theo đúng bảng màu & nhịp của 15 ID trong `src/replicated/Config/WeaponAuras.luau`.
  - **Kèm các tia sáng mảnh như hạt bụi phát sáng bay lên** theo aura của người chơi.
  - **Đã dọn bỏ hoàn toàn** các lớp vòng chân, cánh, vương miện, dải xoáy và burst cũ của V1/V2 để tránh rối mắt và đảm bảo Codex tích hợp sạch đúng thiết kế.

---

## 1. Tóm tắt bàn giao V3

- **Tổng số asset:** **75 file PNG** (15 vũ khí × 5 file) + **1 Master Showcase 15 vũ khí** + **16 file `manifest.json`** (15 từng vũ khí + 1 root).
- **Master Showcase (5×3):** `assets/vfx/AURA15/AURA15_Master_Showcase.png`
- **Root Manifest:** `assets/vfx/AURA15/manifest.json`
- **Cấu trúc sạch trong mỗi thư mục `assets/vfx/AURA15/<weaponId>/`:**
  1. `VFX_<id>_SmokeAura.png` (`1024×1024` PNG RGBA) — khói nguyên tố bồng bềnh tỏa quanh thân nhân vật
  2. `VFX_<id>_RisingDustSparks.png` (`1024×1024` PNG RGBA) — hạt bụi phát sáng & tia sáng mảnh bay lên trên
  3. `FB_<id>_SmokeAuraLoop_4x4.png` (`1024×1024` PNG RGBA) — flipbook 4×4 (16 khung) loop liền mạch khói bốc lên + bụi sáng bay lên (`12–22 fps`)
  4. `<id>_Preview_IdleRun.png` (`1600×900`) — preview nền tối đặt trực tiếp lên avatar 3D R15 Đứng (Idle) & Chạy (Run — khói & bụi kéo vệt mềm theo hướng chạy)
  5. `<id>_Preview_Sheet.png` (`1920×1080`) — contact sheet checkerboard nền tối kiểm tra đủ 3 lớp RGBA + Idle/Run
  6. `manifest.json` — khai báo 2 lớp VFX (`smoke_aura`, `rising_dust_sparks`), `flipbook_loop`, FPS, palette hex từ `WeaponAuras.luau`, nguồn & bản quyền

---

## 2. Danh sách 15 ID vũ khí (`src/replicated/Config/WeaponAuras.luau`)

| Tier | Weapon ID | `Effect` | `Speed` / `Radius` | FPS | Sắc thái khói & bụi sáng bay lên |
|---:|---|---|---|---:|---|
| 01 | `wooden_katana` | `Embers` | `0.58` / `0.38` | 14 | Khói ấm nhẹ & tàn lửa bụi vàng thưa bay lên |
| 02 | `iron_kunai_blade` | `Steel` | `0.74` / `0.33` | 16 | Sương xanh chàm gọn nhẹ & hạt bụi ánh bạc bay lên |
| 03 | `gale_wind_katana` | `Gust` | `0.86` / `0.48` | 18 | Hơi khói gió xanh ngọc nghiêng nhẹ & tia bụi sáng bay nhanh |
| 04 | `dusk_mace` | `Dusk` | `0.36` / `0.52` | 12 | Khói tím hoàng hôn mịn dày & hạt bụi oải hương bay chậm |
| 05 | `sunstone_cleaver` | `Flame` | `0.72` / `0.59` | 18 | Khói lửa mặt trời đỏ cam âm ỉ & tia bụi vàng rực bay lên |
| 06 | `coral_fan` | `Tide` | `0.52` / `0.44` | 14 | Sương biển ngọc lam điểm hồng san hô & bụi sáng ngọc trai |
| 07 | `frostbite_greatsword` | `Frost` | `0.49` / `0.57` | 14 | Hơi lạnh băng xanh đậm & hạt bụi sương giá lấp lánh |
| 08 | `twin_fang_blades` | `Rime` | `0.70` / `0.38` | 16 | Khói sương xanh lơ sắc mát & tia bụi băng bay nhanh |
| 09 | `stormbreaker_odachi` | `Bolt` | `1.24` / `0.52` | 22 | Khói mây giông xanh vàng & hạt bụi điện tích vàng sáng |
| 10 | `void_rift_katana` | `Void` | `0.57` / `0.56` | 16 | Khói hư không tím sẫm huyền bí & tia bụi hồng tím bay lên |
| 11 | `dragon_halberd` | `Dragon` | `0.67` / `0.56` | 18 | Khói đỏ hổ phách dày ấm & tia bụi lửa vàng rực bay lên |
| 12 | `crimson_demon_blade` | `Phoenix` | `0.78` / `0.65` | 18 | Khói đỏ thẫm quỷ khí cuộn dày & tia bụi than hồng rực |
| 13 | `astral_chakram` | `Astral` | `0.61` / `0.44` | 16 | Khói tinh vân tím xanh & tia bụi sao vàng lấp lánh bay lên |
| 14 | `celestial_rail_blade` | `Seraph` | `0.44` / `0.54` | 14 | Khói thánh quang ngọc lục bảo & bụi ánh sáng vàng chanh bay lên |
| 15 | `glacial_sovereign` | `Blizzard` | `0.43` / `0.61` | 14 | Khói cực quang xanh băng cuộn rộng & hạt bụi tuyết sáng bay lên |

---

## 3. Kiểm tra & Rollback

- **Audit tự động 75/75 PNG:** **PASS** (0 lỗi; 45/45 lớp `VFX_*` và `FB_*` đạt PNG RGBA nền trong suốt sạch; đã dọn sạch file vòng/cánh/burst cũ).
- **Kiểm tra trực quan:** Đã soi trực tiếp `AURA15_Master_Showcase.png`, `wooden_katana`, `sunstone_cleaver`, `void_rift_katana`, `glacial_sovereign`.
- **Công cụ miễn phí:** Blender 5.3.1 (avatar R15 preview) + Python (`Pillow 13`, `NumPy 2.5.5`, `SciPy`). 100% thiết kế gốc.
- **Rollback:** Xóa `assets/vfx/AURA15/` và `docs/handoffs/AURA15/06/`.
