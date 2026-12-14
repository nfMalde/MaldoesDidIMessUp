-- Did I messed up? -- Deutsch
local _, ns = ...
local L = {}
ns.RegisterLocale("deDE", L)

L.TITLE = "Maldö's Did I messed up?"
L.LOADED = "v{version} geladen. /dimu für Hilfe. Nach einem Kampf fragen: Hab ich's verbockt?"
-- Jede Ankündigung muss "Did I messed up?" und "aktiv" enthalten (andere Addons erkennen sie daran) und "!messedup".
L.ANNOUNCE = {
	"Maldö's Did I messed up? (DIMU) ist aktiv ({count} von {size} haben es). Frag nach dem Kampf, ob du es verbockt hast, wenn du dich traust. Tippe !messedup oder flüstere mir !messedup für Infos und Optionen.",
	"Maldö's Did I messed up? (DIMU) ist aktiv ({count} von {size} haben es). Jeder Tod bekommt eine zweite Meinung, einfach fragen. Tippe !messedup oder flüstere mir !messedup für Infos und Optionen.",
	"Maldö's Did I messed up? (DIMU) ist aktiv ({count} von {size} haben es). Ab jetzt wird mitgeschrieben, wer es verbockt hat. Tippe !messedup oder flüstere mir !messedup für Infos und Optionen.",
}
-- Instanz-Runs
L.RUN_OFFER = {
	"Instanz durch. Wollt ihr die Bilanz, wer wie oft verkackt hat? Sagt ja.",
	"Wieder draußen, größtenteils lebendig. Bilanz? Sagt ja.",
	"Dungeon vorbei. Ich habe mitgezählt. Sagt ja, wenn ihr Namen wollt.",
}
L.RUN_HEAD = {
	"Bilanz für {name} ({bosses}, {fights} Kämpfe, {wipes} Wipes):",
	"{name}, die Rechnung: {bosses}, {fights} Kämpfe, {wipes} Wipes.",
}
L.RUN_BOSSES_OF = "{killed} von {total} Bossen"
L.RUN_BOSSES = "{killed} Bosse"
L.RUN_ENTRY = "{name} {count}x verbockt"
L.RUN_DEATHS = "{n} Tode"
L.CTX_NONE = "die Mobs"   -- der Gegner, wenn kein Name bekannt ist
L.RUN_ADDS = "{n} Adds"
L.RUN_AWARD = {
	"Ehrenpreis: {name}, {count} Mal. Applaus.",
	"Wertvollste Bodenfliese: {name}. {count} Urteile, null Reue.",
	"{name} hat getragen. Die Schuld nämlich. {count} Mal.",
}
L.RUN_CLEAN = {
	"Niemand hat was verbockt. Ich bin fast enttäuscht.",
	"Ein sauberer Run. Verdächtig, aber ich lasse es durchgehen.",
}
L.RUN_NONE = "Noch kein Instanz-Run aufgezeichnet."
L.RUN_LAST_BOSS = "Das war der letzte Boss. In der Gruppe biete ich die Bilanz an, sobald alle aus dem Kampf sind und der Chat es zulässt; sofort gibt es sie mit /dimu run."

