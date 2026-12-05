local _, ns = ...

-- /gs ui — one row per gear slot: what you're wearing, then the two best
-- upgrades and where to get them.

local SLOTS = {
    { id = 1,  name = "Head",      key = "HeadSlot" },
    { id = 2,  name = "Neck",      key = "NeckSlot" },
    { id = 3,  name = "Shoulders", key = "ShoulderSlot" },
    { id = 15, name = "Back",      key = "BackSlot" },
    { id = 5,  name = "Chest",     key = "ChestSlot" },
    { id = 9,  name = "Wrists",    key = "WristSlot" },
    { id = 10, name = "Hands",     key = "HandsSlot" },
    { id = 6,  name = "Waist",     key = "WaistSlot" },
    { id = 7,  name = "Legs",      key = "LegsSlot" },
    { id = 8,  name = "Feet",      key = "FeetSlot" },
    { id = 11, name = "Rings",     key = "Finger0Slot",  pair = 12 },
    { id = 13, name = "Trinkets",  key = "Trinket0Slot", pair = 14 },
    { id = 16, name = "Main Hand", key = "MainHandSlot" },
    { id = 17, name = "Off Hand",  key = "SecondaryHandSlot" },
    { id = 18, name = "Ranged",    key = "RangedSlot" },
}

local ROW_H, LABEL_W, CELL_W, GAP = 56, 80, 246, 6
local WIDTH = 16 + LABEL_W + 3 * (CELL_W + GAP) + 30
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local f = CreateFrame("Frame", "GearScoutBrowser", UIParent, "BackdropTemplate")
f:SetSize(WIDTH, 690)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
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
tinsert(UISpecialFrames, "GearScoutBrowser")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 14, -12)

local roleBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
roleBtn:SetSize(230, 22)
roleBtn:SetPoint("TOPRIGHT", -36, -10)
roleBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Scoring role")
    GameTooltip:AddLine("Click to cycle: Auto (from your talents), then each role.", 1, 1, 1, true)
    if ns.profile and ns.StatRanking then
        local parts = {}
        for i, e in ipairs(ns.StatRanking(ns.profile)) do
            if i > 6 then break end
            parts[#parts + 1] = ns.STAT_LABEL[e[1]] or e[1]
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Scoring as " .. (ns.profile.label or "?"), 1, 0.82, 0, true)
        GameTooltip:AddLine("Priority: " .. table.concat(parts, " > "), 1, 1, 1, true)
        GameTooltip:AddLine("Main hand: " .. ns.MainHandLabel(), 1, 1, 1, true)
        GameTooltip:AddLine("Change with /gs stats, /gs weapons or /gs pvp", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end)
roleBtn:SetScript("OnLeave", GameTooltip_Hide)

-- Hide Bind on Equip drops (same setting as /gs boe)
local hideBoE = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
hideBoE:SetSize(24, 24)
hideBoE:SetPoint("RIGHT", roleBtn, "LEFT", -110, 0)
local boeText = hideBoE:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
boeText:SetPoint("LEFT", hideBoE, "RIGHT", 2, 0)
boeText:SetText("Hide BoE drops")
hideBoE:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Hide Bind on Equip drops")
    GameTooltip:AddLine("Leaves out dungeon drops that are Bind on Equip, which groups often roll Need on or sell. Quest rewards and items in your bags always show. Same as /gs boe.", 1, 1, 1, true)
    GameTooltip:Show()
end)
hideBoE:SetScript("OnLeave", GameTooltip_Hide)
hideBoE:SetScript("OnClick", function(self) ns.SetHideBoE(self:GetChecked()) end)

-- PvP weights (same setting as /gs pvp)
local pvp = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
pvp:SetSize(24, 24)
pvp:SetPoint("RIGHT", hideBoE, "LEFT", -40, 0)
local pvpText = pvp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pvpText:SetPoint("LEFT", pvp, "RIGHT", 2, 0)
pvpText:SetText("PvP")
pvp:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("PvP stat weights")
    GameTooltip:AddLine("Players are easier to hit than bosses, so Hit and Expertise count for less, and Stamina and Crit count for more. Same as /gs pvp.", 1, 1, 1, true)
    GameTooltip:Show()
