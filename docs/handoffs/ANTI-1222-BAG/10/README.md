# ANTI-1222-BAG (#74) — Handoff (Role 10: UI/UX)

## Thay đổi
- `src/client/Controllers/BackpackController.luau`:
  - Hiển thị giá bán trên từng thẻ quái trong tab **Monsters** của Backpack (`SellBadge` / `SellPrice`), tính đúng công thức server `math.floor(monster.SellValue * cashMult + 0.5)` bằng `NumberFormat.Cash(...)` với nhãn `SELL $...` màu vàng (`GoldLight`) trong khung viền vàng tối (`GoldDark`) — tách biệt hoàn toàn với thu nhập `/s` màu xanh (`$.../s`).
  - Nới thẻ quái trong tab Monsters lên `98×109 px` (`ClipsDescendants = true`), tách 4 tầng rõ ràng: badge Mutation ở mép trên (`y = 3..18`, màu theo mutation / rainbow gradient), ViewportFrame 3D (`y = 3..63`), Tên loài (`y = 65..83`, `TextTruncate.AtEnd`, `UITextSizeConstraint`), và khung `SELL $...` (`y = 85..105`).
  - Cập nhật `State.DataChanged` dùng chữ ký tổng hợp (`#Monsters`, `mults.Cash`, `UID/SellValue/MutationId/SizeId`) để giá bán tự động cập nhật khi đổi hệ số `Cash` hoặc mutation.

## Kiểm tra tĩnh & Build
- `stylua --check src/client/Controllers/BackpackController.luau`: **PASS**
- `selene src/client/Controllers/BackpackController.luau`: **PASS** (0 errors, 0 warnings)
- `rojo build -o ANTI-1222-BAG-QA.rbxl`: **PASS** (giữ nguyên `HuntDice.rbxl` cũ để đối chiếu)

## Kiểm thử Studio Play (Windows PC + giả lập tỷ lệ Mobile 360×800)
- **PASS khớp giá bán thực tế**: Thẻ `qa_bag_2` (`Silver Treant Guardian`, `SellValue = 1850`, `CashMult = 2.4`) hiển thị `SELL $4.44K`. Gọi `MonsterPlotAction:InvokeServer("Sell", "qa_bag_2")` trả về `Ok = true, CashGained = 4440, Message = "Sold for $4.44K!"`.
- **PASS số lớn & mutation**: Kiểm tra đủ Normal + 7 mutation (`Silver`, `Gold`, `Frost`, `Blizzard`, `Luminous`, `Rainbow`, `Ruby`) và số lớn đến Quintillion (`SELL $600`, `SELL $4.44K`, `SELL $116K`, `SELL $2.22M`, `SELL $35.5M`, `SELL $876M`, `SELL $3T`, `SELL $2.37Qi`), không tràn khung.
- **PASS bố cục PC & Mobile nhỏ**:
  - PC (`1265×548`, `Scale = 1.047`): thẻ `103×114 px`, 0 chồng lấn (`Overlaps = []`).
  - Giả lập Mobile dọc (`360×800`, `Scale = 0.588`): panel `336×241 px`, thẻ `57.6×64.1 px` (≥ 44×44 px), 0 chồng lấn giữa mutation, tên loài dài (`The Eclipse Monarch`), giá bán và nút lọc/phân trang.
- **Chưa chạy**: Playtest trên thiết bị cảm ứng thật (mobile hardware).

## Bằng chứng hình ảnh
- PC: [pc_backpack_sellvalue.jpg](pc_backpack_sellvalue.jpg)
- Mobile (tỷ lệ 360×800): [mobile_backpack_sellvalue.jpg](mobile_backpack_sellvalue.jpg)

## Hoàn tác (Rollback)
- Khôi phục `src/client/Controllers/BackpackController.luau` về bản trước `#74` (bỏ `NumberFormat`, `sellPayout`, `dataSignature`, `SellBadge`, `MutationBadge` và khôi phục kích thước thẻ `78×105`), sau đó build lại Rojo.
