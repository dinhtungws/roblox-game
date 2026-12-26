# Prompt cho Claude Code — Secret · Nhật thực trên mặt nước

Bạn là người phụ trách dựng cảnh và lập trình gameplay Roblox trong D:/projects/roblox-game. Hãy trực tiếp triển khai lại phần trình diễn Secret trong Blade Hunt, chạy thử, quay bằng chứng và sửa sau khi so sánh. Tôi đã bỏ giới hạn 10 giây. Lấy 24,8 giây làm bản dựng chuẩn, cho phép dài hơn nếu cần để chuyển sang nở trứng. Ưu tiên khớp chuyển động, tỷ lệ, độ sâu và nhịp sáng tối của video tôi cung cấp. Không tự rút gọn vì sợ dài. Giữ Skip khả dụng suốt cảnh.

## Xem mẫu trước khi sửa

Mở D:/Downloads/0307f0fb-bdf1-4470-a2eb-21664e93695e.mp4 và hai ảnh Shots.jpg, Impact.jpg trong docs/handoffs/SECRET-CINE/08/Claude/. Nếu bạn không đọc được MP4 trực tiếp, dùng FFmpeg cục bộ trích từng khung. Tệp dọc 540×960, 30 fps, 864 khung. Phần game nằm trong dải ngang gần 16:9 ở giữa, crop tham khảo 540:302:0:330. Chỉ dùng F000–743, đánh số từ 0, giây = F/30. F744 bắt đầu outro. Bỏ chữ, thanh đen, watermark và giao diện mạng xã hội. Ảnh trích là tài liệu đối chiếu nội bộ. Không chiếu video vào game, không dùng khung hình làm phông, không trích nhạc hay sao chép asset. Dựng cảnh 3D chuyển động thật bằng nhân vật, quái và vũ khí hiện có của Blade Hunt.

## Trọng tâm đạo diễn

Một người nhỏ bé, nhìn từ sau lưng, đứng trước thiên thể lớn đến mức có thể nuốt cả đấu trường. Thứ chuyển động nhiều nhất là thế giới. Một cú máy liên tục có cảm giác thay đổi quy mô từ sân tập đến vũ trụ rồi quay về. Nhân vật giữ trục giữa, chuyển trọng tâm nhẹ, nâng tay hoặc kiếm có chủ ý khi triệu hồi. Theo dõi tư thế trong mẫu. Đặt quái ở phía trước như mục tiêu bị nhấc lên, lùi xa dần theo phối cảnh. Không thêm địch thật, không làm biến mất model server. Đừng giữ chuỗi năm cú chém, camera xoay quanh hai bên, cận mặt, cú lao xuyên hay ba vụ nổ độc lập của Secret cũ. Chỉ có một lần giải phóng năng lượng với hai đỉnh sáng gần nhau.

## Timeline bắt buộc của bản đầu

Các mốc chuyển pha mềm dưới đây là ước lượng theo ảnh. Chuỗi F585–589 cần khớp từng khung. Dùng timeline tính bằng giây, không đếm frame render của thiết bị.

