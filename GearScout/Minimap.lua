local ADDON, ns = ...

-- Minimap button: left-click /gs ui, right-click /gs, drag to move.
-- Hover shows your biggest upgrade and the best place to go.

local ICON = "Interface\\AddOns\\GearScout\\Media\\Icon.png"

-- The version from GearScout.toc, e.g. "v1.3.1"
local function Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, v = pcall(get, ADDON, "Version")
    return (ok and type(v) == "string" and v ~= "") and ("v" .. v) or ""
end

local btn = CreateFrame("Button", "GearScoutMinimapButton", Minimap)
btn:SetSize(31, 31)
btn:SetFrameStrata("MEDIUM")
btn:SetFrameLevel(8)
btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
btn:RegisterForDrag("LeftButton")
btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local bg = btn:CreateTexture(nil, "BACKGROUND")
bg:SetSize(20, 20)
bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
bg:SetPoint("TOPLEFT", 7, -5)

local icon = btn:CreateTexture(nil, "ARTWORK")
icon:SetSize(20, 20)
icon:SetTexture(ICON)
icon:SetPoint("TOPLEFT", 6, -5)
pcall(icon.SetMask, icon, "Interface\\CharacterFrame\\TempPortraitAlphaMask") -- round it

local border = btn:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetPoint("TOPLEFT")

local function Settings()
    GearScoutDB.minimap = GearScoutDB.minimap or { angle = 200, hide = false }
    return GearScoutDB.minimap
end

local function UpdatePosition()
    local a = math.rad(Settings().angle or 200)
    local r = (Minimap:GetWidth() / 2) + 10
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

btn:SetScript("OnDragStart", function(self)
    self:LockHighlight()
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        Settings().angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
        UpdatePosition()
    end)
end)
btn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    self:UnlockHighlight()
end)

local function OnClick(button)
    if button == "RightButton" then ns.Toggle() else ns.ToggleBrowser() end
end
btn:SetScript("OnClick", function(_, button) OnClick(button) end)

---------------------------------------------------------------------------
-- Tooltip: biggest upgrade and best place to go
---------------------------------------------------------------------------
local function Fill(owner, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip:AddDoubleLine("GearScout", Version(), 1, 1, 1, 0.6, 0.6, 0.6)
    local x = ns.lastExtra
    if not x then
        GameTooltip:AddLine("Checking your gear...", 0.8, 0.8, 0.8)
    else
        local b = x.biggest
        if b then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Biggest upgrade", 1, 0.82, 0)
            local iconTag = b.icon and ("|T" .. b.icon .. ":16|t ") or ""
            GameTooltip:AddDoubleLine(iconTag .. b.link, ("+%.1f"):format(b.gain), 1, 1, 1, 0, 1, 0)
            GameTooltip:AddLine("   " .. (ns.SLOT_NAME[b.slot] or "") .. " · " .. (b.src or ""), 0.7, 0.7, 0.7, true)
            if b.later then GameTooltip:AddLine("   Usable at level " .. b.later, 1, 0.82, 0) end
        else
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("No upgrades found right now", 0.7, 0.7, 0.7)
        end
        local P = x.places and x.places[1]
        if P then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Best place to go", 1, 0.82, 0)
            GameTooltip:AddDoubleLine(P.name, ("%d upgrade%s, +%.1f"):format(P.count, P.count == 1 and "" or "s", P.total),
                1, 1, 1, 0, 1, 0)
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Left-click: browse every slot", 0.5, 0.5, 0.5)
    GameTooltip:AddLine("Right-click: top two upgrades", 0.5, 0.5, 0.5)
    if owner == btn then GameTooltip:AddLine("Drag: move this button", 0.5, 0.5, 0.5) end
    GameTooltip:Show()
end

local function ShowTooltip(owner, anchor)
    Fill(owner, anchor)
    if not ns.lastExtra or ns.lastStale then
        ns.Scan(function()
            if GameTooltip:IsOwned(owner) then Fill(owner, anchor) end
        end)
    end
end

btn:SetScript("OnEnter", function(self) ShowTooltip(self, "ANCHOR_LEFT") end)
btn:SetScript("OnLeave", GameTooltip_Hide)

-- Addon compartment (the minimap's addon menu), wired up in GearScout.toc
function GearScout_OnCompartmentClick(_, button) OnClick(button) end
function GearScout_OnCompartmentEnter(_, frame) ShowTooltip(frame, "ANCHOR_LEFT") end
function GearScout_OnCompartmentLeave() GameTooltip:Hide() end

---------------------------------------------------------------------------
function ns.UpdateMinimapButton()
    if Settings().hide then btn:Hide() else btn:Show(); UpdatePosition() end
end

function ns.ToggleMinimapButton()
    Settings().hide = not Settings().hide
    ns.UpdateMinimapButton()
    ns.Print("Minimap button " .. (Settings().hide and "hidden. /gs minimap brings it back." or "shown."))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() ns.UpdateMinimapButton() end)
