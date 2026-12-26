"""
Process Gemini reference PNGs into clean transparent Roblox-ready PNG assets.
Uses fast, crisp numpy/scipy chroma-key + border-seeded flood-fill background removal,
connected-component cleanup (zero corner/border scraps!), circular masking for round buttons,
and outputs a visual QA contact sheet for inspection before Roblox upload.
"""

from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
REFS = ROOT / "assets" / "references"
OUT = ROOT / "assets" / "textures" / "gemini"
OUT.mkdir(parents=True, exist_ok=True)


def remove_magenta_bg(img: Image.Image, tol_low: float = 42.0, tol_high: float = 125.0) -> Image.Image:
    """Remove magenta (#FF00FF) chroma-key background cleanly with edge despill."""
    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]

    dist = np.sqrt((255.0 - r) ** 2 + g ** 2 + (255.0 - b) ** 2)
    magenta_excess = np.minimum(r, b) - g

    alpha_dist = np.clip((dist - tol_low) / (tol_high - tol_low), 0.0, 1.0)
    is_mag = magenta_excess > 32.0
    new_a = np.where(is_mag, np.minimum(a / 255.0, alpha_dist), a / 255.0)

    fringe = (new_a > 0.0) & (new_a < 0.98) & (magenta_excess > 8.0)
    r_clean = np.where(fringe, np.minimum(r, g + 16.0), r)
    b_clean = np.where(fringe, np.minimum(b, g + 16.0), b)

    out = np.stack([r_clean, g, b_clean, new_a * 255.0], axis=-1).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def keep_central_components(img: Image.Image, keep_sparkles: bool = True, min_area_frac: float = 0.004) -> Image.Image:
    """Drop border-touching corner scraps while keeping the main icon (+ optional interior sparkles)."""
    arr = np.array(img.convert("RGBA"))
    h, w, _ = arr.shape
    mask = arr[:, :, 3] > 20
    labeled, n = ndimage.label(mask)
    if n <= 1:
        return img

    areas = ndimage.sum(mask, labeled, range(1, n + 1))
    largest_id = int(np.argmax(areas)) + 1
    total_area = float(h * w)

    keep = np.zeros_like(mask)
    keep[labeled == largest_id] = True

    if keep_sparkles:
        for cid in range(1, n + 1):
            if cid == largest_id:
                continue
            comp = labeled == cid
            # Drop anything touching the crop perimeter (border frame scraps!)
            touches_edge = (
                comp[0, :].any() or comp[-1, :].any() or comp[:, 0].any() or comp[:, -1].any()
            )
            if not touches_edge and float(areas[cid - 1]) >= total_area * min_area_frac:
                keep |= comp

    out = arr.copy()
    out[:, :, 3] = np.where(keep, out[:, :, 3], 0)
    return Image.fromarray(out, "RGBA")


def remove_border_flood_bg(
    img: Image.Image,
    color_tol: float = 44.0,
    keep_sparkles: bool = True,
) -> Image.Image:
    """Flood-fill background removal seeded from the crop perimeter + border scrap cleanup."""
    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    h, w, _ = arr.shape
    rgb = arr[:, :, :3]

    visited = np.zeros((h, w), dtype=bool)
    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    # Sample interior perimeter (inset 3px) for clean background color estimate
    inset = min(4, h // 10, w // 10)
    samples = np.vstack([
        rgb[inset, inset:-inset],
        rgb[-inset - 1, inset:-inset],
        rgb[inset:-inset, inset],
        rgb[inset:-inset, -inset - 1],
    ])
    seed_med = np.median(samples, axis=0)

    for y in range(h):
        for x in (0, w - 1):
            if np.linalg.norm(rgb[y, x] - seed_med) < color_tol * 1.6:
                visited[y, x] = True
                bg[y, x] = True
                q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if not visited[y, x] and np.linalg.norm(rgb[y, x] - seed_med) < color_tol * 1.6:
                visited[y, x] = True
                bg[y, x] = True
                q.append((y, x))

    while q:
        cy, cx = q.popleft()
        cur_c = rgb[cy, cx]
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx]:
                nc = rgb[ny, nx]
                d_step = float(np.linalg.norm(nc - cur_c))
                d_seed = float(np.linalg.norm(nc - seed_med))
                if d_seed < color_tol or (d_step < 14.0 and d_seed < color_tol * 1.95):
                    visited[ny, nx] = True
                    bg[ny, nx] = True
                    q.append((ny, nx))

    fg_mask = ~bg
    dilated = ndimage.binary_dilation(bg, iterations=1)
    boundary = fg_mask & dilated
    alpha = np.where(boundary, 0.85, fg_mask.astype(np.float32))

    out = arr.copy()
    out[:, :, 3] = np.minimum(out[:, :, 3], alpha * 255.0)
    res = Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")
    return keep_central_components(res, keep_sparkles=keep_sparkles)


