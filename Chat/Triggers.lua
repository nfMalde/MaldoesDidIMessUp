-- Did I messed up? -- Triggers: reads questions from chat and answers them
--
-- Understood (English and German, case insensitive, punctuation ignored):
--   Did I mess up?            Hab ich's verbockt?  / War ich das?
--   Did <Name> mess up?       Hat <Name> verbockt? / War <Name> schuld?
--   Did #3 mess up?           Hat #3 verbockt?
--   Who messed up?            Wer hat's verbockt?
--   !messedup [help|options|list|last]   (also !verbockt)
-- in say, group chat and whispers (whispers are answered by whisper).
local _, ns = ...

local Triggers = {}
ns.Triggers = Triggers

-- Patterns are matched against the lowercased text with a trailing space so
-- that %f[%A] works at the end. Order matters: self and group before target.
-- Both languages are always understood; the third field is the language the
-- answer is given in.
local PATTERNS = {
	-- English
	{ "%f[%a]did i mess[ed]* ?up%f[%A]",              "self",   "enUS" },
	{ "%f[%a]did i screw[ed]* ?up%f[%A]",             "self",   "enUS" },
	{ "%f[%a]was that my fault%f[%A]",                "self",   "enUS" },
	{ "%f[%a]did we mess[ed]* ?up%f[%A]",             "group",  "enUS" },
	{ "%f[%a]who mess[ed]* ?up%f[%A]",                "group",  "enUS" },
	{ "%f[%a]who'?s fault was that%f[%A]",            "group",  "enUS" },
	{ "%f[%a]did (.-) mess[ed]* ?up%f[%A]",           "target", "enUS" },
	-- German, without a verb
	{ "%f[%a]war ich das%f[%A]",                      "self",   "deDE" },
	{ "%f[%a]war das mein fehler%f[%A]",              "self",   "deDE" },
	{ "%f[%a]war ich schuld%f[%A]",                   "self",   "deDE" },
	{ "%f[%a]bin ich schuld%f[%A]",                   "self",   "deDE" },
	{ "%f[%a]wer war schuld%f[%A]",                   "group",  "deDE" },
}

