local _, ns = ...

-- Ignoring items: right-click an upgrade (in /gs or /gs ui) to stop it being suggested,
-- and /gs ignored (or the "Ignored" button in /gs ui) to see and undo them.

local ROW_H = 30

local function ItemID(link)
    return link and (C_Item.GetItemInfoInstant(link))
end

-- Ignore or un-ignore an item, then rescan so the windows update
function ns.ToggleIgnore(link, on)
    local id = ItemID(link)
    if not id then return end
    if on == nil then on = not ns.IsIgnored(id) end
    ns.SetIgnored(id, on, link)
    if on then
        ns.Print(("Ignoring %s. It won't be suggested again. Undo with /gs ignored."):format(link))
    else
        ns.Print(("%s can be suggested again."):format(link))
    end
    ns.RefreshAll()
end

---------------------------------------------------------------------------
-- Right-click menu on an item
---------------------------------------------------------------------------
function ns.ItemMenu(owner, link)
    if not link then return end
    local ignored = ns.IsIgnored(ItemID(link))
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            root:CreateTitle(link:match("%[(.-)%]") or "Item")
            root:CreateButton(ignored and "Stop ignoring" or "Ignore this item", function()
                ns.ToggleIgnore(link, not ignored)
            end)
            root:CreateButton("Show details", function() ns.ExplainItem(link) end)
            root:CreateButton("Ignored items...", function() ns.ShowIgnored() end)
        end)
    else
        -- Older clients without the menu API: right-click toggles straight away
        ns.ToggleIgnore(link, not ignored)
    end
end

---------------------------------------------------------------------------
-- The ignored items window
---------------------------------------------------------------------------
local f = CreateFrame("Frame", "GearScoutIgnored", UIParent, "BackdropTemplate")
f:SetSize(360, 400)
f:SetPoint("CENTER", 220, 0)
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
tinsert(UISpecialFrames, "GearScoutIgnored")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 14, -12)
title:SetText("GearScout · Ignored items")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("TOPLEFT", 14, -34)
hint:SetWidth(330)
hint:SetJustifyH("LEFT")
hint:SetText("These won't be suggested on this character. Right-click an upgrade in /gs or /gs ui to add one.")

local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 10, -62)
scroll:SetPoint("BOTTOMRIGHT", -30, 42)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(310, 1)
scroll:SetScrollChild(content)

local empty = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
empty:SetPoint("TOPLEFT", 6, -8)
empty:SetText("|cff808080Nothing ignored.|r")

local clearAll = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
clearAll:SetSize(110, 22)
clearAll:SetPoint("BOTTOMLEFT", 12, 12)
clearAll:SetText("Unignore all")

local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("BOTTOMRIGHT", -16, 18)

StaticPopupDialogs["GEARSCOUT_UNIGNORE_ALL"] = {
    text = "Let GearScout suggest all your ignored items again?",
    button1 = YES or "Yes", button2 = NO or "No",
    OnAccept = function()
        ns.ClearIgnored()
        ns.Print("Cleared your ignored items.")
        ns.RefreshAll()
    end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
clearAll:SetScript("OnClick", function() StaticPopup_Show("GEARSCOUT_UNIGNORE_ALL") end)

local rows = {}
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Button", nil, content)
    r:SetSize(310, ROW_H)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    if i % 2 == 0 then
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, 0.04)
    end
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(24, 24)
    r.icon:SetPoint("LEFT", 4, 0)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWidth(190)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.undo = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    r.undo:SetSize(80, 20)
    r.undo:SetPoint("RIGHT", -4, 0)
    r.undo:SetText("Unignore")
    r.undo:SetScript("OnClick", function()
        if r.link then ns.ToggleIgnore(r.link, false)
        else ns.SetIgnored(r.id, false); ns.RefreshAll() end
    end)
    r:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.forceTooltip = true
        GameTooltip:SetHyperlink(self.link)
        ns.forceTooltip = nil
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", function(self)
        if not self.link then return end
        if IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link)
        elseif IsModifiedClick("DRESSUP") then DressUpItemLink(self.link)
        else ns.ExplainItem(self.link) end
    end)
    rows[i] = r
    return r
end

local function Render()
    local list = ns.IgnoredList()
    for i, e in ipairs(list) do
        local r = Row(i)
        r.id, r.link = e.id, e.link
        r.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id) or select(5, C_Item.GetItemInfoInstant(e.id)))
        r.name:SetText(e.link or e.name)
        r:Show()
        if not e.link then -- not cached yet: fill in the name when it loads
            local item = Item:CreateFromItemID(e.id)
            if not item:IsItemEmpty() then
                item:ContinueOnItemLoad(function() if f:IsShown() then Render() end end)
            end
        end
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(#list * ROW_H, 1))
    empty:SetShown(#list == 0)
    clearAll:SetEnabled(#list > 0)
    count:SetText(("%d item%s"):format(#list, #list == 1 and "" or "s"))
end

function ns.ShowIgnored()
    f:Show()
    f:Raise()
    Render()
end

function ns.ToggleIgnored()
    if f:IsShown() then f:Hide() else ns.ShowIgnored() end
end

function ns.OnIgnoredChanged()
    if f:IsShown() then Render() end
    if ns.UpdateIgnoredButton then ns.UpdateIgnoredButton() end
end
