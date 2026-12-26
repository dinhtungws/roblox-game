---
name: roblox-ui-builder
description: Quy trình xây dựng giao diện Roblox hiện đại hoàn toàn bằng code Luau (responsive PC & Mobile), thiết kế tâm ngắm động, thanh tụ lực kiếm, Shop, Animal Index và tạo icon 2D.
---

# Roblox Responsive UI/UX & 2D Asset Builder

## Khi nào sử dụng
Áp dụng khi tạo HUD, tâm ngắm (crosshair), thanh tụ lực, cửa hàng kiếm (Shop), bảng bộ sưu tập động vật (Index), thông báo hạ gục hoặc khi cần sinh icon 2D cho UI.

## 1. Quy tắc Layout Responsive (PC + Mobile + Tablet)
- **Ưu tiên `Scale`, hạn chế `Offset`:** Mọi vị trí (`Position`) và kích thước (`Size`) của khung chính phải dùng `UDim2.fromScale(x, y)`. Chỉ dùng `Offset` cho `UIPadding` nhỏ hoặc độ dày viền (`UIStroke`).
- **Giữ đúng tỷ lệ khung hình:** Bắt buộc gắn `UIAspectRatioConstraint` vào mọi khung cửa sổ (Modal), thẻ vật phẩm (Card) và nút tròn/vuông để không bị méo trên màn hình siêu rộng hoặc điện thoại dọc.
- **Giới hạn kích thước:** Dùng `UISizeConstraint` (`MinSize`, `MaxSize`) cho nút bấm để nút không quá bé trên điện thoại hoặc quá to trên màn hình 4K.
- **Bố cục tự động:** Dùng `UIListLayout` và `UIGridLayout` kết hợp `UIPadding`, không tự tính tay tọa độ từng item trong danh sách.
- Luôn bật `ScreenGui.IgnoreGuiInset = true` cho màn hình phủ toàn cảnh (như hiệu ứng ngắm Focus Aim vignette) và `ResetOnSpawn = false` cho HUD chính.

## 2. Phong cách thị giác (Visual Polish)
Tránh UI hình hộp đơn điệu. Áp dụng đồng bộ bảng màu (Theme Config tại `src/client/UI/Theme.luau`):
- Dùng `UICorner` (`UDim.new(0, 10)` cho khung, `UDim.new(0, 6)` cho nút).
- Dùng `UIStroke` (`Thickness = 2`, `ApplyStrokeMode = Enum.ApplyStrokeMode.Border`) màu sáng nhẹ hoặc màu theo độ hiếm (`Common`: Xám, `Rare`: Xanh dương, `Epic`: Tím, `Legendary`: Vàng cam, `Mythic`: Đỏ rực).
- Dùng `UIGradient` nhẹ từ trên xuống dưới để tạo chiều sâu cho nút mua và nền thẻ.
- **Micro-interactions:** Mọi nút bấm phải có hiệu ứng phóng nhẹ (`1.0 -> 1.05`) khi di chuột (`MouseEnter`) và co nhẹ (`0.95`) khi nhấn (`MouseButton1Down`) bằng `TweenService` (`Quad`, `0.12s`).

## 3. Các thành phần UI đặc thù của game Blade Hunt
1. **Dynamic Crosshair & Charge Indicator:**
   - Tâm ngắm 4 vạch ở chính giữa màn hình (`AnchorPoint = Vector2.new(0.5, 0.5)`, `Position = UDim2.fromScale(0.5, 0.5)`).
   - Khi vào chế độ Focus Aim (giữ chuột phải), 4 vạch thu hẹp lại thể hiện độ chính xác tăng lên + hiện thanh tụ lực uốn cong hoặc thanh ngang mỏng ngay dưới tâm ngắm.
   - Khi bắn trúng đích, chớp hình dấu X nhỏ (Hitmarker: màu trắng cho Body, màu vàng/đỏ cho Headshot).
2. **HUD Tối giản:**
   - Góc trên trái: Tiền (Coins), Cấp độ, thanh XP.
   - Cạnh dưới: Thanh chọn nhanh Kiếm đang sở hữu + nút mở Shop / Index.
   - Trên Mobile: Tự động hiện nút `AIM` và `CHARGE/SLASH` (kiểm tra qua `UserInputService.TouchEnabled`).
3. **Shop & Animal Index Modals:**
   - Shop chia 2 cột: Trái là lưới danh sách kiếm (`ScrollingFrame` + `UIGridLayout`), Phải là bảng chi tiết thông số (`Damage`, `Range`, `Charge Speed`, `Special Ability`) + nút `Mua / Trang bị`.
   - Animal Index hiển thị bóng đen (silhouette) cho loài chưa săn được, hiện đủ màu + kỷ lục khoảng cách săn xa nhất (`Best Distance: 185m`) cho loài đã hạ gục.

## 4. Tự tạo Icon 2D bằng Python
Khi chưa có icon kiếm hoặc icon UI, viết script Python dùng `Pillow` hoặc `cairosvg` tạo bộ icon PNG `256x256` nền trong suốt lưu vào `assets/textures/icons/`, đặt tên trùng khớp với `Id` trong file Config (`wooden_katana.png`, `frost_greatsword.png`, `icon_coin.png`, `icon_crosshair.png`).