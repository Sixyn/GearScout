import os
exec(open(os.path.join(os.path.dirname(__file__), 'harness.py')).read())
L.execute(rb'''
local L = LibQuestieDB
local Item, Quest, Npc = L.Item, L.Quest, L.Npc
local EXCLUDE = {
  ["Alterac Valley"]=1, ["Warsong Gulch"]=1, ["Arathi Basin"]=1, ["Deeprun Tram"]=1,
  ["Hall of Legends"]=1, ["Champions' Hall"]=1, ["Molten Core"]=1, ["Blackwing Lair"]=1,
  ["Onyxia's Lair"]=1, ["Zul'Gurub"]=1, ["Ruins of Ahn'Qiraj"]=1, ["Temple of Ahn'Qiraj"]=1,
  ["Naxxramas"]=1, ["Darkmoon Faire Island"]=1,
}
local dungeons, canon = {}, {}
local z = L.Support.Get("ZoneDB")
for areaId, e in pairs(z.private.dungeons) do
  if not EXCLUDE[e[1]] then
    dungeons[areaId] = e[1]
    canon[areaId] = areaId
    for _, a in ipairs(e[2] or {}) do dungeons[a] = e[1]; canon[a] = areaId end
  end
end
OUT = { q = {}, d = {}, s = {}, sidx = {} }
local function S(str)
  local i = OUT.sidx[str]
  if not i then i = #OUT.s + 1; OUT.s[i] = str; OUT.sidx[str] = i end
  return i
end
local nq, nd = 0, 0
for _, id in ipairs(Item.GetAllIds()) do
  local class = Item.Get(id, "class")
  if class == 2 or class == 4 then
    for _, qid in ipairs(Item.Get(id, "questRewards") or {}) do
      local ql = Quest.Get(qid, "questLevel") or 0
      local qr = Quest.Get(qid, "requiredLevel") or 0
      local q = OUT.q
      q[#q+1] = id; q[#q+1] = qid; q[#q+1] = math.max(ql, qr)
      q[#q+1] = Quest.Get(qid, "requiredRaces") or 0
      q[#q+1] = Quest.Get(qid, "requiredClasses") or 0
      q[#q+1] = S(Quest.Get(qid, "name") or tostring(qid))
      local zone = math.max(Quest.Get(qid, "zoneOrSort") or 0, 0)
      q[#q+1] = canon[zone] or zone -- a dungeon's alternate area IDs become its main one
      nq = nq + 1
    end
    local drops = Item.Get(id, "npcDrops")
    if drops and #drops <= 6 then
      for _, npc in ipairs(drops) do
        local npcZone = Npc.Get(npc, "zoneID") or 0
        local dn = dungeons[npcZone]
        if dn then
          local lvl = Npc.Get(npc, "maxLevel") or Npc.Get(npc, "minLevel") or 0
          local ready = lvl - 3
          if lvl <= 0 then -- new Forever bosses have no level in Questie: go by the item
            ready = math.max((Item.Get(id, "itemLevel") or 0) - 3, Item.Get(id, "requiredLevel") or 0)
          end
          local d = OUT.d
          d[#d+1] = id; d[#d+1] = ready; d[#d+1] = S(dn .. " (" .. (Npc.Get(npc, "name") or "?") .. ")")
          d[#d+1] = canon[npcZone]
          d[#d+1] = npc
          nd = nd + 1
          break
        end
      end
    end
  end
end
OUT.races = { Horde = L.Enum.factionRaceMasks.Horde, Alliance = L.Enum.factionRaceMasks.Alliance }
OUT.classes = L.Enum.classKeys
print("quest rewards:", nq, "dungeon drops:", nd, "strings:", #OUT.s)
''')
O = G.OUT
def lstr(b):
    s = b.decode('utf-8') if isinstance(b, bytes) else str(b)
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
def nums(t):
    vals = [str(int(t[i])) for i in range(1, len(t) + 1)]
    lines = [','.join(vals[i:i+60]) for i in range(0, len(vals), 60)]
    return '{\n' + ',\n'.join(lines) + ',\n}'
classes = ', '.join(f'{k.decode()} = {int(v)}' for k, v in sorted(O.classes.items()) if isinstance(v, (int, float)))
src = f'''-- GENERATED from QuestieDB {meta[b"version"].decode()} (Forever) by GearScout's build script. Do not edit by hand.
-- Quest and dungeon data (c) the Questie team, GPL-3.0: https://github.com/Questie/Questie
-- Used only when QuestieDB isn't installed; a live QuestieDB is preferred because it stays current.
local _, ns = ...
ns.BUNDLED = {{
  source = "QuestieDB {meta[b"version"].decode()}",
  races = {{ Horde = {int(O.races.Horde)}, Alliance = {int(O.races.Alliance)} }},
  classes = {{ {classes} }},
  -- quest rewards, 7 per entry: itemID, questID, readyLevel, requiredRaces, requiredClasses, questName (string index), zone area ID (0 = none)
  q = {nums(O.q)},
  -- dungeon drops, 5 per entry: itemID, readyLevel, source (string index), dungeon area ID, boss NPC ID
  d = {nums(O.d)},
  s = {{
{(','+chr(10)).join(lstr(O.s[i]) for i in range(1, len(O.s) + 1))},
  }},
}}
'''
open(os.path.join(os.path.dirname(__file__), '..', 'GearScout', 'BundledData.lua'), 'w').write(src)
print('wrote', len(src), 'bytes')
