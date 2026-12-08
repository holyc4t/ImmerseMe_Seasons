<!--
CurseForge project page for ImmerseMe: Seasons. Paste everything below the line into the
project's Description (Markdown).

  Summary (max 125 characters):
    The turning year on your minimap: a painted faction frame for every season, morning frost and the festivals.
  Main category: Roleplay        License: MIT
  Avatar: docs/images/avatar.png (512x512)
  Gallery: docs/images/winter-hd.png, seasons-hd.png
  Source: https://github.com/holyc4t/ImmerseMe_Seasons
  Issues: https://github.com/holyc4t/ImmerseMe_Seasons/issues

Once the Weather and Geography projects exist, point their links below at their CurseForge pages.
-->
---

# ImmerseMe: Seasons

**The turning year on your minimap, for roleplayers.**

No new buttons: the minimap gets a hand-painted frame in your faction's colours that changes with
the season, frosts over on cold mornings, and a metal arc under the minimap shows where you are in
the year, with a mark for every festival. Hover the rim for the date, sunrise and sunset, and
what's coming up.

![Winter in Dun Morogh on the Alliance frame](https://raw.githubusercontent.com/holyc4t/ImmerseMe_Seasons/main/docs/images/winter-hd.png)

## New in 2.0

The minimap's look is new from top to bottom: hand-painted frames for each season and faction
replace the tinted rim, with a waving pennant and drifting petals, leaves and snow. The old rim is
gone, and so are `/ims decor` and `/ims art classic`; your other settings carry over. Restart the
game once after updating, since the new textures don't load on a `/reload`.

## What it does

- **A frame for every season**: blossoms in spring, green leaves in summer, red leaves and acorns in
  autumn, snow and icicles in winter. Gold and blue for the Alliance, iron and red for the Horde,
  picked from your character.
- **It moves**: your faction's pennant waves, and petals, pollen, leaves or snow drift past the rim.
  Snowy lands keep their snowfall in spring and autumn.
- **Frost on cold mornings**, which clears by mid-morning. Dun Morogh is rimed most days; Tanaris never.
- **The season arc** under the minimap, in your frame's metal: the year from January to December,
  today's season, and the festivals (Winter Veil, Hallow's End, Midsummer and the rest). A festival
  that's on now glows.
- **Hot lands** (Tanaris, Durotar, Stranglethorn...) never see snow: their cool season wears the
  autumn frame.
- **Real calendar**: winter starts on 1 December, and everyone running the addon shares the same
  date. Prefer the solstices? `/ims calendar astro` starts winter on 21 December instead.
- **A tooltip** with the date (*Year 25 after the Dark Portal*), the sun, the frost and the
  festivals ahead.

![The frames through the year, Alliance and Horde](https://raw.githubusercontent.com/holyc4t/ImmerseMe_Seasons/main/docs/images/seasons-hd.png)

## Commands

- `/ims` - the season, date, sun and festivals in chat
- `/ims emote` - describe the season to the people around you
- `/ims show` / `/ims hide` - turn the seasonal frame on or off
- `/ims arc on|off` - the season arc under the minimap
- `/ims frost on|off` - morning frost
- `/ims calendar met|astro` - winter from 1 December (default) or from the solstice
- `/ims art auto|alliance|horde` - your faction's frame (default), or either one
- `/ims preview spring|summer|autumn|winter|off` - try another season's frame for this session
- `/ims motion on|off` - all animation on or off
- `/ims cloth on|off` - the waving pennant only
- `/ims drift on|off` - the drifting petals, pollen, leaves and snow only
- `/ims help` - every other command

`/seasons` works too.

## Good to know

- **Round minimaps only**: the frames are round paintings, so a square minimap skin gets no frame
  (the season arc and the tooltip still work).
- **English only** for now: all of the addon's text is in English, and it is only tested with an
  English game client.
- After installing, restart the game once (a `/reload` doesn't load new textures).
- Part of **ImmerseMe**, a family of small roleplay addons that each work on their own. Pairs well
  with [ImmerseMe: Weather](https://github.com/holyc4t/ImmerseMe_Weather) (the sky) and
  [ImmerseMe: Geography](https://github.com/holyc4t/ImmerseMe_Geography) (the land). Its frost
  always agrees with Weather's thermometer.

Bugs and ideas: [GitHub issues](https://github.com/holyc4t/ImmerseMe_Seasons/issues).

*World of Warcraft is a trademark of Blizzard Entertainment. This is a fan project, not affiliated
with or endorsed by Blizzard.*
