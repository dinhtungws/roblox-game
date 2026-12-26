"""
Process the newly supplied Gemini v2 sprite sheets (Game UI Icons, Modular Ribbons/Buttons,
and 5 Framed Biome Island Cards) into clean transparent Roblox-ready PNGs.

Uses border-seeded magenta (#FF00FF) flood-fill + perimeter-only despill so interior
purples/pinks (Void Dice, Glitch Dice, Rainbow Shield, Cosmic Trail, Alien Biome) stay 100% intact.
"""

from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = Path(r"C:\Users\ADMIN\.gemini\antigravity\brain\8a22cbf1-a691-48d0-a4fe-e7c307a678cb\.user_uploaded")
OUT = ROOT / "assets" / "textures" / "gemini_v2"
OUT.mkdir(parents=True, exist_ok=True)


def remove_magenta_flood(
    img: Image.Image,
    tol_seed: float = 115.0,
    tol_grow: float = 135.0,
    min_mag_excess: float = 36.0,
    keep_sparkles: bool = True,
) -> Image.Image:
    """Border-seeded flood-fill removal of #FF00FF background (preserves interior purples/pinks!)."""
    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    h, w, _ = arr.shape
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    # Distance from pure #FF00FF + magenta excess (min(R,B) - G)
    dist_mag = np.sqrt((255.0 - r) ** 2 + g ** 2 + (255.0 - b) ** 2)
    mag_excess = np.minimum(r, b) - g

    is_bg_seed = (dist_mag < tol_seed) & (mag_excess > min_mag_excess)
    is_bg_grow = (dist_mag < tol_grow) & (mag_excess > min_mag_excess * 0.72)

    visited = np.zeros((h, w), dtype=bool)
    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    for y in range(h):
        for x in (0, w - 1):
            if is_bg_seed[y, x]:
                visited[y, x] = True
                bg[y, x] = True
                q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if not visited[y, x] and is_bg_seed[y, x]:
                visited[y, x] = True
                bg[y, x] = True
                q.append((y, x))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx]:
                if is_bg_grow[ny, nx]:
                    visited[ny, nx] = True
                    bg[ny, nx] = True
                    q.append((ny, nx))

    fg = ~bg
    # Soft 2px perimeter alpha ramp & despill ONLY where pixels touch removed magenta background
    dil1 = ndimage.binary_dilation(bg, iterations=1)
    dil2 = ndimage.binary_dilation(bg, iterations=2)
    edge1 = fg & dil1
    edge2 = fg & dil2 & (~edge1)

    alpha = np.where(bg, 0.0, 1.0)
    # Feather any residual magenta-ish halo on edge1
    edge1_mag = edge1 & (mag_excess > 18.0)
    alpha = np.where(edge1_mag, np.clip((dist_mag - 55.0) / 110.0, 0.0, 0.88), alpha)
    alpha = np.where(edge1 & (~edge1_mag), 0.92, alpha)

    # Despill ONLY edge1 & edge2 pixels that carry magenta bleed (R and B much higher than G)
    fringe = (edge1 | edge2) & (mag_excess > 14.0)
    r_out = np.where(fringe, np.minimum(r, g + 18.0 + (r - b).clip(0, 255) * 0.6), r)
    b_out = np.where(fringe, np.minimum(b, g + 18.0 + (b - r).clip(0, 255) * 0.6), b)

    out = np.stack([r_out, g, b_out, alpha * 255.0], axis=-1).clip(0, 255).astype(np.uint8)
    res = Image.fromarray(out, "RGBA")

    # Drop tiny border scraps while keeping main sprite (+ optional non-border sparkles)
    arr2 = np.array(res)
    mask = arr2[:, :, 3] > 24
    labeled, n = ndimage.label(mask)
    if n > 1:
        areas = ndimage.sum(mask, labeled, range(1, n + 1))
        largest = int(np.argmax(areas)) + 1
        total = float(h * w)
        keep = labeled == largest
        if keep_sparkles:
            for cid in range(1, n + 1):
                if cid == largest:
                    continue
                comp = labeled == cid
                touches = comp[0, :].any() or comp[-1, :].any() or comp[:, 0].any() or comp[:, -1].any()
                if not touches and float(areas[cid - 1]) >= total * 0.0015:
                    keep |= comp
        arr2[:, :, 3] = np.where(keep, arr2[:, :, 3], 0)
        res = Image.fromarray(arr2, "RGBA")
    return res


