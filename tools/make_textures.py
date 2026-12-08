"""Generates the procedural textures for ImmerseMe: Seasons as 32-bit TGA files.

The faction frames, year rail, medallions and particles come from the pack scripts
(tools/pack_*_art.py). The canvas and the shared ImmerseMe icon frame are adapted from
ImmerseMe_Weather/tools/make_icons.py.

Pure Python 3, no dependencies.  Re-run after tweaking:

    py -3 tools/make_textures.py

Files (Media/):
  frost.tga  256x256  rime on the map's edge (radius 0.90..1.0 of the half size): a ragged silvery
                      edge and ~20 sparkles, laid over the spring, summer and autumn frames
  icon.tga   128x128  addon-list icon in the shared ImmerseMe frame: an autumn maple leaf and a snowflake
"""
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(__file__))
import decor  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "Media")
SS = 3                      # supersampling for hard-edged shapes

# Must match UI.lua
RING_INNER, RING_OUTER = 0.90, 1.0
# The frost leaves the stock north arrow uncovered (degrees CCW from the right).
NORTH_GAP = (84.0, 96.0)


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def b8(v):
    return int(clamp(v) * 255 + 0.5)


def hash01(*k):
    h = 2166136261
    for v in k:
        h = ((h ^ (int(v) & 0xffffffff)) * 16777619) & 0xffffffff
    return (h % 100003) / 100003.0


def noise1(x, seed):
    """Smooth 1-D value noise in [0,1)."""
    i = math.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    a, b = hash01(seed, i), hash01(seed, i + 1)
    return a + (b - a) * f


class Canvas:
    def __init__(self, size, height=None):
        self.n = size                       # width
        self.h = height or size
        self.px = [[0.0, 0.0, 0.0, 0.0] for _ in range(size * self.h)]

    def blend(self, px, py, c, a):
        if a <= 0 or not (0 <= px < self.n and 0 <= py < self.h):
            return
        d = self.px[py * self.n + px]
        da = d[3]
        oa = a + da * (1 - a)
        for i in range(3):
            d[i] = (c[i] * a + d[i] * da * (1 - a)) / oa
        d[3] = oa

    def each(self, fn):
        """fn(x, y) -> (color, alpha) or None, for every pixel centre."""
        for py in range(self.h):
            for px in range(self.n):
                r = fn(px + .5, py + .5)
                if r:
                    self.blend(px, py, r[0], r[1])

    def fill(self, inside, color, alpha=1.0, bbox=None):
        x0, y0, x1, y1 = bbox or (0, 0, self.n, self.h)
        st = 1.0 / SS
        for py in range(max(0, int(y0)), min(self.h, int(y1) + 1)):
            for px in range(max(0, int(x0)), min(self.n, int(x1) + 1)):
                hits = sum(1 for sy in range(SS) for sx in range(SS)
                           if inside(px + (sx + .5) * st, py + (sy + .5) * st))
                if hits:
                    c = color(px + .5, py + .5) if callable(color) else color
                    self.blend(px, py, c, alpha * hits / (SS * SS))

    def save(self, name):
        n = self.n
        data = bytearray(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, n, self.h, 32, 8))
        for row in range(self.h - 1, -1, -1):   # bottom-left origin
            for col in range(n):
                r, g, b, a = self.px[row * n + col]
                data += bytes((b8(b), b8(g), b8(r), b8(a)))
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, name + ".tga"), "wb") as f:
            f.write(data)


def polar(c, x, y):
    """Radius as a fraction of the half size, and the game angle in degrees (0 = right, CCW)."""
    h = c.n / 2
    dx, dy = (x - h) / h, (h - y) / h
    return math.hypot(dx, dy), math.degrees(math.atan2(dy, dx)) % 360


def north_open(ang):
    """0 over the north arrow, 1 elsewhere, with soft edges."""
    lo, hi = NORTH_GAP
    return max(1 - smoothstep(lo - 3, lo, ang) * (1 - smoothstep(hi, hi + 3, ang)), 0.0)


def sparkle(c, x, y, size, alpha):
    for py in range(int(y - size - 1), int(y + size + 2)):
        for px in range(int(x - size - 1), int(x + size + 2)):
            dx, dy = abs(px + .5 - x), abs(py + .5 - y)
            star = max(0.0, 1 - (dx * dy) ** 0.5 / (size * 0.18) - (dx + dy) / (size * 1.6))
            core = max(0.0, 1 - math.hypot(dx, dy) / (size * 0.35))
            a = clamp(max(star, core)) * alpha
            if a > 0.01:
                c.blend(px, py, (1.0, 1.0, 1.0), a)


