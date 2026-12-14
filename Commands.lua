-- Did I messed up? -- Slash commands: /dimu, /didimessup
local _, ns = ...

local function OnOff(v)
	return v and ns.L.ON or ns.L.OFF
end

local function Toggle(key, label)
	ns.db[key] = not ns.db[key]
	ns.Print(ns.Fmt(ns.L.TOGGLED, { what = label, state = OnOff(ns.db[key]) }))
end

local function LocalCtx()
	return { chatType = "LOCAL", requester = ns.playerName, requesterNorm = ns.NormalizeName(ns.playerName), isSelf = true, hw = true }
end

local function Help()
	for _, line in ipairs(ns.L.HELP) do ns.Print(line) end
end

local function Status()
	local L = ns.L
	local meterOk, why = ns.Collector.MeterState()
	local meter
	if not meterOk then
		meter = why
	elseif ns.meterSeenData then
		meter = L.METER_DATA_YES
	else
		meter = L.METER_DATA_NO
	end
	if ns.Collector.MeterUIEnabled() then meter = meter .. ", " .. L.METER_WINDOW_ON end
	local speaker = ns.Comm.Speaker()
	ns.Print(ns.Fmt(L.STATUS, {
		enabled = OnOff(ns.db.enabled),
		meter = meter,
		lockdown = OnOff(ns.Comm.InLockdown()),
		speaker = IsInGroup() and (speaker or "?") or "-",
		peers = ns.Comm.PeerCount(),
		pvp = OnOff(ns.InPvP()),
		humor = ns.db.humor,
		lang = ns.db.locale,
	}))
end

local function Fights()
	local L = ns.L
	if #ns.cdb.fights == 0 then ns.Print(L.NO_FIGHTS) return end
	for _, f in ipairs(ns.cdb.fights) do
		ns.Print(ns.Fmt(L.FIGHT_LINE, {
			id = f.id,
			time = date("%H:%M", f.time or 0),
			ctx = ns.Verdict.Context(f, true),
			secs = f.duration or 0,
			deaths = ns.Verdict.Deaths(f),
			players = ns.Verdict.PlayerCount(f),
		}))
	end
end

-- Posts a verdict to the group from a slash command (hardware event present)
local function Say(what)
	local L = ns.L
	local f = ns.lastFight
	if not f then ns.Print(ns.Text("NO_FIGHT")) return end
	local lines
	if what == "who" or what == "wer" then
		lines = ns.Verdict.ForGroup(f, function(p) return ns.Comm.IsOptedOut(ns.NormalizeName(p.name)) end)
	else
		local me = f.players[ns.playerGUID]
		if not me then ns.Print(ns.Text("NO_DATA_PLAYER",{ name = ns.playerShort })) return end
		lines = ns.Verdict.ForPlayer(f, me)
	end
	local ok, why, channel = ns.Output.Group(lines, "GROUP", true)
	if ok then
		ns.Print(ns.Fmt(L.POSTED, { channel = channel }))
	else
		ns.Print(ns.Fmt(L.NOT_POSTED, { why = why }))
		ns.Output.Local(lines)
	end
end

