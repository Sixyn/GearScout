<p align="center"><img src="docs/logo.png" width="200" alt="GearScout logo"></p>

# GearScout

A World of Warcraft: Forever addon that checks your gear and shows the best upgrades you can get soon, from quests and dungeons, scored for your class and spec.

<p align="center"><img src="docs/screenshot-gs-ui.png" alt="The /gs ui window: biggest upgrade and best places to go at the top, then each gear slot with what you're wearing and the two best upgrades" width="820"></p>

<p align="center"><img src="docs/screenshot-minimap.png" alt="The minimap button tooltip: GearScout's version, the biggest upgrade (Sword of Omen, +33.3) and the best place to go (Scarlet Monastery, 8 upgrades)" width="376"></p>

## Install

1. Go to **[Releases](../../releases/latest)** and download `GearScout-x.y.z.zip`.
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns`, so you end up with `...\AddOns\GearScout\GearScout.toc`.
3. Restart WoW (not just `/reload`) and make sure **GearScout** is ticked in the AddOns list.

Questie is **not** required. GearScout ships with its own copy of the quest and dungeon data. If you do have Questie installed, GearScout reads Questie directly, since that stays current.

## Use

Every command also works as `/gearup` (handy if another addon, such as GearScore, already uses `/gs`).

| Command | What it does |
|---|---|
| `/gs` | Small window with your two best upgrades |
| `/gs ui` | Your **biggest upgrade**, the **best places to go** (dungeons and quest zones ranked by how many slots they'd upgrade), then every gear slot: what you're wearing, upgrades 1 and 2, and where to get them |
| `/gs role` | Show your role, or set one: `tank`, `melee`, `ranged`, `caster`, `healer`, `auto` |
| `/gs minimap` | Hide or show the minimap button (hover it for your biggest upgrade and best place to go; left-click `/gs ui`, right-click `/gs`, drag to move) |
| `/gs tooltip` | Turn the comparison on item tooltips on or off |
| `/gs stats` | Show the stat priority GearScout is using. `/gs stats agi > crit > hit > ap` sets your own order (best first); `/gs stats reset` goes back to your spec's |
| `/gs pvp` | PvP stat weights on or off (less Hit and Expertise, more Crit and Stamina). Also a checkbox in `/gs ui` |
| `/gs weapons` | Main-hand weapon types to suggest: `dagger`, `sword`, `mace`, `axe`, `fist`, `staff`, `polearm` (several are fine), `any`, or `auto` for your spec's default (daggers for Assassination and Subtlety rogues; axes, maces and fist weapons for Enhancement shamans, one-handers once they can dual wield) |
| `/gs sources` | Checkboxes for where upgrades can come from: quest rewards, dungeon drops, Bind on Equip drops, and each dungeon on its own (untick one to hide its drops and its quests). Also the **Sources** button in `/gs ui`, and Esc > Options > AddOns > GearScout. Saved per character |
| `/gs boe` | Hide or show Bind on Equip dungeon drops (also a checkbox at the top of `/gs ui`). Quest rewards and items in your bags always show |
| `/gs ignored` | Items you've ignored, with Unignore buttons (also the **Ignored** button in `/gs ui`). Right-click any upgrade to ignore it; `/gs ignore` + Shift-click or a name toggles one from chat |
| `/gs item` + Shift-click an item, or its name | How that item scores for you, stat by stat, compared with what you're wearing (`/gs item holy might` works too) |
| `/gs ahead N` | How many levels ahead to look (default 3) |
| `/gs updates` | Turn new version notices on or off |
| `/gs spec` | Show the talent points GearScout read, for troubleshooting |
| `/gs verify` | Show where the data came from and how many items were checked |

Hover any item in the game to see how it compares with what you're wearing, and for dungeon drops, how likely it is to drop and from which boss. Dungeon upgrades in `/gs ui` show their drop chance too (vanilla rates; Forever may differ). Shaman totems are scored from their spell bonuses for your spec (for example, Lightning Bolt damage for Elemental). In the `/gs ui` window, click an item for the full breakdown, **Shift-click** to link in chat, **Ctrl-click** to preview on your character, and click the **Role** button to switch roles. **Right-click** an upgrade to ignore it.

## How it works

- **Stat weights for every spec:** 27 profiles based on Icy Veins' WoW Forever stat priorities, adjusted for leveling (more Stamina and weapon damage, less Hit). At level 60 the extra Stamina comes off for everyone but tanks. Use `/gs item` to see exactly how an item was scored.
- **Role:** read from your talents (the tree with the most points). A Protection warrior scores as a tank, Enhancement shaman as strength melee, Restoration shaman as a healer, and so on. You can override it per character.
- **What you can use:** each class's armor types (including mail and plate at 40), weapon types, shields, dual wielding and relics.
- **Near future only:** quests no more than 3 levels above you; dungeons judged by their bosses' level. Quests you've already turned in are skipped.
- **Also checks** your bags, the quests in your log, and gear it has seen drop in your dungeon runs.

It's a read-only UI addon: it never clicks, equips or buys anything for you, never writes in chat for you, and doesn't scan in combat.

**New version notices:** addons can't reach the internet, so copies of GearScout in your guild and group compare version numbers over the game's hidden addon channel. If someone has a newer one, you get a line in your own chat log. Only the version number is shared, and `/gs updates` turns it off.

## For addon authors: GearScoutAPI

GearScout exposes a read-only global, `GearScoutAPI`, so other addons can use its results. Every function returns copies of cached results, never starts a scan, and returns `nil` instead of raising an error. Add `GearScout` to your `## OptionalDeps`.

