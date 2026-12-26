# Handoff — SECRET10 (#132) · Vai 06 (VFX Artist)

- **Task ID:** `SECRET10` (Blade Pair `#132`)
- **Chủ thực hiện:** Antigravity — Vai `06 VFX Artist`
- **Phạm vi sở hữu:** Chỉ tạo ảnh asset, preview & manifest trong `assets/vfx/SECRET10/` và hồ sơ bàn giao `docs/handoffs/SECRET10/06/`. **Không sửa code runtime, không build place, không publish.**
- **Nguồn đối chiếu:**
  - Timing & biên đạo: `src/client/Modules/SecretDuel.luau` (chuỗi 10.00s chính xác từng beat).
  - Nhịp & bố cục tham khảo: `D:/Downloads/0307f0fb-bdf1-4470-a2eb-21664e93695e.mp4` (3–16s trăng mọc, mặt gương phản chiếu, vòng trời, đá nổi; 19–23s co điểm rồi nổ). Thiết kế 100% nguyên bản, nền tím đêm, đòn đen mực / đỏ thẫm / trắng.

---

## 1. Tóm tắt bàn giao

- **Tổng số asset lập chỉ mục trong manifest:** **65 file PNG** across `S01–S08` (gồm **8 keyframe cinematic 16:9**, **3 bản keyframe Reduced Flash**, **2 AI concept reference S02/S04**, **5 background sạch không nhân vật**, **39 overlay VFX tách lớp PNG RGBA** bao gồm **7 Impact Frame riêng từng nhịp + 2 Impact Frame Reduced Flash**, và **8 flipbook hoạt ảnh 4×4 `1024×1024` RGBA**).
- **Preview & Storyboard:**
  - Storyboard tổng 8 cảnh: `assets/vfx/SECRET10/SECRET10_Master_Storyboard_16x9.png`
  - Preview sheet từng cảnh: `assets/vfx/SECRET10/S01/S01_Preview_Sheet.png` .. `S08/S08_Preview_Sheet.png`
- **Manifest timing / nguồn / quyền:**
  - Root manifest: `assets/vfx/SECRET10/manifest.json`
  - Manifest từng scene: `assets/vfx/SECRET10/S01/manifest.json` .. `S08/manifest.json`

---

## 2. Danh mục theo Scene (`assets/vfx/SECRET10/S01..S08/`)

| Scene | Timing (`SecretDuel.luau`) | Keyframe 16:9 | Asset tách lớp PNG RGBA & Clean BG | Flipbook 4×4 (`1024×1024`) |
|---|---|---|---|---|
| **S01** | `0.00s–0.62s` | `S01_Keyframe_WideOpening_16x9.png` | `S01_BG_NightSky_Clean.png`, `VFX_S01_SwirlingMoon.png`, `VFX_S01_MirrorWater_Reflection.png`, `VFX_S01_MistLayer_Back.png`, `VFX_S01_MistLayer_Front.png` | `FB_S01_MoonMistRipples_4x4.png` (12 fps, loop) |
| **S02** | `0.85s`, `1.45s` | `S02_Keyframe_CrossCleave_16x9.png` (+ `S02_ConceptRef_AI_16x9.png`) | `VFX_S02_SlashArc_DiagRight_085.png`, `VFX_S02_SlashArc_DiagLeft_145.png`, `VFX_S02_ClashSparks_Burst.png`, `VFX_S02_FootDust_Skid.png` | `FB_S02_CrossCleave_4x4.png` (24 fps) |
| **S03** | `1.57s–2.85s` (`2.15s` parry) | `S03_Keyframe_CounterArena_16x9.png` | `S03_BG_OrbitalArena_Clean.png`, `VFX_S03_RootColossus_Vines.png` (`#573016→#AA712F→#AEFF31`), `VFX_S03_FloatingRocks_Monoliths.png`, `VFX_S03_OrbitalSkyRing.png`, `VFX_S03_ParrySparks_215.png` | `FB_S03_OrbitalRingPulse_4x4.png` (18 fps, loop) |
| **S04** | `3.55s`, `4.20s`, `4.85s` | `S04_Keyframe_TripleCombo_16x9.png` (+ `S04_ConceptRef_AI_16x9.png`) | `VFX_S04_SlashArc_Vertical_355.png`, `VFX_S04_SlashArc_Horizontal_420.png`, `VFX_S04_SlashArc_Rising_485.png`, `VFX_S04_ForceSpeedStreaks.png` | `FB_S04_SpeedStreaks_Slash_4x4.png` (24 fps) |
| **S05** | `5.65s–6.92s` | `S05_Keyframe_IaidoCharge_16x9.png` + `S05_Keyframe_ReducedFlash_16x9.png` | `S05_BG_EclipseArena_Clean.png`, `VFX_S05_SuctionParticles_Inward.png`, `VFX_S05_DarkVoidCore_Eclipse.png`, `VFX_S05_BladeEdge_Glint.png`, `VFX_S05_BladeEdge_Glint_ReducedFlash.png` | `FB_S05_IaidoConvergence_4x4.png` (24 fps) |
| **S06** | `6.92s` (3 impact frames 30fps) | `S06_Keyframe_PassThroughSlice_16x9.png` + `S06_Keyframe_ReducedFlash_16x9.png` | `VFX_S06_HeroAfterimage.png`, `VFX_S06_SpatialTear_Fissure.png`, `VFX_S06_ForkedLightning_BlackFlash.png`, `VFX_S06_ImpactFrame_01_BW.png`, `VFX_S06_ImpactFrame_02_CrimsonInvert.png`, `VFX_S06_ImpactFrame_03_ThinBisect.png`, `VFX_S06_ImpactFrame_ReducedFlash.png` | `FB_S06_ForkedLightning_4x4.png` (24 fps, loop) |
| **S07** | `7.62s`, `7.98s`, `8.32s` | `S07_Keyframe_DelayedDetonation_16x9.png` + `S07_Keyframe_ReducedFlash_16x9.png` | `S07_BG_DetonationArena_Clean.png`, `VFX_S07_ImpactFrame_Hit1_762_BW_Bisect.png`, `VFX_S07_ImpactFrame_Hit2_798_CrimsonInvert.png`, `VFX_S07_ImpactFrame_Hit3_832_Climax.png`, `VFX_S07_ImpactFrame_ReducedFlash.png`, `VFX_S07_ImplodingVoidCore.png`, `VFX_S07_ExplosionDome_ForceField.png`, `VFX_S07_ShockwaveRing.png`, `VFX_S07_RupturePillar_Vertical.png`, `VFX_S07_RazorShards_Debris.png` | `FB_S07_BlackFlashDetonation_4x4.png` (24 fps) |
| **S08** | `8.74s–10.00s` | `S08_Keyframe_AftermathChiburi_16x9.png` | `S08_BG_AftermathSky_Clean.png`, `VFX_S08_DissipatingClouds.png`, `VFX_S08_FallingAsh_Embers.png`, `VFX_S08_SettlingReflection.png` | `FB_S08_AftermathAshSettle_4x4.png` (16 fps, loop) |

