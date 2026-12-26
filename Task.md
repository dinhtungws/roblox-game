# Blade Hunt — Bảng phân công hoàn thiện bản đầu

## ANTI-1222 · Antigravity · Đã gửi qua Blade Pair

Claim từng task trước khi làm. Đối chiếu GDD và schema hiện tại, báo 01 phân chủ đường dẫn mới trước khi sửa. Theo ngân sách AGENTS.md (8.000 tris/thú, 300 hạt mobile, 1.000 PC toàn client). Bàn giao kiểm tra tĩnh, build, playtest và rollback riêng từng task.

- #71 ANTI-1222-MYS · Ưu tiên cao nhất. Tạo 30 loài quái nguyên bản có model riêng, khác hình dáng, chỉ thuộc Mystery. Mỗi lượt săn quái bất kỳ có xác suất tổng 0,2% (1/500) ra Mystery, server quyết định. Khi bắt được, phát cutscene riêng dài 10 giây ở tốc độ thường. Anti toàn quyền viết kịch bản, tự làm animation và VFX. 04 assets/models/, 09 S/HuntService, 08 C/HuntCutsceneController, 05 assets/animations/, 06 M/VFX/, 10 C/IndexUIController. Kiểm tra đủ 30 ID, lưu và mở Index, test ép trúng/trượt, Skip và săn lại không nhân thưởng, trả camera. Gửi video đủ 10 giây.
- #72 ANTI-1222-MUT · Thiết kế màu và VFX đặc trưng cho từng mutation trên mọi loài, đồng nhất khi cầm và trong chuồng. Silver Leaf Wyrm hiện vẫn xanh dù có nhãn Silver, cần thấy thân bạc ngay. 04 R/Shared/Voxels/, 06 M/VFX/, 09 S/PlotService. Kiểm tra đổi thú, đặt/nhấc và vào lại, bản thường giữ nguyên, không sót hiệu ứng. Gửi ảnh so sánh.
- #73 ANTI-1222-BIO · 10 C/IndexUIController và assets/ui/. Làm lại hình đại diện từng biome ở cột trái Monster Index > World (Starter Meadow, Desert Canyon…). Cảnh thu nhỏ có điểm nhấn, màu và địa hình riêng, rõ khi thu nhỏ, không che tên, bonus hoặc tiến độ. Gửi ảnh trước/sau PC và mobile.
- #74 ANTI-1222-BAG · 10 C/BackpackController. Hiện giá bán trên từng thẻ quái trong Backpack theo SellValue từng cá thể, phân biệt với thu nhập /s. Kiểm tra giá khớp khi bán, số lớn, mutation và màn hình nhỏ không đè tên hay nút. Gửi ảnh PC/mobile.

## EXP-10 · Săn xuyên 10 biome

04 giữ tools/blender_scripts/monster_expansion_paint.py cho bước bake màu mặt và giáp. 07 phụ trách C/LightingController. Xem [hồ sơ tích hợp](docs/production/EXP10/README.md).

04 sở hữu tools/blender_scripts/expansion_monsters.py và gen_monster_collection.py. 05 giữ riêng R/Shared/Voxels/MonsterMotion và C/MonsterAnimatorController. Khớp Body, Head, Leg_L/R, Arm_L/R và Wing_L/R.

01 điều phối và kiểm tra gói tích hợp trong docs/production. 02 phụ trách Biomes, Monsters, Balance và GDD. 03 phụ trách WorldBuilderService, BiomeLandmarks và assets/world. 04 phụ trách mesh, blueprint, MonsterFactory và module xây hình trong R/Shared/Voxels, tools/blender_scripts/gen_monster_expansion.py. 10 phụ trách IndexUIController, HUDController và các UI đã giao. 08 phụ trách BiomeMonsterService và HuntStage. 09 phụ trách HuntService. 12 phụ trách tests và tools/qa.

Giữ ID cũ, dùng ID snake_case theo tên mới. Mỗi vùng 160 × 240 studs, 3 cặp cửa, 6 quái theo RANK-10. Giữ lối xuyên vùng, camera, Index, trứng, Luck và quyền quyết định kết quả trên server. Ngân sách 8.000 tris mỗi quái, 1.500 mỗi prop, mục tiêu mobile 60 FPS. Nghiệm thu bằng bảng spawn 10.000 điểm/vùng, 60 loài thường và 2 loài sự kiện, so hình với ảnh, kiểm tra Rojo và Studio. Không publish.