-- German with a verb: verbockt, vermasselt, versaut, verkackt. Self and group
-- forms go before the target form of each verb.
local GERMAN_VERBS = { "verbockt", "vermasselt", "versaut", "verkackt" }
local GERMAN_TEMPLATES = {
	{ "%f[%a]habe? ich'?s? VERB%f[%A]",   "self" },
	{ "%f[%a]habe? ich es VERB%f[%A]",    "self" },
	{ "%f[%a]habe? ich das VERB%f[%A]",   "self" },
	{ "%f[%a]habe? ich was VERB%f[%A]",   "self" },
	{ "%f[%a]haben wir'?s? VERB%f[%A]",   "group" },
	{ "%f[%a]wer hat'?s? VERB%f[%A]",     "group" },
	{ "%f[%a]wer hat es VERB%f[%A]",      "group" },
	{ "%f[%a]wer hat das VERB%f[%A]",     "group" },
	{ "%f[%a]hat (.-) VERB%f[%A]",        "target" },
}
for _, verb in ipairs(GERMAN_VERBS) do
	for _, template in ipairs(GERMAN_TEMPLATES) do
		PATTERNS[#PATTERNS + 1] = { (template[1]:gsub("VERB", verb)), template[2], "deDE" }
	end
end
-- Target forms without a verb come last, after every self form
PATTERNS[#PATTERNS + 1] = { "%f[%a]war (.-) schuld%f[%A]", "target", "deDE" }
PATTERNS[#PATTERNS + 1] = { "%f[%a]ist (.-) schuld%f[%A]", "target", "deDE" }

local SELF_WORDS = { i = true, me = true, ich = true, myself = true }

-- Words that never appear in a name but do appear in the addon's own verdicts
-- ("Bob did not mess up against Herod"), so a capture with one of them is no question.
local BAD_TARGET_WORDS = { ["not"] = true, nicht = true, gegen = true, against = true, never = true, nie = true, vs = true }

local function CleanTarget(name)
	name = ns.Trim(name or "")
	name = name:gsub("%s+es$", ""):gsub("%s+das$", ""):gsub("%s+was$", ""):gsub("'s$", "")
	name = name:gsub("^the ", ""):gsub("^der ", ""):gsub("^die ", ""):gsub("^das ", "")
	return ns.Trim(name)
end

local function SaneTarget(name)
	if #name > 40 then return false end
	local words = 0
	for word in name:gmatch("%S+") do
		words = words + 1
		if BAD_TARGET_WORDS[word] then return false end
	end
	return words >= 1 and words <= 3
end

-- Lines the addon itself writes to chat quote the questions ('Did I mess up?')
-- or carry !messedup in the middle of the text. They are never questions.
local function LooksLikeAddonOutput(lower)
	if lower:find("'did ", 1, true) or lower:find("'hab ", 1, true) or lower:find("'hat ", 1, true) or lower:find("'wer ", 1, true) then
		return true
	end
	if lower:find("maldö's did i messed up", 1, true) then return true end
	-- lines carrying the addon's own chat prefix (configured or the default)
	if lower:match("^%s*%[dimu%]") then return true end
	local prefix = ns.db and ns.db.chatPrefix
	if type(prefix) == "string" and prefix ~= "" and lower:sub(1, #prefix) == prefix:lower() then return true end
	local bang = lower:find("!messedup", 1, true) or lower:find("!verbockt", 1, true)
	if bang and bang > 1 and not lower:match("^%s*!") then return true end
	return false
end

-- "!messedup why" and friends ask for the detailed data sheet; the value is
-- the language of the word (false = either language)
local DETAIL_WORDS = { why = "enUS", more = "enUS", details = false, detail = false, warum = "deDE", wieso = "deDE", mehr = "deDE" }
local COMMAND_WORDS = { messedup = "enUS", verbockt = "deDE", vermasselt = "deDE", dimu = false }

-- Returns { kind = "cmd"|"self"|"group"|"target"|"details", arg = string,
-- lang = "enUS"|"deDE"|nil, natural = bool } or nil. lang is the language the
-- question was asked in; nil means "use the owner's language".
function Triggers.Parse(text)
	if type(text) ~= "string" then return nil end
	local cmd, arg, rest = text:match("^%s*!(%a+)%s*(%a*)%s*(.-)%s*$")
	if cmd then
		cmd = cmd:lower()
		local cmdLang = COMMAND_WORDS[cmd]
		if cmdLang ~= nil then
			arg = (arg or ""):lower()
			local lang = cmdLang or nil
			if DETAIL_WORDS[arg] ~= nil then
				return { kind = "details", arg = ns.Trim(rest or ""), lang = DETAIL_WORDS[arg] or lang }
			end
			return { kind = "cmd", arg = arg, lang = lang }
		end
	end
	local lower = text:lower()
	if LooksLikeAddonOutput(lower) then return nil end
	local t = lower:gsub("[%?%!%.,;:]", " "):gsub("%s+", " ")
	t = ns.Trim(t)
	-- A bare "why?" right after an answer asks for the details of that answer
	if DETAIL_WORDS[t] ~= nil then
		return { kind = "details", arg = "", natural = true, lang = DETAIL_WORDS[t] or nil }
	end
	t = t .. " "
	for _, entry in ipairs(PATTERNS) do
		local capture = t:match(entry[1])
		if capture then
			local lang = entry[3]
			if entry[2] == "target" then
				local name = CleanTarget(capture)
				if name == "" then return nil end
				if SELF_WORDS[name] then return { kind = "self", lang = lang } end
				if name == "we" or name == "wir" then return { kind = "group", lang = lang } end
				if not SaneTarget(name) then return nil end
				return { kind = "target", arg = name, lang = lang }
			end
			return { kind = entry[2], lang = lang }
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Resolving players inside the last fight
---------------------------------------------------------------------------
local function FindInFight(f, query)
	if not f or not query then return nil end
	local q = ns.Trim(query)
	local idx = q:match("^#(%d+)$")
	if idx then
		local guid = f.order and f.order[tonumber(idx)]
		return guid and f.players[guid] or nil, "index"
	end
	q = ns.NormalizeName(q)
	if not q then return nil end
	local hit
	for _, p in pairs(f.players or {}) do
		local full = ns.NormalizeName(p.name) or ""
		local short = ns.NormalizeName(p.short) or ""
		if full == q or short == q then return p end
		if full:sub(1, #q) == q or short:sub(1, #q) == q then
			if hit and hit ~= p then return nil, "ambiguous" end
			hit = p
		end
	end
	return hit
end
Triggers.FindInFight = FindInFight

---------------------------------------------------------------------------
-- Answering
---------------------------------------------------------------------------
local function Command(arg, ctx)
	local L = ns.L
	local f = ns.lastFight
	if arg == "options" or arg == "optionen" or arg == "rules" or arg == "regeln" then
		return ns.Output.Respond(ctx, ns.Fmt(L.CHAT_OPTIONS, {
			global = ns.db.cooldownGlobal, requester = ns.db.cooldownRequester,
			third = ns.db.cooldownThirdParty, target = ns.db.cooldownTarget,
		}))
	elseif arg == "list" or arg == "liste" then
		if not f then return ns.Output.Respond(ctx, ns.Text("NO_FIGHT")) end
		return ns.Output.Respond(ctx, ns.Fmt(L.CHAT_LIST, { list = ns.Verdict.NumberList(f) }))
	elseif arg == "last" or arg == "letzter" then
		if not f then return ns.Output.Respond(ctx, ns.Text("NO_FIGHT")) end
		return ns.Output.Respond(ctx, ns.Verdict.Summary(f))
	elseif arg == "users" or arg == "peers" or arg == "active" or arg == "aktiv" or arg == "wer" then
		local names, count, size = ns.Comm.PeerList()
		return ns.Output.Respond(ctx, ns.Fmt(L.CHAT_USERS, { list = table.concat(names, ", "), count = count, size = size }))
	elseif arg == "run" or arg == "bilanz" or arg == "scoreboard" or arg == "score" then
		local run = ns.Runs.ForReport()
		if not run then return ns.Output.Respond(ctx, ns.Text("RUN_NONE")) end
		return ns.Output.Respond(ctx, ns.Verdict.RunSummary(run))
	end
	return ns.Output.Respond(ctx, L.CHAT_HELP)
end

-- Who got an answer about whom, so that a following "why?" can refer to it.
-- One follow-up per answer, within FOLLOWUP_WINDOW seconds.
local lastAnswered = {}   -- requesterNorm -> { guid, fightID, t }
local FOLLOWUP_WINDOW = 90

local function FollowUpTarget(f, requesterNorm)
	local last = lastAnswered[requesterNorm]
	if not last or not f or last.fightID ~= f.id then return nil end
	if GetTime() - last.t > FOLLOWUP_WINDOW then return nil end
	return f.players[last.guid]
end

-- Local answers (slash commands, solo play, lockdown) cost nothing and use no
-- cooldowns; only answers that go to the group chat do.
-- Whispered answers are private: they use the per-asker and third-party
-- cooldowns, but not the global one (that keeps the group chat calm) and not
-- the per-person one (that protects against a public pillory).
local function AnswerImpl(req, ctx)
	local L = ns.L
	local db = ns.db
	local f = ns.lastFight
	local public = ctx.chatType ~= "LOCAL"
	local whisper = ctx.chatType == "WHISPER"
	local followUp = nil
	if req.kind == "details" and (not req.arg or req.arg == "") then
		followUp = FollowUpTarget(f, ctx.requesterNorm)
	end
	-- a bare "why?" without a recent answer is just chat
	if req.natural and not followUp then return end

	-- In chat lockdown (instances) nothing can be posted: answer the owner
	-- locally, ignore everybody else, and consume no cooldowns.
	if public and ns.Comm.InLockdown() then
		if not ctx.isSelf then return end
		ns.Output.Local(L.LOCKDOWN_LOCAL)
		ctx = ns.Merge(ctx, { chatType = "LOCAL", quiet = true })
		public = false
	end

	if req.kind == "cmd" then
		if whisper then
			if not ns.Cooldowns.Check("whispercmd", ctx.requesterNorm, db.cooldownGlobal) then return end
			ns.Cooldowns.Stamp("whispercmd", ctx.requesterNorm)
		elseif public then
			if not ns.Cooldowns.Check("global", "", db.cooldownGlobal) then return end
			ns.Cooldowns.Stamp("global", "")
		end
		return Command(req.arg, ctx)
	end

	-- A blocked question is never dropped silently: the owner reads why in the
	-- chat frame, another asker gets a whisper (one per asker per 20 s).
	local function Notice(key, vars)
		local text = ns.Text(key, vars)
		if ctx.isSelf then
			ns.Output.Local(text)
			return
		end
		if not db.replyWhenThrottled then return end
		if not ns.Cooldowns.Check("notice", ctx.requesterNorm, 20) then return end
		ns.Cooldowns.Stamp("notice", ctx.requesterNorm)
		ns.Output.Whisper(ctx.requester, text)
	end

	-- The one follow-up per answer was paid for by the answer: no cooldowns.
	if public and not followUp then
		local ok, remaining = true, 0
		if not whisper then ok, remaining = ns.Cooldowns.Check("global", "", db.cooldownGlobal) end
		if ok then ok, remaining = ns.Cooldowns.Check("req", ctx.requesterNorm, db.cooldownRequester) end
		if not ok then
			Notice("THROTTLED",{ secs = remaining })
			return
		end
	end

	local function Stamp()
		if not public then return end
		if not whisper then ns.Cooldowns.Stamp("global", "") end
		ns.Cooldowns.Stamp("req", ctx.requesterNorm)
	end

	if not f then
		Stamp()
		return ns.Output.Respond(ctx, ns.Text("NO_FIGHT"))
	end

	local optedOut = function(p) return ns.Comm.IsOptedOut(ns.NormalizeName(p.name)) end

	if req.kind == "details" then
		local p, why
		if followUp then
			p = followUp
		elseif req.arg and req.arg ~= "" then
			p, why = FindInFight(f, req.arg)
			if not p then
				Stamp()
				return ns.Output.Respond(ctx, ns.Text("UNKNOWN_PLAYER",{ name = req.arg }))
			end
		else
			p = FindInFight(f, ctx.requester)
			if not p and ctx.isSelf then p = f.players[ns.playerGUID] end
			if not p then
				Stamp()
				return ns.Output.Respond(ctx, ns.Text("NO_DATA_PLAYER",{ name = ctx.requester }))
			end
		end
		local aboutSelf = ns.NormalizeName(p.name) == ctx.requesterNorm
		if public and not aboutSelf then
			if not followUp then
				-- a fresh question about somebody else: the full third-party policy
				if not db.allowThirdParty then
					Stamp()
					return ns.Output.Respond(ctx, ns.Text("THIRD_PARTY_OFF"))
				end
				local okThird, remThird = ns.Cooldowns.Check("third", ctx.requesterNorm, db.cooldownThirdParty)
				if not okThird then
					Notice("THROTTLED_THIRD",{ secs = remThird })
					return
				end
				if not whisper then
					local okTarget, remTarget = ns.Cooldowns.Check("target", ns.NormalizeName(p.name), db.cooldownTarget)
					if not okTarget then
						Stamp()
						return ns.Output.Respond(ctx, ns.Text("TARGET_COOLDOWN",{ name = p.short, secs = remTarget }))
					end
					ns.Cooldowns.Stamp("target", ns.NormalizeName(p.name))
				end
				ns.Cooldowns.Stamp("third", ctx.requesterNorm)
			end
			if optedOut(p) then
				Stamp()
				return ns.Output.Respond(ctx, ns.Text("OPTED_OUT",{ name = p.short }))
			end
		end
		lastAnswered[ctx.requesterNorm] = nil
		Stamp()
		return ns.Output.Respond(ctx, ns.Verdict.Details(f, p))
	end

	if req.kind == "group" then
		if not db.allowThirdParty and ctx.chatType ~= "LOCAL" then
			Stamp()
			return ns.Output.Respond(ctx, ns.Text("THIRD_PARTY_OFF"))
		end
		local okThird, remThird = ns.Cooldowns.Check("third", ctx.requesterNorm, db.cooldownThirdParty)
		if not okThird and ctx.chatType ~= "LOCAL" then
			Notice("THROTTLED_THIRD",{ secs = remThird })
			return
		end
		local lines, worst = ns.Verdict.ForGroup(f, optedOut)
		if worst and ctx.chatType ~= "LOCAL" and not whisper then
			local okTarget = ns.Cooldowns.Check("target", ns.NormalizeName(worst.name), db.cooldownTarget)
			if not okTarget then return end
			ns.Cooldowns.Stamp("target", ns.NormalizeName(worst.name))
		end
		Stamp()
		ns.Cooldowns.Stamp("third", ctx.requesterNorm)
		return ns.Output.Respond(ctx, lines)
	end

	-- self or target
	local p, why
	if req.kind == "self" then
		p = FindInFight(f, ctx.requester)
		if not p and ctx.isSelf then p = f.players[ns.playerGUID] end
	else
		p, why = FindInFight(f, req.arg)
	end

	local isAboutSelf = p and ns.NormalizeName(p.name) == ctx.requesterNorm

	if req.kind == "target" and not isAboutSelf then
		if not db.allowThirdParty and ctx.chatType ~= "LOCAL" then
			Stamp()
			return ns.Output.Respond(ctx, ns.Text("THIRD_PARTY_OFF"))
		end
		if not p then
			Stamp()
			return ns.Output.Respond(ctx, ns.Text("UNKNOWN_PLAYER", { name = req.arg }))
		end
		if ctx.chatType ~= "LOCAL" then
			local okThird, remThird = ns.Cooldowns.Check("third", ctx.requesterNorm, db.cooldownThirdParty)
			if not okThird then
				Notice("THROTTLED_THIRD",{ secs = remThird })
				return
			end
			if optedOut(p) then
				Stamp()
				ns.Cooldowns.Stamp("third", ctx.requesterNorm)
				return ns.Output.Respond(ctx, ns.Text("OPTED_OUT",{ name = p.short }))
			end
			if not whisper then
				local okTarget, rem = ns.Cooldowns.Check("target", ns.NormalizeName(p.name), db.cooldownTarget)
				if not okTarget then
					Stamp()
					return ns.Output.Respond(ctx, ns.Text("TARGET_COOLDOWN",{ name = p.short, secs = rem }))
				end
				ns.Cooldowns.Stamp("target", ns.NormalizeName(p.name))
			end
			ns.Cooldowns.Stamp("third", ctx.requesterNorm)
		end
	end

	if not p then
		Stamp()
		return ns.Output.Respond(ctx, ns.Text("NO_DATA_PLAYER",{ name = req.kind == "self" and ctx.requester or req.arg }))
	end

	Stamp()
	lastAnswered[ctx.requesterNorm] = { guid = p.guid, fightID = f.id, t = GetTime(), lang = req.lang }
	return ns.Output.Respond(ctx, ns.Verdict.ForPlayer(f, p))
end

-- The answer is given in the language of the question. A follow-up without a
-- language of its own ("details?") takes the language of the answer it refers to.
function Triggers.Answer(req, ctx)
	local lang = req.lang
	if not lang and req.kind == "details" and (not req.arg or req.arg == "") then
		local last = lastAnswered[ctx.requesterNorm]
		if last then lang = last.lang end
	end
	if lang then
		return ns.WithLocale(lang, AnswerImpl, req, ctx)
	end
	return AnswerImpl(req, ctx)
end

---------------------------------------------------------------------------
-- Chat events
---------------------------------------------------------------------------
-- The same question seen by every addon in the group gets the same key, so
-- the instances can agree on who answers it (see Comm.Claim).
function Triggers.ClaimKey(text, senderNorm)
	return (senderNorm or "?") .. "|" .. ns.Trim(text:lower()):sub(1, 60)
end

function Triggers.Handle(text, sender, chatType, guid)
	if not ns.db.enabled or ns.InPvP() then return end
	local req = Triggers.Parse(text)
	if not req then return end

	local senderNorm = ns.NormalizeName(sender)
	if not senderNorm then return end
	local isSelf = ns.IsSelfSender(sender, guid)
	local inGroup = IsInGroup()
	ns.Debug(("chat %s from %s%s: %s %s"):format(chatType, sender, isSelf and " (me)" or "", req.kind, req.arg or ""))

	if inGroup then
		if not ns.Comm.IsSpeaker() then
			if isSelf then
				-- someone else's addon answers in chat; still show it to me locally
				ns.Output.Local(ns.Fmt(ns.L.NOT_SPEAKER, { name = ns.Comm.Speaker() or "?" }))
				Triggers.Answer(req, { chatType = "LOCAL", requester = sender, requesterNorm = senderNorm, isSelf = true })
			else
				ns.Debug("ignored: not the speaker")
			end
			return
		end
	elseif not isSelf then
		ns.Debug("ignored: not in a group and not my own question")
		return
	end

	local ctx = {
		chatType = (inGroup and ns.db.answerInGroup) and chatType or "LOCAL",
		requester = sender,
		requesterNorm = senderNorm,
		isSelf = isSelf,
		hw = false,
	}
	if ctx.chatType == "LOCAL" and not isSelf then return end
	if ctx.chatType == "LOCAL" then
		Triggers.Answer(req, ctx)
		return
	end
	-- In a group: claim the answer first, so that two instances that both
	-- believe they are the speaker never post twice.
	ns.Comm.Claim(Triggers.ClaimKey(text, senderNorm), function()
		Triggers.Answer(req, ctx)
	end)
end

---------------------------------------------------------------------------
-- Whispers: one to one, so no speaker election and no claim. Somebody the
-- addon knows (current group or a recorded fight) gets the real answer by
-- whisper; a stranger gets a joke, at most once per STRANGER_COOLDOWN.
---------------------------------------------------------------------------
local STRANGER_COOLDOWN = 120   -- per stranger

-- Names lose the realm when normalized, so a "Bob" from another realm would
-- look like our Bob. The sender GUID decides whenever the event carries one.
function Triggers.KnowsSender(senderNorm, guid)
	if IsInGroup() then
		local roster = ns.Roster.Snapshot()
		if guid then
			if roster.byGUID[guid] then return true end
		elseif roster.byName[senderNorm] then
			return true
		end
	end
	for _, f in ipairs((ns.cdb and ns.cdb.fights) or {}) do
		if guid then
			if f.players and f.players[guid] then return true end
		else
			for _, p in pairs(f.players or {}) do
				if ns.NormalizeName(p.name) == senderNorm or ns.NormalizeName(p.short) == senderNorm then return true end
			end
		end
	end
	return false
end

function Triggers.HandleWhisper(text, sender, guid)
	local db = ns.db
	if not db.enabled or not db.answerWhispers or ns.InPvP() then return end
	local req = Triggers.Parse(text)
	if not req then return end
	local senderNorm = ns.NormalizeName(sender)
	if not senderNorm then return end
	local isSelf = ns.IsSelfSender(sender, guid)
	ns.Debug(("whisper from %s%s: %s %s"):format(sender, isSelf and " (me)" or "", req.kind, req.arg or ""))

	if isSelf then
		Triggers.Answer(req, { chatType = "LOCAL", requester = sender, requesterNorm = senderNorm, isSelf = true })
		return
	end
	if not Triggers.KnowsSender(senderNorm, guid) then
		-- a bare "why?" from a stranger is just chat
		if req.natural then return end
		-- per person only: one stranger never blocks another; the GUID keeps two
		-- namesakes from different realms apart
		local key = guid or senderNorm
		if not ns.Cooldowns.Check("stranger", key, STRANGER_COOLDOWN) then
			ns.Debug("ignored: stranger already answered")
			return
		end
		ns.Cooldowns.Stamp("stranger", key)
		ns.WithLocale(req.lang, function()
			ns.Output.Whisper(sender, ns.Text("STRANGER", { name = sender:match("^[^%-%s]+") or sender }))
		end)
		return
	end
	Triggers.Answer(req, { chatType = "WHISPER", requester = sender, requesterNorm = senderNorm, isSelf = false, hw = false })
end

---------------------------------------------------------------------------
-- The wipe offer: after a wipe the speaker asks the group whether they want
-- to know who messed up; the first "yes" from the group gets the answer.
---------------------------------------------------------------------------
local YES_WORDS = {
	ja = true, jo = true, jup = true, jap = true, japp = true, jep = true, jepp = true, klar = true, los = true,
	["ja bitte"] = true, ["sag schon"] = true, ["na los"] = true, wer = true, ["wer denn"] = true,
	yes = true, yep = true, yup = true, y = true, sure = true, go = true, ["yes please"] = true,
	["tell us"] = true, ["do it"] = true, who = true, ["who then"] = true,
}
local OFFER_WINDOW = 90
local pendingOffer = nil   -- { kind = "wipe"|"run", id, expires, lang }

-- The speaker offers something to the group; the first yes-word gets it.
-- opts.claim: claim key shared by every addon in the group (default kind:id);
-- opts.posted: called once the offer is in the chat.
local function OpenOffer(kind, id, textKey, cooldownKind, cooldownSecs, opts)
	opts = opts or {}
	if not IsInGroup() or ns.Comm.InLockdown() or ns.InPvP() then return end
	if not ns.Comm.IsSpeaker() then return end
	if cooldownKind and not ns.Cooldowns.Check(cooldownKind, "", cooldownSecs) then return end
	ns.Comm.Claim(opts.claim or (kind .. ":" .. tostring(id)), function()
		if ns.Comm.InLockdown() or not IsInGroup() then return end
		if ns.Output.Group(ns.Text(textKey), "GROUP", false) then
			if cooldownKind then ns.Cooldowns.Stamp(cooldownKind, "") end
			pendingOffer = { kind = kind, id = id, expires = GetTime() + OFFER_WINDOW, lang = ns.LocaleCode() }
			if opts.posted then opts.posted() end
		end
	end)
end

local function OfferWipeVerdict(f)
	if not ns.db.wipeOffer or f.noMeter then return end
	if not ns.Verdict.IsWipe(f) then return end
	OpenOffer("wipe", f.id, "WIPE_OFFER", "wipeoffer", ns.db.wipeOfferCooldown)
end

-- The scoreboard offer, once per run: right after the last boss when the
-- group is out of combat and the chat is free, otherwise on leaving the instance.
local RUN_OFFER_DELAY = 5      -- after the kill: loot first
local RUN_OFFER_RETRY = 5
local RUN_OFFER_TRIES = 60     -- five minutes of waiting inside the instance

local function GroupBusy()
	if ns.PlainBool(UnitAffectingCombat("player"), false) then return true end
	for _, e in ipairs(ns.Roster.Snapshot().list) do
		if not e.isPlayer and ns.PlainBool(UnitAffectingCombat(e.unit), false) then return true end
	end
	return false
end

local function OfferRun(run)
	if not ns.db.runOffer or not run or run.offered or (run.fights or 0) == 0 then return end
	-- every addon in the group names the same instance, so the claim dedupes
	OpenOffer("run", run.id, "RUN_OFFER", nil, nil, {
		claim = "run:" .. tostring(run.instanceID or run.name),
		posted = function() run.offered = true end,
	})
end

local waitingRun = nil

local function TryRunOffer(run, tries)
	if waitingRun ~= run or run.offered or ns.Runs.Current() ~= run then return end
	if IsInGroup() and not GroupBusy() and not ns.Comm.InLockdown() then
		waitingRun = nil
		OfferRun(run)
		return
	end
	if tries > 0 then
		ns.After(RUN_OFFER_RETRY, function() TryRunOffer(run, tries - 1) end)
	else
		waitingRun = nil
		ns.Debug("run offer: chat stayed locked, offering outside")
	end
end

ns.On("RUN_COMPLETE", function(run)
	ns.Output.Local(ns.Text("RUN_LAST_BOSS"))
	if not ns.db.runOffer or not IsInGroup() then return end
	waitingRun = run
	ns.After(RUN_OFFER_DELAY, function() TryRunOffer(run, RUN_OFFER_TRIES) end)
end)

-- The chat lock lifting inside the instance is the best moment
ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
	local run = waitingRun
	if run then ns.After(1, function() TryRunOffer(run, 0) end) end
end)

-- Leaving the instance: offer the scoreboard if that has not happened inside
ns.On("RUN_ENDED", function(run)
	waitingRun = nil
	if not run or run.offered then return end
	ns.After(3, function()
		local last = ns.Runs.Last()
		if last and last.id == run.id then OfferRun(last) end
	end)
end)

local function AnswerOffer(offer, chatType)
	if offer.kind == "wipe" then
		local f = ns.lastFight
		if not f or f.id ~= offer.id then return end
		local optedOut = function(p) return ns.Comm.IsOptedOut(ns.NormalizeName(p.name)) end
		local lines, worst = ns.Verdict.WipeAnswer(f, optedOut)
		if ns.Output.Group(lines, chatType, false) then
			ns.Cooldowns.Stamp("global", "")
			if worst then ns.Cooldowns.Stamp("target", ns.NormalizeName(worst.name)) end
		end
	elseif offer.kind == "run" then
		local run = ns.Runs.ByID(offer.id)
		if not run then return end
		if ns.Output.Group(ns.Verdict.RunSummary(run), chatType, false) then
			ns.Cooldowns.Stamp("global", "")
		end
	end
end

-- Returns true when the line was a reply to an open offer
function Triggers.HandleOfferReply(text, sender, chatType)
	if not pendingOffer then return false end
	if GetTime() > pendingOffer.expires then
		pendingOffer = nil
		return false
	end
	local t = ns.Trim((text:lower():gsub("[%?%!%.,;:]", " "):gsub("%s+", " ")))
	if not YES_WORDS[t] then return false end
	if not IsInGroup() or ns.Comm.InLockdown() then return false end
	local offer = pendingOffer
	pendingOffer = nil
	ns.Comm.Claim(offer.kind .. "answer:" .. tostring(offer.id), function()
		ns.WithLocale(offer.lang, AnswerOffer, offer, chatType)
	end)
	return true
end

local CHAT_EVENTS = {
	CHAT_MSG_SAY = "SAY",
	CHAT_MSG_PARTY = "PARTY",
	CHAT_MSG_PARTY_LEADER = "PARTY",
	CHAT_MSG_RAID = "RAID",
	CHAT_MSG_RAID_LEADER = "RAID",
	CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT",
	CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT",
}

for event, chatType in pairs(CHAT_EVENTS) do
	-- payload: text, sender, language, channel, sender2, flags, zoneChannelID,
	-- channelIndex, channelBaseName, languageID, lineID, senderGUID
	ns.RegisterEvent(event, function(text, sender, _, _, _, _, _, _, _, _, _, guid)
		-- In chat lockdown (instances) text and sender arrive as secrets and
		-- cannot be parsed; we simply ignore them.
		text = ns.PlainString(text)
		sender = ns.PlainString(sender)
		guid = ns.PlainString(guid)
		if not text or not sender then
			ns.Debug(event .. ": text or sender is secret, ignored")
			return
		end
		-- Our own lines come back as chat events too; never answer ourselves.
		if ns.Output.RecentlySent(text) and ns.IsSelfSender(sender, guid) then return end
		if Triggers.HandleOfferReply(text, sender, chatType) then return end
		Triggers.Handle(text, sender, chatType, guid)
	end)
end

-- Whispers (same payload). Battle.net whispers are left alone: they carry no
-- character to answer and no GUID.
ns.RegisterEvent("CHAT_MSG_WHISPER", function(text, sender, _, _, _, _, _, _, _, _, _, guid)
	text = ns.PlainString(text)
	sender = ns.PlainString(sender)
	guid = ns.PlainString(guid)
	if not text or not sender then
		ns.Debug("CHAT_MSG_WHISPER: text or sender is secret, ignored")
		return
	end
	if ns.Output.RecentlySent(text) and ns.IsSelfSender(sender, guid) then return end
	Triggers.HandleWhisper(text, sender, guid)
end)

---------------------------------------------------------------------------
-- Automatic verdicts after a fight
---------------------------------------------------------------------------
ns.On("FIGHT_ANALYZED", function(f)
	local me = f.players and f.players[ns.playerGUID]
	if me and me.died and ns.db.autoReportSelf and not f.noMeter then
		ns.Output.Local(ns.Text("DEATH_LOCAL",{ ctx = ns.Verdict.Context(f) }))
		ns.Output.Local(ns.Verdict.ForPlayer(f, me))
	elseif f.noMeter and ns.db.debug then
		ns.Output.Local(ns.Fmt(ns.L.FIGHT_SKIPPED_NO_METER, { why = f.noMeter }))
	end

	OfferWipeVerdict(f)

	if not ns.db.autoReportDeaths or f.noMeter or not IsInGroup() then return end
	if ns.Verdict.Deaths(f) == 0 then return end
	if not ns.Comm.IsSpeaker() or ns.Comm.InLockdown() or ns.InPvP() then return end
	if math.random(100) > (ns.db.autoReportChance or 50) then return end
	if not ns.Cooldowns.Check("global", "", ns.db.cooldownGlobal) then return end

	local optedOut = function(p) return ns.Comm.IsOptedOut(ns.NormalizeName(p.name)) end
	local lines, worst = ns.Verdict.ForGroup(f, optedOut)
	if worst then
		local key = ns.NormalizeName(worst.name)
		if not ns.Cooldowns.Check("target", key, ns.db.cooldownTarget) then return end
		ns.Cooldowns.Stamp("target", key)
	end
	if ns.Output.Group(lines, "GROUP", false) then
		ns.Cooldowns.Stamp("global", "")
	end
end)
