local _, ns = ...

-- Drop chances for dungeon gear (DropRates.lua: vanilla rates from the CMaNGOS Classic database).
-- WoW Forever may have changed some rates, and items new in Forever have none.

local byItem -- itemID -> { [npcID] = chance from 0 to 1 }
local function Load()
    if byItem then return end
    byItem = {}
    local R = ns.DROP_RATES or {}
    for i = 1, #R, 3 do
        local t = byItem[R[i]]
        if not t then t = {}; byItem[R[i]] = t end
        t[R[i + 1]] = R[i + 2] / 1000
    end
end

-- Chance (0-1) that npcID drops itemID, and the npcID. Without an npcID: the boss most likely to drop it.
function ns.DropChance(itemID, npcID)
    Load()
    local t = itemID and byItem[itemID]
    if not t then return nil end
    if npcID then
        if t[npcID] then return t[npcID], npcID end
        return nil
    end
    local best, bestNpc
    for npc, c in pairs(t) do
        if not best or c > best then best, bestNpc = c, npc end
    end
    return best, bestNpc
end

-- Name of the boss or mob, from the dungeon data GearScout already has
local names
function ns.DropperName(npcID)
    if not npcID then return nil end
    if not names then
        names = {}
        local B = ns.BUNDLED
        if B and B.d then
            for i = 1, #B.d, 5 do
                local src = B.s[B.d[i + 2]]
                local boss = src and src:match("%((.-)%)$")
                if boss and B.d[i + 4] then names[B.d[i + 4]] = boss end
            end
        end
    end
    if names[npcID] then return names[npcID] end
    local L = rawget(_G, "LibQuestieDB")
    if L and L.Npc then
        local ok, n = pcall(L.Npc.Get, npcID, "name")
        if ok and type(n) == "string" then return n end
    end
end

-- "20%" / "4.5%" / "<0.1%", colored by how likely it is: green 15%+, yellow 5-15%, orange below 5%
function ns.FormatChance(c)
    local pct = c * 100
    local text
    if pct >= 10 then text = ("%d%%"):format(math.floor(pct + 0.5))
    elseif pct >= 0.1 then text = ("%.1f%%"):format(pct)
    else text = "<0.1%" end
    local color = pct >= 15 and "|cff00ff00" or (pct >= 5 and "|cffffd100" or "|cffff8020")
    return color .. text .. "|r"
end
