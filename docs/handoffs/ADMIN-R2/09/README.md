# ADMIN-R2 · 09

Main.server đăng ký AdminService. AdminUIController.client của 10 gọi ReplicatedStorage.AdminAction(action, userId, arg) trả chuỗi. Chỉ chủ đã xác minh 11305868152, mục tiêu cùng server, mỗi giây một lệnh. EconomyService.GrantPass dùng quyền nội bộ. HuntService ưu tiên Secret thế giới cùng biome rồi toàn bản đồ, thay thế cả Mystery và Blizzard khi bật. Secret hết khi mục tiêu rời server. Các quyền khác lưu theo hồ sơ.

DataService và LeaderboardService chuyển v1 sang v2. Khi v2 trống, chỉ đọc v1, giữ Gamepasses, ProcessedReceipts và Premium/PlusUsed cùng mùa. Mất tiến độ và vật phẩm tiêu hao kể cả đã mua. Không ghi v1. Khi được duyệt phát hành cần đóng server cũ để tránh hai phiên bản ghi riêng. Rollback bằng bản trước HuntDice.before-admin-r2.rbxl và nguồn trước thay đổi, đối soát giao dịch v2 trước khi chuyển về v1.

PASS Windows, StyLua, Selene 7 file, Rojo HuntDice.rbxl. Studio Edit với mock gọi handler bằng tài khoản thường, số âm, tràn giới hạn, gọi liên tiếp đều bị từ chối. Admin cộng Cash đúng một lần, mở biome, vũ khí, ô và premium. Secret chọn được khi biome thiếu loài, tắt được. Reset mock giữ pass, receipt và Premium cùng mùa, bỏ Premium khác mùa. Chưa thử DataStore thật, giao dịch thật, hai client, UI mobile hay playtest Hunt. QA cần kiểm tra lại khi vào lần hai không reset và lượt bị từ chối không tiêu SecretOnce. Chưa publish.
