# MCP-PAIR
01 • Windows • Node 24.22.3 • stdio • không đổi game.
Chạy node docs/production/pair/test.cjs để thử bằng SQLite tạm. PASS với bản nguồn và bản cài, gồm khởi tạo, danh sách công cụ, gửi nhận qua nhiều tiến trình, chặn tự nhận, claim và done lặp, ack. Antigravity đã khởi động đúng đường dẫn, 5 công cụ bật. Chưa nhận PAIR_OK. Không áp dụng Rojo.
Bản chạy và pair.sqlite ở docs/production/pair (SQLite được Git bỏ qua). Cả hai cấu hình toàn cục chạy mã trong dự án, chỉ dùng bản mã đã kiểm tra. Hai ứng dụng dùng chung tài khoản Windows, không xác thực danh tính người gửi. Dữ liệu giữ đến khi xóa. Không tự đánh thức agent. Nếu đổi Node, cập nhật command cả hai bên.
Gỡ bằng codex mcp remove blade_pair và xóa riêng mục mcpServers.blade_pair trong ~/.gemini/config/mcp_config.json. Cấu hình gốc có hậu tố .before-blade-pair, không chia sẻ. Khởi động lại ứng dụng. Bỏ mục phối hợp trong AGENTS.md và dòng MCP-PAIR trong Task.md nếu ngừng dùng.

