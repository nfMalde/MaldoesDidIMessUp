# Maldö's Did I messed up? - Technical concept

A WoW Forever addon that analyzes the last fights and tells a player, on request in chat, whether they messed
up, what killed them and which ability would probably have helped. Roleplay friendly, sometimes funny, never
a pillory.

## 1. What the user asked for

- Analyze the recent fights, especially deaths, and say what would have led to a better result.
- Solo: the addon answers only its owner. In a group: it posts the answer in the group chat.
- Trigger by chat question: "Did I mess up?", "Did <Name> mess up?", "Did #<n> mess up?" (group number from 1).
- Announcement when joining a group ("<Name>'s Messed up is active! Type !messedup for info and options"),
  with a 20 s cooldown, repeated when the group fills up (5/5, 10, 20, 40).
- Answers may be funny. Not every wipe gets an answer. Survivors can be judged too.
- Inactive in PvP. WoW Forever only. German and English first.
- Every answer costs resources: a configurable cooldown on questions.
- Nobody may be pilloried: one person may ask about *another* person only once every X seconds. Asking about
  yourself is only limited by the general cooldown.
- Many players in a raid may run the addon: they must agree on who posts, and report who has it active.

## 2. The platform: what WoW Forever lets an addon see

WoW Forever is **not** a 1.12 client. It is Blizzard's modern (Midnight) client with Classic content:

| Fact | Value / source |
| --- | --- |
| Client | 1.60.1 (builds 70xxx-71xxx), `## Interface: 16001`, game type `camelot`, `WOW_PROJECT_ID` 18 |
| Toc | `## AllowLoadGameType: camelot` limits the addon to Forever |
| Combat log | `COMBAT_LOG_EVENT(_UNFILTERED)` **error on registration**; `CombatLogGetCurrentEventInfo` removed |
| Secret values | Combat APIs return *secrets* under restrictions: storable and formattable, but no compare, arithmetic, indexing or table key (Lua error) |
| Other players | casts, auras, health of non-player units are secret; party and raid members' names and GUIDs are not |
| Chat lockdown | in dungeons, raids, encounters and PvP matches: `SendChatMessage`/`SendAddonMessage` from addon code are blocked and other players' chat text arrives as secrets. `C_ChatInfo.InChatMessagingLockdown()` and `ADDON_RESTRICTION_STATE_CHANGED` report it |
| Say | `SAY`/`YELL` need a hardware event outdoors; `PARTY`/`RAID`/`INSTANCE_CHAT` do not |
| Damage meter | `C_DamageMeter` (Blizzard's built-in meter, CVar `damageMeterEnabled`, default off). Per combat session and per source: DamageDone, Dps, HealingDone, Hps, Absorbs, Interrupts, Dispels, DamageTaken, AvoidableDamageTaken, Deaths (with `deathRecapID`, `deathTimeSeconds`), EnemyDamageTaken. Per source and spell: `spellID`, `totalAmount`, `overkillAmount`, `isAvoidable`, `isDeadly`, `creatureName`. The reading functions are `SecretWhenInCombat`: **readable once the player is out of combat** |
| Death recap | `C_DeathRecap.GetRecapEvents(recapID)` and `GetRecapMaxHealth(recapID)` work for **any** source's `deathRecapID`, so for other group members too. Event fields (from Blizzard's UI code): `timestamp`, `amount`, `currentHP`, `spellId`, `spellName`, `sourceName`, `overkill`, `absorbed`, `resisted`, `blocked`, `school`, `environmentalType`, `hideCaster` |
| Own casts | `UNIT_SPELLCAST_SUCCEEDED` for `player` is never secret; `C_Spell.GetSpellCooldown` is secret in combat only |
| Deaths | `PLAYER_DEAD`; `UNIT_DIED(unitGUID)` and `PARTY_KILL` (secret for units outside the group) |
| Encounters | `ENCOUNTER_START(id, name, difficulty, size)`, `ENCOUNTER_END(..., success)` |
| Names | two-part names ("Todor Zhivkoff"); `UnitName` returns the second part as its second value; chat senders carry the full name |

