# Blade Hunt: Animals — Game Design Document (GDD)

## 1. Ý tưởng cốt lõi (Core Concept)
- **Thể loại:** Roblox Hunting / Long-Range Combat lấy cảm hứng từ *Snipe for Animals*, thay toàn bộ súng bằng **vũ khí cận chiến (Weapons)** với cơ chế **ngắm phóng kiếm & tụ lực chém kiếm khí tầm xa**.
- **Vòng lặp gameplay (Core Loop):**
  1. Người chơi di chuyển từ Safe Zone tới các điểm ngắm trên cao (Vantage Points) hoặc đi săn trong Biome.
  2. Giữ chuột phải vào chế độ **Focus Aim** (zoom camera, thu hẹp tâm ngắm).
  3. Giữ chuột trái để **tụ lực (Charge)** rồi thả để phóng vũ khí xoay hoặc sóng kiếm khí theo quỹ đạo vật lý có trọng lực.
  4. Hạ gục động vật (nhân thưởng Headshot và thưởng khoảng cách xa Long-Range Bonus) -> nhận Coins, XP và ghi nhận kỷ lục khoảng cách vào **Animal Index**.
  5. Mua vũ khí tại Weapon Shop và mở khóa Biome cao hơn.

## 2. Công thức chiến đấu & kinh tế
- **Hệ số Tụ lực (Charge Multiplier):** `0.35 + 0.65 * ChargeRatio` (với `ChargeRatio` từ `0.0` đến `1.0`).
- **Hệ số Vùng trúng (Hitbox):** `Head` = `2.0x` (riêng `crimson_demon_blade` là `2.3x`), `Body` = `1.0x`.
- **Thưởng khoảng cách (Long-Range Bonus — kích hoạt khi khoảng cách từ 80 studs trở lên):**
  - Sát thương cộng thêm: `+0.5%` mỗi stud vượt mốc 80 (tối đa `+100%` tại 280+ studs).
  - Tiền thưởng cộng thêm: `+0.75%` mỗi stud vượt mốc 80 (tối đa `+150%` tại 280+ studs).
  - Riêng `celestial_rail_blade` nhân đôi cả hai mốc thưởng khoảng cách trên.

## 3. Bộ 15 vũ khí cận chiến

Weapon Shop bán 14 món bằng Cash. Glacial Sovereign chỉ đổi tại Blizzard Exchange. Người chơi có thể xem trước cả 15 món và trang bị lại những món mình đã sở hữu. Lucky tăng may mắn khi săn. Tốc độ nhận Range khi luyện tập dùng chung cho mọi vũ khí.

| Thứ tự | Vũ khí | Loại | Giá Cash | Range yêu cầu | Lucky |
|---:|---|---|---:|---:|---:|
| 1 | Dawn Katana | Katana | 0 | 0 | ×1.25 |
| 2 | Moonfang Dagger | Dao găm | 500 | 0 | ×5 |
| 3 | Gale Rapier | Kiếm đâm | 24,000 | 600 | ×22 |
| 4 | Dusk Claymore | Đại kiếm lõi tím | 450,000 | 900 | ×34 |
| 5 | Sunfire Axe | Rìu hai lưỡi | 9,000,000 | 1,200 | ×50 |
| 6 | Tidal Cutlass | Đao cong | 45,000,000 | 12,000 | ×105 |
| 7 | Frostfang | Đại kiếm | 230,000,000 | 45,000 | ×220 |
| 8 | Rime Fangs | Song đao băng | 22,000,000,000 | 95,000 | ×500 |
| 9 | Storm Maul | Búa chiến | 125,000,000,000 | 550,000 | ×5500 |
| 10 | Rift Reaver | Kiếm chẻ đôi | 2,800,000,000,000 | 1,100,000 | ×22000 |
| 11 | Dragon Cleaver | Đao răng rồng | 6,800,000,000,000 | 1,950,000 | ×36500 |
| 12 | Phoenix Flamberge | Kiếm lượn sóng | 16,000,000,000,000 | 3,000,000 | ×60000 |
| 13 | Astral Chakram | Vòng đao | 200,000,000,000,000 | 6,400,000 | ×195000 |
| 14 | Emerald Seraph | Kiếm cánh vàng | 2,600,000,000,000,000 | 10,500,000 | ×650000 |
| 15 | Glacial Sovereign | Đại kiếm băng | Blizzard Exchange | 0 | ×120000 |

