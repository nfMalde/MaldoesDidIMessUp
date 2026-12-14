-- Did I messed up? -- English (default locale)
local _, ns = ...
local L = {}
ns.RegisterLocale("enUS", L)

L.TITLE = "Maldö's Did I messed up?"
L.LOADED = "v{version} loaded. /dimu for help. After a fight, ask: Did I mess up?"
-- Every announcement must contain "Did I messed up?" and "active" (other addons recognize it) and "!messedup".
L.ANNOUNCE = {
	"Maldö's Did I messed up? (DIMU) is active ({count} of {size} have it). Ask whether you messed up a fight, if you dare. Type !messedup or whisper me !messedup for info and options.",
	"Maldö's Did I messed up? (DIMU) is active ({count} of {size} have it). Every death gets a second opinion, just ask. Type !messedup or whisper me !messedup for info and options.",
	"Maldö's Did I messed up? (DIMU) is active ({count} of {size} have it). Die carefully, then ask who messed up. Type !messedup or whisper me !messedup for info and options.",
}
-- Instance runs
L.RUN_OFFER = {
	"Instance done. Want the scoreboard of who messed up how often? Say yes.",
	"Out again, mostly alive. Scoreboard? Say yes.",
	"Dungeon over. I kept count. Say yes if you want names.",
}
L.RUN_HEAD = {
	"Scoreboard for {name} ({bosses}, {fights} fights, {wipes} wipes):",
	"{name}, the bill: {bosses}, {fights} fights, {wipes} wipes.",
}
L.RUN_BOSSES_OF = "{killed} of {total} bosses"
L.RUN_BOSSES = "{killed} bosses"
L.RUN_ENTRY = "{name} {count}x messed up"
L.RUN_DEATHS = "{n} deaths"
L.CTX_NONE = "the mobs"   -- the opponent when no enemy name is known
L.RUN_ADDS = "{n} adds"
L.RUN_AWARD = {
	"Honorary trophy: {name}, {count} times. Applause.",
	"Most valuable floor tile: {name}. {count} verdicts, zero regrets.",
	"{name} carried. The blame, that is. {count} times.",
}
L.RUN_CLEAN = {
	"Nobody messed up. I am almost disappointed.",
	"A clean run. Suspicious, but I will allow it.",
}
L.RUN_NONE = "No instance run recorded yet."
L.RUN_LAST_BOSS = "That was the last boss. In a group I offer the scoreboard as soon as everybody is out of combat and the chat allows it; /dimu run shows it right now."

