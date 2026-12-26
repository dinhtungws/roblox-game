# A03 — Kiểm tra bản chuẩn

Từ thư mục gốc, dùng Python 3.10+ với thư viện chuẩn. Không cần cài package hoặc truy cập mạng.

```powershell
python -B tests/test_a03.py
```

Kỳ vọng 5 test OK, exit code 0. Để xem toàn bộ fixture JSON mà không ghi file, chạy

```powershell
python -B -c "import sys,json; sys.path.insert(0,'tests'); import test_a03 as t; print(json.dumps(dict(input=t.PROFILES,expected=t.EXPECTED,hunts=[t.hunt(n) for n in range(9)],receipt=t.RECEIPT,bonus=t.BONUS),indent=2))"
```

Script đọc mapping Rojo, so danh sách khởi động có thứ tự với BOOT và tìm module .luau tương ứng. Ngoài ra script kiểm tra hằng số mặc định, mặt và hệ số hợp lệ của dice, ID OfflineDouble và tính nhất quán của dữ liệu giả. Hai ca âm bỏ module cuối mỗi phía trong bộ nhớ và đưa cùng một lần cộng tiền vào danh sách hai lần. Bộ kiểm tra phải phát hiện cả hai, kể cả cộng nhầm người hoặc thiếu thưởng. Khi thay đổi danh sách khởi động hay cấu hình có chủ đích, review chênh lệch trước khi cập nhật fixture.

## Checklist Studio cho A05 và hồi quy B01–B08

Chỉ dùng kho kiểm thử tách biệt của A04. Lưu revision, log server và từng client, thiết bị, kết quả thực tế và thời điểm. Các ID âm là nhãn giả lập, ánh xạ sang đúng người thử. Không gửi receipt tới MarketplaceService hay mua thật. Fixture là phần dữ liệu cần đối chiếu, không phải bản lưu đầy đủ.

- [ ] Build checkout sạch theo default.project.json. Mở bản vừa build và chạy server với hai client. Kiểm tra Output có Booted 14 services và Booted 24 controllers trên từng client, không lỗi require, Init, Start hoặc chờ vô hạn. Xác minh log lưu thật, loại phiên fallback.
- [ ] Client A (-1) không có bản lưu. Client B (-2) có profile v1 theo PROFILES. Đối chiếu EXPECTED ngay sau tạo/migrate trước tick thưởng. B phải mất khóa EventCurrency, giữ 9 BlizzardGems sau lần nạp thứ hai. A vào tutorial, B bỏ qua.
- [ ] Dùng hunt(0) cho Lucky Hunt đã có một charge, không có viên, TotalLuck 0. Với hunt(1)..hunt(8) dùng hệ số ngoài bằng 1. Đây là mẫu payload trình diễn cố định, không ép RNG live. So mặt, hệ số, tổng và trạng thái Skip với từng payload. Khi chơi live, so UI với kết quả server thực tế. Chạy A săn và B đứng yên rồi đảo vai, chỉ chủ lượt nhận thưởng.
- [ ] Trong harness thử tách biệt, đặt OfflineBonusDue = 25 cho A, tắt nguồn thu khác. Gọi callback thử 10 lần với cùng RECEIPT kể cả sau đổi server. Ghi mỗi lần cộng tiền dưới dạng (PurchaseId, PlayerId, delta) để đối chiếu validate_grants. Chỉ A tăng 25 một lần, B không đổi. Kiểm tra khóa ProcessedReceipts sau khi nạp lại. Phân biệt callback xác nhận lại với lần thực sự cộng tiền.

Bộ offline không thực thi Luau, callback mua hàng hay DataStore. Checklist trên cần bằng chứng riêng.
