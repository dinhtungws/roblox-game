"""From repository root run python docs/design/campaign40.py with NumPy."""
import random
import re
from bisect import bisect
from pathlib import Path
import numpy as np


def config(name):
    return Path(f"src/replicated/Config/{name}.luau").read_text(encoding="utf8")


def values(key, source):
    body = source.split(key + " = {", 1)[1].split("}", 1)[0]
    return list(map(int, re.findall(r"\d+", body)))


balance, monsters, rarity, dice = map(config, ["Balance", "Monsters", "Rarities", "Dice"])
inf = float("inf")
ends = values("Endpoints", balance)
slots = values("Costs", balance) + [inf]
dummy = balance.split("Balance.Dummies =")[1]
cost = values("Costs", dummy) + [inf]
gain = values("Ranges", dummy)
shop = [(int(c), int(r), int(k)) for c, r, k in re.findall(
    r"Cost = (\d+),\s+Range = (\d+),\s+Lucky = 1,\s+DiceRank = (\d+)", balance.split("Balance.Weapons =")[0])]
shop.append((inf, inf, 0))
species = re.findall(r'rawSp\(\s*"\w+",\s*"([^"]+)",\s*"\w+",\s*"(\w+)"', monsters)
species += re.findall(r'Name = "([^"]+)", Rarity = "(\w+)"', rarity)
mult = dict(re.findall(r'Id = "(\w+)".*?ValueMult = ([\d.]+)', rarity, re.S))
spawn = monsters.split("local SPAWN_BPS: { [string]: number }")[1].split("}")[0]
weights = np.array(list(map(int, re.findall(r'\["\w+"\] = (\d+)', spawn)))).reshape(10, 6)
assert len(species) == 60 and (weights.sum(axis=1) == 10000).all()
cdf = weights.cumsum(axis=1).tolist()
factors = np.array([float(mult[r]) for _, r in species]).reshape(10, 6)
rows = re.findall(r"{ (\d+), (\d+), (\d+) }", dice.split("local weaponRows")[1].split("function")[0])
rng = np.random.default_rng(401)


def pool(row):
    n, r, g = map(int, row)
    low = [3]*r + [2]*g + [1]*(n-r-g)
    gap = np.prod(rng.integers(low, 7, size=(50000, n))**-.08, axis=1)
    mean = np.prod([np.mean(np.arange(i, 7)**-.08) for i in low])
    p = np.clip((mean-gap)/(mean-6**(-.08*n)), 0, 1)

    def sample(start, best, scale):
        def odds(key):
            data = dice.split("local " + key + " = ")[1].split("(")[1].split(")")[0]
            return np.array(list(map(float, data.split(","))))
        a, b = odds(start), odds(best)
        w = a + p[:, None]*(b-a)
        threshold = (rng.random(len(p))*w.sum(1))[:, None]
        return np.array(scale)[(w.cumsum(1) < threshold).sum(1)]

    size = sample("SIZE_PROBS", "BEST_SIZES", [1, 2.5, 6, 10, 20, 25, 35, 50])
    mut = sample("AVERAGE_MUTATIONS", "BEST_MUTATIONS", [1, 1.5, 3, 4, 6, 10, 15])
    return list(zip((size*mut).tolist(), (rng.random(len(p)) < .002+.048*p).tolist()))


rolls = [pool(row) for row in rows]


def simulate(base, count=5000):
    price = np.floor(factors*np.array(base)[:, None]+.5).tolist()
    rand = random.Random(40)

    def run():
        speed = rand.uniform(.60, .85)*(1+.4*rand.uniform(.40, .90))
        cash, reach, t = 100, 25, 0
        d = s = w = b = 0
        plot = [price[0][0]]
        remaining = 6
        times = []
        seen = {0}
        train = money = 1
        while True:
            wc, wr, _ = shop[w+1]
            if cash >= cost[d+1]:
                d += 1
                cash -= cost[d]
                continue
            if cash >= slots[s]:
                cash -= slots[s]
                s += 1
                remaining += 2
                continue
            if cash >= wc and reach >= wr:
                cash -= wc
                w += 1
                continue
            income = sum(plot)*money
            if remaining:
                t += 14
                cash += 14*income
                remaining -= 1
                i = bisect(cdf[b], rand.randrange(10000))
                factor, upgrade = rand.choice(rolls[shop[w][2]-1])
                if upgrade:
                    j = bisect(price[b], price[b][i])
                    if j < 6:
                        i = rand.randrange(j, bisect(price[b], price[b][j]))
                value = price[b][i]*factor
                cash += 21*value*money
                plot.append(int(value+.5))
                if len(plot) > 6+2*s:
                    plot.remove(min(plot))
                if i not in seen:
                    seen.add(i)
                    if len(seen) == 6:
                        if b%2:
                            train += .02*(1+b//2)
                        else:
                            money += .02*(1+b//2)
                continue
            if reach >= ends[b]:
                if b < 9:
                    times.append(t)
                    b += 1
                    seen = set()
                    remaining = 6+2*s
                    continue
                if (d, s, w) == (14, 6, len(shop)-2):
                    return times+[t]
            # Advance to the next affordable upgrade or Range threshold.
            rate = gain[d]*speed*train
            dt = min((ends[b]-reach)/rate if reach < ends[b] else inf,
                     (min(cost[d+1], slots[s])-cash)/income,
                     max((wr-reach)/rate, (wc-cash)/income))
            dt = max(.001, dt)
            cash += income*dt
            reach += rate*dt
            t += dt

    return np.percentile([run() for _ in range(count)], [10, 50, 90], axis=0).T/3600


if __name__ == "__main__":
    base = values("BaseValues", balance)
    prices = np.floor(factors*np.array(base)[:, None]+.5).astype(np.int64)
    assert (prices.min(1)[1:] > prices.max(1)[:-1]).all()
    assert (np.diff(prices, axis=1) >= 0).all()
    results = simulate(base)
    print(results.round(3))
    assert 38 <= results[-1, 1] <= 42
    lines = ["# Giá quái World ở kích cỡ và biến thể Normal", "",
             "| Vùng | Loài | Phẩm | Cash/s | Giá bán |", "|---|---|---|---:|---:|"]
    for i, ((name, rank), price) in enumerate(zip(species, prices.flat)):
        lines.append(f"| {i//6+1} | {name} | {rank} | {price:,} | {price*60:,} |")
    Path(__file__).with_name("world-prices.md").write_text("\n".join(lines)+"\n", encoding="utf8")
