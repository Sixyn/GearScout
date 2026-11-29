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
        if (races == 0 or Overlaps(races, raceMask)) and (classes == 0 or Overlaps(classes, classBit)) then
            out[#out + 1] = { id = B.q[i], kind = "quest", questID = B.q[i + 1],
                              src = "Quest: " .. B.s[B.q[i + 5]], ready = B.q[i + 2],
                              place = ZoneName(B.q[i + 6]) }
        end
    end
    for i = 1, #B.d, 3 do
        local src = B.s[B.d[i + 2]]
        out[#out + 1] = { id = B.d[i], kind = "dungeon", src = src, ready = B.d[i + 1],
                          place = src:match("^(.-) %(") }
    end
    return out
end

local function DungeonMap(L)
    local map = {}
    local ok, zone = pcall(L.Support.Get, "ZoneDB")
    local list = ok and zone and zone.private and zone.private.dungeons
    if not list then return map end
    for areaId, e in pairs(list) do
        if not EXCLUDE[e[1]] then
            map[areaId] = e[1]
            for _, alt in ipairs(e[2] or {}) do map[alt] = e[1] end
        end
    end
    return map
end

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

    local dungeons = DungeonMap(L)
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
                    if (races == 0 or Overlaps(races, raceMask))
                       and (classes == 0 or Overlaps(classes, classBit)) then
                        local ql = Quest.Get(qid, "questLevel") or 0
                        local qr = Quest.Get(qid, "requiredLevel") or 0
                        out[#out + 1] = {
                            id = id, kind = "quest", questID = qid,
                            src = "Quest: " .. (Quest.Get(qid, "name") or qid),
                            ready = math.max(ql, qr),
                            place = ZoneName(Quest.Get(qid, "zoneOrSort"), dungeons),
                        }
                    end
                end
                -- Dungeon drops
                local drops = Item.Get(id, "npcDrops")
                if drops and #drops <= MAX_DROPPERS then
                    for _, npc in ipairs(drops) do
                        local dn = dungeons[Npc.Get(npc, "zoneID") or 0]
                        if dn then
                            local lvl = Npc.Get(npc, "maxLevel") or Npc.Get(npc, "minLevel") or 0
                            out[#out + 1] = {
                                id = id, kind = "dungeon",
                                src = dn .. " (" .. (Npc.Get(npc, "name") or "?") .. ")",
                                ready = lvl - 3, -- bosses run ~3 levels above the group
                                place = dn,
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
