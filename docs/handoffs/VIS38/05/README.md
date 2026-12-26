# VIS38 · 05 · Animation

MonsterAnimatorController gọi MonsterSmokeAura.track(model) sau khi tạo actor Hunt hoặc Plot. Plot gán SpeciesId, Rarity và IsBlizzardSpecial từ cấu hình hiện hành. Ngừng theo dõi khi model mất parent, trả pool hoặc hủy trực tiếp. Giữ CartoonOutline, bỏ nguồn khói và đèn Blizzard cũ. Không đổi tốc độ hay rig.

Windows · PASS StyLua, StyLua --check và Selene, 0 lỗi/cảnh báo. Kiểm tra tĩnh PlotUIController, HuntStage và các đường trả pool. Bản build và Play do 01 kiểm tra sau khi nhận module 06.

Kiểm lại Mythic, Secret, hai loài sự kiện và Legendary ở khu săn lẫn khu nuôi. Đợi 0,36 s để kết thúc pha phóng to từ 0,05, vào Hunt rồi Skip và đổi vùng. Kỳ vọng khói chỉ trên quái đủ điều kiện, không lưu emitter khi trả pool và không trùng khi tái sử dụng. HuntStage có thể tạm chuyển model ra khỏi workspace, cần 06 cho phép hiện lại. Mẫu thay thế do HuntStage tự tạo nằm ngoài actor. Hoàn tác bằng gỡ lời gọi và import VIS38, phục hồi khối Blizzard cũ trước khi bỏ module 06.
