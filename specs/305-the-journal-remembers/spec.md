# 305 — The journal remembers

- **Status:** landed, provisional
- **Milestone:** UI
- **Depends on:** 062, 293, 303
- **Pull request:** [#306](https://github.com/zakpruitt/colony/pull/306)

## Intent

The journal holds the party's last 50 lines, and forgets them all when the game closes: a level 60
party opened again reads "Your party's story begins with its first adventure". An idle game is opened
and closed many times a day, so its story is nearly always empty. After this the journal comes back
as it was left, with a line for the time away between. No rule of the simulation changes.

## Requirements

- **R1. The journal is kept.** Whenever the game saves, the journal's lines (each one's clock, words
  and tone, newest first, at most `Journal.CAPACITY`) are saved with it, by `Main`, beside the stamp it
  already adds: the simulation's own save and its state hash are untouched.
- **R2. It comes back.** A loaded game's journal shows the saved lines, in order, each with its tone
  and with a hero's or class's name coloured as when it was written; the news ticker stays quiet (it
  tells what happens now). A save with no journal, or with one that is not a list of well-formed lines,
  loads as today with an empty journal: a bad line is left out, never an error, and never a refused
  save.
- **R3. The time away is one line.** When a replay of time away ends, the journal gains one line above
  the kept ones and below anything new: `Away 3h 12m: Mossy Hollow 3 to 17, 1 guardian, 2 levels`. The
  time and the place are the away report's own words (`AwayStory`), the place left out when the party
  is where it was; guardians are those slain and levels the sum over the heroes, each left out at zero
  and singular at one; `Away 3h 12m` alone when nothing counted. No time away, no line.
  The same holds when the game sleeps while open: the lines of before the sleep are carried across as
  kept lines, and when a report still open is added to, the line with the totals takes the place of
  the away line before it, so nothing is told twice.
- **R4. An older day reads as older.** Kept lines are drawn one step dimmer than this session's, with
  a thin rule and `Earlier` between the two when both are there; with only kept lines, no rule.
- **R5. A new game starts clean.** A new game, and a save the game refuses, start with an empty journal
  and today's first words.
- **R6. The wiki says so**, on the page that tells the journal.

## Interfaces

```gdscript
# game/hud/journal.gd
func to_save() -> Array            # of Dictionary: {"time": String, "words": String, "tone": String}
func restore(saved: Variant) -> void   # anything not such an Array is an empty journal

# the save file, added by Main as SAVED_AT_KEY is
const JOURNAL_KEY: String = "journal"
```

## Acceptance

`tests/acceptance/test_305_the_journal_remembers.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_journal_is_kept` | play, save: the file's journal against the window's lines; `Simulation.to_save()` has the keys it had and the run's hash is unchanged |
| R2 | `test_r2_it_comes_back` | save, build a new `Main` on the file: lines, tones and a coloured name; the ticker empty; saves with no journal, a string for a journal, and one bad line among good ones |
| R3 | `test_r3_the_time_away_is_one_line` | a load with time away: the line's words against the report's numbers, its place among the lines; none without time away |
| R4 | `test_r4_an_older_day_reads_as_older` | the colour of a kept line against a new one, the rule and its word, and no rule with only kept lines |
| R5 | `test_r5_a_new_game_starts_clean` | a new game and a refused save |
| R6 | reviewer | the page reads true |

For Zak's playtest: whether one line is enough for the time away, with the report already shown.

## Out of scope

- A longer journal, pages, a search or filters.
- Keeping the party tally, the news ticker or which windows were open.
- What the away report shows, and any new line for something the journal does not tell today.

## Paths

- `game/hud/journal.gd` (the two methods, the kept lines' mark and the away line), a new small class
  under `game/hud/` if `Journal` nears its cap, `game/ui/windows/journal_panel.gd` or whichever file
  draws the journal's rows, `game/main.gd` (the save's key, the restore and the away line's call),
  `game/hud/hud.gd` only to hand the journal over
- `tests/acceptance/test_305_the_journal_remembers.gd` (new); `tests/support/` for a helper;
  `test_062_goals_stages_and_news.gd`, `test_093_side_paths_and_caches.gd` and
  `tests/unit/test_save_progress.gd` only where one lists the save file's exact keys or the journal's
  rows by count
- `docs/wiki/`, `docs/architecture.md` ("Saving" and the journal's part), `docs/guides/ui.md`

Not `sim/`, not `game/save/` (spec 303 is changing `away_replay.gd` and `away_report.gd`: read the
report, do not change it).

## Open questions

None.
