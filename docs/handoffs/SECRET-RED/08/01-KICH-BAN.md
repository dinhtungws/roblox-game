# SECRET • LÔI ẤN
## Kịch bản và yêu cầu triển khai cho Claude

Đây là yêu cầu mới nhất, thay thế ý tưởng triệu hồi nhật thực 24,8 giây. Hãy viết lại cutscene Secret của Blade Hunt dựa trên mã trong gói. Trả về code dùng được trong dự án. Người chơi muốn **nhìn rõ chính avatar của mình đấu với một con quái, sét đỏ tóe ra sau từng nhát kiếm, chém xuyên thân quái và kết liễu bằng vụ nổ có impact frame**. Video mẫu chỉ gợi ý nhịp nén rồi bung, ánh phản chiếu và tương phản. Kịch bản dưới đây là nguyên bản. Không dựng lại video hay đưa trăng khổng lồ, nhật thực, vòng thiên văn, đám đông quái và màn triệu hồi đứng yên trở lại.

**Ý tưởng xuyên suốt** — Năm vết chém giữ điện trong cơ thể quái. Nó vẫn đủ sức đẩy lùi người chơi. Nhát xuyên cuối nối cả năm vết thành một đường dẫn. Người chơi đã ở phía bên kia khi quái nhận ra chuyện gì vừa xảy ra. Một bước chân chạm nước, năm vết rạn sáng cùng lúc, rồi nổ.

Bản nháp đạo diễn dài 18 giây, 540 khung tham chiếu ở 30 fps. Không có giới hạn 10 giây. Có thể co giãn khoảng di chuyển theo kích thước quái, giữ các khoảng tiếp xúc, phản ứng và nhịp kết liễu. F000 là khung đầu, F540 là điểm bàn giao. Mọi khoảng bên dưới tính cả hai đầu. Mốc trong video mẫu không phải mốc của cảnh mới.

## Sân khấu và bố cục

Sân Hunt chuyển thành một bãi đá đen ướt có nước nông và vài trụ đá vỡ ở xa. Vẫn nhận ra biome qua đường chân trời và một màu nền lạnh. Chỉ có người chơi cùng quái đã được chọn. Dùng avatar, phụ kiện, kiếm đang trang bị và đúng quái, kích cỡ, mutation của kết quả. Không đổi nhân vật thành ninja mặc định. Bề mặt ướt chỉ phản chiếu những mảng sáng cần thiết. Từng vòng nước nhỏ bám đúng chân trụ khi dậm, trượt hoặc hạ đất.

Mở cảnh người bên trái, quái bên phải. Giữ hướng này qua các cú máy, trừ khi thấy nhân vật chạy ngang qua đối phương trong cùng khuôn hình. Sau cú xuyên, người ở tiền cảnh phải, quái phía sau bên trái. Dùng đường chéo này để khán giả thấy cả người sống sót và tâm vụ nổ. Ánh lạnh trên vai và lưng quái, màu da và thân kiếm còn đọc được. Màu đỏ chỉ xuất hiện khi có điện. Dành trắng nóng cho tiếp xúc và cú nổ. Tránh sương phủ toàn màn, nền đen nuốt chân, bảng tên, vệt aura hay đèn neon che người.

## Phân cảnh

### 01 • Quái ra tay trước | F000–044 | 0–1,50 s
Nối từ cú đáp của Hunt. Máy thấp qua vai kiếm, nhìn thấy chân trước của quái cào đất và vai nó hạ xuống. Nhân vật vừa đứng vững thì quái lao vào. Máy lùi chéo để lộ khoảng cách khép lại. F034 quái quét ngang, nhân vật hạ vai né sát, mũi kiếm chạm nước xé ra một đường mảnh. Tiếng chân nặng đến trước tiếng gió. Chưa có điện đỏ. Người xem phải hiểu tại sao nhân vật cần rút kiếm.

