-- ImmerseMe: Seasons - wording and thresholds. Everything in here is safe to tweak.
local ADDON, ns = ...

ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- How each of Weather's climates (copied in Climate.lua) talks about the year:
-- "hot" lands get a cool season instead of a winter, "snowbound" ones a long winter.
ns.ClimateStyle = {
	temperate = "temperate", gloom = "temperate", undead = "temperate", highland = "temperate",
	coast = "temperate", plains = "temperate", swamp = "temperate", elven = "temperate",
	blight = "temperate",
	alpine = "snowbound",
	arid = "hot", desert = "hot", jungle = "hot", volcanic = "hot", wastes = "hot",
	forge = "temperate", crypt = "temperate", underground = "temperate",
}

-- Frost. On below FROST_ON (Celsius), off again only above FROST_OFF, so it never flickers
-- around one number. Below FROST_ALLDAY it lasts all day.
ns.FROST_ON, ns.FROST_OFF, ns.FROST_ALLDAY = 1, 2, -4
-- Frost forms from two hours before sunrise and lifts by this hour, by season.
ns.MorningEnd = { winter = 11, spring = 9.5, summer = 9, autumn = 9.5 }
ns.FROST_LEAD = 2           -- hours before sunrise the morning window opens

-- The year is a label, not a timeline.
ns.YEAR_LABEL = "Year 25 after the Dark Portal"

-- Season names by style, season and part of the season.
ns.SeasonNames = {
	temperate = {
		spring = { early = "Early Spring", mid = "Spring",      late = "Late Spring" },
		summer = { early = "Early Summer", mid = "High Summer", late = "Late Summer" },
		autumn = { early = "Early Autumn", mid = "Autumn",      late = "Late Autumn, the turning of the leaves" },
		winter = { early = "Early Winter", mid = "Deep Winter", late = "Late Winter, first thaw" },
	},
	snowbound = {
		spring = { early = "The Long Winter's End", mid = "The Brief Thaw",  late = "The Short Spring" },
		summer = { early = "The Short Summer",      mid = "Midsummer Light", late = "The Summer's Ebb" },
		autumn = { early = "The First Snows",       mid = "Autumn Snows",    late = "The Closing Passes" },
		winter = { early = "The Long Winter",       mid = "Deep Winter",     late = "The Long Winter" },
	},
	hot = {
		spring = { early = "The Warming Season", mid = "The Warming Season", late = "The Hot Season Nears" },
		summer = { early = "The Hot Season",     mid = "The Height of Heat", late = "The Hot Season" },
		autumn = { early = "The Cooling Season", mid = "The Cooling Season", late = "The Cool Season Nears" },
		winter = { early = "The Cool Season",    mid = "The Cool Season",    late = "The Cool Season" },
	},
}

-- One line about the land in this season.
ns.ZoneLines = {
	temperate = {
		spring = "Fields are green and the lambs are out.",
		summer = "The days are long and the roads are dusty.",
		autumn = "Leaves turn and the harvest comes in.",
		winter = "The fields lie bare under a low sun.",
	},
	snowbound = {
		spring = "Meltwater runs loud in every gully.",
		summer = "Snow still lies on the high peaks.",
		autumn = "The first snows creep down the slopes.",
		winter = "Snow lies deep in the passes.",
	},
	hot = {
		spring = "The heat builds a little more each day.",
		summer = "The sun is merciless at midday.",
		autumn = "The worst of the heat has broken.",
		winter = "The nights are cold; the days are kind.",
	},
}

-- Flavour lines. One is picked per zone per day, so it stays put all day.
ns.Flavor = {
	temperate = {
		spring = { "Farmers walk the furrows, sowing by hand.", "Blossom drifts across the road." },
		summer = { "Haymakers rest in the shade at noon.", "Swallows skim the millpond." },
		autumn = { "Apples are pressed for cider in every village.", "Woodsmoke hangs over the farms at dusk." },
		winter = { "Folk stay close to the hearth and the ale.", "Breath steams in the cold air." },
	},
	snowbound = {
		spring = { "The roads reopen and the first caravans come through." },
		summer = { "Herders drive the rams up to the high pastures." },
		autumn = { "Larders are stocked against the long dark." },
		winter = { "The dwarves bank the forge fires and tell long stories.", "Snow muffles every sound." },
	},
	hot = {
		spring = { "Travellers start moving in the cool of the morning." },
		summer = { "No one with sense walks the dunes at noon." },
		autumn = { "Caravans set out again now the heat has eased." },
		winter = { "Cold nights bring the traders in to the fires." },
	},
}

ns.MarkerNames = {
	midwinter      = "The longest night of the year is close.",
	midsummer      = "The longest day of the year is close.",
	spring_equinox = "Day and night stand equal; from here the days grow longer.",
	autumn_equinox = "Day and night stand equal; from here the nights grow longer.",
}

ns.MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August",
              "September", "October", "November", "December" }

-- Tooltip colours.
ns.COLORS = {
	header = { 1, 0.82, 0 }, grey = { 0.6, 0.6, 0.6 }, white = { 1, 1, 1 },
	frost = { 0.6, 0.85, 1 }, green = { 0.5, 0.85, 0.5 }, flavor = { 0.7, 0.7, 0.6 },
}
