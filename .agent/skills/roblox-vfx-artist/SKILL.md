---
name: roblox-vfx-artist
description: Quy trình tạo VFX kiếm khí, hiệu ứng tụ lực, vệt sáng bay, Hitstop, Camera Shake, chữ sát thương nổi và sinh texture VFX PNG trong suốt bằng Python cho Roblox.
---

# Roblox Procedural VFX & Game Feel

## Khi nào sử dụng
Áp dụng khi xây dựng hiệu ứng kỹ năng kiếm, phản hồi trúng đòn (impact), hiệu ứng môi trường hoặc khi cần tạo file ảnh texture (`.png`) cho `ParticleEmitter`, `Trail`, `Beam`.

## 1. Quy tắc hiệu năng & Kiến trúc VFX
- **100% Client-Side Rendering:** Server KHÔNG BAO GIỜ tạo `ParticleEmitter`, `TweenService` hay `Trail` để gửi xuống Client. Server chỉ gửi sự kiện gọn nhẹ (`VFXRemote:FireAllClients("SwordSlash", payload)`), Client tự render.
- **Tự hủy an toàn:** Mọi đối tượng VFX phải có thời gian sống rõ ràng. Với `ParticleEmitter`, tắt `Enabled = false` trước rồi dùng `task.delay(maxLifetime, part.Destroy, part)` để hạt biến mất tự nhiên không bị cắt cụt.
- Dùng `Part.CanCollide = false`, `Part.CanQuery = false`, `Part.CanTouch = false`, `Part.CastShadow = false` cho mọi part VFX.

## 2. Bộ VFX chuẩn cho Combat Kiếm Tầm Xa
Mỗi thanh kiếm cần đủ 4 pha hiệu ứng:
1. **Pha Tụ Lực (Charge Aura):**
   - Gắn `ParticleEmitter` hút hạt vào trong (`Drag` cao, tốc độ hướng tâm) + `PointLight` tăng `Brightness` theo `ChargeRatio`.
   - Đổi màu lưỡi kiếm nhẹ qua `Highlight` khi đạt 100% tụ lực kèm tiếng "ting" và một vòng sóng xung kích nhỏ (`TweenService` phóng to `MeshPart` hình nhẫn + tăng `Transparency` lên 1).
2. **Pha Bay (Projectile & Sword Aura):**
   - **Kiếm ném xoay:** Xoay model quanh trục cục bộ bằng `CFrame.Angles`, gắn 2 `Attachment` ở mũi và chuôi kiếm nối bằng `Trail` (`FaceCamera = true`, `LightEmission = 1`, `Transparency` mờ dần ở đuôi).
   - **Sóng kiếm khí (Crescent Slash):** Dùng nhóm Part/Mesh hình trăng lưỡi liềm có vật liệu `Neon`, kèm `Beam` cong tạo viền sáng và `ParticleEmitter` thả tàn lửa/tuyết/gió dọc đường bay.
3. **Pha Trúng Đích (Impact & Game Feel):**
   - **Hit Flash:** Gắn `Highlight` màu trắng/vàng (chí mạng) vào con thú trong `0.08` giây rồi xóa.
   - **Burst Particles:** Gọi `:Emit(15)` cho tia lửa góc rộng và `:Emit(1)` cho vòng tròn va chạm (`Orientation = FacingCamera`).
   - **Hitstop & Camera Shake:** Nếu là đòn Chí mạng (Headshot) hoặc hạ gục tầm xa, rung nhẹ camera bằng hàm tắt dần (damped spring/perlin noise) trong `0.15s` và thêm hiệu ứng phóng nhẹ `FOV` (`70 -> 74 -> 70`).
4. **Floating Damage & Distance Pop-up:**
   - Dùng `BillboardGui` (`AlwaysOnTop = true`) bay lên theo đường parabol nhỏ bằng `TweenService`.
   - Hiển thị rõ khoảng cách nếu trên 60m, ví dụ: `CRIT! 240 • 142m`.

## 3. Tự tạo Texture VFX (PNG trong suốt) bằng Python
Khi cần texture cho `ParticleEmitter` hoặc `Beam` mà chưa có sẵn `rbxassetid://`:
- Viết script Python dùng `Pillow` (`PIL`) + `numpy` xuất ảnh `512x512` nền trong suốt (`RGBA`) vào thư mục `assets/textures/vfx/`.
- Các loại texture cơ bản cần tạo:
  - `soft_glow.png`: Đốm sáng radial gradient mượt để làm hào quang/tụ lực.
  - `slash_arc.png`: Vệt chém lưỡi liềm sắc ở giữa, nhọn và mờ dần hai đầu.
  - `spark_streak.png`: Tia sáng kéo dài theo chiều dọc cho hiệu ứng va chạm.
  - `shockwave_ring.png`: Vòng tròn năng lượng có viền ngoài sắc, mờ dần vào tâm.
- Ghi chú rõ đường dẫn file đã xuất và đặt placeholder ID trong `src/shared/Configs/VFXAssets.luau` để người dùng upload lên Roblox Creator Hub và dán ID vào.