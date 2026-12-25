# 333 — An area remembers while the party is away

- **Status:** built, awaiting Zak: it changes the economy he approved
- **Milestone:** Read back and made plain
- **Depends on:** 049, 093, 297, 323
- **Pull request:** [#331](https://github.com/zakpruitt/colony/pull/331) (draft; not to be merged before Zak decides)

## Intent

A read of the simulation found that a journey resets the area the party arrives in: a guardian beaten a
minute ago stands again, an opened cache is full again, and a first visit's rolls (a champion, a quest
and its size) come round again. A player can bend that by walking, ten seconds there and back. This spec
makes an area keep its timers while the party is away. It was requirement R2 of spec 323, built and
tested there, and taken out before merging because of what it does to the late game.

## What it costs, measured

The measuring player of `sim --travel --works` goes to whichever resource it is shortest of. Late in a
300-hour run on seed 1 it changed area 178 times an hour and opened almost exactly one refilled cache
on every journey (10,397 caches in 10,318 journeys). With this rule it makes 86 journeys an hour and
opens 0.7 caches on each, so the same resources take about twice as long to gather.

| Seed 1, 300 hours | Before | With 323 alone | With this rule too |
|---|---|---|---|
| The Colony maxed | 260.6 h | 261.9 h | not within 300 h |
| War Banner maxed | 237.7 h | 239.0 h | 287.1 h |
| Gold earned | 237M | 235M | 188M |
| Hours away from Ember Deep after hour 160 | 56.5 | 58 | 100 |

Over seeds 1 to 3 with this rule: all eight heroes at 100 come 7.1% later, gold is 20.9% lower, and the
Colony is maxed at 269 h on seed 3 (224 h before) and not within 300 h on seeds 1 and 2. Early
milestones move little; `docs/balance.md` in the pull request has every row.

## For Zak to decide

1. Whether a journey should refill an area at all. If the refill is meant (a reason to travel), this
   spec is closed unbuilt and the reviewer's finding is answered "as designed".
2. If it should not: what the Colony's last ranks should ask, or what a cache should hold, so that the
   Colony is maxed where the economy's plan has it. The measuring player would be measured again.

## Requirements

- **R1. An area remembers while the party is away.** Within a game that stays open, leaving an area and
  coming back finds each chamber as time left it: a beaten guardian stays away its 1,800 seconds, an opened
  cache its 600, and visits go on counting, so what a first visit rolled (a champion, a quest and its size)
  does not come round again. A loaded game still starts every chamber fresh, as today.

## Acceptance

`tests/acceptance/test_333_an_area_remembers.gd`: beats a guardian and opens a cache, travels away and
back inside their timers and finds both still gone, then outside them and finds both back; and shows a
load starts fresh. `docs/balance.md`'s baseline is measured again and its rows updated.

## Out of scope

Saving chambers' records. Any price or need: those are the decision above.

## Paths

`sim/`, `tools/godot/`, `game/dev/showcase_moments.gd` (only `_cut_to_area`: the showcase cuts to an
area as a load finds it, fresh), `tools/tests/godot/` (only a recorded digest this spec moves), `tests/`,
`docs/`, `specs/333-an-area-remembers/`

## Open questions

The two under "For Zak to decide".
