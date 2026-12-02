local _, ns = ...

local f = CreateFrame("Frame", "GearScoutFrame", UIParent, "BackdropTemplate")
f:SetSize(380, 196)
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
f:SetBackdropColor(0, 0, 0, 0.9)
f:Hide()
tinsert(UISpecialFrames, "GearScoutFrame") -- Esc closes it

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 12, -10)
title:SetText("GearScout")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 12, 12)
status:SetJustifyH("LEFT")
status:SetWidth(270)

local rescan = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
rescan:SetSize(80, 20)
rescan:SetPoint("BOTTOMRIGHT", -10, 8)
rescan:SetText("Rescan")

local rows = {}
for i = 1, 2 do
    local r = CreateFrame("Button", nil, f)
    r:SetSize(356, 44)
    r:SetPoint("TOPLEFT", 12, -36 - (i - 1) * 50)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(38, 38)
    r.icon:SetPoint("LEFT")
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -2)
    r.name:SetPoint("RIGHT")
    r.name:SetJustifyH("LEFT")
    r.info = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.info:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, 2)
    r.info:SetPoint("RIGHT")
    r.info:SetJustifyH("LEFT")
    r:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.forceTooltip = true
        GameTooltip:SetHyperlink(self.link)
        ns.forceTooltip = nil
        GameTooltip:Show()
        ns.AddSourceToTooltip(GameTooltip, self.src, self.later)
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        if not self.link then return end
        if button == "RightButton" then return ns.ItemMenu(self, self.link) end
        if IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link)
        elseif IsModifiedClick("DRESSUP") then DressUpItemLink(self.link)
        else ns.ExplainItem(self.link) end
    end)
    rows[i] = r
end

local function Show(picks, total, _, extra)
    for i, r in ipairs(rows) do
        local p = picks[i]
        if p then
            r.link, r.src, r.later = p.link, p.src, p.later
            r.icon:SetTexture(p.icon)
            r.name:SetText(p.link)
            local gain = ("|cff00ff00+%.1f|r"):format(p.gain)
            if p.pct then gain = gain .. (" (%d%%)"):format(p.pct) end
            local when = p.later and (" · |cffffd100at level %d|r"):format(p.later) or ""
            r.info:SetText(("%s · %s · %s%s"):format(gain, ns.SLOT_NAME[p.slot] or "?", p.src, when))
            r:Show()
        else
            r.link = nil
            r:Hide()
        end
    end
    if total == 0 then
        status:SetText("No upgrades found yet — run some dungeons and I'll learn more.")
    else
        local P = extra and extra.places and extra.places[1]
        local line = ("%d possible upgrade%s found."):format(total, total == 1 and "" or "s")
        if P then
            line = line .. ("\nBest place to go: |cffffd100%s|r (%d upgrade%s). /gs ui for more.")
                :format(P.name, P.count, P.count == 1 and "" or "s")
        end
        status:SetText(line .. "\n|cff808080Right-click an item to ignore it.|r")
    end
end

function ns.OnProgress(text)
    status:SetText(text)
end

function ns.Refresh()
    if not f:IsShown() then return end
    title:SetText("GearScout · " .. (ns.ROLE_NAME[ns.GetRole()] or ""))
    status:SetText("Checking your gear...")
    ns.Scan(Show)
end

function ns.Toggle()
    if f:IsShown() then f:Hide() else f:Show(); ns.Refresh() end
end

rescan:SetScript("OnClick", ns.Refresh)
