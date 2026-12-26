# Blade Hunt — Thiết kế Alpha • A02

Mục tiêu của người chơi là tăng Range để tiếp cận thú mới, xây bộ sưu tập tạo thu nhập rồi dùng Cash cải thiện lần săn tiếp theo. Phạm vi đề xuất cho 01 duyệt theo [Plan](Plan.md). [Bản thiết kế cũ](docs/design/legacy-projectile.md) lưu Focus Aim, Charge, projectile, headshot, các bảng cũ và tài liệu mỹ thuật để tham khảo. Tách các cơ chế chiến đấu đó thành thử nghiệm sau phát hành. Không áp dụng công thức sát thương hay thưởng khoảng cách cũ cho Alpha.

## Vòng chơi và ngân sách

Hồ sơ mới có 25 Range, 100 Cash, vũ khí mặc định và 6 ô Plot. Đường cơ bản không yêu cầu Robux, mã quà hay sự kiện. Server xử lý mọi thay đổi. Các con số dưới đây lấy từ code, cần kiểm chứng khi chơi.

| Bước | Điều kiện và chi phí | Kết quả mong đợi |
|---|---|---|
| Training | Cầm vũ khí, đứng đúng bệ cạnh dummy, không tốn Cash | Mỗi hit hợp lệ cho Range theo cấp dummy (15 bậc từ Cardboard đến Celestial Sovereign) × hệ số tập, giữ phần lẻ. Cấp 1 và 2 lần lượt cho 6 và 14 Range cơ bản mỗi hit. Năm hit đầu không boost đưa Range từ 25 lên 55 |
| Hunt | Rời bệ, đến vạch cam, sở hữu vũ khí trang bị, chờ cooldown 2 giây và chọn thú còn hợp lệ trong vùng mở | Không tiêu Range hoặc Cash. Server kiểm tra phiên, giới hạn đường đi và mục tiêu. Nếu bị từ chối, không cấp thưởng. Năm hit là bước hướng dẫn |
| Luck | Săn thường dùng đội hình xúc xắc hiện có. Lucky Hunt cần charge và mục tiêu cho phép | Server tính mặt, hệ số, tổng Luck, khả năng nâng loài, kích thước và mutation. Khi UseLucky thực sự bật, trừ đúng một charge lúc duyệt thưởng. Hàng rỗng, tổng 0 và quality 1 là hợp lệ. Không tự tạo viên hay đợi animation đổ. Nếu thiếu charge, server có thể chuyển sang lượt thường |
| Kết quả | Mỗi kết quả hợp lệ hoàn tất một lần, kể cả Skip | Lượt thường nở trứng, nhận thú và Cash bằng max(25, làm tròn 35% giá bán × hệ số Cash). EventCoinsBonus chuyển sang Blizzard Gems bằng 10 + 5 × thứ tự rarity. Thú Blizzard đặc biệt vỡ thành Gems theo loài và size, không nở trứng, không cấp thú hoặc Cash |
| Index và Plot | Ghi nhận loài thực nhận. Không tính phí xem Index hoặc đặt vào ô trống | Thú mới lên Plot nếu còn chỗ, đầy thì vào Backpack. Thú trên Plot sinh Cash theo giây. Bán thú nhận giá bán × hệ số Cash làm tròn, mất thú đó. Hoàn thành bộ biome tự có bonus, nhận và trang bị trail riêng |
| Upgrade | Có đủ Cash và Range theo cấu hình. Ưu tiên dummy cấp 2 giá 300, sau đó Moonfang Dagger giá 500, yêu cầu 0 Range | Tăng tốc tập rồi chuyển DiceRank từ 1 lên 2 khi trang bị. Mở rộng Plot lần đầu tốn 1.500 Cash cho 6 → 8 ô, mỗi lần thêm 2 tới 18. Săn lại để kiểm chứng nâng cấp |

Giữ ít nhất một thú sinh tiền trong tuyến hướng dẫn. Không bán thú và không tính tiền thưởng ngoài vòng chơi, cần kiếm thêm 700 Cash để mua cả hai nâng cấp đầu. Khi thiếu tiền, tiếp tục săn và thu nhập Plot. Chưa ấn định thời gian chờ đạt đủ tiền trước mô phỏng C01.

## Mở vùng theo Range

[Balance](src/replicated/Config/Balance.luau) cấp ngưỡng thực thi qua GetBiomeUnlockRange và GetBiomeFullRange. [Biomes](src/replicated/Config/Biomes.luau) dùng các hàm này khi dựng từng vùng. Các literal cũ trong bảng tham số không quyết định ngưỡng. [Dummies](src/replicated/Config/Dummies.luau) cũng thay giá và RangePerHit bằng hàm Balance.

| Biome | Bắt đầu | Mở hết | Thưởng Index Trail |
|---|---:|---:|---|
| Starter Meadow | 0 | 1.200 | +2% Cash |
| Desert Canyon | 1.200 | 75.000 | +2% Train Range |
| Snow Peak | 75.000 | 900.000 | +4% Cash |
| Robot City | 900.000 | 7.500.000 | +4% Train Range |
| Alien Planet | 7.500.000 | 42.000.000 | +6% Cash |
| Pearlwake Reef | 42.000.000 | 165.000.000 | +6% Train Range |
| Emberbell Foundry | 165.000.000 | 500.000.000 | +8% Cash |
| Mooncap Hollow | 500.000.000 | 1.350.000.000 | +8% Train Range |
| Kitewind Heights | 1.350.000.000 | 3.600.000.000 | +10% Cash |
| Eclipse Court | 3.600.000.000 | 8.400.000.000 | +10% Train Range |