---

## 3. Kiểm tra & Bằng chứng

| Hạng mục | Kết quả | Chi tiết |
|---|---|---|
| Kiểm tra kích thước, alpha RGBA & độ rỗng tâm 45% (script tự động) | **PASS** | 65/65 file kiểm tra 0 lỗi; mọi overlay `VFX_*` và `FB_*` có kênh alpha RGBA sạch; các Impact Frame và Speed Streaks giữ vùng tâm 45% trong suốt (`mean_alpha < 15`) để không che 2 nhân vật. |
| Kiểm tra trực quan Master Storyboard & Preview Sheets (`S01–S08`) | **PASS** | Đã đọc kiểm tra trực tiếp hình ảnh; chỉnh lại camera V2 để đường chân trời phản chiếu gương nước, chỉnh gắn sừng quái, và chỉnh bố cục chữ trên bảng storyboard không chồng lấn. |
| Runtime / Studio Play / Build Rojo / Lint Luau | **Không áp dụng (chỉ asset ảnh)** | Task `#132` cấm sửa code runtime và publish; không có file `.luau` nào bị chỉnh sửa. |

---

## 4. Nguồn công cụ, quyền sử dụng & Blocker

- **Công cụ miễn phí sử dụng:** Blender 5.3.1 (`BLENDER_EEVEE`) + Python (`Pillow 13`, `NumPy 2.5.5`, `SciPy`) cục bộ miễn phí; 2 ảnh concept tham khảo AI (`S02`, `S04`) tạo từ `image-generator` miễn phí tích hợp trước khi hết hạn mức.
- **Blocker / lưu ý đã báo Codex:**
  1. MCP `particlefx` không có trong danh sách MCP hiện kết nối trên máy (`Roblox_Studio`, `blade_pair`, `blender`, `forge-mcp`).
  2. `image-generator` đạt giới hạn quota (`HTTP 429 RESOURCE_EXHAUSTED`, reset sau ~40 phút) sau 2 concept `S02` và `S04`. Do đó toàn bộ 8 keyframe cinematic đồng nhất, 39 overlay PNG RGBA và 8 flipbook 4×4 được sinh bằng pipeline cục bộ miễn phí **Blender 5.3.1 + Python**.
- **Bản quyền:** 100% tài sản nguyên bản tạo mới cho dự án Blade Hunt (không lấy asset bên thứ ba có bản quyền).
- **Hoàn tác (Rollback):** Chỉ cần xóa thư mục `assets/vfx/SECRET10/` và `docs/handoffs/SECRET10/06/` — không ảnh hưởng bất kỳ file runtime, config hay scene `.rbxl` nào.
