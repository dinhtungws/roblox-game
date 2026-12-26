# VIS38 · Khói và hạt sáng cho quái hiếm
Windows PC, Roblox Studio Play, VIS38QA.rbxl và HuntDice.rbxl cùng SHA-256. Build Rojo, StyLua --check, Selene đạt. Chưa publish.
![Từ trái qua phải là Aurora Oracle, Blizzard Oni, Glacier Wyrm và Bone-Dust Titan trong cảnh kiểm tra phía client.](Aura.jpg)
- PASS Studio Play dùng MonsterFactory và MonsterSmokeAura.track hai lần cho từng mẫu trong Monsters.ById. 9/32 loài đủ điều kiện có hai nguồn khói và hai nguồn hạt sáng mỗi model, 0 emitter cũ hoạt động đồng thời. 23 loài còn lại giữ hiệu ứng cũ. Ước tính 234 hạt ở 9 mẫu, chưa đo toàn client.
- PASS thử marker client trong ActiveMonsterSpawns và RegisterPlotAgent với chick, pharaoh_sphinx, crystal_wyrm, blizzard_yeti, aurora_stag. Kiểm lại 4 emitter mới ở mỗi quái hiếm, 0 ở chick, 0 vent sau thu hồi. Test marker ban đầu mất parent mẫu khi server xóa spawn, đã dùng bản sao marker và thư mục giữ riêng để chạy lại đủ 5 mẫu.
- PASS di chuyển Glacier Wyrm ra 300 studs, cất trong folder ngoài workspace rồi phục hồi và tái sử dụng 3 lần. Đủ 4 emitter trở lại, 0 khi ẩn hoặc ở xa. 30 lần gọi track/untrack liên tiếp mỗi loài đủ điều kiện không giữ vent.
- Không áp dụng cho ảnh xem trước Index, mẫu thay thế khi mất mục tiêu trong HuntStage. Chưa chạy Skip hoàn chỉnh, mobile thật, GPU hoặc nhiều client. Giới hạn riêng module 4 quái trong 60 studs nếu hỗ trợ touch, 10 trong 150 với PC, ưu tiên trong màn hình.
- Nguồn và hoàn tác theo docs/handoffs/VIS38/05 và 06. Bản trước build nằm tại HuntDice-before-VIS38.rbxl. Ảnh QA dùng model runtime hiện tại, căn cùng kích cỡ, camera thử riêng.
