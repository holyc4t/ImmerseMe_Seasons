-- Runs under standalone Lua, not the WoW client:  lua tests/ui_smoke.lua  (from the addon folder)
-- Loads UI.lua against a stubbed WoW API and drives events, hover and every slash command.
---@diagnostic disable: undefined-global, lowercase-global
-- Loads the addon against a stubbed WoW API and drives its events and commands.
date, time = os.date, os.time
local scripts = {}
local function obj(name)
	local o = { _shown = true, _alpha = 1, _w = 140, _h = 140, _name = name }
	return setmetatable(o, { __index = function(t, k)
		if type(k) == "string" and k:sub(1, 1) == "_" then return nil end
		local m = {
			SetScript = function(self, ev, fn) self._scripts = self._scripts or {}; self._scripts[ev] = fn end,
			HookScript = function(self, ev, fn) self._hooks = fn end,
			GetScript = function(self, ev) return self._scripts and self._scripts[ev] end,
			CreateTexture = function() return obj("tex") end,
			GetWidth = function(self) return self._w end, GetHeight = function(self) return self._h end,
			SetSize = function(self, w, h) self._w, self._h = w, h end,
			GetAlpha = function(self) return self._alpha end, SetAlpha = function(self, a) self._alpha = a end,
			IsShown = function(self) return self._shown end, IsVisible = function(self) return self._shown and self._visible ~= false end,
			SetPoint = function(self, ...) self._point = { ... } end,
			SetTexture = function(self, path) self._texture = path end,
			Show = function(self) self._shown = true end, Hide = function(self) self._shown = false end,
			SetShown = function(self, v) self._shown = v and true or false end,
			GetCenter = function() return 500, 500 end, GetEffectiveScale = function() return 1 end,
			GetFrameLevel = function(self) return self._level or 2 end,
			SetFrameLevel = function(self, l) self._level = l end, GetOwner = function(self) return self._owner end,
			SetOwner = function(self, o) self._owner = o end,
			AddLine = function(self, text) self._lines = (self._lines or 0) + 1 end,
			RegisterEvent = function(self, e) end,
			CreateAnimationGroup = function(self) local g = obj("ag"); g._anims = {}; self._ag = g; return g end,
			CreateAnimation = function(self, kind) local a = obj(kind); self._anims[#self._anims + 1] = a; return a end,
			SetOffset = function(self, x, y) self._offset = { x, y } end,
			SetDesaturated = function(self, v) self._desat = v end,
			SetVertexColor = function(self, r, g, b) self._color = { r, g, b } end,
			SetTexCoord = function(self, ...) self._tc = { ... } end,
			SetVertexOffset = function(self, index, x, y) self._vertices = self._vertices or {}; self._vertices[index] = { x, y } end,
			Play = function(self) self._playing = true end, Stop = function(self) self._playing = false end,
			IsPlaying = function(self) return self._playing or false end,
		}
		return m[k] or function() end
	end })
end
frames = {}
function CreateFrame(_, name) local f = obj(name or "frame"); frames[#frames + 1] = f; if name then _G[name] = f end; return f end
Minimap, UIParent, WorldFrame, GameTooltip, MinimapCluster = obj("Minimap"), obj(), obj("World"), obj(), obj()
MinimapCompassTexture = obj("compass")
MinimapZoomIn, MinimapZoomOut = obj("MinimapZoomIn"), obj("MinimapZoomOut")
chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
SlashCmdList = {}
GetGameTime = function() return 7, 30 end
GetServerTime = function() return os.time({ year = 2027, month = 1, day = 14, hour = 7, min = 30 }) end
IsInInstance = function() return false end
IsIndoors = function() return false end
IsResting = function() return false end
UnitName = function() return "Thorin" end
GetRealmName = function() return "Realm" end
GetRealZoneText = function() return "Dun Morogh" end
GetZoneText = function() return "Dun Morogh" end
GetSubZoneText = function() return "Coldridge Valley" end
local cursor = { 500 + 75, 500 }
GetCursorPosition = function() return cursor[1], cursor[2] end
GetMouseFoci = function() return { Minimap } end
SendChatMessage = function(msg, kind) assert(kind == "EMOTE" and #msg > 10, msg) end
local ns = {}
for _, f in ipairs({ "Data.lua", "Almanac.lua", "Climate.lua", "Core.lua", "WinterCloth.lua", "UI.lua" }) do
	assert(loadfile(f))("ImmerseMe_Seasons", ns)
end
local function each(script, ...) for _, f in ipairs(frames) do local s = f._scripts and f._scripts[script]; if s then s(f, ...) end end end
each("OnEvent", "ADDON_LOADED", "ImmerseMe_Seasons")
each("OnEvent", "PLAYER_ENTERING_WORLD")
local rimF = ImmerseMeSeasonsRim
local w = rimF.winter
local function settle(seconds) for _ = 1, seconds * 10 do each("OnUpdate", 0.1) end end
-- the particles playing now, all showing the same texture
local function particles()
	local n, tex = 0, nil
	for _, t in ipairs(rimF.winterSnow) do
		if t.ag:IsPlaying() then assert(t._shown, "a playing particle is shown"); n = n + 1; tex = t._texture end
	end
	return n, tex or ""
end
assert(rimF._shown and rimF._w > 140, "rim shown and sized")
-- no faction known (the stub has none): the Alliance frame, winter in Dun Morogh
assert(rimF.winterCloth:IsActive() and w._texture:find("winter_alliance$"), "the Alliance frame by default: " .. tostring(w._texture))
assert(math.abs(w._w / Minimap._w - 448 / 270) < 0.001, "the painting follows the map opening")
assert(not rimF.frost._shown, "the winter painting has its own snow: no frost over it")
local n, tex = particles()
assert(n == 14 and tex:find("winter_snow$"), "snow falls in winter")
-- frost doesn't fade in again after a login or /reload: it is simply there
local fa = rimF.frost:GetAlpha()
assert(fa > 0.3 and fa <= 0.6, "frost shows at once, light enough for the frame to show through, alpha " .. fa)
-- travelling to a new land: the frost thaws or creeps in over a few seconds; nothing pops
GetRealZoneText = function() return "Tanaris" end; GetZoneText = GetRealZoneText
each("OnEvent", "ZONE_CHANGED_NEW_AREA")
assert(rimF.frost:GetAlpha() == fa, "the frost doesn't vanish at once")
-- a hot land's cool season wears the autumn frame and its leaves, never snow
assert(w._texture:find("autumn_alliance$"), "Tanaris in January: the autumn frame, " .. tostring(w._texture))
n, tex = particles()
assert(n == 11 and tex:find("season_particle_leaf$"), "leaves in a hot land's cool season")
settle(1.5)
local mid = rimF.frost:GetAlpha()
assert(mid > 0 and mid < fa, "half way through the thaw: " .. mid)
settle(2)
assert(rimF.frost:GetAlpha() == 0, "no frost in Tanaris once it has settled")
assert(ImmerseMeSeasonsYear.line._texture:find("yeararc_hd_alliance$"), "the gold rail")
GetRealZoneText = function() return "Dun Morogh" end; GetZoneText = GetRealZoneText
each("OnEvent", "ZONE_CHANGED_NEW_AREA")
assert(rimF.frost:GetAlpha() == 0, "the frost creeps in, it doesn't pop")
settle(3.5)
assert(rimF.frost:GetAlpha() == fa, "Dun Morogh frozen over, alpha " .. rimF.frost:GetAlpha())
-- the season arc: in mid-January the winter medallion stands near the left end, bright and larger;
-- the others rest, dimmed, further right; all of it below the minimap
do
	local path = ImmerseMeSeasonsYear
	assert(path and path._shown, "season arc shown")
	local rm = Minimap._w / 2
	local wi, sp = path.icons.winter, path.icons.spring
	local wp, spp = wi._point, sp._point
	assert(wp and wp[1] == "CENTER" and wp[2] == Minimap and wp[3] == "CENTER", "medallion placed round the minimap")
	assert(wp[4] < 0 and wp[4] < spp[4], "winter at the left, before spring: " .. wp[4] .. ", " .. spp[4])
	assert(wp[5] < -1.15 * rm and spp[5] < -1.15 * rm, "below the minimap and its coordinates")
	assert(wi._w > sp._w, "the current season's medallion is larger")
	assert(wi._color[1] == 1 and sp._color[1] < 1, "the others are dimmed")
	assert(wi._tc and wi._tc[3] == 0.5, "wintry medallions in a snowbound land (second row)")
	assert(wi._texture:find("yearicons_hd_alliance$"), "gold medallions")
	-- hovering it shows the season; leaving hides it
	path._scripts.OnEnter(path)
	assert(GameTooltip._owner == path and GameTooltip._shown, "tooltip on the season arc")
	path._scripts.OnLeave(path)
	assert(GameTooltip._shown == false, "tooltip gone on leave")
end
-- the frame and its particles follow the season and the land
local realTime = GetServerTime
GetServerTime = function() return os.time({ year = 2026, month = 10, day = 14, hour = 7, min = 30 }) end
each("OnEvent", "ZONE_CHANGED")
assert(w._texture:find("autumn_alliance$"), "autumn frame in October")
n, tex = particles()
assert(n == 14 and tex:find("winter_snow$"), "snowbound lands keep their snow in autumn")
GetRealZoneText = function() return "Elwynn Forest" end; GetZoneText = GetRealZoneText
each("OnEvent", "ZONE_CHANGED_NEW_AREA")
n, tex = particles()
assert(n == 11 and tex:find("season_particle_leaf$"), "Elwynn leaves")
GetRealZoneText = function() return "Dun Morogh" end; GetZoneText = GetRealZoneText
each("OnEvent", "ZONE_CHANGED_NEW_AREA")
GetServerTime = realTime
each("OnEvent", "ZONE_CHANGED")
-- what a /reload needs to carry on is in the saved variables
local mine = ImmerseMeSeasonsDB.chars and ImmerseMeSeasonsDB.chars["Thorin-Realm"]
assert(mine and mine.lastZone == "Dun Morogh", "last zone saved for this character")
assert(mine.resume and mine.resume.zone == "Dun Morogh" and mine.resume.on == true, "frost saved for this character")
-- another character logging in at an inn before the game reports the zone doesn't get Thorin's
UnitName = function() return "Anna" end
GetRealZoneText = function() return "" end; GetZoneText = GetRealZoneText; IsResting = function() return true end
each("OnEvent", "ZONE_CHANGED")
SlashCmdList.IMMERSEMESEASONS("debug")
local annaLine = chat[#chat]
assert(not annaLine:find("Dun Morogh"), "Anna doesn't inherit Thorin's zone: " .. annaLine)
UnitName = function() return "Thorin" end; IsResting = function() return false end
GetRealZoneText = function() return "Dun Morogh" end; GetZoneText = GetRealZoneText
each("OnEvent", "ZONE_CHANGED")
cursor[1] = 500 + 30; each("OnUpdate", 0.1)              -- come onto the rim from the map
cursor[1] = 500 + 75; each("OnUpdate", 0.1)
assert(GameTooltip._owner == ImmerseMeSeasonsRim and GameTooltip._lines > 5, "tooltip on the rim band")
cursor[1] = 500 + 30      -- map interior: tooltip must go
each("OnUpdate", 0.1)
assert(GameTooltip._shown == false, "no tooltip over the map interior")
cursor[1] = 500 + 75; GetMouseFoci = function() return { obj("MinimapZoomIn") } end
GameTooltip._owner = nil; GameTooltip._shown = true
each("OnUpdate", 0.1)
assert(GameTooltip._owner ~= ImmerseMeSeasonsRim, "no rim tooltip over a stock button")
SlashCmdList.IMMERSEMESEASONS("drift off")
assert(particles() == 0, "drift off stops every particle")
for _, t in ipairs(rimF.winterSnow) do assert(not t._shown, "drift off hides every particle") end
assert(rimF.winterCloth:IsActive(), "drift off leaves the pennant waving")
SlashCmdList.IMMERSEMESEASONS("drift on")
assert(particles() == 14, "drift on plays again")
SlashCmdList.IMMERSEMESEASONS("hide")
assert(particles() == 0 and not w._shown and not rimF.winterCloth:IsActive(), "hiding stops the frame and its motion")
SlashCmdList.IMMERSEMESEASONS("show")
assert(ImmerseMeSeasonsDB.calendar == "meteorological", "default calendar filled into an old DB")
SlashCmdList.IMMERSEMESEASONS("calendar astro")
assert(ImmerseMeSeasonsDB.calendar == "astronomical", "astro short form")
SlashCmdList.IMMERSEMESEASONS("calendar winter")
assert(ImmerseMeSeasonsDB.calendar == "astronomical", "bad value changes nothing")
assert(chat[#chat]:find("astronomical"), "bad value tells you the current calendar: " .. chat[#chat])
SlashCmdList.IMMERSEMESEASONS("calendar")
assert(chat[#chat]:find("astronomical"), "bare command reports: " .. chat[#chat])
SlashCmdList.IMMERSEMESEASONS("calendar meteorological")
assert(ImmerseMeSeasonsDB.calendar == "meteorological", "long form")
for _, c in ipairs({ "", "emote", "debug", "arc off", "frost off", "time local", "calendar met", "nudge 5 -3",
		"art horde", "art auto", "preview spring", "preview off", "motion off", "motion on", "cloth off", "cloth on",
		"drift off", "drift on", "hide", "show", "nonsense" }) do
	local before = #chat
	SlashCmdList.IMMERSEMESEASONS(c)
	local usage = chat[before + 1] and chat[before + 1]:find("/ims %- the season")
	assert((c == "nonsense") == (usage and true or false), "/ims " .. c .. " -> " .. tostring(chat[before + 1]))
end
-- the classic look is gone: there is nothing to switch to
SlashCmdList.IMMERSEMESEASONS("art classic")
assert(ImmerseMeSeasonsDB.winterArt == "auto" and chat[#chat]:find("auto | alliance | horde"), "no classic art: " .. chat[#chat])
local mark = #chat
SlashCmdList.IMMERSEMESEASONS("decor off")
assert(chat[mark + 1] and chat[mark + 1]:find("/ims %- the season"), "decor is no longer a command: it shows the usage")
for i = 1, 2000 do each("OnUpdate", 0.1) end   -- let the frost fade run
-- the season arc: "arc off" hid it, "nudge 5 -3" moved it from its place under the minimap
assert(ImmerseMeSeasonsDB.arcX == 5 and ImmerseMeSeasonsDB.arcY == -3, "nudge saved")
local path = ImmerseMeSeasonsYear
assert(path._shown == false, "arc off hides the season arc")
local pp = path._point
assert(pp and pp[1] == "CENTER" and pp[2] == Minimap and pp[4] == 5 and pp[5] < -3 - Minimap._w / 2,
	"season arc under the minimap, nudged")
SlashCmdList.IMMERSEMESEASONS("arc on")
assert(path._shown, "arc on shows it again")
-- an error inside a refresh is caught, not thrown every minute
local realState = ns.State
ns.State = function() error("boom") end
assert(pcall(each, "OnEvent", "ZONE_CHANGED"), "refresh errors are contained")
ns.State = realState
IsInInstance = function() return true end; GetRealZoneText = function() return "Zul'Farrak" end
local before = #chat
each("OnEvent", "ZONE_CHANGED_NEW_AREA"); SlashCmdList.IMMERSEMESEASONS("debug")
local line = chat[before + 1]
assert(line:find("zone Dun Morogh") and line:find("frost false"), line)
assert(chat[#chat]:find("last error: .*boom"), "debug shows the last refresh error: " .. chat[#chat])
-- the minimap's own buttons stay above the rim, so zoom still shows and clicks
assert(MinimapZoomIn:GetFrameLevel() > ImmerseMeSeasonsRim:GetFrameLevel(), "zoom in above the rim")
assert(MinimapZoomOut:GetFrameLevel() > ImmerseMeSeasonsRim:GetFrameLevel(), "zoom out above the rim")
IsInInstance = function() return false end; GetRealZoneText = function() return "Dun Morogh" end
each("OnEvent", "ZONE_CHANGED_NEW_AREA")
-- The faction frame: automatic selection, the waving pennant, particles and the opt-outs.
do
	local r = rimF
	UnitFactionGroup = function() return "Alliance" end
	each("OnEvent", "PLAYER_ENTERING_WORLD")
	assert(r.winterCloth:IsActive() and not w._shown and w._texture:find("winter_alliance$"), "auto Alliance")
	assert(w._tc[1] == 0 and w._tc[2] == 1 and w._tc[3] == 0 and w._tc[4] == 1, "full static Alliance texture")
	assert(#r.winterSnow == 14, "fourteen snowfall sprites")
	local uv = w._tc
	each("OnUpdate", 0.18)
	assert(w._tc == uv, "the full artwork UV remains fixed")
	local mesh = r.winterCloth
	assert(#mesh.regions == 46, "four static strips and 42 localized cloth cells")
	local moving
	for _, nd in ipairs(mesh.nodes) do if nd.weight > 0 then moving = nd break end end
	assert(moving, "fabric has deformable vertices")
	local was = moving.dx
	each("OnUpdate", 0.25)
	assert(math.abs(moving.dx - was) > 0.0001, "cloth moves over time")
	for i = 1, 4 do
		for _, pt in ipairs(mesh.regions[i]._vertices) do assert(pt[1] == 0 and pt[2] == 0, "metal remains fixed") end
	end
	assert(r.winterSnow[1]._w > 0.018 * Minimap._w * 1.3, "slightly larger snowfall")
	SlashCmdList.IMMERSEMESEASONS("wintercloth off")
	assert(w._shown and not mesh:IsActive(), "static full painting restored")
	for _, t in ipairs(r.winterSnow) do assert(t.ag:IsPlaying(), "cloth switch does not stop snow") end
	SlashCmdList.IMMERSEMESEASONS("wintercloth on")
	assert(mesh:IsActive(), "cloth restored")
	SlashCmdList.IMMERSEMESEASONS("wintermotion off")
	for _, t in ipairs(r.winterSnow) do assert(not t._shown and not t.ag:IsPlaying(), "snow disabled") end
	each("OnUpdate", 0.4)
	assert(w._tc == uv and w._shown and not r.winterCloth:IsActive(), "static scenery remains visible")
	SlashCmdList.IMMERSEMESEASONS("wintermotion on")
	UnitFactionGroup = function() return "Horde" end
	each("OnEvent", "PLAYER_ENTERING_WORLD")
	assert(r.winterCloth:IsActive() and not w._shown and w._texture:find("winter_horde$"), "auto Horde")
	assert(ImmerseMeSeasonsYear.line._texture:find("yeararc_hd_horde$"), "the iron rail")
	for _, t in ipairs(r.winterSnow) do assert(t._shown and t.ag:IsPlaying(), "Horde animated snow") end
	SlashCmdList.IMMERSEMESEASONS("wintermotion off")
	for _, t in ipairs(r.winterSnow) do assert(not t._shown and not t.ag:IsPlaying(), "snow stops with motion") end
	SlashCmdList.IMMERSEMESEASONS("wintermotion on")
	-- a square minimap skin: no round painting, no round frost; the arc stays
	GetMinimapShape = function() return "SQUARE" end
	each("OnEvent", "ZONE_CHANGED")
	assert(not w._shown and not r.winterCloth:IsActive() and not r.frost._shown and particles() == 0, "no frame on a square map")
	assert(ImmerseMeSeasonsYear._shown, "the arc still shows on a square map")
	GetMinimapShape = function() return "ROUND" end
	SlashCmdList.IMMERSEMESEASONS("winter alliance")
	assert(r.winterCloth:IsActive() and w._texture:find("winter_alliance$"), "manual Alliance")
	SlashCmdList.IMMERSEMESEASONS("winter auto")
	assert(r.winterCloth:IsActive() and w._texture:find("winter_horde$"), "return to automatic")
	-- Preview every faction/season without touching the calendar. The bright
	-- winter marker must stay on today's actual date during an art-only preview.
	local yr = ImmerseMeSeasonsYear
	assert(yr.icons.winter._texture:find("yearicons_hd_horde$"), "Horde medallions")
	local today = yr.icons.winter._point
	for _, faction in ipairs({ "alliance", "horde" }) do
		SlashCmdList.IMMERSEMESEASONS("art " .. faction)
		assert(yr.line._texture:find("yeararc_hd_" .. faction .. "$"), "matching rail")
		for _, season in ipairs({ "spring", "summer", "autumn", "winter" }) do
			SlashCmdList.IMMERSEMESEASONS("preview " .. season)
			assert(w._texture:find(season .. "_" .. faction .. "$"), "season preview texture")
			assert(mesh:IsActive() and mesh.key == season .. "_" .. faction, "season cloth mesh")
			assert(yr.icons.winter._point[4] == today[4] and yr.icons.winter._point[5] == today[5],
				"preview never changes current date")
			local kinds = { spring = "petal", summer = "pollen", autumn = "leaf", winter = "snow" }
			local counts = { spring = 10, summer = 8, autumn = 11, winter = 14 }
			local expected = season == "winter" and "winter_snow" or "season_particle_" .. kinds[season]
			local count, shown = particles()
			assert(count == counts[season] and shown:find(expected .. "$"), "seasonal particles for " .. season)
		end
	end
	SlashCmdList.IMMERSEMESEASONS("preview off")
	SlashCmdList.IMMERSEMESEASONS("art auto")
	assert(w._texture:find("winter_horde$"), "preview returns to actual season")

	-- If the real client rejects a mesh vertex at runtime, the whole painting
	-- stays available and snowfall remains independent.
	local broken
	for _, rgn in ipairs(mesh.regions) do
		if rgn.nodes then
			for _, nd in ipairs(rgn.nodes) do if nd.weight > 0 then broken = rgn break end end
		end
		if broken then break end
	end
	assert(broken, "active deforming Horde region")
	broken.SetVertexOffset = function() error("client rejected deformation") end
	each("OnUpdate", 0.2)
	assert(w._shown and not mesh:IsActive(), "safe static fallback")
	for _, t in ipairs(r.winterSnow) do assert(t._shown and t.ag:IsPlaying(), "snow unaffected by cloth failure") end

	GetServerTime = function() return os.time({ year = 2027, month = 7, day = 14, hour = 7, min = 30 }) end
	each("OnEvent", "ZONE_CHANGED")
	assert(w._shown and not r.winterCloth:IsActive() and w._texture:find("summer_horde$"), "summer frame even with the static cloth fallback")
end
-- Saved settings from 1.x: the classic art choice and the decor switch are gone
ImmerseMeSeasonsDB.winterArt, ImmerseMeSeasonsDB.decor = "classic", false
each("OnEvent", "ADDON_LOADED", "ImmerseMe_Seasons")
assert(ImmerseMeSeasonsDB.winterArt == "auto" and ImmerseMeSeasonsDB.decor == nil, "1.x settings migrate")
print("ui smoke: ok")
