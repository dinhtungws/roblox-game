# Blade Hunt — Kế hoạch hoàn thiện game

**Đánh giá của Producer • 21/12/2026 • Alpha nội bộ, chưa duyệt Beta công khai.** Đã có đủ thành phần để kiểm thử một vòng săn trọn vẹn. Rủi ro lớn nhất là chưa tái tạo được bản làm việc từ Git một cách có kiểm chứng và chưa có bằng chứng mới về lưu thưởng, multiplayer và mobile. Xem [bảng công việc](Task.md) và [quy ước đội](AGENTS.md).

## Cập nhật M0 ngày 21/12/2026

Đã nghiệm thu A01–A03. [Bộ nguồn A01](docs/handoffs/A01/01/README.md) build độc lập với 191 file. Bản git archive af6b1da lỗi tại src/replicated/Remotes. Đã duyệt [GDD mới](GAME_DESIGN.md) và 5 kiểm tra ngoại tuyến trong [tests](tests/README.md). A04 tách kho Studio và qua mô phỏng, còn thiếu bằng chứng ghi và đọc lại qua hai server thật. A05 chờ cả bản Git đầy đủ và kiểm chứng lưu thật. Bảng rà soát bên dưới lưu mốc trước khi triển khai A01–A04.

## Mục tiêu bản đầu

Người mới vào Starter Meadow, hiểu cách tập Range, săn, xem hoặc bỏ qua màn Luck, mở trứng, tìm thú trong Index/Backpack, dùng Plot và nâng cấp để săn tiếp. Thoát rồi vào lại phải giữ đúng tiến độ. Cả năm biome phải có đường chơi miễn phí. Dùng Blade Hunt làm tên nội bộ trong lúc đối chiếu tên trên trailer, GDD và experience.

Giữ vòng săn do server xử lý. GDD cũ mô tả Focus Aim, Charge, projectile và headshot. Đề xuất chuyển các ý tưởng này sang phần thử nghiệm sau phát hành cho tới khi có quyết định thiết kế riêng. Chưa mở thêm biome, loại tiền, mùa hoặc bộ vũ khí trước khi chứng minh vòng hiện tại ổn định.

## Rà soát bản làm việc

Phạm vi gồm cây nguồn theo default.project.json, hai entry point, cấu hình, dịch vụ chính, tài nguyên và tài liệu cũ. Đây là kiểm kê và rà tĩnh có chọn lọc. Chưa kiểm tra từng mesh, quyền trên Dashboard hoặc mọi nhánh runtime. Studio MCP không có phiên kết nối.

| Mảng | Đã có trong repo | Cần chứng minh hoặc bổ sung |
|---|---|---|
| Build | FrostbladeWilds build thành công ra file QA tạm. Main.server liệt kê 14 service, Main.client liệt kê 23 controller. Rojo còn ánh xạ WeaponPilot.rbxmx | Git theo dõi 8/185 file Luau trong src. Hai entry point không nằm trong 8 file đó. Danh sách khởi động bỏ qua module bị thiếu. Kiểm kê nguồn, thử checkout sạch và đối chiếu số module thực nạp |
| Thế giới | WorldBuilderService, BiomeLandmarks, BiomeMonsterService, 5 waypoint trong Biomes, TrainingService và TutorialController | Chạy người mới từ spawn đến lần săn thứ hai, kiểm ngưỡng Range, đường đi, thú kẹt, hồi sinh và quyền Plot giữa hai người |
| Săn | HuntService, HuntCutsceneController, DiceRush, EggHatchCutscene, IndexService và UI nhận thưởng | Đối chiếu kết quả server đến profile sau Skip, mất kết nối và săn lại. Giữ Lucky Hunt hàng trống hợp lệ |
| Tiến độ | Balance.SimulateTypicalPlayer và Monsters.AssertValueTable được gọi lúc boot. Có EconomyService, PlotService, QuestPassService, LeaderboardService | Mô phỏng phân vị cho từng tier, kiểm tra thưởng offline, thu nhập Plot, thứ hạng và tốc độ mở biome thực tế |
| Dữ liệu và mua hàng | DataService dùng UpdateAsync, khóa phiên và BindToClose. EconomyService có ProcessReceipt. RobuxShop có ID. WinterPass có luồng mua | Studio có thể fallback profile mới khi load lỗi. Phải kiểm thử trên kho dữ liệu thử có lưu thật. Đối soát receipt đến muộn, retry, quyền pass và giá Dashboard |
| Sự kiện | EventService, BlizzardEventService, BlizzardExchangeService, WinterPass, UI và cutscene mùa | Kiểm tra trước, trong, sau sự kiện, giờ server, đổi thưởng và giao dịch đang chờ. Nếu chưa đạt, tắt lối vào mùa nhưng giữ xử lý quyền lợi đã mua |
| Hình và âm | VoxelWeapons, MonsterHD, assets/models, CharacterAnimationController, MonsterAnimatorController, WeaponAuraController, VFXController, AudioController và WeaponAudio | Kiểm tra quyền asset, marker, chi phí cảnh đông, tải lại và mute. Chưa thấy module riêng M/VFXService hay M/AnimationController. Đo và tái dùng phần hiện hữu trước khi tách |
| UX và phát hành | HUD, Tutorial, Backpack, Index, Shop, Settings, icon, thumbnail, trailer và phụ đề trong marketing | Rà touch, safe area và trạng thái lỗi. Chưa thấy tham chiếu AnalyticsService trong src hoặc thư mục tests ở gốc. Xác minh nguồn đo hiện có trước khi tích hợp |
| Chất lượng mã | Selene toàn src có 0 lỗi, 0 lỗi parse, 7 cảnh báo tại BlizzardShatterCutscene. StyLua báo 71 file lệch format | 169/185 file có chỉ thị strict. 16 file còn lại thuộc Festive1–8, Moon1–6, OniData, StarwingData. Kiểm tra nguồn sinh trước khi format. Chưa xác nhận typecheck |