Sources: Blizzard's generated API documentation on the `forever` branch of the wow-ui-source mirror
(`DamageMeterDocumentation.lua`, `DeathRecapDocumentation.lua`, `ChatInfoDocumentation.lua`,
`SecretPredicatesDocumentation.lua`, `RestrictedActionsDocumentation.lua`, `UnitDocumentation.lua`),
Blizzard's `Blizzard_DamageMeter` and `Blizzard_DeathRecap` UI code, the Secret Values and Patch 12.0.0 pages
of warcraft.wiki.gg, and live probes by other Forever addon authors (2026-11).

### Consequences for the design

- **No live combat log parsing.** The fight is analyzed *after* combat from the built-in meter and the death
  recaps. The addon needs the built-in Damage Meter enabled and says so if it is not.
- **Inside instances the addon cannot talk and cannot read questions.** It answers its owner locally. The
  group debrief happens outside: fights are kept, so "Did Bob mess up?" in front of the instance works.
- **Defensive abilities and consumables can be judged for the own character only.** For others the verdict
  rests on meter data and the recap.
- **"Who pulled" is inferred, not logged.** `UnitAffectingCombat` on group members is never secret, and
  `UnitThreatSituation(member, mob)` for an ally against a nameplate/target/boss token is documented as not
  secret. `Pulls.lua` records who entered combat first (`UNIT_FLAGS`) and who held each mob's aggro when it
  was first engaged (`UNIT_THREAT_LIST_UPDATE`); mobs engaged 8 s after the pull are adds. Mobs without a
  nameplate in range are invisible, pet pulls are credited to nobody.
- Every value from a combat API goes through `ns.Plain*` helpers (`issecretvalue`) before it is compared.

## 3. Architecture

```
Core.lua            namespace, secret-safe helpers, event bus, locale, init
Config.lua          defaults, SavedVariables (MaldoesDidIMessUpDB, MaldoesDidIMessUpCharDB), Settings panel
Locales/enUS.lua    texts and verdict templates (3 humor levels), deDE.lua likewise
Data/Spells.lua     Classic defensive abilities per class (all rank IDs), healing consumables
Data/Roster.lua     group snapshot with numbering (#1 = you, #2.. = party; raid = raid index)
Collector.lua       fight lifecycle, waits for the group to leave combat, reads meter + recaps, stores fights
Analysis/Rules.lua  findings per player (rule, severity, variables)
Analysis/Verdict.lua renders findings into chat lines, group verdict, context ("vs. Herod")
Chat/Cooldowns.lua  timestamp registry (global, per asker, per asker about others, per target, announce)
Chat/Comm.lua       addon messages: HELLO/BYE/OPTOUT/CLAIM, speaker election, peer list
Chat/Output.lua     local output, group output with lockdown and 255 byte handling
Chat/Triggers.lua   chat patterns (EN/DE), question handling, cooldown policy, auto verdict after deaths
Chat/Announce.lua   announcement on join and at 5/10/20/40, deduplicated against other instances
Commands.lua        /dimu
```

### Data flow of a fight

1. `PLAYER_REGEN_DISABLED` (or `ENCOUNTER_START`): snapshot the roster, note zone and instance.
2. During the fight: own casts (`UNIT_SPELLCAST_SUCCEEDED`), deaths (`PLAYER_DEAD`, `UNIT_DIED`), the
   current damage meter session id (`DAMAGE_METER_COMBAT_SESSION_UPDATED`), encounter end.
3. `PLAYER_REGEN_ENABLED`: fights under 5 s without deaths are dropped. Otherwise wait until no group member
   is in combat any more (poll every 2 s, at most 5 min; a dead player leaves combat before the group does),
   then read the meter 1 s later. If values are still secret the read fails and is retried.
4. Read per session: DamageDone, HealingDone, DamageTaken, AvoidableDamageTaken, Interrupts, Dispels, Deaths
   (with recap ids), EnemyDamageTaken (enemy names for context). For every dead player: damage taken per
   spell (`isAvoidable`, `isDeadly`, `overkill`) and the death recap.
5. `Rules.Analyze` produces findings. The fight is compacted and stored per character (last 10), the newest
   is `ns.lastFight`. `FIGHT_ANALYZED` fires: own death verdict locally, optional automatic group verdict.

### Fight record

