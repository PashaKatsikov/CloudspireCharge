"""Generates adaptive launcher icon layers from assets/Icon.png.

Android adaptive icons render a 108dp canvas but only guarantee the inner 72dp.
The background layer is a cover-scaled, blurred copy of the artwork so no mask
shape can ever expose an empty edge, while the foreground keeps the full artwork
inside the safe zone.
"""

from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "Icon.png"
OUT_DIR = ROOT / "assets" / "icon"
CANVAS = 1024
SAFE_ZONE = round(CANVAS * 72 / 108)


def rounded_mask(size: int, radius: int) -> Image.Image:
    from PIL import ImageDraw

    mask = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1), radius=radius * 4, fill=255
    )
    return mask.resize((size, size), Image.LANCZOS)


def cover(image: Image.Image, size: int, zoom: float) -> Image.Image:
    side = round(size * zoom)
    scaled = image.resize((side, side), Image.LANCZOS)
    offset = (side - size) // 2
    return scaled.crop((offset, offset, offset + size, offset + size))


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    art = Image.open(SOURCE).convert("RGBA")

    full = art.resize((CANVAS, CANVAS), Image.LANCZOS)
    full.convert("RGB").save(OUT_DIR / "icon_full.png")

    background = cover(art, CANVAS, 1.55).filter(ImageFilter.GaussianBlur(26))
    background = ImageEnhance.Brightness(background).enhance(0.82)
    background = ImageEnhance.Color(background).enhance(1.12)
    background.convert("RGB").save(OUT_DIR / "icon_background.png")

    tile = art.resize((SAFE_ZONE, SAFE_ZONE), Image.LANCZOS)
    tile.putalpha(rounded_mask(SAFE_ZONE, round(SAFE_ZONE * 0.16)))

    foreground = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    origin = (CANVAS - SAFE_ZONE) // 2
    shadow.paste((6, 16, 46, 150), (origin, origin + 14), tile)
    foreground = Image.alpha_composite(
        foreground, shadow.filter(ImageFilter.GaussianBlur(18))
    )
    foreground.paste(tile, (origin, origin), tile)
    foreground.save(OUT_DIR / "icon_foreground.png")

    print("icons written to", OUT_DIR)


if __name__ == "__main__":
    main()
