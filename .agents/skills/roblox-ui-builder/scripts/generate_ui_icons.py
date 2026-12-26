"""Generate supersampled transparent 2D PNG UI icons for Roblox using Python Pillow.

Usage:
    python generate_ui_icons.py --out assets/ui_icons --size 256
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter


def add_drop_shadow(fg: Image.Image, offset: tuple[int, int] = (0, 10), blur: int = 12, opacity: int = 130) -> Image.Image:
    alpha = fg.getchannel("A")
    shadow_alpha = alpha.point(lambda a: int(a * (opacity / 255.0)))
    shadow = Image.new("RGBA", fg.size, (10, 14, 24, 0))
    shadow.putalpha(shadow_alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=blur))

    canvas = Image.new("RGBA", fg.size, (0, 0, 0, 0))
    canvas.alpha_composite(shadow, dest=offset)
    canvas.alpha_composite(fg)
    return canvas


def render_supersampled(draw_fn, out_size: int) -> Image.Image:
    hi = out_size * 2
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")
    draw_fn(draw, hi)
    img = add_drop_shadow(img, offset=(0, max(4, hi // 48)), blur=max(4, hi // 40))
    return img.resize((out_size, out_size), Image.Resampling.LANCZOS)


def draw_sword(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (24, 30, 44, 255)
    blade_light = (228, 240, 255, 255)
    blade_shadow = (146, 174, 212, 255)
    gold = (245, 194, 66, 255)
    grip = (112, 66, 42, 255)
    w = max(4, s // 42)

    # Diagonal blade (upper-right to lower-left)
    tip = (s * 0.84, s * 0.16)
    base_l = (s * 0.30, s * 0.62)
    base_r = (s * 0.38, s * 0.70)
    mid_base = (s * 0.34, s * 0.66)
    shoulder_l = (s * 0.72, s * 0.20)
    shoulder_r = (s * 0.80, s * 0.28)

    draw.polygon([tip, shoulder_l, base_l, mid_base], fill=blade_light)
    draw.polygon([tip, mid_base, base_r, shoulder_r], fill=blade_shadow)
    draw.line([tip, shoulder_l, base_l, base_r, shoulder_r, tip], fill=outline, width=w, joint="curve")

    # Crossguard
    guard = [
        (s * 0.20, s * 0.56),
        (s * 0.26, s * 0.50),
        (s * 0.50, s * 0.74),
        (s * 0.44, s * 0.80),
    ]
    draw.polygon(guard, fill=gold, outline=outline, width=w)

    # Grip & pommel
    grip_poly = [
        (s * 0.26, s * 0.68),
        (s * 0.32, s * 0.74),
        (s * 0.22, s * 0.84),
        (s * 0.16, s * 0.78),
    ]
    draw.polygon(grip_poly, fill=grip, outline=outline, width=w)
    r = s * 0.055
    cx, cy = s * 0.17, s * 0.83
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=gold, outline=outline, width=w)


def draw_shield(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (22, 28, 42, 255)
    rim = (232, 190, 74, 255)
    left_fill = (68, 148, 240, 255)
    right_fill = (44, 102, 196, 255)
    w = max(4, s // 40)

    outer = [
        (s * 0.50, s * 0.12),
        (s * 0.84, s * 0.22),
        (s * 0.80, s * 0.58),
        (s * 0.50, s * 0.88),
        (s * 0.20, s * 0.58),
        (s * 0.16, s * 0.22),
    ]
    draw.polygon(outer, fill=rim, outline=outline, width=w)

    inner_l = [
        (s * 0.50, s * 0.19),
        (s * 0.50, s * 0.80),
        (s * 0.26, s * 0.55),
        (s * 0.23, s * 0.27),
    ]
    inner_r = [
        (s * 0.50, s * 0.19),
        (s * 0.77, s * 0.27),
        (s * 0.74, s * 0.55),
        (s * 0.50, s * 0.80),
    ]
    draw.polygon(inner_l, fill=left_fill)
    draw.polygon(inner_r, fill=right_fill)
    draw.line(outer + [outer[0]], fill=outline, width=w, joint="curve")


def draw_heart(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (58, 14, 26, 255)
    fill_red = (238, 62, 86, 255)
    shine = (255, 168, 182, 210)
    w = max(4, s // 40)

    pts = []
    for deg in range(0, 360, 4):
        t = math.radians(deg)
        x = 16 * (math.sin(t) ** 3)
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        px = s * 0.50 + (x / 18.0) * (s * 0.37)
        py = s * 0.46 - (y / 18.0) * (s * 0.37)
        pts.append((px, py))

    draw.polygon(pts, fill=fill_red)
    draw.line(pts + [pts[0]], fill=outline, width=w, joint="curve")
    draw.ellipse([s * 0.26, s * 0.26, s * 0.40, s * 0.38], fill=shine)


def draw_coin(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (68, 42, 10, 255)
    outer_gold = (250, 200, 52, 255)
    inner_gold = (224, 158, 28, 255)
    star_col = (255, 240, 165, 255)
    w = max(4, s // 40)

    draw.ellipse([s * 0.14, s * 0.14, s * 0.86, s * 0.86], fill=outer_gold, outline=outline, width=w)
    draw.ellipse([s * 0.22, s * 0.22, s * 0.78, s * 0.78], fill=inner_gold, outline=outline, width=max(2, w // 2))

    # 4-point emblem star
    star = []
    for i in range(8):
        angle = i * (math.pi / 4.0) - math.pi / 2.0
        rad = s * (0.20 if i % 2 == 0 else 0.08)
        star.append((s * 0.50 + math.cos(angle) * rad, s * 0.50 + math.sin(angle) * rad))
    draw.polygon(star, fill=star_col, outline=outline, width=max(2, w // 2))


def draw_dash(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (18, 40, 66, 255)
    cyan_bright = (115, 238, 255, 255)
    cyan_mid = (52, 182, 246, 255)
    w = max(4, s // 42)

    # Double forward chevron + speed lines
    chev1 = [
        (s * 0.46, s * 0.20),
        (s * 0.84, s * 0.50),
        (s * 0.46, s * 0.80),
        (s * 0.58, s * 0.50),
    ]
    chev2 = [
        (s * 0.22, s * 0.26),
        (s * 0.54, s * 0.50),
        (s * 0.22, s * 0.74),
        (s * 0.34, s * 0.50),
    ]
    draw.polygon(chev2, fill=cyan_mid, outline=outline, width=w)
    draw.polygon(chev1, fill=cyan_bright, outline=outline, width=w)

    # Speed streaks on the left
    for y_frac, x1 in ((0.35, 0.26), (0.50, 0.20), (0.65, 0.26)):
        y = s * y_frac
        draw.line([(s * 0.12, y), (s * x1, y)], fill=cyan_bright, width=max(6, s // 32))


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate supersampled transparent PNG UI icons for Roblox.")
    parser.add_argument("--out", type=Path, default=Path("assets/ui_icons"), help="Output directory")
    parser.add_argument("--size", type=int, default=256, help="Output icon size in pixels")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    icons = {
        "icon_sword.png": draw_sword,
        "icon_shield.png": draw_shield,
        "icon_heart.png": draw_heart,
        "icon_coin.png": draw_coin,
        "icon_dash.png": draw_dash,
    }
    for name, fn in icons.items():
        path = args.out / name
        img = render_supersampled(fn, args.size)
        img.save(path, format="PNG", optimize=True)
        print(f"Wrote {path} ({args.size}x{args.size} RGBA)")


if __name__ == "__main__":
    main()
