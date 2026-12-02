local _, ns = ...

-- Per-character choices layered on top of the spec's stat profile:
--   /gs pvp      PvP weights (less Hit and Expertise, more Stamina and Crit)
--   /gs stats    your own stat order, e.g. /gs stats agi > crit > hit > ap
--   /gs weapons  main-hand weapon types to recommend, e.g. /gs weapons dagger

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

local function DB(name)
    GearScoutDB[name] = GearScoutDB[name] or {}
    return GearScoutDB[name]
end

---------------------------------------------------------------------------
-- Weapon types
---------------------------------------------------------------------------
-- Weapon subclass IDs, by family (one- and two-handed together)
local WEAPON = {
    dagger = { 15 }, sword = { 7, 8 }, mace = { 4, 5 }, axe = { 0, 1 }, fist = { 13 },
    staff = { 10 }, polearm = { 6 },
}
local FAMILY_NAME = {
    [15] = "Daggers", [7] = "Swords", [8] = "Swords", [4] = "Maces", [5] = "Maces", [0] = "Axes", [1] = "Axes",
    [13] = "Fist weapons", [10] = "Staves", [6] = "Polearms",
}
local TWO_HAND = { [1] = true, [5] = true, [8] = true, [10] = true, [6] = true }
local WEAPON_ALIAS = {
    dagger = "dagger", daggers = "dagger", sword = "sword", swords = "sword", mace = "mace", maces = "mace",
    axe = "axe", axes = "axe", fist = "fist", fists = "fist", fistweapon = "fist", fistweapons = "fist",
    staff = "staff", staves = "staff", polearm = "polearm", polearms = "polearm",
}