-- Chat replies
L.CHAT_HELP = "Ask after a fight: 'Did I mess up?', 'Did <Name> mess up?', 'Did #<n> mess up?', 'Who messed up?'. 'Why?' after an answer gives details. !messedup list = numbers, options = rules, run = scoreboard."
L.CHAT_USERS = "'Did I messed up?' is active for {count} of {size}: {list}"
L.DETAIL_STATS = "{name} vs. {boss} ({secs}s): damage {dmg}, healing {heal}, taken {taken}, avoidable {avoidable} ({pct}%), interrupts {interrupts}, dispels {dispels}."
L.DETAIL_DEATH = "Died after {at}s to {killer}. Last hits: {events}. Most damage from: {spells}."
L.DETAIL_SURVIVED = "Survived. Most damage from: {spells}."
L.DETAIL_FINDINGS = "Findings: {list}."
L.DETAIL_NO_FINDINGS = "Findings: none."
L.DETAIL_AVOIDABLE = "avoidable"
L.DETAIL_NONE = "none"
L.DETAIL_PULL = "Pull: {name} ({how}){adds}."
L.DETAIL_ADDS = ", adds pulled by {list}"
L.PULL_HOW_THREAT = "first aggro"
L.PULL_HOW_COMBAT = "first in combat"
-- Class quips after a pull finding. {name} and {class} are available.
L.PULL_QUIPS = {
	HUNTER = { "Typical hunter.", "The pet did it. The pet always does it.", "Feign Death does not undo a pull, {name}." },
	MAGE = { "A mage with initiative. Bold.", "Blink was meant for leaving, {name}, not for arriving." },
	WARLOCK = { "The imp has opinions and acts on them.", "Summoning demons is fine, {name}. Summoning the whole room is not." },
	ROGUE = { "Stealth. Right up until it wasn't.", "A rogue opening is supposed to be quiet, {name}." },
	PRIEST = { "The healer pulled. Faith is strong in {name}.", "Smite is a choice, {name}. Usually a poor one." },
	PALADIN = { "Consecration is not a greeting, {name}.", "A paladin with a plan and no tank. Classic." },
	WARRIOR = { "A warrior charges. Nobody said where.", "Charge has no undo button, {name}." },
	DRUID = { "Moonfire. Of course it was Moonfire.", "The bear was elsewhere, {name}. The cat was not." },
	SHAMAN = { "The totem stands where it wants, {name}.", "Lightning Bolt first, questions later." },
	DEFAULT = { "Somebody had to start, {name}. It did not have to be you.", "Bold strategy, {name}." },
}
L.RULE_SHORT = {
	DIED_AVOIDABLE = "{pct}% avoidable damage ({spell})",
	DIED_NO_DEFENSIVE = "ready and unused: {spell}",
	DIED_NO_CONSUMABLE = "{secs}s below half health without potion, bandage or healthstone",
	DIED_BURST = "burst of {pct}% in {secs}s from {killer}, no fault",
	DIED_SLOW = "{secs}s below half health, healing missing",
	DIED_ENVIRONMENT = "died to {cause}, no enemy involved",
	HEALER_LOW = "healing {pct}% of the other healers' average",
	STOOD_IN_FIRE = "{pct}% avoidable damage ({spell}), survived",
	LOW_OUTPUT = "damage {pct}% of the group's average",
	PULLED = "pulled first, not the tank",
	TANK_PULLED = "pulled as the tank",
	PULLED_ADDS = "pulled {count} add(s)",
}
L.OR = "or"
-- Deaths without an enemy: the cause as a noun, and a quip per cause (DEFAULT = unknown)
L.ENV_CAUSE = {
	DROWNING = "drowning",
	FALLING = "falling",
	FATIGUE = "fatigue",
	FIRE = "fire",
	LAVA = "lava",
	SLIME = "slime",
	DEFAULT = "the scenery",
}
L.ENV_QUIPS = {
	DROWNING = {
		"No cooldown in the game beats water. Surfacing does.",
		"The blue bar was your breath, {name}, not a decoration.",
		"Fish breathe water. You are not a fish.",
		"Not even Shield Wall works against water.",
	},
	FALLING = {
		"Gravity: undefeated since launch.",
		"The ground was faster, {name}.",
		"There are stairs, {name}. And paths. And Slow Fall.",
	},
	FATIGUE = {
		"The fatigue bar means: turn around, {name}.",
		"Deep water: the one place where 'keep swimming' is the wrong answer.",
	},
	FIRE = {
		"Fire is hot. Not a new discovery.",
		"Standing in fire is a choice, {name}. Not a good one.",
	},
	LAVA = {
		"Lava is not a hot tub, {name}.",
		"Lava: the oldest trap in the world, and it still works.",
	},
	SLIME = {
		"The green stuff was not bath foam, {name}.",
		"Slime: harmless to look at, deadly to stand in.",
	},
	DEFAULT = {
		"No enemy needed. Impressive, in a way.",
	},
}
-- The hint after "a defensive was ready": per death type, per class with DEFAULT as fallback
L.DEF_TIPS = {
	kite = {
		WARRIOR = {
			"Or Hamstring it and walk. Warriors are allowed to kite too.",
			"Or Hamstring, then step out between its swings. Kiting works with a sword too.",
		},
		HUNTER = {
			"Or Concussive Shot, Wing Clip and distance. Kiting is literally your job.",
			"Or let the pet take it and walk. The pet can die. You cannot.",
		},
		MAGE = {
			"Or Frost Nova, Blink, Cone of Cold and walk. Mages invented kiting.",
			"Blink also breaks stuns and roots. Keep it for that, then walk.",
		},
		ROGUE = {
			"Or Gouge, step back and bandage. Rogues do not have to die with dignity.",
			"Gouge plus bandage is not a trick, it is the class. And never run out of bandages.",
		},
		DRUID = "Or Entangling Roots and walk away, or Bear Form and let the fur do the work.",
		SHAMAN = "Or Earthbind Totem, a low-rank Frost Shock and walk. The totem is not decoration.",
		PALADIN = {
			"Or Hammer of Justice and heal yourself during the stun.",
			"Divine Shield lasts about as long as a leash. With it you can leave any fight, and even bandage inside it.",
		},
		PRIEST = {
			"Or Psychic Scream and bandage while it runs.",
			"Shield before you cast, so no hit pushes your heal back.",
		},
		WARLOCK = {
			"Or Fear, Drain Life, and let the pet take the hits.",
			"The Voidwalker tanks, you don't. When it is about to die: Sacrifice.",
		},
		DEFAULT = "Or simply walk away. Kiting is free.",
	},
	many = {
		WARRIOR = {
			"Against that many: back to the wall, Intimidating Shout, and fewer mobs per pull.",
			"Intimidating Shout, then bandage. The main target only cowers, so do not hit it.",
		},
		HUNTER = {
			"Feign Death drops them all. Then a trap, then they belong to the tank.",
			"Several mobs: Feign Death first. Traps only work out of combat, so FD, then trap.",
		},
		MAGE = "Frost Nova and walk. Several mobs on a mage is a plan, not a fight.",
		ROGUE = {
			"Vanish drops them all. Pride is not a defensive.",
			"Sap, Blind, Gouge: turn the pack into single fights before it turns you into a corpse.",
		},
		PRIEST = {
			"Fade first, Psychic Scream second, and stand next to the tank.",
			"Shadow Word: Pain on all of them, then Psychic Scream. Fear juggling is a real technique.",
		},
		PALADIN = "Several healers or casters on you: stun one with Hammer of Justice, or leave. You have no interrupt.",
		DEFAULT = "Too many mobs on you: pull smaller, back to the wall, or run to the tank.",
	},
	burst = {
		DEFAULT = {
			"Press it before the big hit, not after. Nobody reacts from the floor.",
			"Big hits are announced. Cooldown first, then the hit, not the other way round.",
		},
	},
	caster = {
		WARRIOR = "Against casters: Shield Bash or Pummel, then they hit with sticks like everybody else.",
		ROGUE = "Kick the caster. That is what it is for.",
		MAGE = "Counterspell the caster, or a Ward against its school.",
		SHAMAN = "Earth Shock interrupts, Grounding Totem eats a spell. Both were there.",
		DEFAULT = "Against casters: interrupt, break line of sight or step out of range.",
	},
}
L.CHAT_OPTIONS = "Rules: one answer per {global}s, {requester}s per asker. Questions about others: once per {third}s per asker and once per {target}s per person. Anyone can opt out with /dimu optout."
L.CHAT_LIST = "Numbers: {list}"
L.CHAT_LAST = "Last fight: {ctx}, {secs}s, {deaths} death(s)."
-- Chat replies with several variants; each variant keeps one marker word (fight, data, know,
-- Patience, somebody else, yourself, public, peace) so the tests and the players recognise them.
L.NO_FIGHT = {
	"I have no recorded fight yet.",
	"No fight, no verdict. Go kill something, then we talk.",
	"Nothing recorded. Either you are peaceful people or I slept through the fight.",
}
L.NO_DATA_PLAYER = {
	"I have no data about {name} for the last fight.",
	"{name}? No data from the last fight. Either absent or invisible. Both are suspicious.",
}
L.UNKNOWN_PLAYER = {
	"I don't know who '{name}' is. Try !messedup list.",
	"'{name}'? Never heard of them. I know who is in the group, see !messedup list.",
}
-- Whispered question from somebody who was never in a group or fight with us (marker: know)
L.STRANGER = {
	"I don't know you. No idea whether you messed something up!",
	"Who are you? I don't know you, {name}. Whatever you messed up, you messed it up without me.",
	"I only judge people I know. We never fought together, so: probably guilty, but unproven.",
	"Never seen you in a fight. I don't know you, but statistically you messed something up today.",
	"Nice try, {name}. I don't know you. Join the group, die in front of me, then we talk.",
}
L.THROTTLED = {
	"Patience. Ask again in {secs}s.",
	"Patience is a virtue. Yours gets rewarded in {secs}s.",
	"Patience, {secs}s to go. I am a judge, not a vending machine.",
}
L.THROTTLED_THIRD = {
	"You asked about somebody else a moment ago. Questions about others again in {secs}s.",
	"One accusation at a time. You asked about somebody else just now, the next one in {secs}s.",
}
L.THIRD_PARTY_OFF = {
	"I only answer questions about yourself.",
	"I do not talk about others. Ask about yourself, that is exciting enough.",
}
L.OPTED_OUT = {
	"{name} asked not to be judged in public. Respected.",
	"{name} has left the public pillory. Smart. I keep quiet.",
}
L.TARGET_COOLDOWN = {
	"{name} was judged a moment ago. Give them {secs}s of peace.",
	"{name} has had enough for now. {secs}s of peace, then gladly again.",
}
L.UNKNOWN_KILLER = "something unpleasant"
L.WIPE_OFFER = {
	"Wipe. Want to know who messed up? Say yes.",
	"Well, that went great. Shall I name names? Say yes.",
	"Everybody's dead. Curious who messed up? Say yes.",
	"A clean wipe. Say yes if you want the culprit.",
	"Floor inspection complete, everyone passed. Want the verdict? Say yes.",
}
L.WIPE_SET = "Wipe offer: {state}, at most every {secs}s."
L.UNKNOWN_SPELL = "something avoidable"

