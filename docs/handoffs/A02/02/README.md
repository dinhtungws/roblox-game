# A02 • 02 → 01, 08, 09

- [x] PASS tĩnh trên Windows. Viết lại [GDD](../../../GAME_DESIGN.md) và lưu nguyên bản trước A02 tại [legacy-projectile](../../design/legacy-projectile.md). Không đổi API, config hay runtime.
- [x] Tái kiểm bằng cách đối chiếu src/replicated/Config/Balance, Biomes, Dummies, Events và Weapons với src/server/Services/DataService, TrainingService, HuntService, EconomyService, PlotService, IndexService và src/client/Controllers/TutorialController. Đúng 5 ngưỡng hiệu lực, 4 bước hướng dẫn và 2 đường nhận thưởng. Kiểm phép tính 25 + 5 × 6 = 55 và 300 + 500 − 100 = 700.
- [x] Đã ghi nguồn và nơi tiêu Cash, tuyến miễn phí, Lucky Hunt rỗng và ngoại lệ Blizzard. Rủi ro khi đọc literal cũ của Biomes và Dummies, ưu tiên giá trị sau khi gọi Balance.
- [ ] 01 duyệt phạm vi. 08 đối chiếu Skip và điều khiển, 09 xác minh grant và charge. Chưa chạy Studio, playtest 10 phút hoặc mô phỏng phân vị C01. StyLua, Selene và build không áp dụng cho thay đổi Markdown.
- Hoàn tác bằng cách khôi phục GAME_DESIGN.md từ bản legacy sau khi kiểm tra thay đổi mới hơn.
