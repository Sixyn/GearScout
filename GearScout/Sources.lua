local _, ns = ...

-- /gs sources (or the Sources button in /gs ui): checkboxes for where upgrades may come from.
-- Quest rewards, dungeon drops, Bind on Equip drops, and each dungeon on its own.
-- Saved per character. Items already in your bags always show.

local ROW_H = 22
local W, H = 340, 520

local f = CreateFrame("Frame", "GearScoutSources", UIParent, "BackdropTemplate")
f:SetSize(W, H)
f:SetPoint("CENTER", -220, 0)
f:SetFrameStrata("DIALOG")
f:SetToplevel(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:SetClampedToScreen(true)
f:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
f:SetBackdropColor(0.03, 0.03, 0.05, 0.95)
f:Hide()
tinsert(UISpecialFrames, "GearScoutSources")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 14, -12)
title:SetText("GearScout · Sources")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("TOPLEFT", 14, -34)
hint:SetWidth(W - 28)
hint:SetJustifyH("LEFT")
hint:SetText("Untick anything you don't want suggested on this character. Items in your bags always show.")

local function Tip(widget, head, body)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(head)
        GameTooltip:AddLine(body, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", GameTooltip_Hide)
end

local function Check(parent, text, y, x)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c:SetPoint("TOPLEFT", x or 12, y)
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
    c.label:SetText(text)
    return c
end

---------------------------------------------------------------------------
-- The main switches
---------------------------------------------------------------------------
local quests = Check(f, "Quest rewards", -62)
Tip(quests, "Quest rewards",
    "Rewards from quests, including quests in your log and quests given inside dungeons.")
quests:SetScript("OnClick", function(self) ns.SetShowsQuests(self:GetChecked()) end)

local dungeons = Check(f, "Dungeon drops", -86)
Tip(dungeons, "Dungeon drops",
    "Loot from dungeon bosses and mobs, all dungeons at once. To leave out just some dungeons, untick them below.")
dungeons:SetScript("OnClick", function(self) ns.SetShowsDungeons(self:GetChecked()) end)

local boe = Check(f, "Bind on Equip drops", -110, 32)
Tip(boe, "Bind on Equip drops",
    "Dungeon drops that are Bind on Equip, which groups often roll Need on or sell. Same as /gs boe and \"Hide BoE drops\" in /gs ui.")
boe:SetScript("OnClick", function(self) ns.SetHideBoE(not self:GetChecked()) end)

---------------------------------------------------------------------------
-- Each dungeon
---------------------------------------------------------------------------
local header = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
header:SetPoint("TOPLEFT", 16, -146)
header:SetText("Dungeons")

local allBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
allBtn:SetSize(70, 20)
allBtn:SetPoint("TOPRIGHT", -94, -142)
allBtn:SetText("All")
local noneBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
noneBtn:SetSize(70, 20)
noneBtn:SetPoint("LEFT", allBtn, "RIGHT", 6, 0)
noneBtn:SetText("None")

local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 10, -168)
scroll:SetPoint("BOTTOMRIGHT", -30, 40)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(W - 44, 1)
scroll:SetScrollChild(content)

local loading = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
loading:SetPoint("TOPLEFT", 6, -8)
loading:SetText("|cff808080Loading dungeons...|r")

local footer = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
footer:SetPoint("BOTTOMLEFT", 16, 16)
footer:SetWidth(W - 32)
footer:SetJustifyH("LEFT")

-- { { name = "The Deadmines", lo = 15, hi = 20 }, ... } sorted by level
local list = {}

