# Changelog

## 1.9.0
- **No more gear from raids that aren't out yet.** GearScout already skipped raid drops, but still suggested raid *quest* rewards: Naxxramas sets (Plagueheart and the rest), Ahn'Qiraj sets (Doomcaller's and the rest), Zul'Gurub's Paragons of Power, Thunderfury, Atiesh and more. All quests Questie lists as not available in Forever yet are now left out, with or without Questie installed. If one is in your quest log, it still shows
- **Level 60 stat weights:** once you're 60, Stamina counts half as much for DPS and healers (it was set high for leveling). Tanks and PvP weights keep it. Affliction Warlocks also value Crit more, since their damage over time can crit
- **Dungeon Set 2 (Tier 0.5)** quests use their new Forever quest IDs, so finished ones stop being suggested
- **Get told when a new version is out:** GearScout prints a line in your chat log when a newer version is available, once per login until you update. Addons can't check the internet, so it finds out from guild and group members who already have the newer version. Only version numbers are shared, over the game's hidden addon channel; nobody else sees anything in chat. This works from 1.9.0 on, so older versions won't show it
- `/gs updates` turns the notices (and the sharing) off or back on

## 1.7.2
- **Protection Warriors: block value counts for more.** 1 block value is now worth 0.3 points (was 0.1), since it takes damage off every hit you block and adds up when tanking several mobs. Shields and items like Zarmok's Plated Signet score higher. Other specs are unchanged

## 1.7.1
- **Drops from the new Forever dungeons now actually show up.** Questie doesn't know the level of the new bosses yet, so GearScout treated their loot as level -3 gear and threw it all out. When a boss's level is missing, GearScout now goes by the item instead (its item level minus 3, but never below its required level). This fixes Krol'dok Stronghold, The Drowned City, Alcaz Prison, Blackmaw Hold, The Shaper's Terrace, City of Dalaran and the other new dungeons, with or without Questie installed

## 1.7.0
- **Loot from all nine new Forever dungeons:** the built-in data now comes from QuestieDB 1.1.15 (was 1.1.5). New: **The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and The Shaper's Terrace**, plus more drops for **City of Dalaran**. 75 more dungeon items in all. (If you have Questie installed, GearScout already reads its newer data, so nothing changes for you)
- Horde characters no longer get **Hall of Thanes** drops suggested. Its entrance is inside Ironforge, so it's skipped the same way the Stockade (inside Stormwind) already is
- The new raids (Barrow Deeps, Hyjal Summit) aren't included: Questie has no loot data for them yet

## 1.6.1
- **Hunters no longer get throwing weapons suggested** (like Houndmaster Boomerang). Hunters can equip them, but Auto Shot, Aimed Shot and the other shots need a bow, gun or crossbow, so a thrown weapon would cost you your ranged attacks

## 1.6.0
- **Choose your gear sources:** type `/gs sources` (or click the new **Sources** button in `/gs ui`) for a window of checkboxes. Untick **Quest rewards** or **Dungeon drops** to leave out a whole kind of source, or untick single dungeons to hide everything from them (their drops and the quests given inside them). **All** and **None** buttons tick or untick every dungeon at once, and each dungeon shows its level range
- The **Bind on Equip drops** box is in the same window, and stays in step with "Hide BoE drops" in `/gs ui` and `/gs boe`
- Saved per character. Items already in your bags always show
- GearScout now has a page in Esc > Options > AddOns, with buttons for gear sources and ignored items

## 1.5.1
- **Crit, Hit, Dodge, Parry and other % stats were counted far too high.** The item data reports them as ratings (1% crit shows up as 14), but GearScout scores them per 1%, so "+1% crit" counted as 14%. Items with these stats, like Illusionary Rod, looked like huge upgrades. GearScout now uses the % shown on the tooltip, or converts the rating when there isn't one

## 1.5.0
- **Ignore items:** right-click any upgrade in `/gs` or `/gs ui` and choose "Ignore this item" so it's never suggested again on that character. `/gs ignored` (or the new **Ignored** button in `/gs ui`) lists what you've ignored, with an Unignore button for each and "Unignore all". `/gs ignore` + Shift-click (or the item's name) toggles one from chat. Ignored items say so on their tooltip
- **Two-hander vs. main hand + off hand fixed:** an off-hand weapon's DPS now counts half (the off hand hits for half damage, and special attacks use the main hand), so dual wielding no longer looks far better than a two-hander
- `/gs item` on a two-hander now shows both hands it replaces and the totals, so the numbers add up
- Wearing a two-hander: a one-hander, shield or off hand is now compared against the two-hander it would replace (paired with the best item in your bags for the other hand), not against an empty off-hand slot

## 1.4.1
- **`/gs item` by name:** `/gs item gloves of holy might` (or part of the name) works, and so does `/gs [Gloves of Holy Might]` or a Shift-clicked link without the word "item". It looks through your upgrades, what you're wearing and your bags
- **Enhancement Shaman weapons:** only axes, maces and fist weapons are suggested for the main hand (no staves or daggers). Once you have Dual Wield, two-handers are left out and one-handers are suggested for the off hand too. Change it with `/gs weapons`
- `/gs weapons` also takes `staff` and `polearm`, and `axe`, `mace` and `sword` now include their two-handed versions
- Bonuses that only count against some enemies ("+30 Attack Power when fighting Undead") are no longer counted as full-time stats

## 1.4.0
- **Shaman totems:** GearScout now reads a totem's spell bonuses ("Increases damage done by Lightning Bolt...", "Increases the amount healed by Chain Heal...", "Reduces the mana cost of Lightning Bolt...") and scores them for your spec. Elemental values Lightning Bolt most, Enhancement values shocks, Restoration values Chain Heal and Healing Wave, so totems now show up as upgrades in the Ranged / Relic slot
- `/gs item` and item tooltips show what a totem's bonus is worth to you

## 1.3.1
- The minimap button's tooltip shows GearScout's version number

## 1.3.0
- **Rogue specs scored separately:** Assassination, Combat and Subtlety each have their own stat priority, from Icy Veins' WoW Forever pages (Subtlety puts weapon damage first, then Expertise and Hit). Agility now edges out Attack Power for rogues
- **Main-hand weapon types:** Assassination and Subtlety only get daggers suggested for the main hand (Backstab, Ambush and Mutilate need one); other weapons can still show for the off hand. Choose your own with `/gs weapons dagger`, `/gs weapons sword fist`, `/gs weapons any`, or `/gs weapons auto` for your spec's default
- **PvP weights:** tick "PvP" at the top of `/gs ui` or type `/gs pvp`. Players are easier to hit than bosses, so Hit and Expertise count for half, and Crit and Stamina count for more
- **Your own stat order:** `/gs stats agi > crit > hit > ap` makes each stat in your list count more than the next one. `/gs stats` shows the priority GearScout is using, and `/gs stats reset` goes back to your spec's
- Hover the Role button in `/gs ui` to see your current stat priority and main-hand types
- PvP, stat order and weapon types are saved per character

## 1.2.0
- **Drop chances:** dungeon upgrades in `/gs ui` now show how likely they are to drop (for example "20% drop"), colored green (15%+), yellow (5-15%) or orange (under 5%), so you can tell a likely drop from a long shot
- Item tooltips show the drop chance and which boss drops it
- Rates are vanilla (1.12) drop rates from the CMaNGOS Classic database. WoW Forever may have changed some, and items new in Forever don't have one yet

## 1.1.0
- **Hide Bind on Equip drops:** tick "Hide BoE drops" at the top of `/gs ui`, or type `/gs boe`, to leave BoE dungeon drops out of your upgrades. Quest rewards and items already in your bags always show. Off by default, and remembered between sessions

## 1.0.1
_GitHub only: an API addition for other addons, no change for players._
- `GearScoutAPI.GetUpgrades()` sources now include `npcID`: the boss or mob that drops a dungeon item

## 1.0.0
- **`GearScoutAPI` for other addons** (read-only): item scores, the latest upgrades with their sources, a per-dungeon summary, and the current role, plus a callback when a scan finishes or the role changes. See "For addon authors" in the README
- Upgrades now record where they come from in detail (quest ID, dungeon, Questie area ID), and quests inside a dungeon count toward that dungeon
- Switching between specs that share a role (for example Arms and Fury) now refreshes the stat weights
- No change for anyone not using another addon that reads the API

## 0.9.0
- **Minimap button:** hover it to see your biggest upgrade and the best place to go; left-click for `/gs ui`, right-click for `/gs`, drag to move it around the minimap. `/gs minimap` hides or shows it
- GearScout is also in the minimap's addon menu (addon compartment)

## 0.8.0
- **Comparison on every item tooltip:** hover any item (bags, loot, quest rewards, chat links, GearScout's windows) to see how it compares with what you're wearing for your spec, with the biggest stat differences listed. Turn it off with `/gs tooltip`
- **Click an item** in GearScout's windows to print the full `/gs item` breakdown in chat

## 0.7.0
- **Stat weights per spec:** 27 profiles (every spec, plus Feral bear tank) built from Icy Veins' WoW Forever stat priorities, adjusted for leveling
- Tanks: Stamina now clearly beats Armor and avoidance (Armor was overvalued, so mostly-armor items no longer look like big upgrades)
- Protection Paladin values Spell Power and Intellect, Enhancement values Intellect, and Feral values weapon DPS most, as in Forever
- Reads more of Forever's tooltip wording (expertise, haste, school spell damage), and never counts a stat twice
- New `/gs item` command: Shift-click an item after it to see how it scores, stat by stat, against what you're wearing

## 0.6.0
- **Biggest upgrade:** the top of `/gs ui` shows the single item that would improve you the most right now
- **Best places to go:** ranks dungeons and questing zones by how many of your slots they'd upgrade, with the total gain; hover a place to see every upgrade there
- The small `/gs` window also names the best place to go

## 0.5.3
- Hovering an upgrade now shows its full source and the level you'll be ready for it at the bottom of the tooltip, so long dungeon and boss names are never cut off
- The Stockade no longer shows for Horde, and Ragefire Chasm no longer shows for Alliance, since they're inside the other faction's capital

## 0.5.2
- New logo, now also the addon's icon in the AddOns list

## 0.5.1
- `/gs` is now the main command (`/gearup` still works, for anyone whose `/gs` is taken by another addon)

## 0.5.0
- Built-in quest and dungeon data, so Questie is no longer required
- Role detected from talents (tank, melee, ranged, caster, healer) or set with `/gs role`
- Class rules for armor, weapons, shields, dual wielding and relics
- `/gs ui` browser: what you're wearing in each slot, then upgrades 1 and 2 and where to get them