| Frame | Giây | Dàn cảnh và chuyển động |
|---|---|---|
| 0–29 | 0–1 | Mở bằng ánh sáng ban ngày tại vị trí Hunt. Camera sau lưng, nhân vật ngay dưới tâm, quái ở xa. Lùi và nâng nhẹ để thấy nền quanh chân. Giữ không gian bình thường đủ lâu để người xem nhận ra sự biến đổi. |
| 30–59 | 1–2 | Một đĩa tím nhỏ mở ngay dưới chân, viền mảnh hơi gợn. Làn sóng quét ra theo bán kính, thay nền bằng mặt gương tím đen. Phản chiếu thiên thể xuất hiện trong đĩa trước khi thấy thiên thể thật trên trời. Đây là chi tiết quan trọng nhất của phần mở. |
| 60–134 | 2–4,5 | Rìa sóng vượt mép khung. Màu ngày rút dần, trụ và tường thành khối bóng, chìm khuất lần lượt. Còn lại nhân vật, bóng dưới chân, mây tím và đường chân trời. Chuyển cảnh bằng bề mặt đang lan, tránh fade đen toàn màn. |
| 135–209 | 4,5–7 | Ánh tím bạc mỏng rạch đường chân trời. Mép trên của trăng ló ra từ dưới mặt nước. Hạ góc ngắm từ nhìn xuống sang nhìn ngang, giữ trục nhân vật. Phản chiếu kéo dài xuống dưới, méo ngang từng dải nhỏ. |
| 210–329 | 7–11 | Trăng tiếp tục mọc rất chậm. Vân xoáy tím chàm, lavender và kem sáng trượt bên trong. Mặt trăng sắc hơn bóng nước. Sương chân trời cắt ngang đĩa. Đừng thêm hiệu ứng lấp chỗ trống trong khoảng lặng này. |
| 330–389 | 11–13 | Các cột tối nhô lên tuần tự từ hai bên. Bụi đá, mảnh vụn và mục tiêu từ từ mất trọng lực. Vật gần đi qua rìa nhanh hơn vật xa. Dành lối nhìn sạch từ lưng nhân vật tới tâm trăng. |
| 390–479 | 13–16 | Cung vàng bên ngoài mọc từ hai mép chân trời, tiếp theo là vạch chia, ký hiệu nguyên bản, cung trong và dải sáng mảnh. Mỗi vòng có độ sâu và vận tốc góc khác nhau. Đá lơ lửng cắt qua vòng để chứng minh chiều sâu. Tránh hiện nguyên bộ một lần. |
| 480–539 | 16–18 | Vòng khóa dần, bóng tối ăn từ dưới trái qua mặt trăng. F528 còn vân sáng phía trên phải, khoảng F538–539 đĩa gần đen tuyệt đối. Giữ vành trắng kem pha hồng, tia thể tích mỏng, phản chiếu nhật thực bên dưới. Không giảm exposure toàn cảnh để giả bóng che. |
| 540–563 | 18–18,8 | Giữ lõi đen lớn trên nền vòng vàng đang rung sáng. Mảnh đá treo lơ lửng. Độ sáng vành tăng, vân mặt trăng biến mất. Cho mắt người xem kịp nhận ra nhật thực. |
| 564–584 | 18,8–19,5 | Bẻ nhịp. Vòng, trụ và đá bị hút vào tâm. Đĩa lớn co nhanh, đến F573 chỉ còn một chấm đen có viền sáng, tia kéo ngược vào trong. Giữ chấm nhỏ trên nền xanh đen thêm khoảng 0,35 giây, tiến về trục nhân vật. Phản chiếu co cùng lúc. Đây là khoảng nén trước vụ nổ. |
| 585–589 | 19,5–19,667 | Dựng chính xác năm khung đồ họa bên dưới. |
| 590–604 | 19,667–20,167 | Trở về 3D. Chớp tâm trắng hồng, cột sáng từ phía trên chạm xuống, tia dài ngắn bất đối xứng, vành sóng sát nước lan ra theo phối cảnh, vòm áp suất trong suốt nở vượt khung. Đá đen bung ra và xoay. Sau chớp đầu, tâm hạ sáng để đọc rõ nhân vật. |
| 605–629 | 20,167–21 | Đỉnh sáng thứ hai cùng tâm trong cùng vụ nổ. Sóng thứ hai chạy trên nước. Cột sáng tắt, tia mảnh tan dần, khói tím hồng cuộn thành khối nấm rộng. Có lõi tối và khe sáng, vẫn thấy chiều sâu. |
| 630–683 | 21–22,8 | Để khói chiếm gần hết bầu trời, tro sáng li ti và đá đen trôi ngược chiều. Đường chân trời mảnh và bóng người làm mốc đứng yên. Ánh phản xạ trên nước tắt chậm hơn nguồn một chút. |
| 684–743 | 22,8–24,8 | Vòng vàng mảnh hiện dưới chân, lan ra mép khung. Máy tiến về sau lưng, trụ và đấu trường hiện lại trong bóng tím. Đốm sáng còn rơi. Ghép đúng hướng nhìn sang EggHatchCutscene. Có thể nối thêm 0,3–0,8 giây nếu cần cho camera dịu lại. Không đưa outro vào. |

## Năm khung va chạm — xem Impact.jpg theo hàng từ trái sang phải

- F585, 19,500 giây, một khung. Nền trắng ngà, chùm gai mực đen nhọn, rất lệch nhau về độ dài và độ rộng, hội tụ quanh tâm. Một cung sáng nhỏ nằm trong lõi.
- F586–587, 19,533–19,600 giây, hai khung. Đảo cực sang nền đen tím, lõi sao trắng sáng, gai trắng pha hồng mảnh vươn xa. Khoảng tối giữa gai phải lớn.
- F588–589, 19,600–19,667 giây, hai khung. Nền gradient tím hồng, tâm kem trắng, tia đen kéo từ biên vào, hiện rõ người đen ở giữa thấp và đường ngang màu vàng. F590 cắt về trường sâu 3D ngay.
- Dùng lớp đồ họa riêng cho ba hình này, không chỉ đổi màu toàn màn. Ở 60 Hz giữ tương ứng 2, 4, 4 lần hiển thị khi ổn định. Không kéo dài từng khung bị lỡ làm trôi toàn cảnh. ReduceFlash thay chuỗi đảo trắng đen bằng quầng tím dịu, giữ silhouette, tắt rung và giảm chớp của hai đỉnh nổ. Giữ nguyên thời lượng.

## Tiêu chuẩn hình ảnh

Đo trên vùng game ngang. Các con số sau là mục tiêu thị giác ban đầu, hãy tinh chỉnh theo ảnh cùng frame. Nhân vật gần x=50%, chân ở khoảng 70–82% chiều cao trong đoạn rộng. Đĩa trăng khi mọc đủ chiếm khoảng 35–40% chiều rộng khung ngang, vòng ngoài khoảng 55–65%. Khi co xong, đĩa chỉ còn khoảng 5–7%. Bóng người nhỏ và rõ. Giữ đĩa tròn khi đổi aspect ratio. Với mobile dọc, lùi camera để thấy trọn đĩa và người, cho phép cắt bớt vòng ngoài. Không kéo dãn. Không làm khung dọc TikTok giả.

