"""Convert the approved HD faction art into WoW 32-bit TGA textures.

Run at the repository root with Pillow:
  python tools/pack_winter_art.py alliance.png horde.png

The aperture center and radius were measured from these specific source files.
Both art textures have the same aperture-to-canvas ratio used by UI.lua.
The snow particle is a small procedural alpha mask, independent of the painting.
"""
import math
import sys
from pathlib import Path
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from frame_warp import slim_frame  # noqa: E402

MEDIA = Path(__file__).resolve().parents[1] / "Media"
SCALE = 448 / 270
SIZE = 1024


def normalized(image, center, diameter):
    # Align the map opening, not the asymmetrical outer silhouette.
    side = diameter * SCALE
    cx, cy = center
    box = (round(cx-side/2), round(cy-side/2), round(cx+side/2), round(cy+side/2))
    result = image.convert("RGBA").crop(box).resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    # Remove sub-1% alpha residue from the empty aperture after filtering.
    result.putalpha(result.getchannel("A").point(lambda a: 0 if a < 3 else a))
    return result


def snow_texture():
    # White, feathered, antialiased snow mote rather than a blue UI icon.
    size = 32
    image = Image.new("RGBA", (size, size))
    for y in range(size):
        for x in range(size):
            r = math.hypot(x + 0.5 - size/2, y + 0.5 - size/2) / (size/2)
            alpha = max(0, (math.exp(-3.6*r*r) - math.exp(-3.6)) / (1 - math.exp(-3.6)))
            image.putpixel((x, y), (244, 249, 255, round(255 * alpha)))
    return image


def main():
    alliance = Image.open(sys.argv[1])
    horde = Image.open(sys.argv[2])
    assert alliance.mode == horde.mode == "RGBA"
    slim_frame(normalized(alliance, (628, 603), 800), "winter_alliance").save(MEDIA / "winter_alliance.tga")
    slim_frame(normalized(horde, (629, 595), 792), "winter_horde").save(MEDIA / "winter_horde.tga")
    snow_texture().save(MEDIA / "winter_snow.tga")


if __name__ == "__main__":
    main()
