"""Extract 15 transparent 256x256 UI icons from assets/references/ui_icons.png.

Splits the 3-row x 5-column sprite sheet, removes the top banner and bottom
text labels under every icon, strips the white background with ``rembg``,
auto-centers each icon inside a 256x256 transparent PNG, and saves them to
``assets/textures/icons/``.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path
from typing import List, Tuple


def ensure_dependencies() -> None:
    """Install required packages automatically if any are missing."""
    required = [
        ("PIL", "Pillow"),
        ("numpy", "numpy"),
        ("rembg", "rembg[cpu]"),
        ("onnxruntime", "onnxruntime"),
    ]
    missing_pkgs: List[str] = []
    for module_name, pip_spec in required:
        try:
            __import__(module_name)
        except ImportError:
            missing_pkgs.append(pip_spec)

    if missing_pkgs:
        print(f"Installing missing dependencies: {', '.join(missing_pkgs)}")
        subprocess.check_call(
            [sys.executable, "-m", "pip", "install", "--upgrade", *missing_pkgs]
        )


ensure_dependencies()

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
from rembg import new_session, remove  # noqa: E402
from scipy import ndimage  # noqa: E402


REPO_ROOT = Path(__file__).resolve().parent.parent
INPUT_IMAGE = REPO_ROOT / "assets" / "references" / "ui_icons.png"
OUTPUT_DIR = REPO_ROOT / "assets" / "textures" / "icons"

ICON_NAMES: List[List[str]] = [
    ["deal", "shop", "index", "lucky_slash", "event_pass"],
    ["pets", "range_power", "cash", "frost_gem", "equip_best"],
    ["boost_2x_money", "boost_2x_train", "blizzard", "dice_gold", "dice_rainbow"],
]

TARGET_SIZE = 256
INNER_MAX_SIZE = 228  # Leaves ~14px breathing room inside 256x256
REMBG_PAD = 64  # White border around each cell before rembg inference


def find_contiguous_bands(mask_1d: np.ndarray, min_len: int = 1) -> List[Tuple[int, int]]:
    """Return inclusive (start, end) bands where mask_1d is True."""
    bands: List[Tuple[int, int]] = []
    in_band = False
    start = 0
    for idx, val in enumerate(mask_1d):
        if val and not in_band:
            in_band = True
            start = idx
        elif not val and in_band:
            in_band = False
            if idx - start >= min_len:
                bands.append((start, idx - 1))
    if in_band and len(mask_1d) - start >= min_len:
        bands.append((start, len(mask_1d) - 1))
    return bands


def detect_grid_regions(rgb: np.ndarray) -> Tuple[List[Tuple[int, int]], List[Tuple[int, int]]]:
    """Detect the 3 icon-only Y bands (excluding banner & labels) and 5 X bands."""
    height, width, _ = rgb.shape
    non_white = rgb.min(axis=2) < 245

    # 1. Skip the top header banner (typically within top 15% of image)
    row_counts = non_white.sum(axis=1)
    y_bands = find_contiguous_bands(row_counts > 10, min_len=10)
    if y_bands and y_bands[0][1] < int(height * 0.16):
        grid_top = y_bands[0][1] + 10
    else:
        grid_top = 0

    # 2. Split grid_top..height into 3 row slices using the largest empty horizontal gaps
    #    between Row 1->Row 2 and Row 2->Row 3.
    approx_row_h = (height - grid_top) / 3.0
    row_splits: List[int] = [grid_top]
    for r in (1, 2):
        center = int(grid_top + r * approx_row_h)
        search_lo = max(grid_top, center - 80)
        search_hi = min(height, center + 80)
        # Pick the vertical position with fewest non-white pixels (prefer middle of zero-run)
        window = row_counts[search_lo:search_hi]
        zero_indices = np.where(window == 0)[0]
        if len(zero_indices) > 0:
            split_y = search_lo + int(np.median(zero_indices))
        else:
            split_y = search_lo + int(np.argmin(window))
        row_splits.append(split_y)
    row_splits.append(height)

    # 3. For each row, locate the bottom label text band and crop strictly above it.
    icon_y_ranges: List[Tuple[int, int]] = []
    for r in range(3):
        ry0, ry1 = row_splits[r], row_splits[r + 1]
        row_rgb = rgb[ry0:ry1, :]
        # Labels sit in the bottom ~30% of each row and are crisp black text.
        search_start = int((ry1 - ry0) * 0.72)
        dark_mask = row_rgb[search_start:, :].max(axis=2) < 75
        dark_per_y = dark_mask.sum(axis=1)
        # Require dark text spanning across multiple columns in the row
        dark_bands = find_contiguous_bands(dark_per_y >= 40, min_len=8)
        if dark_bands:
            # The label text is the main dark band near the bottom of the row
            label_rel_top = search_start + dark_bands[-1][0]
            # Step 3px above anti-aliased top edge of the text
            icon_bottom = ry0 + max(10, label_rel_top - 3)
        else:
            icon_bottom = ry0 + int((ry1 - ry0) * 0.80)
        icon_y_ranges.append((ry0, icon_bottom))

    # 4. Detect 5 column slices across the icon region
    col_counts = np.zeros(width, dtype=np.int64)
    for ry0, ry1 in icon_y_ranges:
        col_counts += non_white[ry0:ry1, :].sum(axis=0)

    approx_col_w = width / 5.0
    col_splits: List[int] = [0]
    for c in range(1, 5):
        center = int(c * approx_col_w)
        search_lo = max(0, center - 80)
        search_hi = min(width, center + 80)
        window = col_counts[search_lo:search_hi]
        zero_indices = np.where(window == 0)[0]
        if len(zero_indices) > 0:
            split_x = search_lo + int(np.median(zero_indices))
        else:
            split_x = search_lo + int(np.argmin(window))
        col_splits.append(split_x)
    col_splits.append(width)

    col_x_ranges = [(col_splits[c], col_splits[c + 1]) for c in range(5)]
    return icon_y_ranges, col_x_ranges


def remove_bg_and_refine(cell_rgb: Image.Image, session: object) -> Image.Image:
    """Remove white background using rembg and refine edges, glows, and details."""
    w, h = cell_rgb.size
    padded = Image.new("RGB", (w + REMBG_PAD * 2, h + REMBG_PAD * 2), (255, 255, 255))
    padded.paste(cell_rgb, (REMBG_PAD, REMBG_PAD))

    removed = remove(padded, session=session)
    if not isinstance(removed, Image.Image):
        raise RuntimeError("Unexpected output type from rembg.remove")
    removed = removed.convert("RGBA")

    # Crop back to original cell bounds
    cropped = removed.crop((REMBG_PAD, REMBG_PAD, REMBG_PAD + w, REMBG_PAD + h))
    rgba = np.array(cropped, dtype=np.uint8)
    src = np.array(cell_rgb, dtype=np.uint8)

    max_c = src.max(axis=2).astype(np.int16)
    min_c = src.min(axis=2).astype(np.int16)
    chroma = max_c - min_c
    dist_from_white = 255 - min_c

    alpha = rgba[:, :, 3].astype(np.float32)

    # 1. Heal tiny false-negative holes inside solid foreground objects (e.g., bright
    #    white cloud specular highlight in blizzard.png where rembg dips slightly).
    solid = alpha >= 160.0
    filled_solid = ndimage.binary_fill_holes(solid)
    interior_holes = filled_solid & (~solid)
    if interior_holes.any():
        labeled, num_holes = ndimage.label(interior_holes)
        for hole_id in range(1, num_holes + 1):
            hole_mask = labeled == hole_id
            hole_area = int(hole_mask.sum())
            # Small enclosed dips that are NOT pure flat #FFFFFF background pockets
            # (or tiny specular highlights inside shapes) should stay opaque.
            mean_min_c = float(min_c[hole_mask].mean())
            if hole_area <= 350 and mean_min_c < 252.0:
                alpha = np.where(hole_mask, 255.0, alpha)

    # 2. Preserve crisp colored detached sparkles/snowflakes/swirls that rembg may drop
    #    while keeping pure-white background transparent.
    detail_mask = (chroma >= 28) | (dist_from_white >= 55)
    recovered_alpha = np.clip(
        (dist_from_white.astype(np.float32) - 18.0) * (255.0 / 60.0), 0.0, 255.0
    )
    alpha = np.where(detail_mask & (recovered_alpha > alpha), recovered_alpha, alpha)

    # 3. Flood-fill from confirmed transparent background (border + rembg transparent holes)
    #    through near-white background pixels to remove ragged white scraps (e.g., shop
    #    handle gap, boost_2x_money outer swoosh gap) without touching enclosed white art.
    bg_seed = alpha < 20.0
    bg_seed[0, :] = True
    bg_seed[-1, :] = True
    bg_seed[:, 0] = True
    bg_seed[:, -1] = True

    near_white_bg = (min_c >= 238) & (chroma <= 14)
    walkable = bg_seed | near_white_bg
    labeled_bg, _ = ndimage.label(walkable)
    seed_labels = np.unique(labeled_bg[bg_seed])
    seed_labels = seed_labels[seed_labels > 0]
    connected_bg = np.isin(labeled_bg, seed_labels)

    # Clear connected pure-white pixels and softly feather their 1px anti-alias boundary
    alpha = np.where(connected_bg & near_white_bg, 0.0, alpha)

    # Clean up remaining outer-edge near-white semi-transparent fringe only next to bg
    near_bg_1px = ndimage.binary_dilation(alpha == 0.0, iterations=2)
    is_fringe_white = (min_c >= 240) & (chroma <= 12)
    alpha = np.where(near_bg_1px & is_fringe_white & (alpha < 190.0), 0.0, alpha)

    # Zero out tiny alpha noise (< 12)
    alpha = np.where(alpha < 12.0, 0.0, alpha)

    # 4. Color-decontaminate semi-transparent edges & outer glows from the white matte:
    #    C_obs = a * C_true + (1 - a) * 255  =>  C_true = (C_obs - (1 - a) * 255) / a
    a_norm = (alpha / 255.0)[:, :, None]
    src_f = src.astype(np.float32)
    semi_mask = (alpha > 0.0) & (alpha < 252.0)
    a_safe = np.maximum(a_norm, 0.18)
    decontam = np.clip((src_f - (1.0 - a_norm) * 255.0) / a_safe, 0.0, 255.0)
    rgb_out = np.where(semi_mask[:, :, None], decontam, src_f)
    # Zero RGB on fully transparent pixels for clean PNG compression & Roblox mipmaps
    rgb_out = np.where((alpha <= 0.0)[:, :, None], 0.0, rgb_out)

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[:, :, 0:3] = np.clip(np.rint(rgb_out), 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(np.rint(alpha), 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def center_into_square(icon_rgba: Image.Image, target_size: int = TARGET_SIZE, max_inner: int = INNER_MAX_SIZE) -> Image.Image:
    """Trim transparent borders, scale proportionally, and center in target_size x target_size."""
    arr = np.array(icon_rgba, dtype=np.uint8)
    alpha = arr[:, :, 3]
    ys, xs = np.where(alpha >= 16)
    if len(xs) == 0 or len(ys) == 0:
        raise RuntimeError("Icon became completely empty after background removal!")

    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    tight = icon_rgba.crop((x0, y0, x1, y1))

    tw, th = tight.size
    scale = min(max_inner / tw, max_inner / th)
    new_w = max(1, int(round(tw * scale)))
    new_h = max(1, int(round(th * scale)))
    resized = tight.resize((new_w, new_h), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    offset_x = (target_size - new_w) // 2
    offset_y = (target_size - new_h) // 2
    canvas.paste(resized, (offset_x, offset_y), resized)
    return canvas


def main() -> None:
    if not INPUT_IMAGE.exists():
        raise FileNotFoundError(f"Reference sprite sheet not found: {INPUT_IMAGE}")

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    img = Image.open(INPUT_IMAGE).convert("RGB")
    rgb = np.array(img, dtype=np.uint8)

    row_y_ranges, col_x_ranges = detect_grid_regions(rgb)
    print("Detected icon Y ranges (labels excluded):", row_y_ranges)
    print("Detected icon X ranges:", col_x_ranges)

    # Load rembg ONNX session once for all 15 icons
    session = new_session("u2net")

    for r_idx, (y0, y1) in enumerate(row_y_ranges):
        for c_idx, (x0, x1) in enumerate(col_x_ranges):
            name = ICON_NAMES[r_idx][c_idx]
            cell = img.crop((x0, y0, x1, y1))
            icon_rgba = remove_bg_and_refine(cell, session)
            final_icon = center_into_square(icon_rgba, TARGET_SIZE, INNER_MAX_SIZE)

            out_path = OUTPUT_DIR / f"{name}.png"
            final_icon.save(out_path, format="PNG", optimize=True)
            print(f"[{r_idx + 1},{c_idx + 1}] Saved {out_path.relative_to(REPO_ROOT)} ({final_icon.size[0]}x{final_icon.size[1]})")

    print(f"Done! Extracted 15 icons into {OUTPUT_DIR}")


if __name__ == "__main__":
    main()
