local _, ns = ...

---------------------------------------------------------------------------
-- GearScoutAPI: a read-only API for other addons (Quest Route, for one).
--
--   GearScoutAPI.version                 -> 1
--   GearScoutAPI.IsReady()               -> true once the item index and first scan are done
--   GearScoutAPI.ScoreItem(linkOrID)     -> { score, slot, equippedScore, delta, pct } or nil
--   GearScoutAPI.GetUpgrades()           -> { { itemID, link, slot, delta, pct, later, sourceText,
--                                              source = { kind, questID, dungeonName, areaID, npcID } }, ... }
--   GearScoutAPI.GetDungeonUpgrades()    -> { { dungeonName, areaID, slots, bestPct }, ... }
--   GearScoutAPI.GetRole()               -> "tank" | "melee" | "ranged" | "caster" | "healer",
--                                           plus the stat profile key as a second value
--   GearScoutAPI.RegisterCallback(fn)    -> fn() runs after every scan and when the role changes
--
-- Notes for callers:
--   * Everything returns cached results (copies) and never starts a scan.
--   * Errors inside GearScout never reach the caller; you get nil instead.
--   * source.kind is "quest", "dungeon", "bag" (already in your bags) or "drop" (seen dropping in a
--     dungeon you ran). areaID is Questie's area ID (a dungeon's main ID for dungeons). npcID is the
--     boss or mob that drops a dungeon item (dungeon sources only).
--   * pct is nil when the slot is empty. bestPct counts an empty slot as 100.
--   * slot is the inventory slot the item would replace (the weaker ring/trinket; 16 for two-handers).
--   * When at least one callback is registered, GearScout keeps its results fresh by itself: it scans
--     shortly after login and again after gear, bag, quest, level or role changes (never in combat).
---------------------------------------------------------------------------

local api = { version = 1 }
local callbacks = {}

local function Safe(fn)
    return function(...)
        local ok, a, b = pcall(fn, ...)
        if ok then return a, b end
        return nil
    end
end

local ROLE_OUT = { tank = "tank", melee_str = "melee", melee_agi = "melee", ranged = "ranged",
                   caster = "caster", healer = "healer" }

api.IsReady = Safe(function()
    return ns.index ~= nil and ns.lastExtra ~= nil
end)

api.ScoreItem = Safe(function(item)
    local link = item
    if type(item) == "number" then link = select(2, C_Item.GetItemInfo(item)) end
    if type(link) ~= "string" then return nil end
    local r = ns.Compare(link)
    if not r or r.usable == false or not r.score then return nil end
    return {
        score = r.score, slot = r.slot, equippedScore = r.cur, delta = r.gain,
        pct = (r.cur and r.cur > 0) and (r.gain / r.cur * 100) or nil,
    }
end)

local function DungeonNameFor(v)
    if v.kind == "dungeon" or v.kind == "drop" then return v.place end
    if v.kind == "quest" and v.areaID and ns.dungeonAreas then return ns.dungeonAreas[v.areaID] end
end

api.GetUpgrades = Safe(function()
    local out = {}
    local list = ns.lastExtra and ns.lastExtra.upgrades
    if not list then return out end
    for _, v in ipairs(list) do
        out[#out + 1] = {
            itemID = v.itemID, link = v.link, slot = v.slot, delta = v.gain, pct = v.pct,
            later = v.later, sourceText = v.src,
            source = { kind = v.kind, questID = v.questID, dungeonName = DungeonNameFor(v), areaID = v.areaID,
                       npcID = v.npcID },
        }
    end
    return out
end)

api.GetDungeonUpgrades = Safe(function()
    local out = {}
    local list = ns.lastExtra and ns.lastExtra.dungeons
    if not list then return out end
    for _, d in ipairs(list) do
        out[#out + 1] = { dungeonName = d.dungeonName, areaID = d.areaID, slots = d.slots, bestPct = d.bestPct }
    end
    return out
end)

api.GetRole = Safe(function()
    local role = ns.GetRole()
    return ROLE_OUT[role] or role, ns.GetProfileKey()
end)

api.RegisterCallback = Safe(function(fn)
    if type(fn) ~= "function" then return false end
    callbacks[#callbacks + 1] = fn
    return true
end)

local function Fire()
    for _, fn in ipairs(callbacks) do pcall(fn) end
end

-- Core calls this when a scan finishes
function ns.OnScanFinished()
    if #callbacks > 0 then Fire() end
end

-- Core calls this whenever gear, level or role may have changed: tell listeners if the role did.
local lastRoleKey
function ns.CheckRoleChange()
    if #callbacks == 0 then return end
    local ok, roleKey = pcall(function() return tostring(ns.GetRole()) .. "/" .. tostring(ns.GetProfileKey()) end)
    if not ok then return end
    if lastRoleKey and roleKey ~= lastRoleKey then Fire() end
    lastRoleKey = roleKey
end

-- Keep results fresh for listeners. Does nothing without listeners.
local function Tick()
    if #callbacks == 0 or not GearScoutDB then return end
    if lastRoleKey == nil then ns.CheckRoleChange() end
    if (not ns.lastExtra or ns.lastStale) and not InCombatLockdown() then ns.Scan() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    C_Timer.After(5, function() C_Timer.NewTicker(3, Tick) end)
end)

GearScoutAPI = setmetatable({}, {
    __index = api,
    __newindex = function() end, -- read-only
    __metatable = false,
})