-- Chat-Antworten
L.CHAT_HELP = "Nach dem Kampf: 'Hab ich's verbockt?', 'Hat <Name> verbockt?', 'Hat #<n> verbockt?', 'Wer hat's verbockt?' (auch Englisch). 'Warum?' gibt Details. !messedup list = Nummern, options = Regeln, run = Bilanz."
L.CHAT_USERS = "'Did I messed up?' ist aktiv bei {count} von {size}: {list}"
L.DETAIL_STATS = "{name} gegen {boss} ({secs}s): Schaden {dmg}, Heilung {heal}, erlitten {taken}, vermeidbar {avoidable} ({pct}%), Unterbrechungen {interrupts}, Bannungen {dispels}."
L.DETAIL_DEATH = "Gestorben nach {at}s durch {killer}. Letzte Treffer: {events}. Am meisten Schaden durch: {spells}."
L.DETAIL_SURVIVED = "Überlebt. Am meisten Schaden durch: {spells}."
L.DETAIL_FINDINGS = "Befunde: {list}."
L.DETAIL_NO_FINDINGS = "Befunde: keine."
L.DETAIL_AVOIDABLE = "vermeidbar"
L.DETAIL_NONE = "keine"
L.DETAIL_PULL = "Pull: {name} ({how}){adds}."
L.DETAIL_ADDS = ", Adds gepullt von {list}"
L.PULL_HOW_THREAT = "erste Aggro"
L.PULL_HOW_COMBAT = "zuerst im Kampf"
-- Klassensprüche nach einem Pull-Befund. {name} und {class} stehen bereit.
L.PULL_QUIPS = {
	HUNTER = { "Typisch Hunter halt.", "Das Pet war's. Das Pet ist es immer.", "Totstellen macht keinen Pull rückgängig, {name}." },
	MAGE = { "Ein Magier mit Initiative. Mutig.", "Blinzeln war zum Weglaufen gedacht, {name}, nicht zum Ankommen." },
	WARLOCK = { "Der Wichtel hat eine Meinung und handelt danach.", "Dämonen beschwören ist okay, {name}. Den ganzen Raum beschwören nicht." },
	ROGUE = { "Verstohlenheit. Genau bis zu dem Moment, in dem es vorbei war.", "Eine Schurkeneröffnung soll leise sein, {name}." },
	PRIEST = { "Der Heiler hat gepullt. Der Glaube ist stark in {name}.", "Göttliche Pein ist eine Entscheidung, {name}. Meist eine schlechte." },
	PALADIN = { "Weihe ist keine Begrüßung, {name}.", "Ein Paladin mit Plan und ohne Tank. Klassiker." },
	WARRIOR = { "Ein Krieger stürmt. Wohin, hat keiner gesagt.", "Sturmangriff hat keine Rückgängig-Taste, {name}." },
	DRUID = { "Mondfeuer. Natürlich war es Mondfeuer.", "Der Bär war woanders, {name}. Die Katze nicht." },
	SHAMAN = { "Das Totem steht, wo es will, {name}.", "Erst Blitzschlag, dann Fragen." },
	DEFAULT = { "Irgendwer musste anfangen, {name}. Du musstest es nicht sein.", "Mutige Strategie, {name}." },
}
L.RULE_SHORT = {
	DIED_AVOIDABLE = "{pct}% vermeidbarer Schaden ({spell})",
	DIED_NO_DEFENSIVE = "bereit und ungenutzt: {spell}",
	DIED_NO_CONSUMABLE = "{secs}s unter halber Gesundheit ohne Trank, Verband oder Gesundheitsstein",
	DIED_BURST = "Burst von {pct}% in {secs}s durch {killer}, keine Schuld",
	DIED_SLOW = "{secs}s unter halber Gesundheit, Heilung fehlte",
	DIED_ENVIRONMENT = "Todesursache {cause}, kein Gegner beteiligt",
	HEALER_LOW = "Heilung {pct}% vom Schnitt der anderen Heiler",
	STOOD_IN_FIRE = "{pct}% vermeidbarer Schaden ({spell}), überlebt",
	LOW_OUTPUT = "Schaden {pct}% des Gruppendurchschnitts",
	PULLED = "zuerst gepullt, nicht der Tank",
	TANK_PULLED = "als Tank gepullt",
	PULLED_ADDS = "{count} Add(s) gepullt",
}
L.OR = "oder"
-- Tode ohne Gegner: die Ursache als Hauptwort, und ein Spruch je Ursache (DEFAULT = unbekannt)
L.ENV_CAUSE = {
	DROWNING = "Ertrinken",
	FALLING = "Sturz",
	FATIGUE = "Erschöpfung",
	FIRE = "Feuer",
	LAVA = "Lava",
	SLIME = "Schleim",
	DEFAULT = "Umgebung",
}
L.ENV_QUIPS = {
	DROWNING = {
		"Gegen Wasser hilft keine Abklingzeit. Auftauchen schon.",
		"Der blaue Balken war deine Atemluft, {name}, keine Deko.",
		"Fische atmen Wasser. Du bist kein Fisch.",
		"Nicht mal Schildwall hilft gegen Wasser.",
	},
	FALLING = {
		"Schwerkraft: ungeschlagen seit Release.",
		"Der Boden war schneller, {name}.",
		"Es gibt Treppen, {name}. Und Wege. Und Langsamer Fall.",
	},
	FATIGUE = {
		"Der Erschöpfungsbalken heißt: umdrehen, {name}.",
		"Tiefes Wasser: der einzige Ort, an dem Weiterschwimmen die falsche Antwort ist.",
	},
	FIRE = {
		"Feuer ist heiß. Keine neue Erkenntnis.",
		"Im Feuer stehen ist eine Entscheidung, {name}. Keine gute.",
	},
	LAVA = {
		"Lava ist kein Whirlpool, {name}.",
		"Lava: die älteste Falle der Welt, und sie funktioniert immer noch.",
	},
	SLIME = {
		"Das grüne Zeug war kein Badeschaum, {name}.",
		"Schleim: harmlos anzusehen, tödlich zum Drinstehen.",
	},
	DEFAULT = {
		"Ganz ohne Gegner. Auf eine Art beeindruckend.",
	},
}
-- Der Hinweis nach "eine Verteidigung war bereit": pro Todesart, pro Klasse mit DEFAULT als Rückfall
L.DEF_TIPS = {
	kite = {
		WARRIOR = {
			"Oder Kniesehne drauf und weglaufen. Kiten dürfen Krieger auch.",
			"Oder Kniesehne, dann zwischen seinen Schlägen raus aus der Reichweite. Kiten geht auch mit Schwert.",
		},
		HUNTER = {
			"Oder Erschütternder Schuss, Zurechtstutzen und Abstand. Kiten ist buchstäblich dein Job.",
			"Oder den Begleiter tanken lassen und gehen. Der Begleiter darf sterben. Du nicht.",
		},
		MAGE = {
			"Oder Frostnova, Blinzeln, Kältekegel und weg. Magier haben das Kiten erfunden.",
			"Blinzeln befreit auch aus Betäubungen und Wurzeln. Dafür aufheben, dann weg.",
		},
		ROGUE = {
			"Oder Solarplexus, zurücktreten und verbinden. Schurken müssen nicht würdevoll sterben.",
			"Solarplexus plus Verband ist kein Trick, das ist die Klasse. Und nie ohne Verbände.",
		},
		DRUID = "Oder Wucherwurzeln und weggehen, oder Bärengestalt und das Fell arbeiten lassen.",
		SHAMAN = "Oder Totem der Erdbindung, Frostschock niedrigen Rangs und weg. Das Totem ist keine Deko.",
		PALADIN = {
			"Oder Hammer der Gerechtigkeit und dich im Stun selbst heilen.",
			"Gottesschild hält ungefähr so lange wie ein Leash. Damit kommst du aus jedem Kampf raus und kannst drin sogar verbinden.",
		},
		PRIEST = {
			"Oder Psychischer Schrei und verbinden, während er wegrennt.",
			"Erst Schild, dann zaubern. So verzögert kein Treffer deine Heilung.",
		},
		WARLOCK = {
			"Oder Furcht, Blutsauger und den Begleiter die Schläge kassieren lassen.",
			"Der Leerwandler tankt, nicht du. Wenn er gleich stirbt: Opferung.",
		},
		DEFAULT = "Oder einfach weglaufen. Kiten kostet nichts.",
	},
	many = {
		WARRIOR = {
			"Gegen so viele: Rücken zur Wand, Drohruf und weniger Gegner pro Pull.",
			"Drohruf, dann verbinden. Das Hauptziel kauert nur, also nicht draufhauen.",
		},
		HUNTER = {
			"Totstellen wirft alle ab. Dann eine Falle, dann gehören sie dem Tank.",
			"Mehrere Gegner: erst Totstellen. Fallen gehen nur außerhalb des Kampfes, also erst totstellen, dann Falle.",
		},
		MAGE = "Frostnova und weg. Mehrere Gegner auf einem Magier sind ein Plan, kein Kampf.",
		ROGUE = {
			"Verschwinden wirft alle ab. Stolz ist keine Verteidigung.",
			"Kopfnuss, Blenden, Solarplexus: aus dem Rudel Einzelkämpfe machen, bevor das Rudel dich zur Leiche macht.",
		},
		PRIEST = {
			"Erst Verblassen, dann Psychischer Schrei, und neben dem Tank stehen.",
			"Schattenwort: Schmerz auf alle, dann Psychischer Schrei. Furcht-Jonglieren ist eine echte Technik.",
		},
		PALADIN = "Mehrere Heiler oder Zauberer auf dir: einen mit Hammer der Gerechtigkeit betäuben oder gehen. Du hast keinen Unterbrecher.",
		DEFAULT = "Zu viele Gegner auf dir: kleiner pullen, Rücken zur Wand oder zum Tank laufen.",
	},
	burst = {
		DEFAULT = {
			"Vor dem großen Treffer drücken, nicht danach. Vom Boden aus reagiert niemand.",
			"Große Treffer kündigen sich an. Erst die Abklingzeit, dann der Treffer, nicht umgekehrt.",
		},
	},
	caster = {
		WARRIOR = "Gegen Zauberer: Schildhieb oder Zuschlagen, dann hauen sie mit Stöcken wie alle anderen.",
		ROGUE = "Tritt den Zauberer. Dafür ist der Tritt da.",
		MAGE = "Gegenzauber auf den Zauberer, oder ein Zauberschutz gegen seine Schule.",
		SHAMAN = "Erdschock unterbricht, Totem der Erdung frisst einen Zauber. Beides war da.",
		DEFAULT = "Gegen Zauberer: unterbrechen, Sichtlinie brechen oder aus der Reichweite gehen.",
	},
}
L.CHAT_OPTIONS = "Regeln: eine Antwort pro {global}s, {requester}s pro Fragendem. Fragen über andere: einmal pro {third}s pro Fragendem und einmal pro {target}s pro Person. Jeder kann sich mit /dimu optout ausnehmen."
L.CHAT_LIST = "Nummern: {list}"
L.CHAT_LAST = "Letzter Kampf: {ctx}, {secs}s, {deaths} Tod(e)."
-- Chat-Antworten mit mehreren Varianten; jede Variante behält ein Erkennungswort (Kampf, Daten, kenn,
-- Geduld, jemand anderem, selbst, öffentlich, Ruhe), damit Tests und Spieler sie wiedererkennen.
L.NO_FIGHT = {
	"Ich habe noch keinen Kampf aufgezeichnet.",
	"Kein Kampf, kein Urteil. Geh was töten, dann reden wir.",
	"Kein Kampf aufgezeichnet. Entweder seid ihr friedliche Leute oder ich habe geschlafen.",
}
L.NO_DATA_PLAYER = {
	"Ich habe keine Daten über {name} für den letzten Kampf.",
	"{name}? Keine Daten aus dem letzten Kampf. Entweder abwesend oder unsichtbar. Beides verdächtig.",
}
L.UNKNOWN_PLAYER = {
	"Ich kenne '{name}' nicht. Versuch !messedup list.",
	"'{name}'? Nie gehört. Wen ich kenne, steht in !messedup list.",
}
-- Geflüsterte Frage von jemandem, der nie mit uns in Gruppe oder Kampf war (Erkennungswort: kenn)
L.STRANGER = {
	"Ich kenn dich nicht. Keine Ahnung, ob du was vermasselt hast!",
	"Wer bist du denn? Ich kenn dich nicht, {name}. Was immer du vermasselt hast, du hast es ohne mich vermasselt.",
	"Ich urteile nur über Leute, die ich kenne. Wir haben nie zusammen gekämpft, also: vermutlich schuldig, aber unbewiesen.",
	"Nie in einem Kampf gesehen. Ich kenn dich nicht, aber statistisch hast du heute schon was verbockt.",
	"Netter Versuch, {name}. Ich kenn dich nicht. Komm in die Gruppe, stirb vor meinen Augen, dann reden wir.",
}
L.THROTTLED = {
	"Geduld. Frag in {secs}s noch mal.",
	"Geduld ist eine Tugend. Deine wird in {secs}s belohnt.",
	"Geduld, noch {secs}s. Ich bin ein Richter, kein Automat.",
}
L.THROTTLED_THIRD = {
	"Du hast gerade erst nach jemand anderem gefragt. Fragen über andere wieder in {secs}s.",
	"Eine Anklage nach der anderen. Du hast gerade nach jemand anderem gefragt, die nächste in {secs}s.",
}
L.THIRD_PARTY_OFF = {
	"Ich beantworte nur Fragen über dich selbst.",
	"Über andere rede ich nicht. Frag nach dir selbst, das ist spannend genug.",
}
L.OPTED_OUT = {
	"{name} möchte nicht öffentlich beurteilt werden. Wird respektiert.",
	"{name} hat sich vom öffentlichen Pranger abgemeldet. Klug. Ich schweige.",
}
L.TARGET_COOLDOWN = {
	"{name} wurde gerade erst beurteilt. Gönn ihm oder ihr {secs}s Ruhe.",
	"{name} hat für den Moment genug. {secs}s Ruhe, dann gern wieder.",
}
L.UNKNOWN_KILLER = "etwas Unangenehmes"
L.WIPE_OFFER = {
	"Wipe. Wollt ihr wissen, wer's verkackt hat? Sagt ja.",
	"Na, das lief ja super. Soll ich Namen nennen? Sagt ja.",
	"Alle tot. Neugierig, wer's verbockt hat? Sagt ja.",
	"Sauberer Wipe. Sagt ja, wenn ihr den Schuldigen wollt.",
	"Bodenkontrolle abgeschlossen, alle bestanden. Urteil gefällig? Sagt ja.",
}
L.WIPE_SET = "Wipe-Angebot: {state}, höchstens alle {secs}s."
L.UNKNOWN_SPELL = "etwas Vermeidbares"

