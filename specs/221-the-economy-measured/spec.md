# 221 — The economy, measured by one command

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 036, 049, 140, 200
- **Pull request:** [#222](https://github.com/zakpruitt/colony/pull/222)

## Intent

Zak asked for a progression and economy pass whose every claim is proven with the headless
simulation. `python tools/dev.py sim` prints one summary at the end of a run and its party never
leaves the first area, so it cannot say how long anything takes for a player who follows the game.
This spec makes the one command answer that: a party that travels as areas open, a row of numbers
every so often, and the real hours of every milestone. It changes nothing the game does (tools and
docs only); every later spec of the pass reports its balance with it.

## Requirements

- **R1. Nothing changes without the new options.** A `sim` run given neither `--travel` nor
  `--series` prints the summary it prints today, key for key and value for value, except two new
  keys, `milestones` (R4) and `state_hash` (`Simulation.state_hash()` at the end of the run). The tool tests that read a summary pass unedited, but
  `test_140_sim_summary.py`, whose `SUMMARY_KEYS` lists the summary's keys and gains the two.
- **R2. `--travel`: the party follows the game.** With it, each time an area opens
  (`SimEvent.Kind.AREA_OPENED`) the run sends the party to that area's stage 1
  (`Simulation.set_destination`). Nothing else differs: it buys and spends only as
  `--buy-upgrades` and `--spend-talents` say. On seed 1 with both of those and `--winding`, 60
  game minutes end with the party in `ember_deep` and all four areas open.
- **R3. `--series=E`: a row every E game minutes.** The summary gains `series`, a list with one row
  for each whole E minutes of the run (`--minutes=60 --series=15` gives four), each row holding:
  `game_minutes`; `real_hours` (the game time through `GamePace`, so 90 game minutes is 1.0);
  `area` and `stage` (where the party stands) and `safe` (its last stable stage there);
  `level_lowest` and `level_highest` of the four going down; `gold` (held) and `gold_gained` (every
  `GOLD_GAINED` since the start); `gold_an_hour` and `xp_an_hour` (gained in the row's span for
  each real hour of it; XP is the average of the four going down); `upgrades` (id to rank) and
  `resources` (id to count); and `wipes` and `fights_won` in the row's span. E is above 0, else
  the command fails with a message that names the option.
- **R4. Milestones, in real hours.** Every summary holds `milestones`, each the real hours
  (through `GamePace`, to two decimals) at which it first held, or null: `area_opened` and
  `guardian_beaten` (each a dictionary by area id, every area listed); `tree_full` (all four going
  down hold every node of their class's tree); `level` (a dictionary for 10, 24, 50 and 100: the
  lowest of the four reached it); `camp_maxed` (every upgrade at its highest rank) and
  `upgrade_maxed` (a dictionary by upgrade id). The levels listed are one constant in the script.
- **R5. Measuring changes nothing.** The state hash at the end of a run is the same with and
  without `--series`, and so is every other key of the summary.
- **R6. `--table`: the rows as text.** With `--series`, `--table` prints the rows as an aligned
  table under a header (real hours, area and stage, levels, gold held, gold an hour, XP an hour,
  wipes) and then the milestones one a line, instead of the JSON.
- **R7. The baseline is written down.** `docs/balance.md` is new: how to measure (the command, what
  `--travel` plays and does not, that hours are real hours at the one pace), the target hours of the
  pass (below), and today's numbers as the command prints them for seeds 1, 2 and 3 over 1800 game
  minutes (`--buy-upgrades --spend-talents --winding --travel --series=180`), with the milestones of
  each seed. The targets, as Zak approved them on 2026-12-15: The Claypits open at 20 minutes, the
  Old Crypt at 2 hours, Ember Deep at 6 hours; the talent tree full at 3 hours; the Deep Maw beaten
  at 15 hours; the Camp's upgrades maxed at 40 hours; four heroes at level 100 at 120 hours; the
  Colony's upgrades maxed at 250 hours; all eight heroes at the cap at 300 hours. The first ten
  minutes stay as they are. `CLAUDE.md`'s command table and the wiki's technical page name the new
  options.

## Interfaces

```
python tools/dev.py sim --seed=N --minutes=M [...] [--travel] [--series=E] [--table]
```

`tools/godot/run_sim.gd` takes `--travel=true`, `--series=E`. What it adds may live in a script of
its own beside it (`tools/godot/sim_series.gd`), which later specs of the pass extend with their own
milestones: keep the list of milestones one table.

## Acceptance

In `tools/tests/godot/test_221_sim_series.py` (it starts Godot). Keep its runs short: 60 game minutes
or less each.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_plain_run_is_as_it_was` | a run without the options has no `series`, and every key the summary had before, with `milestones` |
| R2 | `test_r2_travel_follows_the_areas` | seed 1, 60 minutes: ends in `ember_deep`, four areas open; without `--travel` it ends in `mossy_hollow` |
| R3 | `test_r3_a_row_each_span` | four rows for 60 by 15, the keys above, `real_hours` 1/6 apart, `gold_gained` never falling; `--series=0` fails by name |
| R4 | `test_r4_milestones_in_real_hours` | on the R2 run every area has an `area_opened` hour in rising order, `level["10"]` is set and `level["100"]` is null |
| R5 | `test_r5_measuring_changes_nothing` | the same run with and without `--series` agrees on every other key |
| R6 | `test_r6_table` | `--table` prints a header, one line a row and the milestones, and no JSON |

R7 is read by the reviewer.

## Out of scope

- Any change under `sim/`, `game/` or `data/`: no number of the game moves here.
- A smarter player (one who goes back for resources, benches heroes or resets talents).
- Running long series in CI: the baseline in `docs/balance.md` is run by the lane, once.

## Paths

- `tools/dev.py`
- `tools/godot/run_sim.gd`, `tools/godot/sim_series.gd`
- `tools/tests/godot/test_221_sim_series.py`
- `tools/tests/godot/test_140_sim_summary.py` (`SUMMARY_KEYS` only)
- `docs/balance.md`
- `CLAUDE.md` (the command table's `sim` row)
- `docs/wiki/` (the technical page's commands)

## Open questions

None.