## RANK-10 · Phẩm quái sau Alien Planet

02 sở hữu src/replicated/Config/Rarities.luau, 09 sở hữu src/replicated/Shared/Types.luau. 01 kiểm tra tích hợp. Mỗi vùng 06–10 có 6 quái theo thứ tự ảnh từ trái sang phải, hàng trên trước. Giữ biome 6. Từ đó mỗi cặp vùng dùng chung sàn và trần, lần lượt chia 2–2–1–1 và 1–2–2–1. Cặp kế tiếp tăng một bậc. Không đổi RNG, dữ liệu cũ hoặc thêm chi phí mỗi khung hình. Phụ thuộc cấu hình vùng và loài khi mở map. Nghiệm thu bằng kiểm tra 30 tên, thứ tự phẩm, build và kiểm thử Studio khi có map.

Theo [Plan.md](Plan.md) và [AGENTS.md](AGENTS.md). Mỗi ID có một chủ thực hiện. Số sau mũi tên là bên nhận kiểm tra. Ô trống là chưa nghiệm thu. Producer cập nhật ô sau khi nhận bằng chứng. P0/P1 trên việc kiểm chứng biểu thị mức rủi ro cần loại trừ, chưa khẳng định đã xảy ra lỗi.

## Tiến độ Producer duyệt ngày 21/12/2026

**M0 đạt 3/5 nhiệm vụ.** A04 chờ kiểm tra trực tiếp, A05 chưa mở. Chưa chuyển sang M1.

| ID | Kết quả và bằng chứng |
|---|---|
| [A01](docs/handoffs/A01/01/README.md) | Duyệt kiểm kê. [Manifest](docs/production/A01.csv) có 191 file build và 34 công cụ. Gói nguồn cục bộ build đạt. Git HEAD thiếu Remotes |
| [A02](docs/handoffs/A02/02/README.md) | Duyệt [GDD](GAME_DESIGN.md) cho vòng săn hiện hành. Projectile lưu riêng. KPI 10 phút chờ playtest |
| [A03](tests/README.md) | Producer chạy lại 5/5 test Python đạt, gồm hai ca âm. Đây là kiểm tra hợp đồng ngoại tuyến |
| [A04](docs/handoffs/A04/09/README.md) | 09 đã tách profile và bảng xếp hạng Studio. Mock A lưu 42, fallback không ghi được, B đọc 42. 12 cần log SAVE và LOAD của hai job Studio khác nhau trên kho QA thật |
| A05 | 01 điều phối chủ file đưa nguồn trong manifest vào revision kiểm thử. 12 chỉ nghiệm thu sau A04 và checkout sạch build được |

## Quyền sửa và bàn giao

Giữ S, C, M, R và quyền sở hữu như AGENTS.md. Phân bổ bổ sung cho các đường dẫn chưa có chủ dưới đây. Tên module lược đuôi .luau. Phần chưa ghi tên phải được 01 phân công trước khi sửa.

| Agent | Phạm vi bổ sung cho đợt này |
|---|---|
| 01 Producer/Orchestrator | Sổ build và danh sách nguồn trong docs/production/, .gitignore |
| 02 Game Designer | R/Config/Balance.luau, Biomes, Dice, Dummies, Monsters, Quests, Rarities, Rewards, Sizes, Weapons trong R/Config |
| 03 Level/World Builder | Dùng S/WorldBuilderService và S/BiomeLandmarks theo quyền gốc |
| 04 3D Modeler | M/Festive1–8, M/Moon1–6, M/OniData, M/StarwingData, ASSETS.md |
| 05 Rigger & Animator | R/Config/CharacterAnimConfig và WeaponMotion |
| 06 VFX Artist | R/Config/WeaponAuras, C/BlizzardController |
| 07 Technical Artist/Lighting | Dùng M/Lighting và C/LightingController theo quyền gốc |
| 08 Gameplay Programmer | M/BlizzardShatterCutscene, M/SecretDuel, R/Config/CutsceneTimings, C/StateController |
| 09 Systems/Backend Programmer | R/Shared/Types, R/Config/RobuxShop, Blizzard và Events, S/AnalyticsService |
| 10 UI/UX Designer | C/TutorialController, C/LoadingController, C/HeldMonsterCardController, M/DiceArt, M/CatchBanner |
| 11 Audio Designer | R/Config/WeaponAudio |
| 12 QA & Performance Engineer | Báo cáo và công cụ kiểm tra trong docs/qa/, tools/qa/, tests/ |
| 13 Release/Monetization Manager | Dùng marketing/ và docs/release/ theo quyền gốc |