-- Local messages
L.METER_OFF = "No combat data arrived from the game's Damage Meter. If no other meter addon is running, turn on the built-in Damage Meter under Options > Gameplay > Combat or type /dimu meter."
L.METER_ON = "Built-in Damage Meter window turned on. Analysis works from the next fight on."
L.METER_UNAVAILABLE = "The game's Damage Meter is not available on this client."
L.METER_POPUP = "Did I messed up? reads the game's Damage Meter, but no combat data arrived from the last fight and the built-in meter window is switched off.\n\nTurn the built-in Damage Meter on now? (Options > Gameplay > Combat does the same. Not needed if another meter addon is already running.)"
L.METER_DATA_YES = "data received"
L.METER_DATA_NO = "no data yet"
L.METER_WINDOW_ON = "Blizzard window on"
L.METER_POPUP_ENABLE = "Turn it on"
L.METER_POPUP_LATER = "Later"
L.METER_POPUP_NEVER = "Don't ask again"
L.LOCKDOWN_LOCAL = "Addon chat is locked inside this instance. I answer only you here; the group debrief works again outside."
L.NOT_SPEAKER = "{name}'s addon is the speaker for this group. I stay quiet in chat and answer you locally."
L.DEATH_LOCAL = {
	"You died ({ctx}). Verdict:",
	"Dead ({ctx}). Verdict, before you ask:",
	"Welcome back from the floor ({ctx}). Verdict:",
}
L.FIGHT_SKIPPED_NO_METER = "Fight recorded without details ({why})."
L.STATUS = "Enabled: {enabled} | Meter: {meter} | Chat lockdown: {lockdown} | Speaker: {speaker} | Group members with DIMU: {peers} | PvP: {pvp} | Humor: {humor} | Language: {lang}"
L.COOLDOWNS_SET = "Cooldowns: global {global}s, per asker {requester}s, about others {third}s, per person {target}s."
L.TOGGLED = "{what}: {state}"
L.ON = "on"
L.OFF = "off"
L.HUMOR_SET = "Humor level: {level}"
L.LANG_SET = "Language: {lang}"
L.FIGHT_LINE = "#{id} {time} {ctx} - {secs}s, {deaths} death(s), {players} players"
L.NO_FIGHTS = "No fights recorded yet."
L.UNKNOWN_COMMAND = "Unknown command. /dimu help"
L.ERROR_SEEN = "Error in {context}: {message} (shown once; /dimu errors lists all)"
L.ERRORS_NONE = "No errors this session."
L.FIGHTS_CLEARED = "Recorded fights cleared."
L.SPELLS_ON = "Printing your spell casts now. Use it to collect spell IDs for Data/Spells.lua."
L.POSTED = "Posted to {channel}."
L.NOT_POSTED = "Could not post to the group ({why}). Shown locally instead."

