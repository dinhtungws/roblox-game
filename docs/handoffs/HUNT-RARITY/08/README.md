# HUNT-RARITY · 08
HuntCutsceneController.luau gắn HuntRarity vào quái ActiveMonsters theo Rarities.DisplayName và PrimaryColor. Không đổi API hoặc luật săn. Dùng vòng đồng bộ 4 Hz, giới hạn 360 studs.
Windows · StyLua check, Selene và Rojo build HuntDice-RarityQA.rbxl PASS. Studio chưa kết nối, chưa thử PC/touch.
Mở khu săn, để con trỏ ngoài quái. Kiểm tra phẩm trên đầu, tên phía trên khi hover, khu khóa và cảnh chém không hiện phẩm. Thử săn lại và kiểm tra nhãn không trùng. Rủi ro chồng chữ khi quái đứng sát nhau.
Hoàn tác bằng cách bỏ syncRarityTag và lời gọi, khôi phục vị trí hover và điều kiện ChildAdded cũ.
