# A04 · 09 → 12 và 01

**Chờ xác nhận trên DataStore thử.** Windows, Studio MCP trả danh sách trống. Không publish, không gọi Roblox DataStore thật trong lần thực hiện này.

## Changelog và rollback

- DataService chọn QA_A04_FrostbladeWilds_PlayerData_v1 khi IsStudio(), lưu StudioWriter ngoài PlayerData và log LOAD/SAVE/FALLBACK. Fallback chỉ tồn tại trong RAM. SavePurchase và saveProfile trả false cho profile này.
- LeaderboardService dùng QA_A04_ trước cả ba tên OrderedDataStore trong Studio. SavePlayerScores kiểm tra DataService:IsStudioFallback(profile) trước khi ghi.
- Production giữ tên kho, không ghi StudioWriter. Prefix thử chỉ áp dụng trong Studio. Không chạy thử bằng client public. Nếu hoàn tác, khôi phục đồng thời hai module từ bản trước A04, tắt quyền Studio API trước để tránh truy cập kho cũ. Không di chuyển dữ liệu QA vào production.

## Kết quả

- [x] PASS StyLua và Selene trên hai service và mock.luau, 0 lỗi/cảnh báo. Rojo build file tạm A04-4520.rbxl thành công.
- [x] PASS từ gốc repo chạy Lune với lệnh .mapcheck/lune/lune.exe run docs/handoffs/A04/09/mock.luau. Script trích logic load/save từ DataService, mô phỏng UpdateAsync bằng RAM, thay migration và checkpoint bằng stub. A lưu Range 42 và nhả khóa, F gặp 4 lỗi giả lập rồi fallback. Ghi 99 sau phục hồi bị chặn. B đọc 42 với writer=A rồi lưu lại. Chỉ kiểm tra tĩnh cho OrderedDataStore.
- [ ] Chưa chạy hai server Studio với kho thật. Không coi PASS mock là xác nhận persistence.

## Quy trình cho QA

1. Dùng experience QA tách production đã cho phép Studio API và tài khoản thử. Trong Studio chạy server A, xác nhận LOAD với store QA_A04_FrostbladeWilds_PlayerData_v1. Tập tăng Range rồi rời phiên bình thường. Lưu dòng SAVE có release=true và Range mới.
2. Mở phiên server B với cùng experience và key. Chụp LOAD trước khi tập. PASS khi job B khác A, writer bằng job A, new=false và Range trùng SAVE. Nếu thiếu SAVE hoặc có FALLBACK thì chưa đạt. Ẩn key khi chia sẻ log.
3. Thử thêm với Studio API tắt trên môi trường thử. Mong đợi FALLBACK writes=disabled, không có SAVE hoặc ghi điểm cho người này. Đối chiếu lại sau khi khởi động phiên mới có API. Đính bằng chứng vào báo cáo QA.
