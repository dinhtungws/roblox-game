# Tỷ lệ săn theo bộ xúc xắc

Hệ số Luck ngoài xúc xắc là 1,25. Cột mặc định dùng một viên Normal (`DiceRank = 1`). Mỗi cột có dấu cộng thêm đúng một viên vào bộ mặc định. Khi đủ **tám ô** (`MaxActiveDice = 8`), chỉ tám viên mạnh nhất có hiệu lực. Lucky Hunt bỏ qua xúc xắc.

Các bảng dùng chất lượng kỳ vọng (`meanQuality`) của toàn bộ bộ xúc xắc theo [Dice.luau](../src/replicated/Config/Dice.luau). Tỷ lệ được làm tròn đến 0,01 điểm phần trăm.

## Tổng hợp

| Kết quả | Mặc định (1N) | + Rainbow | + Void | + Glitch | 8 Glitch | Lucky Hunt |
|---|---:|---:|---:|---:|---:|---:|
| Massive, Colossal hoặc Titanic | 6,35% | 9,53% | 12,46% | 14,00% | 32,40% | 100,00% |
| Luminous, Rainbow hoặc Ruby | 10,68% | 13,37% | 15,86% | 17,17% | 32,79% | 100,00% |

## Kích cỡ

| Kết quả | Mặc định (1N) | + Rainbow | + Void | + Glitch | 8 Glitch | Lucky Hunt |
|---|---:|---:|---:|---:|---:|---:|
| Normal | 35,23% | 33,66% | 32,20% | 31,43% | 22,29% | 0,00% |
| Big | 19,60% | 19,20% | 18,84% | 18,64% | 16,33% | 0,00% |
| Large | 14,80% | 14,60% | 14,42% | 14,32% | 13,16% | 0,00% |
| Huge | 10,00% | 10,00% | 10,00% | 10,00% | 10,00% | 0,00% |
| Gigantic | 5,00% | 5,00% | 5,00% | 5,00% | 5,00% | 0,00% |
| Massive | 3,09% | 4,19% | 5,20% | 5,74% | 12,10% | 25,00% |
| Colossal | 2,09% | 3,19% | 4,20% | 4,74% | 11,10% | 35,00% |
| Titanic | 1,17% | 2,15% | 3,05% | 3,53% | 9,20% | 40,00% |

## Đột biến

| Kết quả | Mặc định (1N) | + Rainbow | + Void | + Glitch | 8 Glitch | Lucky Hunt |
|---|---:|---:|---:|---:|---:|---:|
| Normal | 40,41% | 38,82% | 37,34% | 36,57% | 27,31% | 0,00% |
| Silver | 24,11% | 23,21% | 22,38% | 21,94% | 16,74% | 0,00% |
| Gold | 14,80% | 14,60% | 14,42% | 14,32% | 13,16% | 0,00% |
| Frost | 10,00% | 10,00% | 10,00% | 10,00% | 10,00% | 0,00% |
| Luminous | 5,79% | 6,59% | 7,33% | 7,72% | 12,35% | 25,00% |
| Rainbow | 2,99% | 3,99% | 4,91% | 5,40% | 11,18% | 35,00% |
| Ruby | 1,89% | 2,79% | 3,62% | 4,06% | 9,26% | 40,00% |

## Công thức

Với săn thường, gọi M là hệ số Luck từ trang bị và các buff, x là hệ số mặt đổ của từng viên. Chất lượng lượt săn `q = 1 − max(1, M)⁻⁰·⁰⁸ × ∏(x⁻⁰·⁰⁸)`.

Cả Kích cỡ (`ComputeSizeProbs`) và Đột biến (`ComputeMutationProbs`) đều nội suy tuyến tính theo `q ∈ [0, 1]` giữa phân phối nền (`SIZE_PROBS` / `AVERAGE_MUTATIONS`) và trần săn thường (`BEST_SIZES` / `BEST_MUTATIONS`), đảm bảo mọi bậc vũ khí và viên xúc xắc mạnh hơn đều tăng trực tiếp tỷ lệ Size lẫn Mutation. Lucky Hunt dùng bảng riêng cho kích cỡ và đột biến, với 24% nâng loài khi đủ điều kiện.
