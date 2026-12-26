"""
Generate production-ready 1024x1024 transparent RGBA VFX textures + dark-studio
preview sheet for the Blade Hunt Mystery Monster Summoning Portal & Magic Circle pack.

Outputs to: assets/vfx/MysteryPortalPack/
  - VFX_Mystery_Circle_OuterRing_01.png   (1024x1024 RGBA, spins clockwise)
  - VFX_Mystery_Circle_InnerSigil_01.png  (1024x1024 RGBA, spins counter-clockwise)
  - VFX_Mystery_Circle_CoreCrest_01.png   (1024x1024 RGBA, pulses on awaken)
  - VFX_Mystery_Circle_Composite_01.png   (1024x1024 RGBA, all 3 layers combined)
  - VFX_Mystery_Portal_Vortex_01.png      (1024x1024 RGBA, swirling cosmic portal interior)
  - VFX_Mystery_Portal_RiftCrack_01.png   (1024x1024 RGBA, dimensional shatter overlay)
  - VFX_Mystery_Summon_Beam_01.png        (512x1024 RGBA, vertically tileable energy beam)
  - preview_01_2d_vfx_sheet.png           (2400x1360 dark-studio review board)
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT_DIR = Path("assets/vfx/MysteryPortalPack")
OUT_DIR.mkdir(parents=True, exist_ok=True)

# Palette matching Blade Hunt Mystery theme (MysteryVFX.luau)
COL_VOID = np.array([14, 8, 34], dtype=np.float32)
COL_INDIGO = np.array([58, 22, 136], dtype=np.float32)
COL_VIOLET = np.array([168, 82, 255], dtype=np.float32)
COL_MAGENTA = np.array([232, 96, 255], dtype=np.float32)
COL_CYAN = np.array([86, 244, 255], dtype=np.float32)
COL_GOLD = np.array([255, 214, 92], dtype=np.float32)
COL_WHITE = np.array([255, 252, 246], dtype=np.float32)


def add_glow(
    img_rgba: Image.Image,
    glow_color: tuple[int, int, int],
    radius: float,
    strength: float = 0.85,
) -> Image.Image:
    """Apply a crisp colored outer bloom to an RGBA linework image."""
    arr = np.asarray(img_rgba, dtype=np.float32) / 255.0
    alpha = arr[:, :, 3]
    mask = Image.fromarray((np.clip(alpha * 255.0, 0, 255)).astype(np.uint8), mode="L")
    blurred = mask.filter(ImageFilter.GaussianBlur(radius=radius))
    b_arr = np.asarray(blurred, dtype=np.float32) / 255.0

    gc = np.array(glow_color, dtype=np.float32) / 255.0
    glow_rgb = b_arr[:, :, None] * gc[None, None, :] * strength
    glow_a = np.clip(b_arr * strength, 0.0, 1.0)

    out_rgb = np.clip(glow_rgb + arr[:, :, :3] * arr[:, :, 3:4], 0.0, 1.0)
    out_a = np.clip(glow_a + arr[:, :, 3] * (1.0 - glow_a * 0.65), 0.0, 1.0)

    safe_a = np.where(out_a > 1e-4, out_a, 1.0)
    final_rgb = np.clip(out_rgb / safe_a[:, :, None], 0.0, 1.0)
    core_mix = np.clip(arr[:, :, 3:4] * 1.15, 0.0, 1.0)
    final_rgb = final_rgb * (1.0 - core_mix) + arr[:, :, :3] * core_mix

    out = np.zeros_like(arr)
    out[:, :, :3] = final_rgb
    out[:, :, 3] = out_a
    return Image.fromarray((np.clip(out * 255.0, 0, 255)).astype(np.uint8), mode="RGBA")


def draw_thick_circle(
    draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, width: int, color: tuple[int, int, int, int]
) -> None:
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=color, width=width)


def draw_polygon_ring(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    r: float,
    sides: int,
    rot_deg: float,
    width: int,
    color: tuple[int, int, int, int],
) -> None:
    pts = [
        (cx + r * math.cos(math.radians(rot_deg + i * 360.0 / sides)), cy + r * math.sin(math.radians(rot_deg + i * 360.0 / sides)))
        for i in range(sides)
    ]
    for i in range(sides):
        draw.line([pts[i], pts[(i + 1) % sides]], fill=color, width=width)


def draw_star_polygon(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    r: float,
    points: int,
    step: int,
    rot_deg: float,
    width: int,
    color: tuple[int, int, int, int],
) -> None:
    pts = [
        (cx + r * math.cos(math.radians(rot_deg + i * 360.0 / points)), cy + r * math.sin(math.radians(rot_deg + i * 360.0 / points)))
        for i in range(points)
    ]
    for i in range(points):
        draw.line([pts[i], pts[(i + step) % points]], fill=color, width=width)


def draw_diamond(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    angle_rad: float,
    fill: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] | None = None,
    width: int = 3,
) -> None:
    local = [(0, -ry), (rx, 0), (0, ry), (-rx, 0)]
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    pts = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in local]
    draw.polygon(pts, fill=fill)
    if outline:
        for i in range(4):
            draw.line([pts[i], pts[(i + 1) % 4]], fill=outline, width=width)


def draw_tapered_bolt(
    draw: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    w_start: float,
    w_end: float,
    color: tuple[int, int, int, int],
) -> None:
    """Draw a jagged energy bolt tapering smoothly from w_start to w_end."""
    n = len(pts) - 1
    for i in range(n):
        p0 = pts[i]
        p1 = pts[i + 1]
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        length = math.hypot(dx, dy)
        if length < 1e-4:
            continue
        nx, ny = -dy / length, dx / length
        r0 = 0.5 * (w_start + (w_end - w_start) * (i / n))
        r1 = 0.5 * (w_start + (w_end - w_start) * ((i + 1) / n))
        quad = [
            (p0[0] + nx * r0, p0[1] + ny * r0),
            (p1[0] + nx * r1, p1[1] + ny * r1),
            (p1[0] - nx * r1, p1[1] - ny * r1),
            (p0[0] - nx * r0, p0[1] - ny * r0),
        ]
        draw.polygon(quad, fill=color)


def draw_arcane_glyph(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    size: float,
    angle_rad: float,
    glyph_id: int,
    color: tuple[int, int, int, int],
    width: int,
) -> None:
    glyphs = [
        [((-0.45, -0.8), (0.45, -0.8)), ((0, -0.8), (0, 0.85)), ((-0.5, 0.1), (0.5, 0.1)), ((-0.35, 0.85), (0.35, 0.85))],
        [((0, -0.85), (0.55, 0.2)), ((0.55, 0.2), (-0.55, 0.2)), ((-0.55, 0.2), (0, -0.85)), ((0, 0.2), (0, 0.85))],
        [((-0.45, -0.75), (0.45, 0.75)), ((0.45, -0.75), (-0.45, 0.75)), ((0, -0.9), (0, 0.9))],
        [((-0.5, -0.8), (0.5, -0.8)), ((0.5, -0.8), (-0.5, 0.8)), ((-0.5, 0.8), (0.5, 0.8)), ((0, -0.8), (0, 0.8))],
        [((0, -0.85), (0.5, 0)), ((0.5, 0), (0, 0.85)), ((0, 0.85), (-0.5, 0)), ((-0.5, 0), (0, -0.85)), ((-0.55, 0), (0.55, 0))],
        [((-0.45, -0.85), (-0.45, 0.85)), ((0.45, -0.85), (0.45, 0.85)), ((-0.45, -0.2), (0.45, 0.25)), ((-0.45, 0.25), (0.45, -0.2))],
        [((0, -0.85), (0, 0.85)), ((-0.55, -0.35), (0, -0.85)), ((0.55, -0.35), (0, -0.85)), ((-0.45, 0.45), (0.45, 0.45))],
        [((-0.5, -0.7), (0, 0.0)), ((0, 0.0), (0.5, -0.7)), ((0, 0.0), (0, 0.85)), ((-0.4, 0.5), (0.4, 0.5))],
        [((-0.45, -0.8), (0.45, -0.8)), ((0.45, -0.8), (0.45, 0.15)), ((0.45, 0.15), (-0.45, 0.15)), ((-0.45, 0.15), (-0.45, 0.8)), ((-0.45, 0.8), (0.45, 0.8))],
        [((0, -0.85), (0.5, -0.2)), ((0.5, -0.2), (0, 0.35)), ((0, 0.35), (-0.5, -0.2)), ((-0.5, -0.2), (0, -0.85)), ((0, 0.35), (0, 0.9))],
        [((-0.5, -0.8), (0.5, 0.0)), ((0.5, 0.0), (-0.5, 0.8)), ((0.1, -0.8), (0.1, 0.8))],
        [((-0.5, 0.75), (0, -0.85)), ((0, -0.85), (0.5, 0.75)), ((-0.35, 0.2), (0.35, 0.2)), ((-0.55, -0.25), (0.55, -0.25))],
    ]
    strokes = glyphs[glyph_id % len(glyphs)]
    rot = angle_rad + math.pi / 2.0
    ca, sa = math.cos(rot), math.sin(rot)
    for (x1, y1), (x2, y2) in strokes:
        px1 = cx + (x1 * ca - y1 * sa) * size
        py1 = cy + (x1 * sa + y1 * ca) * size
        px2 = cx + (x2 * ca - y2 * sa) * size
        py2 = cy + (x2 * sa + y2 * ca) * size
        draw.line([(px1, py1), (px2, py2)], fill=color, width=width)


def build_outer_ring(size: int = 1024) -> Image.Image:
    """Layer 1: Outer arcane rune band, 12 medallions, zodiac tick scale & compass spikes (safe edge margin)."""
    ss = size * 2
    cx = cy = ss / 2.0
    s = 0.92  # Clean ~26px glow margin on every edge for Roblox UV safety
    img = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))

    gold = (255, 224, 128, 255)
    gold_soft = (245, 192, 86, 225)
    violet = (188, 108, 255, 255)
    cyan = (118, 248, 255, 255)
    white_gold = (255, 248, 220, 255)

    # Rich luminous violet arcane band
    band_img = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(band_img)
    draw_thick_circle(bdraw, cx, cy, 828 * s, int(134 * s), (124, 46, 224, 82))
    band_img = band_img.filter(ImageFilter.GaussianBlur(radius=14))
    img = Image.alpha_composite(img, band_img)
    draw = ImageDraw.Draw(img)

    draw_thick_circle(draw, cx, cy, 932 * s, 8, violet)
    draw_thick_circle(draw, cx, cy, 906 * s, 16, gold)
    draw_thick_circle(draw, cx, cy, 888 * s, 5, white_gold)
    draw_thick_circle(draw, cx, cy, 766 * s, 14, gold)
    draw_thick_circle(draw, cx, cy, 748 * s, 6, cyan)
    draw_thick_circle(draw, cx, cy, 720 * s, 4, violet)

    # 72 precision degree ticks
    for i in range(72):
        ang = math.radians(i * 5.0)
        is_major = (i % 6 == 0)
        is_mid = (i % 3 == 0)
        r0 = 908 * s
        r1 = (964 if is_major else (944 if is_mid else 926)) * s
        w = 8 if is_major else (5 if is_mid else 3)
        col = white_gold if is_major else (gold_soft if is_mid else violet)
        draw.line(
            [(cx + r0 * math.cos(ang), cy + r0 * math.sin(ang)), (cx + r1 * math.cos(ang), cy + r1 * math.sin(ang))],
            fill=col,
            width=w,
        )

    # 24 Arcane glyphs in main rune band
    for i in range(24):
        ang = math.radians(i * 15.0 + 7.5)
        gx = cx + 828 * s * math.cos(ang)
        gy = cy + 828 * s * math.sin(ang)
        col = cyan if i % 2 == 0 else white_gold
        draw_arcane_glyph(draw, gx, gy, 34.0 * s, ang, i, col, width=7)

    # 12 Cardinal & Zodiac Medallions
    for i in range(12):
        ang = math.radians(i * 30.0)
        is_cardinal = (i % 3 == 0)
        mx = cx + 906 * s * math.cos(ang)
        my = cy + 906 * s * math.sin(ang)
        if is_cardinal:
            draw_diamond(
                draw,
                cx + 954 * s * math.cos(ang),
                cy + 954 * s * math.sin(ang),
                27 * s,
                64 * s,
                ang + math.pi / 2,
                gold,
                white_gold,
                4,
            )
            draw_diamond(draw, mx, my, 42 * s, 42 * s, ang + math.pi / 4, (32, 14, 72, 240), gold, 8)
            draw_diamond(draw, mx, my, 21 * s, 21 * s, ang + math.pi / 4, cyan, white_gold, 4)
        else:
            draw_thick_circle(draw, mx, my, 27 * s, 7, gold)
            draw_diamond(draw, mx, my, 15 * s, 15 * s, ang + math.pi / 4, violet, white_gold, 3)

        p0 = (cx + 766 * s * math.cos(ang), cy + 766 * s * math.sin(ang))
        p1 = (cx + 888 * s * math.cos(ang), cy + 888 * s * math.sin(ang))
        draw.line([p0, p1], fill=gold_soft, width=5)

    # Scalloped celestial lace
    for i in range(16):
        a0 = math.radians(i * 22.5)
        a1 = math.radians((i + 1) * 22.5)
        am = 0.5 * (a0 + a1)
        p0 = (cx + 748 * s * math.cos(a0), cy + 748 * s * math.sin(a0))
        pm = (cx + 694 * s * math.cos(am), cy + 694 * s * math.sin(am))
        p1 = (cx + 748 * s * math.cos(a1), cy + 748 * s * math.sin(a1))
        draw.line([p0, pm, p1], fill=violet, width=6)
        draw_diamond(draw, pm[0], pm[1], 11 * s, 11 * s, am, cyan, white_gold, 2)

    img = img.resize((size, size), Image.Resampling.LANCZOS)
    img = add_glow(img, (176, 92, 255), radius=10.5, strength=0.88)
    img = add_glow(img, (255, 206, 96), radius=4.2, strength=0.55)
    return img


def build_inner_sigil(size: int = 1024) -> Image.Image:
    """Layer 2: Counter-rotating sacred octagram + hexagram geometry, crescent moons & inner runes."""
    ss = size * 2
    cx = cy = ss / 2.0
    s = 0.92
    img = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    cyan = (108, 246, 255, 255)
    cyan_soft = (92, 218, 255, 220)
    gold = (255, 218, 108, 255)
    violet = (182, 98, 255, 255)
    white = (248, 252, 255, 255)

    draw_thick_circle(draw, cx, cy, 678 * s, 11, cyan)
    draw_thick_circle(draw, cx, cy, 656 * s, 5, white)
    draw_thick_circle(draw, cx, cy, 468 * s, 9, gold)
    draw_thick_circle(draw, cx, cy, 448 * s, 4, violet)

    # Sacred Double-Square Octagram
    draw_polygon_ring(draw, cx, cy, 668 * s, 4, 0.0, 14, gold)
    draw_polygon_ring(draw, cx, cy, 668 * s, 4, 45.0, 14, cyan)
    draw_polygon_ring(draw, cx, cy, 654 * s, 4, 0.0, 5, white)
    draw_polygon_ring(draw, cx, cy, 654 * s, 4, 45.0, 5, white)

    # Secondary {8/3} star web
    draw_star_polygon(draw, cx, cy, 662 * s, 8, 3, 22.5, 8, violet)

    # Inscribed hexagram
    draw_polygon_ring(draw, cx, cy, 462 * s, 3, -90.0, 10, cyan)
    draw_polygon_ring(draw, cx, cy, 462 * s, 3, 90.0, 10, gold)

    for i in range(8):
        ang = math.radians(i * 45.0)
        vx = cx + 668 * s * math.cos(ang)
        vy = cy + 668 * s * math.sin(ang)
        draw_thick_circle(draw, vx, vy, 33 * s, 8, gold if i % 2 == 0 else cyan)
        draw_diamond(draw, vx, vy, 17 * s, 17 * s, ang, white, cyan, 3)

        mang = math.radians(i * 45.0 + 22.5)
        mx = cx + 566 * s * math.cos(mang)
        my = cy + 566 * s * math.sin(mang)
        r_moon = 35 * s
        moon_layer = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
        mdraw = ImageDraw.Draw(moon_layer)
        mcol = gold if i % 2 == 0 else cyan
        mdraw.ellipse([mx - r_moon, my - r_moon, mx + r_moon, my + r_moon], fill=mcol)
        ox = mx + 15 * s * math.cos(mang)
        oy = my + 15 * s * math.sin(mang)
        mdraw.ellipse([ox - r_moon * 0.88, oy - r_moon * 0.88, ox + r_moon * 0.88, oy + r_moon * 0.88], fill=(0, 0, 0, 0))
        img = Image.alpha_composite(img, moon_layer)
        draw = ImageDraw.Draw(img)

    for i in range(12):
        ang = math.radians(i * 30.0)
        gx = cx + 382 * s * math.cos(ang)
        gy = cy + 382 * s * math.sin(ang)
        draw_arcane_glyph(draw, gx, gy, 24.0 * s, ang, i + 5, cyan_soft, width=5)

    img = img.resize((size, size), Image.Resampling.LANCZOS)
    img = add_glow(img, (86, 232, 255), radius=10.0, strength=0.85)
    img = add_glow(img, (162, 84, 255), radius=17.0, strength=0.45)
    return img


def build_core_crest(size: int = 1024) -> Image.Image:
    """Layer 3: Central radiant Mystery celestial compass star + pulsing core energy."""
    ss = size * 2
    cx = cy = ss / 2.0
    s = 0.92

    y, x = np.mgrid[0:ss, 0:ss].astype(np.float32)
    dx = (x - cx) / (ss * 0.5)
    dy = (y - cy) / (ss * 0.5)
    r = np.sqrt(dx * dx + dy * dy) / s
    ang = np.arctan2(dy, dx)

    core_glow = np.exp(-((r / 0.24) ** 2.2)) * 0.88
    ring_glow = np.exp(-(((r - 0.30) / 0.045) ** 2)) * 0.68
    rays = (0.5 + 0.5 * np.cos(ang * 8.0)) ** 6 * np.exp(-((r / 0.38) ** 2.0)) * 0.58

    rgb = (
        core_glow[:, :, None] * COL_VIOLET
        + ring_glow[:, :, None] * COL_CYAN
        + rays[:, :, None] * COL_GOLD
        + np.exp(-((r / 0.09) ** 2))[:, :, None] * COL_WHITE
    )
    alpha = np.clip(core_glow + ring_glow + rays, 0.0, 1.0)
    base_arr = np.zeros((ss, ss, 4), dtype=np.uint8)
    base_arr[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    base_arr[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    img = Image.fromarray(base_arr, mode="RGBA")
    draw = ImageDraw.Draw(img)

    gold = (255, 224, 118, 255)
    cyan = (128, 248, 255, 255)
    white = (255, 254, 248, 255)

    draw_thick_circle(draw, cx, cy, 318 * s, 12, gold)
    draw_thick_circle(draw, cx, cy, 294 * s, 5, cyan)
    draw_thick_circle(draw, cx, cy, 174 * s, 8, white)

    for i in range(4):
        a = math.radians(i * 90.0)
        draw_diamond(draw, cx, cy, 35 * s, 326 * s, a, gold, white, 5)
    for i in range(4):
        a = math.radians(i * 90.0 + 45.0)
        draw_diamond(draw, cx, cy, 23 * s, 232 * s, a, cyan, white, 4)

    draw_diamond(draw, cx, cy, 76 * s, 76 * s, 0.0, (36, 14, 88, 242), gold, 9)
    draw_diamond(draw, cx, cy, 43 * s, 43 * s, math.pi / 4.0, cyan, white, 5)
    draw.ellipse([cx - 21 * s, cy - 21 * s, cx + 21 * s, cy + 21 * s], fill=white)

    img = img.resize((size, size), Image.Resampling.LANCZOS)
    img = add_glow(img, (255, 214, 96), radius=10.0, strength=0.78)
    return img


def build_portal_vortex(size: int = 1024) -> Image.Image:
    """Rich jewel-tone deep-space cosmic summoning portal vortex (transparent feathered edges)."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    u = (x + 0.5) / (size * 0.5) - 1.0
    v = (y + 0.5) / (size * 0.5) - 1.0
    r = np.sqrt(u * u + v * v)
    theta = np.arctan2(v, u)

    log_r = np.log(np.maximum(r, 0.025))
    spiral_a = np.cos(3.0 * theta + 7.4 * log_r + 1.8 * r)
    spiral_b = np.cos(6.0 * theta + 11.8 * log_r - 2.1 * r)
    spiral_c = np.cos(2.0 * theta + 4.5 * log_r + 0.65 * np.sin(theta * 4.0 + r * 6.0))

    arm_violet = np.clip((spiral_a * 0.5 + 0.5) ** 2.4, 0.0, 1.0)
    arm_cyan = np.clip((spiral_b * 0.5 + 0.5) ** 5.2, 0.0, 1.0)
    arm_gold = np.clip((spiral_c * 0.5 + 0.5) ** 7.8, 0.0, 1.0)

    outer_fade = np.clip((0.95 - r) / 0.23, 0.0, 1.0) ** 1.5
    event_horizon = np.clip((r - 0.14) / 0.22, 0.0, 1.0)
    horizon_rim = np.exp(-(((r - 0.215) / 0.062) ** 2))
    outer_corona = np.exp(-(((r - 0.78) / 0.105) ** 2))

    # Deterministic starfield dust
    rng = np.random.default_rng(710500)
    stars = np.zeros((size, size), dtype=np.float32)
    n_stars = 300
    sr = rng.uniform(0.18, 0.87, n_stars)
    sa = rng.uniform(0.0, math.tau, n_stars)
    sb = rng.uniform(0.65, 1.0, n_stars)
    for ri, ai, bi in zip(sr, sa, sb):
        px = int((ri * math.cos(ai) + 1.0) * size * 0.5)
        py = int((ri * math.sin(ai) + 1.0) * size * 0.5)
        if 3 <= px < size - 3 and 3 <= py < size - 3:
            stars[py - 1 : py + 2, px - 1 : px + 2] = np.maximum(stars[py - 1 : py + 2, px - 1 : px + 2], bi)
    stars_img = Image.fromarray((stars * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=1.3))
    stars = np.asarray(stars_img, dtype=np.float32) / 255.0

    # Deep saturated cosmic nebula body (no grey washout!)
    disc_base = np.clip((0.94 - r) / 0.16, 0.0, 1.0)
    void_fill = (1.0 - event_horizon) * 0.98
    indigo_bed = disc_base * event_horizon * 0.92

    rgb = (
        void_fill[:, :, None] * COL_VOID
        + indigo_bed[:, :, None] * (COL_INDIGO * 0.72 + COL_VOID * 0.28)
        + (arm_violet * outer_fade * event_horizon * 1.05)[:, :, None] * COL_VIOLET
        + (arm_cyan * outer_fade * event_horizon * 0.96)[:, :, None] * COL_CYAN
        + (arm_gold * outer_fade * event_horizon * 0.78)[:, :, None] * COL_GOLD
        + (horizon_rim * 0.92)[:, :, None] * (COL_CYAN * 0.58 + COL_MAGENTA * 0.42)
        + (outer_corona * (0.48 + 0.52 * arm_violet) * 0.75)[:, :, None] * COL_MAGENTA
        + (stars * outer_fade * 1.25)[:, :, None] * COL_WHITE
    )

    alpha = np.clip(
        disc_base * 0.94
        + arm_violet * outer_fade * 0.5
        + arm_cyan * outer_fade * 0.7
        + horizon_rim * 0.9
        + outer_corona * 0.6
        + stars * outer_fade,
        0.0,
        1.0,
    ) * np.clip((0.975 - r) / 0.085, 0.0, 1.0)

    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def build_rift_crack(size: int = 1024) -> Image.Image:
    """Dramatic tapered dimensional shatter fracture burst + central energy core."""
    ss = size * 2
    cx = cy = ss / 2.0

    # Radiant shatter burst core backdrop
    y, x = np.mgrid[0:ss, 0:ss].astype(np.float32)
    r = np.sqrt(((x - cx) / (ss * 0.5)) ** 2 + ((y - cy) / (ss * 0.5)) ** 2)
    core_flash = np.exp(-((r / 0.19) ** 2.0))
    shock_ring = np.exp(-(((r - 0.58) / 0.035) ** 2)) * 0.55

    rgb = (
        core_flash[:, :, None] * (COL_WHITE * 0.65 + COL_CYAN * 0.35)
        + np.exp(-((r / 0.34) ** 1.8))[:, :, None] * COL_VIOLET * 0.65
        + shock_ring[:, :, None] * COL_MAGENTA
    )
    alpha = np.clip(core_flash * 0.92 + np.exp(-((r / 0.34) ** 1.8)) * 0.45 + shock_ring, 0.0, 1.0)
    arr = np.zeros((ss, ss, 4), dtype=np.uint8)
    arr[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    arr[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    img = Image.fromarray(arr, mode="RGBA")
    draw = ImageDraw.Draw(img)

    rng = np.random.default_rng(71502)
    cyan = (112, 248, 255, 255)
    violet = (198, 108, 255, 255)
    gold = (255, 224, 118, 255)
    white = (255, 255, 255, 255)

    # 18 dramatic tapered dimensional shatter cracks radiating outward
    for i in range(18):
        base_ang = math.radians(i * 20.0 + rng.uniform(-5.5, 5.5))
        is_major = (i % 2 == 0)
        steps = 10 if is_major else 7
        r_start = rng.uniform(55, 115)
        r_end = rng.uniform(790, 910) if is_major else rng.uniform(490, 690)
        pts = []
        for st in range(steps + 1):
            frac = st / steps
            rr = r_start + (r_end - r_start) * frac
            jitter = rng.uniform(-0.085, 0.085) * math.sin(frac * math.pi)
            ang = base_ang + jitter
            pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
        col = cyan if i % 3 == 0 else (gold if i % 3 == 1 else violet)
        w0 = 26.0 if is_major else 15.0
        draw_tapered_bolt(draw, pts, w0, 2.0, col)
        draw_tapered_bolt(draw, pts, w0 * 0.45, 1.0, white)

        if is_major:
            for split_idx in (len(pts) // 3, (len(pts) * 2) // 3):
                mid = pts[split_idx]
                bang = base_ang + rng.choice([-1, 1]) * rng.uniform(0.32, 0.65)
                bpts = [mid]
                for k in range(1, 5):
                    br = 58 * k
                    bpts.append(
                        (
                            mid[0] + br * math.cos(bang + rng.uniform(-0.18, 0.18)),
                            mid[1] + br * math.sin(bang + rng.uniform(-0.18, 0.18)),
                        )
                    )
                draw_tapered_bolt(draw, bpts, 11.0, 1.5, violet)
                draw_tapered_bolt(draw, bpts, 4.5, 0.8, white)

    # Shattered polygonal glass-ring fracture
    ring_pts = []
    for i in range(36):
        a = math.radians(i * 10.0)
        rr = 585 + rng.uniform(-46, 46)
        ring_pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    ring_pts.append(ring_pts[0])
    draw.line(ring_pts, fill=cyan, width=10)
    draw.line(ring_pts, fill=white, width=4)

    img = img.resize((size, size), Image.Resampling.LANCZOS)
    img = add_glow(img, (162, 86, 255), radius=13.0, strength=0.92)
    img = add_glow(img, (92, 244, 255), radius=5.5, strength=0.68)
    return img


def build_summon_beam(width: int = 512, height: int = 1024) -> Image.Image:
    """Vertically tileable arcane summoning energy pillar texture for Roblox Beam."""
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    nx = (x + 0.5) / (width * 0.5) - 1.0
    ny = y / height

    core = np.exp(-((nx / 0.24) ** 2))
    outer = np.exp(-((nx / 0.68) ** 2)) * 0.58

    strand1_x = 0.36 * np.sin(ny * math.tau * 2.0)
    strand2_x = -0.36 * np.sin(ny * math.tau * 2.0 + 1.05)
    strand3_x = 0.22 * np.cos(ny * math.tau * 3.0)

    s1 = np.exp(-(((nx - strand1_x) / 0.085) ** 2))
    s2 = np.exp(-(((nx - strand2_x) / 0.085) ** 2))
    s3 = np.exp(-(((nx - strand3_x) / 0.065) ** 2))

    wave = 0.72 + 0.28 * np.sin(ny * math.tau * 4.0 + nx * 3.5)
    edge_fade = np.clip((0.95 - np.abs(nx)) / 0.22, 0.0, 1.0)

    rgb = (
        (outer * wave)[:, :, None] * COL_VIOLET
        + (core * 0.85)[:, :, None] * (COL_CYAN * 0.45 + COL_WHITE * 0.55)
        + (s1 * 0.95)[:, :, None] * COL_CYAN
        + (s2 * 0.90)[:, :, None] * COL_GOLD
        + (s3 * 0.78)[:, :, None] * COL_MAGENTA
    )
    alpha = np.clip((outer * 0.72 + core * 0.92 + s1 * 0.8 + s2 * 0.75 + s3 * 0.62) * edge_fade, 0.0, 1.0)

    out = np.zeros((height, width, 4), dtype=np.uint8)
    out[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    img = Image.fromarray(out, mode="RGBA")

    draw = ImageDraw.Draw(img)
    rng = np.random.default_rng(71999)
    for _ in range(44):
        sx = width * 0.5 + rng.uniform(-width * 0.34, width * 0.34)
        sy = rng.uniform(24, height - 24)
        sr = rng.uniform(3.0, 8.5)
        col = (255, 240, 180, 235) if rng.random() > 0.45 else (160, 252, 255, 235)
        draw_diamond(draw, sx, sy, sr * 0.6, sr * 2.2, 0.0, col)

    return img


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for p in (
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/segoeui.ttf",
    ):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def build_contact_sheet(textures: dict[str, Image.Image]) -> Image.Image:
    """Create a dark cosmic studio review sheet showing all 7 transparent VFX textures."""
    W, H = 2280, 1340
    bg = Image.new("RGBA", (W, H), (11, 9, 26, 255))
    draw = ImageDraw.Draw(bg)

    # Subtle radial cosmic glow in backdrop
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dist = np.sqrt(((xx - W * 0.5) / (W * 0.55)) ** 2 + ((yy - H * 0.45) / (H * 0.65)) ** 2)
    glow = np.clip(1.0 - dist, 0.0, 1.0) ** 2.2
    bg_arr = np.asarray(bg, dtype=np.float32)
    bg_arr[:, :, 0] += glow * 26.0
    bg_arr[:, :, 1] += glow * 14.0
    bg_arr[:, :, 2] += glow * 52.0
    bg = Image.fromarray(np.clip(bg_arr, 0, 255).astype(np.uint8), mode="RGBA")
    draw = ImageDraw.Draw(bg)

    f_title = load_font(38)
    f_sub = load_font(20)
    f_card = load_font(22)
    f_meta = load_font(17)

    draw.text((48, 28), "BLADE HUNT  •  MYSTERY SUMMONING 2D VFX PACK (1024x1024 RGBA)", fill=(255, 224, 128, 255), font=f_title)
    draw.text(
        (48, 78),
        "Modular counter-rotating Magic Circle layers + Cosmic Portal Vortex + Shatter Overlay + Tileable Beam  (shown over dark studio grid)",
        fill=(182, 198, 235, 255),
        font=f_sub,
    )

    cards = [
        ("VFX_Mystery_Circle_Composite_01.png", "1. Full Magic Circle (Composite)", "1024x1024 RGBA • Single-draw mobile/preview", (48, 134, 510, 560)),
        ("VFX_Mystery_Circle_OuterRing_01.png", "2. Layer A: Outer Rune Ring", "Spins Clockwise (+18°/s)", (586, 134, 510, 560)),
        ("VFX_Mystery_Circle_InnerSigil_01.png", "3. Layer B: Inner Sacred Sigil", "Spins Counter-Clockwise (-28°/s)", (1124, 134, 510, 560)),
        ("VFX_Mystery_Circle_CoreCrest_01.png", "4. Layer C: Core Star Crest", "Pulses on Coil -> AwakenRoar", (1662, 134, 570, 560)),
        ("VFX_Mystery_Portal_Vortex_01.png", "5. Cosmic Portal Vortex Core", "1024x1024 RGBA • Spins inside Portal Ring", (48, 728, 710, 568)),
        ("VFX_Mystery_Portal_RiftCrack_01.png", "6. Dimensional Shatter Overlay", "1024x1024 RGBA • RiftOpen / Awaken Burst", (790, 728, 710, 568)),
        ("VFX_Mystery_Summon_Beam_01.png", "7. Arcane Summoning Beam", "512x1024 RGBA • Tileable Roblox Beam", (1532, 728, 700, 568)),
    ]

    for fname, title, desc, (x, y, cw, ch) in cards:
        # Card panel
        draw.rounded_rectangle([x, y, x + cw, y + ch], radius=16, fill=(18, 15, 38, 245), outline=(104, 72, 178, 255), width=2)
        # Checkerboard subtle studio grid inside viewport area
        vx0, vy0 = x + 16, y + 16
        vw, vh = cw - 32, ch - 96
        draw.rounded_rectangle([vx0, vy0, vx0 + vw, vy0 + vh], radius=10, fill=(10, 8, 22, 255), outline=(54, 42, 96, 255), width=1)

        tex = textures[fname]
        scale = min((vw - 24) / tex.width, (vh - 24) / tex.height)
        nw, nh = max(1, int(tex.width * scale)), max(1, int(tex.height * scale))
        resized = tex.resize((nw, nh), Image.Resampling.LANCZOS)
        px = vx0 + (vw - nw) // 2
        py = vy0 + (vh - nh) // 2
        bg.alpha_composite(resized, (px, py))

        draw = ImageDraw.Draw(bg)
        draw.text((x + 20, y + ch - 68), title, fill=(255, 246, 226, 255), font=f_card)
        draw.text((x + 20, y + ch - 38), desc, fill=(142, 228, 255, 255), font=f_meta)

    return bg.convert("RGB")


def main() -> None:
    print("Generating polished Mystery Magic Circle & Portal 2D VFX Pack...")
    outer = build_outer_ring(1024)
    inner = build_inner_sigil(1024)
    core = build_core_crest(1024)

    composite = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    composite = Image.alpha_composite(composite, outer)
    composite = Image.alpha_composite(composite, inner)
    composite = Image.alpha_composite(composite, core)

    vortex = build_portal_vortex(1024)
    rift_crack = build_rift_crack(1024)
    beam = build_summon_beam(512, 1024)

    outputs = {
        "VFX_Mystery_Circle_OuterRing_01.png": outer,
        "VFX_Mystery_Circle_InnerSigil_01.png": inner,
        "VFX_Mystery_Circle_CoreCrest_01.png": core,
        "VFX_Mystery_Circle_Composite_01.png": composite,
        "VFX_Mystery_Portal_Vortex_01.png": vortex,
        "VFX_Mystery_Portal_RiftCrack_01.png": rift_crack,
        "VFX_Mystery_Summon_Beam_01.png": beam,
    }
    for fname, im in outputs.items():
        path = OUT_DIR / fname
        im.save(path, "PNG")
        print(f"  Saved {path} ({im.size[0]}x{im.size[1]}, {im.mode})")

    sheet = build_contact_sheet(outputs)
    sheet_path = OUT_DIR / "preview_01_2d_vfx_sheet.png"
    sheet.save(sheet_path, "PNG")
    print(f"  Saved contact sheet: {sheet_path} ({sheet.size[0]}x{sheet.size[1]})")


if __name__ == "__main__":
    main()
