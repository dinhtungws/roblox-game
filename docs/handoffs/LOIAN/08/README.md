# Lôi Ấn · Vực Gương

**08 | Dựng cảnh, camera, trình diễn trong Hunt và video kiểm tra.** Dựa trên [17 cảnh và 540 khung](../../REDPLAY/08/Direction/Shots.csv). Phối hợp 06 phụ trách sân và 11 phụ trách âm thanh.

- [Xem phim](LoiAn.mp4) · H.264 1604 × 642, 30 hình/giây, 18,000 giây, AAC stereo 48 kHz. Cảnh chớp tương phản mạnh ở 14,60–14,77 giây.
- [Bảng 17 cảnh](LoiAn-Shots.jpg) · [Ảnh gốc từng khung](Frames/) · [Bản phối](../11/LoiAn.wav) · [Mốc tiếng](../11/Cues.csv).
- Mốc từ F000. Nhát kiếm tại F054, 084, 180, 213, 270. Đỡ F124. Giọt nước lăn trên lưỡi kiếm rồi chạm nước F329. F396 xuyên qua mục tiêu, năm dấu hút vào đường cắt. F438–442 là năm hình riêng. Nổ F443, dư âm F476, trả quyền cho controller ở giây 18.

## Tích hợp

- Trong game, HuntCutsceneController gọi SecretDuel.play(context) ở nhánh shouldDuel của lượt săn hợp lệ. Module dùng chung cơ chế alive và Maid hiện có. Giữ thời lượng EggHatchCutscene độc lập. Không thay luật, phần thưởng, remote hay dữ liệu máy chủ.
- Nguồn chính là src/client/Modules/SecretDuel.luau và src/client/Modules/VFX/SecretCinematic.luau. Dùng cùng nhau. Kiếm và quái từ game, ánh điện dựng từ các đoạn Beam thuôn chồng nhiều lớp, góc và nhánh biến đổi theo thời gian. Cảnh quay dùng void_rift_katana và blizzard_yeti cao 6,5 stud. Xem [sân](../06/README.md) và [âm thanh](../11/README.md) để biết nguồn.
- Bản quay ở Roblox Studio Edit trên Windows trong một place QA riêng. Tạm áp tư thế khớp trực tiếp cho avatar và quái thay cho bước mô phỏng. Đặt thuộc tính SecretSeekFrame của GUI theo chỉ số cảnh, đợi render ổn định rồi lấy hình từ cửa sổ Studio bằng FFmpeg. Dùng mã khung ngoài vùng ảnh để loại bản trùng. Script grade.py chỉ bổ sung quầng sáng cục bộ ở vùng đỏ, giữ khung va chạm gốc rồi ghép tiếng. Âm thanh trong game dùng các cue hiện có. Bản mix stereo không đưa lên Roblox.

## Kiểm tra

- PASS · StyLua, Selene cho cả hai module và Rojo build HuntDice.rbxl.
- PASS · Kiểm kê F000–539 đủ 540 tệp khác nhau. Đọc lại video bằng FFprobe và giải mã tới cuối với FFmpeg.
- PASS phạm vi Studio Edit · Hủy ở F440 qua alive, thử cả hai trạng thái ReduceFlash. Khi bật, khung đồ họa không xuất hiện. Chạy hết từ F531. Đã kiểm tra khôi phục camera, FOV, ánh sáng, dọn folder, GUI thử và hiệu ứng hậu kỳ.
- Chưa xác nhận toàn lượt Hunt trong Play, giao diện Skip trên máy thật, trứng sau chuyển cảnh, hiệu năng mobile, nhiều lượt liên tiếp hay mọi rig/vũ khí. Tỉ lệ camera, phản chiếu và độ sáng có thể khác theo thiết bị. Giữ nguyên bản video khi so sánh. Chưa xuất bản.
- Để thử trong game, khởi chạy bản build tại Studio, vào lượt Secret hợp lệ, thử Skip trước/sau F396, tại F440 và ngay trước chuyển sang cảnh nở. Kết quả chỉ được xử lý một lần, camera và nút điều khiển phải được khôi phục. Kiểm tra thêm ở 0,5× và lúc respawn.
- Hoàn tác bằng cách so sánh Before.txt và ../06/Eclipse.luau.txt với nguồn mới, phục hồi hai module đồng bộ nếu chưa có thay đổi khác, rồi build lại. Before.rbxl chỉ để đối chiếu.

