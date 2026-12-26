# A03 · QA 12 → Producer 01

- [x] Thêm tests/test_a03.py và tests/README.md. Không đổi runtime, API hoặc asset. Hoàn tác bằng cách bỏ hai file mới và handoff này.
- [x] PASS ngoại tuyến trên Windows, Python 3.12.10 với `python -B tests/test_a03.py`. Kỳ vọng và ghi nhận 5/5 OK, gồm phát hiện module vắng và grant trùng. Đã rà dữ liệu mẫu với DataService, HuntService, Dice, Balance, RobuxShop và EconomyService.
- [x] Chỉ kiểm tra tĩnh 14 service và 23 controller. StyLua, Selene và Rojo không áp dụng vì không sửa Luau hoặc runtime.
- [ ] Chưa chạy Studio do MCP không có phiên. Chuyển checklist boot sang A05 và đối chiếu migration, hai client, receipt thực thi trong harness thử sang B01–B08. Các kiểm tra regex có thể cần cập nhật khi đổi cấu trúc nguồn.
