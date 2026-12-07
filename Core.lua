local ADDON, ns = ...
local L = ns.L

local MAX_LOG = 600      -- events kept per account; older ones fall off
local SKILL_STEP = 25    -- log a profession every 25 points

local DB, me

-- Midnight-era clients can hand addons "secret" values; treat them as unknown.
local function safe(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

local function zone()
  return safe(GetRealZoneText()) or ""
end

local function charState()
  local guid = UnitGUID("player")
  DB.state[guid] = DB.state[guid] or { items = {}, zones = {}, skills = {} }
  return DB.state[guid]
end

function ns.Log(kind, data)
  DB.seq = DB.seq + 1
  local e = { id = DB.install .. ":" .. DB.seq, t = time(), c = UnitGUID("player"), k = kind, z = zone(), l = UnitLevel("player") }
  for k, v in pairs(data or {}) do e[k] = v end
  DB.log[#DB.log + 1] = e
  while #DB.log > MAX_LOG do table.remove(DB.log, 1) end
  if ns.Refresh then ns.Refresh() end
end

local function professions()
  local out = {}
  if not GetProfessions then return out end
  local list = { GetProfessions() }   -- may contain nil holes
  for i = 1, 5 do
    if list[i] then
      local name, _, rank, maxRank = GetProfessionInfo(list[i])
      if name then out[#out + 1] = { n = name, r = rank, m = maxRank } end
    end
  end
  return out
end

local function snapshot()
  local guid = UnitGUID("player")
  if not guid then return end
  local c = DB.chars[guid] or {}
  DB.chars[guid] = c
  local _, class = UnitClass("player")
  c.name, c.realm, c.class, c.race = UnitName("player"), GetRealmName(), class, UnitRace("player")
  c.level, c.xp, c.xpMax, c.rested = UnitLevel("player"), UnitXP("player"), UnitXPMax("player"), GetXPExhaustion() or 0
  c.zone, c.money, c.seen = zone(), GetMoney(), time()
  if GetAverageItemLevel then c.ilvl = math.floor((select(2, GetAverageItemLevel())) or 0) end
  c.prof = professions()
end

local function checkSkills(seed)
  local skills = charState().skills
  for _, p in ipairs(professions()) do
    local old = skills[p.n]
    if not seed and old and math.floor(p.r / SKILL_STEP) > math.floor(old / SKILL_STEP) then
      ns.Log("SKILL", { n = p.n, r = p.r })
    end
    skills[p.n] = p.r
  end
end

-- Rare or better items seen for the first time on this character. Works inside
-- instances too, where loot chat is hidden from addons. The seen-set lives in
-- SavedVariables, so logging out mid-dungeon loses nothing.
local function each(fn)
  local nb = NUM_BAG_SLOTS or 4
  for bag = 0, nb do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info then fn(info.itemID, info.quality, info.hyperlink) end
    end
  end
  for slot = 1, 19 do
    local id = GetInventoryItemID("player", slot)
    if id then fn(id, GetInventoryItemQuality("player", slot), GetInventoryItemLink("player", slot)) end
  end
end

local function checkItems(seed)
  local seen = charState().items
  each(function(id, quality, link)
    if id and not seen[id] and (quality or 0) >= 3 then
      seen[id] = true
      if not seed then ns.Log("ITEM", { i = id, q = quality, lk = link }) end
    end
  end)
end

local function checkZone(seed)
  local z, zones = zone(), charState().zones
  if z ~= "" and not zones[z] then
    zones[z] = true
    if not seed then ns.Log("ZONE", { n = z }) end
  end
end

local function newInstall()
  local s = string.format("%x", time())
  for _ = 1, 4 do s = s .. string.char(math.random(97, 122)) end
  return s
end

local handlers = {}

function handlers.PLAYER_LOGIN()
  RavenwatchDB = RavenwatchDB or {}
  DB = RavenwatchDB
  DB.install = DB.install or newInstall()
  DB.seq, DB.log, DB.chars, DB.state = DB.seq or 0, DB.log or {}, DB.chars or {}, DB.state or {}
  ns.SetLang(DB.lang)
  ns.DB = DB
  ns.lastOut = DB.lastOut          -- previous session end, before we overwrite it
  local fresh = not DB.state[UnitGUID("player")]
  snapshot(); checkZone(fresh); checkItems(fresh); checkSkills(fresh)
  if ns.ShowAway then C_Timer.After(4, function() ns.ShowAway(true) end) end
end

function handlers.PLAYER_LOGOUT()
  snapshot()
  DB.lastOut = time()
end

function handlers.PLAYER_LEVEL_UP(level)
  ns.Log("LEVEL", { l = level })
  snapshot()
end

function handlers.ZONE_CHANGED_NEW_AREA() checkZone(); snapshot() end
function handlers.BAG_UPDATE_DELAYED() checkItems() end
function handlers.PLAYER_EQUIPMENT_CHANGED() checkItems(); snapshot() end
function handlers.SKILL_LINES_CHANGED() checkSkills() end
function handlers.PLAYER_DEAD() ns.Log("DEATH") end
function handlers.PLAYER_MONEY() snapshot() end
function handlers.PLAYER_XP_UPDATE() snapshot() end

function handlers.ENCOUNTER_END(_, name, _, size, success)
  name, success = safe(name), safe(success)
  if name and success == 1 then ns.Log("BOSS", { n = name, s = safe(size) }) end
end

function handlers.NEW_MOUNT_ADDED(mountID)
  local name = C_MountJournal and C_MountJournal.GetMountInfoByID(mountID)
  if name then ns.Log("MOUNT", { n = name }) end
end

local f = CreateFrame("Frame")
for ev in pairs(handlers) do f:RegisterEvent(ev) end
f:SetScript("OnEvent", function(_, ev, ...)
  if ev ~= "PLAYER_LOGIN" and not DB then return end
  handlers[ev](...)
end)

-- Friends' data, written by Huginn into the Ravenwatch_Muninn addon. Read-only here.
function ns.Friends()
  return (RavenwatchMuninn and RavenwatchMuninn.players) or {}
end

function ns.Ago(t)
  local d = time() - (t or 0)
  if d < 60 then return L.NOW end
  if d < 3600 then return L.MIN:format(math.floor(d / 60)) end
  if d < 86400 then return L.HOUR:format(math.floor(d / 3600)) end
  return L.DAY:format(math.floor(d / 86400))
end

-- One line per friend: what they did after `since`.
function ns.AwayLines(since)
  local lines = {}
  for name, p in pairs(ns.Friends()) do
    local lv1, lv2, bosses, deaths, items, last = nil, nil, 0, 0, {}, nil
    for _, e in ipairs(p.log or {}) do
      if e.t > since then
        last = e
        if e.k == "LEVEL" then lv1 = lv1 or e.l - 1; lv2 = e.l
        elseif e.k == "BOSS" then bosses = bosses + 1
        elseif e.k == "DEATH" then deaths = deaths + 1
        elseif e.k == "ITEM" and #items < 2 then items[#items + 1] = e.lk
        end
      end
    end
    if last then
      local parts = {}
      if lv1 then parts[#parts + 1] = L.LEVEL_RANGE:format(lv1, lv2) end
      if bosses > 0 then parts[#parts + 1] = L.BOSSES:format(bosses) end
      if deaths > 0 then parts[#parts + 1] = L.DEATHS:format(deaths) end
      for _, lk in ipairs(items) do parts[#parts + 1] = lk end
      if last.z and last.z ~= "" then parts[#parts + 1] = L.NOW_IN:format(last.z) end
      lines[#lines + 1] = "|cffffd100" .. name .. "|r: " .. table.concat(parts, ", ")
    end
  end
  table.sort(lines)
  return lines
end

-- Weekly rivalry ------------------------------------------------------------

ns.WEEK = 7 * 86400
-- Points per deed. Deaths score nothing; they only earn a title.
ns.POINTS = { LEVEL = 10, BOSS = 5, MOUNT = 5, ITEM = 3, ZONE = 2, SKILL = 1 }

-- The week starts at the game's weekly reset, so friends on one region agree.
-- Without that API: Monday 00:00 local time.
function ns.WeekStart()
  local now = time()
  local left = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset and safe(C_DateAndTime.GetSecondsUntilWeeklyReset())
  if left and left > 0 then return now + left - ns.WEEK end
  local d = date("*t", now)
  return now - ((d.wday + 5) % 7) * 86400 - d.hour * 3600 - d.min * 60 - d.sec
end

-- Deeds and points of each player in [from, to), best first.
function ns.Rivalry(players, from, to)
  local board = {}
  for _, p in ipairs(players) do
    local s = { name = p.name, points = 0, n = {} }
    for _, e in ipairs(p.log or {}) do
      local t = tonumber(e.t)
      if t and t >= from and t < to and e.k then
        s.n[e.k] = (s.n[e.k] or 0) + 1
        s.points = s.points + (ns.POINTS[e.k] or 0)
      end
    end
    board[#board + 1] = s
  end
  table.sort(board, function(a, b)
    if a.points ~= b.points then return a.points > b.points end
    return a.name < b.name
  end)
  return board
end

-- "A" or "A & B" for first place and their points; nil when nobody scored.
function ns.Champions(board)
  local top = board[1] and board[1].points or 0
  if top == 0 then return nil end
  local names = {}
  for _, s in ipairs(board) do if s.points == top then names[#names + 1] = s.name end end
  return table.concat(names, " & "), top
end

function ns.ChooseLang(code)
  if not ns.SetLang(code) then return false end
  DB.lang = code
  print("|cffb48cffRavenwatch|r " .. L.LANG_SET:format(ns.LANG_NAMES[ns.lang]))
  if ns.Refresh then ns.Refresh() end
  return true
end

SLASH_RAVENWATCH1 = "/ravenwatch"
SLASH_RAVENWATCH2 = "/rwatch"
SlashCmdList.RAVENWATCH = function(msg)
  local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(%S*)")
  if cmd == "away" then ns.ShowAway(false)
  elseif cmd == "lang" and ns.ChooseLang(arg) then
  elseif cmd == "" then ns.Toggle()
  else print("|cffb48cffRavenwatch|r " .. L.HELP) end
end

function Ravenwatch_Toggle() ns.Toggle() end