local function Handler(msg)
	local L = ns.L
	msg = ns.Trim(msg or "")
	local cmd, rest = msg:match("^(%S+)%s*(.-)$")
	cmd = (cmd or ""):lower()
	rest = rest or ""

	if cmd == "" or cmd == "help" or cmd == "hilfe" then
		Help()
	elseif cmd == "me" or cmd == "ich" then
		ns.Triggers.Answer({ kind = "self" }, LocalCtx())
	elseif cmd == "who" or cmd == "wer" then
		ns.Triggers.Answer({ kind = "group" }, LocalCtx())
	elseif cmd == "why" or cmd == "details" or cmd == "warum" then
		ns.Triggers.Answer({ kind = "details", arg = rest }, LocalCtx())
	elseif cmd == "run" or cmd == "bilanz" then
		local run = ns.Runs.ForReport()
		if run then ns.Output.Local(ns.Verdict.RunSummary(run)) else ns.Print(ns.Text("RUN_NONE")) end
	elseif cmd == "runoffer" then
		Toggle("runOffer", L.S_RUN_OFFER)
	elseif cmd == "prefix" then
		local value = ns.Trim(rest)
		if value:lower() == "none" or value:lower() == "off" or value:lower() == "aus" then value = "" end
		if value ~= "" or rest ~= "" then ns.db.chatPrefix = value:sub(1, 24) end
		ns.Print(ns.Fmt(L.PREFIX_SET, { prefix = ns.db.chatPrefix ~= "" and ns.db.chatPrefix or L.PREFIX_NONE }))
	elseif cmd == "say" or cmd == "post" then
		Say(rest:lower())
	elseif cmd == "last" or cmd == "letzter" then
		if ns.lastFight then ns.Print(ns.Verdict.Summary(ns.lastFight)) else ns.Print(ns.Text("NO_FIGHT")) end
	elseif cmd == "fights" or cmd == "kaempfe" or cmd == "kämpfe" then
		Fights()
	elseif cmd == "list" or cmd == "liste" then
		if ns.lastFight then
			ns.Print(ns.Fmt(L.CHAT_LIST, { list = ns.Verdict.NumberList(ns.lastFight) }))
		else
			local roster = ns.Roster.Snapshot()
			local parts = {}
			for i, e in ipairs(roster.list) do parts[#parts + 1] = i .. " " .. e.short end
			ns.Print(ns.Fmt(L.CHAT_LIST, { list = table.concat(parts, ", ") }))
		end
	elseif cmd == "status" then
		Status()
	elseif cmd == "errors" or cmd == "fehler" then
		if #ns.errors == 0 then
			ns.Print(L.ERRORS_NONE)
		else
			for _, e in ipairs(ns.errors) do
				ns.Print(("%s %s: %s"):format(e.time, e.context, e.message))
			end
		end
	elseif cmd == "peers" or cmd == "users" then
		local names, count, size = ns.Comm.PeerList()
		ns.Print(ns.Fmt(L.CHAT_USERS, { list = table.concat(names, ", "), count = count, size = size }))
	elseif cmd == "meter" then
		local ok, why = ns.Collector.EnableMeter()
		if ok then ns.Print(L.METER_ON)
		elseif why == "unavailable" then ns.Print(L.METER_UNAVAILABLE)
		else ns.Print(L.METER_OFF) end
	elseif cmd == "toggle" or cmd == "enable" or cmd == "disable" then
		if cmd == "enable" then ns.db.enabled = false elseif cmd == "disable" then ns.db.enabled = true end
		Toggle("enabled", L.S_ENABLED)
	elseif cmd == "up" then
		ns.Announce.Post()
	elseif cmd == "announce" or cmd == "ankündigen" then
		local arg = rest:lower()
		local modes = { join = "join", beitritt = "join", full = "full", voll = "full", ready = "ready", bereit = "ready" }
		if modes[arg] then
			ns.db.announceWhen = modes[arg]
			ns.db.announce = true
		elseif arg == "grow" or arg == "wachsen" then
			ns.db.announceGrow = not ns.db.announceGrow
		elseif arg == "" then
			ns.db.announce = not ns.db.announce
		else
			ns.Print(L.HELP[15])
			return
		end
		local whenText = { join = L.ANNOUNCE_WHEN_JOIN, full = L.ANNOUNCE_WHEN_FULL, ready = L.ANNOUNCE_WHEN_READY }
		ns.Print(ns.Fmt(L.ANNOUNCE_SET, {
			state = OnOff(ns.db.announce), when = whenText[ns.Announce.Mode()], grow = OnOff(ns.db.announceGrow),
		}))
	elseif cmd == "humor" then
		local level = rest:lower()
		if level == "serious" or level == "normal" or level == "snarky" then
			ns.db.humor = level
			ns.Print(ns.Fmt(L.HUMOR_SET, { level = level }))
		else
			ns.Print(L.HELP[17])
		end
	elseif cmd == "lang" or cmd == "sprache" then
		local lang = rest
		if lang == "auto" or lang == "enUS" or lang == "deDE" or lang == "en" or lang == "de" then
			if lang == "en" then lang = "enUS" elseif lang == "de" then lang = "deDE" end
			ns.db.locale = lang
			ns.SetupLocale()
			ns.Print(ns.Fmt(ns.L.LANG_SET, { lang = lang }))
		else
			ns.Print(L.HELP[18])
		end
	elseif cmd == "cd" then
		local a, b, c, d = rest:match("^(%d+)%s*(%d*)%s*(%d*)%s*(%d*)")
		if a then
			ns.db.cooldownGlobal = tonumber(a)
			if b ~= "" then ns.db.cooldownRequester = tonumber(b) end
			if c ~= "" then ns.db.cooldownThirdParty = tonumber(c) end
			if d ~= "" then ns.db.cooldownTarget = tonumber(d) end
		end
		ns.Print(ns.Fmt(L.COOLDOWNS_SET, {
			global = ns.db.cooldownGlobal, requester = ns.db.cooldownRequester,
			third = ns.db.cooldownThirdParty, target = ns.db.cooldownTarget,
		}))
	elseif cmd == "optout" then
		Toggle("optOut", L.S_OPTOUT)
		ns.Comm.BroadcastOptOut()
	elseif cmd == "whisper" or cmd == "whispers" or cmd == "flüstern" or cmd == "fluestern" then
		Toggle("answerWhispers", L.S_WHISPERS)
	elseif cmd == "others" or cmd == "andere" then
		Toggle("allowThirdParty", L.S_THIRD)
	elseif cmd == "auto" then
		Toggle("autoReportDeaths", L.S_AUTO)
	elseif cmd == "wipe" then
		local secs = tonumber(rest)
		if secs then
			ns.db.wipeOfferCooldown = math.max(0, math.floor(secs))
			ns.db.wipeOffer = ns.db.wipeOfferCooldown > 0
		else
			Toggle("wipeOffer", L.S_WIPE_OFFER)
		end
		ns.Print(ns.Fmt(L.WIPE_SET, { state = OnOff(ns.db.wipeOffer), secs = ns.db.wipeOfferCooldown }))
	elseif cmd == "spells" or cmd == "zauber" then
		Toggle("printSpells", "printSpells")
		if ns.db.printSpells then ns.Print(L.SPELLS_ON) end
	elseif cmd == "options" or cmd == "config" or cmd == "optionen" then
		if not ns.OpenSettings() then Help() end
	elseif cmd == "clear" then
		ns.cdb.fights = {}
		ns.lastFight = nil
		ns.Print(L.FIGHTS_CLEARED)
	elseif cmd == "debug" then
		Toggle("debug", "debug")
	else
		-- "/dimu Maldös" or "/dimu #2": local verdict about a group member
		local f = ns.lastFight
		if f and ns.Triggers.FindInFight(f, msg) then
			ns.Triggers.Answer({ kind = "target", arg = msg }, LocalCtx())
		else
			ns.Print(L.UNKNOWN_COMMAND)
		end
	end
end

SLASH_MALDOESDIMU1 = "/dimu"
SLASH_MALDOESDIMU2 = "/didimessup"
SlashCmdList["MALDOESDIMU"] = Handler
