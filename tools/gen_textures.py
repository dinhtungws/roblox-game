"""Generate transparent RGBA PNG VFX textures and 2D UI/Sword icons for Blade Hunt: Animals.

Outputs:
  assets/textures/vfx/*.png   (512x512 RGBA white-on-transparent for ColorSequence tinting)
  assets/textures/icons/*.png (256x256 RGBA supersampled icons matching Swords.luau IDs)

Usage:
    python tools/gen_textures.py
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter


PROJECT_ROOT = Path(__file__).resolve().parents[1]
VFX_DIR = PROJECT_ROOT / "assets" / "textures" / "vfx"
ICON_DIR = PROJECT_ROOT / "assets" / "textures" / "icons"


def clamp01(value: float) -> float:
    return 0.0 if value < 0.0 else (1.0 if value > 1.0 else value)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if edge0 == edge1:
        return 0.0
    t = clamp01((x - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


# =============================================================================
# 1. VFX Textures (512x512 RGBA, pure white + alpha falloff)
# =============================================================================

def gen_soft_glow(size: int = 512) -> Image.Image:
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r >= 0.94:
                continue
            core = math.exp(-((r / 0.28) ** 2))
            halo = math.exp(-((r / 0.62) ** 2)) * 0.55
            edge_fade = 1.0 - smoothstep(0.75, 0.94, r)
            px[x, y] = (255, 255, 255, int(clamp01((core + halo) * edge_fade) * 255))
    return img


def gen_spark_streak(size: int = 512) -> Image.Image:
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    for y in range(size):
        ny = (y - half) / half
        for x in range(size):
            nx = (x - half) / half
            dist = math.hypot(nx * 5.2, ny * 1.15)
            if dist >= 1.0:
                continue
            val = ((1.0 - dist) ** 2.2) * (1.0 - smoothstep(0.82, 0.96, abs(ny)))
            px[x, y] = (255, 255, 255, int(clamp01(val) * 255))
    return img


def gen_shockwave_ring(size: int = 512) -> Image.Image:
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r < 0.25 or r > 0.94:
                continue
            rim = math.exp(-(((r - 0.78) / 0.065) ** 2))
            tail = smoothstep(0.32, 0.78, r) * (1.0 - smoothstep(0.78, 0.90, r)) * 0.45
            edge = 1.0 - smoothstep(0.84, 0.94, r)
            px[x, y] = (255, 255, 255, int(clamp01((rim + tail) * edge) * 255))
    return img


def gen_slash_arc(size: int = 512) -> Image.Image:
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    span = math.radians(115.0)
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r < 0.30 or r > 0.94:
                continue
            angle = math.atan2(dy, dx)
            if abs(angle) > span:
                continue
            taper = math.cos((angle / span) * (math.pi / 2.0)) ** 1.3
            outer_r = 0.86
            inner_r = outer_r - (0.34 * taper + 0.02)
            if r < inner_r - 0.05 or r > outer_r + 0.04:
                continue
            outer_cut = 1.0 - smoothstep(outer_r - 0.025, outer_r + 0.035, r)
            inner_fade = smoothstep(inner_r, outer_r - 0.04, r) ** 1.6
            fiber = 0.78 + 0.22 * math.sin(r * 46.0 + angle * 4.0)
            bright = math.exp(-(((r - (outer_r - 0.03)) / 0.035) ** 2)) * 0.55
            px[x, y] = (255, 255, 255, int(clamp01((inner_fade * fiber + bright) * outer_cut * taper) * 255))
    return img.filter(ImageFilter.GaussianBlur(radius=1.0))


def gen_trail_ribbon(size: int = 512) -> Image.Image:
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    for y in range(size):
        ny = (y / (size - 1)) * 2.0 - 1.0
        edge_mask = (1.0 - smoothstep(0.55, 0.94, abs(ny))) * (0.35 + 0.65 * math.exp(-((ny / 0.42) ** 2)))
        for x in range(size):
            u = x / size
            w1 = 0.5 + 0.5 * math.sin(2.0 * math.pi * (u * 2.0) + ny * 3.5)
            w2 = 0.5 + 0.5 * math.sin(2.0 * math.pi * (u * 5.0) - ny * 6.0)
            alpha = clamp01(edge_mask * (0.55 + 0.30 * w1 + 0.15 * w2))
            px[x, y] = (255, 255, 255, int(alpha * 255))
    return img


# =============================================================================
# 2. 2D Icons (256x256 RGBA supersampled)
# =============================================================================

def add_shadow(fg: Image.Image) -> Image.Image:
    s = fg.size[0]
    alpha = fg.getchannel("A").point(lambda a: int(a * 0.52))
    shadow = Image.new("RGBA", fg.size, (10, 14, 24, 0))
    shadow.putalpha(alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=max(4, s // 42)))
    canvas = Image.new("RGBA", fg.size, (0, 0, 0, 0))
    canvas.alpha_composite(shadow, dest=(0, max(4, s // 48)))
    canvas.alpha_composite(fg)
    return canvas


def supersample(draw_fn, out_size: int = 256) -> Image.Image:
    hi = out_size * 2
    img = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img, "RGBA")
    draw_fn(draw, hi)
    return add_shadow(img).resize((out_size, out_size), Image.Resampling.LANCZOS)


def make_sword_icon_fn(blade_rgb: tuple[int, int, int], accent_rgb: tuple[int, int, int], wide: bool = False):
    def draw_fn(draw: ImageDraw.ImageDraw, s: int) -> None:
        outline = (15, 23, 42, 255)
        w = max(5, s // 42)
        dark = tuple(max(0, int(c * 0.68)) for c in blade_rgb) + (255,)
        light = (*blade_rgb, 255)
        accent = (*accent_rgb, 255)
        spread = 0.075 if wide else 0.042

        tip = (s * 0.86, s * 0.14)
        base_mid = (s * 0.34, s * 0.66)
        base_l = (s * (0.34 - spread), s * (0.66 - spread))
        base_r = (s * (0.34 + spread), s * (0.66 + spread))
        sh_l = (s * (0.76 - spread), s * (0.24 - spread))
        sh_r = (s * (0.76 + spread), s * (0.24 + spread))

        draw.polygon([tip, sh_l, base_l, base_mid], fill=light)
        draw.polygon([tip, base_mid, base_r, sh_r], fill=dark)
        draw.line([tip, sh_l, base_l, base_r, sh_r, tip], fill=outline, width=w, joint="curve")

        guard = [(s * 0.18, s * 0.54), (s * 0.25, s * 0.47), (s * 0.53, s * 0.75), (s * 0.46, s * 0.82)]
        draw.polygon(guard, fill=accent, outline=outline, width=w)
        grip = [(s * 0.25, s * 0.67), (s * 0.33, s * 0.75), (s * 0.21, s * 0.87), (s * 0.13, s * 0.79)]
        draw.polygon(grip, fill=(48, 36, 30, 255), outline=outline, width=w)
        r = s * 0.055
        draw.ellipse([s * 0.15 - r, s * 0.85 - r, s * 0.15 + r, s * 0.85 + r], fill=accent, outline=outline, width=w)
    return draw_fn


def draw_coin(draw: ImageDraw.ImageDraw, s: int) -> None:
    w = max(5, s // 40)
    outline = (66, 32, 6, 255)
    draw.ellipse([s * 0.14, s * 0.14, s * 0.86, s * 0.86], fill=(250, 204, 21, 255), outline=outline, width=w)
    draw.ellipse([s * 0.23, s * 0.23, s * 0.77, s * 0.77], fill=(217, 152, 16, 255), outline=outline, width=max(2, w // 2))
    star = []
    for i in range(8):
        ang = i * math.pi / 4.0 - math.pi / 2.0
        rad = s * (0.20 if i % 2 == 0 else 0.08)
        star.append((s * 0.5 + math.cos(ang) * rad, s * 0.5 + math.sin(ang) * rad))
    draw.polygon(star, fill=(254, 240, 138, 255), outline=outline, width=max(2, w // 2))


def draw_crosshair(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (15, 23, 42, 255)
    cyan = (56, 189, 248, 255)
    w = max(8, s // 26)
    draw.ellipse([s * 0.18, s * 0.18, s * 0.82, s * 0.82], outline=outline, width=w + 8)
    draw.ellipse([s * 0.18, s * 0.18, s * 0.82, s * 0.82], outline=cyan, width=w)
    for seg in ([(s * 0.5, s * 0.08), (s * 0.5, s * 0.34)], [(s * 0.5, s * 0.66), (s * 0.5, s * 0.92)], [(s * 0.08, s * 0.5), (s * 0.34, s * 0.5)], [(s * 0.66, s * 0.5), (s * 0.92, s * 0.5)]):
        draw.line(seg, fill=outline, width=w + 8)
        draw.line(seg, fill=(248, 250, 252, 255), width=w)
    r = s * 0.045
    draw.ellipse([s * 0.5 - r, s * 0.5 - r, s * 0.5 + r, s * 0.5 + r], fill=(250, 204, 21, 255), outline=outline, width=4)


def draw_shop(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (15, 23, 42, 255)
    w = max(5, s // 40)
    draw.rounded_rectangle([s * 0.18, s * 0.34, s * 0.82, s * 0.86], radius=s * 0.08, fill=(34, 197, 94, 255), outline=outline, width=w)
    draw.arc([s * 0.32, s * 0.14, s * 0.68, s * 0.52], start=180, end=360, fill=outline, width=w + 8)
    draw.arc([s * 0.32, s * 0.14, s * 0.68, s * 0.52], start=180, end=360, fill=(250, 204, 21, 255), width=w)


def draw_index(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (15, 23, 42, 255)
    w = max(5, s // 40)
    draw.rounded_rectangle([s * 0.20, s * 0.14, s * 0.80, s * 0.86], radius=s * 0.07, fill=(56, 189, 248, 255), outline=outline, width=w)
    draw.rectangle([s * 0.20, s * 0.14, s * 0.32, s * 0.86], fill=(14, 116, 144, 255), outline=outline, width=w)
    draw.ellipse([s * 0.44, s * 0.34, s * 0.68, s * 0.58], fill=(250, 204, 21, 255), outline=outline, width=w)
    draw.line([(s * 0.40, s * 0.70), (s * 0.72, s * 0.70)], fill=(248, 250, 252, 255), width=w)


def draw_slash_icon(draw: ImageDraw.ImageDraw, s: int) -> None:
    outline = (15, 23, 42, 255)
    w = max(5, s // 40)
    arc = [(s * 0.14, s * 0.72), (s * 0.36, s * 0.28), (s * 0.86, s * 0.16), (s * 0.56, s * 0.54), (s * 0.24, s * 0.84)]
    draw.polygon(arc, fill=(250, 204, 21, 255), outline=outline, width=w)
    inner = [(s * 0.24, s * 0.68), (s * 0.44, s * 0.38), (s * 0.78, s * 0.24), (s * 0.52, s * 0.50)]
    draw.polygon(inner, fill=(255, 255, 255, 230))


SWORD_ICON_SPECS = {
    "wooden_katana": ((186, 138, 86), (115, 76, 44), False),
    "iron_kunai_blade": ((178, 190, 204), (82, 96, 114), False),
    "wind_katana": ((142, 240, 214), (34, 166, 146), False),
    "sunstone_cleaver": ((244, 140, 42), (154, 46, 20), True),
    "twin_fang_blades": ((192, 132, 252), (91, 33, 182), False),
    "crimson_demon_blade": ((225, 38, 62), (72, 18, 30), False),
    "frost_greatsword": ((125, 224, 255), (30, 96, 168), True),
    "thunder_odachi": ((251, 212, 64), (56, 189, 248), False),
    "void_rift_katana": ((139, 92, 246), (196, 132, 252), False),
    "celestial_rail_blade": ((251, 113, 133), (45, 212, 191), True),
}


def main() -> None:
    VFX_DIR.mkdir(parents=True, exist_ok=True)
    ICON_DIR.mkdir(parents=True, exist_ok=True)

    vfx_map = {
        "soft_glow.png": gen_soft_glow,
        "slash_arc.png": gen_slash_arc,
        "spark_streak.png": gen_spark_streak,
        "shockwave_ring.png": gen_shockwave_ring,
        "trail_ribbon.png": gen_trail_ribbon,
    }
    for name, fn in vfx_map.items():
        path = VFX_DIR / name
        fn(512).save(path, format="PNG", optimize=True)
        print(f"VFX  -> {path.relative_to(PROJECT_ROOT)}")

    ui_icons = {
        "icon_coin.png": draw_coin,
        "icon_crosshair.png": draw_crosshair,
        "icon_shop.png": draw_shop,
        "icon_index.png": draw_index,
        "icon_slash.png": draw_slash_icon,
    }
    for name, fn in ui_icons.items():
        path = ICON_DIR / name
        supersample(fn, 256).save(path, format="PNG", optimize=True)
        print(f"ICON -> {path.relative_to(PROJECT_ROOT)}")

    for sword_id, (blade_rgb, accent_rgb, wide) in SWORD_ICON_SPECS.items():
        path = ICON_DIR / f"{sword_id}.png"
        supersample(make_sword_icon_fn(blade_rgb, accent_rgb, wide), 256).save(path, format="PNG", optimize=True)
        print(f"ICON -> {path.relative_to(PROJECT_ROOT)}")


if __name__ == "__main__":
    main()
