-- Did I messed up? -- Core: namespace, helpers, event bus, initialisation
local ADDON_NAME, ns = ...

ns.ADDON_NAME = ADDON_NAME
ns.PREFIX = "DIMU"
ns.VERSION = "0.1.0"
do
	local ok, v = pcall(function() return C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") end)
	if ok and type(v) == "string" and v ~= "" then ns.VERSION = v end
end

---------------------------------------------------------------------------
-- Secret values (Midnight/Forever restrictions).
-- Tainted addon code may store, concatenate and string.format secrets, but
-- must never compare, index, use as key or do arithmetic on them. Every
-- value that comes out of a combat related API goes through these helpers.
---------------------------------------------------------------------------
local _issecretvalue = issecretvalue

function ns.IsSecret(v)
	return _issecretvalue ~= nil and _issecretvalue(v) == true
end

-- Returns v only if it is a usable (non-secret) value, otherwise nil.
function ns.Plain(v)
	if v == nil or ns.IsSecret(v) then return nil end
	return v
end

function ns.PlainNumber(v, default)
	v = ns.Plain(v)
	if type(v) == "number" then return v end
	return default
end

function ns.PlainString(v, default)
	v = ns.Plain(v)
	if type(v) == "string" then return v end
	return default
end

function ns.PlainBool(v, default)
	v = ns.Plain(v)
	if type(v) == "boolean" then return v end
	return default
end

---------------------------------------------------------------------------
-- Output helpers
---------------------------------------------------------------------------
-- Maldö branding: amber #ff8a3d, like the other Maldö addons
ns.colors = { amber = "ff8a3d", amberText = "ffa463", text = "f1ebe5", textDim = "b9ada1", espresso = "0d0a07" }
ns.mediaPath = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local CHAT_PREFIX = "|cffff8a3dMaldö's|r DIMU: "

function ns.Print(msg)
	local frame = DEFAULT_CHAT_FRAME or ChatFrame1
	frame:AddMessage(CHAT_PREFIX .. tostring(msg))
end

function ns.Debug(msg)
	if ns.db and ns.db.debug then
		ns.Print("|cffff8800[debug]|r " .. tostring(msg))
	end
end

---------------------------------------------------------------------------
-- Small utilities
---------------------------------------------------------------------------
function ns.Pick(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	return list[math.random(#list)]
end

-- A text by key in the current language, with {placeholders} filled. When the
-- locale holds several variants for the key, one is picked at random.
function ns.Text(key, vars)
	local template = ns.L[key]
	if type(template) == "table" then template = ns.Pick(template) or key end
	return ns.Fmt(template, vars)
end

-- Replaces {key} placeholders with values from vars.
function ns.Fmt(template, vars)
	if type(template) ~= "string" then return tostring(template) end
	local out = template:gsub("{(%w+)}", function(key)
		local v = vars and vars[key]
		if v == nil then return "?" end
		return tostring(v)
	end)
	return out
end

function ns.Trim(s)
	if type(s) ~= "string" then return "" end
	return (s:match("^%s*(.-)%s*$"))
end

function ns.Merge(a, b)
	local t = {}
	if a then for k, v in pairs(a) do t[k] = v end end
	if b then for k, v in pairs(b) do t[k] = v end end
	return t
end

function ns.After(seconds, fn)
	C_Timer.After(seconds, fn)
end

function ns.Round(n)
	return math.floor((tonumber(n) or 0) + 0.5)
end

-- Name handling. Forever uses two part names ("First Last"); UnitName returns
-- the second part as its second return value.
function ns.UnitFullName(unit)
	local first, second = UnitName(unit)
	first = ns.PlainString(first)
	second = ns.PlainString(second)
	if not first then return nil, nil end
	if second and second ~= "" then
		return first .. " " .. second, first
	end
	return first, first
end

function ns.NormalizeName(s)
	if type(s) ~= "string" then return nil end
	s = s:gsub("%-[^%s%-]+$", "")   -- strip a trailing -Realm
	s = s:gsub("%s+", " ")
	s = ns.Trim(s)
	if s == "" then return nil end
	return s:lower()
end

function ns.SpellName(spellID)
	if not spellID or not C_Spell or not C_Spell.GetSpellInfo then return nil end
	local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
	if ok and type(info) == "table" then
		return ns.PlainString(info.name)
	end
	return nil
end

function ns.InPvP()
	local _, instanceType = GetInstanceInfo()
	instanceType = ns.PlainString(instanceType)
	if instanceType == "pvp" or instanceType == "arena" then return true end
	if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive and Enum.AddOnRestrictionType then
		local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive, Enum.AddOnRestrictionType.PvPMatch)
		if ok and active == true then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Errors. Handlers run inside pcall, so the game's error frame never sees
-- them; each distinct error is printed once and kept for /dimu errors.
---------------------------------------------------------------------------
ns.errors = {}
local errorSeen = {}

function ns.ReportError(context, err)
	local message = tostring(err)
	local key = context .. "|" .. message
	if errorSeen[key] then return end
	errorSeen[key] = true
	ns.errors[#ns.errors + 1] = { context = context, message = message, time = date("%H:%M:%S") }
	local template = ns.L.ERROR_SEEN
	if template == "ERROR_SEEN" then template = "error in {context}: {message}" end
	ns.Print(ns.Fmt(template, { context = context, message = message }))
end

-- Is this chat sender me? The GUID is authoritative; names are the fallback
-- (Forever uses two part names and the sender format is not fully known).
function ns.IsSelfSender(sender, guid)
	if guid and guid ~= "" and ns.playerGUID and ns.playerGUID ~= "" then
		return guid == ns.playerGUID
	end
	local n = ns.NormalizeName(sender)
	if not n then return false end
	return n == ns.NormalizeName(ns.playerName) or n == ns.NormalizeName(ns.playerShort)
end

---------------------------------------------------------------------------
-- Event bus
---------------------------------------------------------------------------
local frame = CreateFrame("Frame", "MaldoesDidIMessUpEventFrame")
ns.frame = frame
local handlers = {}

frame:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do
		local ok, err = pcall(list[i], ...)
		if not ok then ns.ReportError(event, err) end
	end
end)

function ns.RegisterEvent(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		local ok, err = pcall(frame.RegisterEvent, frame, event)
		if not ok then ns.Debug("RegisterEvent " .. event .. " failed: " .. tostring(err)) end
	end
	table.insert(handlers[event], fn)
end

function ns.RegisterUnitEvent(event, fn, ...)
	if not handlers[event] then
		handlers[event] = {}
		local ok, err = pcall(frame.RegisterUnitEvent, frame, event, ...)
		if not ok then ns.Debug("RegisterUnitEvent " .. event .. " failed: " .. tostring(err)) end
	end
	table.insert(handlers[event], fn)
end

-- Internal messages between modules
local listeners = {}
function ns.On(msg, fn)
	listeners[msg] = listeners[msg] or {}
	table.insert(listeners[msg], fn)
end
function ns.Fire(msg, ...)
	for _, fn in ipairs(listeners[msg] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then ns.ReportError(msg, err) end
	end
end

---------------------------------------------------------------------------
-- Locale
---------------------------------------------------------------------------
ns.locales = {}
function ns.RegisterLocale(code, tbl) ns.locales[code] = tbl end
ns.L = setmetatable({}, { __index = function(_, k) return k end })

-- A text table for one locale, English filling the gaps, the key itself as last resort
function ns.MakeL(code)
	local base = ns.locales.enUS or {}
	local active = ns.locales[code] or base
	return setmetatable({}, { __index = function(_, k)
		local v = active[k]
		if v == nil then v = base[k] end
		if v == nil then v = k end
		return v
	end })
end

-- The owner's language as a locale code the addon has texts for
function ns.LocaleCode()
	local code = (ns.db and ns.db.locale) or "auto"
	if code == "auto" then code = GetLocale() end
	if not ns.locales[code] then code = "enUS" end
	return code
end

function ns.SetupLocale()
	ns.L = ns.MakeL(ns.LocaleCode())
	ns.Fire("LOCALE_CHANGED")
end

-- Runs fn with ns.L switched to another locale, e.g. to answer a question in
-- the language it was asked in. Restores the owner's locale afterwards.
function ns.WithLocale(code, fn, ...)
	if not code or not ns.locales[code] then return fn(...) end
	local saved = ns.L
	ns.L = ns.MakeL(code)
	local results = { pcall(fn, ...) }
	ns.L = saved
	if not results[1] then error(results[2], 0) end
	return unpack(results, 2)
end

-- Verdict variants with fallback to English when a rule is missing in a locale
function ns.VerdictSet(rule)
	local L = ns.L
	local set = type(L.V) == "table" and L.V[rule] or nil
	if type(set) ~= "table" and ns.locales.enUS and type(ns.locales.enUS.V) == "table" then
		set = ns.locales.enUS.V[rule]
	end
	return set
end

---------------------------------------------------------------------------
-- Initialisation
---------------------------------------------------------------------------
local initCallbacks, loginCallbacks = {}, {}
function ns.OnInit(fn) table.insert(initCallbacks, fn) end
function ns.OnLogin(fn) table.insert(loginCallbacks, fn) end

ns.RegisterEvent("ADDON_LOADED", function(name)
	if name ~= ADDON_NAME then return end
	ns.SetupDB()
	ns.SetupLocale()
	for _, fn in ipairs(initCallbacks) do
		local ok, err = pcall(fn)
		if not ok then ns.ReportError("init", err) end
	end
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
	ns.playerGUID = ns.PlainString(UnitGUID("player")) or ""
	ns.playerName, ns.playerShort = ns.UnitFullName("player")
	ns.playerName = ns.playerName or "?"
	ns.playerShort = ns.playerShort or ns.playerName
	for _, fn in ipairs(loginCallbacks) do
		local ok, err = pcall(fn)
		if not ok then ns.ReportError("login", err) end
	end
	ns.Print(ns.Fmt(ns.L.LOADED, { version = ns.VERSION }))
end)
