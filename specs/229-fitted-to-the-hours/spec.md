# 229 — Fitted to the hours

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Economy pass
- **Depends on:** 221 to 227
- **Pull request:** [#237](https://github.com/zakpruitt/colony/pull/237)

## Intent

Specs 222 to 227 each moved a part of the economy and measured it alone. Together they miss the
hours Zak approved: Ember Deep opens near 4.8 hours (6), the Deep Maw falls near 11.5 (15), the
Camp is maxed near 40 only since mastery, embers pile up unspent, Provisions lags, the Trade
Post's second rank is never bought, and nothing has been measured past 45 hours though the plan
runs to 300. This spec changes numbers, not systems: it fits the whole to the target hours and
proves it with the headless sim, out to the end.

## The targets

Real hours of play (90 game minutes an hour), the average of seeds 1, 2 and 3 with the command
below, each seed within the window:

| Milestone | Target | Window (each seed) |
|---|---|---|
| The Claypits open | 0.33 h | 0.25 to 0.45 |
| The Old Crypt open | 2 h | 1.6 to 2.5 |
| The talent tree full | 3 h | 2.2 to 3.8 |
| Ember Deep open | 6 h | 5 to 7.5 |
| The Deep Maw beaten | 15 h | 12.5 to 18 |
| The Camp maxed | 40 h | 32 to 50 |
| The four fielded at level 100 | 120 h | 100 to 145 |
| The Colony's upgrades maxed | 250 h | 200 to 300 |
| All eight heroes at level 100 | 300 h | 250 to 360 |

```
python tools/dev.py sim --seed=N --buy-upgrades --spend-talents --winding --travel --recruit --series=E --minutes=M
```

## Requirements

- **R1. The sim can play the whole of it.** Whatever the run needs to reach the end as a player
  would is added to `sim` as flags, each off by default and tried in a tool test: fielding the
  lowest heroes once the four are capped (`--rotate`), going back to an area for the resource the
  next Colony rank is short of (`--gather`), and milestones for each target above that has none
  (`camp_maxed`, `colony_maxed`, `four_capped`, `all_capped`). The lane first measures how long a
  300-hour run takes; if over 25 minutes, it makes the long runs cheaper (a coarser `--series`,
  fewer events kept) before fitting, never by changing the simulation's results.
- **R2. Fitted, in bounded rounds.** The lane changes numbers only (data under `data/`, and
  named constants: the guardians' health and damage, kill rewards' growth, the XP curve, the
  upgrades' costs, growths, ranks' worth and `resource_growth`, the drops' amounts, `SWAP_RATE`,
  mastery's `KILLS` and `SHARE`, the Drill Yard's share) in at most six rounds, each round's
  change and its measured table written in the pull request, to bring every milestone into its
  window on every seed and the averages as near the targets as the rounds allow. A milestone
  still outside after six rounds is reported with the numbers and the lever that would move it;
  the lane does not add a system to hit it.
- **R3. The curves keep their shape.** After fitting: each of an upgrade's ranks costs more than
  the one before; the time between a hero's levels never falls from one level to the next past
  level 10 (measured from the series, fielded heroes); each guardian still beats a party that
  arrives at its area's base level (224's wall) and loses to one at its `guardian_level`; the
  bench stays within 20 levels of the four until they cap.
- **R4. Nothing idle.** In the fitted run: no resource's holding at 100 hours is more than five
  times what the dearest unbought rank asks of it (embers have a sink: the lane says which
  costs or swap carry it); every upgrade's every rank is bought before the Colony is maxed
  (the Trade Post's second included); Provisions is maxed between 25 and 80 hours; no stretch
  longer than 10 hours after the Deep Maw passes without an upgrade rank, a hero's level or a
  mastery rank gained (the series shows it).
- **R5. Old saves load, and are told.** A save from before keeps its ranks, levels and gold;
  where a number moved under it (a rank now worth less, a level now needing more XP) the hero's
  level and every rank stay, and the lane says in the pull request what such a player sees.
  Version 13 unless a migration is needed, then 14 with the migration tested.
- **R6. Written down.** `docs/balance.md` gains the fitted baseline: the command, the table
  above with each seed's hours, the 300-hour series for seed 1 (a row every 10 hours), each
  changed number old and new with why, and what was left outside. The wiki's numbers (levels,
  camp, monsters, loop) and `docs/deepglow-roadmap.md` follow. A tool test holds the early shape
  on seed 1 (the first five milestones inside their windows; under two minutes of run).

## Acceptance

The tables in the pull request and `docs/balance.md`, produced by the command; `tools/tests/godot/
test_229_fitted.py` for R1's flags and R6's shape; `tests/acceptance/test_229_fitted_to_the_hours.gd`
for R3's cost and wall rules read from the data (every upgrade's costs rise; each guardian against
a party at the two levels) and R5's old save. Existing tests that pin a number moved here are
changed to the new number and named.

## Out of scope

- New upgrades, areas, currencies, prestige or any new system; cosmetic prices (237); the view,
  but for a number it shows.

## Paths

- `data/`, `sim/` (named constants and what R1's milestones need; no new mechanic),
  `tools/dev.py`, `tools/godot/run_sim.gd`, `sim_series.gd`, `tools/tests/`
- `tests/acceptance/test_229_fitted_to_the_hours.gd`, `tests/support/`, and existing tests that
  pin a moved number or a recorded hash, changed only that far and named in the pull request
- `docs/balance.md`, `docs/wiki/`, `docs/deepglow-roadmap.md`, `docs/design/plan.md` (its
  numbers only)

## Open questions

None.
