"""Compose clean visual reference sheets for the approved Sky Portal + Altar Ring combo (for User & Codex)."""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

VFX_DIR = Path("assets/vfx/MysteryPortalPack")
RAW_DIR = VFX_DIR / "_ref_renders"


def load_font(size: int):
    for p in ("C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def main() -> None:
    # 1. Copy clean full-res hero key art directly to top-level pack folder
    hero_src = RAW_DIR / "hero_1920x1080.png"
    hero_out = VFX_DIR / "Mystery_SkyPortal_AltarRing_Hero.png"
    Image.open(hero_src).save(hero_out, "PNG")
    print(f"Saved clean hero image: {hero_out}")

    # 2. Build 4-Panel Cutscene & Spec Reference Sheet for Codex (2320x1640)
    p1 = Image.open(RAW_DIR / "phase1_rift_open.png").convert("RGB")
    p2 = Image.open(RAW_DIR / "phase2_descent_ground.png").convert("RGB")
    p3 = Image.open(RAW_DIR / "phase3_awaken_shatter.png").convert("RGB")
    p4 = Image.open(RAW_DIR / "ortho_front_spec.png").convert("RGB")

    pw, ph = p1.size  # 1100x680
    pad = 28
    header_h = 108
    row_label_h = 44
    spec_bar_h = 112
    W = pad * 3 + pw * 2
    H = header_h + ph * 2 + row_label_h * 2 + pad * 2 + spec_bar_h

    board = Image.new("RGB", (W, H), (11, 9, 26))
    draw = ImageDraw.Draw(board)
    f_t = load_font(34)
    f_s = load_font(19)
    f_p = load_font(21)
    f_sm = load_font(17)

    draw.text((pad, 20), "BLADE HUNT  •  MYSTERY SUMMONING REFERENCE (SKY PORTAL + ALTAR RING)", fill=(255, 224, 128), font=f_t)
    draw.text(
        (pad, 64),
        "Approved Visual Direction for Codex Build  •  Overhead Astrolabe Sky Portal (+18 studs) + Ground 3D Altar Ring & 3-Layer Magic Circle",
        fill=(182, 204, 240),
        font=f_s,
    )

    grid = [
        (p1, "1. Act 1 — RiftOpen (Sky Portal opens at +18 studs + Rift Crack + Spinning Gyro Rings)", pad, header_h),
        (p2, "2. Act 2 — PortalDescent (Ground Altar Ring + 3-Layer Counter-Rotating Magic Circle + Energy Beam)", pad * 2 + pw, header_h),
        (p3, "3. Act 4 — AwakenRoar (Dimensional Shatter Burst + Hovering Rune Halo + Monster Reveal)", pad, header_h + ph + row_label_h + pad),
        (p4, "4. Orthographic Elevation & Proportions (Sky Portal Ø22 @ +18 studs • Beam Ø7 • Altar Ring Ø19 @ Y=0)", pad * 2 + pw, header_h + ph + row_label_h + pad),
    ]

    for im, label, x, y in grid:
        draw.rectangle([x - 2, y - 2, x + pw + 2, y + ph + 2], outline=(108, 76, 184), width=2)
        board.paste(im, (x, y))
        draw.text((x + 6, y + ph + 10), label, fill=(142, 234, 255), font=f_p)

    # Add dimension callout lines directly over panel 4 (Orthographic elevation)
    ox, oy = pad * 2 + pw, header_h + ph + row_label_h + pad
    # Right-side vertical height ruler
    rx = ox + pw - 210
    y_top = oy + 124
    y_bot = oy + ph - 96
    draw.line([(rx, y_top), (rx, y_bot)], fill=(255, 224, 128), width=3)
    draw.line([(rx - 12, y_top), (rx + 12, y_top)], fill=(255, 224, 128), width=3)
    draw.line([(rx - 12, y_bot), (rx + 12, y_bot)], fill=(255, 224, 128), width=3)
    draw.text((rx + 18, (y_top + y_bot) // 2 - 22), "H = 18 studs", fill=(255, 224, 128), font=f_p)
    draw.text((rx + 18, (y_top + y_bot) // 2 + 6), "SkyPortal Y = +18", fill=(182, 204, 240), font=f_sm)
    draw.text((ox + 26, oy + 22), "Sky Portal: Ø 22.7 studs", fill=(255, 224, 128), font=f_sm)
    draw.text((ox + 26, oy + 48), "GyroRingA (+17° tilt) • GyroRingB (-15° tilt)", fill=(142, 234, 255), font=f_sm)
    draw.text((ox + 26, oy + ph - 64), "Altar Ring: Ø 19.9 studs • 8 Rune Pylons • 3-Layer Magic Circle", fill=(255, 224, 128), font=f_sm)

    # Bottom Palette & Texture Spec Bar
    by = H - spec_bar_h + 10
    draw.rounded_rectangle([pad, by, W - pad, H - 18], radius=14, fill=(18, 15, 38), outline=(104, 72, 178), width=2)
    draw.text((pad + 20, by + 12), "COLOR PALETTE & 2D TEXTURE SPEC:", fill=(255, 224, 128), font=f_sm)

    swatches = [
        ("Obsidian #1C1538", (28, 21, 56)),
        ("Slate #2F255A", (47, 37, 90)),
        ("Antique Gold #F5C451", (245, 196, 81)),
        ("Cosmic Violet #B25CFF", (178, 92, 255)),
        ("Astral Cyan #5AF2FF", (90, 242, 255)),
    ]
    sx = pad + 20
    sy = by + 44
    for name, rgb in swatches:
        draw.rounded_rectangle([sx, sy, sx + 28, sy + 28], radius=6, fill=rgb, outline=(220, 220, 240), width=1)
        draw.text((sx + 38, sy + 4), name, fill=(235, 240, 255), font=f_sm)
        sx += 250

    draw.text(
        (sx + 20, sy + 4),
        "2D RGBA PNGs: OuterRing (+18°/s) • InnerSigil (-28°/s) • CoreCrest (Pulse) • PortalVortex • RiftCrack • SummonBeam",
        fill=(142, 234, 255),
        font=f_sm,
    )

    spec_out = VFX_DIR / "Mystery_SkyPortal_AltarRing_SpecSheet.png"
    board.save(spec_out, "PNG")
    print(f"Saved combined spec sheet: {spec_out} ({W}x{H})")


if __name__ == "__main__":
    main()
