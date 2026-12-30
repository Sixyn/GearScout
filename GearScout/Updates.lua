local ADDON, ns = ...

-- Tells you in chat when a newer GearScout is out.
-- Addons can't reach the internet, so GearScout learns it from other players: copies in your guild and
-- group swap version numbers over the game's hidden addon channel (nothing shows in anyone's chat).
-- You announce yours at login and when you join a group; copies that hear an older one answer.
-- /gs updates turns all of it off.

local PREFIX = "GearScout"
local LOGIN_DELAY = 15     -- seconds, so guild and group info has loaded
local REPLY_COOLDOWN = 60  -- at most one answer per channel this often

-- "1.9.0" -> 1, 9, 0 (nil for anything else; other players' messages aren't trusted)
local function Parse(v)
    if type(v) ~= "string" then return nil end
    local a, b, c = v:match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
    if a then return tonumber(a), tonumber(b), tonumber(c) end
end

-- > 0 when v is newer than w, 0 when equal, < 0 when older
local function CompareVersions(v, w)
    local a1, b1, c1 = Parse(v)
    local a2, b2, c2 = Parse(w)
    if a1 ~= a2 then return a1 - a2 end
    if b1 ~= b2 then return b1 - b2 end
    return c1 - c2
end

local mine
do
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, v = pcall(get, ADDON, "Version")
    if ok and Parse(v) then mine = v end
end

local function Enabled() return mine and GearScoutDB and GearScoutDB.updates ~= false end

local told -- the newest version you've been told about this session
local function Notify(v)
    if told and CompareVersions(v, told) <= 0 then return end
    told = v
    ns.Print(("|cffffd100Version %s is available|r (you have %s). Get it from the CurseForge app or github.com/Sixyn/GearScout")
        :format(v, mine))
end

local function GroupChannel()
    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end

local pending = {} -- channel type ("GUILD" or "GROUP") -> true while a send is waiting

local function Send(kind)
    if not pending[kind] then return end -- someone else already answered
    if InCombatLockdown() then C_Timer.After(10, function() Send(kind) end); return end
    pending[kind] = nil
    if not Enabled() then return end
    local channel
    if kind == "GUILD" then channel = IsInGuild() and "GUILD" or nil else channel = GroupChannel() end
    if channel then pcall(C_ChatInfo.SendAddonMessage, PREFIX, "V:" .. mine, channel) end
end

local function Queue(kind, delay)
    if pending[kind] then return end
    pending[kind] = true
    C_Timer.After(delay, function() Send(kind) end)
end

local lastReply = {}
local function OnMessage(prefix, text, channel)
    if issecretvalue and (issecretvalue(prefix) or issecretvalue(text) or issecretvalue(channel)) then return end
    if prefix ~= PREFIX or type(text) ~= "string" or not Enabled() then return end
    local kind = channel == "GUILD" and "GUILD"
        or ((channel == "PARTY" or channel == "RAID" or channel == "INSTANCE_CHAT") and "GROUP")
    local theirs = text:match("^V:(.+)$")
    local major = Parse(theirs)
    if not kind or not major then return end
    if major > Parse(mine) + 1 then return end -- not a real version

    local diff = CompareVersions(theirs, mine)
    if diff > 0 then
        local newest = GearScoutDB.newestVersion
        if not Parse(newest) or CompareVersions(theirs, newest) > 0 then GearScoutDB.newestVersion = theirs end
        pending[kind] = nil -- no need to announce an old version they've already answered
        Notify(theirs)
    elseif diff < 0 then
        local now = GetTime()
        if not lastReply[kind] or now - lastReply[kind] > REPLY_COOLDOWN then
            lastReply[kind] = now
            Queue(kind, 2 + math.random() * 6) -- spread out, so one copy answers for everyone
        end
    elseif lastReply[kind] then
        pending[kind] = nil -- another copy just gave the same answer
    end
end

function ns.ToggleUpdates()
    GearScoutDB.updates = GearScoutDB.updates == false
    ns.Print(GearScoutDB.updates and "You'll be told here when a new version is out."
        or "Update notices are off, and GearScout no longer shares its version number.")
end

if not (mine and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix and C_ChatInfo.SendAddonMessage) then return end

local wasInGroup
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
        self:RegisterEvent("CHAT_MSG_ADDON")
        self:RegisterEvent("GROUP_ROSTER_UPDATE")
        wasInGroup = IsInGroup()
        -- Heard about one in an earlier session: remind you once per login until you update
        local newest = GearScoutDB.newestVersion
        if not Parse(newest) or CompareVersions(newest, mine) <= 0 then
            GearScoutDB.newestVersion = nil
        elseif Enabled() then
            C_Timer.After(LOGIN_DELAY, function() if Enabled() then Notify(newest) end end)
        end
        Queue("GUILD", LOGIN_DELAY)
        if wasInGroup then Queue("GROUP", LOGIN_DELAY) end
    elseif event == "GROUP_ROSTER_UPDATE" then
        local inGroup = IsInGroup()
        if inGroup and not wasInGroup then Queue("GROUP", 5) end
        wasInGroup = inGroup
    else
        OnMessage(...)
    end
end)