```
{ id, time, duration, zone, instanceName, instanceType, encounter = {id, name}, encounterSuccess,
  sessionID, noMeter,                      -- reason when no meter data: disabled|unavailable|nosession|error
  order = { guid... }, names = { short... }, -- group numbering
  players = { [guid] = { name, short, class, role, index, dmg, heal, taken, avoidable, interrupts, dispels,
                         died, deathTime, maxHP, isHealer, isTank, takenSpells[<=6], recap[<=8] } },
  enemies = { {name, amount, creatureID, classification} ... <=5 },
  findings = { [guid] = { {rule, sev, vars}... } }, worst = guid }
```

## 4. Rules (v1)

| Rule | Severity | Condition | Who |
| --- | --- | --- | --- |
| DIED_AVOIDABLE | 3 | died, and avoidable damage >= 30 % of damage taken or the deadly spell is flagged avoidable | all |
| DIED_NO_DEFENSIVE | 2 | died, no real (non-rotation) defensive cast in the last 20 s, at least one fitting ability off cooldown and known; names up to three, plus a tactical tip | own character |
| DIED_NO_CONSUMABLE | 1 | died slowly (>= 8 s below half health), no potion, bandage or healthstone in the last 30 s | own character |
| DIED_BURST | 0 (exoneration) | died, no other finding, >= 60 % of max health lost in the last 3 s | all |
| DIED_SLOW | 1 | died slowly, no other finding (healing was late) | all |
| DIED_ENVIRONMENT | 3 (2 for an unknown type) | killing blow was environmental damage (drowning, falling, fatigue, fire, lava, slime); replaces every other death finding, with a quip per cause | all |
| HEALER_LOW | 2 | healer, somebody died, healing < 50 % of the other healers' average (needs 2+ healers) | all |
| STOOD_IN_FIRE | 1 (hint) | survived, avoidable damage >= 30 % of damage taken | all |
| LOW_OUTPUT | 1 (hint) | not healer or tank, 4+ damage dealers, damage < 35 % of the others' average | all |
| PULLED | 1 (hint) | first engagement by a member who is not the tank | all |
| TANK_PULLED | 0 (remark) | first engagement by the tank | all |
| PULLED_ADDS | 3 (2 without deaths) | a member who is not the tank held first aggro on a mob engaged 8 s or later after the pull; the tank may pull anything | all |
| CLEAN / EXONERATED | - | no finding; EXONERATED when the player died (names the killer) | all |

Severity 2 and up is a mistake ("messed up"); it makes somebody the culprit of "Who messed up?" and counts
on the run scoreboard. Severity 1 is a hint: its templates say "not messed up" and give friendly advice,
and it never makes anybody the culprit. Severity 0 clears the player.

The opponent in a verdict (`{boss}`, `Verdict.Context`) is the encounter, else the enemies from the meter,
else the mob that did the most damage to the group (damage taken by spell, death recaps), else "the mobs"
(`L.CTX_NONE`). Never the zone: "messed up against Elwynn Forest" makes no sense. Only the fight list and
the fight summary fall back to the zone.

Roles: assigned role if the game provides one; otherwise healer = healing > 1.5 x damage, tank = the member
who held "tanking" threat status most often (clear lead, 3+ updates), else the warrior, paladin, druid or
shaman with the most damage taken. Thresholds live in `Rules.T`. PULLED and PULLED_ADDS lines get a class
quip from `L.PULL_QUIPS` (not in serious mode).

DIED_NO_DEFENSIVE weighs every ability in `Data/Spells.lua` against the death profile (`Rules.DeathProfile`:
burst, slow, mostly physical hits, several attackers from the recap sources, adds or 3+ enemies). Tags:
`big` +3 always; `melee`, `many`, `slow` +2 when the death had that trait; `cc` +2 against a single attacker
without burst; `escape` +2 for slow deaths or several attackers; `kite` +1 for physical single-target deaths; `magic` +2 when
the damage was mostly spells; `threat` +2 only in a group (Fade, Feint, Disengage and Feign Death drop threat,
they do not save you solo). `lock` groups share a lockout (Forbearance: Divine Shield, Divine Protection and
Blessing of Protection block each other for 60 s), `reagent` needs the item in the bags (Vanish: Flash Powder
5140). Racials (Stoneform, War Stomp, Escape Artist, Will of the Forsaken) are added to every class and
filtered by `IsSpellKnown`. Traps, Wyvern Sting (out of combat only), Piercing Howl (extends the leash) and pet
abilities are left out. Sources (2026-11-23): Wowhead Classic spell tooltips, Wowhead's Classic hardcore
leveling guides, classicdb.ch, Warcraft Tavern's Forever guides; Icy Veins blocks automated fetches.
The three best fits are listed ("Shield Wall, Last Stand or Retaliation"), rendered in the answer's
language with `L.OR`. Abilities marked `soft` (Shield Block, Hamstring, Frost Shock ...) belong to the
rotation: casting them does not count as having reacted. The line ends with a tip from
`L.DEF_TIPS[burst|many|kite|caster][class]` (DEFAULT fallback), for example kiting with Hamstring.

