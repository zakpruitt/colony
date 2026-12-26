# 380 — Tests that share

- **Status:** landed, provisional
- **Milestone:** The code, kept easy to add to
- **Depends on:** 186, 328, 377, 379, 381
- **Pull request:** [#379](https://github.com/zakpruitt/colony/pull/379)

## Intent

On 2026-12-25 Zak asked for the tests to be cleaned up, and for what is left to follow one form that is easy
to extend. The suite is 2,555 tests in 386 scripts, 150,000 lines, and most of what is wrong with it is one
thing: a script tests its own monster, class or window by copying what the last script did. A new monster
means a copy of six tests; 260 long numbers that the game came to are typed into 36 scripts, so a change
meant to alter them is made by hand wherever they stand; and six scripts each play two hours to show that
looking at the Camp changes nothing. This spec makes what every monster, class, figure and game is held to
one test over all of them, gives each helper one home, and lets the harness keep it so. The game does not
change.

## Requirements

- **R1. Every monster is held to the same.** One test goes over `data/monsters`: its sheet, its light, how
  it is hit, stalled, cancelled and dies. A monster's own script tests only the moves it alone makes.
- **R2. Every ability drawn is held to the same.** One test goes over the class drawers: each ability is
  drawn, its later landings too, and nothing is drawn of a landing no one was in.
- **R3. Every class is held to the same.** One test goes over a table a class: its numbers, its spender,
  that every ability and node is worth having, that it is shown and told as itself. A new class writes its
  table (`tests/support/classes/<class>.gd`).
- **R4. How the game plays is on record.** Thirteen games, among them parties of every class, one at each
  guardian and a busy colony that asks for everything there is, come to the states and tell of the events they
  did when last recorded. Between them they meet every kind of event but two, which are named with the tests
  that play them. A save keeps the fields it kept.
- **R5. A number no one chose is not typed into a test.** Digests, traces and layouts are read off the game
  into `tests/recorded/`, by one command (`dev.py record`), which says which of them moved.
- **R6. Showing a game changes nothing in it.** One test plays the busy colony with every window open, on
  each of its pages in turn, beside a twin that no one sees.
- **R7. A helper has one home, and the harness holds it.** What several scripts share is on `ColonyTest`, a
  fixture or a class under `tests/support/`; no test script loads another or is another's base; a member that
  nothing uses fails; what a test read out of the game's source is a rule of the harness.
- **R8. The suite takes less time.** A test plays no longer than it needs to notice the code broken: the
  guardians' win rates (020 R5) are read off 60 fights, not 200; a stage is held for an hour, not eight, for
  the quests passed by in it (351 R1); a kiln's time away (255 R8) is played with quick batches, and that two
  real ones fit in eight hours is a sum. A frame a test waits for is a sixtieth of a second on any machine.

## Interfaces

`ColonyTest` gains the helpers named in the `godot-headless-test` skill's table, and
`assert_as_recorded(what: String, found: Variant)`. `ClassTable`, `RecordedGames`, `Recorded`, `Pictures`,
`PxSource`, `Saves`, `KeptReaches`; the fixtures under `tests/support/` are classes with a name.
`python tools/dev.py record [--only=<script>]`. `Rule.under` holds resources as it holds scripts.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_monster` | each check, over every monster there is |
| R2 | `test_380_every_drawer` | each check, over every class's four |
| R3 | `test_380_every_class` | each check, over every class there is |
| R4 | `test_380_recorded_games` | the games, the kinds of event they meet, the save's fields |
| R5 | `test_380_every_figure`, `tools/tests/test_records.py` | every figure on record; the command |
| R6 | `test_380_a_game_watched` | seen to fail with each window, page and piece paying a coin a frame |
| R7 | `check`'s `harness` step, `tools/tests/test_suite.py` | its rules, each on an example |
| R8 | `test --times` | the seconds before and after, in the pull request |

A test or an assert that goes has one in place that is at least as hard, shown by breaking the code, or the
pull request says that it goes and why. The whole suite passes; the numbers on record are those the scripts
held, where the two can be compared.

## Out of scope

The game's own code, but for what only tests read there. The numbers of the game. `addons/gut/`.

## Paths

`tests/`, `tools/`, `docs/`, `.claude/skills/`, `CLAUDE.md`, `specs/380-tests-that-share/`, and in `game/`
the members only tests read: `game/ambience/ambience_level.gd`, `game/effects/combat_effects.gd`,
`game/effects/classes/bard_drawer.gd`, `game/effects/classes/witch_doctor_drawer.gd`,
`game/entities/monsters/clay_colossus_moves.gd`, `game/ui/frame/hero_frame_view.gd`,
`game/world/quest_props.gd`

## Open questions

None.
