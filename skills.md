# Dựng quái, vũ khí và trận Secret

## Từ mẫu đến asset

- Lưu nguồn mẫu và quyền sử dụng. Nếu có mẫu Tripo, lưu bản gốc riêng, kiểm tra trục, tỷ lệ và tách khớp trong Blender trước khi tạo biến thể. Bộ Eclipse dùng script Blender và thiết kế sẵn có trong dự án.
- Giữ ID trong VoxelMonsterBlueprints và Weapons để bảo toàn dữ liệu người chơi. Kiểm tra từng loài qua hình dáng, tỷ lệ đầu, chi, cánh, khoảng trống và tư thế. Đổi màu không đủ để tạo loài mới.
- Giữ Body, Head, các khớp chuyển động và phần phát sáng Light_ tương ứng. FBX giữ chi tiết cao. MonsterGeometry chứa bản giảm tam giác theo từng khớp. Đối chiếu bản trong Studio với ảnh Blender vì hai mức chi tiết khác nhau.
- Vũ khí đặt gốc ở tay cầm. Kiểm tra GripAttachment, HiltAttachment, TipAttachment, đường aura và cả hai tay với vũ khí đôi. UseLegacyWeaponPilot trên ReplicatedStorage chỉ dùng để đối chiếu bộ cũ.

## Tạo lại từ thư mục dự án

```powershell
blender -b --python-exit-code 1 -P tools/blender_scripts/gen_monster_collection.py
blender -b assets/models/eclipse/monsters/SlashForMonster.blend -P tools/blender_scripts/render_monsters.py -- sheet
blender -b --python-exit-code 1 -P tools/blender_scripts/gen_weapon_collection.py -- --no-icons
selene src
stylua --check src
rojo build -o HuntDice.rbxl
```

## Kiểm tra trong Play

1. Dùng MonsterFactory.Create cho đủ 32 ID. Đếm Body là MeshPart, kiểm tra chân chạm đất, biến thể kích thước, mutation và bộ nhớ. Nếu thấy cảnh báo hết bộ nhớ, ghi số mẫu dùng voxel dự phòng.
2. Kiểm tra VoidMantle đen trên Secret và ScarletMantle đỏ trên Mythic tại robot_city và alien_planet. Thử 15 vũ khí trên dummy và quái, kiểm tra tia va chạm, vệt chém, aura khi đứng yên và khi vung.
3. HuntStage dùng WeaponId trong kết quả săn để giữ đúng vũ khí, kể cả song kiếm. Nếu tay trống, dùng WeaponGrip và dọn bản tạm bằng Maid. Chỉ ẩn model trong ActiveMonsters trên máy người săn. Thử thêm quái mới giữa trận, kiểm tra khi Skip và khi hồi sinh, tránh đưa quái đã trả về pool ra lại.
4. Kiểm tra điều kiện theo kết quả server. Secret, hai mutation có IncomeMult cao nhất (Ruby và Rainbow) hoặc hai size Order cao nhất (Titanic và Colossal) đều kích hoạt một trận duy nhất. Massive và Luminous không tự kích hoạt. HuntService quyết định kết quả. SecretDuel chạy 10 giây sau tiếp đất, độc lập với DiceRush và thay thế toàn bộ nhánh chém thường. Đòn đâm, quét, hất, xoay, bổ và chém xuyên dùng chung đồng hồ với camera và DuelFrame. Kiểm tra vị trí người chơi đổi phía tại 8,65 giây và hai vòng xung kích từ 9,08 giây. Sau đó chuyển thẳng sang EggHatchCutscene. Các đòn chỉ tạo phản ứng hình ảnh và âm thanh. Kiểm tra token sau khi nhường luồng, dọn bằng Maid và chỉ gửi CompleteHunt một lần.
5. Đo chuyển động hai vai, khuỷu, hông, gối và cổ chân trên R15. Kiểm tra bước trụ, co chân trên không, hạ trọng tâm lúc tiếp đất và tay giữ thăng bằng. Đo Arm_L/R và Leg_L/R của Scrap Juggernaut và Abyssal Lord, Wing_L/R và Tail1 của Glacier Wyrm. Kiểm tra Transform trở lại giá trị ban đầu khi Skip.
6. Thử Skip ở đầu, giữa và cuối trận, Auto skip, hồi sinh, săn lại, 1–8 xúc xắc và Lucky Hunt hàng trống. Kiểm tra camera và nút Skip trên khung ngang và dọc. Ghi riêng kiểm tra tĩnh, kiểm tra Play và ảnh Blender.