## 5. Chat protocol and anti-spam

- **Questions** are recognised in SAY, PARTY, RAID and INSTANCE_CHAT (English and German patterns, punctuation
  ignored, both languages always active). `!messedup` / `!verbockt` / `!vermasselt` with `help`, `options`,
  `list`, `last`, `users`, `why`. Every pattern carries its language; the answer is rendered in that language
  (`ns.WithLocale` swaps `ns.L` for the duration of the answer), a follow-up without a language of its own
  ("details?") takes the language of the answer it refers to. Slash commands and automatic messages use the
  owner's language.
- **Who answers.** Solo: only the owner's own questions, locally. In a group: only the *speaker*. The speaker
  is the group member with the addon whose (random session priority, name) sorts first. Instances learn about
  each other through `HELLO` on `GROUP_JOINED`, a *delayed, debounced* reply to unknown peers (so 40 people
  joining cause one reply per addon, not 40), and a 5 minute heartbeat. `BYE` on logout.
- **Claim before posting.** Even the speaker first sends `CLAIM <key> <prio>` and waits 0.6 s. An instance
  that sees a better claim for the same key yields. The key is the asker plus the question text, identical
  for everyone who saw the message. This closes the gap when two instances have different views of the group.
- **Announcement.** 4 s after joining (so the election has settled) and at 5, 10, 20, 40 members; speaker
  only, through a claim, with the announce cooldown (20 s). An announcement seen from another player's addon
  counts as done. The text includes how many in the group have the addon.
- **Cooldowns** (all configurable): global 10 s; per asker 30 s; per asker for questions about *other* people
  120 s; per judged person 60 s. Questions about yourself use only the first two. Throttled questions are
  ignored silently (optional short notice to the owner). Only answers that go to the group chat consume
  cooldowns; local answers (slash commands, solo play, lockdown) are free.
- **Never answers itself.** The announcement and the help text contain the questions word for word, and the
  verdicts contain "did not mess up"; such lines are recognised as addon output (quoted questions,
  `!messedup` in the middle of a line, captures with "not"/"nicht"/"gegen"), and every line the addon sent in
  the last 30 s is ignored when it comes back as a chat event.
- **Opt-out.** `/dimu optout` broadcasts `OPTOUT 1`; speakers answer questions about that player with a
  refusal and skip them in the group verdict.
- **Questions about others** can be switched off completely (`/dimu others`).
- **Lockdown.** In chat lockdown nothing is sent and nothing from others can be read. The owner's own
  questions are answered locally with a one-line explanation.
- **Automatic verdicts** after deaths are off by default; when on, the speaker posts with a configurable
  chance (50 %), through the same cooldowns and claim.
- **Run scoreboard.** `Runs.lua` tracks one instance visit (`GetInstanceInfo` type party/raid, keyed by
  instance ID) in the character's saved variables: fights, wipes, bosses from `ENCOUNTER_END` (total from
  the Encounter Journal when it knows the instance), and per player the verdicts of severity 2+, deaths
  and adds brought in by a non-tank (a plain first pull is not counted). Leaving the instance as a ghost
  (corpse run) does not end the run; leaving alive ends it after 60 s outside, at once when the last boss
  is down, and re-entering the same instance within 15 minutes resumes a run whose last boss was not down.
  Inside the instance nothing can be posted, so the offer comes 3 s after the end (`RUN_ENDED`), through the same offer/yes mechanism as the wipe; `!messedup run` and `/dimu run` show
  it any time. When the Encounter Journal's last boss falls (`RUN_COMPLETE`: the encounter ID of the
  journal's last entry, 7th return of `EJ_GetEncounterInfoByIndex`, or every journal boss down, so a
  skipped optional boss does not matter), the owner gets a local hint
  and the speaker offers the scoreboard right there: 5 s after the kill, once nobody in the group is in
  combat and the chat is not locked (retried every 5 s for 5 minutes, and on
  `ADDON_RESTRICTION_STATE_CHANGED`). The claim key is the instance, so every addon in the group agrees.
  A run offered inside (`run.offered`) is not offered again on leaving; otherwise leaving is the fallback.
