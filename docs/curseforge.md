# CurseForge project description

This is the text of the CurseForge project page, kept apart from the README (which is written for the
GitHub repository). Paste it into the description editor as Markdown. The cover and later screenshots under
`docs/screenshots` are uploaded on the project page by hand.

Summary line for the project form: Ask "Did I mess up?" after a fight and get the verdict, in WoW Forever.

---

Maldö's Did I messed up? (DIMU for short) is a roleplay-friendly fight analysis for **WoW Forever**. After a
fight, ask **"Did I mess up?"** in say (`/s`), party (`/p`) or instance chat (`/i`), or whisper (`/w`) it to
someone who runs the addon, and the addon answers with data and a bit of attitude:

`[DIMU] Maldö vs. Herod: 50% of the damage taken was avoidable (Whirlwind). Yes. You messed up.`

It works for the whole group: "Did Bob mess up?", "Did #3 mess up?" or "Who messed up?" after a wipe.

For info, the group numbers and the rules, type `!messedup` in the same chats: `/s !messedup`,
`/i !messedup`, or `/w Bob !messedup` for an answer by whisper.

## What it does

- **Fight analysis without a combat log**: the data comes from the game's own Damage Meter and Death Recap
  once combat is over: damage, healing, damage taken, avoidable damage, interrupts, dispels and every death.
- **Verdicts, not just numbers**: died to avoidable damage, died with a defensive ability ready, bled out
  without a potion, drowned or fell with no enemy involved, got deleted by a burst (not your fault), healing
  was missing. Standing in the fire and living, or a fraction of the group's damage, earns a friendly tip
  instead of a verdict.
- **What you could have pressed**: up to three abilities that fit the death, plus a class tip.
- **Who pulled**: the puller and whoever brought adds. The tank may pull anything; adds brought by anybody
  else count. "Typical hunter."
- **Answers in chat** when the game allows it, otherwise only to you. Every line starts with `[DIMU]`.
- **Whispered questions** get a whispered answer; strangers get a joke instead.
- **Fair by design**: cooldowns per asker and per judged person, a stricter limit for questions about
  others, and an opt-out that other players' copies respect.
- **After a wipe** it offers to name who messed up; **after the last boss** it offers the run's scoreboard.
- **One voice per group**: several copies in a group agree on one that answers.
- Three humor levels, snarky by default. Inactive in battlegrounds and arenas.

## Commands

`/dimu me`, `/dimu who`, `/dimu why`, `/dimu run`, `/dimu say`, `/dimu status`, `/dimu options`; `/dimu`
alone lists everything. In `/s`, `/p`, `/i` or `/w`, `!messedup` shows a short help.

## Limits

Inside dungeons and raids the game locks addon chat, so the addon answers only you there; the group
debrief works once you are outside again. Only your own abilities and potions are visible to the addon;
for other players the verdict rests on the Damage Meter and the death recap.

## Languages

English and German. Questions are understood in both languages, and the answer comes in the language of the
question.

## Problems

The addon catches its errors and tells you in chat; `/dimu errors` lists them. Please report problems with
the output of `/dimu status` on GitHub: https://github.com/nfMalde/MaldoesDidIMessUp/issues

## Support Maldö

The addon is free. If you like it:
PayPal https://www.paypal.com/donate/?hosted_button_id=SVZHLRTQ6H4VL ·
Discord https://discord.gg/GbvU9sns5z · Twitch https://www.twitch.tv/maldoe ·
YouTube https://www.youtube.com/@dermaldoe