-- Lokale Meldungen
L.METER_OFF = "Vom Damage Meter des Spiels sind keine Kampfdaten angekommen. Läuft kein anderes Meter-Addon, schalte den eingebauten Damage Meter unter Optionen > Spiel > Kampf ein oder tippe /dimu meter."
L.METER_ON = "Fenster des eingebauten Damage Meters aktiviert. Die Auswertung funktioniert ab dem nächsten Kampf."
L.METER_UNAVAILABLE = "Der Damage Meter des Spiels ist auf diesem Client nicht verfügbar."
L.METER_POPUP = "Did I messed up? liest den Damage Meter des Spiels, aber vom letzten Kampf sind keine Daten angekommen, und das eingebaute Meter-Fenster ist ausgeschaltet.\n\nEingebauten Damage Meter jetzt einschalten? (Optionen > Spiel > Kampf macht dasselbe. Nicht nötig, wenn schon ein anderes Meter-Addon läuft.)"
L.METER_DATA_YES = "Daten empfangen"
L.METER_DATA_NO = "noch keine Daten"
L.METER_WINDOW_ON = "Blizzard-Fenster an"
L.METER_POPUP_ENABLE = "Einschalten"
L.METER_POPUP_LATER = "Später"
L.METER_POPUP_NEVER = "Nicht mehr fragen"
L.LOCKDOWN_LOCAL = "Addon-Chat ist in dieser Instanz gesperrt. Hier antworte ich nur dir; die Nachbesprechung in der Gruppe geht draußen wieder."
L.NOT_SPEAKER = "Das Addon von {name} ist der Sprecher dieser Gruppe. Ich bleibe im Chat still und antworte dir lokal."
L.DEATH_LOCAL = {
	"Du bist gestorben ({ctx}). Urteil:",
	"Tot ({ctx}). Das Urteil, bevor du fragst:",
	"Willkommen zurück vom Boden ({ctx}). Urteil:",
}
L.FIGHT_SKIPPED_NO_METER = "Kampf ohne Details aufgezeichnet ({why})."
L.STATUS = "Aktiv: {enabled} | Meter: {meter} | Chat-Sperre: {lockdown} | Sprecher: {speaker} | Gruppenmitglieder mit DIMU: {peers} | PvP: {pvp} | Humor: {humor} | Sprache: {lang}"
L.COOLDOWNS_SET = "Cooldowns: global {global}s, pro Fragendem {requester}s, über andere {third}s, pro Person {target}s."
L.TOGGLED = "{what}: {state}"
L.ON = "an"
L.OFF = "aus"
L.HUMOR_SET = "Humor-Stufe: {level}"
L.LANG_SET = "Sprache: {lang}"
L.FIGHT_LINE = "#{id} {time} {ctx} - {secs}s, {deaths} Tod(e), {players} Spieler"
L.NO_FIGHTS = "Noch keine Kämpfe aufgezeichnet."
L.UNKNOWN_COMMAND = "Unbekannter Befehl. /dimu help"
L.ERROR_SEEN = "Fehler in {context}: {message} (einmal gezeigt; /dimu errors listet alle)"
L.ERRORS_NONE = "Keine Fehler in dieser Sitzung."
L.FIGHTS_CLEARED = "Aufgezeichnete Kämpfe gelöscht."
L.SPELLS_ON = "Deine Zauber werden jetzt ausgegeben. Damit lassen sich Spell-IDs für Data/Spells.lua sammeln."
L.POSTED = "In {channel} gepostet."
L.NOT_POSTED = "Konnte nicht in die Gruppe posten ({why}). Stattdessen lokal angezeigt."

