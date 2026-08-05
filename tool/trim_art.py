"""Trim the transparent padding off the illustration assets.

The source art is delivered as 768x1376 frames with the subject floating in a
large empty area, which makes the sprites impossible to lay out precisely.
This writes tightly cropped copies to assets/art/ and leaves the originals
untouched.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets"
OUT = SRC / "art"

# name -> alpha threshold used to find the subject bounds.
CUTOUTS = {
    "cloud_asset": 6,
    "divine_light_rays_asset": 4,
    "greek_column_asset": 10,
    "laurel_wreath_asset": 10,
    "lightning_shard_asset": 10,
    "olympus_seal_asset": 10,
    "olympus_temple_asset": 24,
    "prophecy_scroll_asset": 10,
    "zeus_character_asset": 12,
    "zeus_lightning_asset": 10,
}

BACKGROUNDS = [
    "olympus_heaven_background_asset",
    "olympus_throne_hall_background_asset",
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)

    for name, threshold in CUTOUTS.items():
        image = Image.open(SRC / f"{name}.webp").convert("RGBA")
        mask = image.getchannel("A").point(lambda p, t=threshold: 255 if p > t else 0)
        box = mask.getbbox()
        cropped = image.crop(box)
        cropped.save(OUT / f"{name}.webp", "WEBP", quality=92, method=6)
        print(f"{name}: {image.size} -> {cropped.size}")

    for name in BACKGROUNDS:
        image = Image.open(SRC / f"{name}.webp").convert("RGB")
        image.save(OUT / f"{name}.webp", "WEBP", quality=88, method=6)
        print(f"{name}: {image.size} (background)")


if __name__ == "__main__":
    main()
