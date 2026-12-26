# ECLIPSE1 · 06 · Nhật thực trên mặt nước

- Tích hợp SecretCinematic.luau từ tệp người dùng cung cấp files (1).zip vào src/client/Modules/VFX/SecretCinematic.luau. Không thêm asset ngoài, ID, script nhúng hoặc emitter. Module chỉ phục vụ SecretDuel.
- API Cinematic.new(folder, isTouch) trả Scene, dùng scene:update(t, view, reduced) theo thời gian giây. Cung cấp thêm track, seg, screenCF cho 08.
- Sửa vùng quản lý tài nguyên để toàn bộ lớp ẩn vẫn thuộc folder và được hủy theo folder. Giảm tốc vòng bằng tích phân smoothstep. ReduceFlash hạ sáng cột, vòm, vòng sóng và cập nhật khi tua lại cùng frame.
- PASS tĩnh Windows PC. StyLua --check và Selene 0 lỗi 0 cảnh báo. Kiểm tra số với bước 1/600 giây từ giây 13 đến 19 cho hệ số tốc độ từ 1 về 0,3, không âm. before.txt trùng byte file ban đầu trong Secret-Claude-Chat.zip.
- Kiểm tra runtime do 08 phụ trách. Khi tua F528–540 vòng không đảo hướng. Tại F605 so sánh ReduceFlash. Khi skip, folder SecretDuel biến mất. Cần đo UIGradient và overdraw trên mobile. Không tự nhận đạt GPU, FPS hoặc Play.
- Hoàn tác bằng cách khôi phục before.txt vào đường dẫn module cùng lúc với bản trước của SecretDuel do 08 quản lý.

## Vòng sửa sau khi xem [ảnh QA lượt đầu](../08/run.jpg)

- Lượt đầu F045 đĩa tối, phản chiếu biến mất F135, vân trăng vụn, sương ngang dày và khói bị kéo thành vệt.
- Thay trăng bằng dòng xoáy lấy 2 mẫu noise mỗi điểm thay cho 9. Mây lấy 4 thay cho 9 mẫu, tăng độ liền khối, giảm tần số. Sương tối dần về cạnh ngoài. Đưa phản chiếu vào khung từ đầu cảnh trên cao. Nâng lớp vẽ trên đĩa nước và đổi nền tím đục.
- Kiểm tra lại StyLua và Selene PASS. 08 phụ trách bản ghi sau thay đổi, cần kiểm tra mặt sàn thực tế và hiệu năng thiết bị.
