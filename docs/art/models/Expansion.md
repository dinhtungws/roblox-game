# Quái vùng 06–10

04 tự dựng hình bằng Blender với 5 ảnh tham chiếu Gemini do người dùng cung cấp (thứ tự vùng 06–10 tương ứng ảnh 4, 3, 2, 1, 5). Không phân phối ảnh gốc, không nhập mesh ngoài hoặc script bên thứ ba. Mesh và màu được sinh cho Blade Hunt. Quyền thương mại của ảnh tham chiếu chưa được xác minh độc lập.

Chạy từ thư mục gốc

```
blender -b -P tools/blender_scripts/gen_monster_collection.py -- expansion
blender -b assets/models/expansion/monsters/SlashForMonster.blend -P tools/blender_scripts/render_monsters.py -- sheet
```

Mở assets/models/expansion/monsters/SlashForMonster.blend hoặc từng FBX trong cùng thư mục. Collection.png xếp từ trái qua phải, mỗi hàng một biome, theo thứ tự bảng RANK-10, hàng cuối ảnh render có khoảng trống do khung dùng chung với 32 mẫu cũ. Tọa độ gốc giữa chân, nhìn về -Y Blender, -Z Roblox. Kích thước trước scale tối đa 3,38 studs cao và 4,35 studs rộng. Bản Blender dùng màu theo mặt. Sau bước xuất Blender, chạy python tools/blender_scripts/monster_expansion_paint.py D:/Downloads để áp màu mặt trước từ năm ảnh tham chiếu. Từng ID dùng một atlas 48×48 RGB565 riêng cho đầu. Các chi tiết phát sáng ghép vào phần cha trong runtime để tiết kiệm mesh. Chi phí nguồn 1.124–3.704 tam giác, xem triangles.json. Các phần Body, Head, Arm, Leg và Wing dùng chuyển động hiện tại. Tay phụ cùng phía đi theo tay chính.

MonsterGeometry chứa bản giảm đa giác cho BlenderMonsters. ExpansionBoxes là hình khối dự phòng khi thiếu ngân sách EditableMesh. Đã kiểm 30 bộ hộp khác nhau, kích thước dương, StyLua và Selene. Bản trước khi áp atlas đạt 62/62 trong Studio theo 01. Cần kiểm lại bản atlas trong Play. Tổng 19.642 tam giác trong runtime của 30 mẫu mở rộng. Hoàn tác riêng bước áp màu bằng assets/models/expansion/rollback.zip từ gốc project. Các mẫu được giản lược so với ảnh nhất là ngón, mắt, vết nứt và hoa văn, chưa có texture HD. Hoàn tác cùng bảng 30 loài, gỡ đoạn nạp ExpansionBoxes trong VoxelMonsterBlueprints và các module hình học theo ID.



