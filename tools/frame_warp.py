"""Radial slimming for the HD faction frames.

Everything outside the map opening is pulled toward it: a point at distance r from the centre
moves to R0 + (r - R0) * k. The opening itself is untouched, so the map never shifts, and the
ring, its decorations and the banner come out thinner and closer to the map.
"""
import math
from PIL import Image

# How much of each faction's frame band (everything outside the map opening) is kept.
# The Horde painting's iron ring is far heavier than the Alliance's: 0.7 slims it, 1.15 gives the
# Alliance gold ring a little more weight, so the two read alike.
SLIM = {"alliance": 1.15, "horde": 0.7}
SIZE = 1024
OPENING = SIZE / (448 / 270) / 2   # radius of the map opening in the 1024 px textures (UI.lua)
GRID = 64  # mesh cells per side; fine enough that the piecewise-bilinear warp is invisible


def source_point(x, y, cx, cy, r0, k):
    """Where output pixel (x, y) samples the input (the inverse of the slimming)."""
    dx, dy = x - cx, y - cy
    r = math.hypot(dx, dy)
    if r <= r0:
        return x, y
    s = (r0 + (r - r0) / k) / r
    return cx + dx * s, cy + dy * s


def target_point(x, y, cx, cy, r0, k):
    """Where input point (x, y) lands after slimming (for remapping measured geometry)."""
    dx, dy = x - cx, y - cy
    r = math.hypot(dx, dy)
    if r <= r0:
        return x, y
    s = (r0 + (r - r0) * k) / r
    return cx + dx * s, cy + dy * s


def slim_frame(image, key):
    """Slim a normalized 1024 px frame texture by its faction's SLIM factor."""
    faction = key.rsplit("_", 1)[-1]
    return slim(image, SIZE / 2, SIZE / 2, OPENING - 2, SLIM[faction])


def slim(image, cx, cy, r0, k):
    if k == 1:
        return image
    w, h = image.size
    mesh = []
    for j in range(GRID):
        for i in range(GRID):
            x0, x1 = w * i / GRID, w * (i + 1) / GRID
            y0, y1 = h * j / GRID, h * (j + 1) / GRID
            quad = []
            for (x, y) in ((x0, y0), (x0, y1), (x1, y1), (x1, y0)):
                quad += source_point(x, y, cx, cy, r0, k)
            mesh.append(((round(x0), round(y0), round(x1), round(y1)), quad))
    return image.transform(image.size, Image.Transform.MESH, mesh, Image.Resampling.BICUBIC)
