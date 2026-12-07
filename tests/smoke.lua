-- Runs the addon outside the game against a fake WoW API.
-- Usage: lua tests/smoke.lua [path/to/Ravenwatch_Muninn/Data.lua]
-- It checks that every file loads, the events log what they should, and the
-- windows draw with a friend's data. It cannot check how things look.

local muninn = arg[1]
local say = print
local failures = 0
local function expect(ok, msg)
  if not ok then failures = failures + 1; say("FAIL: " .. msg) end
end

-- A frame that accepts any method call.
local frames = {}
local function stub(name)
  local o = { _shown = false, _h = 0, _scripts = {}, _events = {}, _text = "" }
  return setmetatable(o, { __index = function(t, k)
    local m = rawget(t, "_methods") and t._methods[k]
    return m or function() return stub() end
  end })
end
local function frame(name)
  local o = stub(name)
  o._methods = {
    Show = function(s) s._shown = true; if s._scripts.OnShow then s._scripts.OnShow(s) end end,
    Hide = function(s) s._shown = false end,
    IsShown = function(s) return s._shown end,
    SetShown = function(s, v) if v then s:Show() else s:Hide() end end,
    SetScript = function(s, ev, fn) s._scripts[ev] = fn end,
    RegisterEvent = function(s, ev) s._events[ev] = true end,
    SetHeight = function(s, h) s._h = h end,
    GetHeight = function(s) return s._h end,
    SetText = function(s, t) s._text = t end,
    GetText = function(s) return s._text end,
    GetStringHeight = function() return 40 end,
    CreateFontString = function() return frame() end,
    CreateTexture = function() return frame() end,
  }
  if name then _G[name] = o end
  frames[#frames + 1] = o
  return o
end

local clock = 1796630000
time = function() return clock end
CreateFrame = function(_, name) return frame(name) end
UIParent = frame()
UISpecialFrames = {}
tinsert = table.insert
unpack = table.unpack
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
PlaySound = function() end
BACKDROP_DIALOG_32_32 = {}
GameTooltip = stub()
GameTooltip_Hide = function() end
GetCoinTextureString = function(c) return math.floor(c / 10000) .. "g" end
RAID_CLASS_COLORS = { DRUID = { colorStr = "ffff7c0a" }, PALADIN = { colorStr = "fff48cba" } }
CLASS_ICON_TCOORDS = { DRUID = { 0, 1, 0, 1 }, PALADIN = { 0, 1, 0, 1 } }
PanelTemplates_SetNumTabs = function() end
PanelTemplates_SetTab = function() end
SlashCmdList = {}
C_Timer = { After = function(_, fn) fn() end }
local printed = {}
print = function(s) printed[#printed + 1] = s end

local level, zone, bagItem = 20, "Teldrassil", nil
UnitGUID = function() return "Player-1-AAAA" end
UnitName = function() return "Sen" end
UnitClass = function() return "Druid", "DRUID" end
UnitRace = function() return "Night Elf" end
UnitLevel = function() return level end
UnitXP = function() return 500 end
UnitXPMax = function() return 1000 end
GetXPExhaustion = function() return nil end
GetRealZoneText = function() return zone end
GetRealmName = function() return "Forever" end
GetMoney = function() return 110500 end
GetAverageItemLevel = function() return 18.4, 17.9 end
GetProfessions = function() return nil, 7, nil, nil, 9 end   -- holes on purpose
local herb = 149
GetProfessionInfo = function(i) if i == 7 then return "Herbalism", 0, herb, 300 else return "Cooking", 0, 40, 75 end end
NUM_BAG_SLOTS = 0
C_Container = {
  GetContainerNumSlots = function() return 1 end,
  GetContainerItemInfo = function() return bagItem end,
}
GetInventoryItemID = function() return nil end
C_MountJournal = { GetMountInfoByID = function() return "Swift Frostsaber" end }
C_Item = { GetItemIconByID = function() return 134400 end }
local SECRET = {}
issecretvalue = function(v) return v == SECRET end
local clientLocale = "enUS"
GetLocale = function() return clientLocale end
date = os.date
-- The weekly reset was 50 seconds ago, so Elif's news below belongs to last week.
local reset = clock - 50 + 7 * 86400
C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return reset - clock end }

-- Friend data, as Huginn writes it.
if muninn then
  dofile(muninn)
else
  RavenwatchMuninn = { players = { Elif = { updated = clock - 60, chars = {}, log = {
    { id = "x:1", t = clock - 100, k = "LEVEL", l = 22, z = "Duskwood", c = "g" } } } } }
end

local ns = {}
for _, file in ipairs({ "Locale.lua", "Core.lua", "UI.lua" }) do
  local chunk = assert(loadfile(file))
  chunk("Ravenwatch", ns)
end

-- Every language has every text, with the same %-placeholders as English.
for code, t in pairs(ns.strings) do
  expect(ns.LANG_NAMES[code], code .. " is missing from the language menu")
  for k, en in pairs(ns.strings.en) do
    expect(t[k], code .. " lacks " .. k)
    local function marks(str) local m = {} for x in (str or ""):gmatch("%%%a") do m[#m + 1] = x end return table.concat(m) end
    local a, b = marks(en), marks(t[k])
    expect(a == b, code .. "." .. k .. " placeholders " .. b .. " ~= " .. a)
  end
end
clientLocale = "deDE"; ns.SetLang(nil)
expect(ns.lang == "de", "follows a German client")
clientLocale = "enUS"; ns.SetLang(nil)

local eventFrame
for _, f in ipairs(frames) do if f._events.PLAYER_LOGIN then eventFrame = f end end
local function fire(ev, ...) eventFrame._scripts.OnEvent(eventFrame, ev, ...) end

RavenwatchDB = { lastOut = clock - 86400 * 365 }  -- last played a year ago
fire("PLAYER_LOGIN")
local DB = RavenwatchDB
expect(DB.install and #DB.log == 0, "first login on a character must not log anything")
expect(DB.chars["Player-1-AAAA"].level == 20, "snapshot has the level")
expect(#DB.chars["Player-1-AAAA"].prof == 2, "professions with nil holes are all read")

local away = _G.RavenwatchAway
expect(away:IsShown(), "away card shows when a friend has news")
expect((away.body:GetText() or ""):find("Elif"), "away card names the friend: " .. tostring(away.body:GetText()))
if not muninn then
  expect(away.body:GetText():find("Last week's champion: Elif", 1, true), "new week crowns last week's champion")
end

clock = clock + 10
level = 21; fire("PLAYER_LEVEL_UP", 21)
zone = "Darkshore"; fire("ZONE_CHANGED_NEW_AREA")
fire("ZONE_CHANGED_NEW_AREA")                                   -- same zone again: no new event
fire("ENCOUNTER_END", 1, "Thane Grimbeard", 1, 5, 1)
fire("ENCOUNTER_END", 2, SECRET, 1, 5, SECRET)                  -- secret values are skipped
bagItem = { itemID = 99, quality = 3, hyperlink = "|cff0070dd|Hitem:99|h[Blue]|h|r" }
fire("BAG_UPDATE_DELAYED"); fire("BAG_UPDATE_DELAYED")          -- logged once
bagItem = { itemID = 98, quality = 2 }; fire("BAG_UPDATE_DELAYED") -- green: ignored
herb = 151; fire("SKILL_LINES_CHANGED")                         -- crossed 150
fire("PLAYER_DEAD")
fire("NEW_MOUNT_ADDED", 5)

local kinds = {}
for _, e in ipairs(DB.log) do kinds[#kinds + 1] = e.k end
expect(table.concat(kinds, ",") == "LEVEL,ZONE,BOSS,ITEM,SKILL,DEATH,MOUNT", "logged kinds: " .. table.concat(kinds, ","))
expect(DB.log[1].id ~= DB.log[2].id and DB.log[1].id:find("^" .. DB.install), "ids are unique and carry the install code")

-- Weekly rivalry: points, ties, bad entries, last week left out.
local ws = ns.WeekStart()
expect(ws == clock - 50 - 10, "week starts at the weekly reset")
local board = ns.Rivalry({
  { name = "B", log = { { t = ws + 3, k = "DEATH" }, { t = ws + 4, k = "ZONE" }, { k = "LEVEL" }, { t = "x", k = "BOSS" } } },
  { name = "A", log = { { t = ws + 1, k = "LEVEL" }, { t = ws + 2, k = "BOSS" }, { t = ws - 5, k = "LEVEL" } } },
  { name = "C", log = { { t = ws + 1, k = "LEVEL" }, { t = ws + 9, k = "BOSS" } } },
}, ws, ws + ns.WEEK)
expect(board[1].points == 15 and board[3].name == "B" and board[3].points == 2 and board[3].n.DEATH == 1, "rivalry points")
expect(ns.Champions(board) == "A & C", "a tie shares the crown")
expect(ns.Champions(ns.Rivalry({ { name = "A", log = {} } }, ws, ws + 1)) == nil, "nobody scored, no champion")
local saved = C_DateAndTime; C_DateAndTime = nil
local mon = os.date("*t", ns.WeekStart())
expect(mon.wday == 2 and mon.hour == 0 and mon.min == 0 and mon.sec == 0, "without the reset API the week starts Monday 00:00")
C_DateAndTime = saved

SlashCmdList.RAVENWATCH("")
expect(_G.RavenwatchFrame:IsShown(), "/ravenwatch opens the window")
_G.RavenwatchFrameTab3._scripts.OnClick()
local top
for _, fr in ipairs(frames) do if fr._text == "1. You" then top = fr end end
expect(top, "rivalry tab ranks you first this week")
_G.RavenwatchFrameTab2._scripts.OnClick()

for i = 1, 700 do fire("PLAYER_DEAD") end
expect(#DB.log == 600, "log is capped at 600, got " .. #DB.log)

SlashCmdList.RAVENWATCH("lang tr")
expect(DB.lang == "tr" and ns.L.TAB_PARTY == "Yoldaşlar", "language switches to Turkish")
SlashCmdList.RAVENWATCH("away")
SlashCmdList.RAVENWATCH("nonsense")
expect(printed[#printed]:find("/ravenwatch"), "unknown command prints help")

fire("PLAYER_LOGOUT")
expect(DB.lastOut == clock, "logout stamps the time")

if failures > 0 then say(failures .. " check(s) failed") os.exit(1) end
say("smoke ok: " .. #DB.log .. " events, friends: " .. (away.body:GetText() or ""))
