-- ImmerseMe: Seasons - the faction frame round the minimap, its tooltip and the slash commands.
local ADDON, ns = ...

local floor, rad, cos, sin = math.floor, math.rad, math.cos, math.sin

-- Geometry. The rim frame is sized so a band from RING_INNER to 1.0 of its half size sits on the
-- map's edge: frost.tga is drawn on that band (tools/make_textures.py), and hovering it shows the
-- tooltip.
local RING_INNER = 0.90
-- The season arc under the minimap, concentric with it (as in yeararc_hd_*.tga): radius YEAR_R x the
-- minimap's radius, below the client's coordinates; its texture's half size is YEAR_TEX x that
-- radius. It runs from YEAR_FROM degrees (1 January, lower left) over YEAR_SPAN degrees, between
-- Weather's readout (195-235) and the zoom buttons (298-334).
local YEAR_R, YEAR_TEX = 1.36, 1.45
local YEAR_FROM, YEAR_SPAN = 240, 56
local ICON_NOW, ICON_REST = 0.24, 0.19      -- season medallion sizes, x the minimap's radius
local NOTCH = 0.06                          -- festival notch size, x the minimap's width
local SEASON_CELLS = { winter = 0, spring = 1, summer = 2, autumn = 3 }   -- yearicons_hd_*.tga columns;
                                            -- row 0 most lands, row 1 snowbound lands
local RIM_SCALE = 1 / RING_INNER            -- rim frame size / minimap size
local FRAME_SCALE = 448 / 270               -- faction painting size / minimap size (tools/pack_*_art.py)
local FROST_FADE = 180                      -- seconds to fade frost in or out
local FROST_ALPHA = 0.55                    -- full frost: light enough for the bronze to show through
local MORPH = 3                             -- seconds the frost takes to change when you arrive in another land
local REFRESH = 60                          -- seconds between refreshes

local DEFAULTS = {
	show      = true,
	arc       = true,
	frost     = true,
	drift     = true,     -- petals, pollen, leaves and snow drifting past the frame
	winterArt = "auto",   -- the frame: auto (your faction) / alliance / horde (saved name kept from 1.x)
	winterMotion = true,  -- all animation: the particles and the pennant
	winterCloth = true,   -- the waving pennant
	localTime = false,    -- false = realm time (matches the in-game sky), true = your PC clock
	calendar  = "meteorological", -- "meteorological" (winter from 1 December) or "astronomical" (from 21 December)
	arcX      = 0,        -- nudge the season arc (pixels)
	arcY      = 0,
}
local db

local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ImmerseMe: Seasons|r " .. msg)
end

---------------------------------------------------------------------------
-- What the world is doing (copied from ImmerseMe_Weather/UI.lua)
---------------------------------------------------------------------------
local function GetHour()
	local h, m
	if not db.localTime and GetGameTime then
		h, m = GetGameTime()
	end
	if not h then
		local d = date("*t")
		h, m = d.hour, d.min
	end
	return h + m / 60, h, m
end

-- What the game is really doing, on clients that can tell (C_Weather):
-- { kind = "clear" | "rain" | "snow" | "sandstorm" | ..., intensity = number }, or nil.
local function GameWeather()
	if not (C_Weather and C_Weather.GetCurrentWeather and Enum and Enum.WeatherType) then return nil end
	local ok, info = pcall(C_Weather.GetCurrentWeather)
	if not ok or type(info) ~= "table" then return nil end
	local kind, intensity = info.type, info.intensity
	if issecretvalue and (issecretvalue(kind) or issecretvalue(intensity)) then return nil end
	if type(kind) ~= "number" then return nil end
	for name, id in pairs(Enum.WeatherType) do
		if id == kind then
			name = name:lower()
			if name == "none" then name = "clear" end     -- whichever the client calls a dry sky
			return { kind = name, intensity = type(intensity) == "number" and intensity or 0 }
		end
	end
end