| Call | Returns |
|---|---|
| `GearScoutAPI.version` | `1` |
| `GearScoutAPI.IsReady()` | `true` once the item index and the first scan are done |
| `GearScoutAPI.ScoreItem(linkOrID)` | `{ score, slot, equippedScore, delta, pct }` for this character and role, against what it would replace (the weaker ring/trinket; both hands for a two-hander; off-hand weapon DPS counts half), or `nil` if it isn't usable or can't be scored |
| `GearScoutAPI.GetUpgrades()` | Array of `{ itemID, link, slot, delta, pct, later, sourceText, source = { kind, questID, dungeonName, areaID, npcID } }` from the latest scan, best first. `kind` is `"quest"`, `"dungeon"`, `"bag"` or `"drop"`; `later` is the level needed when it isn't usable yet |
| `GearScoutAPI.GetDungeonUpgrades()` | Array of `{ dungeonName, areaID, slots, bestPct }`, most slots first |
| `GearScoutAPI.GetRole()` | `"tank"`, `"melee"`, `"ranged"`, `"caster"` or `"healer"`, and the stat profile key (for example `"WARRIOR_PROT"`) as a second value |
| `GearScoutAPI.RegisterCallback(fn)` | Calls `fn()` after every scan and when the role changes |

Notes: `areaID` is Questie's area ID (a dungeon's main ID). `npcID` is the boss or mob that drops a dungeon item. `pct` is `nil` when the slot is empty; `bestPct` counts an empty slot as 100. Quests read from the player's quest log have no `areaID`. Once any callback is registered, GearScout keeps its results fresh on its own: a scan shortly after login, and again after gear, bag, quest, level or role changes (never in combat).

## Credits and license

Quest and dungeon data comes from [Questie](https://github.com/Questie/Questie) / QuestieDB, © the Questie team, GPL-3.0 (see `GearScout/LICENSE-QuestieData.md`). Drop chances come from the [CMaNGOS Classic database](https://github.com/cmangos/classic-db), GPL-3.0 (vanilla 1.12 rates; see `tools/droprates.py`). Talent-tree detection on Forever follows the approach used by ForeverAuras.

GearScout is licensed under the GNU General Public License v3.0. See [LICENSE](LICENSE).
