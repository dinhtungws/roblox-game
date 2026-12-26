"""Generate transparent RGBA PNG VFX textures for Roblox Trail, Beam, and ParticleEmitter.

All textures are authored in pure white (255, 255, 255) with smooth alpha falloff
so Roblox ColorSequence can tint them cleanly into any elemental palette.
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path
from PIL import Image, ImageFilter


def clamp01(value: float) -> float:
    return 0.0 if value < 0.0 else (1.0 if value > 1.0 else value)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if edge0 == edge1:
        return 0.0
    t = clamp01((x - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


def make_soft_glow(size: int) -> Image.Image:
    """Radial energy orb / flare with bright core and soft zero-edge falloff."""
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
            alpha = clamp01((core + halo) * edge_fade)
            px[x, y] = (255, 255, 255, int(alpha * 255))
    return img


def make_spark_streak(size: int) -> Image.Image:
    """Stretched diamond spark aligned along Y for VelocityParallel emitters."""
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    for y in range(size):
        ny = (y - half) / half
        for x in range(size):
            nx = (x - half) / half
            # Pinch width dramatically along X while extending along Y
            dist = math.hypot(nx * 5.2, ny * 1.15)
            if dist >= 1.0:
                continue
            intensity = ((1.0 - dist) ** 2.2) * (1.0 - smoothstep(0.82, 0.96, abs(ny)))
            px[x, y] = (255, 255, 255, int(clamp01(intensity) * 255))
    return img


def make_shockwave_ring(size: int) -> Image.Image:
    """Crisp expanding impact ring with soft inner trail for VelocityPerpendicular."""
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
            outer_rim = math.exp(-(((r - 0.78) / 0.065) ** 2))
            inner_tail = smoothstep(0.32, 0.78, r) * (1.0 - smoothstep(0.78, 0.90, r)) * 0.45
            edge_fade = 1.0 - smoothstep(0.84, 0.94, r)
            alpha = clamp01((outer_rim + inner_tail) * edge_fade)
            px[x, y] = (255, 255, 255, int(alpha * 255))
    return img


def make_slash_arc(size: int) -> Image.Image:
    """Crescent sword-ki slash arc with sharp outer edge and feathered inner wake."""
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    half = (size - 1) / 2.0
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r < 0.30 or r > 0.94:
                continue
            angle = math.atan2(dy, dx)  # -pi..pi, 0 is +X
            # Arc spans roughly -115 deg to +115 deg around +X
            span = math.radians(115.0)
            if abs(angle) > span:
                continue
            taper = math.cos((angle / span) * (math.pi / 2.0)) ** 1.3
            outer_r = 0.86
            thickness = 0.34 * taper + 0.02
            inner_r = outer_r - thickness
            if r < inner_r - 0.05 or r > outer_r + 0.04:
                continue
            outer_cut = 1.0 - smoothstep(outer_r - 0.025, outer_r + 0.035, r)
            inner_fade = smoothstep(inner_r, outer_r - 0.04, r) ** 1.6
            # Subtle streaked energy fibers along radius
            fiber = 0.78 + 0.22 * math.sin(r * 46.0 + angle * 4.0)
            bright_edge = math.exp(-(((r - (outer_r - 0.03)) / 0.035) ** 2)) * 0.55
            alpha = clamp01((inner_fade * fiber + bright_edge) * outer_cut * taper)
            px[x, y] = (255, 255, 255, int(alpha * 255))
    return img.filter(ImageFilter.GaussianBlur(radius=max(0.6, size / 512.0)))


def make_trail_ribbon(size: int) -> Image.Image:
    """Horizontally seamless ribbon texture for Trail and Beam with wispy energy streaks."""
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    px = img.load()
    for y in range(size):
        ny = (y / (size - 1)) * 2.0 - 1.0  # -1..1 across ribbon width
        edge_mask = (1.0 - smoothstep(0.55, 0.94, abs(ny))) * (0.35 + 0.65 * math.exp(-((ny / 0.42) ** 2)))
        for x in range(size):
            u = x / size  # 0..1 periodic in X
            wave1 = 0.5 + 0.5 * math.sin(2.0 * math.pi * (u * 2.0) + ny * 3.5)
            wave2 = 0.5 + 0.5 * math.sin(2.0 * math.pi * (u * 5.0) - ny * 6.0)
            streak = 0.55 + 0.30 * wave1 + 0.15 * wave2
            alpha = clamp01(edge_mask * streak)
            px[x, y] = (255, 255, 255, int(alpha * 255))
    return img


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Roblox transparent PNG VFX textures.")
    parser.add_argument("--out", type=Path, default=Path("assets/vfx_textures"), help="Output directory")
    parser.add_argument("--size", type=int, default=512, help="Square texture resolution (e.g. 256 or 512)")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    generators = {
        "soft_glow.png": make_soft_glow,
        "spark_streak.png": make_spark_streak,
        "shockwave_ring.png": make_shockwave_ring,
        "slash_arc.png": make_slash_arc,
        "trail_ribbon.png": make_trail_ribbon,
    }

    for filename, fn in generators.items():
        path = args.out / filename
        img = fn(args.size)
        img.save(path, format="PNG", optimize=True)
        print(f"Wrote {path} ({args.size}x{args.size} RGBA)")


if __name__ == "__main__":
    main()
