# Customizing

The wording lives in [`Data.lua`](../Data.lua) and the dates in
[`Almanac.lua`](../Almanac.lua). Both are safe to edit; `/reload` in game afterwards.

> Seasons is shared because everyone runs the same data. If you change the dates or frost
> thresholds for yourself, your frost will differ from other players'. Send changes upstream as a
> pull request so everyone gets them. Wording only changes what you see.

Don't edit `Climate.lua`: it's a copy of ImmerseMe: Weather's temperature model, and the tests check it
still matches. To change a zone's climate, change it in Weather and copy the tables across.

## Season names, zone lines and flavour

`ns.SeasonNames[style][season][part]`, `ns.ZoneLines[style][season]` and `ns.Flavor[style][season]`
(a list; one line is picked per zone per day). Styles are `temperate`, `snowbound` and `hot`; which
climate uses which style is `ns.ClimateStyle`.

```lua
ns.Flavor.temperate.autumn = {
	"Apples are pressed for cider in every village.",
	"Geese pass overhead, heading south.",
}
```

## Frost

```lua
ns.FROST_ON, ns.FROST_OFF, ns.FROST_ALLDAY = 1, 2, -4     -- Celsius
ns.MorningEnd = { winter = 11, spring = 9.5, summer = 9, autumn = 9.5 }
ns.FROST_LEAD = 2                                         -- hours before sunrise
```

## Festival dates

`Almanac.FESTIVALS` lists each festival with its start and length in days. Fixed dates use
`fixed(month, day)`; Noblegarden uses `A.Easter` and the Lunar Festival `A.LunarNewYear`. Set
`notch = false` to keep a festival in the tooltip but off the season arc.

```lua
{ key = "harvest", name = "Harvest Festival", notch = true, start = fixed(9, 13), days = 7 },
```

The dates are Blizzard's usual windows. If this year's in-game dates differ, adjust them here.

## Textures

`py -3 tools/make_textures.py` regenerates the frost (`frost.tga`) and the addon icon (`icon.tga`);
its `RING_INNER` must match `UI.lua`'s (a test checks). New texture files need a full client
restart.

The faction frames are paintings, not generated. Their sources are in `tools/art/`; these scripts
(they need Pillow: `py -3 -m pip install pillow`) turn them into `Media/` textures:

```
py -3 tools/pack_winter_art.py tools/art/winter_alliance.png tools/art/winter_horde.png
py -3 tools/pack_season_art.py tools/art
py -3 tools/pack_year_art.py
```

The scripts crop each painting around its measured map opening, so a new painting needs its
opening's centre and diameter updated in the script. `SLIM` in `tools/frame_warp.py` sets how much
of each faction's frame band is kept (Horde 0.7, Alliance 0.85); if you change it, move that pennant mesh in
`WinterCloth.lua` with `frame_warp.target_point` too. `py -3 tools/make_gallery.py` redraws
`docs/images/seasons-hd.png` from the textures. `pack_year_art.py` draws the metal year arc,
medallions, notch and particles; its arc geometry must match `UI.lua` (a test checks). The pennant
mesh (`GEOMETRY` in `WinterCloth.lua`) is measured on the 1024 px textures, and the particle lanes
are `SNOW_LANES` and `EFFECTS` in `UI.lua`.
