-- A tiny stand-in for the game's API: enough to load the addon and play through fights and chat.
-- It is a guess at the real API (built from Blizzard's API documentation of the forever branch), so a
-- green run here proves less than a match in the game.
__NS = {}
unpack = table.unpack
date = os.date
time = os.time
NOW = 1000
function GetTime() return NOW end
WOW_PROJECT_ID = 18
TEST_LOCALE = "deDE"
function GetLocale() return TEST_LOCALE end
function GetBuildInfo() return "1.60.1", "71037", "Nov 20 2026", 16001 end
C_AddOns = { GetAddOnMetadata = function() return "0.1.0" end }
function debugstack() return "stack" end
math.randomseed(7)

function strsplit(delimiter, text)
    local out = {}
    local pattern = "(.-)" .. delimiter:gsub("%p", "%%%0")
    for piece in (text .. delimiter):gmatch(pattern) do out[#out + 1] = piece end
    return unpack(out)
end

-- Secret values ------------------------------------------------------------------
SECRET = setmetatable({}, { __tostring = function() return "(secret)" end })
function issecretvalue(value) return value == SECRET end

-- Frames and events ----------------------------------------------------------------
EVENT_FRAMES = {}
local Frame = {}
Frame.__index = function(_, key)
    local method = rawget(Frame, key)
    if method ~= nil then return method end
    if type(key) == "string" and key:match("^%u") then return function() end end
    return nil
end
function Frame.SetScript(self, name, fn) self.__scripts[name] = fn end
function Frame.GetScript(self, name) return self.__scripts[name] end
function Frame.Fire(self, name, ...)
    local fn = self.__scripts[name]
    if fn then fn(self, ...) end
end
function Frame.RegisterEvent(self, event)
    EVENT_FRAMES[event] = EVENT_FRAMES[event] or {}
    table.insert(EVENT_FRAMES[event], self)
end
function Frame.RegisterUnitEvent(self, event)
    Frame.RegisterEvent(self, event)
end
function Frame.GetID() return 1 end
function Frame.CreateTexture(self) return CreateFrame("Texture") end
function Frame.CreateFontString(self)
    local fs = CreateFrame("FontString")
    fs.SetText = function(me, text) me.__text = text end
    fs.GetText = function(me) return me.__text end
    return fs
end
function CreateFrame(kind, name)
    local frame = setmetatable({ __kind = kind, __name = name, __scripts = {} }, Frame)
    if name then _G[name] = frame end
    return frame
end
function FireEvent(event, ...)
    for _, frame in ipairs(EVENT_FRAMES[event] or {}) do frame:Fire("OnEvent", event, ...) end
end

-- Timers: RunTimers runs what is pending now; timers scheduled meanwhile wait for the next call.
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function RunTimers()
    local list = timers
    timers = {}
    for _, fn in ipairs(list) do fn() end
end
function RunAllTimers(rounds)
    for _ = 1, rounds or 20 do
        if #timers == 0 then return end
        RunTimers()
    end
end
function PendingTimers() return #timers end

-- Chat ------------------------------------------------------------------------------
CHAT = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) CHAT[#CHAT + 1] = tostring(message) end }
SlashCmdList = {}
StaticPopupDialogs = {}
SHOWN_POPUPS = {}
function StaticPopup_Show(which) SHOWN_POPUPS[#SHOWN_POPUPS + 1] = which return {} end
SENT = {}        -- SendChatMessage calls {text, chatType}
ADDON_SENT = {}  -- SendAddonMessage calls {prefix, text, chatType}
LOCKDOWN = false
PVP_MATCH = false
function SendChatMessage(text, chatType, _, target)
    if LOCKDOWN then error("SendChatMessage blocked in chat lockdown") end
    SENT[#SENT + 1] = { text = text, chatType = chatType, target = target }
end
C_ChatInfo = {
    InChatMessagingLockdown = function() return LOCKDOWN end,
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, text, chatType)
        if LOCKDOWN then return 10 end
        ADDON_SENT[#ADDON_SENT + 1] = { prefix = prefix, text = text, chatType = chatType }
        return 0
    end,
}

Enum = {
    DamageMeterType = {
        DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5, Dispels = 6,
        DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10,
    },
    DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 },
    SendAddonMessageResult = { Success = 0, AddOnMessageLockdown = 10 },
    AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
}
C_RestrictedActions = {
    IsAddOnRestrictionActive = function(kind)
        if kind == Enum.AddOnRestrictionType.PvPMatch then return PVP_MATCH end
        if kind == Enum.AddOnRestrictionType.Chat then return LOCKDOWN end
        return false
    end,
}

-- Group and units -------------------------------------------------------------------
LE_PARTY_CATEGORY_INSTANCE = 2
GROUP = "none" -- none | party | raid | instance
UNITS = {
    player = { guid = "Player-1", name = "Maldö", surname = "Bloodfury", class = "Warrior", classFile = "WARRIOR" },
    party1 = { guid = "Player-2", name = "Bob", surname = "Smith", class = "Mage", classFile = "MAGE" },
    party2 = { guid = "Player-3", name = "Alice", surname = "Wonder", class = "Priest", classFile = "PRIEST" },
}
function IsInGroup(category)
    if category == LE_PARTY_CATEGORY_INSTANCE then return GROUP == "instance" end
    return GROUP ~= "none"
end
function IsInRaid() return GROUP == "raid" end
PLAYER_GHOST = false
function UnitIsDeadOrGhost(unit) return unit == "player" and PLAYER_GHOST end
GROUP_SIZE = nil -- overrides the member count when set
function GetNumGroupMembers()
    if GROUP == "none" then return 0 end
    if GROUP_SIZE then return GROUP_SIZE end
    local n = 1
    for unit in pairs(UNITS) do if unit:match("^party") then n = n + 1 end end
    return n
end
function UnitExists(unit)
    if unit == "player" then return true end
    if unit:match("^party") then return GROUP ~= "none" and GROUP ~= "raid" and UNITS[unit] ~= nil end
    return UNITS[unit] ~= nil
end
function UnitGUID(unit) return UNITS[unit] and UNITS[unit].guid end
function UnitName(unit)
    local u = UNITS[unit]
    if not u then return nil end
    return u.name, u.surname
end
function UnitClass(unit)
    local u = UNITS[unit]
    if not u then return nil end
    return u.class, u.classFile, 1
end
function UnitGroupRolesAssigned(unit) return UNITS[unit] and UNITS[unit].role or "NONE" end
function UnitAffectingCombat(unit) return UNITS[unit] and UNITS[unit].inCombat or false end
THREAT = {} -- mob token -> { guid -> threat status 0..3 }
function UnitThreatSituation(unit, mob)
    local u = UNITS[unit]
    if not u then return nil end
    if mob then
        local list = THREAT[mob]
        return list and list[u.guid] or nil
    end
    return u.threat
end
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Krieger", MAGE = "Magier", PRIEST = "Priester", HUNTER = "Jäger" }
KNOWN_SPELLS = { [871] = true, [12975] = true, [2565] = true, [20230] = true }
function IsSpellKnown(id) return KNOWN_SPELLS[id] == true end

-- Where the player is ---------------------------------------------------------------
INSTANCE = { name = "Westfall", type = "none", id = 0 }
ZONE = "Westfall"
function GetInstanceInfo() return INSTANCE.name, INSTANCE.type, 0, "", 5, 0, false, INSTANCE.id or 0 end
function GetZoneText() return ZONE end

-- Spells ----------------------------------------------------------------------------
SPELLS = { [871] = "Schildwall", [12975] = "Letztes Gefecht", [2565] = "Schildblock", [20230] = "Gegenschlag", [8989] = "Wirbelwind", [88163] = "Nahkampf", [17534] = "Großer Heiltrank" }
C_Spell = {
    GetSpellInfo = function(id)
        if SPELLS[id] then return { name = SPELLS[id], spellID = id } end
        return nil
    end,
}

-- CVars ------------------------------------------------------------------------------
CVARS = { damageMeterEnabled = "1" }
C_CVar = {
    GetCVar = function(key) return CVARS[key] end,
    SetCVar = function(key, value) CVARS[key] = tostring(value) end,
}
function GetCVar(key) return CVARS[key] end
function SetCVar(key, value) CVARS[key] = tostring(value) end

-- Damage meter and death recap --------------------------------------------------------
METER = { available = true, secret = false, sessions = {}, sources = {} }
local function Session(id, meterType)
    if METER.secret then return { totalAmount = SECRET, combatSources = SECRET } end
    local s = METER.sessions[id] and METER.sessions[id][meterType]
    return s or { totalAmount = 0, maxAmount = 0, combatSources = {} }
end
C_DamageMeter = {
    IsDamageMeterAvailable = function() return METER.available, "" end,
    GetAvailableCombatSessions = function()
        local list = {}
        for id in pairs(METER.sessions) do list[#list + 1] = { sessionID = id, name = "Combat " .. id } end
        return list
    end,
    GetCombatSessionFromID = function(id, meterType) return Session(id, meterType) end,
    GetCombatSessionFromType = function(_, meterType) return Session(1, meterType) end,
    GetCombatSessionSourceFromID = function(id, meterType, guid)
        if METER.secret then return { combatSpells = SECRET } end
        local s = METER.sources[id] and METER.sources[id][meterType] and METER.sources[id][meterType][guid]
        return s or { combatSpells = {}, totalAmount = 0, maxAmount = 0 }
    end,
    ResetAllCombatSessions = function() METER.sessions = {} METER.sources = {} end,
}
RECAPS = {}
C_DeathRecap = {
    GetRecapEvents = function(id) return RECAPS[id] and RECAPS[id].events or {} end,
    GetRecapMaxHealth = function(id) return RECAPS[id] and RECAPS[id].maxHealth or 0 end,
    HasRecapEvents = function(id) return RECAPS[id] ~= nil end,
}

-- Settings API ------------------------------------------------------------------------
SETTINGS_REGISTERED = {}
Settings = {
    VarType = { Boolean = "boolean", Number = "number", String = "string" },
    RegisterVerticalLayoutCategory = function(name)
        SETTINGS_CATEGORY = { name = name, GetID = function() return 7 end }
        return SETTINGS_CATEGORY
    end,
    RegisterCanvasLayoutCategory = function(panel, name)
        SETTINGS_PANEL = panel
        SETTINGS_MAIN = { name = name, GetID = function() return 6 end }
        return SETTINGS_MAIN
    end,
    RegisterVerticalLayoutSubcategory = function(parent, name)
        SETTINGS_CATEGORY = { name = name, parent = parent, GetID = function() return 7 end }
        return SETTINGS_CATEGORY
    end,
    RegisterAddOnSetting = function(_, variable, key, tbl, varType, name, default)
        SETTINGS_REGISTERED[#SETTINGS_REGISTERED + 1] = { variable = variable, key = key, varType = varType, name = name, default = default }
        return { variable = variable }
    end,
    CreateCheckbox = function() end,
    CreateSlider = function() end,
    CreateDropdown = function() end,
    CreateSliderOptions = function() return { SetLabelFormatter = function() end } end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id) OPENED_CATEGORY = id end,
    SetOnValueChangedCallback = function() end,
}
MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }

-- Encounter Journal: map -> journal instance -> bosses ----------------------------
EJ = {
    mapID = 1001,
    instances = { [1001] = 311, [1002] = 312, [1003] = 313 },
    bosses = { [311] = { "Herod", "Whitemane", "Fairbanks" }, [312] = { "Doan" }, [313] = { "Loksey", "Optional", "Doan" } },
    encounters = { [311] = { 1, 2, 3 }, [312] = { 7 }, [313] = { 10, 11, 12 } },
}
C_Map = { GetBestMapForUnit = function() return EJ.mapID end }
function EJ_GetInstanceForMap(mapID) return EJ.instances[mapID] or 0 end
function EJ_SelectInstance() end
function EJ_GetEncounterInfoByIndex(i, journalID)
    -- name, description, journalEncounterID, rootSectionID, link, journalInstanceID, dungeonEncounterID, instanceID
    local list = EJ.bosses[journalID]
    if not list or not list[i] then return nil end
    local id = EJ.encounters[journalID] and EJ.encounters[journalID][i]
    return list[i], "", i, 0, "", journalID, id, 0
end
