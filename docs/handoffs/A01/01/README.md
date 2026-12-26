# A01 — Bàn giao nguồn Alpha cho QA

Ngày 21/12/2026, HEAD af6b1da. [Manifest](../../../production/A01.csv) ghi trạng thái Git, số byte và SHA-256 theo nội dung trên đĩa. Cột modified gồm thay đổi so với HEAD. Không stage, commit hay thay đổi place.

- [x] 191 file bàn giao build gồm 185 Luau, default.project.json, WeaponPilot.rbxmx, rokit.toml, stylua.toml, selene.toml và .gitignore. 3 tracked không đổi, 7 modified, 181 untracked (177 Luau và 4 file cấu hình), 0 ignored trong bộ này. Cả hai Main đều untracked.
- [x] 34 công cụ ngoại tuyến ghi riêng với scope tool. 6 tracked, 28 untracked. gen_monster_collection và assemble_review liên quan MonsterGeometry, bake_monster_hd tạo MonsterHD, gen_weapon_collection tạo BladeGeometry, gen_solstice tạo StarwingData, optimize_oni tạo OniData. Giữ các module đầu ra trong bộ build. Chưa xác nhận tái sinh từng asset từ file nghệ thuật gốc, chuyển 04 kiểm ở C03.
- [x] Rojo 7.8.1 build thành công khi chỉ chép 191 file vào thư mục trống. Kiểm tra lại cả 225 hash và đối chiếu từng byte trong BladeHunt-A01.zip. ZIP không chứa tool ngoại tuyến, place, log, lock, .env hay hồ sơ người chơi. SHA-256 của ZIP là 0F274AC8FEB29ADB51C88CEC7E31C2CBCD2DBDCA4808E6DEB24885EAC00F45A4.
- [x] Đối chứng git archive HEAD trong thư mục trống có 8 Luau, Rojo dừng tại src/replicated/Remotes. Đây là lỗi tái tạo bản Git còn mở cho A05. ZIP chỉ phục vụ kiểm tra bản làm việc.
- [ ] Trước A05, từng chủ file đối chiếu manifest và đưa đúng nguồn vào revision bàn giao. QA checkout lại, build và xác nhận log boot. Không dùng git add toàn repo.

Chạy lại từ gốc bằng Python 3.12 và Rojo với lệnh `python docs/production/inventory.py` để cập nhật CSV. Thêm `--zip <đường-dẫn-mới-ngoài-repo>` để tạo gói mới. Dùng đường dẫn tuyệt đối. Nếu có thay đổi, tạo bản bàn giao mới trước khi so sánh hash. Khôi phục tài liệu A01 bằng cách bỏ script, CSV và báo cáo của đợt này.
