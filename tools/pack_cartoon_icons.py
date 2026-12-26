"""Normalize a transparent 4x4 generated sheet into Roblox ImageRect cells."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / "assets/textures/icons"
KEYS = ("home", "shop", "sword_shop_tp", "index",
        "settings", "deal", "event_pass", "lucky_hunt",
        "animals", "cash", "frost_gem", "range_power",
        "blizzard", "power", "capture_egg", "coin")


def pack():
    source = Image.open(ROOT / "cartoon_source.png").convert("RGBA")
    assert source.size == (1254, 1254), "Check transparent gutters before changing the source"
    cuts = (0, 321, 626, 940, 1254)
    atlas = Image.new("RGBA", (1024, 1024))
    for i, key in enumerate(KEYS):
        x, y = i % 4, i // 4
        cell = source.crop((cuts[x], cuts[y], cuts[x+1], cuts[y+1]))
        mask = cell.getchannel("A").point(lambda a: 255 if a > 42 else 0)
        left, top, right, bottom = mask.getbbox()
        assert left > 0 and top > 0 and right < cell.width and bottom < cell.height, key
        art = cell.crop((left-1, top-1, right+1, bottom+1))
        art.thumbnail((232, 232), Image.Resampling.LANCZOS)
        tile = Image.new("RGBA", (256, 256))
        tile.alpha_composite(art, ((256-art.width)//2, (256-art.height)//2))
        tile.save(ROOT / (key + ".png"))
        atlas.alpha_composite(tile, (x*256, y*256))
    atlas.save(ROOT / "cartoon_atlas.png", optimize=True)


if __name__ == "__main__":
    pack()
