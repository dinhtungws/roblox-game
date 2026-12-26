# VIS38 · 06 VFX

MonsterSmokeAura.track(model) và untrack(model) dành cho MonsterAnimatorController khi hiện và thu hồi quái sân săn hoặc plot. Cần Body là BasePart. Đọc Rarity và SpeciesId, so thứ tự Rarities với Mythic, ưu tiên hai ID Blizzard. Mythic đỏ hồng, Secret tím đậm và vàng, Blizzard Oni lam và đỏ hồng, Aurora Oracle tím bạc hà. Không tạo đèn, không chạm Highlight hay Trail. Texture có sẵn từ Roblox smoke_main.dds và sparkles_main.dds. Không nhập asset ngoài.

Hai Attachment MonsterSmokeVent có Archivable tắt để tránh khói nhân đôi khi clone. Mỗi bên có MonsterSmoke và MonsterEmbers. Khoá khói theo Body khi di chuyển. Khi xuất hiện, tạm tắt và xóa hạt cũ của VortexAura, VoidMantle, ScarletMantle, phục hồi trạng thái khi untrack. Cập nhật mỗi 0,22 giây, dừng khi hết model. Quái bị HuntStage tạm cất ngoài workspace ngừng phát và tự trở lại khi tái hiện.

Ước tính riêng cho module, dùng ceil(Rate × Lifetime.Max) mỗi emitter. Touch tối đa 4 quái gần nhất dưới 60 studs × 2 × (5 + 2) = 56 hạt. Máy khác 10 quái dưới 150 studs × 2 × (9 + 4) = 260. Chưa đo tổng client và mobile thật.

Windows, StyLua và Selene PASS. QA cần so Legendary với Mythic, Secret và hai quái sự kiện, đổi khoảng cách, tạm cất rồi trả model, thu hồi từ pool 30 lần. Kỳ vọng không có khói mới trên Legendary, không trùng emitter, không tồn dư sau thu hồi. Chưa chạy Studio từ vai trò này. Hoàn tác cùng thay đổi của 05 và phục hồi khối BlizzardFrostAura cũ.
Ưu tiên các tâm Body trong khung nhìn trước quái ngoài khung, rồi theo khoảng cách với ưu đãi 10% cho slot đang hiện để hạn chế nhấp nháy ở ngưỡng.
