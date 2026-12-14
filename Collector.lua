-- Did I messed up? -- Collector: records fights and reads the built-in
-- Damage Meter and Death Recap once combat restrictions are lifted.
--
-- Data sources on WoW Forever (combat log is blocked for addons):
--   C_DamageMeter.*   per combat session, per source: damage, healing,
--                     damage taken, avoidable damage taken, deaths with a
--                     deathRecapID, interrupts, dispels. Secret while the
--                     player is in combat, readable afterwards.
--   C_DeathRecap.*    last damage events before a death, incl. other
--                     group members via their deathRecapID.
--   UNIT_SPELLCAST_SUCCEEDED for "player" (own casts only).
local _, ns = ...

local Collector = {}
ns.Collector = Collector

local fight = nil            -- fight in progress
local castLog = {}           -- own casts {t, id}, newest last
local MAX_CASTS = 120
local MAX_WAIT_GROUP = 300   -- seconds to wait for the group to leave combat
local meterWarned = false

---------------------------------------------------------------------------
-- Own casts
---------------------------------------------------------------------------
local function RecordCast(spellID)
	castLog[#castLog + 1] = { t = GetTime(), id = spellID }
	if #castLog > MAX_CASTS then table.remove(castLog, 1) end
end

ns.RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID)
	spellID = ns.PlainNumber(spellID)
	if not spellID then return end
	RecordCast(spellID)
	if ns.db and ns.db.printSpells then
		ns.Print(("cast %d %s"):format(spellID, ns.SpellName(spellID) or "?"))
	end
end, "player")

---------------------------------------------------------------------------
-- Damage meter availability
--
-- The CVar damageMeterEnabled only controls Blizzard's meter *window*; the
-- C_DamageMeter data keeps flowing with the window off (meter addons such as
-- EllesmereUI switch the window off and read the same API). So availability
-- is the API alone, and "no data" is only diagnosed after a fight.
---------------------------------------------------------------------------
function Collector.MeterState()
	if not C_DamageMeter or not C_DamageMeter.IsDamageMeterAvailable then
		return false, "noapi"
	end
	local ok, available = pcall(C_DamageMeter.IsDamageMeterAvailable)
	if not ok or available ~= true then return false, "unavailable" end
	return true
end

-- Is Blizzard's own meter window switched on?
function Collector.MeterUIEnabled()
	local cvar
	if C_CVar and C_CVar.GetCVar then
		cvar = C_CVar.GetCVar("damageMeterEnabled")
	else
		cvar = GetCVar("damageMeterEnabled")
	end
	return tostring(cvar) == "1"
end

function Collector.EnableMeter()
	local ok, why = Collector.MeterState()
	if not ok then return false, why end
	local setOk = pcall(function()
		if C_CVar and C_CVar.SetCVar then
			C_CVar.SetCVar("damageMeterEnabled", "1")
		else
			SetCVar("damageMeterEnabled", "1")
		end
	end)
	if not setOk or not Collector.MeterUIEnabled() then return false, "error" end
	return true
end

---------------------------------------------------------------------------
-- Reminder when a fight ends without any meter data while Blizzard's meter
-- window is off and we have never seen data: a dialog with a button to turn
-- the window on, once per session
---------------------------------------------------------------------------
local POPUP = "MALDOESDIMU_METER_OFF"

local function OnEnableClicked()
	local ok, why = Collector.EnableMeter()
	if ok then
		ns.Print(ns.L.METER_ON)
	elseif why == "unavailable" then
		ns.Print(ns.L.METER_UNAVAILABLE)
	else
		ns.Print(ns.L.METER_OFF)
	end
end

function Collector.WarnMeterOff(force)
	if meterWarned and not force then return end
	meterWarned = true
	if not ns.db.meterReminder and not force then return end
	ns.Print(ns.L.METER_OFF)
	if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return end
	local dialog = StaticPopupDialogs[POPUP]
	if not dialog then
		dialog = {
			OnAccept = OnEnableClicked,
			OnAlt = function() ns.db.meterReminder = false end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
			preferredIndex = 3,
		}
		StaticPopupDialogs[POPUP] = dialog
	end
	dialog.text = ns.L.METER_POPUP
	dialog.button1 = ns.L.METER_POPUP_ENABLE
	dialog.button2 = ns.L.METER_POPUP_LATER
	dialog.button3 = ns.L.METER_POPUP_NEVER
	pcall(StaticPopup_Show, POPUP)
end

