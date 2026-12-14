local ns = __NS
local failures = 0
local chatSeen = 0

local function check(name, condition, detail)
    if condition then
        print("ok   " .. name)
    else
        failures = failures + 1
        print("FAIL " .. name .. (detail and (": " .. tostring(detail)) or ""))
    end
end

local function eq(name, got, want)
    check(name, got == want, ("got %s, want %s"):format(("%q"):format(tostring(got)), ("%q"):format(tostring(want))))
end

local function chatHas(text, from)
    for i = from or 1, #CHAT do
        if CHAT[i]:find(text, 1, true) then return true end
    end
    return false
end

-- Chat lines that are answers, not debug traces
local function answers()
    local n = 0
    for _, line in ipairs(CHAT) do
        if not line:find("[debug]", 1, true) then n = n + 1 end
    end
    return n
end

local function sentHas(text)
    for _, m in ipairs(SENT) do
        if m.text:find(text, 1, true) then return true end
    end
    return false
end

-- Errors inside event handlers are swallowed and printed as debug lines; with debug on they reach CHAT.
local function noErrors(step)
    local found
    for i = chatSeen + 1, #CHAT do
        if CHAT[i]:find("%.lua:%d+:") or CHAT[i]:find("attempt to") then found = CHAT[i] break end
    end
    chatSeen = #CHAT
    if found then
        failures = failures + 1
        print("FAIL error after " .. step .. ": " .. found)
    else
        print("ok   no errors after " .. step)
    end
end

-- A chat question in a group: the answer waits for the claim window (a timer).
local function ask(text, sender, event)
    FireEvent(event or "CHAT_MSG_PARTY", text, sender)
    RunTimers()
end

local DMT = Enum.DamageMeterType

