# 193 — No frame stalls as a fight begins or a monster dies

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 188, 192
- **Pull request:** [#193](https://github.com/zakpruitt/colony/pull/193)

## Intent

A frame has 16.7 ms at 60 frames a second. `python tools/dev.py perf` on Zak's level-60 save
(60 s, speed 1, on `dev` at `1565aa5`) shows frames that spend more than that in script alone,
which the player sees as a hitch at the two moments a fight is most watched: as it begins and as a
monster dies. This spec finds what those frames do and takes it out of them. Nothing the game
shows changes.

## What was measured

| Frame | Script | Where | Heard in it |
|---|---|---|---|
| A fight begins | 38.0 ms | `World.sync`'s `events` step 29.9 ms (the average of that step is 0.02) | `ABILITY_STARTED` x4 |
| A fight begins | 22.2 and 20.2 ms | `World.sync` 16.1 and 15.3 | `ABILITY_STARTED` x3; x1 with an `ATTACK_STARTED` |
| Three monsters die | 27.1 ms | `combat_effects.gd`'s listener on `HIT` 10.3, the `Hud` 3.4, `World.sync` 2.9 | `HIT` x4, `DIED` x3, `XP_GAINED` x12, `GOLD_GAINED` x3, `STATUS_ENDED` x9 |
| A monster dies | 18.0 and 16.8 ms | the `Hud` 4.1 and 4.0, `World.sync` 2.7 and 4.0, the `HIT` listener 2.3 | `DIED`, `XP_GAINED` x4, `GOLD_GAINED`, `STATUS_ENDED` x10 |

50 frames of 3,572 were over 8 ms. An earlier run of the lead's own profiler on the same save
showed the same two places. `CLAUDE.md` warns that the first use of a hero's or a monster's sheet
costs a few milliseconds once (`SpriteBounds.reach`): whether that is what the first row is, is
for the lane to find.

## Requirements

- **R1. The cause is found before anything is changed.** The pull request says, for each row of
  the table, which lines the time goes to and how that was measured (a clock round the suspects
  in a throwaway copy under `.shots/`, never committed), and whether the cost is once a sheet,
  once a fight or every time.
- **R2. A fight's first frame fits.** In `perf --save=<the level-60 save> --seconds=120` at speed
  1 and at speed 4, after the first 5 seconds, no frame's `events` step of `World.sync` is over
  4 ms and `World.sync` as a whole is never over 6 ms. What is worked out once for a sheet or a
  move is worked out before the fight needs it (as the stage is built or the monsters are first
  seen waiting, spread so that no single frame there goes over 6 ms either) or kept from the
  first time; it is not worked out again each fight.
- **R3. A death's frame fits.** In the same runs no `sim_event` listener takes over 3 ms for one
  event kind in a frame, and no frame's `script_ms` is over 12 ms.
- **R4. Nothing the game shows changes.** Every existing test passes unedited. Whatever is made
  earlier or kept is the same thing made later today: no effect, number, particle or pose is
  dropped, capped lower or simplified to meet R2 or R3.
- **R5. The average does not pay for it.** `script_ms` over the 120 s is no higher than before,
  and a new game's first frame of play (from `Main._ready` to the first drawn frame) is no more
  than 50 ms slower; both numbers, before and after, are in the pull request.
- **R6. The rule is written down.** `CLAUDE.md`'s paragraph on hot code names what was found, as
  it names `FxText._box` and `SpriteBounds._posed_span` today.

## Amended 2026-12-08, after R1's measurements

R1 found the two causes the table names (a sheet's reach measured whole in a fight's first frame;
a number's path worked out again for every spot it tries). R2's and R3's bounds as written also
caught costs with other causes, which this spec does not take on:

- R2 holds for the `events` step of `World.sync` at speed 1 (at most 4 ms) and for the step that
  measures reaches ahead (at most 6 ms). `World.sync` as a whole over 6 ms while a stage is built
  is spec 195's.
- R3 holds at speed 1 (no listener over 3 ms for one event kind in a frame). A frame's whole
  `script_ms` over 12 ms on a kill, where no part is large, and the listeners at speed 4, are
  spec 194's.
- R4 allows one difference: a sheet's reach is measured at the sway of the frame its sprite is
  added in, so it may differ from today's by at most 2 pixels.

## Acceptance

In `tests/acceptance/test_193_no_frame_stalls.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R2 | `test_r2_a_second_fight_works_nothing_out_again` | Named by what R1 finds: the thing counted (a static counter that exists already, or one added beside the cache, as `DeepglowRim.made` is) does not rise during the second fight with the same monsters, and has risen before the first fight's first event is shown |
| R3 | `test_r3_a_kill_builds_nothing_it_can_keep` | The same for what the `HIT` listener was found to make on a kill |
| R4 | the unedited suite | |
| R2, R3, R5 | the `perf` tables, before and after, at speed 1 and 4, in the pull request | Taken with no other lane running the suite |

For the lead to look at: the showcase's fight moments, before and after.

## Out of scope

- The steady cost of a still frame (spec 194).
- Any change to what an effect looks like or how many there are.

## Paths

- `game/world/`, `game/entities/`, `game/effects/` (not `game/effects/classes/` unless R1 finds
  the cost there), `game/hud/hud.gd`, `game/ui/frame/`
- `tools/godot/perf_steps.gd`
- `tests/acceptance/test_193_no_frame_stalls.gd`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (its `CLEARING` list, only if a function
  that asks `World.catching_up()` is added)
- `CLAUDE.md`, `docs/architecture.md`

## Open questions

None.
