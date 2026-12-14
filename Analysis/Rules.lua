-- Did I messed up? -- Rules: turns fight data into findings per player
--
-- A finding is { rule = "DIED_AVOIDABLE", sev = 3, vars = {...} }.
-- Severity: 3 clearly messed up, 2 messed up, 1 minor, 0 exoneration.
local _, ns = ...

local Rules = {}
ns.Rules = Rules

Rules.T = {
	avoidablePct   = 30,   -- % of damage taken that was avoidable
	burstPct       = 60,   -- % of max health lost inside burstWindow = unavoidable burst
	burstWindow    = 3,    -- seconds
	slowDeathSecs  = 8,    -- seconds below half health before dying = slow death
	lowOutputPct   = 35,   -- % of the average damage of the other damage dealers
	healerLowPct   = 50,   -- % of the average healing of the other healers
	defensiveLook  = 20,   -- seconds before death in which a defensive counts as used
	consumableLook = 30,   -- seconds before death in which a consumable counts as used
	minGroupOutput = 4,    -- damage dealers needed before output is judged
}

local function pct(a, b)
	if not a or not b or b <= 0 then return 0 end
	return math.floor(a / b * 100 + 0.5)
end

local function Add(list, rule, sev, vars)
	list[#list + 1] = { rule = rule, sev = sev, vars = vars or {} }
end

local function TopAvoidableSpell(p)
	for _, s in ipairs(p.takenSpells or {}) do
		if s.avoidable then return s end
	end
	return nil
end

-- Environmental damage: the recap marks it with event ENVIRONMENTAL_DAMAGE and
-- environmentalType. When the event field is missing, a hit without source and
-- without spell whose name is one of the game's environment strings counts too.
local ENV_TYPES = { "DROWNING", "FALLING", "FATIGUE", "FIRE", "LAVA", "SLIME" }
local ENV_SET = {}
for _, t in ipairs(ENV_TYPES) do ENV_SET[t] = true end

local function EnvByName(name)
	if type(name) ~= "string" or name == "" then return nil end
	local lower = name:lower()
	for _, t in ipairs(ENV_TYPES) do
		for _, prefix in ipairs({ "STRING_ENVIRONMENTAL_DAMAGE_", "ACTION_ENVIRONMENTAL_DAMAGE_" }) do
			local text = _G[prefix .. t]
			if type(text) == "string" and text:lower() == lower then return t end
		end
	end
	return nil
end

-- "DROWNING", ..., "OTHER" for an unknown environment, nil for a normal hit
function Rules.EnvType(ev)
	if type(ev) ~= "table" then return nil end
	local env = type(ev.env) == "string" and ev.env:upper() or nil
	if env and ENV_SET[env] then return env end
	if ev.event == "ENVIRONMENTAL_DAMAGE" then return EnvByName(ev.spellName) or "OTHER" end
	if ev.event == nil and (ev.source == nil or ev.source == "") and (ev.spellId == nil or ev.spellId == 0) then
		return EnvByName(ev.spellName)
	end
	return nil
end

-- The environment type when the killing blow came from the world, not a mob
function Rules.EnvironmentDeath(p)
	local recap = p and p.recap
	if not recap then return nil end
	for i = #recap, 1, -1 do
		local ev = recap[i]
		if ev.amount and ev.amount > 0 then return Rules.EnvType(ev) end
	end
	return nil
end

-- "drowning" / "Ertrinken" in the current language
function Rules.EnvCause(env)
	local causes = ns.L.ENV_CAUSE
	if type(causes) ~= "table" then return env or "?" end
	return causes[env] or causes.DEFAULT or env or "?"
end

local function KillerSpell(p)
	local env = Rules.EnvironmentDeath(p)
	if env then return { name = Rules.EnvCause(env) } end
	for _, s in ipairs(p.takenSpells or {}) do
		if s.deadly then return s end
	end
	local last = p.recap and p.recap[#p.recap]
	if last then
		return { id = last.spellId, name = last.spellName, caster = last.source, amount = last.amount }
	end
	return nil
end

function Rules.KillerText(p)
	local k = KillerSpell(p)
	if not k then return nil end
	local name = k.name or (k.id and ns.SpellName(k.id)) or nil
	if name and k.caster and k.caster ~= "" then return ("%s (%s)"):format(name, k.caster) end
	return name or k.caster
end

local function RecapStats(p)
	local recap = p.recap
	if not recap or #recap == 0 then return nil end
	local deathT = recap[#recap].t or 0
	local burst = 0
	for _, ev in ipairs(recap) do
		if ev.amount and ev.amount > 0 and ev.t and ev.t >= deathT - Rules.T.burstWindow then
			burst = burst + ev.amount
		end
	end
	local halfT
	if p.maxHP and p.maxHP > 0 then
		for _, ev in ipairs(recap) do
			if ev.hp and ev.hp >= p.maxHP * 0.5 then halfT = ev.t end
		end
	end
	return {
		burst = burst,
		burstPct = (p.maxHP and p.maxHP > 0) and pct(burst, p.maxHP) or nil,
		halfSpan = halfT and (deathT - halfT) or nil,
	}
end

-- Auto attacks; the recap also marks physical hits with school 1
local MELEE_IDS = { [0] = true, [6603] = true, [88163] = true }

-- What the death looked like: a burst or a slow death, mostly physical hits,
-- one attacker or several
function Rules.DeathProfile(f, p, stats)
	local physical, total, sources, attackers = 0, 0, {}, 0
	for _, ev in ipairs(p.recap or {}) do
		local amount = ev.amount or 0
		-- water, lava and falling are neither melee nor an attacker
		if amount > 0 and not Rules.EnvType(ev) then
			total = total + amount
			if ev.school == 1 or not ev.spellId or MELEE_IDS[ev.spellId] then physical = physical + amount end
			if ev.source and not sources[ev.source] then
				sources[ev.source] = true
				attackers = attackers + 1
			end
		end
	end
	local adds = f.pulls and f.pulls.addCount or 0
	local members = 0
	for _ in pairs(f.players or {}) do members = members + 1 end
	return {
		group = members >= 2,
		burst = stats and stats.burstPct and stats.burstPct >= Rules.T.burstPct or false,
		slow = stats and stats.halfSpan and stats.halfSpan >= Rules.T.slowDeathSecs or false,
		melee = total > 0 and physical / total >= 0.5,
		many = attackers >= 2 or adds > 0 or (f.enemies and #f.enemies >= 3) or false,
	}
end

-- How well an ability fits the death; 0 = does not fit at all
local function Fit(def, profile)
	local tags = def.tagSet or {}
	local score = 0
	if tags.big then score = score + 3 end
	if tags.melee and profile.melee then score = score + 2 end
	if tags.many and profile.many then score = score + 2 end
	if tags.cc and not profile.many and not profile.burst then score = score + 2 end
	if tags.slow and profile.slow then score = score + 2 end
	if tags.escape and (profile.slow or profile.many) and not profile.burst then score = score + 2 end
	if tags.kite and profile.melee and not profile.burst and not profile.many then score = score + 1 end
	if tags.magic and not profile.melee then score = score + 2 end
	-- dropping threat only helps when somebody else is there to take the mob
	if tags.threat and profile.group then score = score + 2 end
	return score
end

-- The tactical hint that goes with the verdict (L.DEF_TIPS)
local function TipKey(profile)
	if profile.burst then return "burst" end
	if profile.many then return "many" end
	if profile.melee then return "kite" end
	return "caster"
end

local MAX_OPTIONS = 3

-- Own death only: were fitting defensive abilities available and unused?
local function OwnDefensiveFinding(f, p, stats)
	if p.guid ~= ns.playerGUID then return nil end
	local defs = ns.Defensives[p.class]
	local deathAt = f.deaths and f.deaths[p.guid]
	if not defs or not deathAt then return nil end

	local lastCast = {}
	for _, c in ipairs(f.casts or {}) do
		local def = ns.DefensiveFor(p.class, c.id)
		if def and c.t <= deathAt then
			lastCast[def.key] = math.max(lastCast[def.key] or 0, c.t)
		end
	end
	for _, def in ipairs(defs) do
		local lc = lastCast[def.key]
		if not def.soft and lc and lc >= deathAt - Rules.T.defensiveLook then
			return nil -- a real defensive was used, nothing to complain about
		end
	end

	-- shared lockouts (Forbearance): one use blocks the whole group for a while
	local locked = {}
	for _, def in ipairs(defs) do
		local lc = lastCast[def.key]
		if def.lock and lc and (deathAt - lc) < (def.lockSecs or 0) then locked[def.lock] = true end
	end

	local profile = Rules.DeathProfile(f, p, stats)
	local candidates = {}
	for index, def in ipairs(defs) do
		local lc = lastCast[def.key]
		local onCooldown = lc and (deathAt - lc) < (def.cd or 0)
		local blocked = (def.lock and locked[def.lock]) or (def.reagent and ns.HasReagent(def.reagent) == false)
		if not onCooldown and not blocked and ns.DefensiveKnown(def) ~= false then
			local score = Fit(def, profile)
			if score > 0 then candidates[#candidates + 1] = { def = def, score = score, index = index } end
		end
	end
	if #candidates == 0 then return nil end
	table.sort(candidates, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.index < b.index
	end)
	local options = {}
	for i = 1, math.min(MAX_OPTIONS, #candidates) do options[i] = candidates[i].def.key end
	return { rule = "DIED_NO_DEFENSIVE", sev = 2, vars = {
		spell = ns.DefensiveName(candidates[1].def),   -- the best fit; Verdict lists all options
		options = options,
		tip = TipKey(profile),
	} }
end

local function OwnConsumableUsed(f, p)
	if p.guid ~= ns.playerGUID then return nil end
	local deathAt = f.deaths and f.deaths[p.guid]
	if not deathAt then return nil end
	for _, c in ipairs(f.casts or {}) do
		if ns.IsConsumable(c.id) and c.t >= deathAt - Rules.T.consumableLook and c.t <= deathAt then
			return true
		end
	end
	return false
end

local function Average(list)
	if #list == 0 then return 0 end
	local sum = 0
	for _, v in ipairs(list) do sum = sum + v end
	return sum / #list
end

-- The list without one occurrence of the player's own value
local function Others(list, own)
	local out, skipped = {}, false
	for _, v in ipairs(list) do
		if not skipped and v == own then
			skipped = true
		else
			out[#out + 1] = v
		end
	end
	return out
end

local TANK_CLASSES = { WARRIOR = true, PALADIN = true, DRUID = true, SHAMAN = true }

function Rules.Analyze(f)
	local T = Rules.T
	local players = f.players or {}
	f.findings = {}
	f.worst = nil
	if f.noMeter then return end

	-- Roles: assigned role first, otherwise inferred from output
	local anyDeath = false
	local topTaken, topTakenGuid = 0, nil
	for guid, p in pairs(players) do
		if p.died then anyDeath = true end
		p.isHealer = (p.role == "HEALER") or (p.role == "NONE" and p.heal > 0 and p.heal > p.dmg * 1.5)
		if p.taken > topTaken then topTaken, topTakenGuid = p.taken, guid end
	end
	for guid, p in pairs(players) do
		p.isTank = (p.role == "TANK") or (p.role == "NONE" and guid == topTakenGuid and TANK_CLASSES[p.class] == true and not p.isHealer)
	end
	-- Threat evidence beats the heuristic: whoever held the mobs most of the time tanked
	local pulls = f.pulls
	if pulls and pulls.tanking then
		local bestGuid, bestScore, secondScore = nil, 0, 0
		for guid, n in pairs(pulls.tanking) do
			if players[guid] then
				if n > bestScore then
					bestGuid, bestScore, secondScore = guid, n, bestScore
				elseif n > secondScore then
					secondScore = n
				end
			end
		end
		-- only a clear lead counts; a tie keeps the heuristic
		if bestGuid and bestScore >= 3 and bestScore > secondScore then
			for guid, p in pairs(players) do p.isTank = (guid == bestGuid) end
		end
	end
	local playerCount = 0
	for _ in pairs(players) do playerCount = playerCount + 1 end

	local dmgList, healList = {}, {}
	for _, p in pairs(players) do
		if p.isHealer then
			healList[#healList + 1] = p.heal
		elseif not p.isTank then
			dmgList[#dmgList + 1] = p.dmg
		end
	end

	local worstSev = 0
	for guid, p in pairs(players) do
		local list = {}
		local avoidPct = pct(p.avoidable, p.taken)
		local top = TopAvoidableSpell(p)
		local stats = RecapStats(p)
		local killer = Rules.KillerText(p)

		local topName = top and (ns.SpellName(top.id) or top.caster) or ns.L.UNKNOWN_SPELL

		local env = p.died and Rules.EnvironmentDeath(p) or nil
		if env then
			-- drowned, fell, walked into lava: no defensive helps against that,
			-- and no healer or boss is to blame
			Add(list, "DIED_ENVIRONMENT", env == "OTHER" and 2 or 3, { env = env })
		elseif p.died then
			if avoidPct >= T.avoidablePct or (top and top.deadly) then
				Add(list, "DIED_AVOIDABLE", 3, { pct = math.max(avoidPct, 1), spell = topName })
			end
			local own = OwnDefensiveFinding(f, p, stats)
			if own then list[#list + 1] = own end

			if stats then
				if #list == 0 and stats.burstPct and stats.burstPct >= T.burstPct then
					Add(list, "DIED_BURST", 0, { pct = stats.burstPct, secs = T.burstWindow, killer = killer or ns.L.UNKNOWN_KILLER })
				elseif stats.halfSpan and stats.halfSpan >= T.slowDeathSecs then
					local secs = ns.Round(stats.halfSpan)
					if OwnConsumableUsed(f, p) == false then
						Add(list, "DIED_NO_CONSUMABLE", 1, { secs = secs })
					elseif #list == 0 then
						Add(list, "DIED_SLOW", 1, { secs = secs })
					end
				end
			end
		else
			if avoidPct >= T.avoidablePct and p.taken > 0 then
				Add(list, "STOOD_IN_FIRE", 1, { pct = avoidPct, spell = topName })
			end
		end

		-- Pulls, judged by role: the tank may pull anything. Somebody else
		-- opening the fight only earns a hint; only adds brought in by a
		-- non-tank count as a mistake.
		if pulls and playerCount >= 2 then
			if pulls.puller == guid then
				if p.isTank then
					Add(list, "TANK_PULLED", 0, {})
				else
					Add(list, "PULLED", 1, {})
				end
			end
			if pulls.adds and pulls.adds[guid] and not p.isTank then
				Add(list, "PULLED_ADDS", anyDeath and 3 or 2, { count = pulls.adds[guid] })
			end
		end

		if not p.isHealer and not p.isTank and #dmgList >= T.minGroupOutput then
			local avg = Average(Others(dmgList, p.dmg))
			if avg > 0 and p.dmg < avg * T.lowOutputPct / 100 then
				Add(list, "LOW_OUTPUT", 1, { pct = pct(p.dmg, avg) })
			end
		end

		if p.isHealer and anyDeath and #healList >= 2 then
			local avg = Average(Others(healList, p.heal))
			if avg > 0 and p.heal < avg * T.healerLowPct / 100 then
				Add(list, "HEALER_LOW", 2, { pct = pct(p.heal, avg) })
			end
		end

		table.sort(list, function(a, b) return a.sev > b.sev end)
		f.findings[guid] = list
		if list[1] and list[1].sev > worstSev then
			worstSev = list[1].sev
			f.worst = guid
		end
	end
end
