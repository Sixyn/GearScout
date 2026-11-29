import base64, zlib, re, sys, cbor2
from lupa import luajit21 as lj
import os
Q = os.environ.get('QUESTIEDB', 'QuestieDB') + '/'
TOC = Q + 'QuestieDB_Forever.toc'

meta, files = {}, []
for line in open(TOC, 'rb'):
    line = line.rstrip(b'\r\n')
    if line.startswith(b'## '):
        k, _, v = line[3:].partition(b':')
        meta[k.strip().lower()] = v.strip()
    elif line and not line.startswith(b'#'):
        files.append(line.decode().replace('\\', '/'))

L = lj.LuaRuntime(encoding=None, unpack_returned_tuples=True)
G = L.globals()

def to_lua(o):
    if isinstance(o, dict):
        t = L.table()
        for k, v in o.items():
            t[k if not isinstance(k, str) else k.encode()] = to_lua(v)
        return t
    if isinstance(o, list):
        t = L.table()
        for i, v in enumerate(o, 1): t[i] = to_lua(v)
        return t
    if isinstance(o, str): return o.encode()
    return o

def get_meta(addon, key):
    return meta.get(key.lower() if isinstance(key, bytes) else key.encode().lower())

def decompress(data, method=None):
    for wbits in (15, -15, 31):
        try: return zlib.decompress(data, wbits)
        except Exception: pass
    raise ValueError('decompress failed')

L.execute(b'''
C_AddOns = {}
C_EncodingUtil = {}
WOW_PROJECT_ID = 99; WOW_PROJECT_CLASSIC = 2; WOW_PROJECT_MAINLINE = 1
function GetBuildInfo() return "1.60.1", "69893", "Nov 1 2026", 16001 end
function UnitFactionGroup() return "Horde" end
function GetLocale() return "enUS" end
function UnitClassBase() return "WARRIOR", 1 end
function UnitClass() return "Warrior", "WARRIOR", 1 end
function UnitRace() return "Orc", "Orc", 2 end
function UnitLevel() return 60 end
function GetRealmName() return "R" end
function UnitName() return "X" end
function CreateFrame() local f = {}; setmetatable(f, {__index = function() return function() end end}); return f end
C_Timer = {After = function() end, NewTicker = function() return {Cancel=function() end} end}
bit = require and (pcall(require, "bit") and require("bit")) or bit
''')
G.C_AddOns.GetAddOnMetadata = get_meta
G.C_EncodingUtil.DecodeBase64 = lambda s: base64.b64decode(s)
G.C_EncodingUtil.DecompressString = lambda s, m=None: decompress(s, m)
G.C_EncodingUtil.DeserializeCBOR = lambda b: to_lua(cbor2.loads(b))

ns = L.table()
loader = L.eval(b'function(src, name) local f, e = loadstring(src, "@"..name); if not f then error(e) end; return f end')
for f in files:
    src = open(Q + f, 'rb').read()
    fn = loader(src, f.encode())
    try:
        fn(b'QuestieDB', ns)
    except Exception as e:
        print('FAILED in', f, ':', str(e)[:400]); sys.exit(1)
print('loaded', len(files), 'files; readMode =', G.LibQuestieDB and G.LibQuestieDB.readMode)