def frost():
    c = Canvas(256)

    def px(x, y):
        r, ang = polar(c, x, y)
        # the rime creeps inward unevenly from the outer edge
        reach = RING_INNER - 0.03 + 0.06 * noise1(ang / 9.0, 7) + 0.02 * noise1(ang / 2.3, 11)
        a = smoothstep(reach - 0.012, reach + 0.02, r) * (1 - smoothstep(RING_OUTER - 0.012, RING_OUTER, r))
        a *= north_open(ang)
        if a <= 0:
            return None
        crystal = 0.55 + 0.45 * noise1(ang * 1.7 + r * 90, 3)
        return mix((0.80, 0.90, 1.0), (1.0, 1.0, 1.0), crystal), a * (0.55 + 0.35 * crystal)
    c.each(px)
    for i in range(20):
        ang = math.radians(hash01(i, 1) * 360)
        r = (RING_INNER + 0.02 + hash01(i, 2) * (RING_OUTER - RING_INNER - 0.04)) * 128
        if north_open(math.degrees(ang)) < 1:
            continue
        sparkle(c, 128 + r * math.cos(ang), 128 - r * math.sin(ang), 3 + hash01(i, 3) * 4, 0.6 + 0.4 * hash01(i, 4))
    c.save("frost")


def icon(size=128):
    """The addon-list icon in the shared ImmerseMe frame (gold bevelled square, gold-ringed
    medallion), drawn on a 64 grid scaled to `size` px. Returns the canvas: main() saves the
    128 px Media/icon.tga, tools/make_avatar.py renders 512 px for the CurseForge avatar."""
    c = Canvas(size)
    s = size / 128.0                 # 1 at the game's 128 px
    K = 2.0 * s

    def rrect(x0, y0, x1, y1, rad):
        X0, Y0, X1, Y1, R = x0 * K, y0 * K, x1 * K, y1 * K, rad * K
        cx, cy, hx, hy = (X0 + X1) / 2, (Y0 + Y1) / 2, (X1 - X0) / 2 - R, (Y1 - Y0) / 2 - R

        def inside(x, y):
            dx, dy = abs(x - cx) - hx, abs(y - cy) - hy
            return math.hypot(max(dx, 0), max(dy, 0)) + min(max(dx, dy), 0) - R <= 0
        return inside

    def disc(cx, cy, r):
        return lambda x, y: (x - cx * K) ** 2 + (y - cy * K) ** 2 <= (r * K) ** 2

    gold_light, gold_dark = (1.0, 0.86, 0.48), (0.55, 0.35, 0.12)
    c.fill(rrect(0.5, 0.5, 63.5, 63.5, 7), (0.10, 0.06, 0.03))
    c.fill(rrect(1.6, 1.6, 62.4, 62.4, 6), lambda x, y: mix(gold_light, gold_dark, clamp((x + y) / (256 * s))))
    c.fill(rrect(4.2, 4.2, 59.8, 59.8, 4), (0.12, 0.08, 0.04))
    c.fill(rrect(5.2, 5.2, 58.8, 58.8, 3.4),
           lambda x, y: mix((0.30, 0.24, 0.18), (0.10, 0.07, 0.05),
                            clamp(math.hypot(x - 40 * s, y - 36 * s) / (104 * s))))
    c.fill(disc(32, 32, 25.5), (0.12, 0.07, 0.02))
    c.fill(disc(32, 32, 24.4), lambda x, y: mix(gold_light, gold_dark, clamp((x * 0.4 + y) / (179 * s))))
    c.fill(disc(32, 32, 21.6), (0.10, 0.06, 0.02))
    # the medallion's sky: a clear autumn day, cool blue above, warm haze low down
    sky_top, sky_bottom = (0.30, 0.52, 0.78), (0.98, 0.78, 0.50)
    c.fill(disc(32, 32, 20.8), lambda x, y: mix(sky_top, sky_bottom, clamp((y - 22 * s) / (84 * s))))
    # the emblem, painted like the season icons on the arc and clipped to the medallion: a turning
    # maple leaf, the year on its way from autumn into winter, with the first snowflake beside it
    emblem = Canvas(size)
    p = decor.Painter(emblem)
    outline = decor.OUTLINE_PX
    decor.OUTLINE_PX = outline * s   # keep the painted contour as thick, relative to the icon
    try:
        decor.maple(p, 58 * s, 90 * s, 14, 46 * s, (1, .74, .26), (.78, .26, .04))
        decor.snowflake(p, 90 * s, 88 * s, 15 * s, rot=15)
    finally:
        decor.OUTLINE_PX = outline
    r, mid = 41.6 * s, 64 * s
    for i, q in enumerate(emblem.px):
        if q[3] > 0 and math.hypot(i % size + .5 - mid, i // size + .5 - mid) <= r:
            c.blend(i % size, i // size, q[:3], q[3])
    # glassy highlight, as on the siblings' medallions
    c.each(lambda x, y: ((1, 1, 1), 0.10 * (1 - smoothstep(0, 32 * s, math.hypot(x - 52 * s, y - 44 * s) - 12 * s)))
           if math.hypot(x - mid, y - mid) <= r else None)
    return c


def main():
    frost()
    icon().save("icon")
    print("wrote frost.tga, icon.tga")


if __name__ == "__main__":
    main()
