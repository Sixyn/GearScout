# Rebuilding BundledData.lua

`BundledData.lua` is generated from an installed QuestieDB (Forever) addon:

```
pip install lupa cbor2
QUESTIEDB="/path/to/_forever_/Interface/AddOns/QuestieDB" python3 tools/extract.py
```

It loads QuestieDB's own Lua (with its Forever corrections) outside the game and writes every
quest reward and dungeon drop that is a piece of gear into `GearScout/BundledData.lua`.
