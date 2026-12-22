# 274 — The camp's second round in balance

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 260, 264, 266, 268, 271
- **Pull request:** [#278](https://github.com/zakpruitt/colony/pull/278)

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

Knacks, finds, the apothecary, draughts and the notice board went in with numbers nobody has measured,
and each of them gives gold, materials or strength the 300-hour economy was fitted without. This spec
makes the headless run play them as a player who looks in every two hours would, measures what they
add, and moves their own numbers until they are a reason to look in and not a second income, without
moving anything Zak approved.

## Requirements

- **R1. The run plays the round.** With `--works`, at each look the run also: sends each hero to gather
  in the area of its knack when that area is open, its resource is one the works or the Colony still
  need, and the kiln's next batch is not short of anything (or the knack's area gives what it is short
  of); else as today; builds the apothecary's next level when it can be paid, after the kiln's next
  when both can; queues tonics while it can; pours a draught when none runs and the store holds its
  price (lucky while a Camp or Colony upgrade is still to buy, else wise while a hero is under the cap,
  else keen); hands in every request that is done, and takes down each one not done whose area is not the one the
  party is in. Without `--works` a run is what
  it is today, to the hash.
- **R2. The summary tells it.** With `--works` the summary gains `finds` (by find id), `find_gold`,
  `tonics`, `apothecary_levels` (the real hour each was built, null if never), `draughts` (poured, by
  id), `draught_hours` (real hours one ran), `requests` (handed in, by kind), `requests_dismissed`, `request_gold` and `request_materials` (by
  material);
  `--series` rows gain `tonics` and `draught` (the one running, or empty); `--table` prints them.
- **R3. The round falls where it should.** Over seeds 1, 2 and 3, 300 hours, with `--winding --travel
  --buy-upgrades --spend-talents --recruit --rotate --gather --works`, the mean of the three is:

  | Measure | Target |
  |---|---|
  | The apothecary built | 2 to 8 real hours after the Old Crypt opens |
  | The apothecary's last level built | 120 to 190 real hours |
  | A draught running, over hours 100 to 300 | 45 % to 70 % of the time |
  | A draught running, in the 30 hours after the apothecary is built | 15 % to 35 % |
  | Requests handed in, an hour, once the board is open | 0.3 to 0.7 |
  | Gold from requests, of all gold earned | 4 % to 9 % |
  | Gold from finds, of all gold earned | 1 % to 3 % |
  | Material from salvage, of all that material made | 3 % to 10 % |
  | Hauls with a knack against without (the same run, `--no-knacks` for the other) | 10 % to 20 % more resource gathered |

  and no seed misses a band by more than a quarter of its width. Reached by changing only: the
  apothecary's prices, inputs, output, time and `finish_at`; a draught's price, length and amount; a
  find's chance, weight and amount; a knack's share; a request's count, weight and reward, and the
  board's two waits. The kiln's and the Beacon's milestones of spec 260 stay inside their bands; if the
  round pushes one out, the lane moves the round's numbers, not theirs.
- **R3a. Where a request asks.** An empty place draws its request's area as the area the party is in two
  times in three, and else evenly from the other open areas (all of them when the party's own cannot
  take the request drawn); the share is a constant of `Requests` and one of this spec's levers. The
  draw stays one fork of the place and the tick. `test_271` follows where it pins an even draw.
- **R4. Nothing approved moves far.** With the round played against a `--works` run that plays none of
  it (`--no-round`: no knack, no find, no apothecary, no draught, no board), each milestone of
  `docs/balance.md`'s targets (the areas opening, the Deep Maw, the Camp's and Colony's upgrades maxed,
  four heroes at 100, all eight at the cap) comes no more than 8 % sooner and no later, on the mean of
  the three seeds. All eight at the cap is told apart: the run's player leaves the area its heroes level in
  to gather for the Colony's last ranks as soon as it has their gold, so more gold sooner makes it level later.
  That row is met when the XP an hour in Ember Deep is within 3 % of the run without the round.
- **R5. It is written down.** `docs/balance.md` gains "After spec 274: the camp's second round": the
  command, the numbers before and after, R3's table per seed, R4's comparison, what was changed and why,
  and what a player who never pours or hands in gives up. The wiki's camp page carries the final
  numbers. A change to a number that a test pins is made in that test, named in the pull request.

## Interfaces

`tools/godot/run_sim.gd`'s `WorksPlayer` gains the plays of R1, in a class of its own if it would pass
its caps; `--no-knacks` and `--no-round` are options of the `sim` command for the comparisons only (the
simulation gains a way to leave a knack out only if the tool cannot: the lane says which it chose). The
summary keys are R2's, exactly.

## Acceptance

`tools/tests/godot/test_274_the_round_in_a_run.py`: R1 a 27-hour run of seed 2 with `--works` builds
the apothecary, pours and hands in (each count above 0), and the ledgers close (tonics made less poured
is the store's; gold counted as request and find gold is no more than gold earned); R2 the keys, the
series columns and the table's headings; without `--works` the digest is the one recorded today. R3
and R4 are the lane's measured tables in `docs/balance.md`, each row inside its band, with the commands
that give them; the reviewer reads the tables against the bands. `test_140_sim_summary.py` keeps the
plain summary's keys.

## Out of scope

Any number of the kiln, the Beacon, a trip's base haul, an upgrade, a hero or a monster. New content.
Anything on screen. A draught the player model chooses by reading the fight.

## Paths

- `tools/godot/run_sim.gd` and classes beside it, `tools/dev.py` (the options), `tools/tests/`
- `data/workshops/apothecary.tres`, `data/materials/`, `data/draughts/`, `data/finds/`, `data/trips/`
  (only `find_chance`), `data/classes/` (only a knack), `data/requests/`, and the constants of the
  board's waits and the knack's share where they live under `sim/`
- `sim/party/requests.gd` for R3a, `tests/acceptance/test_271_the_notice_board.gd` where it pins the
  draw; `tools/tests/godot/test_260_the_works_in_a_run.py`, whose ledger may count `request_materials`
  and whose pins of spec 260's own milestones may run with `--no-round`
- tests that pin one of those numbers, only that number: `test_264`, `test_266`, `test_267`, `test_268`,
  `test_270`, `test_271`, `test_273` if landed
- `docs/balance.md`, `docs/wiki/`, `docs/architecture.md` (the tool's options)

## Open questions

None.