L.HELP = {
	"/dimu me              - Urteil über dich für den letzten Kampf (lokal)",
	"/dimu who             - wer im letzten Kampf was verbockt hat (lokal)",
	"/dimu why [name|#n]   - die Details hinter einem Urteil (lokal)",
	"/dimu run             - Bilanz des aktuellen oder letzten Instanz-Runs (lokal)",
	"/dimu <name> | #n     - Urteil über ein Gruppenmitglied (nur lokal)",
	"/dimu say [me|who]    - Urteil in den Gruppenchat posten",
	"/dimu up              - der Gruppe sagen, dass das Addon läuft und zuhört",
	"/dimu last            - Zusammenfassung des letzten Kampfes",
	"/dimu fights          - aufgezeichnete Kämpfe auflisten",
	"/dimu list            - Gruppennummern für 'Hat #n verbockt?'",
	"/dimu status          - Meter-, Sperren- und Sprecherstatus",
	"/dimu peers           - wer in der Gruppe das Addon hat",
	"/dimu meter           - eingebauten Damage Meter aktivieren",
	"/dimu toggle          - Addon ein- oder ausschalten",
	"/dimu announce [join|full|ready|grow] - Ankündigung an/aus, wann sie kommt, oder auch beim Wachsen der Gruppe",
	"/dimu humor <serious|normal|snarky>",
	"/dimu lang <auto|enUS|deDE>",
	"/dimu prefix <text|none> - die Kennung vor Gruppenchat-Zeilen (Standard [DIMU])",
	"/dimu cd <global> <fragender> <andere> <person>  - Cooldowns in Sekunden",
	"/dimu optout          - umschalten: fremde DIMUs dürfen dich nicht öffentlich beurteilen",
	"/dimu others          - Antworten auf Fragen über andere Spieler umschalten",
	"/dimu whisper         - Antworten auf geflüsterte Fragen umschalten",
	"/dimu auto            - automatische Gruppenurteile nach Toden umschalten",
	"/dimu wipe [sekunden] - Wipe-Angebot umschalten oder seinen Cooldown setzen",
	"/dimu runoffer        - Bilanz-Angebot nach einer Instanz umschalten",
	"/dimu spells          - Ausgabe eigener Zauber umschalten",
	"/dimu options         - Einstellungen öffnen",
	"/dimu clear           - aufgezeichnete Kämpfe löschen",
	"/dimu errors          - Fehler dieser Sitzung auflisten",
	"/dimu debug           - Debug-Ausgabe umschalten (zeigt, warum eine Chatzeile beantwortet wurde oder nicht)",
}