---------------------------------------------------------------------------
-- Fight lifecycle
---------------------------------------------------------------------------
local function BeginFight()
	if fight or not ns.db.enabled or ns.InPvP() then return end
	local instanceName, instanceType = GetInstanceInfo()
	fight = {
		start = GetTime(),
		zone = ns.PlainString(GetZoneText()) or "?",
		instanceName = ns.PlainString(instanceName),
		instanceType = ns.PlainString(instanceType) or "none",
		roster = ns.Roster.Snapshot(),
		deaths = {},        -- guid -> GetTime()
		encounter = nil,
		sessionID = nil,
	}
	ns.Debug("fight begin")
end

local function GroupInCombat(f)
	for _, e in ipairs(f.roster.list) do
		if e.guid ~= ns.playerGUID and ns.PlainBool(UnitExists(e.unit), false) then
			if ns.PlainBool(UnitAffectingCombat(e.unit), false) then return true end
		end
	end
	return false
end

local function WaitThenFinalize(f, waited)
	if waited < MAX_WAIT_GROUP and GroupInCombat(f) then
		ns.After(2, function() WaitThenFinalize(f, waited + 2) end)
		return
	end
	ns.After(1, function() Collector.Finalize(f, 1) end)
end

local function EndFight()
	if not fight then return end
	local f = fight
	fight = nil
	f.stop = GetTime()
	f.duration = f.stop - f.start

	if f.duration < (ns.db.minFightSeconds or 5) and not next(f.deaths) and not f.encounter then
		ns.Debug("fight too short, skipped")
		return
	end

	f.casts = {}
	for _, c in ipairs(castLog) do
		if c.t >= f.start - 30 then f.casts[#f.casts + 1] = c end
	end
	ns.Debug(("fight end after %.0fs"):format(f.duration))
	WaitThenFinalize(f, 0)
end

ns.RegisterEvent("PLAYER_REGEN_DISABLED", BeginFight)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", EndFight)

ns.RegisterEvent("ENCOUNTER_START", function(id, name, difficulty, size)
	if not fight then BeginFight() end
	if not fight then return end
	fight.encounter = {
		id = ns.PlainNumber(id),
		name = ns.PlainString(name),
		difficulty = ns.PlainNumber(difficulty),
		size = ns.PlainNumber(size),
	}
end)

ns.RegisterEvent("ENCOUNTER_END", function(_, _, _, _, success)
	if fight then fight.encounterSuccess = ns.PlainNumber(success) end
end)

ns.RegisterEvent("PLAYER_DEAD", function()
	if fight then fight.deaths[ns.playerGUID] = GetTime() end
end)

ns.RegisterEvent("UNIT_DIED", function(guid)
	guid = ns.PlainString(guid)
	if fight and guid and fight.roster.byGUID[guid] then
		fight.deaths[guid] = GetTime()
	end
end)

ns.RegisterEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", function(_, sessionID)
	sessionID = ns.PlainNumber(sessionID)
	if fight and sessionID and sessionID ~= 0 then
		fight.sessionID = sessionID
	end
end)

---------------------------------------------------------------------------
-- Reading the damage meter
---------------------------------------------------------------------------
local function LatestSessionID()
	local ok, sessions = pcall(C_DamageMeter.GetAvailableCombatSessions)
	if not ok or type(sessions) ~= "table" then return nil end
	local best
	for _, s in ipairs(sessions) do
		local id = ns.PlainNumber(s.sessionID)
		if id and id ~= 0 and (not best or id > best) then best = id end
	end
	return best
end

-- Returns session table, or nil + "secret" when the data is still restricted.
local function ReadSession(sessionID, meterType)
	local ok, session = pcall(C_DamageMeter.GetCombatSessionFromID, sessionID, meterType)
	if not ok or type(session) ~= "table" then return nil end
	if ns.IsSecret(session.totalAmount) or ns.IsSecret(session.combatSources) then
		return nil, "secret"
	end
	return session
end

local STAT_TYPES = {
	{ key = "dmg",        type = "DamageDone" },
	{ key = "heal",       type = "HealingDone" },
	{ key = "taken",      type = "DamageTaken" },
	{ key = "avoidable",  type = "AvoidableDamageTaken" },
	{ key = "interrupts", type = "Interrupts" },
	{ key = "dispels",    type = "Dispels" },
}

local function MeterType(name)
	return Enum and Enum.DamageMeterType and Enum.DamageMeterType[name]
end

local function PlayerEntry(f, src)
	local guid = ns.PlainString(src.sourceGUID)
	local e = guid and f.roster.byGUID[guid]
	if not e and ns.PlainBool(src.isLocalPlayer, false) then
		e = f.roster.byGUID[ns.playerGUID]
	end
	if not e then return nil end
	local p = f.players[e.guid]
	if not p then
		p = {
			guid = e.guid, name = e.name, short = e.short, class = e.class, role = e.role, index = e.index,
			dmg = 0, heal = 0, taken = 0, avoidable = 0, interrupts = 0, dispels = 0, died = false,
		}
		f.players[e.guid] = p
	end
	return p