L.HELP = {
	"/dimu me              - verdict about you for the last fight (local)",
	"/dimu who             - who messed up in the last fight (local)",
	"/dimu why [name|#n]   - the details behind a verdict (local)",
	"/dimu run             - scoreboard of the current or last instance run (local)",
	"/dimu <name> | #n     - verdict about a group member (local only)",
	"/dimu say [me|who]    - post the verdict to the group chat",
	"/dimu up              - tell the group that the addon is running and listening",
	"/dimu last            - summary of the last fight",
	"/dimu fights          - list recorded fights",
	"/dimu list            - group numbers for 'Did #n mess up?'",
	"/dimu status          - meter, lockdown and speaker status",
	"/dimu peers           - who in the group has the addon",
	"/dimu meter           - enable the built-in Damage Meter",
	"/dimu toggle          - enable or disable the addon",
	"/dimu announce [join|full|ready|grow] - announcement on/off, when it comes, or also as the group grows",
	"/dimu humor <serious|normal|snarky>",
	"/dimu lang <auto|enUS|deDE>",
	"/dimu prefix <text|none> - the tag in front of group chat lines (default [DIMU])",
	"/dimu cd <global> <asker> <others> <person>  - cooldowns in seconds",
	"/dimu optout          - toggle: others' DIMU may not judge you in public",
	"/dimu others          - toggle answering questions about other players",
	"/dimu whisper         - toggle answering whispered questions",
	"/dimu auto            - toggle automatic group verdicts after deaths",
	"/dimu wipe [seconds]  - toggle the wipe offer, or set its cooldown",
	"/dimu runoffer        - toggle the scoreboard offer after an instance",
	"/dimu spells          - toggle printing your own spell casts",
	"/dimu options         - open the settings panel",
	"/dimu clear           - delete recorded fights",
	"/dimu errors          - list the errors of this session",
	"/dimu debug           - toggle debug output (shows why a chat line was or was not answered)",
}

