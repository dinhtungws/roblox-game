# VIS27 · Blade Hunt

[Ảnh Studio tại điểm xuất phát](VIS27.jpg) · Windows, client đơn, VIS27QA.rbxl. HUD ở hai cạnh vẫn dày, bảng hướng dẫn chiếm vùng trên giữa. Chưa có ảnh A/B cùng góc hoặc đo GPU.

## Từ video sang game

Đã lấy mẫu khung hình và đọc mô tả, chưa xem trọn từng giây. Không nhập asset bên ngoài.

- [Hạt](https://www.instagram.com/p/DgDn4DxJfgl/) và [ánh sáng cục bộ](https://www.instagram.com/p/DgXTcussHzi/) · SpawnHitSparks giữ LightEmission 1, sáng nhất gần 12%, cỡ 0,12 → 0,72 → 0 stud, đỉnh ở 16%. Không thêm đèn mỗi hạt. Giới hạn 18/32 mỗi đợt touch/PC chưa bảo đảm ngân sách toàn cảnh. Chỉ VoltageBolt và VoidTear có tia sét. Kiểm tra âm PlayBlade cùng nhịp SpawnWeaponImpact, chưa đo lệch.
- [Cửa hàng](https://www.instagram.com/p/DgnOO1bIm0Y/) và [thẻ động](https://www.instagram.com/p/Dgors24zKd4/) · kiếm nâng và xoay lần lượt trong 0,38 s, nút mua đứng yên. Không thêm giảm giá hay đồng hồ.
- [HUD](https://www.instagram.com/p/DhESBjJJhVs/) · so sánh hai màn hình cùng cảnh trứng. Cần thử ẩn cụm phụ trong tutorial ở 800×360, giữ Skip và chỉ dẫn Train. Chưa đổi HUD.
- [Ánh sáng](https://www.instagram.com/p/DhFqfDLIH0i/) · nắng ấm và bóng xanh, 15h36. Chờ WinterDaySky tối đa 3 s trước Blizzard, nếu thiếu giữ mặc định. BiomeLandmarks giảm tương phản giữa đường bay và phân lớp vách đá.
- [Thú](https://www.instagram.com/reel/DgtVuJUhpe4/) · bờm vàng nổi trên thân đỏ. Đề xuất xen kẽ độ dài tám khối bờm hiện có, chưa thay mesh. MonsterAnimatorController cho đầu dẫn thân khi ăn, ngẩng nhanh khi giật mình và chuyển nhịp đuôi khi chạy.

## Kiểm chứng

PASS StyLua và Selene 7 file trong Task.md, Rojo build, Play tại spawn, ClockTime 15,6 và Ambient 65/77/105. Gọi SpawnHitSparks 3 lần cách 0,55 s không ném lỗi. Console báo thiếu 911778514, 911864442 và sai loại 5941783247, chưa xác định nguồn. Chưa duyệt phát hành.

Thử tiếp tại quầy kiếm, mở đóng nhanh, quan sát 10 vòng chạy, so màu trước và sau Blizzard, thử Skip khi chém và nở, đo p95 mobile thật. Đối chiếu HuntDice.rbxl cũ. Hoàn tác bằng bản nguồn lưu trước VIS27 và build lại, không reset toàn repo vì nhiều file chưa được Git theo dõi.

Tra cứu Creator Hub về [hạt](https://create.roblox.com/docs/effects/particle-emitters), [ánh sáng](https://create.roblox.com/docs/environment/lighting), [tween UI](https://create.roblox.com/docs/ui/animation) và [hiệu năng](https://create.roblox.com/docs/performance-optimization/improve).