-- Einstellungen
-- Die Maldö-Startseite der Einstellungen (About.lua)
L.S_PAGE = "Einstellungen"
L.ABOUT_SUBTITLE = "Kampfanalyse mit Haltung. Frag nach dem Kampf im Chat."
L.ABOUT_HOWTO = "Frag nach einem Kampf in |cffffa463/s|r, |cffffa463/p|r oder |cffffa463/i|r, oder flüstere (|cffffa463/w|r) jemanden an, der das Addon hat: |cffffa463Hab ich's verbockt?|r, |cffffa463Hat Bob verbockt?|r oder |cffffa463Wer hat's verbockt?|r\n|cffffa463!messedup|r in denselben Chats gibt Infos, Gruppennummern und Regeln, z. B. |cffffa463/s !messedup|r oder |cffffa463/w Bob !messedup|r.\nIn der Gruppe kommt die Antwort in den Gruppenchat, wenn das Spiel es erlaubt, sonst nur zu dir. Geflüstertes wird geflüstert beantwortet.\n|cffffa463/dimu|r zeigt alle Befehle."
L.ABOUT_OPEN_SETTINGS = "Einstellungen öffnen"
L.OPT_SUPPORT = "Maldö unterstützen"
L.OPT_SUPPORT_HINT = "Dieses Addon ist kostenlos. Eine Spende ist freiwillig und bringt dir keine Vorteile."
L.LINK_DONATE = "Spenden"
L.LINK_DONATE_TIP = "Mit %s spenden"
L.LINK_FOLLOW_TIP = "Maldö auf %s"
L.LINK_COPY_HINT = "Drücke Strg+C, um den Link zu kopieren, und füge ihn im Browser ein."
L.S_ENABLED = "Aktiv"
L.S_ENABLED_TT = "Kämpfe aufzeichnen und Fragen beantworten."
L.S_ANSWER_GROUP = "Im Gruppenchat antworten"
L.S_ANSWER_GROUP_TT = "Antworten in den Gruppen- oder Schlachtzugschat posten, wenn das Spiel es erlaubt. Sonst bleiben Antworten lokal."
L.S_WHISPERS = "Auf Flüstern antworten"
L.S_WHISPERS_TT = "Dir geflüsterte Fragen per Flüstern beantworten. Wer nie mit dir in einer Gruppe oder einem Kampf war, bekommt statt eines Urteils einen Spruch."
L.S_THIRD = "Fragen über andere beantworten"
L.S_THIRD_TT = "'Hat <Name> verbockt?' erlauben. Geschützt durch zusätzliche Cooldowns und das Opt-out."
L.S_THROTTLE_NOTICE = "Fragende über Cooldowns informieren"
L.S_THROTTLE_NOTICE_TT = "Einem Gruppenmitglied, dessen Frage an einem Cooldown scheitert, einen kurzen Hinweis flüstern (höchstens einer pro Fragendem alle 20 s). Deine eigenen blockierten Fragen werden dir immer erklärt."
L.S_ANNOUNCE = "In neuen Gruppen ankündigen"
L.S_ANNOUNCE_TT = "In einer neuen Gruppe kurz posten, dass das Addon aktiv ist und wie man es fragt."
L.S_ANNOUNCE_WHEN = "Ankündigen"
L.S_ANNOUNCE_WHEN_TT = "Der Moment der ersten Ankündigung in einer Gruppe. Sperrt das Spiel in dem Moment den Addon-Chat (in einer Instanz), kommt sie, sobald der Chat wieder frei ist."
L.ANNOUNCE_WHEN_JOIN = "Beim Beitritt"
L.ANNOUNCE_WHEN_FULL = "Wenn die Gruppe voll ist (5)"
L.ANNOUNCE_WHEN_READY = "Beim ersten Ready-Check"
L.S_ANNOUNCE_GROW = "Erneut ankündigen, wenn die Gruppe wächst"
L.S_ANNOUNCE_GROW_TT = "Den Hinweis noch einmal posten, wenn die Gruppe 5, 10, 20 oder 40 Mitglieder erreicht, für die Neuen."
L.ANNOUNCE_SET = "Ankündigung: {state}, {when}, erneut beim Wachsen: {grow}."
L.S_AUTO = "Automatisches Urteil nach Toden"
L.S_AUTO_TT = "Nach einem Kampf mit Toden manchmal automatisch ein Urteil in die Gruppe posten."
L.S_RUN_OFFER = "Nach einer Instanz die Bilanz anbieten"
L.S_RUN_OFFER_TT = "Wenn die Gruppe einen Dungeon oder Schlachtzug verlässt, fragen, ob sie die Bilanz will, wer wie oft verbockt hat."
L.S_WIPE_OFFER = "Nach einem Wipe das Urteil anbieten"
L.S_WIPE_OFFER_TT = "Nach einem Wipe die Gruppe fragen, ob sie wissen will, wer es verbockt hat. Das erste Ja bekommt die Antwort."
L.S_CD_WIPE = "Cooldown des Wipe-Angebots (s)"
L.S_CD_WIPE_TT = "Mindestabstand zwischen zwei Wipe-Angeboten."
L.S_OPTOUT = "Öffentliche Beurteilung ablehnen"
L.S_OPTOUT_TT = "DIMUs anderer Spieler beantworten keine Fragen über dich."
L.S_METER_REMINDER = "Erinnern, wenn keine Meter-Daten ankommen"
L.S_METER_REMINDER_TT = "Dialog mit Knopf zum Einschalten des eingebauten Damage Meters zeigen, wenn ein Kampf ohne Daten endet und das Meter-Fenster aus ist."
L.S_PREFIX = "Chat-Präfix"
L.S_PREFIX_TT = "Steht vor jeder Zeile, die das Addon in die Gruppe postet oder flüstert, damit alle wissen, dass das Addon spricht. /dimu prefix <text> setzt beliebigen Text."
L.PREFIX_NONE = "keins"
L.PREFIX_SET = "Chat-Präfix: {prefix}"
L.S_HUMOR = "Humor-Stufe"
L.S_HUMOR_TT = "Wie die Urteile formuliert werden."
L.S_LANG = "Sprache"
L.S_LANG_TT = "Sprache der Chat-Antworten."
L.S_CD_GLOBAL = "Globaler Cooldown (s)"
L.S_CD_GLOBAL_TT = "Mindestabstand zwischen zwei Antworten, egal wer fragt."
L.S_CD_REQ = "Cooldown pro Fragendem (s)"
L.S_CD_REQ_TT = "Mindestabstand zwischen zwei Antworten für denselben Fragenden."
L.S_CD_THIRD = "Cooldown für Fragen über andere (s)"
L.S_CD_THIRD_TT = "Wie oft ein Fragender nach anderen Personen fragen darf."
L.S_CD_TARGET = "Cooldown pro beurteilter Person (s)"
L.S_CD_TARGET_TT = "Wie oft dieselbe Person öffentlich beurteilt werden darf."
L.S_CD_ANNOUNCE = "Ankündigungs-Cooldown (s)"
L.S_CD_ANNOUNCE_TT = "Mindestabstand zwischen zwei Gruppenankündigungen."
L.S_KEEP = "Gespeicherte Kämpfe"
L.S_KEEP_TT = "Anzahl ausgewerteter Kämpfe, die pro Charakter gespeichert bleiben."
L.HUMOR_SERIOUS = "Ernsthaft"
L.HUMOR_NORMAL = "Normal"
L.HUMOR_SNARKY = "Frech"
L.LANG_AUTO = "Automatisch"

