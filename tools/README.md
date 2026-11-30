# Rebuilding BundledData.lua

`BundledData.lua` is generated from an installed QuestieDB (Forever) addon:

```
pip install lupa cbor2
QUESTIEDB="/path/to/_forever_/Interface/AddOns/QuestieDB" python3 tools/extract.py
```

It loads QuestieDB's own Lua (with its Forever corrections) outside the game and writes every
quest reward and dungeon drop that is a piece of gear into `GearScout/BundledData.lua`.

# Rebuilding DropRates.lua

`DropRates.lua` holds vanilla drop chances for every dungeon item in `BundledData.lua`, from the
CMaNGOS Classic world database (GPL-3.0). Rebuild it after `BundledData.lua` changes:

```
pip install lupa
git clone --depth 1 https://github.com/cmangos/classic-db
zcat classic-db/Full_DB/*.sql.gz > classic.sql
python3 tools/droprates.py classic.sql
```
