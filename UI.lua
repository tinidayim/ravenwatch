local _, ns = ...
local L = ns.L

local ICON = "Interface\\Icons\\Spell_Nature_RavenForm"
local W = 500
local KIND_ICON = {
  LEVEL = "Interface\\Icons\\Spell_Holy_HolyBolt",
  ZONE = "Interface\\Icons\\INV_Misc_Map_01",
  BOSS = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
  DEATH = "Interface\\Icons\\Ability_Rogue_FeignDeath",
  ITEM = "Interface\\Icons\\INV_Misc_Bag_08",
  SKILL = "Interface\\Icons\\INV_Misc_Book_11",
  MOUNT = "Interface\\Icons\\Ability_Mount_RidingHorse",
}

local function classColor(class, text)
  local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
  return c and ("|c" .. c.colorStr .. text .. "|r") or text
end

local function money(copper)
  if GetCoinTextureString then return GetCoinTextureString(copper or 0) end
  return math.floor((copper or 0) / 10000) .. "g"
end

-- Main window ---------------------------------------------------------------

local f = CreateFrame("Frame", "RavenwatchFrame", UIParent, "ButtonFrameTemplate")
f:SetSize(W + 60, 470)
f:SetPoint("CENTER")
f:SetFrameStrata("HIGH")
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:Hide()
tinsert(UISpecialFrames, "RavenwatchFrame")
if ButtonFrameTemplate_HideButtonBar then ButtonFrameTemplate_HideButtonBar(f) end
if f.SetTitle then f:SetTitle(L.TITLE) elseif f.TitleText then f.TitleText:SetText(L.TITLE) end
if f.SetPortraitToAsset then f:SetPortraitToAsset(ICON) end

local sf = CreateFrame("ScrollFrame", nil, f.Inset or f, "UIPanelScrollFrameTemplate")
sf:SetPoint("TOPLEFT", 6, -6)
sf:SetPoint("BOTTOMRIGHT", -28, 6)
local list = CreateFrame("Frame", nil, sf)
list:SetSize(W, 1)
sf:SetScrollChild(list)

local empty = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("TOP", 0, -40)
empty:SetWidth(W - 40)

local rows = {}
local function row(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Frame", nil, list)
  r:SetWidth(W)
  r:EnableMouse(true)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(30, 30)
  r.icon:SetPoint("TOPLEFT", 4, -4)
  r.title = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  r.title:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 0)
  r.title:SetJustifyH("LEFT")
  r.right = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  r.right:SetPoint("TOPRIGHT", -6, -3)
  r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.sub:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -3)
  r.sub:SetPoint("RIGHT", -6, 0)
  r.sub:SetJustifyH("LEFT")
  r.bar = CreateFrame("StatusBar", nil, r)
  r.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  r.bar:SetStatusBarColor(0.58, 0.0, 0.55)
  r.bar:SetHeight(6)
  r.bar:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, -16)
  r.bar:SetPoint("RIGHT", -6, 0)
  r.bar.bg = r.bar:CreateTexture(nil, "BACKGROUND")
  r.bar.bg:SetAllPoints()
  r.bar.bg:SetColorTexture(0, 0, 0, 0.5)
  r.line = r:CreateTexture(nil, "BACKGROUND")
  r.line:SetColorTexture(1, 0.82, 0, 0.12)
  r.line:SetHeight(1)
  r.line:SetPoint("BOTTOMLEFT")
  r.line:SetPoint("BOTTOMRIGHT")
  r:SetScript("OnEnter", function(self)
    if self.link then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.link)
      GameTooltip:Show()
    end
  end)
  r:SetScript("OnLeave", GameTooltip_Hide)
  rows[i] = r
  return r
end

local function fill(items)
  local y = 0
  for i, it in ipairs(items) do
    local r = row(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 0, -y)
    r:SetHeight(it.h)
    r.icon:SetTexture(it.icon)
    r.icon:SetShown(it.icon ~= nil)
    r.title:SetText(it.title)
    r.sub:SetText(it.sub or "")
    r.right:SetText(it.right or "")
    r.bar:SetShown(it.bar ~= nil)
    if it.bar then r.bar:SetMinMaxValues(0, 1); r.bar:SetValue(it.bar) end
    r.link = it.link
    r:Show()
    y = y + it.h
  end
  for i = #items + 1, #rows do rows[i]:Hide() end
  list:SetHeight(math.max(y, 1))
end

