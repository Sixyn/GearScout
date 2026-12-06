local _, ns = ...

---------------------------------------------------------------------------
-- What each class can wear and wield (vanilla rules)
-- armor subclasses: 1 cloth, 2 leather, 3 mail, 4 plate, 6 shield
-- weapon subclasses: 0 1H axe, 1 2H axe, 2 bow, 3 gun, 4 1H mace, 5 2H mace,
-- 6 polearm, 7 1H sword, 8 2H sword, 10 staff, 13 fist, 15 dagger,
-- 16 thrown, 18 crossbow, 19 wand
---------------------------------------------------------------------------
local function Set(t) local s = {} for _, v in ipairs(t) do s[v] = true end return s end

ns.CLASS_RULES = {
    WARRIOR = { armor = Set{1, 2, 3}, plateAt = 40, shield = true, dual = true,
                weapons = Set{0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18} },
    PALADIN = { armor = Set{1, 2, 3}, plateAt = 40, shield = true, relic = 7,
                weapons = Set{0, 1, 4, 5, 6, 7, 8} },
    -- No thrown (16): a hunter can equip one, but Auto Shot and their shots need a bow, gun or crossbow
    HUNTER  = { armor = Set{1, 2}, mailAt = 40, dual = true,
                weapons = Set{0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18} },
    ROGUE   = { armor = Set{1, 2}, dual = true,
                weapons = Set{2, 3, 4, 7, 13, 15, 16, 18} },
    PRIEST  = { armor = Set{1}, weapons = Set{4, 10, 15, 19} },
    SHAMAN  = { armor = Set{1, 2}, mailAt = 40, shield = true, relic = 9,
                weapons = Set{0, 1, 4, 5, 10, 13, 15} },
    MAGE    = { armor = Set{1}, weapons = Set{7, 10, 15, 19} },
    WARLOCK = { armor = Set{1}, weapons = Set{7, 10, 15, 19} },
    DRUID   = { armor = Set{1, 2}, relic = 8, weapons = Set{4, 5, 10, 13, 15} },
}

---------------------------------------------------------------------------
-- Roles: which hand setups make sense
---------------------------------------------------------------------------
ns.ROLES = { "tank", "melee_str", "melee_agi", "ranged", "caster", "healer" }
ns.ROLE_NAME = {
    tank = "Tank", melee_str = "Melee (Strength)", melee_agi = "Melee (Agility)",
    ranged = "Ranged", caster = "Caster", healer = "Healer",
}
ns.ROLE_RULES = {
    tank      = { twoHand = false, shield = true,  dual = false, holdable = false },
    melee_str = { twoHand = true,  shield = false, dual = true,  holdable = false },
    melee_agi = { twoHand = true,  shield = false, dual = true,  holdable = false },
    ranged    = { twoHand = true,  shield = false, dual = true,  holdable = false },
    caster    = { twoHand = true,  shield = true,  dual = false, holdable = true },
    healer    = { twoHand = true,  shield = true,  dual = false, holdable = true },
}

-- Talent trees in tab order, and the role each one plays
local TREES = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER  = { "Beast Mastery", "Marksmanship", "Survival" },
    ROGUE   = { "Assassination", "Combat", "Subtlety" },
    PRIEST  = { "Discipline", "Holy", "Shadow" },
    SHAMAN  = { "Elemental", "Enhancement", "Restoration" },
    MAGE    = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID   = { "Balance", "Feral Combat", "Restoration" },
}
local TREE_ROLE = {
    WARRIOR = { "melee_str", "melee_str", "tank" },
    PALADIN = { "healer", "tank", "melee_str" },
    HUNTER  = { "ranged", "ranged", "ranged" },
    ROGUE   = { "melee_agi", "melee_agi", "melee_agi" },
    PRIEST  = { "healer", "healer", "caster" },
    SHAMAN  = { "caster", "melee_str", "healer" },
    MAGE    = { "caster", "caster", "caster" },
    WARLOCK = { "caster", "caster", "caster" },
    DRUID   = { "caster", "melee_agi", "healer" },
}
-- Before any talents are spent
local DEFAULT_ROLE = {
    WARRIOR = "melee_str", PALADIN = "melee_str", HUNTER = "ranged", ROGUE = "melee_agi",
    PRIEST = "healer", SHAMAN = "melee_str", MAGE = "caster", WARLOCK = "caster", DRUID = "melee_agi",
}

