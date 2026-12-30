local _, ns = ...

---------------------------------------------------------------------------
-- Stat weights, one profile per spec (plus a few role fallbacks).
--
-- Sources: Icy Veins' WoW Forever stat priority pages for every spec, and
-- Warcraft Tavern's Forever stats guide for conversions (2 AP per Strength
-- for plate/mail melee, 2 Armor per Agility, 10 HP per Stamina, 14 AP =
-- 1 DPS, crit unified across melee and spells). Those guides are written for
-- level 60 raiding, so these are adjusted for LEVELING: Hit and Expertise
-- count for less against same-level mobs, Stamina and Spirit count for more,
-- and weapon damage stays on top for melee.
--
-- Units: each profile's main stat is ~1.0 per point. Percent stats (hit,
-- crit, expertise, haste, dodge, parry, block) are per 1%. meleeDPS and
-- rangedDPS are per point of weapon DPS (14 AP = 1 DPS, so for a class with
-- 2 AP per Strength, 1 weapon DPS ~ 7 Strength before special attacks).
-- Tank armor: at levels 30-40, ~33 Armor gives the same effective health
-- against physical damage as 1 Stamina, and Stamina also covers magic.
---------------------------------------------------------------------------

-- Short names used below -> the keys C_Item.GetItemStats returns
local STAT_KEYS = {
    str = { "ITEM_MOD_STRENGTH_SHORT" },
    agi = { "ITEM_MOD_AGILITY_SHORT" },
    sta = { "ITEM_MOD_STAMINA_SHORT" },
    int = { "ITEM_MOD_INTELLECT_SHORT" },
    spi = { "ITEM_MOD_SPIRIT_SHORT" },
    ap = { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_MELEE_ATTACK_POWER_SHORT" },
    rap = { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" },
    armor = { "RESISTANCE0_NAME" }, -- total armor, bonus armor included
    hit = { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_MELEE_RATING_SHORT",
            "ITEM_MOD_HIT_RANGED_RATING_SHORT", "ITEM_MOD_HIT_SPELL_RATING_SHORT" },
    crit = { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_MELEE_RATING_SHORT",
             "ITEM_MOD_CRIT_RANGED_RATING_SHORT", "ITEM_MOD_CRIT_SPELL_RATING_SHORT" },
    exp = { "ITEM_MOD_EXPERTISE_RATING_SHORT" },
    haste = { "ITEM_MOD_HASTE_RATING_SHORT" },
    def = { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" },
    dodge = { "ITEM_MOD_DODGE_RATING_SHORT" },
    parry = { "ITEM_MOD_PARRY_RATING_SHORT" },
    block = { "ITEM_MOD_BLOCK_RATING_SHORT" },
    blockv = { "ITEM_MOD_BLOCK_VALUE_SHORT" },
    sp = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" },
    heal = { "ITEM_MOD_SPELL_HEALING_DONE_SHORT" },
    mp5 = { "ITEM_MOD_MANA_REGENERATION_SHORT", "ITEM_MOD_POWER_REGEN0_SHORT" },
}
ns.STAT_KEYS = STAT_KEYS

-- Readable names, for /gs item
ns.STAT_LABEL = {
    str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit",
    ap = "Attack Power", rap = "Ranged AP", armor = "Armor", hit = "Hit %", crit = "Crit %",
    exp = "Expertise %", haste = "Haste %", def = "Defense", dodge = "Dodge %", parry = "Parry %",
    block = "Block %", blockv = "Block Value", sp = "Spell Power", heal = "Healing",
    mp5 = "Mana per 5", meleeDPS = "Weapon DPS", rangedDPS = "Ranged DPS", school = "School spell damage",
}

local function P(w)
    w.meleeDPS = w.meleeDPS or 0
    w.rangedDPS = w.rangedDPS or 0
    return w
end

ns.PROFILES = {
    -- Warrior
    WARRIOR_ARMS = P{ label = "Arms Warrior", str = 1, agi = 0.65, sta = 0.4, spi = 0.15, ap = 0.5, armor = 0.004,
        hit = 10, crit = 14, exp = 9, haste = 10, meleeDPS = 8, rangedDPS = 0.3 },
    WARRIOR_FURY = P{ label = "Fury Warrior", str = 1, agi = 0.65, sta = 0.4, spi = 0.15, ap = 0.5, armor = 0.004,
        hit = 12, crit = 14, exp = 9, haste = 10, meleeDPS = 7, rangedDPS = 0.3 },
    WARRIOR_PROT = P{ label = "Protection Warrior", sta = 1, armor = 0.03, agi = 0.6, str = 0.5, ap = 0.2, spi = 0.1,
        def = 0.7, dodge = 3.5, parry = 3.5, block = 1.5, blockv = 0.3, hit = 4, exp = 3.5, crit = 3, haste = 3,
        meleeDPS = 3, rangedDPS = 0.2 },
    -- Paladin
    PALADIN_HOLY = P{ label = "Holy Paladin", int = 1, heal = 0.9, sp = 0.9, mp5 = 2, spi = 0.5, crit = 6, sta = 0.35,
        armor = 0.003 },
    PALADIN_PROT = P{ label = "Protection Paladin", sta = 1, sp = 0.8, int = 0.5, str = 0.3, armor = 0.025, def = 0.7,
        dodge = 3.5, parry = 3.5, block = 1.5, blockv = 0.1, hit = 4, crit = 3, agi = 0.4, mp5 = 0.8, meleeDPS = 2 },
    PALADIN_RET = P{ label = "Retribution Paladin", str = 1, agi = 0.5, int = 0.3, sp = 0.6, sta = 0.4, ap = 0.5,
        armor = 0.004, hit = 10, exp = 9, crit = 13, haste = 8, mp5 = 0.3, meleeDPS = 8,
        school = { Holy = 0.6 } },
    -- Hunter (Agility = 2 ranged AP; 1 ranged DPS = 14 RAP = 7 Agility)
    HUNTER_BM = P{ label = "Beast Mastery Hunter", agi = 1, int = 0.25, sta = 0.4, spi = 0.1, ap = 0.4, rap = 0.5,
        armor = 0.004, hit = 10, crit = 12, haste = 8, mp5 = 0.3, rangedDPS = 7, meleeDPS = 0.3 },
    HUNTER_MM = P{ label = "Marksmanship Hunter", agi = 1, int = 0.25, sta = 0.35, spi = 0.1, ap = 0.4, rap = 0.5,
        armor = 0.004, hit = 10, crit = 12, haste = 8, mp5 = 0.3, rangedDPS = 7.5, meleeDPS = 0.3 },
    HUNTER_SV = P{ label = "Survival Hunter", agi = 1, int = 0.2, sta = 0.4, ap = 0.5, rap = 0.4, armor = 0.004,
        hit = 10, crit = 12, exp = 8, haste = 8, meleeDPS = 5, rangedDPS = 4 },
    -- Rogue (Agility = 1 AP + crit). Specs follow Icy Veins' Forever pages:
    -- Assassination and Combat put Hit first, Subtlety puts weapon damage first,
    -- then Expertise (6.5%) and Hit (8%). Backstab, Ambush and Mutilate need a dagger.
    -- Agility edges out Attack Power (2 AP = 1 Agility of item budget; Agility adds crit too).
    ROGUE_ASSN = P{ label = "Assassination Rogue", agi = 1, str = 0.5, ap = 0.45, sta = 0.35, armor = 0.004,
        hit = 13, crit = 12, exp = 9, haste = 9, meleeDPS = 6, rangedDPS = 0.2, mainHand = { 15 } },
    ROGUE_COMBAT = P{ label = "Combat Rogue", agi = 1, str = 0.5, ap = 0.45, sta = 0.35, armor = 0.004,
        hit = 13, crit = 11, exp = 9, haste = 9, meleeDPS = 7, rangedDPS = 0.2 },
    ROGUE_SUB = P{ label = "Subtlety Rogue", agi = 1, str = 0.4, ap = 0.45, sta = 0.35, armor = 0.004,
        hit = 11, crit = 9, exp = 11, haste = 7, meleeDPS = 9, rangedDPS = 0.2, mainHand = { 15 } },
    ROGUE = P{ label = "Rogue", agi = 1, str = 0.5, ap = 0.5, sta = 0.35, armor = 0.004, hit = 12, crit = 12, exp = 9,
        haste = 10, meleeDPS = 6, rangedDPS = 0.2 },
    -- Priest
    PRIEST_HEAL = P{ label = "Healing Priest", heal = 1, sp = 1, int = 0.6, spi = 0.6, mp5 = 1.5, crit = 5, sta = 0.35,
        armor = 0.002, rangedDPS = 0.3 },
    PRIEST_SHADOW = P{ label = "Shadow Priest", sp = 1, hit = 12, crit = 8, haste = 8, int = 0.5, spi = 0.4, sta = 0.5,
        mp5 = 0.8, armor = 0.002, rangedDPS = 0.4, school = { Shadow = 1 } },
    -- Shaman
    -- spellUse: how much each spec leans on a spell, for totems that boost one spell
    SHAMAN_ELE = P{ label = "Elemental Shaman", spellUse = { ["lightning bolt"] = 0.6, ["chain lightning"] = 0.15,
        ["lava burst"] = 0.15, ["earth shock"] = 0.12, ["flame shock"] = 0.1, ["frost shock"] = 0.05 }, sp = 1, hit = 10, crit = 10, haste = 8, int = 0.55, mp5 = 1, spi = 0.2,
        sta = 0.45, armor = 0.003, school = { Nature = 1, Fire = 0.5, Frost = 0.3 } },
    SHAMAN_ENH = P{ label = "Enhancement Shaman", spellUse = { ["earth shock"] = 0.35, ["lightning bolt"] = 0.3,
        ["flame shock"] = 0.15, ["frost shock"] = 0.1, ["lightning shield"] = 0.1, ["chain lightning"] = 0.05 }, str = 1, int = 0.7, agi = 0.5, sp = 0.3, ap = 0.5, sta = 0.4,
        armor = 0.004, hit = 10, exp = 9, crit = 12, haste = 8, mp5 = 0.3, meleeDPS = 8,
        mainHand = { 0, 1, 4, 5, 13 }, dualWieldOneHand = true },
    SHAMAN_RESTO = P{ label = "Restoration Shaman", spellUse = { ["chain heal"] = 0.5, ["healing wave"] = 0.45,
        ["lesser healing wave"] = 0.3, ["riptide"] = 0.2 }, heal = 1, sp = 1, int = 0.75, mp5 = 2, spi = 0.35, crit = 6,
        sta = 0.35, armor = 0.002 },
    -- Mage
    MAGE_ARCANE = P{ label = "Arcane Mage", sp = 1, int = 0.7, spi = 0.4, hit = 10, crit = 8, haste = 10, mp5 = 0.6,
        sta = 0.45, armor = 0.002, rangedDPS = 0.4, school = { Arcane = 1 } },
    MAGE_FIRE = P{ label = "Fire Mage", sp = 1, crit = 11, hit = 10, haste = 8, int = 0.5, spi = 0.3, mp5 = 0.8,
        sta = 0.45, armor = 0.002, rangedDPS = 0.4, school = { Fire = 1 } },
    MAGE_FROST = P{ label = "Frost Mage", sp = 1, hit = 10, crit = 8, haste = 8, mp5 = 1.2, int = 0.5, spi = 0.3,
        sta = 0.45, armor = 0.002, rangedDPS = 0.4, school = { Frost = 1 } },
    -- Warlock (Stamina feeds Life Tap)
    WARLOCK_AFF = P{ label = "Affliction Warlock", sp = 1, hit = 10, crit = 6, haste = 8, int = 0.4, spi = 0.3,
        sta = 0.6, mp5 = 0.5, armor = 0.002, rangedDPS = 0.4, school = { Shadow = 1 } },
    WARLOCK_DEMO = P{ label = "Demonology Warlock", sp = 1, hit = 10, crit = 8, haste = 8, int = 0.4, spi = 0.3,
        sta = 0.65, mp5 = 0.5, armor = 0.002, rangedDPS = 0.4, school = { Shadow = 1, Fire = 0.5 } },
    WARLOCK_DESTRO = P{ label = "Destruction Warlock", sp = 1, hit = 10, crit = 10, haste = 8, int = 0.4, spi = 0.3,
        sta = 0.6, mp5 = 0.5, armor = 0.002, rangedDPS = 0.4, school = { Fire = 1, Shadow = 0.6 } },
    -- Druid
    DRUID_BALANCE = P{ label = "Balance Druid", sp = 1, hit = 10, crit = 10, haste = 8, int = 0.55, spi = 0.3, mp5 = 1,
        sta = 0.45, armor = 0.003, school = { Arcane = 0.8, Nature = 0.8 } },
    DRUID_CAT = P{ label = "Feral Druid", agi = 1, str = 0.9, ap = 0.5, sta = 0.5, armor = 0.01, hit = 10, exp = 10,
        crit = 10, haste = 6, meleeDPS = 6 },
    DRUID_BEAR = P{ label = "Feral Druid (bear tank)", sta = 1, armor = 0.03, agi = 0.8, str = 0.5, ap = 0.2,
        def = 0.6, dodge = 3.5, hit = 4, exp = 3.5, crit = 3, meleeDPS = 3 },
    DRUID_RESTO = P{ label = "Restoration Druid", heal = 1, sp = 1, int = 0.75, spi = 0.6, mp5 = 1.5, crit = 5,
        sta = 0.35, armor = 0.002 },

    -- Fallbacks when you pick a role your class's talents don't point to
    tank = P{ label = "Tank", sta = 1, armor = 0.03, agi = 0.6, str = 0.5, def = 0.7, dodge = 3.5, parry = 3.5,
        block = 1.5, blockv = 0.1, hit = 4, exp = 3.5, crit = 3, meleeDPS = 3 },
    melee_str = P{ label = "Strength melee", str = 1, agi = 0.6, sta = 0.4, ap = 0.5, armor = 0.004, hit = 10,
        crit = 13, exp = 9, haste = 9, meleeDPS = 7, rangedDPS = 0.3 },
    melee_agi = P{ label = "Agility melee", agi = 1, str = 0.5, sta = 0.4, ap = 0.5, armor = 0.004, hit = 10,
        crit = 12, exp = 9, haste = 9, meleeDPS = 6, rangedDPS = 0.3 },
    ranged = P{ label = "Ranged", agi = 1, int = 0.25, sta = 0.4, ap = 0.4, rap = 0.5, armor = 0.004, hit = 10,
        crit = 12, haste = 8, rangedDPS = 7, meleeDPS = 0.3 },
    caster = P{ label = "Caster", sp = 1, hit = 10, crit = 9, haste = 8, int = 0.5, spi = 0.3, mp5 = 0.8, sta = 0.45,
        armor = 0.002, rangedDPS = 0.4 },
    healer = P{ label = "Healer", heal = 1, sp = 1, int = 0.75, spi = 0.5, mp5 = 1.8, crit = 5, sta = 0.35,
        armor = 0.002 },
}

-- At level 60 the leveling extras come off: Stamina counts half as much for everyone but tanks
-- (PvP weights keep it), and these specs get their own level 60 numbers.
ns.MAX_LEVEL = 60
ns.ENDGAME_STA = 0.5
ns.ENDGAME = {
    -- Affliction's damage over time can crit in Forever and Pandemic doubles it: level 60 guides
    -- and sims put 1% Crit at 10-12 Spell Power
    WARLOCK_AFF = { crit = 11 },
}

-- Which profile each talent tree uses (trees in tab order)
ns.SPEC_PROFILE = {
    WARRIOR = { "WARRIOR_ARMS", "WARRIOR_FURY", "WARRIOR_PROT" },
    PALADIN = { "PALADIN_HOLY", "PALADIN_PROT", "PALADIN_RET" },
    HUNTER  = { "HUNTER_BM", "HUNTER_MM", "HUNTER_SV" },
    ROGUE   = { "ROGUE_ASSN", "ROGUE_COMBAT", "ROGUE_SUB" },
    PRIEST  = { "PRIEST_HEAL", "PRIEST_HEAL", "PRIEST_SHADOW" },
    SHAMAN  = { "SHAMAN_ELE", "SHAMAN_ENH", "SHAMAN_RESTO" },
    MAGE    = { "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST" },
    WARLOCK = { "WARLOCK_AFF", "WARLOCK_DEMO", "WARLOCK_DESTRO" },
    DRUID   = { "DRUID_BALANCE", "DRUID_CAT", "DRUID_RESTO" },
}

-- When you set a role yourself, the class's own version of it if there is one
ns.CLASS_ROLE_PROFILE = {
    WARRIOR = { tank = "WARRIOR_PROT", melee_str = "WARRIOR_ARMS" },
    PALADIN = { tank = "PALADIN_PROT", melee_str = "PALADIN_RET", healer = "PALADIN_HOLY" },
    HUNTER  = { ranged = "HUNTER_MM", melee_agi = "HUNTER_SV" },
    ROGUE   = { melee_agi = "ROGUE" },
    PRIEST  = { healer = "PRIEST_HEAL", caster = "PRIEST_SHADOW" },
    SHAMAN  = { caster = "SHAMAN_ELE", melee_str = "SHAMAN_ENH", healer = "SHAMAN_RESTO" },
    MAGE    = { caster = "MAGE_FROST" },
    WARLOCK = { caster = "WARLOCK_AFF" },
    DRUID   = { tank = "DRUID_BEAR", melee_agi = "DRUID_CAT", caster = "DRUID_BALANCE", healer = "DRUID_RESTO" },
}
