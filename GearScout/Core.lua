local ADDON, ns = ...

local DEFAULTS = { lookahead = 3, seen = {}, roles = {}, tooltip = true, hideBoE = false }

-- Item bind types (from C_Item.GetItemInfo)
local BIND_ON_EQUIP = 2

ns.SLOT_NAME = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring",
    [12] = "Ring", [13] = "Trinket", [14] = "Trinket", [15] = "Back",
    [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged / Relic",
}

local function Print(msg)
    print("|cff33ff99GearScout|r: " .. msg)
end
ns.Print = Print

---------------------------------------------------------------------------
-- Which slot(s) an item goes in, for this class and role (nil = not for you)
---------------------------------------------------------------------------
local FIXED = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5}, INVTYPE_WAIST = {6},
    INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9},
    INVTYPE_HAND = {10}, INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14},
    INVTYPE_CLOAK = {15}, INVTYPE_WEAPONMAINHAND = {16},
    INVTYPE_RANGED = {18}, INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18},
    INVTYPE_RELIC = {18},
}
local RANGED_LOC = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

local BaseSlots
-- With classID/subclassID: also leaves out the main hand for weapon types you don't want there
local function SlotsFor(loc, cr, rr, classID, subclassID)
    local slots = BaseSlots(loc, cr, rr)
    if not slots or classID ~= Enum.ItemClass.Weapon or not ns.MainHandAllowed or ns.MainHandAllowed(subclassID) then
        return slots
    end
    local out = {}
    for _, s in ipairs(slots) do if s ~= 16 then out[#out + 1] = s end end
    return #out > 0 and out or nil
end

function BaseSlots(loc, cr, rr)
    if FIXED[loc] then return FIXED[loc] end
    if loc == "INVTYPE_WEAPON" then return (cr.dual and rr.dual) and {16, 17} or {16} end
    if loc == "INVTYPE_WEAPONOFFHAND" then return (cr.dual and rr.dual) and {17} or nil end
    if loc == "INVTYPE_2HWEAPON" then return rr.twoHand and {16} or nil end
    if loc == "INVTYPE_SHIELD" then return (cr.shield and rr.shield) and {17} or nil end
    if loc == "INVTYPE_HOLDABLE" then return rr.holdable and {17} or nil end
end

-- Anything wearable at all, for remembering loot (role-independent)
local function IsGear(loc)
    return FIXED[loc] or loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND"
        or loc == "INVTYPE_2HWEAPON" or loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE"
end

-- Pick up the current class, role and stat priorities before each scan
local function Setup()
    local role = ns.GetRole()
    local _, class = UnitClass("player")
    ns.role, ns.lastRole = role, role
    ns.profileKey = ns.GetProfileKey()
    ns.profile = ns.EffectiveProfile(ns.PROFILES[ns.profileKey] or ns.PROFILES[role] or ns.PROFILES.melee_str)
    ns.classRules = ns.CLASS_RULES[class] or ns.CLASS_RULES.WARRIOR
    -- Classes that learn Dual Wield later (Forever's Enhancement Shaman): off-hand weapons once you have it
    if not ns.classRules.dual and CanDualWield and CanDualWield() then
        local rules = {}
        for k, v in pairs(ns.classRules) do rules[k] = v end
        rules.dual = true
        ns.classRules = rules
    end
    ns.roleRules = ns.ROLE_RULES[role] or ns.ROLE_RULES.melee_str
end
ns.Setup = Setup

---------------------------------------------------------------------------
-- Scoring
---------------------------------------------------------------------------
-- Stat key -> short name (str, agi, hit, ...), from Data.lua
local KEY_TO_SHORT = {}
for short, keys in pairs(ns.STAT_KEYS) do
    for _, k in ipairs(keys) do KEY_TO_SHORT[k] = short end
end

-- Classic-style "Equip:" lines and other tooltip text. Each pattern adds to a
-- short stat name; percentages are per 1%. Forever's wording may differ a
-- little from Classic, so the patterns are kept loose.
local TEXT_PATTERNS = {
    { "def",    "Increased Defense %+(%d+)" },
    { "def",    "%+(%d+) Defense" },
    { "dodge",  "dodge an attack by (%d+)%%" },
    { "dodge",  "[Dd]odge [Cc]hance by (%d+)%%" },
    { "parry",  "parry an attack by (%d+)%%" },
    { "parry",  "[Pp]arry [Cc]hance by (%d+)%%" },
    { "block",  "block attacks with a shield by (%d+)%%" },
    { "block",  "[Bb]lock [Cc]hance by (%d+)%%" },
    { "blockv", "block value of your shield by (%d+)" },
    { "blockv", "^(%d+) Block$" },
    { "hit",    "chance to hit[^%d]* by (%d+)%%" },
    { "hit",    "[Hh]it [Cc]hance by (%d+)%%" },
    { "crit",   "critical strike[^%d]* by (%d+)%%" },
    { "crit",   "[Cc]ritical [Ss]trike [Cc]hance by (%d+)%%" },
    { "exp",    "dodged or parried by (%d+)%%" },
    { "exp",    "[Ee]xpertise by (%d+)%%" },
    { "haste",  "attack and casting speed by (%d+)%%" },
    { "haste",  "[Hh]aste by (%d+)%%" },
    { "ap",     "%+(%d+) Attack Power" },
    { "rap",    "%+(%d+) ranged Attack Power" },
    { "sp",     "damage and healing done by magical spells and effects by up to (%d+)" },
    { "sp",     "%+(%d+) Spell Power" },
    { "heal",   "healing done by spells and effects by up to (%d+)" },
    { "heal",   "%+(%d+) Healing" },
    { "mp5",    "[Rr]estores (%d+) mana per 5 sec" },
    { "mp5",    "(%d+) [Mm]ana [Pp]er 5" },
    { "armor",  "^(%d+) Armor$" },
}

local function ScanText(link)
    local out, schools, relic = {}, {}, {}
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if not ok or not data or not data.lines then return out, schools, relic end
    for _, line in ipairs(data.lines) do
        local t = line.leftText
        local conditional = type(t) == "string" and not (issecretvalue and issecretvalue(t))
            and (t:find("when fighting", 1, true) or t:find(" against ", 1, true) or t:find("Undead", 1, true)
                 or t:find("Demons", 1, true) or t:find("Beasts", 1, true))
        if type(t) == "string" and not conditional and not (issecretvalue and issecretvalue(t)) then
            for _, pat in ipairs(TEXT_PATTERNS) do
                local v = t:match(pat[2])
                if v then out[pat[1]] = (out[pat[1]] or 0) + tonumber(v); break end
            end
            -- "Increases damage done by Shadow spells and effects by up to 12."
            local school, amount = t:match("damage done by (%a+) spells and effects by up to (%d+)")
            if school then schools[school] = (schools[school] or 0) + tonumber(amount) end
            -- Spell-specific bonuses (totems): "Increases damage done by Lightning Bolt by up to 33."
            local e = ns.ParseRelicLine and ns.ParseRelicLine(t)
            if e then relic[#relic + 1] = e end
        end
    end
    return out, schools, relic
end

-- The off hand hits for half damage, and special attacks use the main hand,
-- so a weapon's DPS is worth half as much in the off hand.
local OFFHAND_DPS = 0.5

-- Rating points per 1% (level 60 values; Forever's item data stores 1% crit as 14).
-- Only used when an item's tooltip doesn't show the % itself.
local RATING_PER_PCT = { hit = 10, crit = 14, exp = 10, haste = 10, dodge = 12, parry = 20, block = 5 }

-- How much each stat on an item is worth under the current profile:
-- returns total, and a list of { short, amount, points }.
-- slot: 17 scores a weapon as an off hand (half its weapon DPS).
function ns.Breakdown(link, slot)
    local p = ns.profile
    local loc = select(4, C_Item.GetItemInfoInstant(link))
    local amounts = {}
    local stats = C_Item.GetItemStats(link) or {}
    for k, v in pairs(stats) do
        local short = KEY_TO_SHORT[k]
        if k == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then short = RANGED_LOC[loc] and "rangedDPS" or "meleeDPS" end
        if short then amounts[short] = (amounts[short] or 0) + v end
    end
    -- Tooltip text only fills in stats the item data didn't report, so nothing counts twice
    local text, schools, relic = ScanText(link)
    for short, v in pairs(text) do
        if amounts[short] == nil then amounts[short] = v end
    end
    -- Percent stats: the item data reports ratings (Forever gives 14 for "1% crit"),
    -- but weights are per 1%. Use the tooltip's own % when it has one, else convert.
    for short, perPct in pairs(RATING_PER_PCT) do
        if text[short] then
            amounts[short] = text[short]
        elseif amounts[short] then
            amounts[short] = amounts[short] / perPct
        end
    end
    local total, parts = 0, {}
    for short, v in pairs(amounts) do
        local pts = v * (p[short] or 0)
        if short == "meleeDPS" and slot == 17 then pts = pts * OFFHAND_DPS end
        total = total + pts
        parts[#parts + 1] = { short, v, pts }
    end
    for school, v in pairs(schools) do
        local w = (p.school and p.school[school] or 0) * (p.sp or 0)
        total = total + v * w
        parts[#parts + 1] = { "school", v, v * w, school }
    end
    for _, e in ipairs(relic) do
        local pts, label = ns.RelicPoints(e, p)
        total = total + pts
        parts[#parts + 1] = { "relic", e.amount, pts, label }
    end
    table.sort(parts, function(a, b) return a[3] > b[3] end)
    return total, parts
end

local scoreCache = {}
function ns.Score(link, slot)
    if not link then return 0 end
    local key = slot == 17 and (link .. "#oh") or link
    if not scoreCache[key] then scoreCache[key] = (ns.Breakdown(link, slot == 17 and 17 or nil)) end
    return scoreCache[key]
end

-- Adds where an upgrade comes from to the bottom of an item tooltip.
function ns.AddSourceToTooltip(tip, src, later)
    if not src then return end
    tip:AddLine(" ")
    tip:AddLine("GearScout: " .. src, 0.2, 1, 0.6, true)
    if later then tip:AddLine("Ready at level " .. later, 1, 0.82, 0, true) end
    tip:Show()
end

local function SlotScore(slot)
    return ns.Score(GetInventoryItemLink("player", slot), slot)
end

---------------------------------------------------------------------------
-- Can this character actually use it?
---------------------------------------------------------------------------
-- anyLevel: ignore the look-ahead window (tooltips judge items you'll use later too)
local function CanUse(minLevel, loc, classID, subclassID, anyLevel)
    local cr = ns.classRules
    local lvl = UnitLevel("player")
    if not anyLevel and (minLevel or 0) > lvl + GearScoutDB.lookahead then return false end
    if not SlotsFor(loc, cr, ns.roleRules) then return false end
    if classID == Enum.ItemClass.Armor then
        if loc == "INVTYPE_RELIC" then return cr.relic ~= nil and subclassID == cr.relic end
        if subclassID == 0 then return true end -- necks, rings, trinkets, held-in-off-hand
        if subclassID == 6 then return cr.shield == true end
        local gate = math.max(lvl, minLevel or 0)
        if subclassID == 4 then return cr.plateAt ~= nil and gate >= cr.plateAt end
        if subclassID == 3 and cr.mailAt then return gate >= cr.mailAt end
        return cr.armor[subclassID] == true
    elseif classID == Enum.ItemClass.Weapon then
        return cr.weapons[subclassID] == true
    end
    return false
end

---------------------------------------------------------------------------
-- Where candidate items come from
---------------------------------------------------------------------------
ns.CanUse = CanUse
ns.SlotsFor = SlotsFor

---------------------------------------------------------------------------
-- What an item replaces, and what you'd wear instead
---------------------------------------------------------------------------
local function IsTwoHander(link)
    return link ~= nil and select(4, C_Item.GetItemInfoInstant(link)) == "INVTYPE_2HWEAPON"
end

-- The two best items in your bags for each hand, to pair with a one-hander or
-- off hand when you'd be taking off a two-hander: { [16] = {...}, [17] = {...} }
local function BagHands()
    local out = { [16] = {}, [17] = {} }
    if not C_Container then return out end
    local lvl = UnitLevel("player")
    for bag = 0, 4 do
        for s = 1, C_Container.GetContainerNumSlots(bag) do
            local l = C_Container.GetContainerItemLink(bag, s)
            if l then
                local _, _, _, _, minLevel, _, _, _, loc, _, _, classID, subclassID = C_Item.GetItemInfo(l)
                if loc and loc ~= "INVTYPE_2HWEAPON" and (minLevel or 0) <= lvl
                   and CanUse(minLevel, loc, classID, subclassID, true) then
                    local id = C_Item.GetItemInfoInstant(l)
                    for _, hand in ipairs(SlotsFor(loc, ns.classRules, ns.roleRules, classID, subclassID) or {}) do
                        local list = out[hand]
                        if list then
                            list[#list + 1] = { link = l, id = id, score = ns.Score(l, hand) }
                            table.sort(list, function(a, b) return a.score > b.score end)
                            list[3] = nil
                        end
                    end
                end
            end
        end
    end
    return out
end

local function PickPair(bagHands, hand, skipID)
    for _, e in ipairs(bagHands[hand] or {}) do
        if e.id ~= skipID and e.score > 0 then return e end
    end
end

-- Compares an item with what it would replace. Returns:
--   slot, new (the item's score, plus the bag item it pairs with), cur (what you lose),
--   against = { {link, slot}, ... } (what comes off), pair = { link, slot } or nil
-- A two-hander replaces both hands. Swapping a two-hander for a one-hander or off hand
-- frees the other hand too, so the best fitting item in your bags fills it.
local function Replacement(link, loc, slots, id, bagHands)
    local mh, oh = GetInventoryItemLink("player", 16), GetInventoryItemLink("player", 17)
    if loc == "INVTYPE_2HWEAPON" then
        return { slot = 16, new = ns.Score(link, 16), cur = ns.Score(mh, 16) + ns.Score(oh, 17),
                 against = { { mh, 16 }, { oh, 17 } } }
    end
    local wearing2H = IsTwoHander(mh)
    local best
    for _, s in ipairs(slots) do
        local opt
        if wearing2H and (s == 16 or s == 17) then
            local other = s == 16 and 17 or 16
            bagHands = bagHands or BagHands()
            local pair = PickPair(bagHands, other, id)
            opt = { slot = s, new = ns.Score(link, s) + (pair and pair.score or 0),
                    cur = ns.Score(mh, 16), against = { { mh, 16 } },
                    pair = pair and { pair.link, other } }
        else
            local l = GetInventoryItemLink("player", s)
            opt = { slot = s, new = ns.Score(link, s), cur = ns.Score(l, s), against = { { l, s } } }
        end
        if not best or (opt.new - opt.cur) > (best.new - best.cur) then best = opt end
    end
    return best
end
ns.Replacement = Replacement

local function AddCandidate(list, id, src, link)
    if id then list[#list + 1] = { id = id, src = src, link = link } end
end

-- Everything from QuestieDB you can do soon: content no more than `lookahead`
-- levels above you, and not so far below that it can't beat what you wear.
-- Dungeons inside the other faction's capital city, which you can't realistically run.
local ENEMY_CITY_DUNGEON = {
    Horde = { ["The Stockade"] = true, ["The Hall of Thanes"] = true },
    Alliance = { ["Ragefire Chasm"] = true },
}

local function FromDatabase(list, index)
    local lvl, ahead = UnitLevel("player"), GearScoutDB.lookahead
    local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    local offLimits = ENEMY_CITY_DUNGEON[UnitFactionGroup("player")] or {}
    for _, e in ipairs(index) do
        local dungeon = e.kind == "dungeon" and e.src:match("^(.-) %(")
        if e.ready <= lvl + ahead and e.ready >= lvl - 12
           and not (dungeon and offLimits[dungeon])
           and not (e.questID and done and done(e.questID)) then
            list[#list + 1] = { id = e.id, src = e.src, ready = e.ready, place = e.place,
                                kind = e.kind, questID = e.questID, areaID = e.areaID, npcID = e.npcID }
        end
    end
end

local function FromLearned(list)
    for id, info in pairs(GearScoutDB.seen) do
        AddCandidate(list, id, info.src)
        local c = list[#list]
        if info.src:find("^Quest") then
            c.kind = "quest"
        else
            c.kind, c.place = "drop", info.src -- loot you saw drop: the dungeon's name
        end
    end
end

local function FromBags(list)
    if not C_Container then return end
    for bag = 0, 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local link = C_Container.GetContainerItemLink(bag, slot)
            if link then
                AddCandidate(list, C_Item.GetItemInfoInstant(link), "Already in your bags!", link)
                list[#list].kind = "bag"
            end
        end
    end
end

local function FromQuestLog(list)
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return end
    pcall(function()
        local prev = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
        for i = 1, C_QuestLog.GetNumQuestLogEntries() do
            local info = C_QuestLog.GetInfo(i)
            if info and not info.isHeader and info.questID then
                C_QuestLog.SetSelectedQuest(info.questID)
                local src = "Quest you have: " .. (info.title or "?")
                for j = 1, (GetNumQuestLogChoices(info.questID) or 0) do
                    local link = GetQuestLogItemLink("choice", j, info.questID)
                    if link then
                        AddCandidate(list, C_Item.GetItemInfoInstant(link), src, link)
                        list[#list].kind, list[#list].questID = "quest", info.questID
                    end
                end
                for j = 1, (GetNumQuestLogRewards(info.questID) or 0) do
                    local link = GetQuestLogItemLink("reward", j, info.questID)
                    if link then
                        AddCandidate(list, C_Item.GetItemInfoInstant(link), src, link)
                        list[#list].kind, list[#list].questID = "quest", info.questID
                    end
                end
            end
        end
        if prev then C_QuestLog.SetSelectedQuest(prev) end
    end)
end

---------------------------------------------------------------------------
-- The scan
---------------------------------------------------------------------------
local function Evaluate(candidates)
    wipe(scoreCache)
    local lvl = UnitLevel("player")
    local bagHands = BagHands()
    local equippedIDs, best = {}, {}
    for slot = 1, 18 do
        local id = GetInventoryItemID("player", slot)
        if id then equippedIDs[id] = true end
    end

    for _, c in ipairs(candidates) do
        local name, link, _, _, minLevel, _, _, _, loc, icon, _, classID, subclassID, bindType =
            C_Item.GetItemInfo(c.link or c.id)
        -- /gs boe: skip Bind on Equip drops (random loot others often roll Need on or sell).
        -- Quest rewards and items already in your bags always count.
        local skipBoE = GearScoutDB.hideBoE and bindType == BIND_ON_EQUIP
            and (c.kind == "dungeon" or c.kind == "drop")
        if name and not skipBoE and not equippedIDs[c.id] and not ns.IsIgnored(c.id) and ns.SourceAllowed(c)
           and CanUse(minLevel, loc, classID, subclassID)
           and SlotsFor(loc, ns.classRules, ns.roleRules, classID, subclassID) then
            link = c.link or link
            local slots = SlotsFor(loc, ns.classRules, ns.roleRules, classID, subclassID)
            local rep = Replacement(link, loc, slots, c.id, bagHands)
            local slot, cur = rep.slot, rep.cur
            local gain = rep.new - cur
            if gain > 0.5 then
                local prev = best[c.id]
                local readyAt = math.max(minLevel or 0, c.ready or 0)
                -- one entry per item: bags first, then whichever source you can do soonest
                local better = not prev or c.src:find("bags")
                    or (not prev.src:find("bags") and readyAt < (prev.readyAt or 999))
                if better then
                    best[c.id] = {
                        link = link, icon = icon, src = c.src, gain = gain,
                        pct = cur > 0 and (gain / cur * 100) or nil,
                        slot = slot, group = slots[1], readyAt = readyAt,
                        later = readyAt > lvl and readyAt or nil, place = c.place,
                        itemID = c.id, kind = c.kind, questID = c.questID, areaID = c.areaID, npcID = c.npcID,
                        dropChance = (c.kind == "dungeon" or c.kind == "drop") and ns.DropChance(c.id, c.npcID) or nil,
                    }
                end
            end
        end
    end

    local sorted = {}
    for _, v in pairs(best) do sorted[#sorted + 1] = v end
    table.sort(sorted, function(a, b)
        if (a.later ~= nil) ~= (b.later ~= nil) then return a.later == nil end -- usable now first
        return a.gain > b.gain
    end)

    -- top two overall, preferring different slots
    local picks = { sorted[1] }
    for i = 2, #sorted do
        if sorted[i].group ~= sorted[1].group then picks[2] = sorted[i]; break end
    end
    if not picks[2] then picks[2] = sorted[2] end

    -- best two per slot, for the browser
    local bySlot = {}
    for _, v in ipairs(sorted) do
        local g = bySlot[v.group]
        if not g then g = {}; bySlot[v.group] = g end
        if #g < 2 then g[#g + 1] = v end
    end
    -- Where to go: for each place, its best upgrade per slot; rank by slots covered, then total gain.
    local byPlace = {}
    for _, v in ipairs(sorted) do
        if v.place then
            local P = byPlace[v.place]
            if not P then P = { name = v.place, slots = {} }; byPlace[v.place] = P end
            local cur = P.slots[v.group]
            if not cur or v.gain > cur.gain then P.slots[v.group] = v end
        end
    end
    local places = {}
    for _, P in pairs(byPlace) do
        P.count, P.total, P.items = 0, 0, {}
        for _, v in pairs(P.slots) do
            P.count, P.total = P.count + 1, P.total + v.gain
            P.items[#P.items + 1] = v
        end
        table.sort(P.items, function(a, b) return a.gain > b.gain end)
        places[#places + 1] = P
    end
    table.sort(places, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.total > b.total
    end)

    -- Biggest single upgrade you can use now (else the biggest coming soon)
    local biggest
    for _, v in ipairs(sorted) do
        if not v.later and (not biggest or v.gain > biggest.gain) then biggest = v end
    end
    biggest = biggest or sorted[1]

    -- Per-dungeon summary for the API: slots upgraded and the best % gain
    local byDungeon = {}
    for _, v in ipairs(sorted) do
        local name = (v.kind == "dungeon" or v.kind == "drop") and v.place
            or (v.kind == "quest" and v.areaID and ns.dungeonAreas and ns.dungeonAreas[v.areaID])
        if name then
            local D = byDungeon[name]
            if not D then
                D = { dungeonName = name, groups = {}, bestPct = 0 }
                byDungeon[name] = D
            end
            if v.areaID and (v.kind ~= "quest" or ns.dungeonAreas[v.areaID]) then D.areaID = D.areaID or v.areaID end
            D.groups[v.group] = true
            D.bestPct = math.max(D.bestPct, v.pct or 100)
        end
    end
    local dungeons = {}
    for _, D in pairs(byDungeon) do
        local n = 0
        for _ in pairs(D.groups) do n = n + 1 end
        dungeons[#dungeons + 1] = { dungeonName = D.dungeonName, areaID = D.areaID, slots = n, bestPct = D.bestPct }
    end
    table.sort(dungeons, function(a, b)
        if a.slots ~= b.slots then return a.slots > b.slots end
        return a.bestPct > b.bestPct
    end)

    return picks, #sorted, bySlot, { biggest = biggest, places = places, upgrades = sorted, dungeons = dungeons }
end

local function Progress(text)
    if ns.OnProgress then ns.OnProgress(text) end
    if ns.OnBrowserProgress then ns.OnBrowserProgress(text) end
end

local scanning = false
local queue = {}

local function LoadAndEvaluate(candidates)
    local pending, finished = #candidates, false
    local function finish()
        if finished then return end
        finished, scanning = true, false
        local picks, total, bySlot, extra = Evaluate(candidates)
        ns.lastExtra, ns.lastStale = extra, false -- for the minimap tooltip and the API
        local callbacks = queue
        queue = {}
        for _, cb in ipairs(callbacks) do cb(picks, total, bySlot, extra) end
        if ns.OnScanFinished then pcall(ns.OnScanFinished) end
    end
    if pending == 0 then return finish() end
    for _, c in ipairs(candidates) do
        local item = Item:CreateFromItemID(c.id)
        if item:IsItemEmpty() then
            pending = pending - 1
        else
            item:ContinueOnItemLoad(function()
                pending = pending - 1
                if pending <= 0 then finish() end
            end)
        end
    end
    if pending <= 0 then finish() end
    C_Timer.After(10, finish) -- don't wait forever on items the server never sends
end

function ns.Scan(onDone)
    if onDone then queue[#queue + 1] = onDone end
    if scanning then return end
    if InCombatLockdown() then
        if not ns.pendingScan then Print("I'll check once you're out of combat.") end
        ns.pendingScan = true
        return
    end
    scanning = true
    Setup()
    ns.BuildIndex(function(i, n)
        Progress(("Reading the game database... %d%%"):format(i / n * 100))
    end, function(index)
        ns.lastIndexSize = #index
        local candidates = {}
        FromDatabase(candidates, index); FromLearned(candidates)
        FromQuestLog(candidates); FromBags(candidates)
        ns.lastCandidates = #candidates
        Progress("Comparing " .. #candidates .. " items to your gear...")
        LoadAndEvaluate(candidates)
    end)
end

local function RefreshAll()
    ns.lastStale = true -- gear, level or role changed: the minimap tooltip rescans next time
    if ns.CheckRoleChange then pcall(ns.CheckRoleChange) end
    if ns.Refresh then ns.Refresh() end
    if ns.RefreshBrowser then ns.RefreshBrowser() end
end
ns.RefreshAll = RefreshAll

---------------------------------------------------------------------------
-- Learning: remember gear you see drop in dungeons and quest rewards offered
---------------------------------------------------------------------------
local function Learn(link, src)
    if not link or (issecretvalue and issecretvalue(link)) then return end
    local id, _, _, loc = C_Item.GetItemInfoInstant(link)
    if id and IsGear(loc) and not GearScoutDB.seen[id] then
        GearScoutDB.seen[id] = { src = src }
    end
end

local function DungeonName()
    local name, instanceType = GetInstanceInfo()
    if instanceType == "party" then return name end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "LOOT_OPENED", "CHAT_MSG_LOOT", "QUEST_DETAIL", "QUEST_COMPLETE",
                     "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED",
                     "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED",
                     "BAG_UPDATE_DELAYED", "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do
    pcall(ev.RegisterEvent, ev, e) -- not every event exists on every client
end
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        GearScoutDB = GearScoutDB or {}
        for k, v in pairs(DEFAULTS) do if GearScoutDB[k] == nil then GearScoutDB[k] = v end end
        GearScoutDB.allow2H = nil -- replaced by roles
    elseif event == "LOOT_OPENED" then
        local dn = DungeonName()
        if dn then for i = 1, GetNumLootItems() do Learn(GetLootSlotLink(i), dn) end end
    elseif event == "CHAT_MSG_LOOT" then
        local dn = DungeonName()
        if dn and type(arg1) == "string" and not (issecretvalue and issecretvalue(arg1)) then
            for link in arg1:gmatch("|c.-|Hitem:.-|h|r") do Learn(link, dn) end
        end
    elseif event == "QUEST_DETAIL" or event == "QUEST_COMPLETE" then
        local src = "Quest: " .. (GetTitleText() or "?")
        for i = 1, (GetNumQuestChoices() or 0) do Learn(GetQuestItemLink("choice", i), src) end
        for i = 1, (GetNumQuestRewards() or 0) do Learn(GetQuestItemLink("reward", i), src) end
    elseif event == "PLAYER_LEVEL_UP" then
        C_Timer.After(1, function() Print("Ding! Type /gs ui to see your best upgrades.") end)
        RefreshAll()
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        RefreshAll()
    elseif event == "PLAYER_TALENT_UPDATE" or event == "TRAIT_CONFIG_UPDATED" or event == "CHARACTER_POINTS_CHANGED" then
        if (ns.lastRole and ns.GetRole() ~= ns.lastRole)
           or (ns.profileKey and ns.GetProfileKey() ~= ns.profileKey) then RefreshAll() end
    elseif event == "BAG_UPDATE_DELAYED" or event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" then
        ns.lastStale = true -- new items or quests: rescan next time the minimap tooltip shows
    elseif event == "PLAYER_REGEN_ENABLED" and ns.pendingScan then
        ns.pendingScan = nil; ns.Scan()
    end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
-- After a scoring setting changes: rescore everything with the new profile
local function Rescore()
    wipe(scoreCache)
    Setup()
    RefreshAll()
end
ns.Rescore = Rescore

local function ShowStats()
    Setup()
    Print("Scoring as " .. (ns.profile.label or "?"))
    local parts = {}
    for i, e in ipairs(ns.StatRanking(ns.profile)) do
        if i > 8 then break end
        parts[#parts + 1] = (ns.STAT_LABEL[e[1]] or e[1])
    end
    Print("Stat priority: " .. table.concat(parts, " > "))
    Print("Main hand: " .. ns.MainHandLabel())
    if ns.StatOrder() then Print("Your order is on. /gs stats reset goes back to the spec's priority.") end
end
ns.ShowStats = ShowStats

-- Hide or show Bind on Equip drops (the /gs boe command and the checkbox in /gs ui)
function ns.SetHideBoE(on)
    GearScoutDB.hideBoE = on and true or false
    Print(GearScoutDB.hideBoE and "Bind on Equip drops are now hidden. Quest rewards and items in your bags still show."
        or "Bind on Equip drops are shown again.")
    if ns.OnBoEChanged then pcall(ns.OnBoEChanged) end
    RefreshAll()
end

SLASH_GEARSCOUT1 = "/gs"
SLASH_GEARSCOUT2 = "/gearup"
SLASH_GEARSCOUT3 = "/gearscout"
---------------------------------------------------------------------------
-- Comparing one item with what you're wearing (tooltips, /gs item)
---------------------------------------------------------------------------
local function PartKey(part)
    if part[1] == "school" or part[1] == "relic" then return part[1] .. ":" .. part[4] end
    return part[1]
end
local function PartName(part)
    if part[1] == "school" then return part[4] .. " spell damage" end
    if part[1] == "relic" then return part[4] end
    return ns.STAT_LABEL[part[1]] or part[1]
end

-- Returns nil for things that aren't gear. Otherwise a table:
--   usable (false: wrong class/role), later (needs a higher level), equipped (you're wearing it),
--   score, cur, gain, against (links it's compared with), diffs (biggest stat differences first)
function ns.Compare(link)
    if not link then return nil end
    local _, itemLink, _, _, minLevel, _, _, _, loc, _, _, classID, subclassID = C_Item.GetItemInfo(link)
    if not loc or not IsGear(loc) then return nil end
    if not ns.profile then Setup() end
    itemLink = itemLink or link
    local id = C_Item.GetItemInfoInstant(itemLink)
    local r = { against = {} }
    local slots = SlotsFor(loc, ns.classRules, ns.roleRules, classID, subclassID)
    if not slots or not CanUse(minLevel, loc, classID, subclassID, true) then
        r.usable = false
        if SlotsFor(loc, ns.classRules, ns.roleRules) and CanUse(minLevel, loc, classID, subclassID, true) then
            r.why = "not a main-hand type you use (" .. ns.MainHandLabel() .. ")"
        end
        return r
    end
    r.usable = true
    r.later = (minLevel or 0) > UnitLevel("player") and minLevel or nil
    for sl = 1, 18 do
        if GetInventoryItemID("player", sl) == id then r.equipped = true end
    end
    r.ignored = ns.IsIgnored(id)
    -- What it replaces: both hands for a two-hander, else the weaker ring/trinket/hand
    local rep = Replacement(itemLink, loc, slots, id)
    r.slot, r.cur = rep.slot, rep.cur
    r.score = ns.Score(itemLink, r.slot)
    r.gain = rep.new - rep.cur
    r.pair = rep.pair and rep.pair[1]
    r.against, r.againstSlots = {}, {}
    for _, a in ipairs(rep.against) do
        if a[1] then r.against[#r.against + 1] = a[1]; r.againstSlots[#r.againstSlots + 1] = a[2] end
    end
    -- Stat-by-stat differences
    local diff = {}
    local function Add(l, sign, sl)
        if not l then return end
        local _, parts = ns.Breakdown(l, sl)
        for _, part in ipairs(parts) do
            local k = PartKey(part)
            local d = diff[k] or { name = PartName(part), amount = 0, pts = 0 }
            d.amount = d.amount + sign * part[2]
            d.pts = d.pts + sign * part[3]
            diff[k] = d
        end
    end
    Add(itemLink, 1, r.slot)
    if rep.pair then Add(rep.pair[1], 1, rep.pair[2]) end
    for _, a in ipairs(rep.against) do Add(a[1], -1, a[2]) end
    r.diffs = {}
    for _, d in pairs(diff) do
        if math.abs(d.amount) > 0.001 then r.diffs[#r.diffs + 1] = d end
    end
    table.sort(r.diffs, function(a, b) return math.abs(a.pts) > math.abs(b.pts) end)
    return r
end

local function Fmt(n)
    if math.abs(n - math.floor(n + 0.5)) < 0.05 then return ("%+d"):format(math.floor(n + 0.5)) end
    return ("%+.1f"):format(n)
end

-- Adds the GearScout comparison to an item tooltip.
function ns.AddScoreToTooltip(tip, link)
    local r = ns.Compare(link)
    if not r then return end
    local label = ns.profile and ns.profile.label or "?"
    tip:AddLine(" ")
    if r.usable == false then
        tip:AddLine("GearScout: " .. (r.why or ("not for your class or role (" .. label .. ")")), 0.5, 0.5, 0.5, true)
        tip:Show()
        return
    end
    if r.equipped then
        tip:AddLine(("GearScout: you're wearing this (score %.1f as %s)"):format(r.score, label), 0.2, 1, 0.6, true)
        tip:Show()
        return
    end
    local vs = r.against[1] and (" vs " .. r.against[1] .. (r.against[2] and " + off hand" or "")) or " vs empty slot"
    if r.pair then vs = vs .. " (with " .. r.pair .. " from your bags)" end
    local color = r.gain > 0.05 and "|cff00ff00" or (r.gain < -0.05 and "|cffff5555" or "|cffcccccc")
    tip:AddLine(("GearScout (%s): %s%+.1f|r%s"):format(label, color, r.gain, vs), 0.2, 1, 0.6, true)
    for i = 1, math.min(#r.diffs, 5) do
        local d = r.diffs[i]
        local c = d.pts > 0.05 and { 0, 1, 0 } or (d.pts < -0.05 and { 1, 0.33, 0.33 } or { 0.7, 0.7, 0.7 })
        tip:AddDoubleLine("   " .. d.name .. " " .. Fmt(d.amount), ("%+.1f"):format(d.pts), 0.85, 0.85, 0.85, c[1], c[2], c[3])
    end
    if r.later then tip:AddLine("   Usable at level " .. r.later, 1, 0.82, 0) end
    if r.ignored then tip:AddLine("   Ignored: won't be suggested. /gs ignored to manage", 0.6, 0.6, 0.6, true) end
    local chance, npc = ns.DropChance((C_Item.GetItemInfoInstant(link)))
    if chance then
        tip:AddLine(("   Drop chance: %s from %s |cff808080(vanilla rate)|r")
            :format(ns.FormatChance(chance), ns.DropperName(npc) or "its boss"), 0.85, 0.85, 0.85, true)
    end
    tip:Show()
end

-- Every item tooltip in the game (bags, loot, quest rewards, chat links). /gs tooltip turns it off.
local function OnItemTooltip(tip)
    if not (GearScoutDB and (GearScoutDB.tooltip ~= false or ns.forceTooltip)) then return end
    if tip ~= GameTooltip and tip ~= ItemRefTooltip then return end
    if InCombatLockdown() then return end
    local ok, _, link = pcall(tip.GetItem, tip)
    if not ok or not link or (issecretvalue and issecretvalue(link)) then return end
    pcall(ns.AddScoreToTooltip, tip, link)
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
else
    for _, t in ipairs({ GameTooltip, ItemRefTooltip }) do
        if t and t.HookScript then pcall(t.HookScript, t, "OnTooltipSetItem", OnItemTooltip) end
    end
end

-- /gs item <shift-click an item>: how GearScout scores it, stat by stat
local function ExplainItem(link)
    Setup()
    local item = Item:CreateFromItemLink(link)
    if item:IsItemEmpty() then Print("That doesn't look like an item link."); return end
    item:ContinueOnItemLoad(function()
        local _, itemLink, _, _, minLevel, _, _, _, loc, _, _, classID, subclassID = C_Item.GetItemInfo(link)
        itemLink = itemLink or link
        local function Show(l, title, sl)
            local total, parts = ns.Breakdown(l, sl)
            local halfDPS = false
            for _, part in ipairs(parts) do if sl == 17 and part[1] == "meleeDPS" then halfDPS = true end end
            Print(("%s %s: |cffffffff%.1f|r%s"):format(title, l, total,
                halfDPS and " |cff808080(off hand: weapon DPS counts half)|r" or ""))
            for _, part in ipairs(parts) do
                local short, amount, pts = part[1], part[2], part[3]
                local name = short == "school" and (part[4] .. " spell damage")
                    or (short == "relic" and part[4]) or (ns.STAT_LABEL[short] or short)
                local color = pts > 0 and "|cff00ff00" or "|cff808080"
                print(("   %s: %s  ->  %s%.1f|r"):format(name, amount, color, pts))
            end
            return total
        end
        Print("Scoring as " .. (ns.profile.label or "?") .. ". Change with /gs role.")
        local slots = SlotsFor(loc, ns.classRules, ns.roleRules, classID, subclassID)
        if not slots and SlotsFor(loc, ns.classRules, ns.roleRules) then
            Show(itemLink, "Item")
            Print("|cffff5555Not a main-hand type you use: " .. ns.MainHandLabel() .. ". Change with /gs weapons.|r")
            return
        end
        if not slots then
            Show(itemLink, "Item")
            Print("|cffff5555Your class or role can't use this in any slot.|r")
            return
        end
        if not CanUse(minLevel, loc, classID, subclassID) then
            Print("|cffffd100Note: you can't use this yet (class rules or level).|r")
        end
        if ns.IsIgnored(C_Item.GetItemInfoInstant(itemLink)) then
            Print("|cff808080You're ignoring this item, so it won't be suggested. /gs ignored to manage.|r")
        end
        -- Compare with what it would replace (the weaker ring/trinket; both hands for a two-hander)
        local rep = Replacement(itemLink, loc, slots, (C_Item.GetItemInfoInstant(itemLink)))
        local new = Show(itemLink, "Item", rep.slot)
        if rep.pair then new = new + Show(rep.pair[1], "Plus, from your bags,", rep.pair[2]) end
        local cur, wearing = 0, 0
        for _, a in ipairs(rep.against) do
            if a[1] then
                cur = cur + Show(a[1], "Wearing (" .. (ns.SLOT_NAME[a[2]] or "?") .. ")", a[2])
                wearing = wearing + 1
            end
        end
        if wearing == 0 then Print("Wearing: nothing in that slot") end
        if rep.pair or #rep.against > 1 then
            Print(("Total: |cffffffff%.1f|r vs |cffffffff%.1f|r"):format(new, cur))
        end
        local gain = new - cur
        Print(("Change: %s%+.1f|r"):format(gain >= 0 and "|cff00ff00" or "|cffff5555", gain))
    end)
end
ns.ExplainItem = ExplainItem

-- An item link in the text, or an item found by name: GearScout's last results, what you
-- wear, your bags, then the game's item cache. "[Gloves of Holy Might]" and "holy might" both work.
local function FindItem(text)
    local link = text:match("|c.-|Hitem:.-|h.-|h|r") or text:match("|Hitem:.-|h.-|h")
    if link then return link end
    local want = text:gsub("^%s*%[?", ""):gsub("%]?%s*$", ""):lower()
    if want == "" then return nil end
    local best
    local function Try(l)
        if not l then return end
        local name = C_Item.GetItemInfo(l)
        if not name then return end
        name = name:lower()
        if name == want then best = l; return true end
        if not best and name:find(want, 1, true) then best = l end
    end
    for _, v in ipairs((ns.lastExtra and ns.lastExtra.upgrades) or {}) do if Try(v.link) then return best end end
    for slot = 1, 18 do if Try(GetInventoryItemLink("player", slot)) then return best end end
    if C_Container then
        for bag = 0, 4 do
            for s = 1, C_Container.GetContainerNumSlots(bag) do
                if Try(C_Container.GetContainerItemLink(bag, s)) then return best end
            end
        end
    end
    if best then return best end
    local _, cached = C_Item.GetItemInfo(text:gsub("^%s*%[?", ""):gsub("%]?%s*$", ""))
    return cached
end

SlashCmdList.GEARSCOUT = function(msg)
    msg = msg or ""
    -- /gs ignore <item>: ignore it (or stop ignoring it)
    local ignoreArg = msg:match("^%s*[Ii][Gg][Nn][Oo][Rr][Ee]%s+(.+)$")
    if ignoreArg then
        Setup()
        local link = FindItem(ignoreArg)
        if link then ns.ToggleIgnore(link)
        else Print("Couldn't find that item. Try /gs ignore, then Shift-click the item into the chat box.") end
        return
    end
    local itemArg = msg:match("^%s*[Ii][Tt][Ee][Mm]%s+(.+)$")
        or (msg:find("|Hitem:", 1, true) and msg) or msg:match("^%s*(%[.+%])%s*$")
    if itemArg then
        local link = FindItem(itemArg)
        if link then ExplainItem(link)
        else Print("Couldn't find that item. Try /gs item, then Shift-click the item into the chat box (or click it in /gs ui).") end
        return
    end
    local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    if cmd == "" then
        ns.Toggle()
    elseif cmd == "ui" then
        ns.ToggleBrowser()
    elseif cmd == "ahead" and tonumber(arg) then
        GearScoutDB.lookahead = tonumber(arg)
        Print("Now looking " .. arg .. " levels ahead.")
        RefreshAll()
    elseif cmd == "role" then
        local pick
        if arg == "auto" then
            ns.SetRole(nil)
        else
            for _, r in ipairs(ns.ROLES) do
                if r == arg or r:gsub("_", "") == arg or ns.ROLE_NAME[r]:lower():find(arg, 1, true) == 1 then pick = r end
            end
            if not pick or arg == "" then
                Print("Roles: auto, tank, melee_str, melee_agi, ranged, caster, healer")
                Print("Now scoring as: " .. ns.RoleLabel())
                return
            end
            ns.SetRole(pick)
        end
        Print("Now scoring as: " .. ns.RoleLabel())
        RefreshAll()
    elseif cmd == "minimap" then
        ns.ToggleMinimapButton()
    elseif cmd == "tooltip" then
        GearScoutDB.tooltip = GearScoutDB.tooltip == false
        Print("Item tooltips " .. (GearScoutDB.tooltip and "now show" or "no longer show") .. " the GearScout comparison. (GearScout's own windows always do.)")
    elseif cmd == "pvp" then
        local on = arg == "on" or (arg ~= "off" and not ns.IsPvP())
        ns.SetPvP(on)
        Print(on and "PvP weights on: Hit and Expertise count for less, Stamina and Crit for more."
            or "PvP weights off: back to PvE weights.")
        Rescore()
    elseif cmd == "stats" then
        if arg == "" then return ShowStats() end
        if ns.SetStatOrder(arg) then Rescore(); ShowStats() end
    elseif cmd == "weapons" or cmd == "weapon" then
        if arg ~= "" then
            if not ns.SetMainHandTypes(arg) then return end
            Rescore()
        end
        Setup()
        Print("Main-hand upgrades: " .. ns.MainHandLabel() .. ". Change with /gs weapons dagger sword | any | auto")
    elseif cmd == "ignored" or cmd == "ignore" then
        ns.ToggleIgnored()
    elseif cmd == "sources" or cmd == "source" or cmd == "options" or cmd == "config" or cmd == "settings" then
        ns.ToggleSources()
    elseif cmd == "boe" then
        ns.SetHideBoE(not GearScoutDB.hideBoE)
    elseif cmd == "updates" or cmd == "update" then
        ns.ToggleUpdates()
    elseif cmd == "spec" then
        local pts = ns.TalentPoints()
        Print("Talent points per tree: " .. (pts and table.concat(pts, " / ") or "couldn't read them"))
        Print("Scoring as: " .. ns.RoleLabel())
    elseif cmd == "verify" then
        ns.Scan(function()
            local learned = 0
            for _ in pairs(GearScoutDB.seen) do learned = learned + 1 end
            Print("Quest & dungeon data from: " .. (ns.indexSource or "?"))
            Print(("Database sources: %d | Learned items: %d | Checked this scan: %d (level %d, looking %d ahead)")
                :format(ns.lastIndexSize or 0, learned, ns.lastCandidates or 0, UnitLevel("player"), GearScoutDB.lookahead))
            Print("Scoring as: " .. ns.RoleLabel())
        end)
    else
        Print("/gs — top 2 upgrades | /gs ui — browse every slot | /gs role — show or set your role | /gs ahead N — look N levels ahead | /gs item [name or Shift-click] — how an item scores | /gs tooltip — comparison on item tooltips on/off | /gs sources — choose sources: quests, dungeon drops, each dungeon (checkboxes) | /gs boe — hide/show Bind on Equip drops | /gs ignored — items you've ignored (right-click an upgrade to ignore it) | /gs ignore [item] — ignore or un-ignore an item | /gs pvp — PvP weights on/off | /gs stats [agi > crit > ...] — show or set your stat order | /gs weapons [dagger ...] — main-hand types | /gs minimap — show/hide the minimap button | /gs updates — new version notices on/off | /gs spec — talent check | /gs verify — data check  (/gearup works too)")
    end
end