local function BuildList(index)
    local byName = {}
    local function Add(name, lvl)
        if not name or name == "" then return end
        local d = byName[name]
        if not d then d = { name = name }; byName[name] = d end
        if lvl and lvl > 0 then
            d.lo = math.min(d.lo or lvl, lvl)
            d.hi = math.max(d.hi or lvl, lvl)
        end
    end
    for _, e in ipairs(index or {}) do
        if e.kind == "dungeon" then Add(e.place, e.ready) end
    end
    -- Dungeons you've looted gear in, even if the database doesn't know them
    for _, info in pairs(GearScoutDB.seen or {}) do
        if info.src and not info.src:find("^Quest") then Add(info.src) end
    end
    -- Keep dungeons you've hidden in the list even if they've dropped out of the data
    for _, name in ipairs(ns.HiddenDungeonNames()) do Add(name) end
    wipe(list)
    for _, d in pairs(byName) do list[#list + 1] = d end
    table.sort(list, function(a, b)
        local la, lb = a.lo or 999, b.lo or 999
        if la ~= lb then return la < lb end
        return a.name < b.name
    end)
end

local rows = {}
local function Row(i)
    if rows[i] then return rows[i] end
    local r = Check(content, "", -(i - 1) * ROW_H, 4)
    r.label:SetFontObject("GameFontHighlightSmall")
    r.level = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.level:SetPoint("RIGHT", content, "RIGHT", -6, 0)
    r.level:SetPoint("TOP", r, "TOP", 0, -6)
    r:SetScript("OnClick", function(self)
        ns.SetDungeonHidden(self.dungeon, not self:GetChecked())
    end)
    r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.dungeon or "?")
        GameTooltip:AddLine("Untick to leave out this dungeon's drops and the quests given inside it.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = r
    return r
end

local function Render()
    local showDungeons = ns.ShowsDungeons()
    quests:SetChecked(ns.ShowsQuests())
    dungeons:SetChecked(showDungeons)
    boe:SetChecked(GearScoutDB.hideBoE ~= true)
    boe:SetEnabled(showDungeons)
    boe.label:SetFontObject(showDungeons and "GameFontHighlight" or "GameFontDisable")

    for i, d in ipairs(list) do
        local r = Row(i)
        r.dungeon = d.name
        r.label:SetText(d.name)
        if d.lo then
            r.level:SetText(d.lo == d.hi and ("level %d"):format(d.lo) or ("level %d-%d"):format(d.lo, d.hi))
        else
            r.level:SetText("")
        end
        r:SetChecked(not ns.IsDungeonHidden(d.name))
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(#list * ROW_H, 1))
    allBtn:SetEnabled(#list > 0)
    noneBtn:SetEnabled(#list > 0)

    local summary = ns.SourcesSummary()
    if not showDungeons and #list > 0 then
        footer:SetText("|cffffd100Dungeon drops are off.|r Quests inside dungeons still show unless you untick the dungeon.")
    else
        footer:SetText(summary and ("|cffffd100" .. summary .. ".|r") or "|cff808080Showing everything.|r")
    end
end

local function Names()
    local out = {}
    for _, d in ipairs(list) do out[#out + 1] = d.name end
    return out
end
allBtn:SetScript("OnClick", function() ns.SetDungeonsHidden(Names(), false) end)
noneBtn:SetScript("OnClick", function() ns.SetDungeonsHidden(Names(), true) end)

local function Load()
    loading:SetShown(#list == 0)
    Render()
    ns.BuildIndex(function() end, function(index)
        BuildList(index)
        loading:SetShown(false)
        if f:IsShown() then Render() end
    end)
end

function ns.ShowSources()
    f:Show()
    f:Raise()
    Load()
end

function ns.ToggleSources()
    if f:IsShown() then f:Hide() else ns.ShowSources() end
end

-- Any change to a source: redraw, update the /gs ui button, rescan
local pending = false
function ns.OnSourcesChanged()
    if f:IsShown() then Render() end
    if ns.UpdateSourcesButton then ns.UpdateSourcesButton() end
    -- Several clicks in a row (or All / None) rescan once
    if pending then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        ns.RefreshAll()
    end)
end

-- The BoE box here and in /gs ui share one setting: keep this window in step
function ns.OnBoEChanged()
    if f:IsShown() then Render() end
end

---------------------------------------------------------------------------
-- Esc > Options > AddOns > GearScout: a button that opens this window
---------------------------------------------------------------------------
if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    pcall(function()
        local panel = CreateFrame("Frame")
        panel.name = "GearScout"
        local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        t:SetPoint("TOPLEFT", 16, -16)
        t:SetText("GearScout")
        local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
        d:SetWidth(560)
        d:SetJustifyH("LEFT")
        d:SetText("Choose where upgrades can come from: quest rewards, dungeon drops, Bind on Equip drops, and each dungeon on its own. Also /gs sources.")
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(160, 24)
        b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
        b:SetText("Gear sources...")
        b:SetScript("OnClick", function()
            if HideUIPanel and SettingsPanel then HideUIPanel(SettingsPanel) end
            ns.ShowSources()
        end)
        local b2 = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b2:SetSize(160, 24)
        b2:SetPoint("LEFT", b, "RIGHT", 8, 0)
        b2:SetText("Ignored items...")
        b2:SetScript("OnClick", function()
            if HideUIPanel and SettingsPanel then HideUIPanel(SettingsPanel) end
            ns.ShowIgnored()
        end)
        local category = Settings.RegisterCanvasLayoutCategory(panel, "GearScout")
        Settings.RegisterAddOnCategory(category)
    end)
end
