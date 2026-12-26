# ANTI-1222-BIO (#73) — Handoff (Role 10: UI/UX)

## Thay đổi
- `src/client/Controllers/IndexUIController.luau`:
  - Thiết kế lại toàn bộ 10 thẻ biome cột trái (`Monster Index > World`): bổ sung bảng màu bầu trời/khí quyển (`BIOME_CARD_PALETTES`) + hàm `decorateBiomeBackdrop(...)` riêng cho từng biome (mặt trời/trăng/nhật thực, mây, cực quang, skyline cyber, hành tinh có vành đai, đốm sáng/bào tử, đường chân trời).
  - Nâng cấp 10 cảnh 3D thu nhỏ trong `createBiomeMiniIsland(...)` với địa hình phân tầng và landmark đặc trưng rõ silhouette kể cả khi thu nhỏ:
    1. **Starter Meadow**: đồi cỏ bậc thang, suối xanh + cầu gỗ, cây sồi tầng lá tròn, nhà mái đỏ, hoa dại.
    2. **Desert Canyon**: cồn cát vàng, cổng vòm đá đỏ, kim tự tháp vàng bậc thang, xương rồng saguaro hai nhánh.
    3. **Snow Peak**: đỉnh núi tuyết nhọn, hồ băng, cụm pha lê băng phát sáng, thông phủ tuyết.
    4. **Robot City**: sàn mạch neon cyan/tím, tháp thép cyber vòng neon, ăng-ten, lõi lò phản ứng hologram.
    5. **Alien Planet**: hồ plasma xanh bạc hà, cụm pha lê tím/hồng nghiêng, cầu năng lượng có vành đai.
    6. **Pearlwake Reef**: đầm nước ngọc, vỏ sò khổng lồ ôm ngọc trai phát sáng, san hô nhánh san hô/ngọc.
    7. **Emberbell Foundry**: nền đá bazan xẻ dòng dung nham, giàn thép treo đại hồng chung đồng viền vàng nóng chảy.
    8. **Mooncap Hollow**: gò rêu tím, nấm khổng lồ chấm phát sáng cùng cụm nấm bào tử xanh bạc hà.
    9. **Kitewind Heights**: cổng đền đỏ trên vách đá, diều thoi đỏ-vàng có đuôi ruy-băng bay cao, mây cuộn.
    10. **Eclipse Court**: bậc đền obsidian, cặp trụ đỉnh vàng, mặt trời nhật thực đen viền hào quang vàng 16 tia.
  - Tách 3 vùng không chồng lấn trên thẻ `128 × (h - 10)` (`ClipsDescendants = true`): dải tiêu đề tối (`HeaderBand`, `y = 0..32`, `MinTextSize = 4` để giữ đủ tên trên màn nhỏ), khung 3D giữa (`BiomeScene`, `y = 32..worldH-48`, `fit = 1.06`), và dải chân tối có vạch màu biome (`FooterBand`, `48 px`) giữ rõ bonus và tiến độ `(%)`.

## Kiểm tra tĩnh & Build
- `stylua --check src/client/Controllers/IndexUIController.luau`: **PASS**
- `selene src/client/Controllers/IndexUIController.luau`: **PASS** (0 errors, 0 warnings)
- `rojo build -o ANTI-1222-BIO-QA.rbxl`: **PASS**

## Kiểm thử Studio Play (Windows PC + tỷ lệ Mobile 800×360)
- **PASS 10/10 thẻ biome**: kiểm tra tự động `BiomeCards = 10`, `Overlaps = []` giữa `HeaderBand`, `BiomeScene`, `FooterBand`, `Reward` và `Completion`.
- **PASS hình ảnh trước/sau**:
  - Trước PC: [before_pc.jpg](before_pc.jpg) · Sau PC (Starter Meadow): [after_pc_meadow.jpg](after_pc_meadow.jpg)
  - Sau PC (Snow Peak): [after_pc_snow.jpg](after_pc_snow.jpg) · Sau PC (Eclipse Court): [after_pc_eclipse.jpg](after_pc_eclipse.jpg)
  - Trước Mobile (`Scale = 0.414`): [before_mobile.jpg](before_mobile.jpg) · Sau Mobile: [after_mobile.jpg](after_mobile.jpg) *(đã chỉnh thêm `MinTextSize = 4` sau ảnh kiểm tra đầu để tránh rút gọn tên biome dài trên mobile, PASS lint & rebuild)*.
- **Chưa chạy**: Kiểm thử trực tiếp trên máy mobile thật.

## Hoàn tác (Rollback)
- Khôi phục `BIOME_SKY_COLORS`, `createBiomeMiniIsland` và khối dựng thẻ `world` trong `src/client/Controllers/IndexUIController.luau` về bản trước `#73` rồi build lại Rojo.
