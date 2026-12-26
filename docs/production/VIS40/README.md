# VIS40 · Blade Hunt
Mở Review.html để xem 15 bộ. Angles chứa PNG nền trong suốt, 0 chính diện, 1 xoay 53° và nghiêng 13°, 2 nhìn mặt sau 151°. Rime Fangs dùng một lưỡi làm mẫu, game nhân đôi khi trang bị.
Nguồn nội bộ từ assets/models/weapons/*.fbx, màu và tên theo tools/blender_scripts/gen_weapon_collection.py. Các cảnh Scenes dùng chung mesh cho ba góc, bổ sung cạnh mài không phá hủy, vân và độ nhám theo vật liệu. Chỉ dùng để duyệt và tạo tham chiếu. Chưa tạo mesh mới bằng Tripo, chưa kiểm tra nhập Studio và chưa thay đổi game. Trần 3000 tris áp dụng cho bản game sau khi tối ưu, không áp dụng modifier render vào game.
Tạo lại từ thư mục VIS40 với Blender 5.3 bằng blender -b -P refs.py và blender -b -P refs.py -- --save rồi chạy assemble.ps1. Bỏ thư mục VIS40 để hoàn tác bộ tham chiếu.
