"""Draws docs/images/seasons-hd.png: the eight HD faction frames with their year arcs.

Run from the repository root after the pack scripts (needs Pillow):  py -3 tools/make_gallery.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / "Media"
T, PAD, HEAD = 460, 40, 200
RM = 1024 / (2 * 448 / 270)   # map radius in the 1024 px frame textures (UI.lua's 448 / 270)
YEAR_TEX = 1.45               # half size of the year arc texture, in map radii (UI.lua)


def main():
    w, h = PAD * 2 + T * 4, HEAD + T * 2 + 60
    out = Image.new("RGBA", (w, h), (17, 22, 23, 255))
    d = ImageDraw.Draw(out)
    d.text((PAD, 30), "ImmerseMe: Seasons  /  The Turning Year", fill=(240, 230, 210), font_size=52)
    d.text((PAD, 100), "A painted frame for every season, Alliance and Horde, with the year arc in the frame's metal",
           fill=(170, 170, 165), font_size=24)
    for row, faction in enumerate(("alliance", "horde")):
        a = round(2 * YEAR_TEX * RM)
        arc = Image.open(MEDIA / f"yeararc_hd_{faction}.tga").convert("RGBA").resize((a, a), Image.Resampling.LANCZOS)
        for col, season in enumerate(("spring", "summer", "autumn", "winter")):
            c = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
            ImageDraw.Draw(c).ellipse((512 - RM, 512 - RM, 512 + RM, 512 + RM), fill=(33, 40, 38, 255))
            c.alpha_composite(Image.open(MEDIA / f"{season}_{faction}.tga").convert("RGBA"))
            c.alpha_composite(arc, ((1024 - a) // 2, (1024 - a) // 2))
            x, y = PAD + col * T, HEAD + row * T
            out.alpha_composite(c.resize((T - 20, T - 20), Image.Resampling.LANCZOS), (x + 10, y))
            if row == 0:
                d.text((x + T // 2, HEAD - 6), season.upper(), fill=(225, 200, 150), font_size=28, anchor="ms")
            d.text((x + T // 2, y + T - 14), faction.upper(), fill=(170, 170, 165), font_size=20, anchor="ms")
    d.text((PAD, h - 30), "Texture preview; in game the map, today's medallion, festival notches and moving particles are added.",
           fill=(120, 120, 115), font_size=18)
    out.convert("RGB").save(ROOT / "docs" / "images" / "seasons-hd.png", optimize=True)


if __name__ == "__main__":
    main()