01 điều phối thay đổi nhiều chủ bằng phiếu riêng cho từng file. Ví dụ 07 gửi preset cho 03 tích hợp phần map, 08 nối controller client và 09 nối service server. 13 chỉ bàn giao thông số SKU cho 09. Không tự sửa chéo.

## M0 — Bản chuẩn

- [x] **A01 · P0 · 01 → 12** Đối chiếu git ls-files, git status và mapping Rojo. Ghi manifest gồm hai Main, toàn bộ src, WeaponPilot.rbxmx, cấu hình tool và nguồn sinh. Phân biệt file chưa track, bị ignore và sinh lại được. Chủ file đưa nguồn cần thiết vào bản bàn giao. Không gom place, khóa hay dữ liệu riêng tư vào Git.
- [x] **A02 · P1 · 02 → 01, 08, 09** Cập nhật GAME_DESIGN.md theo Training → Hunt → Index/Plot → upgrade. Ghi điều kiện, chi phí và kết quả từng bước, Lucky Hunt rỗng, hướng xử lý projectile cũ và tiêu chí 10 phút đầu. 01 duyệt phạm vi.
- [x] **A03 · P1 · 12 → 01** Tạo checklist boot và bộ fixture cố định cho người mới, profile cũ, 0–8 viên, hai client và receipt thử. Ghi cách chạy lại trong tests/. Có ca âm phát hiện thiếu module và cấp thưởng hai lần.
- [ ] **A04 · P1 · 09 → 12** Lập kho test tách production, log nhận diện profile lưu thật và fallback. Chứng minh ghi rồi đọc lại sau đổi server. Không tính phiên fallback là PASS.
- [ ] **A05 · P0 · 12 → 01 · sau A01–A04** Checkout sạch, ghi revision, phiên bản tool và build Rojo. So khớp 14 service, 23 controller với danh sách boot hoặc giải thích thay đổi được duyệt. Đính log hai client vào game thành công.

## M1 — Kiểm chứng vòng đầu sau A05

- [ ] **B01 · P0 · 09 → 12** DataService và PlotService. Thử khóa hai server, migration profile cũ, timeout load/save, autosave, PlayerRemoving, BindToClose. So snapshot trước/sau. Không ghi profile mặc định đè dữ liệu cũ, không có hai phiên cùng ghi.
- [ ] **B02 · P0 · 09 → 12** HuntService, TrainingService, EconomyService và Registry. Lập bảng từng remote client gửi lên với kiểu, giới hạn, quyền, trạng thái, khoảng cách nếu áp dụng và rate limit. Từ chối dữ liệu sai mà không đổi số dư. Đối chiếu RNG, Luck và thưởng với profile.
- [ ] **B03 · P0 · 09 → 12, 13 · sau B01–B02** ProcessReceipt, SavePurchase và WinterPass. Gửi lại cùng receipt thử 10 lần, kể cả sau reconnect, lỗi lưu và kết thúc mùa. Chỉ một lần cấp bền vững. Hủy prompt không cấp gì.
- [ ] **B04 · P1 · 08 → 05, 12 · sau B02** Rà HuntCutsceneController, DiceRush, EggHatchCutscene. Một chốt hoàn tất, Maid và token sau yield. Chạy 30 vòng Skip/Auto skip/respawn, trả camera, input và trạng thái neo, không tăng tốc nở trứng.
- [ ] **B05 · P1 · 03 → 10, 12** Đánh dấu tuyến Starter Meadow từ spawn đến Training, Hunt, Plot và shop. 20 lần spawn không mắc kẹt. Gửi ảnh đường đi và điểm khó nhận biết.
- [ ] **B06 · P1 · 10 → 12 · sau B05** Tutorial, HUD, RewardPanel, Index và Backpack. Dẫn người mới đến lần săn thứ hai. Test 360×800, 800×360 và 1366×768, vùng chạm ≥44×44 px, không che Skip, có trạng thái tải/rỗng/lỗi.
- [ ] **B07 · P1 · 05 → 08, 11** Chốt marker sheet cho JumpDown, Slash, Hit và Recover theo WeaponMotion. Đo lệch ≤1 frame ở 30 FPS, không tăng track sau 20 lần lặp. Chuyển cue cho 06 và 11.
- [ ] **B08 · P0 · 12 → 01 · sau B01–B07** Chạy ma trận Hunt trong AGENTS.md trên hai client, ngang/dọc, 1–8 viên và Lucky Hunt rỗng. So mốc cũ trong Plan, Skip từng pha, hồi sinh, săn lại, đổi server. Ghi video và snapshot thưởng riêng từng người. Retest mọi P0/P1.