Các thông số trong bảng lấy từ `src/replicated/Config/Balance.luau`. Mã vật phẩm được giữ nguyên khi đổi tên và tạo hình để bảo toàn kho đồ cũ. Các chỉ số sát thương và tụ lực ở phần ý tưởng không tham gia tính giá hay Lucky.

![Bộ 15 vũ khí](assets/models/weapons/collection.png)

![Hiệu ứng trong Roblox Studio](docs/PrismArmory-Studio.jpg)

## 4. Bảng chỉ số 12 Loài Động Vật (`Animals.luau`)

### Biome 1: `starter_meadow` (Rừng Xanh)
| ID | Tên | Rarity | HP | Walk / Flee | Coins / XP | Weight | Hành vi đặc biệt |
| :--- | :--- | :--- | --: | :-: | :-: | --: | :--- |
| `meadow_rabbit` | Wild Rabbit | Common | 30 | 10 / 22 | 25 / 10 | 45 | Nhỏ, nhảy ngắt quãng; giật mình khi kiếm sượt trong 25 studs. |
| `meadow_fox` | Red Fox | Common | 65 | 14 / 28 | 60 / 22 | 32 | Chạy zíc-zắc khi bỏ chạy. |
| `meadow_stag` | Forest Stag | Rare | 140 | 12 / 32 | 180 / 55 | 18 | Đứng yên gặm cỏ 4–6s, sừng lớn dễ nhận diện. |
| `golden_boar` | Golden Tusker | Epic | 320 | 13 / 30 | 550 / 140 | 5 | Trúng đòn đầu lập tức bẻ góc chạy ngang bất ngờ. |

### Biome 2: `red_canyon` (Hẻm Núi Đỏ)
| ID | Tên | Rarity | HP | Walk / Flee | Coins / XP | Weight | Hành vi đặc biệt |
| :--- | :--- | :--- | --: | :-: | :-: | --: | :--- |
| `sand_coyote` | Sand Coyote | Common | 280 | 15 / 32 | 380 / 110 | 42 | Đi đàn 2–3 con; 1 con bị bắn khiến cả đàn bỏ chạy. |
| `canyon_ram` | Canyon Bighorn | Rare | 520 | 11 / 28 | 820 / 220 | 30 | Hay đứng trên mỏm đá; giáp thân trước giảm 20% sát thương Body. |
| `obsidian_scorpion` | Obsidian Scorpion | Epic | 950 | 10 / 24 | 1950 / 480 | 20 | Dáng thấp; đuôi phát sáng là hitbox `Head` (x2 sát thương). |
| `sunfire_condor` | Sunfire Condor | Legendary | 1800 | 22 / 42 | 5200 / 1200 | 8 | Bay vòng tròn trên cao; +25% Coins khi hạ trên không. |

### Biome 3: `frost_peak` (Đỉnh Tuyết)
| ID | Tên | Rarity | HP | Walk / Flee | Coins / XP | Weight | Hành vi đặc biệt |
| :--- | :--- | :--- | --: | :-: | :-: | --: | :--- |
| `snow_wolf` | Arctic Wolf | Rare | 1400 | 16 / 36 | 2800 / 700 | 42 | Lông trắng ngụy trang tuyết, đi dọc sườn dốc. |
| `ice_grizzly` | Frost Grizzly | Epic | 2800 | 12 / 29 | 6500 / 1500 | 33 | Trúng đòn đầu sẽ gầm đứng khựng 0.8s rồi mới bỏ chạy. |
| `frost_mammoth` | Ancient Mammoth | Legendary | 5500 | 9 / 22 | 16500 / 3600 | 20 | Kích thước khổng lồ, máu cao, rớt Trophy hiếm. |
| `spirit_kitsune` | Celestial Kitsune | Mythic | 12000 | 18 / 45 | 65000 / 12000 | 5 | Boss sự kiện (8 phút/lần), thông báo toàn server; tự Blink ngắn sau khi trúng đòn nếu không bị đóng băng. |

## 5. Bảng màu Theme UI (`Theme.luau`)

