# VIS30 · Animation

Windows PC. MonsterMotion bổ sung step (radian, studs) và wing (radian). MonsterAnimatorController dùng chung 32 profile, đổi nhịp nghỉ, bước chéo MeshPart, chuyển tiếp khi nhảy và độ xoắn cánh. Giữ Motor6D, không thêm track, asset hay marker.

PASS StyLua 2.7.0 format/check và Selene 0.33.0, 0 lỗi, 0 cảnh báo. Kiểm tra tĩnh Wing_L/R được nhận theo tiền tố Wing, chiều cánh theo vị trí X. Touch giảm cập nhật chi ở khoảng cách trên 50 và 76 studs xuống tối đa 30 và 18 lần/giây, trừ hoảng loạn, va chạm, duel và chuyển cảnh. Thân và pha bước vẫn cập nhật liên tục.

QA cần theo dõi thỏ tiếp đất, bước chéo cáo và cánh rồng ở gần rồi lùi qua hai ngưỡng. Chưa đo FPS mobile, trượt chân qua 10 vòng hay kiểm xuyên cánh. Giới hạn tầm với của chân ngắn có thể gây trượt. Đối chiếu bằng VIS29QA.rbxl, khôi phục cùng lúc hai module từ bản nguồn VIS29 nếu cần.