-- Urteilsvorlagen. Platzhalter: {name} {boss} {pct} {spell} {secs} {killer} {cause}
L.V = {
	DIED_AVOIDABLE = {
		serious = {
			"{name} ist gegen {boss} gestorben: {pct}% des erlittenen Schadens waren vermeidbar, vor allem {spell}. Das geht auf deine Kappe.",
		},
		normal = {
			"{name} gegen {boss}: {pct}% des erlittenen Schadens waren vermeidbar ({spell}). Ja. Verbockt.",
			"{spell} ist kein Buff, {name}. {pct}% vermeidbarer Schaden gegen {boss}. Urteil: verbockt.",
			"{name} und {spell} gegen {boss}: eine Liebesgeschichte mit schlechtem Ende. {pct}% vermeidbar. Verbockt.",
		},
		snarky = {
			"{name} hat {pct}% vermeidbaren Schaden durch {spell} gefressen und ziert jetzt den Boden neben {boss}. Verbockt? Gründlich.",
			"Das Leuchten war kein Heilkreis, {name}. {pct}% vermeidbarer Schaden. Akte geschlossen.",
			"{pct}% vermeidbarer Schaden. {name}, der Boden bei {boss} hat einen Farbcode, und der heißt nicht 'hier stehen'.",
			"{spell}. Schon wieder. {name}, das Muster ist nicht subtil. {pct}% vermeidbar, Urteil: verbockt.",
		},
	},
	DIED_NO_DEFENSIVE = {
		serious = {
			"{name} ist gegen {boss} gestorben. Bereit und ungenutzt: {spell}.",
		},
		normal = {
			"{name}, ohne Abklingzeit und bereit: {spell}. Die Knöpfe funktionieren, ich habe nachgesehen. Verbockt.",
			"Gegen {boss} hätte {spell} {name} Zeit verschafft. Blieb aber auf der Leiste. Verbockt.",
			"Stand bereit: {spell}. {boss} war von dem Zögern nicht beeindruckt, {name}. Verbockt.",
		},
		snarky = {
			"{spell}: Grüße von der Aktionsleiste, {name}. Die ganze Zeit bereit. Du nicht.",
			"Irgendwo weint eine Tastenbelegung, {name}. {spell}, ungenutzt. {boss} lässt danken.",
			"{name} ist mit vollem Werkzeugkasten gestorben. {spell}. Nie aufgemacht.",
		},
	},
	DIED_NO_CONSUMABLE = {
		serious = {
			"{name} ist gegen {boss} langsam gestorben ({secs}s unter halber Gesundheit), ohne Trank, Verband oder Gesundheitsstein.",
		},
		normal = {
			"{name} war gegen {boss} {secs}s unter halber Gesundheit und hat keinen Trank angefasst. Taschen sind nicht nur für Beute da.",
		},
		snarky = {
			"{secs} Sekunden langsamer Tod, null Tränke. {name}, deine Taschen haben angerufen. Sie fühlen sich vernachlässigt.",
		},
	},
	DIED_BURST = {
		serious = {
			"{name} hat innerhalb von {secs}s {pct}% der Gesundheit durch {killer} verloren. Da war wenig zu machen.",
		},
		normal = {
			"{name} wurde von {killer} gelöscht: {pct}% in {secs}s. Nicht deine Schuld. Beschwer dich bei {boss}.",
			"Das war {killer} mit {pct}% in {secs}s. {name} hat nichts verbockt. {boss} schon.",
		},
		snarky = {
			"{killer} hat {name} in {secs}s um {pct}% erleichtert. Nicht verbockt, du hast nur kennengelernt, was {boss} von dir hält.",
			"{pct}% in {secs}s durch {killer}. {name} hat nichts verbockt. {boss} hat einfach keine Manieren.",
		},
	},
	DIED_SLOW = {
		serious = {
			"{name} ist gegen {boss} langsam gestorben ({secs}s unter halber Gesundheit). Heilung kam spät oder gar nicht.",
		},
		normal = {
			"{name} war {secs}s unter halber Gesundheit, bevor {boss} den Rest erledigt hat. Jemand mit Heilzaubern war anderweitig beschäftigt.",
			"{secs}s lang langsam zur Kulisse bei {boss} geworden. {name} hat nichts verbockt, die Heilung schon.",
		},
		snarky = {
			"{secs} Sekunden 'der Heiler hat das sicher gesehen'. Spoiler, {name}: hat er nicht.",
		},
	},
	DIED_ENVIRONMENT = {
		serious = {
			"{name} ist nicht durch einen Gegner gestorben. Todesursache: {cause}.",
		},
		normal = {
			"Todesursache: {cause}. Nicht die Mobs, nicht der Heiler. {name}, das geht ganz auf dich.",
			"{name} ist gestorben, und kein Gegner hatte etwas damit zu tun. Todesursache: {cause}. Verbockt.",
		},
		snarky = {
			"Todesursache: {cause}. {name} hat eine Todesart gefunden, für die man gar keinen Gegner braucht.",
			"Kein Mob, kein Boss, keine Ausrede. Todesursache: {cause}, {name}.",
			"Die Mobs waren bereit zu kämpfen, {name}. Gewonnen hat trotzdem: {cause}. Verbockt, aber kreativ.",
		},
	},
	HEALER_LOW = {
		serious = {
			"{name} hat {pct}% des Durchschnitts der anderen Heiler geheilt, während Leute gegen {boss} gestorben sind.",
		},
		normal = {
			"{name} hat {pct}% von dem geheilt, was die anderen Heiler geschafft haben, während der Boden Leichen gesammelt hat. Ein bisschen verbockt.",
		},
		snarky = {
			"Heilleistung von {name}: {pct}% vom Durchschnitt. Die Gruppe starb eines natürlichen Todes. Namens {name}.",
			"{name} hat {pct}% vom Durchschnitt geheilt. Die Leichen bei {boss} würden gern ein Wörtchen reden, wenn sie könnten.",
		},
	},
	STOOD_IN_FIRE = {
		serious = {
			"{name} hat gegen {boss} nichts verbockt. Ein Tipp: {pct}% des erlittenen Schadens waren vermeidbar ({spell}); rausgehen spart dem Heiler Mana.",
		},
		normal = {
			"Nicht verbockt, {name}. Ein freundlicher Rat trotzdem: {pct}% deines erlittenen Schadens kamen von {spell}. Nächstes Mal raus da, dann liebt dich der Heiler.",
			"{name} ist gut durch {boss} gekommen. Ein Tipp: {spell} war {pct}% des erlittenen Schadens, und dem kann man ausweichen.",
		},
		snarky = {
			"{name} hat überlebt, also kein Urteil. Aber {spell} war {pct}% des erlittenen Schadens. Der Heiler hat es gesehen. Der Heiler vergisst nicht.",
			"Nicht verbockt, {name}. Nur ein sanfter Hinweis von der Manaleiste deines Heilers: {spell}, {pct}%. Füße bewegen.",
		},
	},
	LOW_OUTPUT = {
		serious = {
			"{name} hat gegen {boss} nichts verbockt. Ein Tipp: Der Schaden lag bei {pct}% des Gruppendurchschnitts, da ist noch Luft nach oben.",
		},
		normal = {
			"Nichts verbockt, {name}. Dein Schaden lag aber bei {pct}% des Gruppendurchschnitts. Ein Blick auf die Rotation könnte sich lohnen.",
			"{name} ist gut durch {boss} gekommen. Freundlicher Hinweis: {pct}% des Durchschnittsschadens. Jeder Knopf zählt.",
		},
		snarky = {
			"Kein Urteil für {name}. Aber {pct}% vom Durchschnittsschaden? {boss} hat dich kaum bemerkt. Nächstes Mal ein paar Knöpfe mehr.",
			"Nicht verbockt, {name}. Sanfter Hinweis: {pct}% vom Durchschnittsschaden. Der Autoangriff steht im Zauberbuch. Seite eins.",
		},
	},
	CLEAN = {
		serious = {
			"{name} hat gegen {boss} nichts falsch gemacht.",
		},
		normal = {
			"{name} hat gegen {boss} nichts verbockt. Saubere Weste.",
			"Nichts gegen {name} in der Hand. Gegen {boss} zählt das als Sieg.",
		},
		snarky = {
			"{name} hat gegen {boss} nichts verbockt. Verdächtig, aber die Daten bestätigen es.",
			"{name} hat gegen {boss} alles richtig gemacht. Ich beobachte das weiter.",
			"{name}: gegen {boss} nichts zu beanstanden. Ich bin so überrascht wie du.",
		},
	},
	EXONERATED = {
		serious = {
			"{name} ist gegen {boss} durch {killer} gestorben. Kein Fehler gefunden.",
		},
		normal = {
			"{name} ist gegen {boss} durch {killer} gestorben, aber ich finde keinen Fehler. Manchmal gewinnt einfach der Boss.",
			"{killer} hat {name} gegen {boss} erledigt, und die Daten finden keinen Fehler. Schuld sind die Würfel.",
		},
		snarky = {
			"{name} starb durch {killer}. Nicht verbockt, nur Pech. Oder {boss} hat geschummelt.",
			"{killer} hat {name} erwischt. Die Daten sagen 'nicht deine Schuld'. Die Daten sind heute großzügig.",
		},
	},
	GROUP_NOBODY = {
		serious = {
			"Keine Fehler gegen {boss} gefunden.",
		},
		normal = {
			"Niemand hat gegen {boss} was verbockt. Langweilig, aber wahr.",
			"Kein Schuldiger gegen {boss}. {boss} war einfach besser. Vorerst.",
		},
		snarky = {
			"Niemand hat gegen {boss} was verbockt. Ich habe zweimal nachgesehen. Enttäuschend.",
		},
	},
	GROUP_WORST = {
		serious = {
			"Größter Fehler gegen {boss}: {name}.",
		},
		normal = {
			"Urteil für {boss}: {name} hat am meisten verbockt.",
			"{boss} bedankt sich bei {name}. Der Rest von euch war in Ordnung.",
		},
		snarky = {
			"Und der Preis für {boss} geht an... {name}. Am meisten verbockt.",
			"Schuldiger gegen {boss} gefunden: {name}. Bitte für die Kommentare ordentlich anstellen.",
		},
	},
	PULLED = {
		serious = {
			"{name} hat {boss} zuerst gepullt, nicht der Tank. Ein Tipp: Nächstes Mal den Tank eröffnen lassen.",
		},
		normal = {
			"{name} hat {boss} vor dem Tank eröffnet. Für sich kein Fehler, aber der Tank geht meistens gern zuerst.",
			"Erster an {boss}: {name}. Nicht verbockt, aber gib dem Tank nächstes Mal einen Vorsprung.",
		},
		snarky = {
			"{name} hat {boss} vor dem Tank gepullt. Mutig. Nicht verbockt, aber der Tank schreibt mit.",
			"{boss} wurde von {name} eröffnet, nicht vom Tank. Diesmal okay. Die Geduld des Tanks ist endlich.",
		},
	},
	TANK_PULLED = {
		serious = {
			"{name} hat {boss} als Tank gepullt.",
		},
		normal = {
			"{name} hat {boss} gepullt. Als Tank. Das ist der Job.",
		},
		snarky = {
			"{name} hat {boss} gepullt. Tank-Privileg. Nichts zu sehen.",
		},
	},
	PULLED_ADDS = {
		serious = {
			"{name} hat zusätzliche Mobs in den Kampf gegen {boss} gebracht: {count}.",
		},
		normal = {
			"{name} hat weitere Gäste zu {boss} eingeladen: {count}. Keiner wollte sie. Verbockt.",
			"Adds: {count}, mit freundlichen Grüßen von {name}. {boss} bedankt sich.",
		},
		snarky = {
			"{name} hat gegen {boss} {count} Add(s) gepullt. Der Boden bedankt sich für die Gesellschaft.",
			"Extra-Freunde für {boss}: {count}, mitgebracht von {name}. Großzügig. Tödlich.",
		},
	},
	WIPE_ANSWER = {
		serious = {
			"Wipe gegen {boss}, {deaths} Tote. Das Urteil:",
		},
		normal = {
			"Ihr wolltet es so. Wipe gegen {boss}, {deaths} Tote.",
			"Gut, wenn ihr darauf besteht. {deaths} Tote gegen {boss}.",
		},
		snarky = {
			"Also schön. {deaths} Leichen, ein Schuldiger. Trommelwirbel.",
			"Mutig, dass ihr fragt. {boss}, {deaths} Tote, ein Name.",
		},
	},
}