### A. Màu nền, chữ & nút chức năng (HUD & Shop)
| Token (`Theme.Colors`) | Mục đích sử dụng | Mã HEX | `Color3.fromRGB` | Ghi chú hiển thị |
| :--- | :--- | :--- | :--- | :--- |
| `BackgroundDark` | Nền khung Modal (Shop, Index) | `#0F172A` | `(15, 23, 42)` | `BackgroundTransparency = 0.12` |
| `SurfaceCard` | Nền từng thẻ vật phẩm / HUD box | `#1E293B` | `(30, 41, 59)` | `BackgroundTransparency = 0.15` |
| `SurfaceHover` | Nền thẻ khi di chuột hoặc đang chọn | `#293548` | `(41, 53, 72)` | Hiệu ứng Hover |
| `BorderSubtle` | Viền mặc định cho khung UI | `#334155` | `(51, 65, 85)` | `UIStroke.Thickness = 1.5` |
| `TextPrimary` | Tiêu đề, tên kiếm, số liệu chính | `#F8FAFC` | `(248, 250, 252)` | Đọc rõ trên nền tối |
| `TextSecondary` | Mô tả phụ, chỉ số nền, tên Biome | `#94A3B8` | `(148, 163, 184)` | Giảm rối mắt trên Shop |
| `AccentGold` | Coins, giá tiền, kỷ lục khoảng cách | `#FACC15` | `(250, 204, 21)` | Kèm `UIStroke` tối màu `#422006` |
| `AccentCyan` | Thanh XP, cấp độ, chế độ Focus Aim | `#38BDF8` | `(56, 189, 248)` | Tông năng lượng kiếm khí |
| `ActionPrimary` | Nút Mua / Trang bị khả dụng | `#22C55E` | `(34, 197, 94)` | Gradient xuống `#15803D` |
| `ActionDanger` | Nút Đóng (X), báo không đủ tiền | `#EF4444` | `(239, 68, 68)` | Gradient xuống `#B91C1C` |
| `ActionLocked` | Kiếm chưa mở khóa / Đã trang bị | `#64748B` | `(100, 116, 139)` | Trạng thái vô hiệu hóa |

### B. Bảng màu 5 Cấp Độ Hiếm (Rarity)
| Độ hiếm (`Rarity`) | Màu viền / Chữ (`Stroke`) | `Color3.fromRGB` | Gradient nền thẻ (Trên -> Dưới) | Hiệu ứng gợi ý |
| :--- | :--- | :--- | :--- | :--- |
| `Common` | `#9CA3AF` (Xám bạc) | `(156, 163, 175)` | `#334155` -> `#1E293B` | Viền tĩnh, không phát sáng |
| `Rare` | `#38BDF8` (Xanh lam) | `(56, 189, 248)` | `#0C4A6E` -> `#0F172A` | Viền sáng nhẹ `Thickness = 2` |
| `Epic` | `#C084FC` (Tím ánh) | `(192, 132, 252)` | `#4C1D95` -> `#1E1B4B` | Gradient chéo 45 độ |
| `Legendary` | `#FBBF24` (Vàng hổ phách) | `(251, 191, 36)` | `#78350F` -> `#291509` | Chạy vệt sáng bóng lướt qua thẻ |
| `Mythic` | `#FB7185` (Đỏ hồng ngọc) | `(251, 113, 133)` | `#881337` -> `#1F0914` | Viền chuyển màu `#FB7185` <-> `#2DD4BF` |

### C. Màu Combat, Tâm ngắm & Font
- `CrosshairIdle`: `#FFFFFF` `(255, 255, 255)` kèm `UIStroke` đen `#0F172A` dày `1.5px` (chống chìm trên nền tuyết Frost Peak).
- `CrosshairFocus`: `#38BDF8` `(56, 189, 248)`.
- `ChargeBar`: Chuyển mượt từ `#94A3B8` (0%) -> `#38BDF8` (50%) -> `#FACC15` (100%, chớp trắng khi đầy).
- `HitBody`: `#FFFFFF` | `HitHeadshot`: `#FACC15` viền `#EF4444` | `LongRangeBonus`: `#2DD4BF`.
- **Font:** `Enum.Font.GothamBlack` (Tiêu đề, nút, số sát thương), `Enum.Font.GothamMedium` (Mô tả, chỉ số).
- **Bo góc (`UICorner`):** Modal `12px`, Card `10px`, Button `8px`, Progress Bar `999px`.

## 6. Danh sách âm thanh SFX (`Sounds.luau`)
*Quy chuẩn:* Dùng placeholder `rbxassetid://0` kèm cấu hình `Volume`, `PlaybackSpeed` (dao động ngẫu nhiên `+/- 0.06` mỗi lần phát để tránh lặp âm).