## Mốc đối chiếu cutscene từ tài liệu cũ

Clip 19/12 có Luck ở 37,1–37,6 s, rơi xúc xắc 37,6–38,2 s, lật 38,2–40,6 s và tổng 40,6–42,6 s. Giữ nhân vật giữa đường nhảy Bézier khi đổ, tiếp tục rơi rồi chém theo marker. Giữ Auto skip, tỷ lệ thưởng và tự đóng.

Task cũ ghi nhận thử 5 Rainbow + 3 Gold trong Studio mất 5,345 s cho màn đổ đầu, chuỗi JumpDown → đổ → tổng → rơi tiếp → Slash → Reward → Idle. Nở trứng từng cấp 1,65 s, timeScale 0,36, tự đóng sau 1,22 s. Đã từng thử Skip, module 0–8 viên và căn tâm sai số dưới 1 px tại 390×844, 844×390, 1264×548, 1920×1080. Đây là dữ liệu lịch sử để so sánh, chưa xác nhận trên build hiện tại.

## Lộ trình và điều kiện chuyển mốc

| Mốc | Công việc và đầu ra | Quyết định của Producer |
|---|---|---|
| M0 • Tái tạo bản Alpha | A01–A05. Chốt nguồn, GDD, build và bộ test dùng chung | Chỉ nhận bản có mã phiên bản, checkout sạch build được, boot đủ module và xác định rõ kho dữ liệu thử |
| M1 • Nghiệm thu vòng đầu | B01–B08. Ưu tiên bảo toàn dữ liệu và thưởng trước tinh chỉnh | Hai client độc lập chơi từ hồ sơ mới đến săn lại, reconnect đúng, không cấp trùng, không kẹt camera. Chặn chuyển mốc nếu còn P0/P1 |
| M2 • Hoàn thiện Alpha | C01–C09. Khóa nội dung năm biome và tính năng phát hành | Chơi hết tuyến miễn phí, UI và media đủ quyền, mùa và shop đạt hoặc cô lập an toàn. Bắt đầu Beta kín |
| M3 • Beta kín | D01–D04. Đo thiết bị thật, kiểm thử hồi quy và diễn tập rollback | Mục tiêu 60 FPS, p95 ≤16,7 ms trên mobile tầm trung. Không còn P0/P1. P2 có chủ và phương án xử lý |
| M4 • Release | E01–E03. Duyệt đúng build đã test, theo dõi sau mở | Chỉ publish khi có ủy quyền. Nếu mất dữ liệu, cấp trùng hoặc kẹt vòng săn, dừng mở rộng, cô lập tính năng lỗi và quay về build tương thích schema |

Không ấn định ngày khi chưa biết thời gian xử lý M0 và chưa có máy đo. Sau M1, 01 cập nhật dự báo theo số lỗi, thời gian sửa và kết quả retest. Mỗi thay đổi sau khi khóa bản phải chạy lại ca liên quan trên đúng build mới.