end)
pvp:SetScript("OnLeave", GameTooltip_Hide)
pvp:SetScript("OnClick", function(self)
    ns.SetPvP(self:GetChecked())
    ns.Rescore()
end)

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

-- Column headers
local function Header(text, x)
    local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h:SetPoint("TOPLEFT", x, -132)
    h:SetText(text)
end
Header("Slot", 14)
Header("You're wearing", 14 + LABEL_W)
Header("|cff00ff00Upgrade 1|r", 14 + LABEL_W + (CELL_W + GAP))
Header("|cff00ff00Upgrade 2|r", 14 + LABEL_W + 2 * (CELL_W + GAP))

local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 10, -152)
scroll:SetPoint("BOTTOMRIGHT", -30, 42)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(WIDTH - 40, #SLOTS * ROW_H)
scroll:SetScrollChild(content)

local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 14, 12)
status:SetWidth(WIDTH - 560) -- leave room for the buttons on the right; wraps to two lines
status:SetJustifyH("LEFT")

local rescan = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
rescan:SetSize(90, 22)
rescan:SetPoint("BOTTOMRIGHT", -12, 10)
rescan:SetText("Rescan")

local onlyUp = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
onlyUp:SetSize(24, 24)
onlyUp:SetPoint("RIGHT", rescan, "LEFT", -150, 0)
local onlyText = onlyUp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
onlyText:SetPoint("LEFT", onlyUp, "RIGHT", 2, 0)
onlyText:SetText("Only slots with upgrades")

-- Ignored items (same as /gs ignored)
local ignoredBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
ignoredBtn:SetSize(110, 22)
ignoredBtn:SetPoint("RIGHT", onlyUp, "LEFT", -16, 0)
ignoredBtn:SetScript("OnClick", function() ns.ToggleIgnored() end)
ignoredBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Ignored items")
    GameTooltip:AddLine("Items you've told GearScout not to suggest. Right-click any upgrade to ignore it. Same as /gs ignored.", 1, 1, 1, true)
    GameTooltip:Show()
end)
ignoredBtn:SetScript("OnLeave", GameTooltip_Hide)
function ns.UpdateIgnoredButton()
    local n = ns.IgnoredCount and ns.IgnoredCount() or 0
    ignoredBtn:SetText(n > 0 and ("Ignored (%d)"):format(n) or "Ignored")
end

-- Gear sources: quests, dungeon drops, each dungeon (same as /gs sources)
local sourcesBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
sourcesBtn:SetSize(110, 22)
sourcesBtn:SetPoint("RIGHT", ignoredBtn, "LEFT", -6, 0)
sourcesBtn:SetText("Sources")
sourcesBtn:SetScript("OnClick", function() ns.ToggleSources() end)
sourcesBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Gear sources")
    GameTooltip:AddLine("Checkboxes for where upgrades can come from: quest rewards, dungeon drops, and each dungeon on its own. Same as /gs sources.", 1, 1, 1, true)
    local summary = ns.SourcesSummary and ns.SourcesSummary()
    if summary then GameTooltip:AddLine(summary, 1, 0.82, 0, true) end
    GameTooltip:Show()
end)
sourcesBtn:SetScript("OnLeave", GameTooltip_Hide)
function ns.UpdateSourcesButton()
    local hiding = ns.SourcesSummary and ns.SourcesSummary()
    sourcesBtn:SetText(hiding and "Sources |cffffd100*|r" or "Sources")
end

