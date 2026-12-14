-- Did I messed up? -- Verdict: turns findings into chat lines
local _, ns = ...

local Verdict = {}
ns.Verdict = Verdict

local function Variant(rule, vars)
	local set = ns.VerdictSet(rule)
	if type(set) ~= "table" then return rule end
	local level = (ns.db and ns.db.humor) or "normal"
	local list = set[level] or set.normal or set.serious
	local template = ns.Pick(list) or rule
	return ns.Fmt(template, vars)
end

-- The opponent: "Herod", "Scarlet Monk, Scarlet Abbot", the mob that hit the
-- group hardest (damage taken, death recaps), or a neutral "the mobs". Never
-- the zone: "messed up against Elwynn Forest" makes no sense. Lists and the
-- fight summary pass where = true and get the zone as the last resort.
local function HardestHitter(f)
	local own, amount = {}, {}
	for _, p in pairs(f.players or {}) do
		if p.name then own[p.name] = true end
		if p.short then own[p.short] = true end
	end
	local function count(name, n)
		if name and name ~= "" and not own[name] then amount[name] = (amount[name] or 0) + (tonumber(n) or 0) end
	end
	for _, p in pairs(f.players or {}) do
		for _, s in ipairs(p.takenSpells or {}) do count(s.caster, s.amount) end
		for _, ev in ipairs(p.recap or {}) do
			if not ns.Rules.EnvType(ev) then count(ev.source, ev.amount) end
		end
	end
	local best, bestAmount
	for name, n in pairs(amount) do
		if not bestAmount or n > bestAmount or (n == bestAmount and name < best) then best, bestAmount = name, n end
	end
	return best
end

