# 200 — One pace

- **Status:** approved (Zak, 2026-12-09: "remove the speed up feature … a default 1.5x just be the normal game speed")
- **Milestone:** M11
- **Depends on:** 032, 195
- **Pull request:** —

## Intent

Colony plays at the same pace whether it is open or not: closed, it banks up to 8 hours and
replays them on the next start. A button that makes the open game run two or four times faster
has no place in that, so it goes: the button, its key, the three speeds and everything in the
code that asks "at what speed". In its place the game has one pace, one and a half times what
1x was, as a single number in a single place. A fight, a walk, a rest and an evening away all
go by that number, and every time the player reads on screen is a time by the clock on their
wall.

## What stands today

- `Main.SPEEDS` (1, 2, 4), `Main.speed`, `set_speed`, `cycle_speed`, the `speed_changed` signal;
  the purse's `speed_button` and `show_speed`; the key `F` in `KeyBook.ROWS`.
- `SimDriver` steps one tick for each 100 ms of real time and, above 1x, `speed - 1` more
  within a budget (`_step_extra`, `STEP_BUDGET_USEC`, `_extra_usec`).
- `World.speed`, read in eleven places under `game/` (`class_drawer.gd`, `bard_drawer.gd`,
  `fallen_party.gd`, `fight_moves.gd`, `quest_props.gd`, `quest_story.gd` with its
  `QUIET_SPEED`, `hud.gd`, `world.gd`'s stall window) so that what follows the simulation
  plays in game time.
- Time away: `Main.time_away` (at most `MAX_AWAY_SECONDS`, 8 hours) is replayed by
  `AwayReplay` as that many seconds of game time: at 1x, an hour away is an hour of game.
- `python tools/dev.py perf --speed`, the spec 032 tests, a unit test of the driver's extra
  ticks, and about twenty tests that set a speed.

## Requirements

- **R1. There is no speed to choose.** The button, the key `F`, `SPEEDS`, `speed`,
  `set_speed`, `cycle_speed`, `speed_changed`, `World.speed`, `QUIET_SPEED`, the driver's extra
  ticks and their budget, and `perf`'s `--speed` are gone, with nothing left that names them
  (a `harness` rule fails `World.speed`, `set_speed` or `cycle_speed` under `game/`). The purse
  is laid out without the button and nothing stands where it was; the button bar's and the
  frame's bounds (spec 068) hold at both rooms. The help lists no such key.
- **R2. One pace, in one place.** A single constant (the lane names its home under `game/`;
  called the pace here) says how many seconds of game time pass in a second of real time: 1.5.
  The driver steps a tick for each `Simulation.TICK_USEC / pace` of real time, losing no time
  to rounding over an hour (15 ticks a second, 54,000 an hour, to the tick). Nothing else in
  the code holds 1.5 or works the pace out for itself. Changing the constant to 1.0 or 2.0 and
  running the suite fails only tests that name the pace's value.
- **R3. Open or closed, the same.** An hour away replays an hour times the pace of game time,
  to the tick; at most 8 hours of real time away. The report after time away says the real
  time away.
- **R4. What follows the simulation plays at the pace.** Each place that multiplied by
  `World.speed` now plays at the pace, so a move, an act, a walk-off, a getting-up and a
  spoken line keep their shape against the simulation as they did at a whole speed; the
  stall window is as many ticks as it was at 1x times the pace, rounded up. What does not
  follow the simulation (idle sway, cloth, sparks, the UI's own motion) plays in real time as
  it does now. Quest lines are said as at 1x and 2x (none dropped).
- **R5. A time the player reads is by the wall clock.** A countdown ("Further in 0:47"), a
  clock (a fight's length, the session's, the journal's times), a rate (per second, per
  minute) and a length in a tip or a description (a cooldown, a status, a rest) say real
  seconds: 47 on screen is 47 seconds on a watch. One home turns game ticks and game seconds
  into what is shown (the lane places it with the pace), every such place uses it, and the
  pull request lists each place found. Data stays in game seconds; the wiki's numbers are
  what the game shows: an action's "every N s", the stable times, a journey's length and
  any other time a player can also read in the game are in real seconds on the wiki; a rule
  table of the simulation's own rates (damage a second, rest a second, tiles a second) may
  stay in game seconds under a line that says so.
- **R5a. A sudden hitch breaks nothing.** With several ticks arriving in one frame (a 0.2 s
  hitch at the pace): no event counts as old for that alone, no sprite moves further in a
  frame than a run allows, the leader trails as in a smooth frame, numbers and particles stay
  under their caps and sounds under the voice limit (what spec 032's R4 proved at a speed).
- **R6. Nothing else changes.** A simulation stepped the same number of ticks from the same
  seed gives the same hash as before: nothing under `sim/` changes but, if needed, a comment.
  The save's shape is unchanged and an old save loads.
- **R7. Measured at the one pace.** `perf` plays at the pace. On the level-60 save for 120 s
  the pull request gives `script_ms`, the frames over 8, 12 and 16 ms and the worst frame, as
  the base spec 198 starts from, and says how they sit against the old speed 1 and 2.
- **R8. Written down.** `docs/design/plan.md` and `docs/design/base-game.md` (the pace, no
  speed), `docs/architecture.md` ("Time", and each place that speaks of a speed, the
  stage-ahead paragraph's frame counts among them), `docs/standards.md`, `CLAUDE.md` (the
  commands table, "Measuring a stutter", the hot-code paragraph), the skills that name a
  speed, and the wiki's pages and key list.

## Acceptance

In `tests/acceptance/test_200_one_pace.gd`, `tests/unit/` and `tools/tests/`. Spec 032's tests
and the driver's extra-tick unit test are removed; a test that set a speed to hurry steps the
simulation instead, and a test that set one to prove something about speed is removed with
the thing it proved, each named in the pull request.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_nothing_answers_to_a_speed` | `Main`, `World`, `SimDriver` and the purse have no such member; `F` does nothing and is not in the help; the purse's and the bar's bounds at both rooms |
| R1 | `tools/tests/` beside the rules' other tests | A made-up script under `game/` that reads `World.speed` fails the step |
| R2 | `test_r2_an_hour_is_fifty_four_thousand_ticks` (unit) | The driver given an hour in frames of 16,667 microseconds, and in uneven ones, steps 54,000 ticks |
| R2 | `test_r2_the_pace_is_said_once` (`tools/tests/` or the `harness` step) | No `1.5` and no second definition of the pace under `game/` where a pace is meant |
| R3 | `test_r3_an_hour_away_is_an_hour_at_the_pace` | A save stamped an hour ago: 54,000 ticks replayed, the report says an hour; nine hours ago: eight |
| R4 | `test_r4_a_move_keeps_its_shape` | A blow's wind-up and its hit, a fallen hero getting up and a wanderer walking off each end on the tick the simulation says, as they did at 2x against 2x ticks |
| R5 | `test_r5_a_countdown_is_real_seconds` | The stage's countdown, a fight's clock and a cooldown in a tip, each against ticks stepped: seconds shown times 15 |
| R6 | `test_r6_the_simulation_is_untouched` | A run's state hash equals one stepped by hand; an old save file loads |
| R7 | the table in the pull request | |

For the lead to look at: the top right of the frame at both rooms, a fight, and a short clip
at the pace beside one of `dev` at 1x.

## Out of scope

- Balance: costs, experience and how long a stage takes in game time. The party gets
  everywhere one and a half times sooner by the clock, as it did for a player who pressed 2x.
- A setting for the pace.
- What spec 198 fixes (the busiest frames), though R7 measures them.

## Paths

- `game/` and `tools/` wherever a speed is named or a time is shown; `tests/`; `docs/`,
  `CLAUDE.md`, `.claude/skills/`; the wiki's pages (clips are retaken with
  `python tools/wiki_media.py` if `ffmpeg` is there, and the pull request says if not)
- nothing under `sim/` but a comment; under `data/` only the words of a description that names a
  length in seconds (`ballad.tres` "each second", `longshot.tres` "for a second",
  `thornsnare.tres` "for five seconds"): each says what a player would time by a watch, or
  names no number ("for a moment"), with no value changed

## Open questions

None.