-- Load ------------------------------------------------------------------------
FireEvent("ADDON_LOADED", "SomeOtherAddon")
check("other addon ignored", ns.db == nil)
FireEvent("ADDON_LOADED", "MaldoesDidIMessUp")
check("db created", type(ns.db) == "table" and MaldoesDidIMessUpDB == ns.db)
check("char db created", type(ns.cdb) == "table" and type(ns.cdb.fights) == "table")
eq("default cooldown", ns.db.cooldownGlobal, 10)
eq("default humor is snarky", ns.db.humor, "snarky")
eq("locale de", ns.L.ON, "an")
eq("L unknown key", ns.L.NO_SUCH_KEY, "NO_SUCH_KEY")
FireEvent("PLAYER_LOGIN")
ns.db.debug = true
eq("player name", ns.playerName, "Maldö Bloodfury")
eq("player short", ns.playerShort, "Maldö")
check("loaded line", chatHas("geladen"))
check("settings registered", #SETTINGS_REGISTERED >= 10)
check("the Maldö page is the addon's entry", SETTINGS_PANEL ~= nil and SETTINGS_MAIN ~= nil)
check("the settings list is its subcategory", SETTINGS_CATEGORY and SETTINGS_CATEGORY.parent == SETTINGS_MAIN)
check("the page carries the title", (SETTINGS_PANEL.title:GetText() or ""):find("Did I messed up?", 1, true) ~= nil)
eq("four Maldö links", #SETTINGS_PANEL.linkButtons, 4)
SETTINGS_PANEL.linkButtons[1]:Fire("OnClick")
check("a link opens the copy box", MaldoesDidIMessUpLinkDialog ~= nil and MaldoesDidIMessUpLinkDialog.url == ns.Links[1].url)
eq("the copy box is no Blizzard popup", #SHOWN_POPUPS, 0)
check("StaticPopupDialogs holds no link dialog", StaticPopupDialogs.MALDOESDIMU_LINK == nil)
SHOWN_POPUPS = {}
SETTINGS_PANEL.settingsButton:Fire("OnClick")
eq("the button opens the settings list", OPENED_CATEGORY, 7)
OPENED_CATEGORY = nil
MaldoesDidIMessUp_OnAddonCompartmentClick()
eq("the addon compartment opens the settings", OPENED_CATEGORY, 7)
check("chat help fits one message with the prefix", #ns.locales.enUS.CHAT_HELP <= 225 and #ns.locales.deDE.CHAT_HELP <= 225)
check("chat options fit one message", #ns.locales.enUS.CHAT_OPTIONS <= 200 and #ns.locales.deDE.CHAT_OPTIONS <= 200)
RunTimers()
eq("no meter dialog while the meter is on", #SHOWN_POPUPS, 0)
noErrors("login")

-- Secret helpers -----------------------------------------------------------------
eq("secret number is nil", ns.PlainNumber(SECRET), nil)
eq("secret number default", ns.PlainNumber(SECRET, 5), 5)
eq("plain number", ns.PlainNumber(3), 3)
eq("secret string is nil", ns.PlainString(SECRET), nil)
eq("normalize realm", ns.NormalizeName("Bob Smith-Realm"), "bob smith")
eq("normalize spaces", ns.NormalizeName("  Bob   Smith "), "bob smith")
eq("fmt", ns.Fmt("{name} vs {boss}", { name = "A", boss = "B" }), "A vs B")
eq("fmt missing", ns.Fmt("{name}", {}), "?")

-- Parsing ----------------------------------------------------------------------
local P = ns.Triggers.Parse
eq("parse self en", P("Did I mess up?").kind, "self")
eq("parse self en messed", P("did i messed up").kind, "self")
eq("parse self en noise", P("lol did I mess up??").kind, "self")
eq("parse target en", P("Did Bob mess up?").kind, "target")
eq("parse target en name", P("Did Bob mess up?").arg, "bob")
eq("parse target en full", P("did Bob Smith messed up").arg, "bob smith")
eq("parse index en", P("Did #2 mess up?").arg, "#2")
eq("parse group en", P("Who messed up?").kind, "group")
eq("parse group en we", P("did we mess up").kind, "group")
eq("parse self de", P("Hab ich's verbockt?").kind, "self")
eq("parse self de 2", P("habe ich das verbockt").kind, "self")
eq("parse self de 3", P("War ich das?").kind, "self")
eq("parse target de", P("Hat Bob verbockt?").arg, "bob")
eq("parse target de es", P("hat bob es verbockt").arg, "bob")
eq("parse index de", P("Hat #3 verbockt?").arg, "#3")
eq("parse group de", P("Wer hat's verbockt?").kind, "group")
eq("parse self de vermasselt", P("Hab ich's vermasselt?").kind, "self")
eq("parse self de versaut", P("hab ich das versaut").kind, "self")
eq("parse self de verkackt", P("Habe ich es verkackt?").kind, "self")
eq("parse target de vermasselt", P("Hat Bob vermasselt?").arg, "bob")
eq("parse target de verkackt", P("hat #2 verkackt").arg, "#2")
eq("parse group de vermasselt", P("Wer hat's vermasselt?").kind, "group")
eq("parse group de versaut", P("haben wir's versaut").kind, "group")
eq("parse war schuld target", P("War Bob schuld?").arg, "bob")
eq("parse verdict de vermasselt guard", P("Bob hat gegen Herod nicht vermasselt."), nil)
eq("parse cmd vermasselt", P("!vermasselt list").arg, "list")
eq("parse cmd", P("!messedup").kind, "cmd")
eq("parse cmd arg", P("!messedup list").arg, "list")
eq("parse cmd de", P("!verbockt options").arg, "options")
eq("parse details", P("!messedup why").kind, "details")
eq("parse details target", P("!messedup details #2").arg, "#2")
eq("parse details name", P("!verbockt warum Bob Smith").arg, "Bob Smith")
eq("parse natural why", P("Why?").kind, "details")
check("parse natural why is marked", P("warum").natural == true)
eq("parse why in a sentence is nothing", P("why did we wipe"), nil)
eq("parse nothing", P("hello there"), nil)
eq("parse nothing 2", P("I messed up my rotation"), nil)
eq("parse announcement is not a question", P("Bobs 'Did I messed up?' ist aktiv (2 von 3 in der Gruppe haben es)."), nil)
eq("parse full-name announcement is not a question", P("Maldö's Did I messed up? ist aktiv (1 von 3 haben es). Tippe !messedup für Infos."), nil)
for _, code in ipairs({ "enUS", "deDE" }) do
	for i, line in ipairs(ns.locales[code].ANNOUNCE) do
		local text = (line:gsub("{count}", "2"):gsub("{size}", "5"))
		eq("parse announcement " .. code .. " " .. i .. " is not a question", P(text), nil)
	end
end
eq("parse help is not a question", P("After a fight ask: 'Did I mess up?', 'Did <Name> mess up?'. !messedup list shows the numbers."), nil)
eq("parse verdict en is not a question", P("Bob did not mess up against Herod. Clean sheet."), nil)
eq("parse verdict de is not a question", P("Bob hat gegen Herod nicht verbockt. Saubere Weste."), nil)
eq("parse verdict de nobody", P("Niemand hat gegen Herod verbockt. Langweilig, aber wahr."), nil)

-- No fight yet --------------------------------------------------------------------
SlashCmdList.MALDOESDIMU("me")
check("no fight message", chatHas("Kampf"))

-- A solo fight: the player dies to avoidable damage with Shield Wall ready ----------
METER.sessions[1] = {
    [DMT.DamageDone] = { totalAmount = 5000, combatSources = {
        { sourceGUID = "Player-1", name = "Maldö Bloodfury", classFilename = "WARRIOR", totalAmount = 5000, isLocalPlayer = true, deathRecapID = 0 },
    } },
    [DMT.DamageTaken] = { totalAmount = 3000, combatSources = {
        { sourceGUID = "Player-1", name = "Maldö Bloodfury", classFilename = "WARRIOR", totalAmount = 3000, isLocalPlayer = true },
    } },
    [DMT.AvoidableDamageTaken] = { totalAmount = 1500, combatSources = {
        { sourceGUID = "Player-1", totalAmount = 1500, isLocalPlayer = true },
    } },
    [DMT.Deaths] = { totalAmount = 1, combatSources = {
        { sourceGUID = "Player-1", isLocalPlayer = true, deathRecapID = 5, deathTimeSeconds = 18 },
    } },
    [DMT.EnemyDamageTaken] = { totalAmount = 5000, combatSources = {
        { sourceCreatureID = 3975, name = "Herod", totalAmount = 5000, classification = "elite" },
    } },
}
METER.sources[1] = { [DMT.DamageTaken] = { ["Player-1"] = { combatSpells = {
    { spellID = 8989, totalAmount = 1500, isAvoidable = true, isDeadly = true, creatureName = "Herod", overkillAmount = 200 },
    { spellID = 88163, totalAmount = 1500, isAvoidable = false, isDeadly = false, creatureName = "Herod", overkillAmount = 0 },
} } } }
RECAPS[5] = { maxHealth = 3000, events = {
    { timestamp = 100, amount = 500, currentHP = 2500, spellId = 88163, spellName = "Nahkampf", sourceName = "Herod" },
    { timestamp = 104, amount = 1000, currentHP = 1500, spellId = 88163, spellName = "Nahkampf", sourceName = "Herod" },
    { timestamp = 109, amount = 1500, currentHP = 0, spellId = 8989, spellName = "Wirbelwind", sourceName = "Herod", overkill = 200 },
} }

SENT = {}
CHAT = {}
chatSeen = 0
FireEvent("PLAYER_REGEN_DISABLED")
check("fight started", ns.Collector.InFight())
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 0)
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 1)
NOW = NOW + 18
FireEvent("PLAYER_DEAD")
NOW = NOW + 1
FireEvent("PLAYER_REGEN_ENABLED")
check("fight ended", not ns.Collector.InFight())
check("nothing stored before the timers", ns.lastFight == nil)
RunAllTimers()
noErrors("solo fight")
check("fight stored", ns.lastFight ~= nil)
local f1 = ns.lastFight
eq("fight id", f1.id, 1)
eq("fight duration", f1.duration, 19)
eq("fight context", ns.Verdict.Context(f1), "Herod")
local me1 = f1.players["Player-1"]
check("player entry", me1 ~= nil)
eq("player died", me1.died, true)
eq("player damage", me1.dmg, 5000)
eq("player avoidable", me1.avoidable, 1500)
eq("recap read", me1.recap and #me1.recap, 3)
eq("max health", me1.maxHP, 3000)
local findings1 = f1.findings["Player-1"]
eq("top finding", findings1[1].rule, "DIED_AVOIDABLE")
eq("top finding pct", findings1[1].vars.pct, 50)
eq("top finding spell", findings1[1].vars.spell, "Wirbelwind")
eq("second finding", findings1[2].rule, "DIED_NO_DEFENSIVE")
eq("second finding spell", findings1[2].vars.spell, "Schildwall")
eq("three fitting options", findings1[2].vars.options and #findings1[2].vars.options, 3)
eq("melee single target death gets the kite tip", findings1[2].vars.tip, "kite")
eq("worst", f1.worst, "Player-1")
check("own verdict shown locally", chatHas("Schildwall"))
check("the verdict lists every fitting option", chatHas("Schildwall, Letztes Gefecht oder Gegenschlag"))
check("and the class tip", chatHas("Kniesehne"))
-- the death profile decides which abilities fit
local profile = ns.Rules.DeathProfile({ enemies = {} }, { recap = {
    { t = 1, amount = 900, spellId = 6603, source = "Wolf" },
    { t = 2, amount = 900, spellId = 6603, source = "Other Wolf" },
} }, { burstPct = 20, halfSpan = 10 })
check("two attackers count as many", profile.many == true and profile.melee == true and profile.slow == true and profile.burst == false)
local casterProfile = ns.Rules.DeathProfile({ enemies = {} }, { recap = {
    { t = 1, amount = 900, spellId = 133, school = 4, source = "Mage" },
} }, { burstPct = 30, halfSpan = 2 })
check("a fire bolt is not melee", casterProfile.melee == false and casterProfile.many == false)
eq("two options read with 'oder'", ns.Verdict.JoinOr({ "A", "B" }), "A oder B")
eq("one option alone", ns.Verdict.JoinOr({ "A" }), "A")

-- Lockouts, reagents, threat drops and racials ------------------------------------------
local function defensiveFinding(class, known, casts, withGroup)
    local savedKnown = KNOWN_SPELLS
    KNOWN_SPELLS = {}
    for _, id in ipairs(known) do KNOWN_SPELLS[id] = true end
    local players = {
        ["Player-1"] = { guid = "Player-1", name = "Maldö Bloodfury", short = "Maldö", class = class, role = "NONE",
            dmg = 100, heal = 0, taken = 1000, avoidable = 0, died = true, maxHP = 1000,
            recap = { { t = 99, amount = 500, hp = 500, spellId = 6603, source = "Ogre" },
                      { t = 100, amount = 500, hp = 0, spellId = 6603, source = "Ogre" } } },
    }
    if withGroup then
        players["Player-2"] = { guid = "Player-2", name = "Bob Smith", short = "Bob", class = "WARRIOR", role = "TANK", dmg = 100, heal = 0, taken = 100, avoidable = 0 }
    end
    local f = { deaths = { ["Player-1"] = 100 }, casts = casts or {}, enemies = {}, players = players }
    ns.Rules.Analyze(f)
    KNOWN_SPELLS = savedKnown
    for _, finding in ipairs(f.findings["Player-1"]) do
        if finding.rule == "DIED_NO_DEFENSIVE" then return finding end
    end
    return nil
end
local function options(finding) return finding and table.concat(finding.vars.options, ",") or "-" end
eq("paladin: all three immunities fit a burst", options(defensiveFinding("PALADIN", { 642, 498, 633 })), "DivineShield,DivineProtection,LayOnHands")
eq("forbearance: a shield 30 s ago locks the others", options(defensiveFinding("PALADIN", { 642, 498, 1022, 633 }, { { t = 70, id = 642 } })), "LayOnHands")
ITEMS = {}
C_Item = { GetItemCount = function(id) return ITEMS[id] or 0 end }
eq("vanish without flash powder is not ready", options(defensiveFinding("ROGUE", { 1856, 5277 })), "Evasion")
ITEMS[5140] = 3
eq("vanish with flash powder", options(defensiveFinding("ROGUE", { 1856, 5277 })), "Evasion,Vanish")
C_Item = nil
eq("fade does nothing solo", options(defensiveFinding("PRIEST", { 586 })), "-")
eq("fade helps in a group", options(defensiveFinding("PRIEST", { 586 }, nil, true)), "Fade")
eq("racials count for their race", options(defensiveFinding("WARRIOR", { 20594 })), "Stoneform")
eq("shield block in the rotation does not excuse shield wall", options(defensiveFinding("WARRIOR", { 871, 2565 }, { { t = 97, id = 2565 } })), "ShieldWall")

-- Deaths without an enemy: drowning, falling, lava ----------------------------------------
local function envFight(recap, withGroup)
    local players = {
        ["Player-1"] = { guid = "Player-1", name = "Maldö Bloodfury", short = "Maldö", class = "WARRIOR", role = "NONE",
            dmg = 0, heal = 0, taken = 1000, avoidable = 0, died = true, maxHP = 1000, recap = recap },
    }
    if withGroup then
        players["Player-2"] = { guid = "Player-2", name = "Bob Smith", short = "Bob", class = "PRIEST", role = "HEALER", dmg = 0, heal = 100, taken = 0, avoidable = 0 }
    end
    local f = { deaths = { ["Player-1"] = 100 }, casts = {}, enemies = {}, players = players }
    ns.Rules.Analyze(f)
    return f, f.findings["Player-1"]
end
local DROWN = { event = "ENVIRONMENTAL_DAMAGE", env = "Drowning" }
local drowned, drownFindings = envFight({
    ns.Merge(DROWN, { t = 92, amount = 100, hp = 900 }), ns.Merge(DROWN, { t = 94, amount = 100, hp = 800 }),
    ns.Merge(DROWN, { t = 96, amount = 300, hp = 500 }), ns.Merge(DROWN, { t = 98, amount = 250, hp = 250 }),
    ns.Merge(DROWN, { t = 100, amount = 250, hp = 0 }),
}, true)
eq("drowning is its own finding", drownFindings[1] and drownFindings[1].rule, "DIED_ENVIRONMENT")
eq("drowning type", drownFindings[1] and drownFindings[1].vars.env, "DROWNING")
eq("no shield wall, no slow death, no potion hint against water", #drownFindings, 1)
eq("the killer is the water", ns.Rules.KillerText(drowned.players["Player-1"]), "Ertrinken")
local drownLines = table.concat(ns.Verdict.ForPlayer(drowned, drowned.players["Player-1"]), " ")
check("the verdict names drowning", drownLines:find("Ertrinken", 1, true) ~= nil)
check("the verdict is not the defensive one", not drownLines:find("ungenutzt", 1, true))
local groupLines = table.concat((ns.Verdict.ForGroup(drowned)), " ")
check("the group answer names drowning too", groupLines:find("Ertrinken", 1, true) ~= nil)
check("details show the cause", ns.Verdict.Details(drowned, drowned.players["Player-1"])[2]:find("Ertrinken", 1, true) ~= nil)
check("water is not melee", ns.Rules.DeathProfile(drowned, drowned.players["Player-1"], {}).melee == false)
-- without the event field: a nameless, sourceless hit called "Falling"
STRING_ENVIRONMENTAL_DAMAGE_FALLING = "Falling"
local _, fallFindings = envFight({ { t = 100, amount = 1000, hp = 0, spellName = "Falling" } })
eq("falling found by its name", fallFindings[1] and fallFindings[1].vars.env, "FALLING")
STRING_ENVIRONMENTAL_DAMAGE_FALLING = nil
-- the killing blow decides: lava first, then the ogre finishes it
local _, ogreFindings = envFight({
    { t = 98, amount = 600, hp = 400, event = "ENVIRONMENTAL_DAMAGE", env = "Lava" },
    { t = 100, amount = 400, hp = 0, spellId = 6603, source = "Ogre" },
})
check("a mob's killing blow is no environment death", ogreFindings[1] == nil or ogreFindings[1].rule ~= "DIED_ENVIRONMENT")
local _, lavaFindings = envFight({
    { t = 98, amount = 600, hp = 400, spellId = 6603, source = "Ogre" },
    { t = 100, amount = 400, hp = 0, event = "ENVIRONMENTAL_DAMAGE", env = "LAVA" },
})
eq("walking into lava mid-fight", lavaFindings[1] and lavaFindings[1].vars.env, "LAVA")
noErrors("environment deaths")
check("death header", chatHas("Urteil"))
eq("nothing sent while solo", #SENT, 0)

-- Chat trigger while solo: only my own question, only locally
CHAT = {}
FireEvent("CHAT_MSG_SAY", "Did I mess up?", "Maldö Bloodfury")
check("solo question answered locally", chatHas("Schildwall"))
eq("solo question not sent", #SENT, 0)
CHAT = {}
NOW = NOW + 60
FireEvent("CHAT_MSG_SAY", "Did I mess up?", "Stranger Danger")
eq("stranger ignored while solo", answers(), 0)
check("debug says why", chatHas("not my own question"))
noErrors("solo chat")

-- Slash commands --------------------------------------------------------------------
NOW = NOW + 60
CHAT = {}
SlashCmdList.MALDOESDIMU("me")
check("/dimu me", chatHas("Schildwall"))
CHAT = {}
SlashCmdList.MALDOESDIMU("who")
check("/dimu who names me", chatHas("Maldö"))
CHAT = {}
SlashCmdList.MALDOESDIMU("fights")
check("/dimu fights", chatHas("#1"))
CHAT = {}
SlashCmdList.MALDOESDIMU("last")
check("/dimu last", chatHas("Herod"))
CHAT = {}
SlashCmdList.MALDOESDIMU("status")
check("/dimu status", chatHas("Aktiv: an"))
SlashCmdList.MALDOESDIMU("cd 5 10 20 30")
eq("cd global", ns.db.cooldownGlobal, 5)
eq("cd requester", ns.db.cooldownRequester, 10)
eq("cd third", ns.db.cooldownThirdParty, 20)
eq("cd target", ns.db.cooldownTarget, 30)
SlashCmdList.MALDOESDIMU("cd 10 30 120 60")
SlashCmdList.MALDOESDIMU("humor snarky")
eq("humor set", ns.db.humor, "snarky")
SlashCmdList.MALDOESDIMU("humor normal")
SlashCmdList.MALDOESDIMU("prefix none")
eq("prefix switched off", ns.db.chatPrefix, "")
SlashCmdList.MALDOESDIMU("prefix [Richter]")
eq("prefix set to own text", ns.db.chatPrefix, "[Richter]")
SlashCmdList.MALDOESDIMU("prefix [DIMU]")
SlashCmdList.MALDOESDIMU("lang en")
eq("lang switched", ns.L.ON, "on")
SlashCmdList.MALDOESDIMU("lang auto")
eq("lang auto is de again", ns.L.ON, "an")
CHAT = {}
SlashCmdList.MALDOESDIMU("help")
check("help lists commands", chatHas("/dimu me"))
CHAT = {}
SlashCmdList.MALDOESDIMU("nonsense")
check("unknown command", chatHas("Unbekannter Befehl"))
OPENED_CATEGORY = nil
SlashCmdList.MALDOESDIMU("options")
eq("options opened", OPENED_CATEGORY, 7)
CVARS.damageMeterEnabled = "0"
local meterOk = ns.Collector.MeterState()
eq("meter available with the blizzard window off", meterOk, true)
eq("blizzard window off detected", ns.Collector.MeterUIEnabled(), false)
SlashCmdList.MALDOESDIMU("meter")
eq("meter window enabled by command", CVARS.damageMeterEnabled, "1")
CHAT = {}
SlashCmdList.MALDOESDIMU("status")
check("status shows data received", chatHas("Daten empfangen"))
noErrors("commands")

-- The meter is secret right after combat: the collector retries ---------------------
METER.sessions[2] = METER.sessions[1]
METER.sources[2] = METER.sources[1]
NOW = NOW + 100
FireEvent("PLAYER_REGEN_DISABLED")
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 2)
NOW = NOW + 10
FireEvent("PLAYER_REGEN_ENABLED")
METER.secret = true
RunTimers() -- wait for group
RunTimers() -- finalize: fails, retry scheduled
eq("still fight #1 while secret", ns.lastFight.id, 1)
check("retry scheduled", PendingTimers() > 0)
METER.secret = false
RunAllTimers()
noErrors("secret retry")
eq("fight #2 stored after retry", ns.lastFight.id, 2)
eq("two fights kept", #ns.cdb.fights, 2)

-- A short fight without deaths is skipped
NOW = NOW + 100
FireEvent("PLAYER_REGEN_DISABLED")
NOW = NOW + 2
FireEvent("PLAYER_REGEN_ENABLED")
RunAllTimers()
eq("short fight skipped", #ns.cdb.fights, 2)

-- Joining a group -------------------------------------------------------------------
GROUP = "party"
ADDON_SENT = {}
SENT = {}
FireEvent("GROUP_JOINED")
FireEvent("GROUP_ROSTER_UPDATE")
check("hello sent", #ADDON_SENT > 0 and ADDON_SENT[1].text:find("^HELLO") ~= nil)
eq("hello goes to party", ADDON_SENT[1].chatType, "PARTY")
check("speaker when alone with the addon", ns.Comm.IsSpeaker())
RunAllTimers()
check("announce sent", sentHas("Did I messed up?"))
check("announce counts users", sentHas("1 von 3"))
eq("announce to party", SENT[1].chatType, "PARTY")
check("announce was claimed", ADDON_SENT[#ADDON_SENT].text:find("^CLAIM\tannounce") ~= nil)
local roster = ns.Roster.Snapshot()
eq("roster size", roster.size, 3)
eq("roster #1 is me", roster.list[1].short, "Maldö")
eq("roster #2", roster.list[2].short, "Bob")
eq("roster find by first name", ns.Roster.Find(roster, "bob").guid, "Player-2")
eq("roster find by index", ns.Roster.Find(roster, "#3").guid, "Player-3")
noErrors("group join")

-- /dimu up: the owner announces by hand, cooldown or not
SENT = {}
CHAT = {}
SlashCmdList.MALDOESDIMU("up")
eq("manual announcement posted", #SENT, 1)
check("manual announcement text", SENT[1].text:find("Did I messed up?", 1, true) ~= nil)
check("manual announcement confirmed", chatHas("gepostet"))
noErrors("manual announcement")

-- Another player's addon announced first: ours stays quiet
NOW = NOW + 100
FireEvent("GROUP_LEFT")
FireEvent("GROUP_JOINED")
SENT = {}
FireEvent("CHAT_MSG_PARTY", "Bobs 'Did I messed up?' ist aktiv (2 von 3 in der Gruppe haben es). Tippe !messedup für Infos und Optionen.", "Bob Smith")
RunAllTimers()
eq("foreign announcement suppresses ours", #SENT, 0)
noErrors("foreign announcement")

-- Announcement timing ---------------------------------------------------------------
local function rejoin()
    NOW = NOW + 100
    FireEvent("GROUP_LEFT")
    SENT = {}
    FireEvent("GROUP_JOINED")
    FireEvent("GROUP_ROSTER_UPDATE")
    RunAllTimers()
end
ns.db.announceWhen = "full"
rejoin()
eq("full: quiet at 3 members", #SENT, 0)
GROUP_SIZE = 5
FireEvent("GROUP_ROSTER_UPDATE")
RunAllTimers()
check("full: announced at 5 members", sentHas("Did I messed up?"))
ns.db.announceGrow = false
NOW = NOW + 100
SENT = {}
GROUP_SIZE = 10
FireEvent("GROUP_ROSTER_UPDATE")
RunAllTimers()
eq("grow off: quiet at 10 members", #SENT, 0)
ns.db.announceGrow = true
NOW = NOW + 100
GROUP_SIZE = 20
FireEvent("GROUP_ROSTER_UPDATE")
RunAllTimers()
check("grow on: announced at 20 members", sentHas("Did I messed up?"))
GROUP_SIZE = nil

ns.db.announceWhen = "ready"
rejoin()
eq("ready: quiet on joining", #SENT, 0)
FireEvent("READY_CHECK", "Bob Smith", 30)
RunAllTimers()
check("ready: announced at the ready check", sentHas("Did I messed up?"))

ns.db.announceWhen = "join"
NOW = NOW + 100
FireEvent("GROUP_LEFT")
LOCKDOWN = true
SENT = {}
FireEvent("GROUP_JOINED")
FireEvent("GROUP_ROSTER_UPDATE")
RunAllTimers()
eq("lockdown: nothing posted", #SENT, 0)
LOCKDOWN = false
FireEvent("ADDON_RESTRICTION_STATE_CHANGED")
RunAllTimers()
check("lockdown: announced once the chat is free", sentHas("Did I messed up?"))

SlashCmdList.MALDOESDIMU("announce full")
eq("/dimu announce full", ns.db.announceWhen, "full")
SlashCmdList.MALDOESDIMU("announce grow")
eq("/dimu announce grow", ns.db.announceGrow, false)
SlashCmdList.MALDOESDIMU("announce grow")
SlashCmdList.MALDOESDIMU("announce join")
eq("/dimu announce join", ns.db.announceWhen, "join")
check("announce still on", ns.db.announce == true)
noErrors("announcement timing")

-- Group fight -----------------------------------------------------------------------
METER.sessions[3] = {
    [DMT.DamageDone] = { totalAmount = 9000, combatSources = {
        { sourceGUID = "Player-1", name = "Maldö Bloodfury", classFilename = "WARRIOR", totalAmount = 4000, isLocalPlayer = true },
        { sourceGUID = "Player-2", name = "Bob Smith", classFilename = "MAGE", totalAmount = 5000, isLocalPlayer = false },
        { sourceGUID = "Player-3", name = "Alice Wonder", classFilename = "PRIEST", totalAmount = 200, isLocalPlayer = false },
    } },
    [DMT.HealingDone] = { totalAmount = 3000, combatSources = {
        { sourceGUID = "Player-3", name = "Alice Wonder", classFilename = "PRIEST", totalAmount = 3000, isLocalPlayer = false },
    } },
    [DMT.DamageTaken] = { totalAmount = 6000, combatSources = {
        { sourceGUID = "Player-1", totalAmount = 2000, isLocalPlayer = true },
        { sourceGUID = "Player-2", totalAmount = 4000, isLocalPlayer = false },
    } },
    [DMT.AvoidableDamageTaken] = { totalAmount = 800, combatSources = {
        { sourceGUID = "Player-1", totalAmount = 800, isLocalPlayer = true },
    } },
    [DMT.Deaths] = { totalAmount = 1, combatSources = {
        { sourceGUID = "Player-2", isLocalPlayer = false, deathRecapID = 6, deathTimeSeconds = 12 },
    } },
    [DMT.EnemyDamageTaken] = { totalAmount = 9000, combatSources = {
        { sourceCreatureID = 1, name = SECRET, totalAmount = 9000 },
        { sourceCreatureID = 4, name = "Scharlachroter Mönch", totalAmount = 1000 },
    } },
}
METER.sources[3] = { [DMT.DamageTaken] = {
    ["Player-1"] = { combatSpells = { { spellID = 8989, totalAmount = 800, isAvoidable = true, isDeadly = false, creatureName = "Herod" } } },
    ["Player-2"] = { combatSpells = { { spellID = 88163, totalAmount = 4000, isAvoidable = false, isDeadly = true, creatureName = "Herod" } } },
} }
RECAPS[6] = { maxHealth = 2500, events = {
    { timestamp = 200, amount = 300, currentHP = 2200, spellId = 88163, spellName = "Nahkampf", sourceName = "Herod" },
    { timestamp = 210, amount = 2200, currentHP = 0, spellId = 88163, spellName = "Nahkampf", sourceName = "Herod", overkill = 100 },
} }

NOW = NOW + 100
CVARS.damageMeterEnabled = "0"   -- another meter addon has switched the window off; data still flows
FireEvent("PLAYER_REGEN_DISABLED")
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 3)
NOW = NOW + 12
FireEvent("UNIT_DIED", "Player-2")
FireEvent("UNIT_DIED", SECRET)
NOW = NOW + 20
UNITS.party1.inCombat = true
FireEvent("PLAYER_REGEN_ENABLED")
RunTimers()
check("waits while the group fights", ns.lastFight.id == 2 and PendingTimers() > 0)
UNITS.party1.inCombat = false
RunAllTimers()
noErrors("group fight")
local f3 = ns.lastFight
eq("fight #3 stored", f3.id, 3)
eq("analyzed with the blizzard window off", f3.noMeter, nil)
eq("no meter dialog while data flows", #SHOWN_POPUPS, 0)
CVARS.damageMeterEnabled = "1"
eq("secret enemy name skipped", ns.Verdict.Context(f3), "Scharlachroter Mönch")
eq("bob died", f3.players["Player-2"].died, true)
eq("bob exonerated by burst", f3.findings["Player-2"][1].rule, "DIED_BURST")
eq("bob burst pct", f3.findings["Player-2"][1].vars.pct, 88)
eq("alice is healer", f3.players["Player-3"].isHealer, true)
eq("alice has no finding", #f3.findings["Player-3"], 0)
eq("me stood in fire", f3.findings["Player-1"][1].rule, "STOOD_IN_FIRE")
eq("worst is me", f3.worst, "Player-1")
eq("numbers", ns.Verdict.NumberList(f3), "1 Maldö, 2 Bob, 3 Alice")

-- Chat questions in the group -------------------------------------------------------
SENT = {}
NOW = NOW + 100
ask("Did I mess up?", "Bob Smith")
eq("bob answered in party", #SENT, 1)
check("bob's verdict names bob", SENT[1].text:find("Bob", 1, true) ~= nil)
eq("answer in party chat", SENT[1].chatType, "PARTY")
check("group lines carry the addon prefix", SENT[1].text:sub(1, 7) == "[DIMU] ")
check("a prefixed line is never a question", ns.Triggers.Parse("[DIMU] Did I mess up?") == nil)
check("lines stay within the chat limit", #SENT[1].text <= 255)
check("own line remembered", ns.Output.RecentlySent(SENT[1].text))
ask(SENT[1].text, "Maldö Bloodfury")
eq("own echo is not answered", #SENT, 1)
ask("Did I mess up?", "Bob Smith")
eq("global cooldown blocks a repeat", #SENT, 2)
eq("blocked asker is whispered", SENT[2].chatType, "WHISPER")
eq("whisper goes to the asker", SENT[2].target, "Bob Smith")
check("whisper explains the cooldown in the asker's language", SENT[2].text:find("Patience", 1, true) ~= nil)
NOW = NOW + 11
ask("Did I mess up?", "Bob Smith")
eq("asker cooldown still blocks, no second whisper within 20 s", #SENT, 2)
ask("Hab ich's verbockt?", "Alice Wonder")
eq("another asker is answered", #SENT, 3)
check("alice's verdict", SENT[3].text:find("Alice", 1, true) ~= nil)
check("german question gets a german answer", SENT[3].text:find("verbockt", 1, true) ~= nil or SENT[3].text:find("gegen", 1, true) ~= nil)
CHAT = {}
ask("Did I mess up?", "Maldö Bloodfury")
eq("my own blocked question is not whispered", #SENT, 3)
check("my own blocked question is explained locally", chatHas("Patience"))

-- Questions about others: third-party and target cooldowns
NOW = NOW + 60
SENT = {}
ask("Did Bob mess up?", "Alice Wonder")
eq("third party answered", #SENT, 1)
check("about bob", SENT[1].text:find("Bob", 1, true) ~= nil)
NOW = NOW + 30
ask("Did Maldö mess up?", "Alice Wonder")
eq("third party cooldown blocks alice with a whisper", #SENT, 2)
check("third party notice", SENT[2].chatType == "WHISPER" and SENT[2].text:find("somebody else", 1, true) ~= nil)
ask("Did Bob mess up?", "Maldö Bloodfury")
eq("target cooldown protects bob", #SENT, 3)
check("target cooldown message", SENT[3].text:find("peace", 1, true) ~= nil)
ns.db.replyWhenThrottled = false
NOW = NOW + 30
ask("Did Maldö mess up?", "Alice Wonder")
eq("notices can be switched off", #SENT, 3)
ns.db.replyWhenThrottled = true
NOW = NOW + 200
SENT = {}
ask("Did #2 mess up?", "Maldö Bloodfury")
eq("index question answered", #SENT, 1)
check("index resolves to bob", SENT[1].text:find("Bob", 1, true) ~= nil)
NOW = NOW + 200
SENT = {}
ask("Who messed up?", "Alice Wonder")
eq("group question answered", #SENT, 1)
check("a hint alone makes nobody the culprit", SENT[1].text:find("] No", 1, true) ~= nil and SENT[1].text:find("Maldö", 1, true) == nil)
NOW = NOW + 200
SENT = {}
ask("Did Zed mess up?", "Alice Wonder")
eq("unknown player answered", #SENT, 1)
check("unknown player text", SENT[1].text:find("know", 1, true) ~= nil)
NOW = NOW + 200
SENT = {}
ask("!messedup list", "Alice Wonder")
eq("list command answered", #SENT, 1)
check("list has numbers", SENT[1].text:find("2 Bob", 1, true) ~= nil)
NOW = NOW + 20
SENT = {}
ask("!messedup options", "Alice Wonder")
check("options command answered", #SENT == 1 and SENT[1].text:find("120", 1, true) ~= nil)
NOW = NOW + 20
SENT = {}
ask("!messedup", "Alice Wonder")
check("help command answered in english", #SENT == 1 and SENT[1].text:find("mess up", 1, true) ~= nil)
NOW = NOW + 20
SENT = {}
ask("!verbockt", "Alice Wonder")
check("help command answered in german", #SENT == 1 and SENT[1].text:find("verbockt", 1, true) ~= nil)
noErrors("group chat")

-- Answers follow the language of the question, not the owner's setting ----------------
NOW = NOW + 200
SENT = {}
SlashCmdList.MALDOESDIMU("lang en")
ask("Hat Bob verbockt?", "Alice Wonder")
check("german question, english client: german answer", #SENT == 1 and SENT[1].text:find("Bob", 1, true) ~= nil and (SENT[1].text:find("Schuld", 1, true) ~= nil or SENT[1].text:find("verbockt", 1, true) ~= nil))
eq("owner language untouched afterwards", ns.L.ON, "on")
SlashCmdList.MALDOESDIMU("lang auto")
eq("owner language back to german", ns.L.ON, "an")
NOW = NOW + 200
SENT = {}
ask("Did Bob mess up?", "Maldö Bloodfury")
check("english question, german client: english answer", #SENT == 1 and SENT[1].text:find("Bob", 1, true) ~= nil and (SENT[1].text:find("fault", 1, true) ~= nil or SENT[1].text:find("mess up", 1, true) ~= nil))
ask("warum?", "Maldö Bloodfury")
check("german follow-up gets german details", #SENT == 4 and SENT[2].text:find("gegen", 1, true) ~= nil)
noErrors("languages")

-- Opt-out ---------------------------------------------------------------------------
NOW = NOW + 200
SENT = {}
FireEvent("CHAT_MSG_ADDON", "DIMU", "OPTOUT\t1", "PARTY", "Bob Smith")
ask("Did Bob mess up?", "Alice Wonder")
eq("opt-out answered", #SENT, 1)
check("opt-out respected", SENT[1].text:find("public", 1, true) ~= nil)
NOW = NOW + 200
SENT = {}
ask("Did I mess up?", "Bob Smith")
eq("opted-out player may still ask about himself", #SENT, 1)
FireEvent("CHAT_MSG_ADDON", "DIMU", "OPTOUT\t0", "PARTY", "Bob Smith")

-- Details: a "why?" right after an answer, once, without cooldowns ---------------------
NOW = NOW + 200
SENT = {}
ask("why?", "Alice Wonder")
eq("a bare why without a recent answer is ignored", #SENT, 0)
ask("Did I mess up?", "Bob Smith")
eq("bob answered", #SENT, 1)
ask("why?", "Bob Smith")
eq("follow-up answered at once despite the cooldowns", #SENT, 4)
check("details name the player", SENT[2].text:find("Bob", 1, true) ~= nil)
check("details carry the numbers", SENT[2].text:find("5000", 1, true) ~= nil)
check("details name the killer", SENT[3].text:find("Herod", 1, true) ~= nil)
check("details list the findings", SENT[4].text:find("burst", 1, true) ~= nil)
check("english follow-up gets english details", SENT[2].text:find("vs.", 1, true) ~= nil)
ask("why?", "Bob Smith")
eq("only one follow-up per answer", #SENT, 4)
NOW = NOW + 200
SENT = {}
ask("!messedup details #1", "Alice Wonder")
eq("explicit details about somebody else", #SENT, 3)
check("details about me", SENT[1].text:find("Maldö", 1, true) ~= nil and SENT[2].text:find("Survived", 1, true) ~= nil)
ask("!messedup details #2", "Alice Wonder")
eq("explicit details obey the third-party cooldown", #SENT, 4)
eq("and the asker is told by whisper", SENT[4].chatType, "WHISPER")
CHAT = {}
SlashCmdList.MALDOESDIMU("why #2")
check("/dimu why works locally", chatHas("Bob") and chatHas("Herod"))
noErrors("details")

-- Third-party questions switched off
NOW = NOW + 200
SENT = {}
ns.db.allowThirdParty = false
ask("Did Bob mess up?", "Alice Wonder")
check("third party off", #SENT == 1 and SENT[1].text:find("yourself", 1, true) ~= nil)
ns.db.allowThirdParty = true

-- Two instances both think they are the speaker: the claim decides ------------------
NOW = NOW + 200
SENT = {}
FireEvent("CHAT_MSG_PARTY", "Did I mess up?", "Alice Wonder")
check("claim sent", ADDON_SENT[#ADDON_SENT].text:find("^CLAIM\t") ~= nil)
FireEvent("CHAT_MSG_ADDON", "DIMU", "CLAIM\t" .. ns.Triggers.ClaimKey("Did I mess up?", "alice wonder") .. "\t0", "PARTY", "Bob Smith")
RunTimers()
eq("yielded to the better claim", #SENT, 0)
noErrors("claim")

-- Speaker election --------------------------------------------------------------------
NOW = NOW + 200
SENT = {}
CHAT = {}
FireEvent("CHAT_MSG_ADDON", "DIMU", "HELLO\t0.1.0\t0\t0", "PARTY", "Bob Smith")
check("bob with lower priority is speaker", not ns.Comm.IsSpeaker())
eq("speaker name", ns.Comm.Speaker(), "bob smith")
ask("Did I mess up?", "Alice Wonder")
eq("not speaker: silent for others", #SENT, 0)
ask("Did I mess up?", "Maldö Bloodfury")
eq("not speaker: nothing sent for me", #SENT, 0)
check("not speaker: told locally", chatHas("speaker"))
check("not speaker: my verdict locally", chatHas("Maldö"))
FireEvent("CHAT_MSG_ADDON", "DIMU", "BYE", "PARTY", "Bob Smith")
check("speaker again after bye", ns.Comm.IsSpeaker())
ADDON_SENT = {}
FireEvent("CHAT_MSG_ADDON", "DIMU", "HELLO\t0.1.0\t9999999\t0", "PARTY", "Bob Smith")
check("higher priority peer does not take over", ns.Comm.IsSpeaker())
eq("peer count", ns.Comm.PeerCount(), 2)
RunAllTimers()
check("newcomer gets a delayed hello", #ADDON_SENT == 1 and ADDON_SENT[1].text:find("^HELLO") ~= nil)
FireEvent("CHAT_MSG_ADDON", "DIMU", "HELLO\t0.1.0\t9999999\t0", "PARTY", "Bob Smith")
RunAllTimers()
eq("known peer gets no second reply", #ADDON_SENT, 1)
CHAT = {}
SlashCmdList.MALDOESDIMU("peers")
check("peers listed", chatHas("Bob, Maldö"))
check("peers counted", chatHas("2 von 3"))
NOW = NOW + 20
SENT = {}
ask("!messedup users", "Alice Wonder")
check("users command answered", #SENT == 1 and SENT[1].text:find("Bob", 1, true) ~= nil)
noErrors("speaker")

-- Pulls: who engaged first, who brought adds, who tanked, and the class quip --------------
NOW = NOW + 300
SENT = {}
UNITS.party1.inCombat = true
FireEvent("UNIT_FLAGS", "party1")                       -- Bob is in combat before anybody else
THREAT.nameplate1 = { ["Player-2"] = 3 }
FireEvent("UNIT_THREAT_LIST_UPDATE", "nameplate1")      -- and the mob is on him
NOW = NOW + 1
UNITS.player.inCombat = true
FireEvent("PLAYER_REGEN_DISABLED")
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 3)
THREAT.nameplate1 = { ["Player-1"] = 3, ["Player-2"] = 1 }   -- the warrior takes it over and keeps it
for _ = 1, 5 do FireEvent("UNIT_THREAT_LIST_UPDATE", "nameplate1") end
NOW = NOW + 12
THREAT.nameplate2 = { ["Player-2"] = 3 }                 -- Bob brings a second mob
FireEvent("UNIT_THREAT_LIST_UPDATE", "nameplate2")
FireEvent("UNIT_THREAT_LIST_UPDATE", "nameplate2")
NOW = NOW + 10
UNITS.party1.inCombat = false
UNITS.player.inCombat = false
FireEvent("UNIT_FLAGS", "party1")
FireEvent("PLAYER_REGEN_ENABLED")
RunAllTimers()
noErrors("pull fight")
local f5 = ns.lastFight
check("puller recorded", f5.pulls ~= nil and f5.pulls.puller == "Player-2")
eq("pull known by threat", f5.pulls.how, "threat")
eq("add attributed to bob", f5.pulls.adds["Player-2"], 1)
eq("the warrior tanked", f5.players["Player-1"].isTank, true)
eq("bob did not tank", f5.players["Player-2"].isTank, false)
local bobRules = {}
for _, finding in ipairs(f5.findings["Player-2"]) do bobRules[finding.rule] = true end
check("bob pulled", bobRules.PULLED == true)
check("bob pulled adds", bobRules.PULLED_ADDS == true)
check("adds weigh most", f5.findings["Player-2"][1].rule == "PULLED_ADDS")
check("the tank has no pull finding", f5.findings["Player-1"][1] == nil or (f5.findings["Player-1"][1].rule ~= "PULLED" and f5.findings["Player-1"][1].rule ~= "PULLED_ADDS"))
for _, finding in ipairs(f5.findings["Player-2"]) do
    if finding.rule == "PULLED" then eq("opening the fight is only a hint", finding.sev, 1) end
    if finding.rule == "PULLED_ADDS" then check("adds by a non-tank are a mistake", finding.sev >= 2) end
end
-- The tank may pull anything, adds included
local tankFight = { duration = 30, players = {
    T = { guid = "T", name = "Tank Eins", short = "Tank", class = "WARRIOR", role = "TANK", dmg = 100, heal = 0, taken = 500, avoidable = 0, takenSpells = {}, recap = {} },
    D = { guid = "D", name = "Dps Zwei", short = "Dps", class = "MAGE", role = "DAMAGER", dmg = 300, heal = 0, taken = 50, avoidable = 0, takenSpells = {}, recap = {} },
}, pulls = { puller = "T", how = "threat", adds = { T = 2 } } }
ns.Rules.Analyze(tankFight)
local tankRules = {}
for _, finding in ipairs(tankFight.findings.T) do tankRules[finding.rule] = finding.sev end
check("the tank's adds are no finding", tankRules.PULLED_ADDS == nil)
check("the tank's pull is no fault", (tankRules.TANK_PULLED or 0) == 0)
eq("nobody to blame for a tank pull", ns.Verdict.Worst(tankFight), nil)
ask("Hat Bob verbockt?", "Alice Wonder")
check("pull verdict carries the class quip", #SENT >= 1 and (SENT[1].text:find("Magier", 1, true) ~= nil or SENT[1].text:find("Blinzeln", 1, true) ~= nil))
CHAT = {}
SlashCmdList.MALDOESDIMU("why #2")
check("details show the pull", chatHas("Pull: Bob") and chatHas("erste Aggro") and chatHas("Adds gepullt von Bob 1"))
ns.db.humor = "serious"
CHAT = {}
SlashCmdList.MALDOESDIMU("#2")
check("serious mode has no quip", not chatHas("Magier") and not chatHas("Blinzeln"))
ns.db.humor = "normal"
check("no pulls carried into the next fight", ns.Pulls.Take() == nil)
noErrors("pulls")

-- Whispers: known players get their verdict by whisper, strangers get a joke --------------
local function whisper(text, sender, guid)
    FireEvent("CHAT_MSG_WHISPER", text, sender, nil, nil, nil, nil, nil, nil, nil, nil, 1, guid)
    RunTimers()
end
NOW = NOW + 300
SENT = {}
whisper("Did I mess up?", "Bob Smith", "Player-2")
check("whispered question answered", #SENT >= 1)
local allWhispers = true
for _, m in ipairs(SENT) do
    if m.chatType ~= "WHISPER" or m.target ~= "Bob Smith" or m.text:sub(1, 7) ~= "[DIMU] " then allWhispers = false end
end
check("answer goes back by whisper to the asker, with the prefix", allWhispers)
check("with bob's verdict", sentHas("Bob"))
SENT = {}
ask("Did I mess up?", "Alice Wonder")
check("a whisper answer does not use the group's global cooldown", #SENT >= 1 and SENT[1].chatType == "PARTY")
SENT = {}
whisper("Did I mess up?", "Bob Smith", "Player-2")
check("the asker cooldown applies to whispers", #SENT == 1 and SENT[1].text:find("Patience", 1, true) ~= nil)
SENT = {}
whisper("Hab ich's vermasselt?", "Fremder-Anderswo", "Player-77")
eq("a stranger gets one reply", #SENT, 1)
check("the stranger joke, in german", SENT[1] and SENT[1].text:find("kenn", 1, true) ~= nil)
eq("by whisper to the stranger", SENT[1] and SENT[1].target, "Fremder-Anderswo")
whisper("Hab ich's vermasselt?", "Fremder-Anderswo", "Player-77")
eq("the same stranger is not answered twice", #SENT, 1)
whisper("Did I mess up?", "Bob-OtherRealm", "Player-88")
eq("a namesake from another realm is a stranger, answered right away", #SENT, 2)
check("the stranger joke, in english", SENT[2] and SENT[2].text:find("know", 1, true) ~= nil)
whisper("Did I mess up?", "Fremder-Drittwelt", "Player-78")
eq("the stranger cooldown is per person, not shared", #SENT, 3)
NOW = NOW + 121
whisper("Hab ich's vermasselt?", "Fremder-Anderswo", "Player-77")
eq("the same stranger again after the cooldown", #SENT, 4)
whisper("why?", "Someone-Else", "Player-99")
eq("a bare why from a stranger is just chat", #SENT, 4)
whisper("hello there", "Someone-Else", "Player-99")
eq("ordinary whispers are ignored", #SENT, 4)
-- outside the group, the recorded fights still know bob (name only, no guid)
GROUP = "none"
NOW = NOW + 31
SENT = {}
whisper("Did I mess up?", "Bob Smith")
check("a player from a recorded fight is known outside the group", #SENT >= 1 and SENT[1].chatType == "WHISPER" and sentHas("Bob") and not sentHas("know"))
GROUP = "party"
ns.db.answerWhispers = false
NOW = NOW + 31
SENT = {}
whisper("Did I mess up?", "Bob Smith", "Player-2")
eq("whisper answers can be switched off", #SENT, 0)
ns.db.answerWhispers = true
SENT = {}
NOW = NOW + 300
noErrors("whispers")

-- Wipe: the group is asked whether it wants the verdict, the first yes gets it --------------
METER.sessions[4] = {
    [DMT.DamageDone] = { totalAmount = 6000, combatSources = {
        { sourceGUID = "Player-1", classFilename = "WARRIOR", totalAmount = 3000, isLocalPlayer = true },
        { sourceGUID = "Player-2", classFilename = "MAGE", totalAmount = 2500, isLocalPlayer = false },
        { sourceGUID = "Player-3", classFilename = "PRIEST", totalAmount = 500, isLocalPlayer = false },
    } },
    [DMT.DamageTaken] = { totalAmount = 9000, combatSources = {
        { sourceGUID = "Player-1", totalAmount = 3000, isLocalPlayer = true },
        { sourceGUID = "Player-2", totalAmount = 3000, isLocalPlayer = false },
        { sourceGUID = "Player-3", totalAmount = 3000, isLocalPlayer = false },
    } },
    [DMT.AvoidableDamageTaken] = { totalAmount = 1500, combatSources = {
        { sourceGUID = "Player-1", totalAmount = 1500, isLocalPlayer = true },
    } },
    [DMT.Deaths] = { totalAmount = 3, combatSources = {
        { sourceGUID = "Player-1", isLocalPlayer = true, deathRecapID = 5, deathTimeSeconds = 20 },
        { sourceGUID = "Player-2", isLocalPlayer = false, deathRecapID = 6, deathTimeSeconds = 22 },
        { sourceGUID = "Player-3", isLocalPlayer = false, deathRecapID = 0, deathTimeSeconds = 25 },
    } },
    [DMT.EnemyDamageTaken] = { totalAmount = 6000, combatSources = {
        { sourceCreatureID = 3975, name = "Herod", totalAmount = 6000, classification = "elite" },
    } },
}
METER.sources[4] = { [DMT.DamageTaken] = { ["Player-1"] = METER.sources[1][DMT.DamageTaken]["Player-1"] } }
local function wipeFight()
    FireEvent("PLAYER_REGEN_DISABLED")
    FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 4)
    NOW = NOW + 20
    FireEvent("PLAYER_DEAD")
    NOW = NOW + 5
    FireEvent("PLAYER_REGEN_ENABLED")
    RunAllTimers()
end
NOW = NOW + 400
SENT = {}
wipeFight()
check("wipe recognised", ns.Verdict.IsWipe(ns.lastFight))
eq("wipe offer posted", #SENT, 1)
check("wipe offer asks for a yes", SENT[1].text:find("Sagt ja", 1, true) ~= nil)
ask("ja", "Alice Wonder")
eq("a yes gets the verdict", #SENT, 4)
check("wipe verdict names the worst", SENT[3].text:find("Maldö", 1, true) ~= nil)
check("wipe verdict mentions the boss", SENT[2].text:find("Herod", 1, true) ~= nil or SENT[2].text:find("Tote", 1, true) ~= nil or SENT[2].text:find("Leichen", 1, true) ~= nil)
ask("ja", "Bob Smith")
eq("a second yes is ignored", #SENT, 4)
NOW = NOW + 100
wipeFight()
eq("no second offer within the cooldown", #SENT, 4)
ask("ja", "Alice Wonder")
eq("a yes without an offer is just chat", #SENT, 4)
NOW = NOW + 400
ns.db.wipeOffer = false
wipeFight()
eq("offer can be switched off", #SENT, 4)
ns.db.wipeOffer = true
noErrors("wipe")

-- Instance run: the scoreboard is offered once the group is outside again ----------------
INSTANCE = { name = "Scharlachrotes Kloster", type = "party", id = 189 }
FireEvent("ZONE_CHANGED_NEW_AREA")
check("run started on entering", ns.Runs.Current() ~= nil and ns.Runs.Current().name == "Scharlachrotes Kloster")
LOCKDOWN = true
NOW = NOW + 400
SENT = {}
wipeFight()
eq("nothing posted inside the instance", #SENT, 0)
FireEvent("ENCOUNTER_END", 1, "Herod", 1, 5, 1)
FireEvent("ENCOUNTER_END", 1, "Herod", 1, 5, 1)
NOW = NOW + 400
FireEvent("PLAYER_REGEN_DISABLED")
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 3)
NOW = NOW + 30
FireEvent("UNIT_DIED", "Player-2")
FireEvent("PLAYER_REGEN_ENABLED")
RunAllTimers()
FireEvent("ENCOUNTER_END", 2, "Whitemane", 1, 5, 1)
FireEvent("ENCOUNTER_END", 3, "Fairbanks", 1, 5, 0)
local run = ns.Runs.Current()
eq("run counts fights", run.fights, 2)
eq("run counts bosses once each, kills only", run.bossCount, 2)
eq("run counts wipes", run.wipes, 1)
eq("bob's deaths counted", run.players["Player-2"].deaths, 2)
check("my verdicts counted", run.players["Player-1"].messedUp >= 1)
eq("fights carry the run id", ns.lastFight.runID, run.id)
LOCKDOWN = false
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
check("leaving alive starts a grace period", ns.Runs.Current() ~= nil)
RunAllTimers()
check("run ended on leaving", ns.Runs.Current() == nil and ns.Runs.Last() ~= nil and ns.Runs.Last().fights == 2)
eq("scoreboard offered outside", #SENT, 1)
check("offer asks for a yes", SENT[1].text:find("Sagt ja", 1, true) ~= nil)
ask("jup", "Bob Smith")
check("scoreboard posted", #SENT >= 4 and SENT[2].text:find("Scharlachrotes Kloster", 1, true) ~= nil)
check("scoreboard lists the tally", SENT[3].text:find("verbockt", 1, true) ~= nil and SENT[3].text:find("Bob", 1, true) ~= nil)
check("scoreboard counts bosses against the journal", SENT[2].text:find("2 von 3 Bossen", 1, true) ~= nil)
ask("jup", "Alice Wonder")
eq("one scoreboard per offer", #SENT, 4)
CHAT = {}
SlashCmdList.MALDOESDIMU("run")
check("/dimu run prints the scoreboard", chatHas("Scharlachrotes Kloster"))
NOW = NOW + 20
SENT = {}
ask("!messedup run", "Alice Wonder")
check("!messedup run posts the scoreboard", #SENT >= 3)
eq("the first run knew its bosses from the journal", ns.Runs.Last().bossTotal, 3)
noErrors("run")

-- Last boss of the journal down: the scoreboard is offered inside, no need to leave -------
EJ.mapID = 1002
INSTANCE = { name = "Bibliothek", type = "party", id = 190 }
FireEvent("ZONE_CHANGED_NEW_AREA")
local run2 = ns.Runs.Current()
check("second run started", run2 ~= nil and run2.name == "Bibliothek" and run2.bossTotal == 1)
NOW = NOW + 400
FireEvent("PLAYER_REGEN_DISABLED")
FireEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED", DMT.DamageDone, 3)
NOW = NOW + 30
FireEvent("PLAYER_REGEN_ENABLED")
RunAllTimers()
eq("a fight in the second run", run2.fights, 1)
SENT = {}
CHAT = {}
UNITS.party1.inCombat = true            -- Bob is still fighting the last adds
FireEvent("ENCOUNTER_END", 7, "Doan", 1, 5, 1)
check("run complete after the journal's last boss", run2.complete == true)
check("the owner is told at once", chatHas("letzte Boss"))
RunTimers()
eq("no offer while the group still fights", #SENT, 0)
UNITS.party1.inCombat = false
RunAllTimers()
eq("offer posted inside the instance", #SENT, 1)
check("offer asks for a yes", SENT[1] and SENT[1].text:find("Sagt ja", 1, true) ~= nil)
check("still inside", ns.Runs.Current() == run2 and run2.offered == true)
ask("ja", "Bob Smith")
check("the scoreboard comes right away", #SENT >= 3 and sentHas("Bibliothek"))
local sentInside = #SENT
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()
eq("no second offer on leaving", #SENT, sentInside)

-- The journal's last boss down with an optional boss skipped: complete all the same,
-- and the debug lines say what the addon saw
EJ.mapID = 1003
CHAT = {}
INSTANCE = { name = "Bibliothek", type = "party", id = 191 }
FireEvent("ZONE_CHANGED_NEW_AREA")
local run3 = ns.Runs.Current()
check("the run knows the journal's last boss", run3 ~= nil and run3.lastBossID == 12 and run3.bossTotal == 3)
check("debug names the last boss on entering", chatHas("last Doan (encounter 12)"))
FireEvent("ENCOUNTER_END", 10, "Loksey", 1, 5, 1)
check("not complete after the first boss", not run3.complete)
check("debug line per boss", chatHas("boss 1/3: Loksey (encounter 10), last boss: no"))
FireEvent("ENCOUNTER_END", 12, "Doan", 1, 5, 0)
check("a wipe on the last boss is no end", not run3.complete)
check("debug line for the wipe", chatHas("boss Doan (encounter 12): wipe"))
FireEvent("ENCOUNTER_END", 12, "Doan", 1, 5, 1)
check("complete after the journal's last boss, optional one skipped", run3.complete == true)
check("debug marks the last boss", chatHas("boss 2/3: Doan (encounter 12), last boss: yes"))
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()

-- An instance the journal does not know: no end inside, the offer waits for leaving
EJ.mapID = 9999
CHAT = {}
INSTANCE = { name = "Unbekannt", type = "party", id = 192 }
FireEvent("ZONE_CHANGED_NEW_AREA")
check("debug says the journal does not know it", chatHas("not in the journal"))
FireEvent("ENCOUNTER_END", 20, "Somebody", 1, 5, 1)
check("debug line with the last boss unknown", chatHas("boss 1/?: Somebody (encounter 20), last boss: unknown"))
check("unknown to the journal: not complete inside", not ns.Runs.Current().complete)
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()
EJ.mapID = 1001
noErrors("run complete")

-- Leaving the instance: a ghost keeps the run, a short trip or a quick return resumes it ----
PLAYER_GHOST = false
INSTANCE = { name = "Kloster", type = "party", id = 195 }
FireEvent("ZONE_CHANGED_NEW_AREA")
local run4 = ns.Runs.Current()
check("run 4 started", run4 ~= nil and run4.instanceID == 195)
PLAYER_GHOST = true
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()
check("a ghost outside does not end the run", ns.Runs.Current() == run4)
INSTANCE = { name = "Kloster", type = "party", id = 195 }
FireEvent("ZONE_CHANGED_NEW_AREA")
PLAYER_GHOST = false
FireEvent("PLAYER_UNGHOST")
check("back inside after the corpse run: the same run", ns.Runs.Current() == run4)
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
INSTANCE = { name = "Kloster", type = "party", id = 195 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()
check("back within the grace period: the run goes on", ns.Runs.Current() == run4)
PLAYER_GHOST = true
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
PLAYER_GHOST = false
FireEvent("PLAYER_ALIVE")                                  -- the spirit healer, outside
check("alive outside after a res: still the grace period", ns.Runs.Current() == run4)
RunAllTimers()
check("the run ends after the grace period", ns.Runs.Current() == nil and ns.Runs.Last() == run4)
INSTANCE = { name = "Kloster", type = "party", id = 195 }
FireEvent("ZONE_CHANGED_NEW_AREA")
check("re-entering soon resumes the run", ns.Runs.Current() == run4 and run4.stop == nil)
INSTANCE = { name = "Westfall", type = "none", id = 0 }
FireEvent("ZONE_CHANGED_NEW_AREA")
RunAllTimers()
check("and it ends again on leaving", ns.Runs.Current() == nil)
noErrors("leaving and coming back")

-- The opponent is never the zone ------------------------------------------------------------
local ctxFight = { zone = "Wald von Elwynn", players = {
    A = { guid = "A", name = "Anna Eins", short = "Anna", takenSpells = { { caster = "Hogger", amount = 900 }, { caster = "Kobold", amount = 100 } }, recap = {} },
} }
eq("context: the hardest hitter", ns.Verdict.Context(ctxFight), "Hogger")
ctxFight.players.A.takenSpells = {}
eq("context: no enemy known", ns.Verdict.Context(ctxFight), "die Mobs")
eq("context for lists may name the zone", ns.Verdict.Context(ctxFight, true), "Wald von Elwynn")
ctxFight.players.A.recap = { { source = "Defias-Bandit", amount = 300 }, { event = "ENVIRONMENTAL_DAMAGE", env = "Drowning", amount = 500 } }
eq("context: the recap's attacker, not the water", ns.Verdict.Context(ctxFight), "Defias-Bandit")

-- Chat lockdown (inside an instance) ------------------------------------------------
LOCKDOWN = true
NOW = NOW + 200
SENT = {}
CHAT = {}
ask(SECRET, SECRET)
eq("secret chat ignored", #SENT, 0)
ask("Did I mess up?", "Alice Wonder")
eq("lockdown: nothing sent", #SENT, 0)
ask("Did I mess up?", "Maldö Bloodfury")
eq("lockdown: nothing sent for me either", #SENT, 0)
check("lockdown: answered locally", chatHas("Maldö"))
check("lockdown: explained in the question's language", chatHas("locked"))
SlashCmdList.MALDOESDIMU("say")
check("lockdown: say falls back to local", chatHas("Stattdessen lokal"))
noErrors("lockdown")
LOCKDOWN = false

-- /dimu say posts to the group
NOW = NOW + 200
SENT = {}
CHAT = {}
SlashCmdList.MALDOESDIMU("say")
check("say posts my verdict", #SENT >= 1 and SENT[1].text:find("Maldö", 1, true) ~= nil)
check("say confirms", chatHas("gepostet"))
local before = #SENT
SlashCmdList.MALDOESDIMU("say who")
eq("say who posts one line when nobody messed up", #SENT, before + 1)
SlashCmdList.MALDOESDIMU("optout")
eq("optout toggled", ns.db.optOut, true)
check("optout broadcast", ADDON_SENT[#ADDON_SENT].text == "OPTOUT\t1")
SlashCmdList.MALDOESDIMU("optout")
noErrors("say")

-- PvP: inactive --------------------------------------------------------------------
INSTANCE.type = "pvp"
NOW = NOW + 200
SENT = {}
FireEvent("PLAYER_REGEN_DISABLED")
check("no fight in pvp", not ns.Collector.InFight())
ask("Did I mess up?", "Alice Wonder")
eq("no answers in pvp", #SENT, 0)
INSTANCE.type = "none"

-- No meter data at all and the window off: fight stored without details, user asked once ------
CVARS.damageMeterEnabled = "0"
METER.sessions = {}
METER.sources = {}
ns.meterSeenData = nil
CHAT = {}
NOW = NOW + 200
FireEvent("PLAYER_REGEN_DISABLED")
NOW = NOW + 10
FireEvent("PLAYER_DEAD")
FireEvent("PLAYER_REGEN_ENABLED")
RunAllTimers()
eq("fight without meter stored", ns.lastFight.noMeter, "nosession")
check("meter warning shown", chatHas("Damage Meter"))
eq("meter dialog shown", SHOWN_POPUPS[#SHOWN_POPUPS], "MALDOESDIMU_METER_OFF")
eq("death still recorded", ns.lastFight.players["Player-1"].died, true)
local dialog = StaticPopupDialogs.MALDOESDIMU_METER_OFF
check("dialog has three buttons", dialog.button1 == "Einschalten" and dialog.button2 == "Später" and dialog.button3 == "Nicht mehr fragen")
dialog.OnAccept()
eq("dialog button turns the meter on", CVARS.damageMeterEnabled, "1")
check("dialog confirms", chatHas("aktiviert"))
local popups = #SHOWN_POPUPS
CVARS.damageMeterEnabled = "0"
ns.Collector.Finalize({ start = NOW, stop = NOW, duration = 10, roster = ns.Roster.Snapshot(), deaths = {}, casts = {} }, 5)
eq("dialog only once per session", #SHOWN_POPUPS, popups)
dialog.OnAlt()
eq("never again switches the reminder off", ns.db.meterReminder, false)
ns.db.meterReminder = true
CVARS.damageMeterEnabled = "1"
noErrors("meter disabled")

-- Leaving the group -----------------------------------------------------------------
GROUP = "none"
FireEvent("GROUP_LEFT")
FireEvent("GROUP_ROSTER_UPDATE")
check("speaker when alone", ns.Comm.IsSpeaker())
eq("peers reset", ns.Comm.PeerCount(), 1)
SlashCmdList.MALDOESDIMU("clear")
eq("fights cleared", #ns.cdb.fights, 0)
noErrors("end")

-- Own question recognised by GUID even with an unexpected sender format -----------------
CHAT = {}
FireEvent("CHAT_MSG_SAY", "Did I mess up?", "Maldö-SomeRealm", nil, nil, nil, nil, nil, nil, nil, nil, 1, "Player-1")
check("own question recognised by guid", chatHas("fight"))
CHAT = {}
FireEvent("CHAT_MSG_SAY", "Did I mess up?", "Maldö Bloodfury", nil, nil, nil, nil, nil, nil, nil, nil, 2, "Player-9")
eq("same name but another guid is not me", answers(), 0)
CHAT = {}
SlashCmdList.MALDOESDIMU("errors")
check("no errors listed", chatHas("Keine Fehler"))

-- Errors in handlers are reported once, not swallowed ------------------------------------
ns.db.debug = false
CHAT = {}
ns.RegisterEvent("DIMU_TEST_EVENT", function() error("boom") end)
FireEvent("DIMU_TEST_EVENT")
check("handler error reported without debug", chatHas("boom"))
local lines = #CHAT
FireEvent("DIMU_TEST_EVENT")
eq("same error reported once", #CHAT, lines)
CHAT = {}
SlashCmdList.MALDOESDIMU("errors")
check("/dimu errors lists it", chatHas("boom"))

print(failures == 0 and "ALL TESTS PASSED" or (failures .. " TEST(S) FAILED"))
TEST_FAILURES = failures
