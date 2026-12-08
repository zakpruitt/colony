# 194 — A still frame costs less

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 075, 080, 192, 193
- **Pull request:** [#195](https://github.com/zakpruitt/colony/pull/195)

## Intent

Colony is an idle game: it is left running for hours, mostly showing a party walking or resting.
`python tools/dev.py perf` on Zak's level-60 save (60 s, speed 1, on `dev` at `1565aa5`) puts the
script time of an average frame at 3.33 ms, and most of it is spent by things that did not change
that frame: the stage list words itself, the goals are read again, the cave's decoration is
painted again. Specs 075 and 080 set the rule (work on a change, not on a frame); this spec holds
the pieces that drifted from it to the rule, by the numbers. Nothing the game shows changes.

## What was measured

Average milliseconds a frame, and how often it runs:

| Part | Today | Note |
|---|---|---|
| `World.sync`, `sprites` step | 0.51 | every sprite posed every frame |
| `Hud.advance`, `StageList` | 0.28 | every frame |
| `Hud.advance`, goals | 0.19 | every frame |
| `Hud.advance`, hero frames | 0.15 | |
| `Hud.advance`, journal | 0.07 | |
| `Hud.advance`, shop | 0.06 | the Camp window was closed |
| `Hud.advance` in all | 0.88 | |
| `ambience.gd` `_process` | 0.33 | |
| `ambience_level.gd` `_draw` | 0.29 | one draw every frame |
| `hero_sparks.gd` `_process` | 0.15 | |
| `hero_cloth.gd` `_process` | 0.12 | |
| `World.sync`: follow 0.10, eyes and marker 0.10, camp and quests 0.09, hide unseen 0.06 | 0.35 | |
| `script_ms` | 3.33 | |

## Requirements

Each bar is the average over `perf --save=<the level-60 save> --seconds=120` at speed 1, before
and after on the same machine with no other lane running the suite.

- **R1. The frame of the screen.** `Hud.advance` costs at most half of what it does (0.44 ms on
  the lead's machine). `StageList`, the goals, the journal and a closed shop each do no wording,
  no reading of the simulation's lists and no layout in a frame where what they show did not
  change (`ShownValues`, as the pieces spec 080 moved do).
- **R2. The cave's decoration.** `AmbienceLevel` is drawn only in a frame where something it
  paints changed; what flickers or drifts is drawn by the piece that moves, not by repainting
  the level. `ambience.gd`'s `_process` and that `_draw` together cost at most half of what they
  do (0.31 ms).
- **R3. Sprites at rest.** A sprite whose pose would come out the same as last frame's (dead and
  settled, hidden in an unseen room, or frozen by a stun at rest) is not posed again. The
  `sprites` step costs at least a quarter less (0.38 ms). The lane measures first what in the
  step costs, and says in the pull request what it cut and what it left and why.
- **R4. The whole.** `script_ms` is at least 30% lower (2.33 ms).
- **R5. Nothing the game shows changes.** Every existing test passes, edited only where a test
  of an idle screen must now allow a piece fewer draws than it did (never more). For each piece
  R1 and R2 change there is a test that it still shows a change in the frame the change is
  heard, and a case with the state already there as the piece is made (a loaded save).
- **R6. The rule holds from here.** A test in the manner of spec 075's R4 counts, over 120 still
  frames of a resting party at level 60, the draws of `AmbienceLevel` and the wordings of the
  stage list and the goals, and fails on more than one a second.

- **R7. A kill's frame fits (added 2026-12-08, from spec 193's measurements).** With 193's two
  stalls gone a kill's frame is still 13 to 18 ms of script at speed 1, with no part large:
  `Hud.advance` 3 to 4.4 ms (the place panel laid out again 0.5 to 1.0, the goals 0.7 to 1.5),
  `World.sync` 2 to 4, and 5 to 8 ms of draws and `_process` over a dozen scripts. After this
  spec, in `perf --save=<the level-60 save> --seconds=120` at speed 1 no frame after the first 5
  seconds that holds no stage change is over 12 ms of script, and at speed 4 no listener takes
  over 4 ms for one event kind in a frame. Tables to compare are taken as two processes side by
  side, not one after the other.

## Amended 2026-12-08, after the lane's measurements

- R4's bar is 28%. Nothing that moves is moved less often to reach it: the cave's dust is moved
  every frame, as today (Out of scope: "no flicker, drift or count is reduced").
- R7 is met in part and handed on: the frames over 12 ms that are left at speed 1 (20 to 8,
  worst 15.3 ms) are kill and cast frames whose cost is in `game/effects/` (`combat_effects.gd`
  on `HIT`, `XP_GAINED` and `GOLD_GAINED`, and the sending of each event to every listener),
  outside this spec's Paths. They, and the `HIT` listener at speed 4, are spec 198's.

## Acceptance

In `tests/acceptance/test_194_a_still_frame_costs_less.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_stage_list_and_goals_word_on_a_change` | Nothing worded over 120 still frames; a stage gained, a target asked and a goal met each worded in the frame they are heard |
| R1 | `test_r1_a_loaded_game_shows_its_state` | Made on a simulation already deep with a goal met: the list and the goals show it on the first frame |
| R2 | `test_r2_the_level_is_painted_on_a_change` | No draw of `AmbienceLevel` over 120 still frames; one as the party enters a dark room |
| R3 | `test_r3_a_sprite_at_rest_is_not_posed` | A dead monster settled and a hero standing through a stun are posed no more; each is posed again the frame it is revived or let go |
| R5 | the suite | |
| R6 | `test_r6_a_still_screen_stays_still` | |
| R1 to R4 | the `perf` tables, before and after, in the pull request | |

For the lead to look at: a rest, a walk through a dark room and a fight, shot before and after.

## Out of scope

- The stalls on a fight's first frame and on a death (spec 193).
- The heroes' ribbons and sparks, unless R4 cannot be met without them.
- Lowering what is shown: no flicker, drift or count is reduced.

## Paths

- `game/hud/`, `game/ui/frame/`, `game/ui/windows/shop_window.gd`, `game/ui/shown_values.gd`
- `game/ambience/`
- `game/world/world.gd`, `game/entities/character_sprite.gd`, `game/entities/monsters/monster_life.gd`
- `tools/godot/perf_steps.gd`
- `tests/acceptance/test_194_a_still_frame_costs_less.gd`, and the idle-screen tests R5 names
  (`test_075`, `test_080`), only as R5 allows
- `CLAUDE.md`, `docs/architecture.md`

## Open questions

None.
