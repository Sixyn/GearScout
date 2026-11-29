local _, ns = ...

-- Stat priorities per role. Bigger number = GearScout values that stat more.
--   stats: keys the game returns from C_Item.GetItemStats
--   text:  classic "Equip:" lines read from the tooltip
--          (per point, or per 1% for the *Pct ones)
--   meleeDPS / rangedDPS: value of each point of weapon DPS
-- Tweak freely; these are sensible leveling defaults, not theorycrafting.
ns.PROFILES = {
    tank = {
        stats = {
            ITEM_MOD_STAMINA_SHORT = 1.00, ITEM_MOD_STRENGTH_SHORT = 0.65, ITEM_MOD_AGILITY_SHORT = 0.55,
            RESISTANCE0_NAME = 0.05, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 1.00,
            ITEM_MOD_DODGE_RATING_SHORT = 0.80, ITEM_MOD_PARRY_RATING_SHORT = 0.80,
            ITEM_MOD_BLOCK_RATING_SHORT = 0.50, ITEM_MOD_BLOCK_VALUE_SHORT = 0.10,
            ITEM_MOD_HIT_RATING_SHORT = 0.50, ITEM_MOD_CRIT_RATING_SHORT = 0.30,
            ITEM_MOD_ATTACK_POWER_SHORT = 0.30,
        },
        text = { defense = 1.00, dodgePct = 12, parryPct = 12, blockPct = 6, blockValue = 0.10,
                 hitPct = 8, critPct = 6, attackPower = 0.30 },
        meleeDPS = 1.5, rangedDPS = 0.2,
    },
    melee_str = {
        stats = {
            ITEM_MOD_STRENGTH_SHORT = 1.00, ITEM_MOD_AGILITY_SHORT = 0.70, ITEM_MOD_STAMINA_SHORT = 0.35,
            ITEM_MOD_ATTACK_POWER_SHORT = 0.45, ITEM_MOD_HIT_RATING_SHORT = 0.80,
            ITEM_MOD_CRIT_RATING_SHORT = 0.70, RESISTANCE0_NAME = 0.01,
        },
        text = { critPct = 14, hitPct = 12, attackPower = 0.45 },
        meleeDPS = 4.0, rangedDPS = 0.3,
    },
    melee_agi = {
        stats = {
            ITEM_MOD_AGILITY_SHORT = 1.00, ITEM_MOD_STRENGTH_SHORT = 0.50, ITEM_MOD_STAMINA_SHORT = 0.35,
            ITEM_MOD_ATTACK_POWER_SHORT = 0.45, ITEM_MOD_HIT_RATING_SHORT = 0.80,
            ITEM_MOD_CRIT_RATING_SHORT = 0.70, RESISTANCE0_NAME = 0.01,
        },
        text = { critPct = 14, hitPct = 12, attackPower = 0.45 },
        meleeDPS = 3.0, rangedDPS = 0.3,
    },
    ranged = {
        stats = {
            ITEM_MOD_AGILITY_SHORT = 1.00, ITEM_MOD_INTELLECT_SHORT = 0.35, ITEM_MOD_STAMINA_SHORT = 0.35,
            ITEM_MOD_STRENGTH_SHORT = 0.05, ITEM_MOD_ATTACK_POWER_SHORT = 0.25,
            ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 0.45, ITEM_MOD_HIT_RATING_SHORT = 0.80,
            ITEM_MOD_CRIT_RATING_SHORT = 0.70, RESISTANCE0_NAME = 0.01,
        },
        text = { critPct = 14, hitPct = 12, attackPower = 0.25, rangedAP = 0.45 },
        meleeDPS = 0.3, rangedDPS = 4.0,
    },
    caster = {
        stats = {
            ITEM_MOD_INTELLECT_SHORT = 0.80, ITEM_MOD_SPIRIT_SHORT = 0.25, ITEM_MOD_STAMINA_SHORT = 0.45,
            ITEM_MOD_SPELL_POWER_SHORT = 1.00, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.00,
            ITEM_MOD_HIT_SPELL_RATING_SHORT = 0.80, ITEM_MOD_CRIT_SPELL_RATING_SHORT = 0.70,
            ITEM_MOD_MANA_REGENERATION_SHORT = 1.00, RESISTANCE0_NAME = 0.005,
        },
        text = { spellPower = 1.00, spellCrit = 12, spellHit = 12, mp5 = 1.00 },
        meleeDPS = 0, rangedDPS = 0.5, -- wands
    },
    healer = {
        stats = {
            ITEM_MOD_INTELLECT_SHORT = 1.00, ITEM_MOD_SPIRIT_SHORT = 0.60, ITEM_MOD_STAMINA_SHORT = 0.40,
            ITEM_MOD_SPELL_POWER_SHORT = 0.80, ITEM_MOD_SPELL_HEALING_DONE_SHORT = 0.80,
            ITEM_MOD_CRIT_SPELL_RATING_SHORT = 0.50, ITEM_MOD_MANA_REGENERATION_SHORT = 2.00,
            RESISTANCE0_NAME = 0.005,
        },
        text = { healing = 0.80, spellPower = 0.80, mp5 = 2.00, spellCrit = 8 },
        meleeDPS = 0, rangedDPS = 0.2,
    },
}
