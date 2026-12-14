# Changelog

All notable changes to Maldö's Did I messed up?. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
The release workflow takes the `## [x.y.z]` section of the version being released as the release notes and
refuses to release a version that has none, so move the `## [Unreleased]` entries into a version section first.

## [Unreleased]

### Added

- Records every fight from the game's built-in Damage Meter and Death Recap once combat is over: damage,
  healing, damage taken, avoidable damage, interrupts, dispels and deaths per group member.
- Rules that turn the data into a verdict: died to avoidable damage, died with a defensive ability ready
  (own character), slow death without a potion or bandage (own character), burst death (no fault), slow death
  with healing missing, low healing while people died. Survived but stood in avoidable damage, or low
  damage, is a friendly tip, not "messed up", and never makes anybody the culprit.
- Pull detection from combat state and threat: who pulled first, who brought adds, who tanked. The tank may
  pull anything, adds included. Somebody else opening the fight gets a hint; adds brought in by a non-tank
  count as messed up and on the scoreboard. With a class quip ("Typical hunter.").
- Chat questions in English and German: "Did I mess up?", "Did <Name> mess up?", "Did #3 mess up?",
  "Who messed up?", `!messedup` with `help`, `options`, `list`, `last` and `users`. A "why?" right after an
  answer, or `!messedup why <name>`, gives the details: numbers, the last hits before a death, all findings.
- Answers go to party or raid chat when the game allows it (outside dungeons and raids), otherwise only to you.
  Three humor levels. English and German questions are always understood, and the answer comes in the
  language of the question.
- Protection against pillorying: a global cooldown, a cooldown per asker, a stricter cooldown for questions
  about other people, a cooldown per judged person, and an opt-out that other players' addons respect.
  Questions about yourself only use the general cooldowns.
- Only one addon instance per group answers in chat (the group members' addons agree on a speaker).
- A short announcement in a new group that names the addon (DIMU) and how to ask it, and `/dimu up` to post
  it by hand. When it comes is a setting: on joining, once the group is full (5) or at the first ready check,
  and optionally again as the group reaches 5, 10, 20 or 40 members. An announcement the chat lockdown
  blocked follows once the chat is free again.
- After a wipe the addon asks the group whether it wants to know who messed up; the first yes gets the
  verdict. At most once every five minutes by default.
- Instance runs are tallied (fights, bosses, wipes, per player verdicts, deaths, pulls, adds). After the last
  boss, or on leaving the instance, the addon offers the scoreboard to the group; `/dimu run` and `!messedup run` show it any time.
- A death with defensive abilities ready names up to three that fit the death (several attackers, physical
  hits, burst or slow death) instead of always the first one, plus a class tip such as kiting.
- Deaths without an enemy (drowning, falling, fatigue, fire, lava, slime) get their own verdict with a quip
  per cause instead of a defensive ability suggestion.
- After the last boss of a dungeon (the last one in the Encounter Journal, so skipped optional bosses do not
  matter) the scoreboard is offered right away, once the group is out of combat and the chat allows it;
  leaving the instance is only the fallback. With `/dimu debug` every boss kill prints its encounter ID and
  whether it was the last boss.
- Snarky is the default humor level; most chat replies have several sarcastic variants.
- Every line posted to the group or whispered starts with a configurable prefix, `[DIMU]` by default.
- Whispered questions are answered by whisper. Players the addon knows from the group or a recorded fight
  get their verdict; strangers get a joke ("I don't know you. No idea whether you messed up something!").
  `/dimu whisper` switches it off.
- A Maldö front page in the game's options (icon, short how-to, Maldö's links to copy) with the settings
  list below it, and an entry in the addon compartment at the minimap.
- Commands under `/dimu`: local verdicts, posting a verdict, fight list, status, cooldowns, humor, language,
  opt-out, enabling the built-in Damage Meter, and a settings page in the game's options.
- Inactive in battlegrounds and arenas.
