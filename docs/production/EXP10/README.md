# Blade Hunt · EXP-10

## Kiểm tra trong Roblox Studio trên Windows

Mỗi ảnh dưới đây được chụp ở Play Client trong bản EXP10-Verify với camera QA tại lối vào, ẩn HUD, Range 58 triệu trên hồ sơ thử không ghi DataStore. Hình khối và ánh sáng trong game được giản lược so với tranh. Vòm và công trình cuối đường được nâng lên để chừa lối qua vùng kế tiếp.

| Vùng | Range mở | Range đầy | Quái săn thành công trong Studio | Phẩm |
|---|---:|---:|---|---|
| [06 Pearlwake Reef](Biome6.jpg) | 12.260.000 | 20.000.000 | Abyss Watcher | Mythic |
| [07 Emberbell Foundry](Biome7.jpg) | 20.000.000 | 28.000.000 | Magma Spawn | Legendary |
| [08 Mooncap Hollow](Biome8.jpg) | 28.000.000 | 37.000.000 | Root Stalker | Mythic |
| [09 Kitewind Heights](Biome9.jpg) | 37.000.000 | 47.000.000 | Masked Ronin | Secret |
| [10 Eclipse Court](Biome10.jpg) | 47.000.000 | 58.000.000 | Abyss Executioner | Ascendant |

Đã gọi TryStartHunt trên hồ sơ tạm, dùng Skip chuyến bay, gửi chọn quái đang chạy với vị trí thật, kiểm tra kết quả server và danh sách Index sau khi nhận. Cả năm loài đều vào Index, phiên cuối đã đóng. [Ảnh Index](Index.jpg) chụp sau lượt Eclipse Court. Camera QA và các lệnh kiểm thử chỉ tồn tại trong Play. Mở map bằng tiến trình huấn luyện và trang bị bình thường ở bản chơi.

## Bàn giao

Bản HuntDice.rbxl có cùng SHA-256 với EXP10-FaceQA chạy trên Studio, 7227640902600E6DA905F2C3FE921E9BB56A619740110E8055CBB884DF2DC02A. Sau lượt thử săn ở Verify, bản cuối thêm texture mặt 48 × 48 từ ảnh người dùng. [Kiểm thử Play Client](../../../tools/qa/Expansion10.luau) đạt 10 waypoint, đúng bảng phẩm, tổng trọng số, 62 loài × 8 kích thước × 8 biến thể với Body là MeshPart và 22% thưởng cũ. A03 ngoại tuyến đạt 5/5 sau khi cập nhật danh sách 24 controller. StyLua và Selene đạt. Chưa chạy lại năm lượt săn sau thay đổi texture.

Ảnh chụp quái từ MonsterFactory trong Studio, xếp hàng và chuẩn hóa tỷ lệ riêng để kiểm tra, từ trái sang phải theo bảng phẩm. So với ảnh Gemini, hình tay, vũ khí, giáp và chi tiết nhỏ được giản lược rõ rệt. Một số khuôn mặt có thể bị kéo ở cạnh khi nhìn chéo.

| 06 | 07 | 08 | 09 | 10 |
|---|---|---|---|---|
| [Rạn ngọc](Monsters6.jpg) | [Lò rèn](Monsters7.jpg) | [Rừng nấm](Monsters8.jpg) | [Đỉnh diều](Monsters9.jpg) | [Nhật thực](Monsters10.jpg) |

- [30 mẫu Blender](../../../assets/models/expansion/monsters/Collection.png), [file nguồn](../../../assets/models/expansion/monsters/SlashForMonster.blend), [số tam giác nguồn](../../../assets/models/expansion/monsters/triangles.json) và 30 FBX cùng thư mục. Mỗi mẫu nguồn có 1.124–3.704 tam giác. Dữ liệu runtime giảm tam giác và ghép khớp trong Roblox. FBX xuất các phần mesh riêng.
- [Danh mục phẩm](../RANK-10.md) và [quy tắc, tỷ lệ cùng mô phỏng Range](../../../GAME_DESIGN.md). Trail 6–10 chỉ trang trí. Thông báo và đấu đặc biệt xét hai vị trí cuối từng vùng mới, giữ nhánh size và mutation. Phần thưởng Index đủ năm bộ cũ vẫn là +22% Cash và Train.
- Nguồn nghệ thuật là 10 ảnh Gemini người dùng cung cấp để dựng game này. Dựng hình bằng script Blender và hình học Roblox. Không nhập asset Marketplace mới. Chưa xác minh quyền phát hành công khai với bên thứ ba. Không publish.
- Tái tạo mesh bằng Blender chạy tools/blender_scripts/gen_monster_collection.py với đối số sau dấu -- là expansion. Tiếp theo chạy tools/blender_scripts/monster_expansion_paint.py với thư mục chứa 5 ảnh lineup gốc. Tên tệp đầu vào theo danh sách refs trong script. Không chạy generator không đối số vì sẽ dựng lại bộ cũ.
- Trước khi phát hành cần kiểm tra máy thật, hai client, Skip và hồi sinh liên tục, giao diện dọc, quyền EditableMesh, lưu và tải lại. Khi thiếu bộ nhớ máy có thể dùng bản hình khối dự phòng. Studio đã báo một số asset âm thanh cũ không tải được. Chưa đo FPS mobile.
- Hoàn tác cục bộ bằng HuntDice-before-EXP10.rbxl ở gốc project. Bản này không bao gồm dữ liệu của người chơi. Trước khi hạ phiên bản sau phát hành cần xử lý ID loài đã lưu.
