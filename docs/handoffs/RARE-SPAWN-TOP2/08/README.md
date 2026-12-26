# RARE-SPAWN-TOP2
08 Gameplay · Windows PC · BiomeMonsterService.luau
Lọc RareMonsterSpawned theo hai biome cuối và Rarity.Order cao nhất có Weight > 0. Giữ API, RNG và điều kiện bỏ qua prewarm.
PASS StyLua, Selene, Rojo HuntDice-RareSpawnQA.rbxl. Kiểm tra tĩnh khớp cấu hình 10 biome theo Order liên tiếp từ 1.
Chưa chạy Studio (không có phiên kết nối). Thử spawn thường sau prewarm. Chỉ Celestial Calamity (9) và The Eclipse Monarch (10) có banner. Fallen Seraph và biome 1–8 im lặng.
Nếu thêm biome, kiểm tra lại thứ tự liên tiếp. Hoàn tác bằng cách phục hồi bộ lọc announcedSpecies cũ và bỏ require RaritiesConfig.