[Vị trí và phẩm 30 quái](docs/production/RANK-10.md) lấy từ Rarities.Progression. Tỷ lệ xuất hiện thường theo sáu ô ảnh ở vùng 6, 8 và 10 là 42 / 42 / 7,75 / 7,75 / 0,45 / 0,05%. Vùng 7 và 9 dùng 60 / 19,2 / 19,2 / 0,78 / 0,77 / 0,05%. Cả 10 trail Index đều cho thưởng xen kẽ Cash/Train Range (+30% mỗi chỉ số khi hoàn thành đủ bộ). Giá trị cơ bản tăng theo Balance.Biomes.BaseValues để giữ sàn thu nhập từng vùng cao hơn trần vùng trước ở cùng kích cỡ và biến thể.

### C01 · Mục tiêu 40 giờ F2P

[Bảng thu nhập và giá bán của 60 loài World](docs/design/world-prices.md). Giá bán bằng 60 giây thu nhập trước bonus. Aurora Oracle bản sưu tập vẫn lấy giá của celestial_kitsune. Mystery và phần thưởng Gems giữ công thức riêng.

Chạy `python docs/design/campaign40.py` từ gốc dự án với NumPy. Mô phỏng 5.000 lượt mới, lấy mẫu 50.000 lần mỗi DiceRank. Trung vị cấu hình cũ 63,03 giờ. Bảng dưới tính bằng giờ chơi online cộng dồn, theo giá mới.

| Mốc | p10 | p50 | p90 |
|---|---:|---:|---:|
| Desert Canyon | 0,041 | 0,043 | 0,046 |
| Snow Peak | 0,25 | 0,32 | 0,42 |
| Robot City | 0,85 | 1,06 | 1,32 |
| Alien Planet | 2,42 | 2,81 | 3,28 |
| Pearlwake Reef | 4,77 | 5,49 | 6,37 |
| Emberbell Foundry | 8,59 | 9,82 | 11,24 |
| Mooncap Hollow | 13,55 | 15,42 | 17,60 |
| Kitewind Heights | 19,83 | 22,50 | 25,67 |
| Eclipse Court | 26,68 | 30,27 | 34,56 |
| 8,4 tỷ Range, đủ 14 kiếm shop, Dummy 15 và 18 ô | 35,30 | 40,10 | 45,88 |

Mỗi vùng săn ngẫu nhiên theo SPAWN_BPS một lượt mỗi ô, thêm hai lượt khi mở hai ô, 14 giây/lượt. Giữ thú thu nhập cao nhất, tính thưởng Hunt, Plot và Index khi đủ sáu loài. Mua ngay khi đủ điều kiện, ưu tiên Dummy, ô rồi kiếm khi trùng thời điểm. Tập 60–85% thời gian ngoài săn, tận dụng 40–90% cơ hội x2. Giả định luôn có mục tiêu trong tầm và thu Plot đều. Không tính bán thú, offline, quest, code, Lucky Hunt, sự kiện hoặc trả phí. Săn chọn lọc, số lượt săn thêm và thời gian di chuyển thực tế có thể làm lệch kết quả.

Mở biome cho phép săn mọi loài của vùng trong phần bản đồ đã tiếp cận. Giới hạn vị trí tiếp tục dịch theo Range. QA thử ngay dưới và đúng từng ngưỡng, kể cả khi thú nằm ngoài phần đã mở.

## Tiêu chí đề xuất cho 10 phút đầu

Đo riêng PC và touch từ lúc hồ sơ mới điều khiển được nhân vật, không mua hàng trả phí. Ghi thời điểm, Cash, Range, số thú, ô Plot và nguyên nhân dừng. Đây là mục tiêu playtest, chưa có số liệu đo.

- [ ] Phút 0–2 hoàn thành 5 hit, thấy Range tăng và tự rời bệ.
- [ ] Đến phút 4 hoàn thành lượt thường đầu, biết tìm thú trong Index và thấy thu nhập Plot.
- [ ] Đến phút 7 mua dummy cấp 2, kiểm tra hit kế tiếp, không âm Cash.
- [ ] Đến phút 10 mua và trang bị Moonfang Dagger, hoàn thành lượt săn thứ hai hoặc hơn, biết mục tiêu 1.200 Range. Ghi riêng thời gian chờ tiền nếu lỡ mốc.

[Hướng dẫn hiện hành](src/client/Controllers/TutorialController.luau) có 4 bước tập, săn, nâng dummy, mua vũ khí. Quan sát Index, Plot và săn lại là tiêu chí QA bổ sung. B08 kiểm tra reconnect và tách hai hồ sơ. C01 mô phỏng ≥1.000 lượt mỗi tier, báo p10/p50/p90 thời gian mở vùng và điều chỉnh nếu đường miễn phí bị kẹt.