---------------------------------------------------------------------------
-- Summary strip: biggest upgrade, and the best places to go
---------------------------------------------------------------------------
local SUMMARY_Y, SUMMARY_H = -40, 84
local function Box(x, w)
    local b = CreateFrame("Frame", nil, f, "BackdropTemplate")
    b:SetPoint("TOPLEFT", x, SUMMARY_Y)
    b:SetSize(w, SUMMARY_H)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    b:SetBackdropColor(0.1, 0.35, 0.1, 0.18)
    return b
end
local LEFT_W = 300
local bigBox = Box(14, LEFT_W)
local placeBox = Box(14 + LEFT_W + 10, WIDTH - 14 - LEFT_W - 10 - 14)

local function Label(parent, text)
    local l = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    l:SetPoint("TOPLEFT", 8, -6)
    l:SetText(text)
    return l
end
Label(bigBox, "Biggest upgrade")
Label(placeBox, "Best places to go")

-- Biggest upgrade: icon, name, gain, source
local big = CreateFrame("Button", nil, bigBox)
big:SetPoint("TOPLEFT", 8, -24)
big:SetSize(LEFT_W - 16, 54)
big.icon = big:CreateTexture(nil, "ARTWORK")
big.icon:SetSize(36, 36)
big.icon:SetPoint("TOPLEFT", 0, -4)
local function BigLine(font, y)
    local fs = big:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", big.icon, "TOPRIGHT", 6, y)
    fs:SetWidth(LEFT_W - 16 - 44)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end
big.name = BigLine("GameFontNormalSmall", 0)
big.line2 = BigLine("GameFontHighlightSmall", -13)
big.line3 = BigLine("GameFontDisableSmall", -25)
big:SetScript("OnEnter", function(self)
    if not self.link then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    ns.forceTooltip = true
        GameTooltip:SetHyperlink(self.link)
        ns.forceTooltip = nil
    GameTooltip:Show()
    ns.AddSourceToTooltip(GameTooltip, self.src, self.later)
end)
big:SetScript("OnLeave", GameTooltip_Hide)
big:RegisterForClicks("LeftButtonUp", "RightButtonUp")
big:SetScript("OnClick", function(self, button)
    if not self.link then return end
    if button == "RightButton" then return ns.ItemMenu(self, self.link) end
    if IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link)
    elseif IsModifiedClick("DRESSUP") then DressUpItemLink(self.link)
        else ns.ExplainItem(self.link) end
end)