-- Settings panel
-- The Maldö front page of the settings (About.lua)
L.S_PAGE = "Settings"
L.ABOUT_SUBTITLE = "Fight analysis with attitude. Ask in chat after a fight."
L.ABOUT_HOWTO = "After a fight, ask in |cffffa463/s|r, |cffffa463/p|r or |cffffa463/i|r, or whisper (|cffffa463/w|r) someone who runs the addon: |cffffa463Did I mess up?|r, |cffffa463Did Bob mess up?|r or |cffffa463Who messed up?|r\n|cffffa463!messedup|r in the same chats gives info, group numbers and rules, e.g. |cffffa463/s !messedup|r or |cffffa463/w Bob !messedup|r.\nIn a group the answer goes to the group chat when the game allows it, otherwise only to you. A whisper is answered by whisper.\n|cffffa463/dimu|r lists every command."
L.ABOUT_OPEN_SETTINGS = "Open the settings"
L.OPT_SUPPORT = "Support Maldö"
L.OPT_SUPPORT_HINT = "This addon is free. A donation is voluntary and gives you no perks."
L.LINK_DONATE = "Donate"
L.LINK_DONATE_TIP = "Donate with %s"
L.LINK_FOLLOW_TIP = "Maldö on %s"
L.LINK_COPY_HINT = "Press Ctrl+C to copy the link, then paste it into your browser."
L.S_ENABLED = "Enabled"
L.S_ENABLED_TT = "Record fights and answer questions."
L.S_ANSWER_GROUP = "Answer in group chat"
L.S_ANSWER_GROUP_TT = "Post answers to party or raid chat when the game allows it. Otherwise answers stay local."
L.S_WHISPERS = "Answer whispers"
L.S_WHISPERS_TT = "Answer questions whispered to you, by whisper. Players you never grouped or fought with get a joke instead of a verdict."
L.S_THIRD = "Answer questions about others"
L.S_THIRD_TT = "Allow 'Did <Name> mess up?'. Protected by extra cooldowns and the opt-out."
L.S_THROTTLE_NOTICE = "Tell askers about cooldowns"
L.S_THROTTLE_NOTICE_TT = "Whisper a short notice to a group member whose question hit a cooldown (at most one notice per asker every 20 s). Your own blocked questions are always explained to you."
L.S_ANNOUNCE = "Announce in new groups"
L.S_ANNOUNCE_TT = "Post a short notice in a new group that the addon is active and how to ask it."
L.S_ANNOUNCE_WHEN = "Announce when"
L.S_ANNOUNCE_WHEN_TT = "The moment of the first announcement in a group. If the game blocks addon chat at that moment (inside an instance), it follows once the chat is free again."
L.ANNOUNCE_WHEN_JOIN = "On joining"
L.ANNOUNCE_WHEN_FULL = "When the group is full (5)"
L.ANNOUNCE_WHEN_READY = "At the first ready check"
L.S_ANNOUNCE_GROW = "Announce again as the group grows"
L.S_ANNOUNCE_GROW_TT = "Post the notice again when the group reaches 5, 10, 20 or 40 members, for the newcomers."
L.ANNOUNCE_SET = "Announcement: {state}, {when}, again as the group grows: {grow}."
L.S_AUTO = "Automatic verdict after deaths"
L.S_AUTO_TT = "Sometimes post a verdict to the group automatically after a fight with deaths."
L.S_RUN_OFFER = "Offer the scoreboard after an instance"
L.S_RUN_OFFER_TT = "When the group leaves a dungeon or raid, ask whether they want the tally of who messed up how often."
L.S_WIPE_OFFER = "Offer the verdict after a wipe"
L.S_WIPE_OFFER_TT = "After a wipe, ask the group whether they want to know who messed up. The first yes gets the answer."
L.S_CD_WIPE = "Wipe offer cooldown (s)"
L.S_CD_WIPE_TT = "Minimum time between two wipe offers."
L.S_OPTOUT = "Opt out of public judgement"
L.S_OPTOUT_TT = "Other players' DIMU will not answer questions about you."
L.S_METER_REMINDER = "Remind me when no meter data arrives"
L.S_METER_REMINDER_TT = "Show a dialog with a button to turn on the game's built-in Damage Meter when a fight ends without data and the meter window is off."
L.S_PREFIX = "Chat prefix"
L.S_PREFIX_TT = "Shown in front of every line the addon posts to the group or whispers, so everybody knows it is the addon talking. /dimu prefix <text> sets any text."
L.PREFIX_NONE = "none"
L.PREFIX_SET = "Chat prefix: {prefix}"
L.S_HUMOR = "Humor level"
L.S_HUMOR_TT = "How the verdicts are phrased."
L.S_LANG = "Language"
L.S_LANG_TT = "Language of the chat replies."
L.S_CD_GLOBAL = "Global cooldown (s)"
L.S_CD_GLOBAL_TT = "Minimum time between two answers, regardless of who asks."
L.S_CD_REQ = "Cooldown per asker (s)"
L.S_CD_REQ_TT = "Minimum time between two answers for the same asker."
L.S_CD_THIRD = "Cooldown for questions about others (s)"
L.S_CD_THIRD_TT = "How often one asker may ask about other people."
L.S_CD_TARGET = "Cooldown per judged person (s)"
L.S_CD_TARGET_TT = "How often the same person may be judged in public."
L.S_CD_ANNOUNCE = "Announcement cooldown (s)"
L.S_CD_ANNOUNCE_TT = "Minimum time between two group announcements."
L.S_KEEP = "Fights to keep"
L.S_KEEP_TT = "Number of analyzed fights kept per character."
L.HUMOR_SERIOUS = "Serious"
L.HUMOR_NORMAL = "Normal"
L.HUMOR_SNARKY = "Snarky"
L.LANG_AUTO = "Automatic"

