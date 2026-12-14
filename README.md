# Maldö's Did I messed up?

![Maldö's Did I messed up?: ask after the fight, get the verdict](docs/screenshots/cover.png)

Maldö's Did I messed up? (DIMU for short) is a roleplay-friendly fight analysis for **WoW Forever**. After a
fight, ask in say (`/s`), party (`/p`) or instance chat (`/i`), or whisper (`/w`) someone who runs the addon:

```
/s Did I mess up?
```

and the addon answers, with data and a bit of attitude:

```
[DIMU] Maldö vs. Herod: 50% of the damage taken was avoidable (Whirlwind). Yes. You messed up.
```

It works for the whole group: "Did Bob mess up?", "Did #3 mess up?" or "Who messed up?" after a wipe. The
verdicts come in English and German and in three humor levels, from serious to snarky.

For info, the group numbers and the rules, type `!messedup` in the same chats: `/s !messedup`,
`/i !messedup`, or `/w Bob !messedup` to ask Bob's copy of the addon by whisper.

## Features

- **Fight analysis without a combat log.** WoW Forever blocks the combat log for addons, so the data comes
  from the game's own Damage Meter and Death Recap once combat is over: damage, healing, damage taken,
  avoidable damage, interrupts, dispels and every death with what killed whom.
- **Verdicts, not just numbers.** Died to avoidable damage. Died with a defensive ability ready. Bled out
  without touching a potion. Drowned, fell or walked into lava with no enemy involved. Got deleted by a burst
  nobody could have survived (not your fault). Healing was missing. And when all went well but could go
  better (stood in the fire and lived, did a fraction of the group's damage), a friendly tip instead of a
  verdict.
- **What you could have pressed.** When you die with abilities ready, the verdict names the ones that fit
  the death, not just one: "Shield Wall, Last Stand or Retaliation, all unused", plus a tip such as "Or
  Hamstring it and walk." Several attackers, physical hits, casters, a burst or a slow death each favour
  other tools.
- **Who pulled.** From who entered combat first and who held a mob's aggro when it was first engaged, the
  addon names the puller and whoever brought adds into the fight. The tank may pull anything. Somebody else
  opening the fight gets a friendly hint; bringing adds counts as messed up. With the fitting remark:
  "Typical hunter."
- **Answers in chat.** In party or raid chat when the game allows it, otherwise only to you (see Limits).
  Every line the addon posts starts with `[DIMU]`, so nobody mistakes a verdict for your own words.
- **Whisper it.** A question whispered to you gets a whispered answer, so nobody else reads it. Somebody you
  grouped or fought with gets the verdict. A stranger gets: "I don't know you. No idea whether you messed up
  something!"
- **Fair by design.** Nobody gets pilloried: one answer every few seconds, a stricter limit for questions
  about other people, a pause for every judged person, and an opt-out that other players' copies of the
  addon respect. Asking about yourself is only limited by the general cooldown. A question that hits a
  cooldown is not dropped silently: the asker gets a short whisper saying when to try again.
- **After a wipe, it offers.** "Wipe. Want to know who messed up? Say yes." The first yes from the group gets
  the verdict. At most once every five minutes (adjustable, can be switched off).
- **After the last boss, the scoreboard.** Every dungeon or raid visit is tallied: fights, bosses, wipes,
  and per player how often they messed up, died or brought adds. A corpse run does not end the visit. Once the last boss is down and the
  group is out of combat, the addon offers the scoreboard (or when you leave, if the game keeps the chat
  locked). The first yes gets it, with an honorary trophy for the top entry. `/dimu run` and
  `!messedup run` show it any time.
- **One voice per group.** When several group members run the addon, they agree on one that answers.
- **Announcement.** In a new group the addon says once that it is active and how to ask it: on joining, once
  the group is full, or at the first ready check, as you like. Optionally again when the group reaches 5,
  10, 20 or 40 members, for the newcomers. If the game keeps the chat locked at that moment, it follows once
  the chat is free.
- **English and German, both at once.** Every question is understood in both languages whatever the client
  speaks, and the answer comes back in the language the question was asked in. Your own messages and the
  settings follow the client language or `/dimu lang`.
- **Cheeky by default.** Snarky is the default humor level; serious and normal are one command away.
- Inactive in battlegrounds and arenas.

## Install

Install it from CurseForge like any other addon (game version: WoW Forever), or by hand:

1. Close the game.
2. Unzip the release (`MaldoesDidIMessUp-<version>.zip`) into `World of Warcraft\_forever_\Interface\AddOns\`,
   so that the folder `MaldoesDidIMessUp` is in there.
3. Start the game and enable the addon.

The addon reads the game's own Damage Meter data. That data also flows when another addon such as
EllesmereUI draws the meter and keeps Blizzard's window off. If no data arrives after a fight, the addon
asks whether to turn the built-in **Damage Meter** on (Options > Gameplay > Combat, or `/dimu meter`).

The addon loads in WoW Forever only.

## How to use

Fight. Then ask in say (`/s`), party (`/p`), raid (`/ra`) or instance chat (`/i`), or whisper (`/w`) it to
someone who runs the addon. A whispered question or `!messedup` gets a whispered answer.

| In chat | What happens |
| --- | --- |
| `Did I mess up?` / `Hab ich's verbockt?` (also vermasselt, versaut, verkackt) | Your verdict for the last fight |
| `Did Bob mess up?` / `Hat Bob verbockt?` | Bob's verdict (the first name is enough) |
| `Did #3 mess up?` / `Hat #3 verbockt?` | The verdict for group member 3 (`!messedup list` shows the numbers) |
| `Who messed up?` / `Wer hat's verbockt?` | Who messed up the most |
| `Why?` / `Warum?` right after an answer | The data behind it: numbers, the last hits before the death, all findings |
| `!messedup why Bob` / `!messedup details #3` | The same details for a group member |
| `!messedup` | Short help in chat; `!messedup options` shows the cooldown rules, `!messedup last` the last fight, `!messedup run` the instance scoreboard |

Outside a group the addon answers only you. In a group the answer goes to the group chat, posted by the one
group member whose addon is the speaker. When you die, your own verdict is also shown to you right away.

| Command | What it does |
| --- | --- |
| `/dimu me` | Your verdict for the last fight, only for you |
| `/dimu who` | Who messed up, only for you |
| `/dimu why [name or #n]` | The details behind a verdict, only for you |
| `/dimu run` | The scoreboard of the current or last instance run, only for you |
| `/dimu <name>` or `/dimu #3` | A group member's verdict, only for you |
| `/dimu say` / `/dimu say who` | Post the verdict to the group chat |
| `/dimu up` | Tell the group that the addon is running and listening |
| `/dimu last`, `/dimu fights` | A summary of the last fight, the list of recorded fights |
| `/dimu list` | Group numbers for `Did #n mess up?` |
| `/dimu status` | Damage Meter, chat lockdown and speaker status |
| `/dimu meter` | Turn the built-in Damage Meter on |
| `/dimu humor serious\|normal\|snarky` | How the verdicts are phrased (default snarky) |
| `/dimu prefix <text>` or `none` | The tag in front of every group chat line, default `[DIMU]` |
| `/dimu lang auto\|enUS\|deDE` | The language of your own messages and the settings |
| `/dimu cd <global> <asker> <others> <person>` | Cooldowns in seconds (defaults 10, 30, 120, 60) |
| `/dimu optout` | Other players' addons will not judge you in public |
| `/dimu others` | Answer questions about other players, on or off |
| `/dimu whisper` | Answer whispered questions, on or off |
| `/dimu announce` | The group announcement, on or off |
| `/dimu announce join\|full\|ready` | When it comes: on joining (default), once the group is full (5), at the first ready check |
| `/dimu announce grow` | Announce again at 5, 10, 20 and 40 members, on or off (default on) |
| `/dimu auto` | Sometimes post a verdict automatically after deaths, off by default |
| `/dimu wipe [seconds]` | The wipe offer on or off, or its cooldown (default 300) |
| `/dimu errors` | The errors the addon caught in this session |
| `/dimu options` | Open the settings |

`/didimessup` does the same as `/dimu`.

## Options

`/dimu options`, the addon compartment button at the minimap, or Options > AddOns > Maldö's Did I messed
up?. The first page has a short how-to and Maldö's links; the settings below it cover answering in the
group and by whisper, questions about other players, the cooldown notice, the announcement and when it comes, automatic
verdicts, the wipe and scoreboard offers, the opt-out, the Damage Meter reminder, humor level, language,
chat prefix, all cooldowns and how many fights are kept.

## Limits

WoW Forever runs on the modern client with its addon restrictions, and the addon lives within them:

- **No chat from addons inside dungeons and raids.** The game puts addon chat into lockdown there, and it
  also hides the text of other players' messages from addons. Inside an instance the addon therefore
  answers only you. The group debrief works as soon as you are outside again: the fights are kept, so "Did
  Bob mess up?" in front of the instance still gets an answer.
- **Only your own abilities are visible.** Whether *you* had a defensive ability or a potion ready is
  checked. For other players the verdict rests on what the Damage Meter shows: damage, healing, avoidable
  damage and the death recap.
- **Who pulled** is read from combat state and threat, not from a log. Mobs that never had a nameplate in
  range are invisible to it, and a pull by a pet is credited to nobody.
- The verdicts are rules of thumb, not a simulation. Treat them as what they are: a conversation starter.

## Reporting a problem

If something goes wrong, the addon catches the error and tells you once in chat; `/dimu errors` lists what
it caught. Please open a [GitHub issue](https://github.com/nfMalde/MaldoesDidIMessUp/issues) with the
output of `/dimu status`, the error lines, and what you did or asked. `/dimu debug` prints for every chat
line whether the addon understood it as a question and why not, which helps when a question gets no answer.

## Development

- `tools/check`: syntax check, text keys in both languages and a smoke test that loads the addon in a Lua VM
  with a stand-in for the game API and plays through fights, chat questions, cooldowns, lockdown and the
  speaker election. Needs Node: `cd tools/check`, `npm install`, `npm run check`. The same runs on every
  push and pull request. A green run proves less than a test in the game: the stand-in is a guess at the
  real API.
- `docs/CONCEPT.md`: how the addon works within Forever's restrictions, the rules, and what is still to be
  verified in the game.
- `deploy.ps1` copies the addon into the WoW Forever AddOns folder; `release.ps1` builds the zip by hand.
- Changes go through pull requests; `main` only takes merges with a green check.
- Releases are made from the Actions tab (workflow "Release"): it computes the version from the last tag,
  takes the notes from `CHANGELOG.md`, builds the package for review and, after approval, uploads it to
  CurseForge and creates the tag and the GitHub release. The package holds only the addon folder.

## License

GNU General Public License v3.0, see [LICENSE](LICENSE). The Maldö name and the Maldö avatar
(`Media/maldoe.tga`, also in the background of the logo) are Maldö's own branding and are not covered by
that licence; please do not reuse them for other projects.

## Support

The addon is free. If you like it, you can support Maldö:
[PayPal](https://www.paypal.com/donate/?hosted_button_id=SVZHLRTQ6H4VL) ·
[Discord](https://discord.gg/GbvU9sns5z) ·
[Twitch](https://www.twitch.tv/maldoe) ·
[YouTube](https://www.youtube.com/@dermaldoe)