- **Wipe offer.** A wipe is a fight with at least two players in which at least 80 % died. The speaker then
  asks the group, in the owner's language, whether it wants to know who messed up (claimed, cooldown
  `wipeOfferCooldown`, default 300 s). The first "yes" from the group within 90 s (ja, jo, jup, klar, yes,
  sure, go, ...) gets the group verdict with a short intro line; opt-outs are respected, the judged person's
  cooldown is stamped. One answer per offer.
- **Whispers.** `CHAT_MSG_WHISPER` uses the same patterns. A whisper reaches only the owner's addon, so there
  is no speaker election and no claim. A sender the addon knows (current group, or any recorded fight; by GUID
  when the event carries one, by name otherwise, because normalized names lose the realm) gets the answer by
  whisper. Whispered answers use the per-asker and third-party cooldowns and the opt-out, but not the global
  and per-person cooldowns, which exist to keep the group chat calm and to prevent a public pillory. A
  stranger gets a joke (`L.STRANGER`), at most once per 120 s per stranger (keyed by GUID); strangers never block each other.
  Battle.net whispers are ignored. `/dimu whisper` switches it off.
- Output lines are split at 240 bytes. SAY is used only on a hardware event (slash command), otherwise the
  group channel.

## 6. Open points to verify in the game

1. Whether the `C_DamageMeter` reads return plain values right after `PLAYER_REGEN_ENABLED` (the collector
   retries when they are still secret), and whether `sourceGUID`/`name` of group members are plain.
2. The `DeathRecapEventInfo` field names and whether `timestamp` is epoch seconds.
3. Whether `UnitAffectingCombat` for party members is plain outside combat (used to wait for the group).
4. Whether `SendChatMessage` to PARTY/RAID from addon code works in the open world without a hardware event.
5. Whether `C_ChatInfo.SendAddonMessage` to PARTY/RAID works outdoors and the sender format of `CHAT_MSG_ADDON`
   (expected "First Last").
6. Classic spell IDs in `Data/Spells.lua` (`/dimu spells` prints the IDs you cast).
7. Whether the Settings API calls used in `Config.lua` exist on Forever (wrapped in `pcall`; slash commands
   cover everything).
8. Whether `C_CVar.SetCVar("damageMeterEnabled", "1")` is allowed from addon code (`/dimu meter`).
9. `UnitGroupRolesAssigned` on Forever (role inference is the fallback).
10. Whether `UNIT_THREAT_LIST_UPDATE` fires for nameplate tokens and `UnitThreatSituation(party1, nameplate3)`
    returns plain numbers in the open world and in instances (pull detection depends on it; the fallback is
    combat entry order via `UNIT_FLAGS`).
11. Whether `CHAT_MSG_WHISPER` text, sender and GUID are plain outdoors, the sender format of whispers from
    other realms, and whether `SendChatMessage(..., "WHISPER", nil, sender)` accepts that format.
12. Whether chat is locked for the whole time inside a dungeon or only during encounters and combat (decides
    whether the scoreboard comes right after the last boss or only outside), and the spell IDs and recap
    `school` values the defensive choice relies on.
13. Whether Death Recap events carry `event = "ENVIRONMENTAL_DAMAGE"` and `environmentalType` (Blizzard's own
    recap frame reads them). Without them the addon falls back to a hit without source and spell whose name
    equals `STRING_ENVIRONMENTAL_DAMAGE_<TYPE>` or `ACTION_ENVIRONMENTAL_DAMAGE_<TYPE>`. Found because a
    drowning death got "Shield Wall was ready" (no spell ID counted as melee).

## 7. Later

- Error log and report window like Maldö's Inc Caller (`/dimu log`).
- More rules once real data is available: interrupts missed on a specific cast, dispels, overkill patterns.
- Per-boss knowledge (named mechanics) for the Classic dungeons and raids.
- Media: icon, cover, screenshots; CurseForge project page.