## M2 — Nội dung và tích hợp sau B08

- [ ] **C01 · P1 · 02 → 09, 12** Mô phỏng ≥1.000 lượt/tier. Báo p10/p50/p90 thời gian mở từng biome, so thu nhập Hunt, Plot, offline, quest với chi phí upgrade. Chứng minh tuyến miễn phí không bị khóa, ghi thay đổi Balance.
- [ ] **C02 · P1 · 03 → 08, 12 · sau C01** Rà cả 5 waypoint, landmark, collision, vùng mở khóa và đường về Plot. 20 lần spawn/biome không kẹt. Gửi tọa độ lỗi AI cho 08 xử lý trong BiomeMonsterService.
- [ ] **C03 · P1 · 04 → 05, 07** Đối chiếu mỗi thú/vũ khí dùng trong game với voxel, mesh, icon và nguồn license. Ghi kích thước, grip, pivot, tris hoặc số Part cho voxel, texture và LOD. Thay asset thiếu quyền, chụp gần/xa, kiểm nguồn sinh 16 module thiếu strict.
- [ ] **C04 · P1 · 05 → 06, 08 · sau C03** Rà rig thú và avatar, clip locomotion, attack, hit, death, emote theo hành vi có trong GDD đã duyệt. Cache track và preload, test 10 loop/clip, không trượt chân quá 0,1 stud/bước. Ghi clip ngoài phạm vi vào backlog.
- [ ] **C05 · P1 · 06 → 07, 10 · sau C04** Gom preset aura, hit, loot, thời tiết và UI qua VFXService client. Pool, culling, Stop an toàn, Low/Med/High. Chồng 10 skill, peak ≤300 hạt mobile và ≤1.000 PC. Trả hết emitter sau Skip.
- [ ] **C06 · P1 · 07 → 03, 08, 12 · sau C02, C05** Profile biome đông nhất khi Blizzard và aura cùng chạy. Chỉnh material, light và post-processing. So cùng góc máy, GPU p95 ≤16,7 ms và không sót preset sau 10 lần chuyển vùng.
- [ ] **C07 · P1 · 11 → 12 · sau C04** Kiểm quyền từng audio ID, mix bước chân, chém, trứng, loot và nhạc. Lệch marker ≤50 ms, ≤4 voice/cue, test mute và respawn. Giao cue sheet và bản thu.
- [ ] **C08 · P1 · 13 → 09, 10** Giao bảng SKU, giá, quyền lợi và lịch mùa. Định nghĩa funnel vào game → training → hunt → nhận thú → upgrade → săn lại với điều kiện ghi mỗi bước và cách loại trùng.
- [ ] **C09 · P1 · 09 → 12, 13 · sau C01, C08** Tích hợp đo funnel, đối soát log với phiên mẫu. Test QuestPass, Index, leaderboard, offline, đổi Blizzard và quyền pass trước/trong/sau mùa. Không nhận thưởng lặp, không mất quyền đã mua. 10 xác nhận UI khớp trạng thái server.

## M3 — Beta kín sau C01–C09

- [ ] **D01 · P2 · 08 → 12** Xử lý 7 cảnh báo BlizzardShatterCutscene, chạy lại cảnh và Skip. Gửi log Selene không còn cảnh báo tại file này.
- [ ] **D02 · P2 · 01 → 12** Phân 71 file StyLua theo chủ, tách diff format khỏi logic. Chủ từng file kiểm strict và typecheck, ghi ngoại lệ file sinh kèm lệnh tái tạo. 12 báo số tồn và lỗi mới trên toàn src.
- [ ] **D03 · P1 · 12 → 01 · sau D01–D02** Chạy lại B08, tuyến miễn phí đủ 5 biome, shop và mùa. PC và mobile tầm trung thật, mỗi máy 3 lượt × 5 phút sau warm-up. Ghi model, quality, FPS, p95 frame, memory, particle và số instance trước/sau 30 vòng. So ngưỡng Plan.
- [ ] **D04 · P1 · 13 → 01, 09** Chốt tên, icon, thumbnail, trailer, mô tả và quyền asset. So 100% SKU với Dashboard. Diễn tập ngừng bán, tắt mùa và rollback trên bản thử cùng 09, kiểm dữ liệu sau rollback.