def crop_and_fit(img: Image.Image, target_w: int, target_h: int, pad: int = 8) -> Image.Image:
    alpha = np.array(img.convert("RGBA"))[:, :, 3]
    ys, xs = np.where(alpha > 20)
    if len(xs) > 0 and len(ys) > 0:
        img = img.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    max_w = max(1, target_w - pad * 2)
    max_h = max(1, target_h - pad * 2)
    scale = min(max_w / img.width, max_h / img.height)
    nw = max(1, int(round(img.width * scale)))
    nh = max(1, int(round(img.height * scale)))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.paste(resized, ((target_w - nw) // 2, (target_h - nh) // 2), resized)
    return canvas


def main():
    saved: list[tuple[str, Path, tuple[int, int]]] = []

    def emit(
        name: str,
        im: Image.Image,
        tw: int,
        th: int,
        pad: int = 8,
        keep_sparkles: bool = True,
        tol_seed: float = 115.0,
        tol_grow: float = 135.0,
        min_mag_excess: float = 36.0,
    ):
        fg = remove_magenta_flood(
            im,
            tol_seed=tol_seed,
            tol_grow=tol_grow,
            min_mag_excess=min_mag_excess,
            keep_sparkles=keep_sparkles,
        )
        final = crop_and_fit(fg, tw, th, pad=pad)
        p = OUT / f"{name}.png"
        final.save(p, "PNG")
        saved.append((name, p, final.size))
        print(f"Saved {name}.png ({final.size[0]}x{final.size[1]})")

    # 1. GAME UI ICONS sheet (media_1797515410152_86ecf180.jpg)
    icons = Image.open(SRC / "media_1797515410152_86ecf180.jpg").convert("RGBA")
    # 5 Dice (y=70..171 cleanly above labels)
    emit("dice_normal",  icons.crop((182, 70, 286, 171)), 256, 256, pad=12)
    emit("dice_gold_v2", icons.crop((316, 70, 428, 171)), 256, 256, pad=12)
    emit("dice_rainbow_v2", icons.crop((450, 70, 570, 171)), 256, 256, pad=12)
    emit("dice_void",    icons.crop((590, 70, 708, 171)), 256, 256, pad=12, tol_seed=88.0, tol_grow=102.0, min_mag_excess=54.0)
    emit("dice_glitch",  icons.crop((732, 70, 848, 171)), 256, 256, pad=12, tol_seed=90.0, tol_grow=106.0, min_mag_excess=50.0)

    # 4 Mutation Shields (y=196..297 cleanly above labels)
    emit("mut_silver",  icons.crop((248, 196, 360, 297)), 256, 256, pad=12)
    emit("mut_gold",    icons.crop((386, 196, 498, 297)), 256, 256, pad=12)
    emit("mut_rainbow", icons.crop((524, 196, 638, 297)), 256, 256, pad=12)
    emit("mut_ruby",    icons.crop((662, 196, 775, 297)), 256, 256, pad=12)

    # 5 Trail Icons (y=323..421 cleanly above labels)
    emit("trail_leaf",   icons.crop((174, 323, 289, 421)), 256, 256, pad=12, tol_grow=155.0)
    emit("trail_sand",   icons.crop((314, 323, 432, 421)), 256, 256, pad=12, tol_seed=135.0, tol_grow=172.0, min_mag_excess=24.0)
    emit("trail_ice",    icons.crop((452, 323, 569, 421)), 256, 256, pad=12, tol_grow=150.0)
    emit("trail_cyber",  icons.crop((593, 323, 710, 421)), 256, 256, pad=12, tol_seed=130.0, tol_grow=170.0, min_mag_excess=26.0)
    emit("trail_cosmic", icons.crop((732, 323, 850, 421)), 256, 256, pad=12, tol_seed=96.0, tol_grow=116.0, min_mag_excess=46.0)

    # 2 Boost Chips (crop cleanly above bottom caption line at y=545)
    emit("badge_x2_money", icons.crop((384, 440, 498, 544)), 256, 256, pad=10)

    # 2. MODULAR PANEL FRAMES sheet (media_1797515409630_43d30f06.jpg)
    panels = Image.open(SRC / "media_1797515409630_43d30f06.jpg").convert("RGBA")
    emit("ribbon_good_value",  panels.crop((540, 250, 714, 296)), 320, 96, pad=4, keep_sparkles=False)
    emit("ribbon_great_value", panels.crop((540, 294, 714, 338)), 320, 96, pad=4, keep_sparkles=False)
    emit("ribbon_most_value",  panels.crop((540, 337, 714, 381)), 320, 96, pad=4, keep_sparkles=False)
    emit("btn_plus_green",     panels.crop((448, 251, 501, 302)), 128, 128, pad=8, keep_sparkles=False)

    # 3. 5 Active Biome Island Cards (media_1797515409740_c547f5c6.jpg)
    biomes = Image.open(SRC / "media_1797515409740_c547f5c6.jpg").convert("RGBA")
    emit("biome_card_meadow", biomes.crop((14, 27, 253, 281)), 256, 256, pad=6, keep_sparkles=False)
    emit("biome_card_desert", biomes.crop((266, 27, 505, 281)), 256, 256, pad=6, keep_sparkles=False)
    emit("biome_card_snow",   biomes.crop((519, 27, 757, 281)), 256, 256, pad=6, keep_sparkles=False)
    emit("biome_card_robot",  biomes.crop((519, 295, 757, 550)), 256, 256, pad=6, keep_sparkles=False)
    emit("biome_card_alien",  biomes.crop((771, 295, 1010, 550)), 256, 256, pad=6, keep_sparkles=False)

    # Contact sheet for Visual QA
    cols = 5
    rows = (len(saved) + cols - 1) // cols
    cell = 200
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (18, 22, 36, 255))
    draw = ImageDraw.Draw(sheet)
    for y in range(0, sheet.height, 20):
        for x in range(0, sheet.width, 20):
            if ((x // 20) + (y // 20)) % 2 == 0:
                draw.rectangle([x, y, x + 19, y + 19], fill=(28, 34, 54, 255))
    for i, (name, path, _) in enumerate(saved):
        r, c = divmod(i, cols)
        im = Image.open(path).convert("RGBA")
        thumb = crop_and_fit(im, cell - 20, cell - 38, pad=4)
        sheet.paste(thumb, (c * cell + 10, r * cell + 6), thumb)
        draw.rectangle([c * cell, (r + 1) * cell - 26, (c + 1) * cell - 1, (r + 1) * cell - 1], fill=(10, 12, 22, 230))
        draw.text((c * cell + 6, (r + 1) * cell - 20), name, fill=(255, 255, 255, 255))
    sheet_path = OUT / "_contact_sheet_v2.png"
    sheet.save(sheet_path, "PNG")
    print(f"Wrote contact sheet: {sheet_path} ({len(saved)} assets)")


if __name__ == "__main__":
    main()
