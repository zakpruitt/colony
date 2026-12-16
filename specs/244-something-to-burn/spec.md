# 244 — Something to burn

- **Status:** landed on dev (2026-12-16)
- **Milestone:** The overnight run
- **Depends on:** 229, 239, 243
- **Pull request:** [#240](https://github.com/zakpruitt/colony/pull/240)

## Intent

229 left over a million embers in hand at 100 hours and a Colony maxed near 214 hours against a target
of 250, for one reason: a Colony row had no room to say a price past 999, so the War Banner's and the
Rampart's last ranks ask 990 of a resource that comes in at 15,000 an hour. 243 gives the row its
room. This spec sets the Colony's resource prices where they were meant to be, so gathering matters to
the end, the swap is worth using, and embers are spent. Numbers only.

## Requirements

- **R1. Numbers only, at most four rounds.** The lane changes `resource_growth` (and `resource_base` if
  it must) of War Banner, Rampart, Deep Lore, Foragers and Provisions, and their `cost_growth` where
  that is needed to hold a window; nothing else. A place to start: War Banner and Rampart near x1.18
  (a last rank near 6,700 of each). 229's round 5, x1.23, was never paid off in 300 hours. Each round's
  change and table go in the pull request and `docs/balance.md`. Probe rounds may run one seed.
- **R2. The windows hold.** With 229's command on seeds 1, 2 and 3, its first seven milestones stay in
  their windows, and the Colony is maxed between 225 and 290 hours on each seed.
- **R3. Embers are spent.** On each seed, embers held at 100 hours are at most half what the same run
  has gathered by then, and at some hour between 100 and the Colony maxed at most 150,000 are held.
  Every rank of every upgrade is bought before the Colony is maxed, and no 10-hour stretch between the
  Deep Maw's fall and the Colony maxed passes without an upgrade rank, a hero's level or a mastery
  rank. What cannot be met in the rounds is reported with its numbers and its lever.
- **R4. No price jumps.** Each rank's resource price is at least the one before's; no rank up to 15 of
  War Banner and Rampart, or 8 of Deep Lore, asks more than twice what it asks today (or than one more, where that is the larger).
- **R5. Old saves load** with every rank, resource and gold as they were; version 13.
- **R6. Written down.** `docs/balance.md` (the command, each seed's milestones, embers held and gathered
  every 10 hours on seed 1, each number old and new), `docs/wiki/camp.html`, and
  `docs/deepglow-roadmap.md`'s note on what 229 left outside.

## Acceptance

`tests/acceptance/test_244_something_to_burn.gd`: `test_r4_no_price_jumps` (read from the data, against
today's prices written in the test) and `test_r5_old_saves_load`. R2 and R3 are the tables. 229's tool
test of the early shape still passes.

## Out of scope

- Drop amounts, the swap's rate, the XP curve, the Drill Yard, guardians, cosmetics (237), any new
  upgrade or system. All eight at level 100 stays where 229 left it.

## Paths

- `data/upgrades/colony_banner.tres`, `colony_rampart.tres`, `deep_lore.tres`, `foragers.tres`,
  `provisions.tres`
- `tools/godot/sim_series.gd`, `tools/godot/run_sim.gd` (a column of resources gathered, if the series
  has none) and `tools/tests/`
- `tests/acceptance/test_244_something_to_burn.gd`, `tests/support/`, and existing tests that pin a moved
  price or a recorded hash, changed only that far and named in the pull request
- `docs/balance.md`, `docs/wiki/`, `docs/deepglow-roadmap.md`

## Open questions

None.
