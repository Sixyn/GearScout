local _, ns = ...

-- Reads every quest reward and dungeon drop from QuestieDB (the database
-- Questie ships for Forever) and builds an index once per session.

-- Not dungeons: battlegrounds, cities, raids.
local EXCLUDE = {
    ["Alterac Valley"] = true, ["Warsong Gulch"] = true, ["Arathi Basin"] = true,
    ["Deeprun Tram"] = true, ["Hall of Legends"] = true, ["Champions' Hall"] = true,
    ["Molten Core"] = true, ["Blackwing Lair"] = true, ["Onyxia's Lair"] = true,
    ["Zul'Gurub"] = true, ["Ruins of Ahn'Qiraj"] = true, ["Temple of Ahn'Qiraj"] = true,
    ["Naxxramas"] = true, ["Darkmoon Faire Island"] = true,
}
-- Items dropped by more mobs than this are world drops, not dungeon loot.
local MAX_DROPPERS = 6

-- Raids that aren't open in Forever yet, by area ID: every quest filed under one is skipped, even
-- if it's missing from the list in Unavailable.lua. Remove a raid here when Blizzard opens it.
local UNRELEASED_AREA = {
    [3428] = true, -- Temple of Ahn'Qiraj
    [3429] = true, -- Ruins of Ahn'Qiraj
    [3456] = true, -- Naxxramas
    [1977] = true, -- Zul'Gurub
    [2677] = true, -- Blackwing Lair
    [2717] = true, -- Molten Core
}

-- The quest ID to use in Forever (some Classic quests got new IDs), or nil if you can't do it yet.
local function LiveQuest(questID, areaID)
    if ns.UNAVAILABLE_QUESTS[questID] or UNRELEASED_AREA[areaID or 0] then return nil end
    return ns.REPLACED_QUESTS[questID] or questID
end
ns.LiveQuest = LiveQuest

local function Lib()
    local L = rawget(_G, "LibQuestieDB")
    if L and L.Item and L.Quest and L.Npc then return L end
end

function ns.DBAvailable() return Lib() ~= nil end