-- Best places: up to three lines; hover one to see every upgrade there
local placeLines = {}
for i = 1, 3 do
    local b = CreateFrame("Button", nil, placeBox)
    b:SetPoint("TOPLEFT", 8, -24 - (i - 1) * 18)
    b:SetSize(placeBox:GetWidth() - 16, 18)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetAllPoints()
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b:SetScript("OnEnter", function(self)
        local P = self.place
        if not P then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(P.name)
        GameTooltip:AddLine(("%d slot%s, |cff00ff00+%.1f|r score in total"):format(P.count, P.count == 1 and "" or "s", P.total), 1, 1, 1)
        for _, v in ipairs(P.items) do
            local right = ("|cff00ff00+%.1f|r %s"):format(v.gain, ns.SLOT_NAME[v.slot] or "")
            if v.later then right = right .. (" |cffffd100(lvl %d)|r"):format(v.later) end
            GameTooltip:AddDoubleLine(v.link, right)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    placeLines[i] = b
end

local function ShowSummary(extra)
    local v = extra and extra.biggest
    if v then
        big.link, big.src, big.later = v.link, v.src, v.later
        big.icon:SetTexture(v.icon)
        big.icon:SetDesaturated(false)
        big.name:SetText(v.link)
        local gain = ("|cff00ff00+%.1f|r score · %s"):format(v.gain, ns.SLOT_NAME[v.slot] or "")
        if v.later then gain = gain .. ("  |cffffd100at level %d|r"):format(v.later) end
        big.line2:SetText(gain)
        big.line3:SetText(v.src)
    else
        big.link, big.src, big.later = nil, nil, nil
        big.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        big.icon:SetDesaturated(true)
        big.name:SetText("|cff808080None found yet|r")
        big.line2:SetText("")
        big.line3:SetText("")
    end
    local places = extra and extra.places or {}
    for i, b in ipairs(placeLines) do
        local P = places[i]
        b.place = P
        if P then
            local slotNames, seen = {}, {}
            for _, item in ipairs(P.items) do
                local n = ns.SLOT_NAME[item.slot]
                if n and not seen[n] then seen[n] = true; slotNames[#slotNames + 1] = n end
            end
            b.text:SetText(("%d. |cffffd100%s|r  %d upgrade%s, |cff00ff00+%.1f|r · %s"):format(
                i, P.name, P.count, P.count == 1 and "" or "s", P.total, table.concat(slotNames, ", ")))
        else
            b.text:SetText(i == 1 and "|cff808080No dungeon or quest zone with upgrades yet|r" or "")
        end
    end
end

---------------------------------------------------------------------------
-- A cell: icon + name + two lines of detail, with a tooltip on hover
---------------------------------------------------------------------------
local function MakeCell(parent, x, kind)
    local c = CreateFrame("Button", nil, parent, "BackdropTemplate")
    c:SetSize(CELL_W, ROW_H - 6)
    c:SetPoint("LEFT", x, 0)
    c:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    if kind == "upgrade" then c:SetBackdropColor(0.1, 0.35, 0.1, 0.25)
    else c:SetBackdropColor(1, 1, 1, 0.05) end

    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(36, 36)
    c.icon:SetPoint("LEFT", 4, 0)
    local function Line(font, y)
        local fs = c:CreateFontString(nil, "OVERLAY", font)
        fs:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 6, y)
        fs:SetWidth(CELL_W - 50)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        return fs
    end
    c.name = Line("GameFontNormalSmall", 0)
    c.line2 = Line("GameFontHighlightSmall", -13)
    c.line3 = Line("GameFontDisableSmall", -25)

    c:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.forceTooltip = true
        GameTooltip:SetHyperlink(self.link)
        ns.forceTooltip = nil
        GameTooltip:Show()
        ns.AddSourceToTooltip(GameTooltip, self.src, self.later)
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    c:SetScript("OnClick", function(self, button)
        if not self.link then return end
        if button == "RightButton" then
            if kind == "upgrade" then ns.ItemMenu(self, self.link) end
            return
        end
        if IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link)
        elseif IsModifiedClick("DRESSUP") then DressUpItemLink(self.link)
        else ns.ExplainItem(self.link) end
    end)

    function c:Set(link, icon, l2, l3, src, later)
        self.link, self.src, self.later = link, src, later
        self.icon:SetTexture(icon or QUESTION)
        self.icon:SetDesaturated(not link)
        self.name:SetText(link or "|cff808080—|r")
        self.line2:SetText(l2 or "")
        self.line3:SetText(l3 or "")
    end
    return c
end

local rows = {}
for i, s in ipairs(SLOTS) do
    local r = CreateFrame("Frame", nil, content)
    r:SetSize(WIDTH - 40, ROW_H)
    if i % 2 == 0 then
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, 0.03)
    end
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.label:SetPoint("LEFT", 6, 0)
    r.label:SetText(s.name)
    r.cur = MakeCell(r, LABEL_W, "current")
    r.opt1 = MakeCell(r, LABEL_W + (CELL_W + GAP), "upgrade")
    r.opt2 = MakeCell(r, LABEL_W + 2 * (CELL_W + GAP), "upgrade")
    r.slot = s
    rows[i] = r
end

---------------------------------------------------------------------------
-- Filling it in
---------------------------------------------------------------------------
local function EmptyIcon(key)
    local ok, _, tex = pcall(GetInventorySlotInfo, key)
    return ok and tex or QUESTION
end

