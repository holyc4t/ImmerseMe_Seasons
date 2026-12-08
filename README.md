<img src="docs/images/icon.png" width="96" align="right" alt="">

# ImmerseMe: Seasons

The turning year on your minimap, for roleplayers in **World of Warcraft: Forever**.

No new buttons: the minimap gets a hand-painted frame in your faction's colours that changes with
the season, frosts over on cold mornings, and a metal arc under the minimap shows where you are in
the year, with a mark for every festival. Hover the rim for the date, sunrise and sunset, and
what's coming up.

![Winter in Dun Morogh on the Alliance frame](docs/images/winter-hd.png)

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
  autumn frame. Square minimap skins keep the original tinted rim.
- **Real calendar**: winter is in December, and everyone running the addon shares the same date.
- **A tooltip** with the date (*Year 25 after the Dark Portal*), the sun, the frost and the
  festivals ahead.

![The frames through the year, Alliance and Horde](docs/images/seasons-hd.png)

Prefer the original look? `/ims art classic` brings back the slim tinted rim with painted accents:

![The classic rim through the year](docs/images/seasons.png)

## Install

1. Download `ImmerseMe_Seasons-vX.Y.Z.zip` from the [latest release](../../releases/latest).
2. Extract it into `World of Warcraft/_forever_/Interface/AddOns/`. You should end up with an
   `AddOns/ImmerseMe_Seasons` folder.
3. Restart the game (a `/reload` is not enough the first time).

## Commands

| Command | What it does |
|---|---|
| `/ims` | The season, date, sun and festivals in chat |
| `/ims emote` | Describe the season to the people around you |
| `/ims show` / `/ims hide` | Turn the seasonal rim on or off |
| `/ims arc on\|off` | The season arc under the minimap |
| `/ims frost on\|off` | Morning frost |
| `/ims calendar met\|astro` | Winter from 1 December (default) or from the solstice |
| `/ims art auto\|alliance\|horde\|classic` | Your faction's frame (default), either faction's, or the original rim |
| `/ims preview spring\|summer\|autumn\|winter\|off` | Try another season's frame for this session (the date doesn't change) |
| `/ims motion on\|off` | All animation on or off |
| `/ims cloth on\|off` | The waving pennant only |
| `/ims help` | Every other command |

`/seasons` works too.

## Good to know

- **English only** for now: all of the addon's text is in English, and it is only tested with an
  English game client.
- Works on its own. It pairs well with
  [ImmerseMe: Weather](https://github.com/holyc4t/ImmerseMe_Weather) (the sky) and
  [ImmerseMe: Geography](https://github.com/holyc4t/ImmerseMe_Geography) (the land), but needs
  neither. Its frost always agrees with Weather's thermometer.

![All three ImmerseMe addons together, in autumn (classic rim)](docs/images/together.png)

## More

- [How it works](docs/how-it-works.md) and [customizing it](docs/customizing.md)
- [Contributing](CONTRIBUTING.md)

## License

[MIT](LICENSE). World of Warcraft is a trademark of Blizzard Entertainment. This is a fan project,
not affiliated with or endorsed by Blizzard.
