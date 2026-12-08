"""Normalize six seasonal PNGs to the same game aperture as the Winter HD art.

Usage: python tools/pack_season_art.py <directory containing spring_alliance.png etc.>
Requires Pillow. Winter HD is deliberately handled by pack_winter_art.py unchanged.
"""
import sys
from pathlib import Path
from PIL import Image, ImageFilter, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
from frame_warp import slim_frame  # noqa: E402

MEDIA = Path(__file__).resolve().parents[1] / "Media"
SCALE = 448 / 270
# Measured aperture centers and diameters in the approved 1254x1254 source files.
APERTURES = {
    "spring_alliance": (628, 601, 801),
    "summer_alliance": (627, 602, 796),
    "autumn_alliance": (627, 600, 792),
    "summer_horde": (629, 598, 795),
    "spring_horde": (629, 598, 798),
    "autumn_horde": (627, 598, 794),
}


def normalize(im, cx, cy, diameter):
    im = im.convert("RGBA")
    # Alpha residue left by the renderer (visible as a fringe in game) is not
    # useful artwork. Keep antialiasing only near the substantial silhouette.
    a = im.getchannel("A")
    support = a.point(lambda p: 255 if p >= 96 else 0).filter(ImageFilter.MaxFilter(9))
    a = ImageChops.multiply(a, support)
    im.putalpha(a)
    side = diameter * SCALE
    box = (round(cx-side/2), round(cy-side/2), round(cx+side/2), round(cy+side/2))
    result = im.crop(box).resize((1024,1024),Image.Resampling.LANCZOS)
    result.putalpha(result.getchannel("A").point(lambda p: 0 if p < 3 else p))
    return result

if __name__ == "__main__":
    folder=Path(sys.argv[1])
    for key,(x,y,d) in APERTURES.items():
        im=Image.open(folder/f"{key}.png")
        assert im.size==(1254,1254) and im.mode=="RGBA"
        slim_frame(normalize(im,x,y,d), key).save(MEDIA/f"{key}.tga")
