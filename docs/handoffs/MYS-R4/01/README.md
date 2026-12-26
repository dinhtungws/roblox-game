# Mystery 01–06 và hào quang #84

Nguồn ảnh nội bộ Anti tại [refs](../../ANTI-MYS-R2/04/refs/README.md). Đã dùng 6 sheet loài và 3 sheet VFX. 24 sheet còn lại chưa có. [Bảng model](../04/README.md) ghi số tam giác, nguồn Blender và cách dựng lại.

Windows PC, thử trong Studio Play bằng MonsterFactory.Create tại sân khấu QA cục bộ. Bản MYS-R4-QA đầu chỉ 1/6 mesh do tải trước toàn World. Sau khi giới hạn tải trước ở starter_meadow và sáu Mystery, Mystery84 tải đúng 6/6 MeshPart cùng tag hào quang và 8/8 mẫu World gồm các vị trí 1, 6, 7, 14, 25, 39, 52, 60 trong Monsters.List. So sánh hash mesh 07–30 không đổi. Lần đầu vào biome khác có thể chờ dựng mesh. Chưa đo bộ nhớ khi chơi dài.

06 dùng MysteryAura và MysteryAuraArt trong src/client/Modules/VFX. Chu kỳ 3 giây, mặt đồng hồ dưới chân, dải sáng, sao, tia tím. Không thêm ParticleEmitter. Mô phỏng sáu model trong Workspace có 8 điểm sáng mỗi con, HeldMonsterModel kèm HeldSculpt còn một nhóm 4 điểm, MysteryReveal bị ẩn khi còn MysterySilhouetteHL và có 12 điểm khi hiện. Dọn hết khi xóa model. Gallery84.jpg là ảnh trước khi sửa lỗi ký tự sao. Đã thay ký tự bằng hình học UI. StyLua, Selene và Rojo đạt. Không đổi cổng #92 hay phẩm.

Chưa thử thiết bị mobile thật, vòng chơi dài, đo FPS hay tương tác với inventory thật. Chưa publish. Hoàn tác bằng bản Portal92 cũ hoặc khôi phục nguồn 04 cùng hai module 06 về MYS-R3 và build lại.

PASS Studio Play Mystery84-Final.rbxl. [Ảnh cuối](MysteryFinal.jpg) đã kiểm lại 6/6 mesh, sao bốn cánh, 6 hiệu ứng, cầm, reveal, ẩn và cleanup như trên.