## M4 — Phát hành có điều kiện

- [ ] **E01 · P0 · 01 → 13 · sau D03–D04** Ghi quyết định Go/No-Go kèm revision, log, bằng chứng thiết bị, danh sách lỗi và bản rollback. Chỉ Go khi đạt Plan, 0 P0/P1 và từng P2 có chủ.
- [ ] **E02 · P1 · 13 → 12 · sau E01 Go và ủy quyền publish** Mở đúng version đã duyệt. Ghi thời điểm, version và cấu hình đang bật. 12 smoke test tài khoản mới và cũ ngay sau mở.
- [ ] **E03 · P1 · 01 → 02, 09, 12, 13 · sau E02** Review sau 1 giờ và 24 giờ. Đối chiếu funnel, lỗi lưu, receipt tồn và frame time. Khi có P0, 13 dừng mở rộng, 09 bảo toàn dữ liệu, 12 tái hiện và 01 quyết định rollback.

## Quy ước đóng việc

Mỗi chủ tự review theo AGENTS.md, gửi changelog, checklist, log và bằng chứng tại `docs/handoffs/<ID>/<số-agent>/`. Ghi PASS, FAIL, chưa chạy hoặc chỉ kiểm tra tĩnh. Việc có hình ảnh kèm screenshot/video. Người nhận trả kết quả cho 01. Khi lỗi, ghi ID gốc, mức độ, build, repro, mong đợi/thực tế, chủ sửa và lần retest. Chỉ 01 đánh dấu hoàn thành.

## VIS27 — Bản thử hình ảnh Blade Hunt

01 điều phối và giữ HuntDice.rbxl để đối chiếu. 02 kiểm tra GDD. 03 BiomeLandmarks, 05 MonsterAnimatorController, 06 VFXController, 07 LightingController và Modules/Lighting/WinterAfternoon, 08 Main.client, 10 ShopUIController. 04 rà bờm, 09 rà tải sky, 11 rà âm chém, 12 lint, 13 rà nút mua. Mục tiêu nhìn rõ thú và điểm va chạm, shop ổn định trên touch. Phụ thuộc WinterDaySky trước Blizzard. Giới hạn 300 hạt mobile và 1000 PC toàn cảnh, p95 16,7 ms trên mobile. Chờ QA xác nhận. Xem [báo cáo](docs/production/VIS27.md).

## VIS28 · Dễ quan sát thú và thao tác Hunt