-- Verdict templates. Placeholders: {name} {boss} {pct} {spell} {secs} {killer} {cause}
L.V = {
	DIED_AVOIDABLE = {
		serious = {
			"{name} died against {boss}: {pct}% of the damage taken was avoidable, mostly {spell}. That one is on you.",
		},
		normal = {
			"{name} vs. {boss}: {pct}% of the damage taken was avoidable ({spell}). Yes. You messed up.",
			"{spell} is not a buff, {name}. {pct}% avoidable damage against {boss}. Verdict: messed up.",
			"{name} and {spell} against {boss}: a love story with a bad ending. {pct}% avoidable. Messed up.",
		},
		snarky = {
			"{name} ate {pct}% avoidable damage from {spell} and is now floor decoration near {boss}. Messed up? Thoroughly.",
			"The glowing stuff was not a healing circle, {name}. {pct}% avoidable damage. Case closed.",
			"{pct}% avoidable damage. {name}, the ground near {boss} has a color code, and it does not mean 'stand here'.",
			"{spell}. Again. {name}, the pattern is not subtle. {pct}% avoidable, verdict: messed up.",
		},
	},
	DIED_NO_DEFENSIVE = {
		serious = {
			"{name} died against {boss}. Ready and unused: {spell}.",
		},
		normal = {
			"{name}, off cooldown and ready: {spell}. The buttons work, I checked. Messed up.",
			"Against {boss}, {spell} would have bought {name} time. It stayed on the bar. Messed up.",
			"Ready and waiting: {spell}. {boss} was not impressed by the hesitation, {name}. Messed up.",
		},
		snarky = {
			"{spell}: greetings from the action bar, {name}. Ready the whole time. You were not.",
			"Somewhere a keybind is crying, {name}. {spell}, unused. {boss} sends thanks.",
			"{name} died with a full toolbox. {spell}. Never opened.",
		},
	},
	DIED_NO_CONSUMABLE = {
		serious = {
			"{name} died slowly against {boss} ({secs}s below half health) without a potion, bandage or healthstone.",
		},
		normal = {
			"{name} spent {secs}s below half health against {boss} and never touched a potion. Bags are not just for loot.",
		},
		snarky = {
			"{secs} seconds of slow death, zero potions. {name}, your bags called. They feel unused.",
		},
	},
	DIED_BURST = {
		serious = {
			"{name} lost {pct}% health within {secs}s to {killer}. There was little to be done.",
		},
		normal = {
			"{name} got deleted by {killer}: {pct}% in {secs}s. Not your fault. Blame {boss}.",
			"That was {killer} doing {pct}% in {secs}s. {name} did not mess up. {boss} did.",
		},
		snarky = {
			"{killer} hit {name} for {pct}% in {secs}s. You didn't mess up, you just met {boss}'s opinion of you.",
			"{pct}% in {secs}s from {killer}. {name} did not mess up. {boss} simply has no manners.",
		},
	},
	DIED_SLOW = {
		serious = {
			"{name} died slowly against {boss} ({secs}s below half health). Healing was late or missing.",
		},
		normal = {
			"{name} spent {secs}s below half health before dying to {boss}. Someone with a healing spell was busy elsewhere.",
			"{secs}s of slowly turning into scenery near {boss}. {name} did not mess up, the healing did.",
		},
		snarky = {
			"{secs} seconds of 'surely the healer saw that'. Spoiler, {name}: they did not.",
		},
	},
	DIED_ENVIRONMENT = {
		serious = {
			"{name} died to {cause}, not to an enemy. Nothing in the fight did that.",
		},
		normal = {
			"Cause of death: {cause}. Not the mobs, not the healer. {name}, that one is all yours.",
			"{name} died, and no enemy had anything to do with it. Cause of death: {cause}. Messed up.",
		},
		snarky = {
			"Cause of death: {cause}. {name} found a way to die that needs no enemy at all.",
			"No mob, no boss, no excuse. Cause of death: {cause}, {name}.",
			"The mobs were ready for a fight, {name}. The winner was {cause} anyway. Messed up, creatively.",
		},
	},
	HEALER_LOW = {
		serious = {
			"{name} healed {pct}% of the other healers' average while people died against {boss}.",
		},
		normal = {
			"{name} healed for {pct}% of what the other healers did while the floor collected bodies. Messed up a little.",
		},
		snarky = {
			"Healing output of {name}: {pct}% of average. The group died of natural causes. Namely {name}.",
			"{name} healed {pct}% of average. The bodies near {boss} would like a word, if they could.",
		},
	},
	STOOD_IN_FIRE = {
		serious = {
			"{name} did not mess up against {boss}. A tip: {pct}% of the damage taken was avoidable ({spell}); stepping out saves the healer's mana.",
		},
		normal = {
			"Not messed up, {name}. Friendly advice though: {pct}% of your damage taken came from {spell}. Step out next time and the healer will love you.",
			"{name} came through {boss} fine. One tip: {spell} made up {pct}% of the damage taken, and it can be dodged.",
		},
		snarky = {
			"{name} survived, so no verdict. But {spell} was {pct}% of the damage taken. The healer saw it. The healer remembers.",
			"Not messed up, {name}. Just a gentle hint from your healer's mana bar: {spell}, {pct}%. Move your feet.",
		},
	},
	LOW_OUTPUT = {
		serious = {
			"{name} did not mess up against {boss}. A tip: the damage was {pct}% of the group's average; there is room to grow.",
		},
		normal = {
			"Nothing messed up, {name}. Your damage was {pct}% of the group's average, though. A look at the rotation could pay off.",
			"{name} got through {boss} fine. Friendly hint: {pct}% of the average damage. Every button counts.",
		},
		snarky = {
			"No verdict for {name}. But {pct}% of the average damage? {boss} barely noticed you. Next time, a few more buttons.",
			"Not messed up, {name}. Gentle hint: {pct}% of the average damage. The auto attack is in the spellbook. Page one.",
		},
	},
	CLEAN = {
		serious = {
			"{name} did nothing wrong against {boss}.",
		},
		normal = {
			"{name} did not mess up against {boss}. Clean sheet.",
			"Nothing on {name}. Against {boss}, that counts as a win.",
		},
		snarky = {
			"{name} messed up nothing against {boss}. Suspicious, but the data agrees.",
			"{name} did everything right against {boss}. I will keep watching.",
			"{name}: nothing to report against {boss}. I am as surprised as you are.",
		},
	},
	EXONERATED = {
		serious = {
			"{name} died against {boss} to {killer}. No mistake found.",
		},
		normal = {
			"{name} died to {killer} against {boss}, but I found no mistake. Sometimes the boss just wins.",
			"{killer} killed {name} against {boss}, and the data finds no fault. Blame the dice.",
		},
		snarky = {
			"{name} died to {killer}. Not messed up, just unlucky. Or {boss} cheated.",
			"{killer} got {name}. The data says 'not your fault'. The data is generous today.",
		},
	},
	GROUP_NOBODY = {
		serious = {
			"No mistakes found against {boss}.",
		},
		normal = {
			"Nobody messed up against {boss}. Boring, but true.",
			"No culprit against {boss}. {boss} was simply better. For now.",
		},
		snarky = {
			"Nobody messed up against {boss}. I checked twice. Disappointing.",
		},
	},
	GROUP_WORST = {
		serious = {
			"Most significant mistake against {boss}: {name}.",
		},
		normal = {
			"Verdict for {boss}: {name} messed up the most.",
			"{boss} says thanks to {name}. The rest of you were fine.",
		},
		snarky = {
			"And the award for {boss} goes to... {name}. Messed up the most.",
			"Culprit found against {boss}: {name}. Please form an orderly queue for the comments.",
		},
	},
	PULLED = {
		serious = {
			"{name} pulled {boss} first, not the tank. A tip: let the tank open next time.",
		},
		normal = {
			"{name} opened against {boss} before the tank. Not a mistake by itself, but the tank usually likes to go first.",
			"First into {boss}: {name}. Not messed up, but give the tank a head start next time.",
		},
		snarky = {
			"{name} pulled {boss} before the tank. Bold. Not messed up, but the tank is taking notes.",
			"{boss} was opened by {name}, not the tank. Fine this time. The tank's patience is not endless.",
		},
	},
	TANK_PULLED = {
		serious = {
			"{name} pulled {boss} as the tank.",
		},
		normal = {
			"{name} pulled {boss}. As the tank. That is the job.",
		},
		snarky = {
			"{name} pulled {boss}. Tank privilege. Nothing to see here.",
		},
	},
	PULLED_ADDS = {
		serious = {
			"{name} brought {count} extra mob(s) into the fight against {boss}.",
		},
		normal = {
			"{name} invited extra guests to {boss}: {count}. Nobody wanted them. Messed up.",
			"Adds: {count}, courtesy of {name}. {boss} says thanks.",
		},
		snarky = {
			"{name} pulled {count} add(s) against {boss}. The floor thanks you for the company.",
			"Extra friends for {boss}: {count}, brought by {name}. Generous. Fatal.",
		},
	},
	WIPE_ANSWER = {
		serious = {
			"Wipe against {boss}, {deaths} deaths. The verdict:",
		},
		normal = {
			"You asked for it. Wipe against {boss}, {deaths} dead.",
			"Fine, since you insist. {deaths} deaths against {boss}.",
		},
		snarky = {
			"Very well. {deaths} corpses, one culprit. Drumroll.",
			"Brave of you to ask. {boss}, {deaths} deaths, one name.",
		},
	},
}