-- Bit test that works past 32 bits (Questie's race masks use bit 33).
local function Overlaps(a, b)
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then return true end
        a, b = math.floor(a / 2), math.floor(b / 2)
    end
    return false
end
ns.Overlaps = Overlaps

-- Area ID -> zone or dungeon name, for grouping upgrades by place.
local zoneNames = {}
local function ZoneName(areaID, dungeons)
    if not areaID or areaID <= 0 then return nil end
    if dungeons and dungeons[areaID] then return dungeons[areaID] end
    if zoneNames[areaID] == nil then
        local ok, name = pcall(C_Map.GetAreaInfo, areaID)
        zoneNames[areaID] = (ok and type(name) == "string" and name ~= "") and name or false
    end
    return zoneNames[areaID] or nil
end

-- Index from the snapshot that ships inside GearScout (BundledData.lua),
-- for players who don't have Questie installed.
local function BundledIndex()
    local B = ns.BUNDLED
    if not B then return {} end
    local raceMask = B.races[UnitFactionGroup("player")] or 0
    local classBit = B.classes[select(2, UnitClass("player"))] or 0
    local out = {}
    for i = 1, #B.q, 7 do
        local races, classes = B.q[i + 3], B.q[i + 4]
        local questID = LiveQuest(B.q[i + 1], B.q[i + 6])
        if questID and (races == 0 or Overlaps(races, raceMask)) and (classes == 0 or Overlaps(classes, classBit)) then
            out[#out + 1] = { id = B.q[i], kind = "quest", questID = questID,
                              src = "Quest: " .. B.s[B.q[i + 5]], ready = B.q[i + 2],
                              place = ZoneName(B.q[i + 6]), areaID = B.q[i + 6] > 0 and B.q[i + 6] or nil }
        end
    end
    for i = 1, #B.d, 5 do
        local src = B.s[B.d[i + 2]]
        local name, area = src:match("^(.-) %("), B.d[i + 3]
        if area then ns.dungeonAreas[area] = name end
        out[#out + 1] = { id = B.d[i], kind = "dungeon", src = src, ready = B.d[i + 1],
                          place = name, areaID = area, npcID = B.d[i + 4] }
    end
    -- Quests inside a dungeon are grouped under the dungeon's own name
    for _, e in ipairs(out) do
        if e.kind == "quest" and e.areaID and ns.dungeonAreas[e.areaID] then e.place = ns.dungeonAreas[e.areaID] end
    end
    return out
end

-- area ID (any of a dungeon's IDs) -> dungeon name, and -> the dungeon's main area ID
local function DungeonMap(L)
    local map, canon = {}, {}
    local ok, zone = pcall(L.Support.Get, "ZoneDB")
    local list = ok and zone and zone.private and zone.private.dungeons
    if not list then return map, canon end
    for areaId, e in pairs(list) do
        if not EXCLUDE[e[1]] then
            map[areaId], canon[areaId] = e[1], areaId
            for _, alt in ipairs(e[2] or {}) do map[alt], canon[alt] = e[1], areaId end
        end
    end
    return map, canon
end

-- Main area ID -> name for every dungeon in the index (for the API and quest sources)
ns.dungeonAreas = {}

ns.index = nil
local building = false
local waiting = {}

-- Each index entry: id, kind ("quest"/"dungeon"), src, ready (level you're
-- realistically ready for it), questID for quests.
function ns.BuildIndex(onProgress, onDone)
    if ns.index then return onDone(ns.index) end
    waiting[#waiting + 1] = onDone
    if building then return end
    local L = Lib()
    if not L then
        ns.index, ns.indexSource = BundledIndex(), "built-in data (" .. (ns.BUNDLED and ns.BUNDLED.source or "none") .. ")"
        for _, cb in ipairs(waiting) do cb(ns.index) end
        wipe(waiting)
        return
    end
    ns.indexSource = "your Questie install"
    building = true

    local dungeons, canon = DungeonMap(L)
    local raceMask = (L.Enum.factionRaceMasks or {})[UnitFactionGroup("player")] or 0
    local classBit = (L.Enum.classKeys or {})[select(2, UnitClass("player"))] or 1
    local ids = L.Item.GetAllIds()
    local Item, Quest, Npc = L.Item, L.Quest, L.Npc

    local co = coroutine.create(function()
        local out = {}
        for i, id in ipairs(ids) do
            local class = Item.Get(id, "class")
            if class == 2 or class == 4 then
                -- Quest rewards your faction and class can actually get
                for _, qid in ipairs(Item.Get(id, "questRewards") or {}) do
                    local races = Quest.Get(qid, "requiredRaces") or 0
                    local classes = Quest.Get(qid, "requiredClasses") or 0
                    local zone = Quest.Get(qid, "zoneOrSort") or 0
                    local questID = LiveQuest(qid, zone)
                    if questID and (races == 0 or Overlaps(races, raceMask))
                       and (classes == 0 or Overlaps(classes, classBit)) then
                        local ql = Quest.Get(qid, "questLevel") or 0
                        local qr = Quest.Get(qid, "requiredLevel") or 0
                        out[#out + 1] = {
                            id = id, kind = "quest", questID = questID,
                            src = "Quest: " .. (Quest.Get(qid, "name") or qid),
                            ready = math.max(ql, qr),
                            place = ZoneName(zone, dungeons),
                            areaID = zone > 0 and (canon[zone] or zone) or nil,
                        }
                    end
                end
                -- Dungeon drops
                local drops = Item.Get(id, "npcDrops")
                if drops and #drops <= MAX_DROPPERS then
                    for _, npc in ipairs(drops) do
                        local npcZone = Npc.Get(npc, "zoneID") or 0
                        local dn = dungeons[npcZone]
                        if dn then
                            ns.dungeonAreas[canon[npcZone]] = dn
                            local lvl = Npc.Get(npc, "maxLevel") or Npc.Get(npc, "minLevel") or 0
                            local ready = lvl - 3 -- bosses run ~3 levels above the group
                            if lvl <= 0 then
                                -- New Forever bosses have no level in Questie: go by the item
                                ready = math.max((Item.Get(id, "itemLevel") or 0) - 3,
                                                 Item.Get(id, "requiredLevel") or 0)
                            end
                            out[#out + 1] = {
                                id = id, kind = "dungeon",
                                src = dn .. " (" .. (Npc.Get(npc, "name") or "?") .. ")",
                                ready = ready,
                                place = dn, areaID = canon[npcZone], npcID = npc,
                            }
                            break
                        end
                    end
                end
            end
            if i % 400 == 0 then onProgress(i, #ids); coroutine.yield() end
        end
        return out
    end)

    local ticker
    ticker = C_Timer.NewTicker(0, function()
        local ok, res = coroutine.resume(co)
        if not ok then
            ticker:Cancel(); building = false
            ns.Print("Couldn't read the Questie database: " .. tostring(res))
            ns.index = {}
        elseif coroutine.status(co) == "dead" then
            ticker:Cancel(); building = false
            ns.index = res
            pcall(Item.InvalidateCache) -- free the decoded rows we no longer need
        else
            return
        end
        for _, cb in ipairs(waiting) do cb(ns.index) end
        wipe(waiting)
    end)
end
