# 260 — The works in balance

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 253, 255, 257
- **Pull request:** —

## Intent

The camp works went in with placeholder numbers. This spec makes the headless run play them as a player who
looks in every two hours would, measures where the kiln and the Beacon fall in the 300-hour economy, and
moves the works' own numbers until they fall where they should, without moving anything Zak already
approved.

## Requirements

- **R1. The run plays the works.** `python tools/dev.py sim --works` plays, at a look every two real hours
  (`--works-look=H` changes it): every hero back is collected; every benched hero at camp is sent on the
  short trip (as long as the look) to the open area whose resource the works' next need is shortest of, else
  the one the Colony's next rank is shortest of; the kiln's next level is built when it can be paid; batches
  are queued while they can be; the Beacon's next stage is raised when it can be. Without `--works` a run
  is what it is today, to the hash.
- **R2. The summary tells it.** With `--works` the summary gains `trips`, `hauled` (by resource),
  `batches`, `firebrick`, `kiln_levels` (the real hour each was built, null if never) and `beacon_stages`
  (the same, a stage); `--series` rows gain `firebrick` and `beacon`; `--table` prints them.
- **R3. The works fall where they should.** Over seeds 1, 2 and 3, 300 hours, with `--winding --travel
  --buy-upgrades --spend-talents --recruit --rotate --gather --works`, the mean of the three is:

  | Milestone | Target, real hours |
  |---|---|
  | The kiln built | 7 to 12 |
  | The kiln's last level built | 60 to 100 |
  | The Beacon's footing | 12 to 25 |
  | The Beacon's light | 160 to 240 |

  and no seed misses a band by more than a quarter of its width. Reached by changing only: the trips'
  hauls, the kiln's level prices, its batch's inputs, output and time, its `finish_at`, and the Beacon's
  stage prices. The Beacon's four prices stay in rising order and the recipe stays clay and embers.
- **R4. Nothing approved moves.** With `--works` against without, each milestone of `docs/balance.md`'s
  targets (the areas opening, the Deep Maw, the Camp's and Colony's upgrades maxed, four heroes at 100, all
  eight at the cap) moves by no more than 5 % on the mean of the three seeds, and gathering adds no more
  than 15 % to any resource's total over the 300 hours.
- **R5. It is written down.** `docs/balance.md` gains "After spec 260: the camp works": the command, the
  numbers before and after, the table of R3 per seed, R4's comparison, and what was changed and why. The
  wiki's camp page carries the final numbers.

## Interfaces

`tools/godot/run_sim.gd` gains a `WorksPlayer` inner class beside `GatherPlayer` (`look(sim)`, and what it
counted). `tools/dev.py sim` passes `--works` and `--works-look` through.

## Acceptance

- `tools/tests/godot/test_260_the_works_in_a_run.py`: a short seeded run with `--works` reports trips,
  batches and a kiln level (R1, R2), and the same run without the flag prints the summary it prints today
  (its hash recorded before the change).
- `tests/acceptance/test_260_the_works_in_balance.gd`: the data holds what the balance run settled on: the
  Beacon's prices rise, their sum in batches at the last level's time is between 150 and 260 hours of
  firing less what a queue of four lets a two-hour look keep going, and each trip's haul an hour falls with
  its length (R3's shape, cheap to check). The bands themselves are R5's record, not a test: a 300-hour run
  is too long for the suite.
- Tests that pin a number this spec moves (test_253, test_255, test_257, test_256's words) change only
  there, each named in the pull request.

For Zak's playtest: whether a look every two hours feels like it earns something, and whether the Beacon's
last stage is a goal worth the wait.

## Out of scope

New trips, workshops, materials or great works. Changing an upgrade's price, a hero's XP, a monster or an
area's opening. A sink for firebrick beyond the Beacon.

## Paths

- `tools/godot/run_sim.gd`, `tools/dev.py`, `tools/tests/`
- `data/trips/`, `data/workshops/`, `data/great_works/`
- `tests/acceptance/test_260_the_works_in_balance.gd`; tests 253, 254, 255, 256, 257, 258, 259 and 262 only where they
  pin a number moved, or where a moved price changes what a test must hold to reach its case
- `docs/balance.md`, `docs/wiki/`, `docs/architecture.md`, `CLAUDE.md` (the `sim` command's flags)

## Open questions

None.