01 điều phối, 02 đối chiếu GDD, 03 rà bóng, 04 VoxelMonsterBlueprints, 05 MonsterAnimatorController, 06 VFXController, 07 LightingController, 08 rà tutorial, 09 kiểm collision, 10 HUDController, 11 rà âm xa, 12 lint, 13 rà lối vào shop. Chờ p95 ≤16,7 ms trên mobile và kiểm tra touch. [Ảnh và QA](docs/production/VIS28/README.md).
VIS29 · 01 đối chiếu Studio VIS28/VIS29. 04 sở hữu tools/blender_scripts/*monster*.py và mesh Blender, 05 nhận riêng src/replicated/Shared/Voxels/MonsterMotion.luau cho VIS29 và MonsterAnimatorController. Giữ rig, ≤8000 tris mỗi thú, giảm tải mobile. 12 kiểm tra danh mục.
VIS29 · 02 giữ scale theo server, 03 Starter Meadow, 06 rà glow, 07 rà bóng, 08 xác định đường chạy thú, 09 kiểm tra texture, 10 Index, 11 bước chân, 13 xác nhận FBX. PASS build, 32/32 BlenderMesh, 32 FBX, 270 phần, 35.702 tris, tối đa 1.886. Windows Studio Play ghi nhận 24/63 Motor6D đổi C0 trong 12 mẫu cách khoảng 0,1 s. Chưa kiểm trượt chân, âm bước chân hoặc GPU mobile. SculptTexture false cả hai bản, mesh dùng màu mặt. So sánh tại [VIS29](docs/production/VIS29/Compare.html), camera FOV 20, góc xoay −28°, cạnh lớn nhất 4,6 studs. Trở về VIS28QA.rbxl để đối chiếu. Chưa publish.
VIS30 · 01 Studio trước/sau, 04 tools/blender_scripts/*monster*.py, mesh và đầu ra Blender, MonsterFBX32-VIS30.zip, 05 MonsterMotion.luau và MonsterAnimatorController, 12 QA. Giữ rig và scale, 32 silhouette dễ đọc, ≤8000 tris, texture ≤1024, giảm tải mobile, kiểm Play và ảnh cùng góc.
VIS30 · Windows Play VIS30Before/After, MonsterGallery trang 1–8, khóa camera tại (0,1027.6,-30), FOV 20 và ẩn ScreenGui mỗi frame trong QA. Cả hai 32/32 BlenderMesh, màu mặt. MonsterProbe trước 14/54 khớp thay đổi trong 95 frame, sau 72/118 trong 101 frame, khác nhóm quái nên chỉ xác nhận chuyển động. Mesh runtime 35.702 → 46.399 tris, 270 → 298 phần, đỉnh 2.488 tris. Chưa đo GPU mobile, trượt chân, biến thể, chưa duyệt phát hành. Xem docs/production/VIS30/Compare.html, đối chiếu bằng VIS30Before.rbxl. Chưa publish.
VIS31 · 01 phụ trách prototype đối chiếu độc lập docs/production/VIS31/ gồm concept, script dựng rồng trắng và file thử Blender/FBX. Căn hình trước theo ảnh gốc, <8000 tris, chưa đổi runtime.
VIS32 · 01 sở hữu docs/production/VIS32/ cho mẫu duyệt độc lập Root Colossus (chick), dựa trên VIS30. Tranh, ba góc, Blender/FBX có rig ≤8000 tris, video và kỹ năng đề xuất. Không đổi runtime.
VIS33 · 01 sở hữu docs/production/VIS33/ mẫu Root Colossus độc lập dựa trên Concept VIS32, ba góc và video xoay không đánh, ≤8000 tris. 08 M/SecretDuel hiệu ứng rễ riêng chick khi đủ điều kiện, giữ 10s, Skip và thưởng, VIS33QA.rbxl.
VIS34 · 01 sở hữu docs/production/VIS34/ mẫu duyệt V3. Dựa VIS33, làm vân gỗ, lá và rễ đan tự nhiên, 3 ảnh và video xoay, ≤8000 tris, texture ≤1024. Không thay game.
VIS35 · 01 sở hữu docs/production/VIS35/ bản duyệt V4 Root Colossus từ VIS34. Nới vai và tay, làm mềm thân, giữ lá và thớ gỗ, ba góc và vòng xoay. ≤8000 tris. Không đổi game.
VIS36 · 01 sở hữu docs/production/VIS36/ bản duyệt V5 từ VIS35. Chỉnh mặt, sừng và ngực, giữ thân, lá, vân gỗ. ≤8000 tris, ba góc và video, không đổi game.
VIS37 · 01 sở hữu docs/production/VIS37/ để dựng bộ mẫu duyệt loài 02–32 theo VIS36, 31 bộ Blender/FBX/GLB có rig, ảnh ba góc, video 360°, kiểm tra ≤8000 tris và texture ≤1024, giữ game hiện hành.
VIS38 · 01 phối hợp và build VIS38QA.rbxl, 06 M/VFX/MonsterSmokeAura, 05 C/MonsterAnimatorController tích hợp, 07 rà hình và màu, 12 QA. Chỉ quái săn Mythic+ và Blizzard, không trùng aura, cull theo khoảng cách, cleanup và budget mobile ≤300 toàn client. Giữ thưởng, gameplay và model.
VIS38 · PASS Rojo, lint, Studio Play 9/32 đúng bộ lọc, Hunt và Plot, test cất/thu hồi. Xem docs/production/VIS38/README.md. Chưa đo mobile, chưa publish.
VIS39 · 01 sở hữu docs/production/VIS39/ bản duyệt kiếm trúc theo ảnh người dùng, ba góc như VIS36, dưới 1500 tris, không đổi game.
VIS40 · 01 sở hữu docs/production/VIS40/ bản duyệt 15 vũ khí theo Balance và BladeGeometry. 3 góc mỗi món, tách vật liệu và kiểm ngân sách 3000 tris, không đổi runtime.
VIS41 · 01 điều phối, 09 HuntService và 08 HuntCutsceneController/DiceRush bỏ xúc xắc hai special Blizzard, giữ Gems và Skip. 10 HUDController phục hồi bố cục cũ. Dùng bản lưu trước thay đổi, mục tiêu 60 FPS, build VIS41QA.rbxl.
VIS41 · Windows PASS StyLua, Selene và Rojo. Đọc lại VIS41QA.rbxl xác nhận HUD trùng VIS27 và ba module Hunt khớp nguồn. Chưa Play vì VIS40Preview đang chạy. QA cần kiểm HUD hai cột PC/touch, săn Oni và Oracle vào thẳng chém, Skip và Gems một lần, kiểm lại dice thường. Size dùng QualityStats trung bình. Đối chiếu và rollback bốn module bằng bản HuntDice.rbxl trước VIS41. Chưa publish.

## SPAWN-30
01 giao 02 sở hữu src/replicated/Config/Monsters.luau. Áp dụng bảng người chơi duyệt, 6 loài mỗi biome, tổng 100%, thấp nhất 2/1/0.5/0.2/0.05%. Giữ API Weight cho BiomeMonsterService, không thêm chi phí mỗi lượt, giữ Blizzard và Hunt. Kiểm tra 30 loài và build Rojo.
Windows PC | PASS kiểm tra tĩnh 30/30 Weight, StyLua và Selene riêng Monsters.luau, Rojo HuntDice.rbxl. Mô phỏng Python seed 30, 1 triệu lượt mỗi biome theo Weight, số lần gặp loài cuối B1–5 lần lượt 19923/10061/4999/1986/511. Weight đổi sang điểm cơ bản, bỏ WeightBase/WeightDecay. Studio chưa kết nối, chưa playtest. QA kiểm tra bảng spawn lúc khởi động, chú ý thời gian hoàn thành Index. Hoàn tác bằng cách khôi phục công thức 100 × 0,5^rarityStep và build lại hoặc mở HuntDice-before-SPAWN-30.rbxl.

## FROST-GRID
01 giao 10 sở hữu src/client/Controllers/Market.client.luau. So sánh thú trước và sau Blizzard, Freeze trực tiếp tại thẻ, giữ RollBlizzard và chi phí server. Mục tiêu 60 FPS, chỉ dựng preview gần vùng nhìn. Kiểm tra cuộn, đóng mở, kết quả và layout PC/touch. Chờ QA.
FROST-GRID cập nhật theo người chơi. 02 sở hữu src/replicated/Config/Blizzard.luau, 09 sở hữu src/server/Services/EconomyService.luau. RollBlizzard(uid, prompt, cost) với 1000/2000/5000 gems, ×1/×2/×3 chặn 100%, từ chối gói sai. 10 cập nhật nút và tỷ lệ.
MUT-AVG | 01 giao 02 sở hữu src/replicated/Config/Dice.luau. Average 40/25/15/10/5/2/1, bỏ trống 2%, giữ Best và Lucky. Kiểm tra HUD và RollMutation, không tăng chi phí mỗi lượt.
SHOP-ARMORY | 10 sở hữu src/client/Modules/WeaponPreview.luau và UI Backpack, Plot, UITheme. 06 ArmoryFlipbook. Tái sử dụng sheet trên thẻ đang thấy, không emitter mới. Ảnh thú chính diện tĩnh. Kiểm tra PC/touch, 60 FPS.
ARMORY-CLOUD | 06 ArmoryFlipbook upload 15 sheet, 10 WeaponPreview ô 128 px, 08 HuntCutsceneController bỏ InkImpact ngoài SecretDuel. Không thêm emitter. Xác nhận tải asset, lint, build riêng.

MCP-PAIR | 01 sở hữu docs/production/pair/ và quy tắc AGENTS.md. Phối hợp Codex và Antigravity cho Blade Hunt, Node 24, chi phí 0, không đổi runtime. Nghiệm thu gửi hai chiều, nhận việc độc quyền và lưu qua khởi động lại.

VIS40-MON | P2 · Giúp người chơi nhận ra từng loài và cổng spawn từ xa. 01 giao 04 sở hữu bản dựng tại assets/models/VIS40/, tools/blender_scripts/monster_vis40.py và src/replicated/Shared/Voxels/MonsterGeometry/. Làm chi tiết riêng 61 loài (gồm 30 loài mở rộng) theo chuẩn Root Colossus, giữ Root, ID, rig, pivot chân, UV và texture. Mỗi loài ≤8.000 tris, texture ≤1024 px. 06 sở hữu C/VFXController và M/VFX/ cho hiệu ứng client riêng từng cổng, phụ thuộc vị trí cổng hiện hành. Giới hạn toàn client 300 hạt mobile, 1.000 PC, cull theo khoảng cách và dọn khi hủy. 12 kiểm Rojo, ảnh đối chiếu, Play MonsterFactory đủ 62 loài, size và mutation, không fallback, kiểm cổng trên PC và touch, mục tiêu 60 FPS. Giữ bản trước để hoàn tác, chưa duyệt phát hành.

VIS40-MON #22 · 01 duyệt mỹ thuật 33 quái của Anti theo người dùng. Đã tích hợp HuntDice.rbxl trên Windows, SHA256 khớp VIS40-MON-33QA.rbxl (38AEF46D). PASS StyLua check, Selene, Rojo, đủ 61 ID theo counts.json và chick giữ nguyên. Hoàn tác place bằng HuntDice-before-VIS40-33.rbxl. 12 chưa Play 62 loài, size, mutation, fallback hay đo FPS mobile do không có Studio kết nối. Chưa publish.
FAST01 · 01 tích hợp FastModeQA.rbxl. 09 DataService, EconomyService, src/replicated/Shared/Types.luau lưu Settings.FastMode boolean mặc định false. 10 SettingsUIController bật tắt và đặt LocalPlayer attribute FastMode. 05 MonsterAnimatorController hiện toàn bộ quái cả hai chế độ, giảm tải xa. 07 LightingController giảm bóng và hiệu ứng khi bật, hoàn nguyên khi tắt. Không đổi gameplay, mục tiêu 60 FPS, kiểm lint và build.
FAST01 QA · Windows Studio Play 2 phiên. PASS StyLua, Selene, Rojo FastModeQA.rbxl. Bật tắt LocalPlayer.FastMode, bóng và SoftBloom phục hồi, 60–64 model khớp marker 5 mẫu, xa 2441 studs. Có mẫu lệch 1 khi đang dựng, sau đó khớp 4 mẫu. UpdateSettings false→true→false và GetInitialState khớp. Nút 45–46 px cao ở UIScale 0.48, 0.59, 0.79, 1. Chưa xác minh lưu true qua reconnect, FPS máy yếu hay touch thật. Rollback dùng HuntDice.rbxl cũ. Chưa publish.

VISPASS | 01 tích hợp. 02 Quests.PassCash(earning, premium) Free 20% Premium 40% làm tròn gần nhất, 09 QuestPassService kiểm quyền và nhận một lần, 10 PassUIController cùng công thức và BackpackController đủ danh mục. 05 MonsterAnimatorController và 06 VFX/SpawnGate, GateArt giữ chuyển động và hiệu ứng ở vùng khóa kể cả FastMode. Giữ quyền săn, 300/1000 hạt, mục tiêu 60 FPS. QA kiểm tra UI, claim và quan sát xa.

MYS-R3 | 01 tích hợp. Anti #84 chỉ ảnh VFX trước rồi sheet quái, thay #83. Codex 04 tools/blender_scripts/gen_mystery_monsters.py, assets/models/Mystery, R/Shared/Voxels dựng lại 30 loài theo World ≤8000 tris. 06 C/VFXController, M/VFX aura riêng 300/1000 hạt toàn client. 09 R/Config/Monsters, Rarities, R/Shared/Types và S/ đồng bộ phẩm Mystery cả data cũ, giữ giá và xác suất. 10 UI kiểm nhãn. QA 30/30, build riêng, giữ place cũ.

#92 MYSTERY-PORTAL-VFX | Codex claim. 06 src/client/Modules/VFX/MysteryVFX.luau và M/VFX/ theo Sky Portal + Altar Ring. 01 tích hợp. Phụ thuộc bộ tham chiếu MysteryPortalPack, giữ hợp đồng 10s, Skip đúng một lần, không dư sân khấu, ≤300/1000 hạt. 04 rà giới hạn mesh khi tải sau World.

MYS-R4 | 01 tích hợp, 04 tools/blender_scripts/gen_mystery_monsters.py, assets/models/Mystery và R/Shared/Voxels dựng lại 01–06 theo ảnh #84, giữ 07–30, rig và ≤8000 tris. 06 M/VFX/MysteryAura theo 3 sheet #84 cho 30 loài, giữ ngân sách 300/1000. QA đối chiếu ảnh, build riêng, Studio.