end

local function ReadDeathDetails(f, p)
	local takenType = MeterType("DamageTaken")
	if takenType then
		local ok, src = pcall(C_DamageMeter.GetCombatSessionSourceFromID, f.sessionID, takenType, p.guid, nil)
		if ok and type(src) == "table" and type(src.combatSpells) == "table" and not ns.IsSecret(src.combatSpells) then
			p.takenSpells = {}
			for _, sp in ipairs(src.combatSpells) do
				p.takenSpells[#p.takenSpells + 1] = {
					id = ns.PlainNumber(sp.spellID),
					amount = ns.PlainNumber(sp.totalAmount, 0),
					overkill = ns.PlainNumber(sp.overkillAmount, 0),
					avoidable = ns.PlainBool(sp.isAvoidable, false),
					deadly = ns.PlainBool(sp.isDeadly, false),
					caster = ns.PlainString(sp.creatureName),
				}
			end
			table.sort(p.takenSpells, function(a, b) return a.amount > b.amount end)
		end
	end

	if p.deathRecapID and p.deathRecapID ~= 0 and C_DeathRecap and C_DeathRecap.GetRecapEvents then
		local ok, events = pcall(C_DeathRecap.GetRecapEvents, p.deathRecapID)
		if ok and type(events) == "table" and not ns.IsSecret(events) then
			p.recap = {}
			for _, ev in ipairs(events) do
				p.recap[#p.recap + 1] = {
					t = ns.PlainNumber(ev.timestamp),
					amount = ns.PlainNumber(ev.amount),
					hp = ns.PlainNumber(ev.currentHP),
					spellId = ns.PlainNumber(ev.spellId),
					spellName = ns.PlainString(ev.spellName),
					source = ns.PlainString(ev.sourceName),
					overkill = ns.PlainNumber(ev.overkill),
					school = ns.PlainNumber(ev.school),
					-- ENVIRONMENTAL_DAMAGE with environmentalType (Drowning, Falling,
					-- Fatigue, Fire, Lava, Slime): no source and no spell
					event = ns.PlainString(ev.event),
					env = ns.PlainString(ev.environmentalType),
				}
			end
			table.sort(p.recap, function(a, b) return (a.t or 0) < (b.t or 0) end)
		end
		if C_DeathRecap.GetRecapMaxHealth then
			local ok2, maxHP = pcall(C_DeathRecap.GetRecapMaxHealth, p.deathRecapID)
			if ok2 then p.maxHP = ns.PlainNumber(maxHP) end
		end
	end
end

-- Fills f.players and f.enemies. Raises an error when data is still secret.
local function ReadMeter(f)
	f.players = {}

	for _, st in ipairs(STAT_TYPES) do
		local mtype = MeterType(st.type)
		if mtype then
			local session, why = ReadSession(f.sessionID, mtype)
			if why == "secret" then error("session data still secret", 0) end
			if session and type(session.combatSources) == "table" then
				for _, src in ipairs(session.combatSources) do
					local p = PlayerEntry(f, src)
					if p then p[st.key] = ns.PlainNumber(src.totalAmount, 0) end
				end
			end
		end
	end

	local deathsType = MeterType("Deaths")
	if deathsType then
		local deaths, why = ReadSession(f.sessionID, deathsType)
		if why == "secret" then error("deaths data still secret", 0) end
		if deaths and type(deaths.combatSources) == "table" then
			for _, src in ipairs(deaths.combatSources) do
				local p = PlayerEntry(f, src)
				if p then
					p.died = true
					p.deathRecapID = ns.PlainNumber(src.deathRecapID)
					p.deathTime = ns.PlainNumber(src.deathTimeSeconds)
				end
			end
		end
	end

	-- Deaths seen through events (fallback when the meter missed one)
	for guid, t in pairs(f.deaths) do
		local p = f.players[guid] or PlayerEntry(f, { sourceGUID = guid })
		if p then
			p.died = true
			if not p.deathTime or p.deathTime < 0 then p.deathTime = t - f.start end
		end
	end

	-- Every roster member gets an entry, even without meter data
	for _, e in ipairs(f.roster.list) do
		if not f.players[e.guid] then PlayerEntry(f, { sourceGUID = e.guid }) end
	end

	-- Damage taken per spell for everyone who took avoidable damage, the death
	-- recap for everyone who died
	for _, p in pairs(f.players) do
		if p.died or p.avoidable > 0 then ReadDeathDetails(f, p) end
	end

	-- Enemy names for context ("vs. Herod")
	f.enemies = {}
	local enemyType = MeterType("EnemyDamageTaken")
	if enemyType then
		local session = ReadSession(f.sessionID, enemyType)
		if session and type(session.combatSources) == "table" then
			for _, src in ipairs(session.combatSources) do
				local name = ns.PlainString(src.name)
				if name and name ~= "" then
					f.enemies[#f.enemies + 1] = {
						name = name,
						amount = ns.PlainNumber(src.totalAmount, 0),
						creatureID = ns.PlainNumber(src.sourceCreatureID),
						classification = ns.PlainString(src.classification),
					}
				end
			end
			table.sort(f.enemies, function(a, b) return a.amount > b.amount end)
		end
	end
