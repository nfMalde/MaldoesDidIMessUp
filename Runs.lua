-- Maldö's Did I messed up? -- Runs: one instance visit, its fights, bosses and
-- the per player tally ("who messed up how often")
--
-- A run starts when the player is inside a dungeon or raid (GetInstanceInfo)
-- and ends when they leave it alive (a corpse run as a ghost does not count;
-- see CheckZone). Fights stored meanwhile are added to
-- the tally. Bosses are counted from ENCOUNTER_END; the total and the last
-- boss come from the Encounter Journal when the client knows the instance.
-- The run counts as complete when the journal's last boss dies (optional
-- bosses may be skipped) or when every journal boss is down. Current and last run
-- live in the character's saved variables, so a reload keeps them.
local _, ns = ...

local Runs = {}
ns.Runs = Runs

function Runs.Current() return ns.cdb and ns.cdb.currentRun or nil end
function Runs.Last() return ns.cdb and ns.cdb.lastRun or nil end

-- The bosses of the instance the player is in, via the Encounter Journal:
-- count, and the encounter ID and name of the last one (the ID ENCOUNTER_END
-- reports, the 7th return of EJ_GetEncounterInfoByIndex). nil when unknown.
local function JournalBosses()
	if not (C_Map and C_Map.GetBestMapForUnit and EJ_GetInstanceForMap and EJ_GetEncounterInfoByIndex) then return nil end
	local okMap, mapID = pcall(C_Map.GetBestMapForUnit, "player")
	mapID = okMap and ns.PlainNumber(mapID) or nil
	if not mapID then return nil end
	local ok, journalID = pcall(EJ_GetInstanceForMap, mapID)
	journalID = ok and ns.PlainNumber(journalID) or nil
	if not journalID or journalID == 0 then return nil end
	if EJ_SelectInstance then pcall(EJ_SelectInstance, journalID) end
	local count, lastID, lastName = 0, nil, nil
	for i = 1, 40 do
		local okEnc, name, _, _, _, _, _, encounterID = pcall(EJ_GetEncounterInfoByIndex, i, journalID)
		name = okEnc and ns.PlainString(name) or nil
		if not name then break end
		count = count + 1
		lastID, lastName = ns.PlainNumber(encounterID), name
	end
	if count == 0 then return nil end
	return { total = count, lastID = lastID, lastName = lastName, journalID = journalID }
end

local function Begin(name, instanceType, instanceID)
	local journal = JournalBosses()
	local run = {
		id = ns.cdb.nextRunID or 1,
		name = name or "?",
		instanceType = instanceType,
		instanceID = instanceID,
		start = time(),
		bosses = {},        -- encounterID -> name
		bossCount = 0,
		bossTotal = journal and journal.total,
		lastBossID = journal and journal.lastID,     -- the journal's last boss
		lastBossName = journal and journal.lastName,
		fights = 0,
		wipes = 0,
		players = {},       -- guid -> { name, short, class, fights, deaths, messedUp, adds }
	}
	ns.cdb.nextRunID = run.id + 1
	ns.cdb.currentRun = run
	if journal then
		ns.Debug(("run started: %s (instance %s), journal %d: %d bosses, last %s (encounter %s)"):format(
			run.name, tostring(instanceID), journal.journalID, journal.total,
			tostring(journal.lastName), tostring(journal.lastID)))
	else
		ns.Debug(("run started: %s (instance %s), not in the journal: the offer comes on leaving"):format(
			run.name, tostring(instanceID)))
	end
	ns.Fire("RUN_STARTED", run)
end

local function Finish()
	local run = Runs.Current()
	if not run then return end
	run.stop = time()
	ns.cdb.lastRun = run
	ns.cdb.currentRun = nil
	ns.Debug("run ended: " .. run.name)
	ns.Fire("RUN_ENDED", run)
end

-- Leaving the instance does not end the run at once:
--   * as a ghost (corpse run, released at the graveyard) the run goes on;
--   * alive, it ends after LEAVE_GRACE seconds outside, unless the run is
--     complete (then at once) or the player comes back in;
--   * re-entering the same instance within RESUME_WINDOW of the end resumes
--     the run when its last boss was not down yet (repair trip, disconnect).
local LEAVE_GRACE = 60
local RESUME_WINDOW = 15 * 60
local leaveToken = 0
local leavePending = false

local function PlayerDeadOrGhost()
	return UnitIsDeadOrGhost ~= nil and ns.PlainBool(UnitIsDeadOrGhost("player"), false)
end

local function Inside()
	local name, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
	instanceType = ns.PlainString(instanceType)
	return instanceType == "party" or instanceType == "raid", ns.PlainString(name), instanceType, ns.PlainNumber(instanceID)