local function ZoneNames()
	local names = {}
	local function add(name)
		if type(name) == "string" and name ~= "" then names[#names + 1] = name end
	end
	add(GetRealZoneText and GetRealZoneText())
	add(GetZoneText and GetZoneText())
	if C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo then
		local id, depth = C_Map.GetBestMapForUnit("player"), 0
		while id and id ~= 0 and depth < 6 do
			local info = C_Map.GetMapInfo(id)
			if type(info) ~= "table" then break end
			add(info.name)
			id, depth = info.parentMapID, depth + 1
		end
	end
	return names
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
-- What survives a /reload lives in the saved variables, per character (ns.CharMemo): lastZone
-- (ResolveZone's last outdoor zone, so an instance keeps its land's season) and resume (the frost
-- at the last refresh).
local prevFrost          -- frost at the last refresh in this session
local state

local function Compute()
	local hour = GetHour()
	local t = (GetServerTime and GetServerTime()) or time()
	local inInstance = IsInInstance and IsInInstance() or false
	local roofed = (IsIndoors and IsIndoors()) or (IsResting and IsResting()) or false
	local who = ((UnitName and UnitName("player")) or "?") .. "-" .. ((GetRealmName and GetRealmName()) or "?")
	local memo = ns.CharMemo(db, who)
	local zone = ns.ResolveZone(ZoneNames(), inInstance, roofed, memo)
	local climateKey = ns.ClimateFor(zone, inInstance)
	local opts = { instance = inInstance, weather = GameWeather(), calendar = db.calendar }
	-- a new zone starts afresh: its frost doesn't carry over from the last one
	if state and state.zone ~= zone then prevFrost = nil end
	-- just logged in or reloaded: carry on from the saved frost if it is recent and for this zone
	if not state and prevFrost == nil then prevFrost = ns.ResumeFrost(memo.resume, zone, t) end
	local s = ns.State(zone, climateKey, t, hour, opts, prevFrost)
	prevFrost = s.frost
	memo.resume = { zone = zone, t = t, on = s.frost }
	s.zone = zone
	return s
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------
local rim = CreateFrame("Frame", "ImmerseMeSeasonsRim", Minimap)
rim:SetPoint("CENTER", Minimap, "CENTER")
rim:EnableMouse(false)                       -- never takes clicks, pings or zoom from the map
rim:SetFrameLevel(Minimap:GetFrameLevel() + 5)

-- rime on the map's edge, over the painting (the winter painting has its own snow and gets none)
local frost = rim:CreateTexture(nil, "OVERLAY", nil, 1)
frost:SetTexture(ns.MEDIA .. "frost")
frost:SetAllPoints()
frost:SetAlpha(0)
rim.frost = frost

-- The faction frame: one fixed painting per faction and season (Media/<season>_<faction>.tga).
-- While the pennant waves, WinterCloth.lua draws the same painting in pieces instead.
local winter = rim:CreateTexture(nil, "OVERLAY", nil, 0)
winter:SetPoint("CENTER", rim, "CENTER")
winter:SetTexCoord(0, 1, 0, 1)
winter:Hide()
rim.winter = winter
local winterKey
local previewSeason -- session-only art preview; never modifies the almanac
local winterCloth = ns.NewWinterCloth(rim, winter)
rim.winterCloth = winterCloth

-- Seasonal particles: petals, pollen, leaves or snow, each on its own fixed lane past the frame.
-- The game engine plays the motion and the fades; no Lua runs per frame.
local winterSnow = {}
rim.winterSnow = winterSnow
local SNOW_LANES = {
	-- x/y, travel, duration and size are in units of minimap diameter.
	{ x = -0.58, y =  0.48, dx = -0.02, dy = -0.56, duration = 6.3, size = 0.018, alpha = 0.78 },
	{ x =  0.55, y =  0.47, dx =  0.03, dy = -0.65, duration = 7.9, size = 0.014, alpha = 0.66 },
	{ x = -0.51, y =  0.36, dx = -0.04, dy = -0.70, duration = 9.5, size = 0.022, alpha = 0.85 },
	{ x =  0.64, y =  0.31, dx = -0.04, dy = -0.57, duration = 5.6, size = 0.013, alpha = 0.58 },
	{ x = -0.67, y =  0.18, dx =  0.04, dy = -0.51, duration = 8.1, size = 0.012, alpha = 0.72 },
	{ x =  0.52, y =  0.22, dx =  0.05, dy = -0.72, duration = 10.4, size = 0.020, alpha = 0.79 },
	{ x = -0.57, y = -0.02, dx = -0.03, dy = -0.53, duration = 7.2, size = 0.015, alpha = 0.70 },
	{ x =  0.63, y = -0.05, dx = -0.03, dy = -0.46, duration = 6.4, size = 0.016, alpha = 0.81 },
	{ x = -0.41, y =  0.62, dx =  0.02, dy = -0.28, duration = 5.8, size = 0.019, alpha = 0.70 },
	{ x = -0.18, y =  0.72, dx = -0.03, dy = -0.22, duration = 5.3, size = 0.013, alpha = 0.65 },
	{ x =  0.10, y =  0.74, dx =  0.04, dy = -0.24, duration = 6.8, size = 0.021, alpha = 0.86 },
	{ x =  0.34, y =  0.63, dx =  0.04, dy = -0.23, duration = 7.7, size = 0.015, alpha = 0.65 },
	{ x = -0.35, y = -0.42, dx = -0.05, dy = -0.25, duration = 5.9, size = 0.014, alpha = 0.62 },
	{ x =  0.37, y = -0.43, dx =  0.04, dy = -0.24, duration = 6.9, size = 0.019, alpha = 0.80 },
}
for _, lane in ipairs(SNOW_LANES) do
	local tex = rim:CreateTexture(nil, "OVERLAY", nil, 2)
	tex:SetTexture(ns.MEDIA .. "winter_snow")
	tex:Hide()
	if tex.CreateAnimationGroup then
		local ag = tex:CreateAnimationGroup()
		ag:SetLooping("REPEAT")
		tex.ag, tex.lane, tex.moves, tex.spins = ag, lane, {}, {}
		for order = 1, 2 do
			local move = ag:CreateAnimation("Translation")
			move:SetOrder(order)
			move:SetDuration(lane.duration / 2)
			tex.moves[order] = move
			local spin = ag:CreateAnimation("Rotation")
			spin:SetOrder(order)
			spin:SetDuration(lane.duration / 2)
			tex.spins[order] = spin
			local fade = ag:CreateAnimation("Alpha")
			fade:SetOrder(order)
			fade:SetDuration(lane.duration / 2)
			fade:SetFromAlpha(order == 1 and 0 or lane.alpha)
			fade:SetToAlpha(order == 1 and lane.alpha or 0)
		end
		winterSnow[#winterSnow + 1] = tex
	end
end
local EFFECTS = {
	snow   = { tex = "winter_snow", count = 14, size = 1.38, spin = 0 },
	petal  = { tex = "season_particle_petal", count = 10, size = 1.85, spin = 38 },
	pollen = { tex = "season_particle_pollen", count = 8, size = 1.45, spin = 0, rise = true },
	leaf   = { tex = "season_particle_leaf", count = 11, size = 2.0, spin = 48 },
}
local EFFECT_FOR = { winter = "snow", spring = "petal", summer = "pollen", autumn = "leaf" }
local effectKey, effectDiameter
local function LayoutWinterSnow(diameter)
	effectDiameter = diameter
	local effect = EFFECTS[effectKey] or EFFECTS.snow
	local direction = effect.rise and -1 or 1
	for i, tex in ipairs(winterSnow) do
		local lane = tex.lane
		local x = lane.x + (effect.rise and lane.dx or 0)
		local y = lane.y + (effect.rise and lane.dy or 0)
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", rim, "CENTER", x * diameter, y * diameter)
		tex:SetSize(lane.size * diameter * effect.size, lane.size * diameter * effect.size)
		for _, move in ipairs(tex.moves) do move:SetOffset(direction * lane.dx * diameter / 2, direction * lane.dy * diameter / 2) end
		for _, spin in ipairs(tex.spins) do spin:SetDegrees((i%2==0 and -1 or 1)*effect.spin) end
	end
end
local function ShowWinterSnow(kind)
	if kind ~= effectKey then
		effectKey = kind
		for _, tex in ipairs(winterSnow) do tex.ag:Stop() tex:Hide() end
		if kind then
			local effect = EFFECTS[kind]
			for _, tex in ipairs(winterSnow) do tex:SetTexture(ns.MEDIA .. effect.tex) end
			LayoutWinterSnow(effectDiameter or Minimap:GetWidth())
		end
	end
	local effect = EFFECTS[kind]
	for i, tex in ipairs(winterSnow) do
		if effect and i <= effect.count then
			tex:Show()
			if not tex.ag:IsPlaying() then tex.ag:Play() end
		else
			if tex.ag:IsPlaying() then tex.ag:Stop() end
			tex:Hide()
		end
	end
end

-- Which faction's frame: the one picked with /ims art, or the character's own (Alliance for
-- anyone the game doesn't place in either).
local function Faction()
	if db.winterArt == "alliance" or db.winterArt == "horde" then return db.winterArt end
	return UnitFactionGroup and UnitFactionGroup("player") == "Horde" and "horde" or "alliance"
end

-- The painting is round: a square minimap skin gets no frame (the arc and tooltip still work).
local function RoundMap()
	local shape = GetMinimapShape and GetMinimapShape()
	return not shape or shape == "ROUND"
end

-- Draws the frame, its particles and pennant for state s (nil: nothing). Returns whether it shows.
local function DrawHD(s)
	local faction = s and RoundMap() and Faction() or nil
	local season = faction and (previewSeason or s.season)
	-- Hot lands have no snowy winter: their cool season wears the autumn frame and its leaves.
	if faction and not previewSeason and s.style == "hot" and season == "winter" then season = "autumn" end
	local key = faction and (season .. "_" .. faction)
	if key ~= winterKey then
		winterKey = key
		if key then winter:SetTexture(ns.MEDIA .. key) end
	end
	local effect = season and EFFECT_FOR[season]
	-- Snowbound regions keep their characteristic snowfall in the shoulder
	-- seasons. A manual preview shows that season's intended visual effect.
	if faction and not previewSeason and s.style == "snowbound" and (season == "spring" or season == "autumn") then effect = "snow" end
	ShowWinterSnow(db.winterMotion and db.drift and effect or nil)
	local clothActive = winterCloth:Draw(key, db.winterMotion and db.winterCloth, Minimap:GetWidth() * FRAME_SCALE)
	winter:SetShown(key ~= nil and not clothActive)
	frost:SetShown(key ~= nil and season ~= "winter")
	return key ~= nil
end


-- The season arc: a metal rail in the frame's material hugging the minimap's bottom, from 1 January
-- (left) to 31 December (right), with the four season medallions on it. The current season's
-- medallion is bright and larger and stands where today is; the others rest, dimmed, in the middle
-- of their seasons. Festival notches
-- sit on it too. The frame covers the arc so hovering it shows the season; it belongs to the rim,
-- so /ims hide hides it as well.
local path = CreateFrame("Frame", "ImmerseMeSeasonsYear", rim)
path:SetFrameLevel(rim:GetFrameLevel() + 1)
path:EnableMouse(true)                       -- only for its tooltip; it lies below the map
local line = path:CreateTexture(nil, "ARTWORK")
path.line, path.icons = line, {}
for season, cell in pairs(SEASON_CELLS) do
	local icon = path:CreateTexture(nil, "OVERLAY", nil, 2)
	icon.cell = cell
	path.icons[season] = icon
end

local notches = {}

-- The rail and medallions in the faction's metal: gold for the Alliance, iron for the Horde.
local function SkinYear(faction)
	if path.faction == faction then return end
	path.faction = faction
	line:SetTexture(ns.MEDIA .. "yeararc_hd_" .. faction)
	for _, icon in pairs(path.icons) do icon:SetTexture(ns.MEDIA .. "yearicons_hd_" .. faction) end
end

-- The minimap's own buttons sit on the rim; keep them above it so they show and take clicks.
local STOCK_BUTTONS = { "MinimapZoomIn", "MinimapZoomOut", "MiniMapTracking", "MiniMapTrackingFrame",
	"MiniMapMailFrame", "MiniMapBattlefieldFrame", "MinimapToggleButton" }
local function RaiseStockButtons()
	local above = rim:GetFrameLevel() + 2
	for _, key in ipairs({ "ZoomIn", "ZoomOut" }) do
		local b = Minimap[key]
		if type(b) == "table" and b.GetFrameLevel and b:GetFrameLevel() < above then b:SetFrameLevel(above) end
	end
	for _, name in ipairs(STOCK_BUTTONS) do
		local b = _G[name]
		if type(b) == "table" and b.GetFrameLevel and b:GetFrameLevel() < above then b:SetFrameLevel(above) end
	end
end

local function Layout()
	local size = Minimap:GetWidth() * RIM_SCALE
	rim:SetSize(size, size)
	local frameSize = Minimap:GetWidth() * FRAME_SCALE
	winter:SetSize(frameSize, frameSize)
	LayoutWinterSnow(Minimap:GetWidth())
	-- the season arc, round the minimap's centre (db.arcX / arcY: /ims nudge)
	local rm = Minimap:GetWidth() / 2
	line:SetSize(2 * YEAR_TEX * rm, 2 * YEAR_TEX * rm)
	line:ClearAllPoints()
	line:SetPoint("CENTER", Minimap, "CENTER", db.arcX, db.arcY)
	-- the hover area: the arc's bounding box, with room for the icons
	local R, icon = YEAR_R * rm, ICON_NOW * rm
	local lo, hi = rad(YEAR_FROM), rad(YEAR_FROM + YEAR_SPAN)
	local yTop = math.max(sin(lo), sin(hi)) * R + icon / 2
	local yBottom = -R - icon / 2
	path:SetSize(2 * math.max(math.abs(cos(lo)), math.abs(cos(hi))) * R + icon, yTop - yBottom)
	path:ClearAllPoints()
	path:SetPoint("CENTER", Minimap, "CENTER", db.arcX, (yTop + yBottom) / 2 + db.arcY)
end

-- Places a texture on the season arc at year fraction f (0 = 1 January, 1 = 31 December).
local function OnYear(tex, f)
	local a = rad(YEAR_FROM + f * YEAR_SPAN)
	local R = YEAR_R * Minimap:GetWidth() / 2
	tex:ClearAllPoints()
	tex:SetPoint("CENTER", Minimap, "CENTER", R * cos(a) + db.arcX, R * sin(a) + db.arcY)
end

local function Notch(i)
	local n = notches[i]
	if not n then
		n = path:CreateTexture(nil, "OVERLAY", nil, 1)
		n:SetTexture(ns.MEDIA .. "yearnotch_hd")
		n:SetVertexColor(1, 0.82, 0.3)
		notches[i] = n
	end
	local px = NOTCH * Minimap:GetWidth()
	n:SetSize(px, px)
	return n
end

-- Arriving in another land, the frost thaws or creeps in over MORPH seconds ("the season
-- freezes"). It runs only during those seconds; a login or /reload shows the land at once.
local morph = CreateFrame("Frame")
morph:Hide()
local function lerp(a, b, t) return a + (b - a) * t end
morph:SetScript("OnUpdate", function(self, elapsed)
	self.t = self.t + elapsed
	local p = math.min(1, self.t / MORPH)
	local e = p * p * (3 - 2 * p)
	frost:SetAlpha(lerp(self.fromFrost, self.toFrost, e))
	if p >= 1 then
		frost:SetAlpha(self.toFrost)
		self:Hide()
	end
end)

local frostTarget, pulse = 0, 0
local fader = CreateFrame("Frame")
fader:Hide()
fader:SetScript("OnUpdate", function(self, elapsed)
	local a = frost:GetAlpha()
	if not morph:IsShown() then          -- the transition owns the frost while it runs
		local step = elapsed / FROST_FADE
		if a < frostTarget then a = math.min(frostTarget, a + step) else a = math.max(frostTarget, a - step) end
		frost:SetAlpha(a)
	end
	-- festivals on now glow gently
	pulse = pulse + elapsed
	local glow = 0.65 + 0.35 * sin(pulse * 1.5)
	local any = false
	for _, n in ipairs(notches) do
		if n.active and n:IsShown() then n:SetAlpha(glow) any = true end
	end
	if a == frostTarget and not any then self:Hide() end
end)

local drawnZone          -- the zone of the last draw: nil until the first draw after a login or /reload,
                         -- which shows everything at once; a new zone plays the transition; frost
                         -- forming or lifting where you stand fades slowly

local function Draw(s)
	if not db.show then DrawHD(nil) rim:Hide() return end
	rim:Show()
	Layout()
	RaiseStockButtons()
	local arriving = drawnZone ~= nil and drawnZone ~= s.zone
	frostTarget = (db.frost and s.frost) and FROST_ALPHA or 0
	DrawHD(s)
	SkinYear(Faction())

	if arriving then
		morph.t = 0
		morph.fromFrost, morph.toFrost = frost:GetAlpha(), frostTarget
		morph:Show()
	elseif morph:IsShown() then
		morph.toFrost = frostTarget        -- still on the way
	else
		if drawnZone == nil then
			frost:SetAlpha(frostTarget)      -- after a login or /reload the land is simply there
		elseif frost:GetAlpha() ~= frostTarget then
			fader:Show()
		end
	end
	drawnZone = s.zone

	path:SetShown(db.arc)
	-- the season's own medallion stands where today is, bright; the others rest, dimmed, mid-season
	local rm, marks = Minimap:GetWidth() / 2, ns.SeasonMarks(s.date.year, s.calendar)
	local row = s.style == "snowbound" and 1 or 0         -- wintry icons in snowbound lands
	for season, icon in pairs(path.icons) do
		local now = season == s.season
		icon:SetTexCoord(icon.cell / 4, (icon.cell + 1) / 4, row / 2, (row + 1) / 2)
		local px = (now and ICON_NOW or ICON_REST) * rm
		icon:SetSize(px, px)
		OnYear(icon, now and s.arc or marks.icons[season])
		icon:SetDrawLayer("OVERLAY", now and 3 or 2)
		local v = now and 1 or 0.67
		icon:SetVertexColor(v, v, v)
		icon:SetAlpha(now and 1 or 0.85)
	end

	local active = {}
	for _, f in ipairs(s.festivals) do if f.active then active[f.key] = true end end
	for i, n in ipairs(s.notches) do
		local tex = Notch(i)
		OnYear(tex, n.frac)
		tex.active = active[n.key] or false
		tex:SetAlpha(1)
		tex:Show()
		if tex.active then fader:Show() end
	end
	for i = #s.notches + 1, #notches do notches[i]:Hide() end
end

---------------------------------------------------------------------------
-- Tooltip: shown while the cursor is on the rim band. Nothing here takes the mouse: we only
-- look at where the cursor is and what it is over, so the map keeps every click and the
-- stock minimap buttons keep their own tooltips.
---------------------------------------------------------------------------
local function ShowTooltip(owner)
	if not state then return end
	GameTooltip:SetOwner(owner or rim, "ANCHOR_BOTTOMLEFT")
	for _, l in ipairs(ns.TooltipLines(state)) do
		if l.gap then GameTooltip:AddLine(" ") end
		GameTooltip:AddLine(l.text, l.r, l.g, l.b, true)
	end
	GameTooltip:Show()
end

local function MouseFocus()
	if GetMouseFoci then
		local foci = GetMouseFoci()
		return foci and foci[1]
	end
	return GetMouseFocus and GetMouseFocus()
end

-- Is the cursor on the rim band, over nothing but the map or the world?
local function OverRim()
	if not rim:IsVisible() then return false end
	local x, y = GetCursorPosition()
	local scale = rim:GetEffectiveScale()
	local cx, cy = rim:GetCenter()
	if not cx then return false end
	local half = rim:GetWidth() / 2
	local d = math.sqrt((x / scale - cx) ^ 2 + (y / scale - cy) ^ 2)
	if d < half * RING_INNER - 2 or d > half then return false end
	local focus = MouseFocus()
	return focus == nil or focus == Minimap or focus == WorldFrame or focus == MinimapCluster
		or focus == (MinimapBackdrop or false)
end

local hovering, sinceCheck = false, 0
local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function(_, elapsed)
	sinceCheck = sinceCheck + elapsed
	if sinceCheck < 0.05 then return end
	sinceCheck = 0
	local over = OverRim()
	if over and not hovering then
		hovering = true
		ShowTooltip()
	elseif not over and hovering then
		hovering = false
		if GameTooltip:GetOwner() == rim then GameTooltip:Hide() end
	end
end)

-- the season arc is its own hover target: the line and the icons on it
path:SetScript("OnEnter", function(self) ShowTooltip(self) end)
path:SetScript("OnLeave", function(self) if GameTooltip:GetOwner() == self then GameTooltip:Hide() end end)

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
local function RefreshNow()
	state = Compute()
	Draw(state)
	local owner = GameTooltip:GetOwner()
	if (hovering and owner == rim) or (owner == path and GameTooltip:IsShown()) then ShowTooltip(owner) end
end

-- Like Weather's SafeRefresh: an error is reported once, not thrown again every minute.
local reported, lastError = false, nil
local function Refresh()
	if not db then return end
	local ok, err = pcall(RefreshNow)
	if not ok then lastError = tostring(err) end
	if not ok and not reported then
		reported = true
		Print("|cffff6060something went wrong:|r " .. tostring(err))
	end
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local USAGE = {
	"/ims - the season, the date, the sun and the next festival",
	"/ims emote - share the season as an emote",
	"/ims show | hide - turn the seasonal frame on or off",
	"/ims arc on | off - the season arc under the minimap (the year, its seasons and festivals)",
	"/ims frost on | off - the frost on cold mornings",
	"/ims art auto | alliance | horde - your faction's frame, or either one",
	"/ims preview spring | summer | autumn | winter | off - try another season's frame (this session only)",
	"/ims motion on | off - all animation: particles and the pennant",
	"/ims cloth on | off - the waving pennant only",
	"/ims drift on | off - the petals, pollen, leaves and snow drifting past the frame",
	"/ims time realm | local - which clock decides the morning",
	"/ims calendar meteorological | astronomical - when the seasons turn (1 December or 21 December for winter)",
	"/ims nudge <x> <y> - move the season arc by pixels (0 0 resets)",
	"/ims debug - what the addon sees (zone, frame, frost)",
}

local CALENDAR_NAMES = {
	met = "meteorological", meteorological = "meteorological",
	astro = "astronomical", astronomical = "astronomical",
}

local function OnOff(v)
	if v == "on" then return true end
	if v == "off" then return false end
	return nil
end

local function Command(msg)
	local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if not state then Refresh() end
	if not state then Print("not ready yet.") return end
	if cmd == "" then
		for _, l in ipairs(ns.TooltipLines(state)) do
			DEFAULT_CHAT_FRAME:AddMessage(l.text, l.r, l.g, l.b)
		end
	elseif cmd == "emote" then
		local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
		send(ns.EmoteText(state), "EMOTE")
	elseif cmd == "show" or cmd == "hide" then
		db.show = cmd == "show"
		Print(db.show and "The seasonal frame is on." or "The minimap is back to normal.")
	elseif cmd == "arc" and OnOff(arg) ~= nil then
		db.arc = OnOff(arg)
		Print(db.arc and "Season arc on." or "Season arc off.")
	elseif cmd == "frost" and OnOff(arg) ~= nil then
		db.frost = OnOff(arg)
		Print(db.frost and "Frost on." or "Frost off.")
	elseif cmd == "art" or cmd == "winter" then
		if arg ~= "auto" and arg ~= "alliance" and arg ~= "horde" then
			Print(("Frame: %s. /ims art auto | alliance | horde"):format(db.winterArt))
			return
		end
		db.winterArt = arg
		Print(arg == "auto" and "Frame: your faction's." or ("Frame: " .. arg .. "."))
	elseif cmd == "preview" then
		if arg == "off" or arg == "auto" then
			previewSeason = nil
			Print("The frame follows the calendar again.")
		elseif EFFECT_FOR[arg] then
			previewSeason = arg
			Print("Previewing the " .. arg .. " frame; the season arc still shows today's date.")
		else
			Print("/ims preview spring | summer | autumn | winter | off")
			return
		end
	elseif (cmd == "motion" or cmd == "wintermotion") and OnOff(arg) ~= nil then
		db.winterMotion = OnOff(arg)
		Print(db.winterMotion and "Seasonal motion on." or "Seasonal motion off.")
	elseif (cmd == "cloth" or cmd == "wintercloth") and OnOff(arg) ~= nil then
		db.winterCloth = OnOff(arg)
		Print(db.winterCloth and "Cloth motion on." or "Cloth motion off.")
	elseif cmd == "drift" and OnOff(arg) ~= nil then
		db.drift = OnOff(arg)
		Print(db.drift and "Drifting petals, leaves and snow on." or "Drifting petals, leaves and snow off.")
	elseif cmd == "time" and (arg == "realm" or arg == "local") then
		db.localTime = arg == "local"
		Print("Mornings now follow " .. (db.localTime and "your local clock." or "realm time."))
	elseif cmd == "calendar" then
		local key = CALENDAR_NAMES[arg]
		if not key then
			Print(("Calendar: %s. /ims calendar meteorological | astronomical to change."):format(db.calendar))
			return
		end
		db.calendar = key
		Print(key == "meteorological" and "Seasons now follow the meteorological calendar (winter from 1 December)."
			or "Seasons now follow the astronomical calendar (winter from 21 December).")
	elseif cmd == "nudge" and arg:match("^%-?%d+%s+%-?%d+$") then
		local x, y = arg:match("^(%-?%d+)%s+(%-?%d+)$")
		db.arcX, db.arcY = math.max(-60, math.min(60, tonumber(x))), math.max(-60, math.min(60, tonumber(y)))
		Print(("Season arc moved to %d, %d."):format(db.arcX, db.arcY))
	elseif cmd == "debug" then
		local drifting = 0
		for _, tex in ipairs(rim.winterSnow) do if tex:IsShown() then drifting = drifting + 1 end end
		Print(("zone %s (%s), %s, frost %s, frame %s%s, drift %d, minimap %d px"):format(
			tostring(state.zone), state.style, state.seasonName, tostring(state.frost), tostring(winterKey or "none"),
			winterCloth:IsActive() and " (waving)" or "", drifting, floor(Minimap:GetWidth())))
		if lastError then Print("last error: " .. lastError) end
	else
		for _, l in ipairs(USAGE) do Print(l) end
		return
	end
	Refresh()
end

SLASH_IMMERSEMESEASONS1, SLASH_IMMERSEMESEASONS2 = "/ims", "/seasons"
SlashCmdList.IMMERSEMESEASONS = Command

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_INDOORS")
events:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= ADDON then return end
		ImmerseMeSeasonsDB = ImmerseMeSeasonsDB or {}
		db = ImmerseMeSeasonsDB
		for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
		-- from 1.x: the classic rim and its painted accents are gone
		db.decor = nil
		if db.winterArt ~= "alliance" and db.winterArt ~= "horde" then db.winterArt = "auto" end
		if C_Timer and C_Timer.NewTicker then
			C_Timer.NewTicker(REFRESH, Refresh)
		else
			local acc = 0
			events:SetScript("OnUpdate", function(_, e) acc = acc + e if acc >= REFRESH then acc = 0 Refresh() end end)
		end
		return
	end
	Refresh()
	-- at login the game may not know the zone yet: look again once it has settled
	if event == "PLAYER_ENTERING_WORLD" and C_Timer and C_Timer.After then C_Timer.After(3, Refresh) end
end)

Minimap:HookScript("OnSizeChanged", function() if state then Draw(state) end end)