-- For rings and trinkets, show the weaker one: that's the one an upgrade replaces.
local function Current(s)
    local slot = s.id
    if s.pair then
        local a = ns.Score(GetInventoryItemLink("player", s.id))
        local b = ns.Score(GetInventoryItemLink("player", s.pair))
        if b < a then slot = s.pair end
    end
    return slot, GetInventoryItemLink("player", slot)
end

local function UpgradeText(p)
    local gain = ("|cff00ff00+%.1f|r score"):format(p.gain)
    if p.pct then gain = gain .. (" (+%d%%)"):format(p.pct) end
    if p.dropChance then gain = gain .. "  " .. ns.FormatChance(p.dropChance) .. " drop" end
    if p.later then gain = gain .. ("  |cffffd100at level %d|r"):format(p.later) end
    return gain, p.src
end

local lastBySlot = {}
local function Render()
    local y, shown = 0, 0
    for _, r in ipairs(rows) do
        local s = r.slot
        local opts = lastBySlot[s.id] or {}
        if onlyUp:GetChecked() and #opts == 0 then
            r:Hide()
        else
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            y = y + ROW_H
            shown = shown + 1
            r:Show()

            local slot, link = Current(s)
            if link then
                local note = s.pair and "your weaker one" or nil
                r.cur:Set(link, GetInventoryItemTexture("player", slot),
                    ("Score %.1f"):format(ns.Score(link, slot)), note)
            else
                r.cur:Set(nil, EmptyIcon(s.key), "|cffff5555Nothing equipped|r")
            end

            for i, cell in ipairs({ r.opt1, r.opt2 }) do
                local p = opts[i]
                if p then
                    local l2, l3 = UpgradeText(p)
                    cell:Set(p.link, p.icon, l2, l3, p.src, p.later)
                    cell:SetAlpha(1)
                else
                    cell:Set(nil, nil, i == 1 and "No upgrade found" or "")
                    cell:SetAlpha(i == 1 and 0.6 or 0.3)
                end
            end
        end
    end
    content:SetHeight(math.max(y, 1))
    return shown
end

local function OnScan(_, total, bySlot, extra)
    lastBySlot = bySlot or {}
    ShowSummary(extra)
    local withUp = 0
    for _ in pairs(lastBySlot) do withUp = withUp + 1 end
    Render()
    status:SetText(("Level %d · %d slot%s with upgrades · click for details · Shift-click to link · right-click to ignore")
        :format(UnitLevel("player"), withUp, withUp == 1 and "" or "s"))
end

function ns.RefreshBrowser()
    if not f:IsShown() then return end
    title:SetText("GearScout — " .. (UnitName("player") or ""))
    local role, why = ns.GetRole()
    roleBtn:SetText(("Role: %s%s"):format(ns.ROLE_NAME[role] or role, why == "set by you" and "" or " (auto)"))
    hideBoE:SetChecked(GearScoutDB.hideBoE == true)
    pvp:SetChecked(ns.IsPvP())
    ns.UpdateIgnoredButton()
    ns.UpdateSourcesButton()
    status:SetText("Checking your gear...")
    ns.Scan(OnScan)
end

function ns.OnBrowserProgress(text)
    if f:IsShown() then status:SetText(text) end
end

function ns.ToggleBrowser()
    if f:IsShown() then f:Hide() else f:Show(); ns.RefreshBrowser() end
end

onlyUp:SetScript("OnClick", Render)
rescan:SetScript("OnClick", ns.RefreshBrowser)

-- Auto -> tank -> melee_str -> ... -> healer -> Auto
roleBtn:SetScript("OnClick", function()
    local role, why = ns.GetRole()
    local nextRole
    if why ~= "set by you" then
        nextRole = ns.ROLES[1]
    else
        for i, r in ipairs(ns.ROLES) do
            if r == role then nextRole = ns.ROLES[i + 1] end -- nil after the last = back to Auto
        end
    end
    ns.SetRole(nextRole)
    ns.RefreshAll()
end)