end

local function Resume(run)
	run.stop = nil
	run.offered = nil
	ns.cdb.currentRun = run
	ns.cdb.lastRun = nil
	ns.Debug("run resumed: " .. run.name)
	ns.Fire("RUN_STARTED", run)
end

local function CheckZone()
	local inside, name, instanceType, instanceID = Inside()
	local run = Runs.Current()
	if inside then
		leaveToken = leaveToken + 1      -- cancels a pending end
		leavePending = false
		if run and run.instanceID == instanceID then return end
		if run then Finish() end
		local last = Runs.Last()
		if last and last.instanceID == instanceID and not last.complete and last.stop
			and time() - last.stop <= RESUME_WINDOW then
			Resume(last)
			return
		end
		Begin(name, instanceType, instanceID)
		return
	end
	if not run then return end
	if PlayerDeadOrGhost() then
		if not leavePending then ns.Debug("outside as a ghost: the run goes on") end
		leaveToken = leaveToken + 1
		leavePending = false
		return
	end
	if run.complete then
		Finish()
		return
	end
	if leavePending then return end
	leavePending = true
	leaveToken = leaveToken + 1
	local token = leaveToken
	ns.Debug(("left %s: the run ends in %ds unless you come back"):format(run.name, LEAVE_GRACE))
	ns.After(LEAVE_GRACE, function()
		if token ~= leaveToken then return end
		leavePending = false
		if Inside() or PlayerDeadOrGhost() then return end
		Finish()
	end)
end

-- A finished fight joins the current run's tally
function Runs.AddFight(rec)
	local run = Runs.Current()
	if not run then return end
	rec.runID = run.id
	run.fights = run.fights + 1
	if ns.Verdict.IsWipe(rec) then run.wipes = run.wipes + 1 end
	for guid, p in pairs(rec.players or {}) do
		local s = run.players[guid]
		if not s then
			s = { name = p.name, short = p.short, class = p.class, fights = 0, deaths = 0, messedUp = 0, adds = 0 }
			run.players[guid] = s
		end
		s.fights = s.fights + 1
		if p.died then s.deaths = s.deaths + 1 end
		for _, finding in ipairs((rec.findings and rec.findings[guid]) or {}) do
			if (finding.sev or 0) >= 2 then s.messedUp = s.messedUp + 1 end
			if finding.rule == "PULLED_ADDS" then s.adds = s.adds + ((finding.vars and finding.vars.count) or 1) end
		end
	end
end

-- The current or last run with this id
function Runs.ByID(id)
	local current, last = Runs.Current(), Runs.Last()
	if current and current.id == id then return current end
	if last and last.id == id then return last end
	return nil
end

-- The run to report on: the current one, else the last one
function Runs.ForReport()
	local run = Runs.Current() or Runs.Last()
	if run and run.fights > 0 then return run end
	return nil
end

ns.OnLogin(function()
	ns.RegisterEvent("PLAYER_ENTERING_WORLD", CheckZone)
	ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", CheckZone)
	-- back to life outside (spirit healer, resurrection): the grace period starts now
	ns.RegisterEvent("PLAYER_ALIVE", CheckZone)
	ns.RegisterEvent("PLAYER_UNGHOST", CheckZone)
	ns.RegisterEvent("ENCOUNTER_END", function(id, name, _, _, success)
		local run = Runs.Current()
		id, name, success = ns.PlainNumber(id), ns.PlainString(name), ns.PlainNumber(success)
		if not run then
			ns.Debug(("encounter %s (%s) ended outside a run"):format(tostring(id), tostring(name)))
			return
		end
		if success ~= 1 then
			ns.Debug(("boss %s (encounter %s): wipe"):format(tostring(name), tostring(id)))
			return
		end
		if not id or run.bosses[id] then return end
		run.bosses[id] = name or "?"
		run.bossCount = run.bossCount + 1
		local isLast = run.lastBossID ~= nil and id == run.lastBossID
		ns.Debug(("boss %d/%s: %s (encounter %d), last boss: %s"):format(
			run.bossCount, run.bossTotal and tostring(run.bossTotal) or "?", tostring(name), id,
			run.lastBossID and (isLast and "yes" or "no") or "unknown"))
		ns.Fire("RUN_BOSS", run)
		-- the journal's last boss, or every journal boss: the run is done, even inside
		local allDown = run.bossTotal and run.bossCount >= run.bossTotal
		if (isLast or allDown) and not run.complete then
			run.complete = true
			ns.Fire("RUN_COMPLETE", run)
		end
	end)
	CheckZone()
end)