### A. Chiến đấu & Phóng kiếm (`Sounds.Combat`)
| Key | Thời điểm phát | Không gian | Volume / Pitch | Từ khóa tìm Creator Store |
| :--- | :--- | :-: | :-: | :--- |
| `WeaponEquip` | Rút vũ khí | 2D / 3D | `0.6` / `1.0` | `sword unsheathe metal draw` |
| `FocusAimIn` | Giữ chuột phải vào Focus Aim | 2D | `0.35` / `1.1` | `whoosh subtle zoom focus` |
| `ChargeLoop` | Tụ lực (Loop, Pitch tăng `0.8 -> 1.5`) | 2D | `0.4` / `0.8-1.5` | `energy charge loop hum` |
| `ChargeReady` | Tụ lực đạt 100% | 2D | `0.7` / `1.15` | `sword chime ready ping` |
| `ThrowSpin` | Phóng kiếm xoay (`SpinThrow` / `DoubleThrow`) | 3D | `0.75` / `1.0` | `spinning blade throw whoosh` |
| `SlashWave` | Phóng kiếm khí (`CrescentWave`) | 3D | `0.85` / `0.95` | `anime sword slash wind wave` |
| `BeamRailSlash` | Tia kiếm sét / không gian (`PiercingSlash` / `PiercingBeam`) | 3D | `0.9` / `1.0` | `laser slash thunder railgun` |
| `ElementFire` | Hiệu ứng Thiêu Đốt (`sunstone_cleaver`) | 3D | `0.65` / `1.0` | `fire ignite whoosh burn` |
| `ElementIce` | Đóng băng & vỡ tinh thể (`frostbite_greatsword`) | 3D | `0.8` / `1.0` | `ice freeze crystal shatter` |
| `ElementThunder` | Sét lan (`thunder_odachi`) | 3D | `0.85` / `1.05` | `lightning crackle zap arc` |

### B. Phản hồi trúng đích & Hạ gục (`Sounds.Feedback`)
| Key | Thời điểm phát | Không gian | Volume / Pitch | Từ khóa tìm Creator Store |
| :--- | :--- | :-: | :-: | :--- |
| `HitBody` | Trúng thân mục tiêu | 2D | `0.75` / `1.0` | `hitmarker flesh impact slash` |
| `HitHeadshot` | Trúng đầu / chí mạng | 2D | `0.9` / `1.1` | `critical hit headshot chime` |
| `KillConfirm` | Xác nhận hạ gục & nhận thưởng | 2D | `0.7` / `1.0` | `kill confirm reward ding` |
| `LongRangeKill` | Hạ gục từ khoảng cách 80+ studs | 2D | `0.8` / `1.0` | `sniper longshot fanfare stinger` |
| `MythicBossSpawn` | Báo Boss Celestial Kitsune xuất hiện toàn server | 2D (Global) | `0.85` / `0.9` | `epic horn mystic bell boss` |

### C. Động vật & Môi trường (`Sounds.World`)
| Key | Thời điểm phát | Không gian | Volume / Pitch | Từ khóa tìm Creator Store |
| :--- | :--- | :-: | :-: | :--- |
| `AnimalStartled` | Thú giật mình bỏ chạy | 3D (`MaxDist=120`) | `0.6` / `1.0` | `bush rustle animal flee` |
| `BearRoar` | Frost Grizzly gầm khựng khi trúng đòn đầu | 3D (`MaxDist=200`) | `0.85` / `0.9` | `bear growl roar short` |
| `KitsuneBlink` | Celestial Kitsune dịch chuyển ngắn | 3D (`MaxDist=250`) | `0.8` / `1.15` | `magic teleport blink chime` |
| `AmbienceMeadow` | Nhạc nền thiên nhiên Starter Meadow (Loop) | 2D | `0.25` / `1.0` | `forest meadow birds wind ambience` |
| `AmbienceCanyon` | Tiếng gió khô Red Canyon (Loop) | 2D | `0.25` / `1.0` | `desert canyon wind ambience` |
| `AmbienceFrost` | Tiếng gió tuyết Frost Peak (Loop) | 2D | `0.28` / `1.0` | `snow blizzard wind loop` |

### D. Giao diện & Cửa hàng (`Sounds.UI`)
| Key | Thời điểm phát | Không gian | Volume / Pitch | Từ khóa tìm Creator Store |
| :--- | :--- | :-: | :-: | :--- |
| `Hover` | Di chuột qua nút | 2D | `0.2` / `1.2` | `ui hover soft tick` |
| `Click` | Nhấn nút | 2D | `0.45` / `1.0` | `ui button click pop` |
| `ShopBuy` | Mua kiếm thành công | 2D | `0.75` / `1.0` | `cash register coin success` |
| `ShopError` | Không đủ tiền / chưa đủ cấp | 2D | `0.55` / `0.9` | `ui error buzz denied` |
| `IndexUnlock` | Mở khóa loài mới trong Animal Index | 2D | `0.7` / `1.05` | `achievement unlock sparkle` |