local function players()
  local out = { { name = L.YOU, chars = ns.DB.chars, log = ns.DB.log, updated = time(), me = true } }
  local names = {}
  for name in pairs(ns.Friends()) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local p = ns.Friends()[name]
    out[#out + 1] = { name = name, chars = p.chars or {}, log = p.log or {}, updated = p.updated }
  end
  return out
end

local function partyItems()
  local items = {}
  for _, p in ipairs(players()) do
    items[#items + 1] = { h = 26, title = "|cffffd100" .. p.name .. "|r", right = p.me and "" or L.UPDATED:format(ns.Ago(p.updated)) }
    local chars = {}
    for _, c in pairs(p.chars) do chars[#chars + 1] = c end
    table.sort(chars, function(a, b) return (a.seen or 0) > (b.seen or 0) end)
    for _, c in ipairs(chars) do
      local prof = {}
      for _, pr in ipairs(c.prof or {}) do prof[#prof + 1] = pr.n .. " " .. pr.r end
      local info = { c.race or "", c.zone or "", money(c.money) }
      if c.ilvl and c.ilvl > 0 then info[#info + 1] = L.ILVL:format(c.ilvl) end
      if #prof > 0 then info[#info + 1] = table.concat(prof, ", ") end
      local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[c.class or ""]
      items[#items + 1] = {
        h = 62,
        icon = coords and "Interface\\TargetingFrame\\UI-Classes-Circles" or ICON,
        coords = coords,
        title = classColor(c.class, c.name or "?") .. "  |cffffffff" .. (c.level or "?") .. "|r",
        sub = table.concat(info, "  ·  "),
        right = L.SEEN:format(ns.Ago(c.seen)),
        bar = (c.xpMax or 0) > 0 and c.xp / c.xpMax or nil,
      }
    end
  end
  return items
end

local function describe(e)
  if e.k == "LEVEL" then return L.E_LEVEL:format(e.l or 0) end
  if e.k == "ZONE" then return L.E_ZONE:format(e.n or "?") end
  if e.k == "BOSS" then return L.E_BOSS:format(e.n or "?") end
  if e.k == "DEATH" then return L.E_DEATH:format(e.z or "?") end
  if e.k == "ITEM" then return L.E_ITEM:format(e.lk or "?") end
  if e.k == "SKILL" then return L.E_SKILL:format(e.n or "?", e.r or 0) end
  if e.k == "MOUNT" then return L.E_MOUNT:format(e.n or "?") end
  return e.k
end

local function chronicleItems()
  local all = {}
  for _, p in ipairs(players()) do
    for _, e in ipairs(p.log) do all[#all + 1] = { e = e, p = p } end
  end
  table.sort(all, function(a, b) return a.e.t > b.e.t end)
  local items = {}
  for i = 1, math.min(#all, 150) do
    local e, p = all[i].e, all[i].p
    local c = p.chars[e.c] or {}
    local who = classColor(c.class, c.name or p.name)
    if not p.me then who = who .. " |cff9d9d9d(" .. p.name .. ")|r" end
    local icon = KIND_ICON[e.k]
    if e.k == "ITEM" and e.i and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(e.i) or icon end
    items[#items + 1] = { h = 42, icon = icon, title = who, sub = describe(e), right = ns.Ago(e.t), link = e.lk }
  end
  return items
end

local MEDAL = { "Interface\\Icons\\INV_Misc_Coin_01", "Interface\\Icons\\INV_Misc_Coin_03", "Interface\\Icons\\INV_Misc_Coin_05" }
local ORDER = { "LEVEL", "BOSS", "ITEM", "MOUNT", "ZONE", "SKILL", "DEATH" }

local function rivalryItems()
  local start = ns.WeekStart()
  local left = start + ns.WEEK - time()
  local board = ns.Rivalry(players(), start, start + ns.WEEK)
  local items = { { h = 26, title = "|cffffd100" .. L.WEEK .. "|r",
    right = L.RESETS:format(math.floor(left / 86400), math.floor(left % 86400 / 3600)) } }
  local scored = board[1].points > 0
  if scored then
    local rank = 0
    for i, s in ipairs(board) do
      if i == 1 or s.points ~= board[i - 1].points then rank = i end
      local deeds = {}
      for _, k in ipairs(ORDER) do
        if s.n[k] then deeds[#deeds + 1] = "|T" .. KIND_ICON[k] .. ":14|t " .. s.n[k] end
      end
      items[#items + 1] = { h = 42, icon = MEDAL[rank], title = rank .. ". " .. s.name,
        right = L.POINTS:format(s.points), sub = table.concat(deeds, "    ") }
    end
    items[#items + 1] = { h = 26, title = "|cffffd100" .. L.TITLES .. "|r" }
    for _, k in ipairs(ORDER) do
      local best, names = 0, {}
      for _, s in ipairs(board) do
        local n = s.n[k] or 0
        if n > best then best, names = n, { s.name } elseif n > 0 and n == best then names[#names + 1] = s.name end
      end
      if best > 0 then
        items[#items + 1] = { h = 36, icon = KIND_ICON[k], title = L["T_" .. k], sub = table.concat(names, ", ") .. "  (" .. best .. ")" }
      end
    end
  end
  local champ, pts = ns.Champions(ns.Rivalry(players(), start - ns.WEEK, start))
  if champ then items[#items + 1] = { h = 30, icon = MEDAL[1], title = L.LAST_CHAMP:format(champ), right = L.POINTS:format(pts) } end
  return items, scored
end

local TABS = { partyItems, chronicleItems, rivalryItems }

function ns.Refresh()
  if not f:IsShown() or not ns.DB then return end
  local items, scored = TABS[f.tab]()
  fill(items)
  for i, it in ipairs(items) do
    if it.coords then rows[i].icon:SetTexCoord(unpack(it.coords)) else rows[i].icon:SetTexCoord(0, 1, 0, 1) end
  end
  local msg = ""
  if f.tab == 1 and next(ns.Friends()) == nil then msg = L.NO_FRIENDS
  elseif f.tab == 2 and #items == 0 then msg = L.EMPTY_LOG
  elseif f.tab == 3 and not scored then msg = L.NO_DEEDS end
  empty:SetText(msg)
  empty:ClearAllPoints()
  empty:SetPoint("TOP", 0, -(list:GetHeight() + 24))
  f.tabs[1]:SetText(L.TAB_PARTY)
  f.tabs[2]:SetText(L.TAB_CHRONICLE)
  f.tabs[3]:SetText(L.TAB_RIVALRY)
  if f.lang and f.lang.GenerateMenu then f.lang:GenerateMenu() end
end

f.tabs = {}
for i = 1, 3 do
  local t = CreateFrame("Button", "RavenwatchFrameTab" .. i, f, "PanelTabButtonTemplate")
  t:SetID(i)
  if i == 1 then t:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 12, 2) else t:SetPoint("LEFT", f.tabs[i - 1], "RIGHT", -14, 0) end
  t:SetText(({ L.TAB_PARTY, L.TAB_CHRONICLE, L.TAB_RIVALRY })[i])
  if PanelTemplates_TabResize then PanelTemplates_TabResize(t, 0) end
  t:SetScript("OnClick", function()
    PanelTemplates_SetTab(f, i)
    f.tab = i
    sf:SetVerticalScroll(0)
    ns.Refresh()
  end)
  f.tabs[i] = t
end
PanelTemplates_SetNumTabs(f, 3)
PanelTemplates_SetTab(f, 1)
f.tab = 1
f:SetScript("OnShow", function() PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN); ns.Refresh() end)
f:SetScript("OnHide", function() PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE) end)

-- Language menu in the header. Uses the modern dropdown; if the client lacks it,
-- the slash command still works.
local ok, dd = pcall(CreateFrame, "DropdownButton", nil, f, "WowStyle1DropdownTemplate")
if ok and dd and dd.SetupMenu then
  dd:SetPoint("TOPRIGHT", -12, -28)
  dd:SetWidth(140)
  dd:SetupMenu(function(_, root)
    for _, code in ipairs(ns.LANGS) do
      root:CreateRadio(ns.LANG_NAMES[code], function() return ns.lang == code end, function() ns.ChooseLang(code) end)
    end
  end)
  f.lang = dd
end

function ns.Toggle() f:SetShown(not f:IsShown()) end

-- "While you were away" card -------------------------------------------------

local away = CreateFrame("Frame", "RavenwatchAway", UIParent, "BackdropTemplate")
away:SetWidth(440)
away:SetPoint("TOP", 0, -140)
away:SetFrameStrata("DIALOG")
away:SetBackdrop(BACKDROP_DIALOG_32_32)
away:Hide()
tinsert(UISpecialFrames, "RavenwatchAway")

away.icon = away:CreateTexture(nil, "ARTWORK")
away.icon:SetSize(40, 40)
away.icon:SetPoint("TOPLEFT", 22, -22)
away.icon:SetTexture(ICON)
away.title = away:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
away.title:SetPoint("LEFT", away.icon, "RIGHT", 12, 0)
away.body = away:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
away.body:SetPoint("TOPLEFT", away.icon, "BOTTOMLEFT", 0, -14)
away.body:SetWidth(396)
away.body:SetJustifyH("LEFT")
away.body:SetSpacing(4)

local close = CreateFrame("Button", nil, away, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -6, -6)
local open = CreateFrame("Button", nil, away, "UIPanelButtonTemplate")
open:SetSize(140, 24)
open:SetPoint("BOTTOMRIGHT", -20, 18)
open:SetScript("OnClick", function() away:Hide(); f:Show() end)

function ns.ShowAway(auto)
  local lines = ns.AwayLines(ns.lastOut or (time() - 3 * 86400))
  -- First login of a new week: crown last week's champion.
  local start = ns.WeekStart()
  if ns.lastOut and ns.lastOut < start then
    local champ, pts = ns.Champions(ns.Rivalry(players(), start - ns.WEEK, start))
    if champ then table.insert(lines, 1, "|T" .. MEDAL[1] .. ":14|t " .. L.LAST_CHAMP:format(champ) .. " (" .. L.POINTS:format(pts) .. ")") end
  end
  if auto and #lines == 0 then return end
  away.title:SetText(L.AWAY_TITLE)
  away.body:SetText(#lines > 0 and table.concat(lines, "\n") or L.AWAY_NONE)
  open:SetText(L.AWAY_OPEN)
  away:SetHeight(away.body:GetStringHeight() + 130)
  away:Show()
  PlaySound(SOUNDKIT.IG_QUEST_LOG_OPEN)
end
