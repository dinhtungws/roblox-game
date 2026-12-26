---
name: roblox-luau-dev
description: Quy chuẩn kiến trúc Rojo, lập trình Luau strict typing, hệ thống combat phóng kiếm/kiếm khí Server-Authoritative, AI động vật và lưu dữ liệu an toàn cho game Roblox.
---

# Roblox Luau Architecture & Combat Development

## Khi nào sử dụng
Áp dụng cho mọi tác vụ viết code Luau, thiết kế kiến trúc hệ thống, xử lý mạng (RemoteEvent/RemoteFunction), vật lý đường bay (projectile), kinh tế game và DataStore.

## 1. Cấu trúc thư mục Rojo chuẩn
Luôn tổ chức dự án theo cấu trúc sau và đồng bộ qua `default.project.json`:
```text
src/
├── server/          # ServerScriptService (Logic gốc, xác thực sát thương, DataStore, Spawner)
│   ├── Services/    # ModuleScript quản lý từng hệ thống (CombatService, EconomyService, AnimalService)
│   └── Main.server.luau
├── client/          # StarterPlayerScripts (Input, Camera, Visual Projectile, VFX, UI)
│   ├── Controllers/ # ModuleScript phía client (CombatController, CameraController, UIController)
│   └── Main.client.luau
└── shared/          # ReplicatedStorage (Configs, Remotes, Types, Math/Physics Utilities)
    ├── Configs/     # Swords.luau, Animals.luau, Biomes.luau, Sounds.luau
    ├── Modules/     # ProjectileMath.luau, Signal.luau
    └── Types.luau
```

## 2. Quy chuẩn viết code Luau
- Bắt buộc đặt `--!strict` ở dòng đầu tiên của mọi file `.luau`.
- Khai báo kiểu dữ liệu rõ ràng cho tham số hàm, giá trị trả về và bảng cấu hình trong `Types.luau`.
- Dùng `task.wait`, `task.spawn`, `task.delay`, `task.defer`. Cấm dùng `wait()`, `spawn()`, `delay()` cũ.
- Dọn dẹp toàn bộ `RBXScriptConnection` và đối tượng tạm khi nhân vật chết hoặc người chơi thoát để tránh rò rỉ bộ nhớ (memory leak).
- Mọi chỉ số game (giá kiếm, sát thương, tốc độ bay, tỷ lệ xuất hiện động vật) phải tách ra file Config (Data-Driven), không hardcode trong logic.

## 3. Cơ chế Combat Phóng Kiếm & Kiếm Khí (Server-Authoritative)
Để đảm bảo vừa mượt 60fps vừa chống exploit:
1. **Client-Side Visuals:** Khi người chơi thả chuột sau khi tụ lực (`ChargeRatio` từ `0` đến `1`), Client ngay lập tức tạo hiệu ứng đường bay kiếm/kiếm khí và gửi yêu cầu bắn (`FireSwordRemote:FireServer(origin, direction, chargeRatio, clientTimestamp)`).
2. **Projectile Physics (Dùng chung tại `shared/Modules/ProjectileMath.luau`):**
   - Mô phỏng đường bay từng bước theo `dt` (Stepped Raycast):
     `nextPos = pos + velocity * dt + 0.5 * Vector3.new(0, -gravity, 0) * dt * dt`
   - Dùng `workspace:Raycast(pos, nextPos - pos, raycastParams)` để phát hiện va chạm, tránh lỗi kiếm bay xuyên vật thể ở tốc độ cao.
   - Cho phép cơ chế xuyên mục tiêu (Pierce) đối với các thanh kiếm cấp cao.
3. **Server Validation:**
   - Server kiểm tra hồi chiêu (`Cooldown`), kiếm người chơi đang trang bị, khoảng cách giữa `origin` và vị trí thực của nhân vật (sai số cho phép tối đa 15 studs).
   - Server tự chạy mô phỏng quỹ đạo hoặc kiểm tra vùng trúng đích (Hitbox `Head` x2 sát thương, `Body` x1 sát thương).
   - Tính **Long-Range Bonus:** Nếu khoảng cách hạ gục lớn hơn 80 studs, nhân thêm thưởng tiền và sát thương theo công thức bậc thang.

## 4. Lưu dữ liệu (DataStore)
- Dùng `DataStoreService` có bọc `pcall` + cơ chế retry (tối đa 3 lần, exponential backoff).
- Tự động lưu định kỳ mỗi 180 giây, khi người chơi thoát (`PlayerRemoving`), và khi server tắt (`game:BindToClose`).
- Luôn có dữ liệu mặc định (Default Profile) và tự động bổ sung các field mới (schema migration) khi cập nhật game.

## 5. Kiểm tra trước khi kết thúc (Verification Checklist)
- Chạy `selene src/` để đảm bảo không có lỗi logic/biến chưa khai báo.
- Chạy `stylua --check src/` để kiểm tra format.
- Chạy `rojo build -o build.rbxlx` để xác nhận file `default.project.json` biên dịch không lỗi.