def mask_circle_button(img: Image.Image) -> Image.Image:
    """Clean circular cutout for the glossy red close button (zero frame overlap)."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    yy, xx = np.ogrid[:h, :w]
    cx, cy = w * 0.5, h * 0.5
    r = min(w, h) * 0.465
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    aa = np.clip((r - dist) / 2.0 + 0.5, 0.0, 1.0)
    arr = np.array(rgba, dtype=np.float32)
    arr[:, :, 3] = np.minimum(arr[:, :, 3], aa * 255.0)
    return Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")


def crop_and_fit(img: Image.Image, target_w: int, target_h: int, pad: int = 8) -> Image.Image:
    """Tight-crop to non-transparent pixels and center-fit cleanly inside (target_w, target_h)."""
    alpha = np.array(img.convert("RGBA"))[:, :, 3]
    ys, xs = np.where(alpha > 16)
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


def crop_norm(img: Image.Image, box_norm: tuple[float, float, float, float]) -> Image.Image:
    w, h = img.size
    return img.crop((int(box_norm[0] * w), int(box_norm[1] * h), int(box_norm[2] * w), int(box_norm[3] * h)))


def save_asset(name: str, img: Image.Image, saved: list[tuple[str, Path, tuple[int, int]]]):
    p = OUT / f"{name}.png"
    img.save(p, "PNG")
    saved.append((name, p, img.size))
    print(f"Saved {name}.png ({img.size[0]}x{img.size[1]})")


def main():
    saved: list[tuple[str, Path, tuple[int, int]]] = []

    # 1. Animal Index (Gemini_Generated_Image_93372c2843f9ce03.png)
    idx_img = Image.open(REFS / "Gemini_Generated_Image_93372c2843f9ce03.png").convert("RGBA")

    # 5 biome cube thumbnails (tightened inset + main component only -> zero corner scraps!)
    biome_boxes = [
        ("biome_meadow_thumb", (0.099, 0.236, 0.153, 0.331), 52.0),
        ("biome_desert_thumb", (0.099, 0.374, 0.153, 0.470), 52.0),
        ("biome_snow_thumb",   (0.099, 0.510, 0.153, 0.606), 44.0),
        ("biome_robot_thumb",  (0.099, 0.648, 0.153, 0.742), 46.0),
        ("biome_alien_thumb",  (0.099, 0.785, 0.153, 0.880), 52.0),
    ]
    for bname, box, tol in biome_boxes:
        fg = remove_border_flood_bg(crop_norm(idx_img, box), color_tol=tol, keep_sparkles=False)
        save_asset(bname, crop_and_fit(fg, 160, 160, pad=8), saved)

    # White padlock icon (main connected component only -> zero silhouette corners!)
    lock_crop = crop_norm(idx_img, (0.618, 0.538, 0.654, 0.616))
    lock_fg = remove_border_flood_bg(lock_crop, color_tol=68.0, keep_sparkles=False)
    save_asset("icon_lock_white", crop_and_fit(lock_fg, 128, 128, pad=10), saved)

    # Close button (perfect circular mask centered on glossy red X)
    close_crop = crop_norm(idx_img, (0.896, 0.102, 0.946, 0.192))
    close_fg = mask_circle_button(close_crop)
    save_asset("btn_close_red", crop_and_fit(close_fg, 128, 128, pad=6), saved)

    # 2. Robux Shop (Gemini_Generated_Image_93372c2843f9ce03 (3).png)
    # y1 tightened to 0.692 so the PERMANENT ribbon at the bottom is completely excluded!
    rbx_img = Image.open(REFS / "Gemini_Generated_Image_93372c2843f9ce03 (3).png").convert("RGBA")
    robux_art = [
        ("robux_2x_money",  (0.118, 0.474, 0.270, 0.692), 48.0),
        ("robux_2x_range",  (0.321, 0.474, 0.474, 0.692), 48.0),
        ("robux_lucky_x5",  (0.525, 0.474, 0.677, 0.692), 54.0),
        ("robux_vip_crown", (0.728, 0.474, 0.880, 0.696), 56.0),
    ]
    for rname, box, tol in robux_art:
        fg = remove_border_flood_bg(crop_norm(rbx_img, box), color_tol=tol, keep_sparkles=True)
        save_asset(rname, crop_and_fit(fg, 256, 256, pad=10), saved)

    tab_icons = [
        ("icon_tab_passes", (0.270, 0.244, 0.313, 0.305), 48.0),
        ("icon_tab_boosts", (0.440, 0.244, 0.472, 0.305), 48.0),
        ("icon_tab_gems",   (0.614, 0.244, 0.654, 0.305), 48.0),
    ]
    for tname, box, tol in tab_icons:
        fg = remove_border_flood_bg(crop_norm(rbx_img, box), color_tol=tol, keep_sparkles=True)
        save_asset(tname, crop_and_fit(fg, 128, 128, pad=10), saved)

    # 3. Sword Slash VFX (Gemini_Generated_Image_93372c2843f9ce03 (4).png) - 2x4 grid on pure #FF00FF
    vfx_img = Image.open(REFS / "Gemini_Generated_Image_93372c2843f9ce03 (4).png").convert("RGBA")
    vfx_names = [
        ["vfx_slash_white", "vfx_slash_leaf", "vfx_slash_wind", "vfx_slash_fire"],
        ["vfx_slash_ice", "vfx_slash_void", "vfx_slash_lightning", "vfx_slash_rainbow"],
    ]
    for row in range(2):
        for col in range(4):
            x0, x1 = col * 0.25, (col + 1) * 0.25
            y0, y1 = row * 0.50, (row + 1) * 0.50
            fg = remove_magenta_bg(crop_norm(vfx_img, (x0, y0, x1, y1)))
            save_asset(vfx_names[row][col], crop_and_fit(fg, 512, 512, pad=14), saved)

    # 4. Build visual QA contact sheet
    cols = 5
    rows = (len(saved) + cols - 1) // cols
    cell = 200
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (22, 26, 40, 255))
    draw = ImageDraw.Draw(sheet)
    for y in range(0, sheet.height, 20):
        for x in range(0, sheet.width, 20):
            if ((x // 20) + (y // 20)) % 2 == 0:
                draw.rectangle([x, y, x + 19, y + 19], fill=(32, 38, 56, 255))

    for i, (name, path, _) in enumerate(saved):
        r, c = divmod(i, cols)
        im = Image.open(path).convert("RGBA")
        thumb = crop_and_fit(im, cell - 24, cell - 40, pad=4)
        sheet.paste(thumb, (c * cell + 12, r * cell + 8), thumb)
        draw.rectangle([c * cell, (r + 1) * cell - 28, (c + 1) * cell - 1, (r + 1) * cell - 1], fill=(12, 16, 28, 220))
        draw.text((c * cell + 8, (r + 1) * cell - 22), name, fill=(255, 255, 255, 255))

    sheet_path = OUT / "_contact_sheet_qa.png"
    sheet.save(sheet_path, "PNG")
    print(f"Contact sheet written to {sheet_path} ({len(saved)} assets)")


if __name__ == "__main__":
    main()
