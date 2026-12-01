local _, ns = ...

-- Relics (Shaman totems): their bonuses are spell-specific "Equip:" lines that the
-- normal stat scan can't see, e.g.
--   "Increases damage done by Chain Lightning and Lightning Bolt by up to 33."
--   "Increases the amount healed by Chain Heal by up to 20."
--   "Reduces the mana cost of your Lightning Bolt spells by 15."
-- Each spec profile lists how much it leans on each spell (spellUse, in Data.lua);
-- a bonus to a spell counts as that much Spell Power, Healing or mana regen.

local KINDS = {
    { "dmg",  "increases [%a ]-damage done by (.-) by up to (%d+)" },
    { "dmg",  "increases [%a ]-damage done by (.-) by (%d+)" },
    { "dmg",  "increases [%a ]-damage of (.-) by up to (%d+)" },
    { "heal", "increases [%a ]-heal[%a]* [%a ]-by (.-) by up to (%d+)" },
    { "heal", "increases [%a ]-heal[%a]* [%a ]-of (.-) by up to (%d+)" },
    { "heal", "increases [%a ]-heal[%a]* [%a ]-by (.-) by (%d+)" },
    { "mana", "reduces the mana cost of (.-) by (%d+)" },
}

-- Mana saved per cast -> mana per 5 seconds, for a spell cast about every 2.5 s
local MANA_PER_CAST_TO_MP5 = 2

-- "your Chain Lightning and Lightning Bolt spells" -> { "chain lightning", "lightning bolt" }
local function SpellList(text)
    text = text:gsub("^your ", ""):gsub(" spells?$", ""):gsub(",? and ", ", ")
    local out = {}
    for raw in text:gmatch("[^,]+") do
        local name = raw:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^your ", ""):gsub(" spells?$", "")
        if name ~= "" then out[#out + 1] = name end
    end
    return out
end

-- One tooltip line -> { kind, spells, amount } or nil
function ns.ParseRelicLine(line)
    local t = line:lower()
    if t:find("spells and effects", 1, true) then return nil end -- general spell power, scanned elsewhere
    for _, k in ipairs(KINDS) do
        local spells, amount = t:match(k[2])
        if spells then
            local list = SpellList(spells)
            if #list > 0 then return { kind = k[1], spells = list, amount = tonumber(amount) } end
        end
    end
end

local function Title(s) return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end

-- Points for one effect under profile p, and a label like "Lightning Bolt damage"
function ns.RelicPoints(e, p)
    local use = p.spellUse
    local share, names = 0, {}
    for _, s in ipairs(e.spells) do
        share = share + ((use and use[s]) or 0)
        names[#names + 1] = Title(s)
    end
    local what = table.concat(names, "/")
    if e.kind == "dmg" then
        return e.amount * share * (p.sp or 0), what .. " damage"
    elseif e.kind == "heal" then
        return e.amount * share * math.max(p.heal or 0, p.sp or 0), what .. " healing"
    else
        return e.amount * share * MANA_PER_CAST_TO_MP5 * (p.mp5 or 0), what .. " mana cost"
    end
end