function Verdict.Context(f, where)
	if f.encounter and f.encounter.name then return f.encounter.name end
	if f.enemies and f.enemies[1] then
		local names = {}
		for i = 1, math.min(2, #f.enemies) do names[#names + 1] = f.enemies[i].name end
		return table.concat(names, ", ")
	end
	local hitter = HardestHitter(f)
	if hitter then return hitter end
	if where and (f.instanceName or f.zone) then return f.instanceName or f.zone end
	return ns.L.CTX_NONE
end

local function KillerText(p)
	return ns.Rules.KillerText(p) or ns.L.UNKNOWN_KILLER
end

function Verdict.ClassName(classFile)
	local names = LOCALIZED_CLASS_NAMES_MALE
	return (type(names) == "table" and names[classFile]) or classFile or "?"
end

-- The class quip after a pull finding ("Typical hunter."), not in serious mode
local PULL_RULES = { PULLED = true, PULLED_ADDS = true }

-- A quip from a table keyed by class or environment type, DEFAULT as fallback
local function Quip(p, quips, key)
	if (ns.db and ns.db.humor or "normal") == "serious" then return nil end
	if type(quips) ~= "table" then return nil end
	local list = (key and quips[key]) or quips.DEFAULT
	local template = ns.Pick(list)
	if not template then return nil end
	return ns.Fmt(template, { name = p.short or p.name, class = Verdict.ClassName(p.class) })
end

-- "A", "A or B", "A, B or C" in the current language
function Verdict.JoinOr(names)
	if #names <= 1 then return names[1] or "?" end
	return table.concat(names, ", ", 1, #names - 1) .. " " .. ns.L.OR .. " " .. names[#names]
end

-- Finding vars ready for the templates: a defensive finding names every
-- fitting option, rendered in the language of the answer
local function FindingVars(p, finding)
	local vars = finding.vars or {}
	if finding.rule == "DIED_NO_DEFENSIVE" and type(vars.options) == "table" and #vars.options > 0 then
		local names = {}
		for _, key in ipairs(vars.options) do
			local def = ns.DefensiveByKey(p.class, key)
			names[#names + 1] = def and ns.DefensiveName(def) or key
		end
		vars = ns.Merge(vars, { spell = Verdict.JoinOr(names) })
	elseif finding.rule == "DIED_ENVIRONMENT" then
		vars = ns.Merge(vars, { cause = ns.Rules.EnvCause(vars.env) })
	end
	return vars
end
Verdict.FindingVars = FindingVars

-- The tactical hint after a defensive finding ("Or Hamstring it and walk.")
function Verdict.DefenseTip(p, finding)
	local tips = ns.L.DEF_TIPS
	local key = finding.vars and finding.vars.tip
	if type(tips) ~= "table" or not key or type(tips[key]) ~= "table" then return nil end
	local entry = tips[key][p.class] or tips[key].DEFAULT
	if type(entry) == "table" then entry = ns.Pick(entry) end
	return entry
end

-- One verdict line, with the class quip, defense tip or environment quip behind it
local function FindingLine(p, finding, vars)
	local line = Variant(finding.rule, ns.Merge(vars, FindingVars(p, finding)))
	local extra
	if PULL_RULES[finding.rule] then
		extra = Quip(p, ns.L.PULL_QUIPS, p.class)
	elseif finding.rule == "DIED_NO_DEFENSIVE" then
		extra = Verdict.DefenseTip(p, finding)
	elseif finding.rule == "DIED_ENVIRONMENT" then
		extra = Quip(p, ns.L.ENV_QUIPS, finding.vars and finding.vars.env)
	end
	if extra then line = line .. " " .. extra end
	return line
end

-- Lines for one player
function Verdict.ForPlayer(f, p)
	local lines = {}
	local list = (f.findings and f.findings[p.guid]) or {}
	local vars = { name = p.short or p.name, boss = Verdict.Context(f) }

	if #list == 0 then
		if p.died then
			lines[1] = Variant("EXONERATED", ns.Merge(vars, { killer = KillerText(p) }))
		else
			lines[1] = Variant("CLEAN", vars)
		end
		return lines
	end

	for i = 1, math.min(2, #list) do
		lines[#lines + 1] = FindingLine(p, list[i], vars)
	end
	return lines
end

-- Severity 2 and up is a mistake; 1 is only a hint, 0 no fault at all
Verdict.MESSED_UP = 2

-- Who messed up the most. Opted-out players are skipped, and hints alone do
-- not make anybody the culprit.
function Verdict.Worst(f, isOptedOut)
	local worst, worstSev
	for guid, list in pairs(f.findings or {}) do
		local p = f.players[guid]
		if p and list[1] and list[1].sev >= Verdict.MESSED_UP then
			local skip = isOptedOut and isOptedOut(p)
			if not skip and (not worstSev or list[1].sev > worstSev) then
				worst, worstSev = p, list[1].sev
			end
		end
	end
	return worst
end

function Verdict.ForGroup(f, isOptedOut)
	local ctx = Verdict.Context(f)
	local worst = Verdict.Worst(f, isOptedOut)
	if not worst then
		return { Variant("GROUP_NOBODY", { boss = ctx }) }, nil
	end
	local finding = f.findings[worst.guid][1]
	local vars = { name = worst.short or worst.name, boss = ctx }
	return {
		Variant("GROUP_WORST", vars),
		FindingLine(worst, finding, vars),
	}, worst
end

local function N(n)
	n = tonumber(n) or 0
	if n >= 10000 then return ("%.1fk"):format(n / 1000) end
	return tostring(math.floor(n + 0.5))
end
Verdict.ShortNumber = N

-- The data sheet behind a verdict: numbers, what killed the player, all findings
function Verdict.Details(f, p)
	local L = ns.L
	local lines = {}
	local avoidPct = (p.taken and p.taken > 0) and math.floor((p.avoidable or 0) / p.taken * 100 + 0.5) or 0
	lines[1] = ns.Fmt(L.DETAIL_STATS, {
		name = p.short or p.name, boss = Verdict.Context(f), secs = f.duration or 0,
		dmg = N(p.dmg), heal = N(p.heal), taken = N(p.taken), avoidable = N(p.avoidable), pct = avoidPct,
		interrupts = p.interrupts or 0, dispels = p.dispels or 0,
	})

	local spells = {}
	for i = 1, math.min(3, #(p.takenSpells or {})) do
		local s = p.takenSpells[i]
		local name = (s.id and ns.SpellName(s.id)) or s.caster or "?"
		spells[#spells + 1] = ("%s %s%s"):format(name, N(s.amount), s.avoidable and (" (" .. L.DETAIL_AVOIDABLE .. ")") or "")
	end
	local spellText = #spells > 0 and table.concat(spells, ", ") or L.DETAIL_NONE

	if p.died then
		local recap = p.recap or {}
		local deathT = recap[#recap] and recap[#recap].t or 0
		local events = {}
		for i = math.max(1, #recap - 3), #recap do
			local ev = recap[i]
			local env = ns.Rules.EnvType(ev)
			local name = (env and ns.Rules.EnvCause(env)) or ev.spellName or (ev.spellId and ns.SpellName(ev.spellId)) or "?"
			local rel = ev.t and ns.Round(deathT - ev.t) or 0
			local hp = (p.maxHP and p.maxHP > 0 and ev.hp) and math.floor(ev.hp / p.maxHP * 100 + 0.5) or nil
			events[#events + 1] = ("-%ds %s %s%s"):format(rel, name, N(ev.amount), hp and (" (" .. hp .. "%)") or "")
		end
		lines[2] = ns.Fmt(L.DETAIL_DEATH, {
			at = ns.Round(p.deathTime or 0),
			killer = ns.Rules.KillerText(p) or L.UNKNOWN_KILLER,
			events = #events > 0 and table.concat(events, ", ") or L.DETAIL_NONE,
			spells = spellText,
		})
	else
		lines[2] = ns.Fmt(L.DETAIL_SURVIVED, { spells = spellText })
	end

	local findings = (f.findings and f.findings[p.guid]) or {}
	local parts = {}
	local shorts = type(L.RULE_SHORT) == "table" and L.RULE_SHORT or {}
	local fallback = ns.locales.enUS and ns.locales.enUS.RULE_SHORT or {}
	for _, finding in ipairs(findings) do
		local template = shorts[finding.rule] or fallback[finding.rule]
		if template then parts[#parts + 1] = ns.Fmt(template, FindingVars(p, finding)) end
	end
	if #parts > 0 then
		lines[3] = ns.Fmt(L.DETAIL_FINDINGS, { list = table.concat(parts, "; ") })
	else
		lines[3] = L.DETAIL_NO_FINDINGS
	end

	-- Who pulled and who brought adds, when the fight has that information
	local pulls = f.pulls
	if pulls and pulls.puller then
		local puller = f.players[pulls.puller]
		local adds = {}
		for guid, count in pairs(pulls.adds or {}) do
			local q = f.players[guid]
			adds[#adds + 1] = ("%s %d"):format(q and (q.short or q.name) or "?", count)
		end
		table.sort(adds)
		lines[4] = ns.Fmt(L.DETAIL_PULL, {
			name = puller and (puller.short or puller.name) or "?",
			how = L["PULL_HOW_" .. (pulls.how or "threat"):upper()],
			adds = #adds > 0 and ns.Fmt(L.DETAIL_ADDS, { list = table.concat(adds, ", ") }) or "",
		})
	end
	return lines
end

function Verdict.Deaths(f)
	local n = 0
	for _, p in pairs(f.players or {}) do if p.died then n = n + 1 end end
	return n
end

function Verdict.PlayerCount(f)
	local n = 0
	for _ in pairs(f.players or {}) do n = n + 1 end
	return n
end

-- A wipe: at least two players, and (almost) everybody died. One survivor
-- who feigned death or vanished still counts as a wipe.
function Verdict.IsWipe(f)
	local players, deaths = Verdict.PlayerCount(f), Verdict.Deaths(f)
	return players >= 2 and deaths >= 2 and deaths / players >= 0.8
end

-- The scoreboard of an instance run: who messed up how often
function Verdict.RunSummary(run)
	local L = ns.L
	local list = {}
	for _, s in pairs(run.players or {}) do list[#list + 1] = s end
	table.sort(list, function(a, b)
		if a.messedUp ~= b.messedUp then return a.messedUp > b.messedUp end
		if a.deaths ~= b.deaths then return a.deaths > b.deaths end
		return (a.short or a.name or "") < (b.short or b.name or "")
	end)
	local bosses
	if run.bossTotal then
		bosses = ns.Fmt(L.RUN_BOSSES_OF, { killed = run.bossCount or 0, total = run.bossTotal })
	else
		bosses = ns.Fmt(L.RUN_BOSSES, { killed = run.bossCount or 0 })
	end
	local lines = {
		ns.Text("RUN_HEAD", { name = run.name or "?", bosses = bosses, fights = run.fights or 0, wipes = run.wipes or 0 }),
	}
	local entries = {}
	for _, s in ipairs(list) do
		local extra = {}
		if s.deaths > 0 then extra[#extra + 1] = ns.Fmt(L.RUN_DEATHS, { n = s.deaths }) end
		if (s.adds or 0) > 0 then extra[#extra + 1] = ns.Fmt(L.RUN_ADDS, { n = s.adds }) end
		local entry = ns.Fmt(L.RUN_ENTRY, { name = s.short or s.name, count = s.messedUp })
		if #extra > 0 then entry = entry .. " (" .. table.concat(extra, ", ") .. ")" end
		entries[#entries + 1] = entry
	end
	lines[2] = table.concat(entries, ", ") .. "."
	local worst = list[1]
	if worst and worst.messedUp > 0 then
		lines[3] = ns.Text("RUN_AWARD", { name = worst.short or worst.name, count = worst.messedUp })
	else
		lines[3] = ns.Text("RUN_CLEAN", {})
	end
	return lines
end

-- The answer to "do you want to know who messed up?" after a wipe
function Verdict.WipeAnswer(f, isOptedOut)
	local lines, worst = Verdict.ForGroup(f, isOptedOut)
	table.insert(lines, 1, Variant("WIPE_ANSWER", { boss = Verdict.Context(f), deaths = Verdict.Deaths(f) }))
	return lines, worst
end

function Verdict.Summary(f)
	return ns.Fmt(ns.L.CHAT_LAST, { ctx = Verdict.Context(f, true), secs = f.duration or 0, deaths = Verdict.Deaths(f) })
end

-- "1 Maldös, 2 Bob, 3 Alice"
function Verdict.NumberList(f)
	local parts = {}
	for i, name in ipairs(f.names or {}) do parts[#parts + 1] = i .. " " .. name end
	return table.concat(parts, ", ")
end