end

---------------------------------------------------------------------------
-- Finalize and store
---------------------------------------------------------------------------
function Collector.Finalize(f, attempt)
	-- Who pulled, who brought adds, who tanked: taken once, before any retry
	if not f.pullsTaken then
		f.pullsTaken = true
		f.pulls = ns.Pulls and ns.Pulls.Take() or nil
	end

	local enabled, why = Collector.MeterState()
	if not enabled then
		f.noMeter = why
		Collector.Store(f)
		return
	end

	local sessionID = f.sessionID or LatestSessionID()
	if not sessionID then
		if attempt < 5 then
			ns.After(2, function() Collector.Finalize(f, attempt + 1) end)
			return
		end
		f.noMeter = "nosession"
		Collector.Store(f)
		-- Never any data and the window is off: the meter may really be off
		if not ns.meterSeenData and not Collector.MeterUIEnabled() then Collector.WarnMeterOff() end
		return
	end
	f.sessionID = sessionID

	local ok, err = pcall(ReadMeter, f)
	if not ok then
		ns.Debug("read meter failed: " .. tostring(err))
		if attempt < 6 then
			ns.After(3, function() Collector.Finalize(f, attempt + 1) end)
			return
		end
		f.noMeter = "error"
	else
		ns.meterSeenData = true
	end
	Collector.Store(f)
end

local function Compact(f)
	local rec = {
		id = f.id, time = f.time, duration = ns.Round(f.duration or 0),
		zone = f.zone, instanceName = f.instanceName, instanceType = f.instanceType,
		encounter = f.encounter, encounterSuccess = f.encounterSuccess,
		sessionID = f.sessionID, noMeter = f.noMeter, pulls = f.pulls,
		order = {}, names = {}, players = {}, enemies = {}, findings = f.findings or {}, worst = f.worst,
	}
	for _, e in ipairs(f.roster.list) do
		rec.order[#rec.order + 1] = e.guid
		rec.names[#rec.names + 1] = e.short
	end
	for guid, p in pairs(f.players or {}) do
		local recap
		if p.recap then
			recap = {}
			local from = math.max(1, #p.recap - 7)
			for i = from, #p.recap do recap[#recap + 1] = p.recap[i] end
		end
		local taken
		if p.takenSpells then
			taken = {}
			for i = 1, math.min(6, #p.takenSpells) do taken[i] = p.takenSpells[i] end
		end
		rec.players[guid] = {
			guid = guid, name = p.name, short = p.short, class = p.class, role = p.role, index = p.index,
			dmg = p.dmg, heal = p.heal, taken = p.taken, avoidable = p.avoidable,
			interrupts = p.interrupts, dispels = p.dispels,
			died = p.died, deathTime = p.deathTime, maxHP = p.maxHP,
			isHealer = p.isHealer, isTank = p.isTank,
			recap = recap, takenSpells = taken,
		}
	end
	for i = 1, math.min(5, #(f.enemies or {})) do rec.enemies[i] = f.enemies[i] end
	return rec
end

function Collector.Store(f)
	f.id = ns.cdb.nextFightID
	ns.cdb.nextFightID = f.id + 1
	f.time = time()
	f.players = f.players or {}
	if not next(f.players) then
		for _, e in ipairs(f.roster.list) do PlayerEntry(f, { sourceGUID = e.guid }) end
		for guid in pairs(f.deaths) do
			if f.players[guid] then f.players[guid].died = true end
		end
	end

	local ok, err = pcall(ns.Rules.Analyze, f)
	if not ok then
		ns.Debug("analyze failed: " .. tostring(err))
		f.findings = f.findings or {}
	end

	local rec = Compact(f)
	table.insert(ns.cdb.fights, 1, rec)
	while #ns.cdb.fights > (ns.db.keepFights or 10) do table.remove(ns.cdb.fights) end
	ns.lastFight = rec
	ns.Debug(("fight #%d stored (%s)"):format(rec.id, rec.noMeter or "ok"))
	if ns.Runs then ns.Runs.AddFight(rec) end
	ns.Fire("FIGHT_ANALYZED", rec)
end

function Collector.InFight()
	return fight ~= nil
end