### 02 • Hai vết đầu | F045–104 | 1,50–3,50 s
Máy ngang hông, hai thân hình cùng hiện. F045–053 chân trái đạp đất, hông xoay trước vai. **F054 / 1,800 s — chém 1** từ thấp bên trái lên vai gần của quái. F055 điện đỏ bật theo hướng đi lên, rẽ thành hai ngọn ở điểm thoát lưỡi. Đầu quái giật lệch, chân trước nhấc rồi đáp. Nhân vật không về idle mà để kiếm vòng qua vai.
**F084 / 2,800 s — chém 2** đảo cổ tay chém ngang sườn. F085 tia chạy ngang trên đường cắt, một nhánh đánh xuống nước, ánh phản chiếu đỏ vỡ ra rồi tắt. Quái nén thân chịu lực, ghì chân và xoay đầu khóa lại người chơi. Giữ hai vết đỏ nhỏ ngay trên thân, tuyệt đối không đặt decal lơ lửng trước mặt máy.

### 03 • Mất thế | F105–167 | 3,50–5,60 s
Quái thu đầu rồi húc ngược. F124 va vào sống kiếm đang đỡ, hai tay người chơi bị ép sát ngực. Gối khuỵu, gót cày hai vệt nước. Đây là đòn đỡ, chỉ có tia lửa ngắn và tiếng kim loại trầm, không cộng vết sét. Máy bám lùi bằng tốc độ trượt rồi dừng khi gót ghì xuống. F148 quái vồ lần nữa. Người lách vào khoảng trống dưới đòn, quái vồ hụt, đá vụn bắn sau lưng. Dùng đầu, hàm, thân, cánh hoặc vai phù hợp rig. Không ép quái không tay diễn đòn đấm.

### 04 • Cướp lại nhịp | F168–239 | 5,60–8,00 s
Máy ba phần tư từ phía trước lệch trục, thấy rõ điểm lưỡi kiếm chạm quái. **F180 / 6,000 s — chém 3** chém xiên xuống cạnh chân trụ. F181 điện bật xuống đất theo hình rễ cây. Quái sụp một bên, vai sát nước. Người bước qua phía ngoài chân đó và lấy đà xoay.
**F213 / 7,100 s — chém 4** chém hất từ dưới ngực lên, vai và đầu quái bật ngược, chân sau vẫn chịu tải. F214 tia phân nhánh dựng đứng, làm nổi đường viền đầu trong vài khung. Máy ngửa theo kiếm rồi dừng, tránh xoay 360°. Âm lưỡi kiếm thứ tư cao và ngắn hơn nhát ba.

### 05 • Đập xuống | F240–305 | 8,00–10,20 s
Nhân vật bật từ chân đang trụ, gối thu, thân trên trễ theo quán tính. Máy cao chéo chỉ trong nhịp này để thấy quỹ đạo nhảy và vùng quái chuẩn bị ngoạm. F258 quái ngoạm hụt dưới chân. Trước tiếp xúc giảm tốc cục bộ trong vài khung, không đóng băng toàn cảnh.
**F270 / 9,000 s — chém 5** bổ kiếm vào phần lưng gần vai. F271 sét đỏ tỏa hình quạt **sau** lưng quái, ba đầu nhánh chạm nước ở các khoảng cách khác nhau. Quái quỵ xuống, nước bật lên sau nó. Người tiếp đất trên nửa sân xuất phát, tay kiếm hạ thấp. Năm vết đỏ lóe theo thứ tự rồi nguội. Quái chưa bị hạ.

### 06 • Khoảng im trước đòn cuối | F306–386 | 10,20–12,90 s
F306–335 cận tay ghì chuôi, hơi thở và giọt nước từ mũi kiếm. Đừng giả động tác tra vỏ nếu vũ khí không có vỏ. F336–365 trở lại góc rộng ngang mặt nước. Quái gượng dậy và bắt đầu cú lao cuối. Máy ngang sườn cho thấy rõ hai đối thủ và khoảng trống phía sau quái. Năm vết trên thân co sáng như than hồng. F366–386 dìm âm nền, giữ lại tiếng điện nhỏ và chân đạp. Điện hút sát lưỡi, chưa phóng ra. Không che mất thời điểm xuất phát bằng flash.

