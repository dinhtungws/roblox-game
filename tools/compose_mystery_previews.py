"""Compose labeled studio preview boards from Blender raw renders."""

from __future__ import annotations

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

TMP_DIR = Path("assets/models/MysteryPortal/_renders")


def load_font(size: int):
    for p in ("C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def main() -> None:
    for mpath in sorted(TMP_DIR.glob("*.board.json")):
        data = json.loads(mpath.read_text(encoding="utf-8"))
        panels = data["panels"]
        imgs = [Image.open(p).convert("RGB") for p, _ in panels]
        pw, ph = imgs[0].size
        pad = 28
        header_h = 108
        footer_h = 46
        W = pad + len(imgs) * (pw + pad)
        H = header_h + ph + footer_h + pad

        board = Image.new("RGB", (W, H), (11, 9, 26))
        draw = ImageDraw.Draw(board)
        f_t = load_font(32)
        f_s = load_font(18)
        f_p = load_font(20)

        draw.text((pad, 20), data["title"], fill=(255, 224, 128), font=f_t)
        draw.text((pad, 64), data["subtitle"], fill=(178, 202, 238), font=f_s)

        for idx, (im, (_, label)) in enumerate(zip(imgs, panels)):
            x = pad + idx * (pw + pad)
            y = header_h
            draw.rectangle([x - 2, y - 2, x + pw + 2, y + ph + 2], outline=(108, 76, 184), width=2)
            board.paste(im, (x, y))
            draw.text((x + 6, y + ph + 10), label, fill=(142, 232, 255), font=f_p)

        out_path = Path(data["out_path"])
        board.save(out_path, "PNG")
        print(f"Composed {out_path} ({W}x{H})")


if __name__ == "__main__":
    main()
