# VIS40-MON · 04 · Windows, Blender 5.3.1

## Kiểm tra lại trong Studio Play trên Windows

[62 ảnh và 10 cổng](Play/Index.html) · [Kết quả](Play/checks.json) · [ZIP](StudioPlay.zip)

HuntDice.rbxl SHA256 F5F63F40BD6851CDFD4FAC26BF9A3DFF82D811E303413716840CD4936BD1C1D5. Bản đầu hết bộ nhớ mesh ở Bloom Golem và Wind Puppeteer. Sau giảm lưới và chỉnh hình, 61 loài có 123.636 tam giác, tối đa 2.704. PASS 62/62 MonsterFactory.Create mặc định trên Play Client bằng LocalScript dùng chung cache, BlenderMesh và Body MeshPart. Ảnh cắt từ nhóm ba, cùng camera, tắt outline, chuẩn hóa kích thước. Chụp lại nhóm 3, 4, 5, 19, 20, 21 sau chỉnh lần cuối. PASS StyLua, Selene, Rojo. Ảnh Blender bên dưới thuộc lượt trước.

PASS kiểm tra VFX 60 cổng trên client PC với IsActive ép bật rồi tắt tạm thời. Mỗi hàng log gồm số vệt ở hai lần đo, tổng tọa độ Y có đổi và số vệt sau tắt. Đo lại các cổng chưa ổn định với thời gian chờ 1,1 s. Năm biome mở rộng dùng DarkFloor thay cho thanh sáng bị thiếu. Chưa kiểm progression mở khóa, toàn bộ size, mutation, touch, FPS hoặc bộ nhớ máy thật. Chưa publish.

## Bản đầu trước Play

Giữ nguyên chick trong game. 61 loài còn lại dùng sculpt nội bộ hiện có, thêm các cụm chi tiết theo loài trên vai, cánh, đầu và thân, tăng mức giữ hình khi giảm lưới. Giữ tên khớp, biên XYZ, atlas 48 px nhóm mở rộng và chiếu lại UV theo mốc cũ. Không thêm ID ngoài hoặc đổi API.

- [Thư viện từng loài](../../../../assets/models/VIS40/Bestiary/Index.html) · [Ảnh Blender góc nghiêng](../../../../assets/models/VIS40/Bestiary/Gallery.png) · [Số liệu](../../../../assets/models/VIS40/Bestiary/counts.json)
- PASS kiểm tra tĩnh 61 bộ biên, tên khớp, chỉ số mặt. Tổng 63.553 lên 140.452 tam giác trong game, tối đa 3.162. Nguồn sửa tối đa 5.452. PASS nhập ngược 62 FBX, đúng số tam giác và có Head, Body. Ảnh nguồn chưa áp dụng giảm lưới hoặc texture runtime.
- PASS StyLua 2.7.0, Selene 0.33.0 và Rojo 7.8.1 build HuntDice.rbxl. Blender báo lỗi cache thumbnail, mở lại Bestiary.blend và render Gallery.png thành công.
- Dựng lại bằng blender -b -P tools/blender_scripts/monster_vis40.py, thêm -- apply để chép vào nguồn. Kiểm tra bằng blender -b assets/models/VIS40/Bestiary/Bestiary.blend -P assets/models/VIS40/Bestiary/check.py.
- Chưa Play. QA mở HuntDice.rbxl, tạo đủ 62 loài qua MonsterFactory, kiểm Body là MeshPart, so mặt, chuyển động, điểm chân, size và mutation trên PC và mobile. Đặc biệt đo bộ nhớ nạp trước, fallback, tốc độ khởi động và GPU. Kiểm tra cổng gần, xa và đổi biome. Chưa duyệt phát hành.
- Hoàn tác mesh bằng bản Before trong thư mục Bestiary, chỉ chép lại 61 module đã đổi vào src/replicated/Shared/Voxels/MonsterGeometry rồi build lại. Place đối chiếu HuntDice-before-VIS40-MON.rbxl.