### 07 • Xuyên | F387–437 | 12,90–14,60 s
Giữ cùng một cú máy ngang từ trước khi lao tới sau khi thoát. F387 người hạ trọng tâm, F391 chân sau đạp, F394 mũi kiếm vào biên gần. **F396 / 13,200 s — chém 6** lưỡi cắt xuyên trục thân. F397 tia đỏ nối năm vết dọc đường cắt. F399–401 thân người thoát hoàn toàn qua biên xa. F402–411 hạ đất, trượt ngắn, giữ dáng thấp và kiếm vươn ra xa. Không teleport giữa hai pose. Chỉ hai dư ảnh mảnh trễ sau người, tan trước F412. Quái vẫn đứng theo quán tính, chưa nổ. Máy bám sang bên phải đủ để người ở tiền cảnh và quái còn nguyên trong hình phía sau.
F412–429 người đứng yên, vài giọt nước rơi, một đường chỉ đỏ chạy qua thân quái. F430–437 người khép tay kiếm, gót chân đặt xuống. Điện từ năm điểm chạy ngược về đúng vết cắt. Hút gần hết âm trong hai khung cuối. Không phun máu, không chia model thành mảnh cơ thể.

### 08 • Năm vết, một vụ nổ | F438–497 | 14,60–16,60 s
F438–442 là năm khung đồ họa duy nhất trong toàn cảnh. **Tâm nằm trên vết cắt của quái**, không mặc định giữa màn. Giữ bóng người lệch phải, kéo đường chém xuyên qua tâm. Chi tiết xem bảng bên dưới.
F443 / 14,767 s trở lại 3D ở cùng góc, vụ nổ xé từ bên trong quái dọc đường kiếm. Lõi trắng ngà rất nhỏ vỡ thành năm nhánh sét đỏ lớn. F446–455 vòng áp suất ép nước lan rộng theo phối cảnh, đá bắn chéo và bóng đổ chạy qua vai người. F456–475 mây đỏ rượu pha than cuộn lên, có khoảng hở nhìn xuyên và các khe sáng bên trong. Đá đi theo cung rơi, hạt nóng trôi chậm hơn. Model quái chỉ tan sau khi lõi đã che nó. F476–497 để khói lắng, vụn sáng phản chiếu trên nước, người vẫn không ngoái lại. Chỉ một tiếng nổ lớn có đuôi trầm. Không bắn thêm cột laser hay ba quả cầu nổ.

### 09 • Tro thành trứng | F498–539 | 16,60–18,00 s
Tàn sét đỏ cuối rời kiếm và tắt trên mặt nước. Người thở ra, hạ kiếm. Một điểm sáng ấm còn lại tại chỗ quái vừa biến mất. Máy trượt nhẹ để đưa điểm sáng vào tâm bố cục nở trứng. Bàn giao sang luồng EggHatchCutscene hiện có. Không sinh thêm trứng, không hiện lại quái trong khung chuyển, không chớp về lobby, không tự phát thưởng.

## Năm khung kết liễu

| Khung | Hình ảnh |
|---|---|
| F438 | Nền trắng xương, hai bóng đen đúng pose 3D. Một nét đen chéo dày đổi độ rộng xuyên qua thân quái. |
| F439 | Đảo về nền mực gần đen. Đường cắt trắng mảnh và năm vết đỏ nhìn rõ, chưa có tia lớn. |
| F440 | Năm vết gãy nhọn mở thành chùm phân nhánh lệch nhau. Lõi trắng, rìa đỏ. Giữ âm bản silhouette người. |
| F441 | Nền đỏ son, quái thành bóng đen vỡ ở trục cắt, vài vệt mực bắn ra khỏi tâm. Chừa khoảng thở quanh đầu người. |
| F442 | Gần đen, chỉ còn một đường trắng nóng và viền vai người. F443 nổ thật tại đúng tọa độ đó. |

Đây là năm hình khác nhau, không dùng ba hình lặp 1/2/2 của bản trước. Tại 60 Hz mỗi khung tham chiếu tồn tại xấp xỉ hai lần hiển thị. Giữ từng pha khi máy chậm và bù thời gian ở đuôi khói. ReduceFlash bỏ đảo sáng, giữ vệt cắt, giảm đỉnh sáng và tắt rung, không đổi mốc bàn giao.