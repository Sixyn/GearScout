# Changelog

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