Màu gợi ý, không phải mẫu đo tuyệt đối — nền #07051B, nước #100A32, tím #6129BE, rìa #AC74F9, mây nổ #D043E8, vàng nhạt #F2BD80, tâm #FFF3E2. Phân cấp trắng chỉ dành cho viền nhật thực và impact. Trăng có vùng sáng tối lớn như mực cuộn, sương và quầng rộng mềm. Tránh quả cầu Neon đồng màu, mặt trăng có hố tròn kiểu hoạt hình, cầu thang hồng neon, sàn sọc sáng hoặc kiến trúc lấn át thiên thể.

Tia đỏ của bản cũ không phải màu chủ đạo trong mẫu. Dùng tím hồng, trắng nóng và vàng nhạt. Nếu cần dấu ấn kiếm đỏ, chỉ dùng sợi đỏ rượu mảnh sát vũ khí, không phủ đỏ không gian. Tia phát xạ có lõi nhỏ thuôn, quầng mềm lớn hơn lõi, biên rách, độ sáng giảm dọc tia. Không dùng que Part, ống tròn đầu bằng, thanh nhựa có specular, nan hoa chia đều hay hình cầu ForceField đặc. Cột sáng cần nhiều lớp nhòe và lõi không đều. Khói phải có chuyển động cuộn nội tại, nhiều lớp khuất nhau, không phóng lớn một PNG.

Phản chiếu là lớp diễn xuất riêng. Dùng hình học phản chiếu đơn giản hoặc dải texture biến dạng cục bộ bên dưới chân trời. Cập nhật theo vị trí đĩa, đường chân trời và camera. Giảm tương phản, xé bóng thành gợn ngang mềm, lệch pha theo chiều sâu. Tránh tạo một mặt trăng thứ hai sắc nét hay nhân đôi cả Workspace. Thêm bóng chân người, cột và sóng nổ. Không để chân trượt trên gương.

Âm thanh mẫu có nhịp dâng đầu cảnh, ngắt ngắn rồi giọng hát và nhạc kéo dài qua pha trăng mọc, nhịp trầm rõ hơn quanh vụ nổ. Dùng âm hợp lệ của dự án. Đề xuất cue nước mở, tiếng ngân vòng vàng, hút khí khi co, khoảng hụt âm trước F585, transient ở F590 và bass nối F605, đuôi vang tan vào tro. Không tự lấy nhạc clip hay bịa asset ID.

## Tích hợp và kiểm chứng

Đọc AGENTS.md, Task.md, GDD và code hiện hành. Theo đúng quyền file. Vai 08 phụ trách src/client/Modules/SecretDuel.luau và điều phối HuntCutsceneController. Đọc cả Modules/VFX/SecretCinematic.luau, SecretAtlas, HuntStage và EggHatchCutscene trước khi quyết định tái dùng. Nếu cần thay đổi file của 06/11, gửi diff cụ thể cho đúng chủ. Không để cảnh cũ và mới chạy chồng. Dùng công cụ miễn phí, ưu tiên tài nguyên có quyền sử dụng. Kiểm tra caller, thời gian timeout, cleanup và mọi giả định 10 giây. Giữ Duel.play(context), điều kiện Secret hiện hành, không đổi RNG, thưởng, Mystery hay tốc độ nở trứng. Không nhân thời gian theo tốc độ săn lại.

Một playhead, các track camera, trăng, phản chiếu, trụ, vật thể, vòng, eclipse, impact, khói và âm thanh lấy mẫu cùng thời gian. Sự kiện một lần kích hoạt khi vượt mốc. Có cách tua tới frame bất kỳ trong QA mà không phải chờ lại 24 giây. Dùng seed cố định cho kiểm thử. Không tạo instance mỗi frame. Cleanup idempotent bằng Maid, kiểm tra token sau yield, xử lý Skip, chết, respawn và lỗi. Hoàn nguyên camera, FOV, ánh sáng, nhân vật, quái và UI. Mỗi kết quả chuyển tiếp đúng một lần.

Chạy StyLua, Selene, Rojo build có backup. Quay Studio Play cả cảnh. So sánh cặp ảnh mẫu và runtime tại F045, 135, 240, 345, 435, 525, 539, 570, 580, 585–590, 605, 630, 690, 735. Đặt cùng tỷ lệ và đo sai lệch tâm đĩa, đường kính, chân trời và tỷ lệ nhân vật. Mục tiêu sai lệch vị trí dưới 5% kích thước khung, impact lệch tối đa một frame 30 fps. Nếu khác, sửa và quay lại. Kiểm tra Skip lúc mở nước, nhật thực, impact và hồi cảnh, ReduceFlash, săn lại, PC và touch. Tôn trọng trần hạt toàn client 300 mobile, 1.000 PC. Báo riêng điều đã test, chưa test và rủi ro. Không tuyên bố giống mẫu nếu chưa có video so sánh. Không publish.