-- The main-hand types to recommend: your choice, else your spec's default (nil = any)
function ns.MainHandTypes()
    local mine = DB("weapons")[CharKey()]
    if mine == "any" then return nil, "set by you" end
    if type(mine) == "table" then return mine, "set by you" end
    local p = ns.baseProfile or ns.profile
    if p and p.mainHand then
        -- Specs that dual wield once they can (Enhancement): one-handers only after Dual Wield
        if p.dualWieldOneHand and CanDualWield and CanDualWield() then
            local list = {}
            for _, t in ipairs(p.mainHand) do if not TWO_HAND[t] then list[#list + 1] = t end end
            return list, p.label .. ", dual wield"
        end
        return p.mainHand, p.label
    end
    return nil
end

function ns.MainHandAllowed(subclassID)
    local types = ns.MainHandTypes()
    if not types then return true end
    for _, t in ipairs(types) do if t == subclassID then return true end end
    return false
end

function ns.MainHandLabel()
    local types, why = ns.MainHandTypes()
    if not types then return "any weapon type" .. (why and (" (" .. why .. ")") or "") end
    local names, seen = {}, {}
    for _, t in ipairs(types) do
        local n = FAMILY_NAME[t] or tostring(t)
        if not seen[n] then seen[n] = true; names[#names + 1] = n end
    end
    return table.concat(names, ", ") .. (why and (" (" .. why .. ")") or "")
end

function ns.SetMainHandTypes(arg)
    arg = (arg or ""):lower()
    local store = DB("weapons")
    if arg == "auto" or arg == "reset" then
        store[CharKey()] = nil
    elseif arg == "any" or arg == "all" then
        store[CharKey()] = "any"
    else
        local list, seen = {}, {}
        for word in arg:gmatch("[%a]+") do
            local key = WEAPON_ALIAS[word]
            if not key then
                ns.Print("Unknown weapon type '" .. word .. "'. Use dagger, sword, mace, axe, fist, staff, polearm, any or auto.")
                return false
            end
            if not seen[key] then
                seen[key] = true
                for _, id in ipairs(WEAPON[key]) do list[#list + 1] = id end
            end
        end
        if #list == 0 then return false end
        store[CharKey()] = list
    end
    return true
end

---------------------------------------------------------------------------
-- PvP
---------------------------------------------------------------------------
function ns.IsPvP() return DB("pvp")[CharKey()] == true end
function ns.SetPvP(on) DB("pvp")[CharKey()] = on and true or nil end

-- Players are easier to hit than bosses, and staying alive matters more
local PVP_MULT = { hit = 0.5, exp = 0.5, sta = 1.4, crit = 1.45 }
local PVP_MIN_STA = 0.45

---------------------------------------------------------------------------
-- Your own stat order
---------------------------------------------------------------------------
-- Roughly how much item budget one point of each stat costs (1 Agility = 1; 2 Attack
-- Power cost the same as 1 Agility; 1% Crit costs about 14). A stat's value per point of
-- budget is its weight divided by its cost; that puts every stat on one scale.
local COST = {
    agi = 1, str = 1, sta = 0.67, int = 1, spi = 1, ap = 0.5, rap = 0.4, armor = 0.07,
    hit = 10, crit = 14, exp = 10, haste = 10, def = 1.5, dodge = 12, parry = 20, block = 5,
    blockv = 0.5, sp = 0.86, heal = 0.45, mp5 = 2.5, meleeDPS = 7, rangedDPS = 7,
}
local STAT_ALIAS = {
    agi = "agi", agility = "agi", str = "str", strength = "str", sta = "sta", stam = "sta", stamina = "sta",
    int = "int", intellect = "int", spi = "spi", spirit = "spi", ap = "ap", attackpower = "ap",
    rap = "rap", rangedap = "rap", armor = "armor", hit = "hit", crit = "crit", critical = "crit",
    exp = "exp", expertise = "exp", haste = "haste", def = "def", defense = "def", dodge = "dodge",
    parry = "parry", block = "block", blockvalue = "blockv", sp = "sp", spellpower = "sp",
    heal = "heal", healing = "heal", mp5 = "mp5", dps = "meleeDPS", weapon = "meleeDPS",
    weapondps = "meleeDPS", weapondamage = "meleeDPS", rangeddps = "rangedDPS", ranged = "rangedDPS",
}
local STEP = 0.85 -- each stat in your list counts this much of the one before it

function ns.StatOrder() return DB("statOrder")[CharKey()] end

function ns.SetStatOrder(arg)
    arg = (arg or ""):lower()
    if arg == "reset" or arg == "auto" then DB("statOrder")[CharKey()] = nil; return true end
    local list, seen = {}, {}
    for word in arg:gsub("%s+", ""):gmatch("[^>,]+") do
        local key = STAT_ALIAS[word]
        if not key then
            ns.Print("Unknown stat '" .. word .. "'. Try agi, str, sta, ap, crit, hit, exp, haste, dps, sp, int, spi, mp5.")
            return false
        end
        if not seen[key] then seen[key] = true; list[#list + 1] = key end
    end
    if #list < 2 then
        ns.Print("List at least two stats, best first: /gs stats agi > crit > hit > ap")
        return false
    end
    DB("statOrder")[CharKey()] = list
    return true
end

---------------------------------------------------------------------------
-- The profile GearScout scores with: spec profile, then PvP, then your order
---------------------------------------------------------------------------
function ns.EffectiveProfile(base)
    ns.baseProfile = base
    local p = {}
    for k, v in pairs(base) do p[k] = v end
    local tags = {}
    if ns.IsPvP() then
        for stat, m in pairs(PVP_MULT) do if p[stat] then p[stat] = p[stat] * m end end
        p.sta = math.max(p.sta or 0, PVP_MIN_STA)
        tags[#tags + 1] = "PvP"
    end
    local order = ns.StatOrder()
    if order then
        local top = 0
        for _, s in ipairs(order) do top = math.max(top, (p[s] or 0) / COST[s]) end
        if top == 0 then
            for s, c in pairs(COST) do top = math.max(top, (p[s] or 0) / c) end
        end
        for i, s in ipairs(order) do
            p[s] = top * STEP ^ (i - 1) * COST[s]
        end
        tags[#tags + 1] = "your stat order"
    end
    if #tags > 0 then p.label = base.label .. " (" .. table.concat(tags, ", ") .. ")" end
    return p
end

-- Stats ranked by what they're worth per point of item budget, for /gs stats and the Role tooltip
function ns.StatRanking(p)
    local list = {}
    for s, c in pairs(COST) do
        local v = (p[s] or 0) / c
        if v > 0.05 then list[#list + 1] = { s, v } end
    end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    return list
end

---------------------------------------------------------------------------
-- Ignored items (per character): right-click an upgrade, /gs ignore, /gs ignored
---------------------------------------------------------------------------
-- GearScoutDB.ignored[character][itemID] = item link (for showing it in the list)
local function Ignored()
    local all = DB("ignored")
    local key = CharKey()
    all[key] = all[key] or {}
    return all[key]
end

function ns.IsIgnored(id)
    if not id or not GearScoutDB then return false end
    local all = GearScoutDB.ignored
    local mine = all and all[CharKey()]
    return mine ~= nil and mine[id] ~= nil
end

function ns.SetIgnored(id, on, link)
    if not id then return end
    Ignored()[id] = on and (link or true) or nil
    if ns.OnIgnoredChanged then pcall(ns.OnIgnoredChanged) end
end

function ns.ClearIgnored()
    wipe(Ignored())
    if ns.OnIgnoredChanged then pcall(ns.OnIgnoredChanged) end
end

-- { { id = 1234, link = "|c...|r" or nil }, ... } sorted by item name
function ns.IgnoredList()
    local out = {}
    for id, link in pairs(Ignored()) do
        local l = type(link) == "string" and link or select(2, C_Item.GetItemInfo(id))
        out[#out + 1] = { id = id, link = l, name = (l and l:match("%[(.-)%]")) or ("item " .. id) }
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

function ns.IgnoredCount()
    local n = 0
    for _ in pairs(Ignored()) do n = n + 1 end
    return n
end