---------------------------------------------------------------------------
-- Reading talent points
---------------------------------------------------------------------------
local function Readable(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

-- Forever 1.60 keeps talents in the modern Traits system: one tree per class
-- with every talent as a node. The three classic trees are the three bands of
-- node columns, left to right. (Approach learned from ForeverAuras'
-- PlayerSpecialization.lua — thanks to its authors.)
local function TraitPoints()
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits
            and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo) then return end
    local ok, configID = pcall(C_ClassTalents.GetActiveConfigID)
    if not ok or not Readable(configID) or type(configID) ~= "number" then return end
    local ok2, info = pcall(C_Traits.GetConfigInfo, configID)
    local treeID = ok2 and type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
    if not Readable(treeID) or type(treeID) ~= "number" then return end
    local ok3, nodes = pcall(C_Traits.GetTreeNodes, treeID)
    if not ok3 or type(nodes) ~= "table" or #nodes == 0 then return end

    local byX, xs = {}, {}
    for _, nodeID in ipairs(nodes) do
        local okN, node = pcall(C_Traits.GetNodeInfo, configID, nodeID)
        if okN and type(node) == "table" and Readable(node.posX) and type(node.posX) == "number" then
            local ranks = Readable(node.ranksPurchased) and tonumber(node.ranksPurchased) or 0
            if not byX[node.posX] then byX[node.posX] = 0; xs[#xs + 1] = node.posX end
            byX[node.posX] = byX[node.posX] + ranks
        end
    end
    if #xs < 3 then return end
    table.sort(xs)
    local step
    for i = 2, #xs do
        local gap = xs[i] - xs[i - 1]
        if gap > 0 and (not step or gap < step) then step = gap end
    end
    if not step then return end
    local pts = { byX[xs[1]] }
    for i = 2, #xs do
        if xs[i] - xs[i - 1] > step * 2 then pts[#pts + 1] = 0 end -- a wide gap starts the next tree
        pts[#pts] = pts[#pts] + byX[xs[i]]
    end
    if #pts == 3 then return pts end
end

-- Classic talent tabs if the client fills them in, else the trait tree.
local function TalentPoints()
    local count = (C_SpecializationInfo and C_SpecializationInfo.GetNumTalentTabs and C_SpecializationInfo.GetNumTalentTabs())
        or (GetNumTalentTabs and GetNumTalentTabs())
    if Readable(count) and type(count) == "number" and count >= 2 then
        local pts, total = {}, 0
        for tab = 1, count do
            local spent
            if C_SpecializationInfo and C_SpecializationInfo.GetTalentTabInfo then
                local ok, info = pcall(C_SpecializationInfo.GetTalentTabInfo, tab)
                if ok and type(info) == "table" then spent = info.pointsSpent end
            elseif GetTalentTabInfo then
                local ok, a, _, c, _, e = pcall(GetTalentTabInfo, tab)
                if ok then spent = (type(a) == "string") and c or e end
            end
            if not Readable(spent) or type(spent) ~= "number" then pts = nil; break end
            pts[tab] = spent
            total = total + spent
        end
        if pts and total > 0 then return pts end
    end
    return TraitPoints()
end
ns.TalentPoints = TalentPoints

-- The tree with the most points (leveling characters rarely have 21 in one yet)
function ns.DetectSpec()
    local _, class = UnitClass("player")
    local trees = TREES[class]
    local pts = trees and TalentPoints()
    if not pts then return end
    local best, most = nil, 0
    for i = 1, 3 do
        if (pts[i] or 0) > most then best, most = i, pts[i] end
    end
    if best then return best, trees[best], pts end
end

---------------------------------------------------------------------------
-- The role GearScout scores for: your choice, else your spec, else a default
---------------------------------------------------------------------------
local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

function ns.GetRole()
    local _, class = UnitClass("player")
    local chosen = GearScoutDB.roles[CharKey()]
    if chosen and ns.ROLE_RULES[chosen] then return chosen, "set by you" end
    local idx, tree = ns.DetectSpec()
    if idx and TREE_ROLE[class] then return TREE_ROLE[class][idx], tree .. " talents" end
    return DEFAULT_ROLE[class] or "melee_str", "no talents yet"
end

function ns.SetRole(role) -- nil = back to automatic
    GearScoutDB.roles[CharKey()] = role
end

-- Which stat-weight profile to score with: your spec's own profile, or for a
-- role you chose yourself, your class's version of that role.
function ns.GetProfileKey()
    local _, class = UnitClass("player")
    local role, why = ns.GetRole()
    local idx = ns.DetectSpec()
    local specKey = idx and ns.SPEC_PROFILE[class] and ns.SPEC_PROFILE[class][idx]
    if specKey and TREE_ROLE[class] and TREE_ROLE[class][idx] == role then return specKey end
    local classRoles = ns.CLASS_ROLE_PROFILE[class]
    return (classRoles and classRoles[role]) or role
end

function ns.RoleLabel()
    local role, why = ns.GetRole()
    local profile = ns.PROFILES[ns.GetProfileKey()]
    return ("%s, scored as %s (%s)"):format(ns.ROLE_NAME[role] or role, profile and profile.label or role, why)
end
