# GATE64 · VFX 06

Trong src/client/Modules/VFX/, GateArt giảm đèn từ 1,87–2,73 xuống 1,20–1,70 và giảm tỷ lệ pha trắng ở gradient dưới và ngưỡng cửa. SpawnGate bỏ GateWisp, giảm tối đa 18 Part trên mobile hoặc 50 trên PC. Giữ API, giới hạn 3/5 vòm và khoảng cách 60/110 studs.

PASS StyLua, Selene và Rojo với HuntDice-GATE64.rbxl. Windows Studio Play Client, bật IsActive từng cửa trên client và hướng camera vào cửa. starter_meadow64.jpg và desert_canyon64.jpg cho thấy xoáy và màu chân cửa. Tám biome khác chưa xác nhận tại chỗ do ảnh trống hoặc thiếu vòm khi đổi camera.

![Mười mẫu trên sân thử riêng](Gallery64.jpg)

Gọi GateArt.new với Maid riêng, dựng 10 mẫu cùng ánh sáng, cùng thời điểm. Từ trái qua phải, hàng trên là Eclipse, Kitewind, Mooncap, Foundry, Reef. Hàng dưới là Alien, Robot, Snow, Desert, Meadow. Sau DoCleaning còn 0 RiftArch và 0 GateWisp trong Workspace. Chưa đo FPS trên mobile hoặc kiểm tiến trình mở khóa.

Để hoàn tác, khôi phục hai tệp *.pre64.txt ở đây vào module .luau cùng tên và build lại.
