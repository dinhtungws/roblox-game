# Handoff HUNT-MOBILE-05 (Agent 05 — Rigger & Animator)

## Phạm vi đã sửa
- `src/client/Controllers/MonsterAnimatorController.luau`

## Changelog
1. **Chính sách khoảng cách & Fast Mode:**
   - **Normal Mode (`FastMode = false`):** Bỏ hoàn toàn giới hạn cắt xa (chạy mượt ở mọi khoảng cách). Sửa lỗi cũ khi quái vượt 175 studs bị throttle 12 Hz và reset `actor.Velocity = Vector3.zero` khiến `flatSpeed = 0` và `moveBlend = 0` (đứng cứng chân dù vẫn di chuyển). Bỏ stagger 18/30 Hz trên touch ở Normal Mode.
   - **Fast Mode (`FastMode = true`):** Giữ nguyên cull 60 studs (`FAST_ANIM_MAX_DIST = 60`), frustum check trên 34 studs (`NEAR_ALWAYS_DIST = 34`), resample path 8 Hz trên 90 studs và touch stagger trên 50 studs.
   - **Chuyển chế độ & Cleanup:** Thêm `PoseCulled` để khi vào trạng thái cull ở Fast Mode, `MonsterRig.ResetPose(handles)` chỉ chạy đúng 1 lần (tránh quái đứng cứng giữa bước chân). Khi bật/tắt `FastMode` trong `applyMode()`, reset ngay `NextFarUpdate = nil`, `LastPoseTick = -1`, `PoseCulled = false` (khi tắt FastMode) để chuyển mượt không trễ khung hình.
2. **Nâng cấp animation toàn bộ quái (62 loài, giữ nguyên `MonsterRig` và `MonsterMotion`):**
   - Tăng biên độ an toàn khớp cho các mẫu sculpted (`Head` 0.72, `Arm` 0.82, `Wing` 0.75, `Tail` 0.68, chi tiết khác 0.50) để chuyển động đọc rõ ở tầm nhìn săn mà không hở khớp.
   - Nâng cấp độ nặng và độ sống động cho các gait: `Tread` (dậm chân nặng + nhún), `Glide`, `Crawl`, `Slither`, `Hover` (Lissajous drift + nghiêng cánh khi rẽ), `Swim` (uốn lượn thủy động), `Waddle`, `Quadruped` và `Biped` (counter-sway vai/hông, nghiêng người khi panic sprint, full-body lift khi gesture `Display`).

## Kiểm chứng
- `stylua --check src/client/Controllers/MonsterAnimatorController.luau`: **PASS**
- `selene src/client/Controllers/MonsterAnimatorController.luau`: **PASS** (0 errors, 0 warnings)
- `rojo build -o HuntDice-HUNT-MOBILE-05-QA.rbxl`: **PASS**
- Studio Play / đo FPS mobile: **Chưa chạy** (chờ QA/01 tích hợp và Play test).

## Rủi ro & Hoàn tác
- Không đổi API công khai, không cấp phát bảng tạm trong vòng `RenderStepped`.
- Hoàn tác bằng `git checkout -- src/client/Controllers/MonsterAnimatorController.luau` hoặc dùng bản `HuntDice.rbxl` trước tích hợp.
