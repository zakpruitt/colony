# 328 — Pacing tests that can fail, each run played once

- **Status:** landed, provisional
- **Milestone:** The harness, kept quick
- **Depends on:** 221, 229, 260, 274, 298, 308, 311, 312, 323, 327
- **Pull request:** [#336](https://github.com/zakpruitt/colony/pull/336)

## Intent

The tests that guard how long the game takes live in `tools/tests/godot/`. Each spec since 221 added its
own long run, its own table of "the hours before this spec" and its own band, so one hour of one run is
now judged against four pasts, the same 27-hour run is played four times in a check, and lanes widen a
band when three seeds' dice move a mean by 5%. A reviewer found bands a broken game would pass: quests
"pay more" between 1.15 and 1.81 times, where either half of what raises it gives a pass alone; a tree
"full by" the minute the run ends. This spec plays each run once and makes each of those assertions one
that fails when what it guards is gone. It changes no number of the game.

## Requirements

- **R1. No run is played twice.** In one `check`, no two tool tests play a run of the same seed and
  flags, except the two tests whose point is that a seed gives the same run twice (`test_sim_command`,
  `test_sim_winding`). Tests that read one run are in one module, since CI runs a module as a process.
  That covers at least:
  - the plain 27-hour run that 260 and 274 both play to compare with one digest: neither plays it, and
    "a run without `--works` holds none of the works' keys" is asserted on a run of an hour;
  - 274's works run played again for `--table`: the table is made from the summary it already has;
  - the three seeds to the Deep Maw that 298 and 308 both play;
  - the three 1200-minute seeds that 311 and 312 both play;
  - one player on seed 1 for 90 to 675 minutes, played by 221's long run and by 222, 223, 224, 225 and
    244: one run with a series, read at the hour each asks about.
- **R2. A milestone is judged once.** The four tables of "hours before" (298, 308, 311, 312) become one
  table of the hours milestones come today, with one rule for how far a mean may move, in one module.
  The design's own windows in 229 stay as they are, and are judged on the mean of seeds 1 to 3 in place
  of seed 1 alone.
- **R3. Early milestones are judged on twelve seeds.** A milestone every seed reaches within 300 game
  minutes is judged on the mean of seeds 1 to 12, within 8% of the mean recorded on the unchanged code;
  a later one on the mean of seeds 1 to 3, within 15%. The exceptions lanes added for single milestones
  go. Where the mean of seeds 13 to 24 (for a later milestone, seeds 4 to 6) lies outside a window on
  the unchanged code, that window is too tight for the dice: the pull request names the milestone, its
  numbers and the width it was given.
- **R4. Bands a broken game fails.** Each of these is rewritten so that it passes on the unchanged code
  and fails with what it guards taken away, and the pull request shows both for each:
  - 311's "quests pay more": with quest sizes paying as a plain quest, it fails; with skill ranks
    paying nothing more, it fails.
  - 110's "a whole tree in fair time": the run is longer than the latest minute allowed, and the
    earliest allowed is near what is measured (591 to 622 minutes), not 25.
  - 222's "lowest level under 40 after an hour" and 224's "Ember Deep shut at two hours" go: the table
    of R2 holds both more tightly. 222's "the four stay within a level" stays.
  - 308's share of fights lost, judged for Mossy Hollow on 9 wipes within a fifth: judged over all areas
    together, and for an area alone only where the unchanged code gives it 40 wipes or more.
  - GUT's `test_036`, which wants 4 of 5 seeds to beat the Slime King by minute 480 when 17 of 24 do:
    it asserts what holds on seeds 1 to 5, 6 to 10 and 11 to 15 alike on the unchanged code, at no more
    of the script's time than today.
- **R5. The check is shorter for it.** The pull request gives each module's seconds from CI (spec 327
  prints them) before and after, and the recorded seconds the shards are balanced by are those after. The recorded seconds the tool
  tests are shared out by (`tools/tests/godot/tool_times.json`) follow: a module removed loses its
  line, a module whose runs changed is timed again.

## Interfaces

`test_sim_command.run_sim` is unchanged. A test still names the spec and requirement it proves, in its
name or its first line, also when it moves to another module.

## Acceptance

The tests are the modules themselves. Tests first means here: every assertion kept is seen to pass on
the unchanged code before it moves, and every assertion of R3 and R4 is seen to fail on the change the
requirement names, made by hand and taken back. The pull request's description holds one table: each
assertion rewritten or removed, its value on the unchanged code, on the second set of seeds, and with the
guarded thing taken away. For the lead: the four tool shards' seconds against those of the run before.

## Out of scope

Any number, rule or content of the game; `sim/`, `game/`, `data/` and `tools/godot/`. `tools/dev.py` and
the workflow. The share of a guardian's damage its signature deals (298, 308), which wants a staged
fight on many seeds: its assertions stay as they are. The digests pinned in several GUT scripts. Any GUT
script but `test_036`.

## Paths

`tools/tests/godot/`, `tests/acceptance/test_036_a_livelier_start.gd`, the header comments of the
GUT scripts of 222, 224, 244, 298, 308 and 312 where they name a tool module this spec removes,
`docs/balance.md`, `docs/`,
`specs/328-pacing-tests-that-can-fail/`

## Open questions

None.
