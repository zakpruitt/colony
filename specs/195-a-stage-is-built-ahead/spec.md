# 195 — A stage is built ahead, not in one frame

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 192, 193
- **Pull request:** [#198](https://github.com/zakpruitt/colony/pull/198)

## Intent

When the party nears another stage, `LabyrinthView.set_focus` builds that stage's whole picture in
one call (`_build_level`: its tiles, its doorways and ladders) and tells its listeners
(`level_built`: the cave's decoration), all inside one frame of `World.sync`. Spec 193 measured
that frame on Zak's level-60 save at speed 4: `World.sync` 50 to 102 ms, three such frames in 120
seconds, the build and its listeners 39 to 77 ms of it, the monsters added as waiting 3 to 7 ms
and the tile layer's first draw 4 to 8 ms more. It is the longest stall left in play. This spec
spreads that work over the frames before the stage can be seen. Nothing the game shows changes.

## How the game shows stages today

The played world is zoned (`World` sets `LabyrinthView.zoned`): one stage is kept, the one the
focus is on. As the party crosses, `set_focus` frees the stage it left and builds the one it
entered in the same call, so there is no "near" stage to have ready: the stage is first needed
in the frame it must be seen. Building ahead therefore means making the stage the party's course
leads to (up or down: the simulation knows which crossing it walks toward, and a wipe or an
order can turn it) before the crossing, hidden and answering no question, beside the one shown,
and swapping it in at the crossing. A view that is not zoned (tests, the tools) builds stages
within `BUILD_RADIUS` and is stepped the same way.

## Requirements

- **R1. The cost is measured first.** The pull request says, for a stage change at speed 1 and at
  speed 4, how the frame's time divides among `_build_level`'s parts, each `level_built`
  listener, `World._scan_waiting`, `World._change_stage` and the first draw of the new layers,
  measured with a clock in a throwaway copy under `.shots/`.
- **R2. A stage is built in steps.** A stage that comes within reach of the focus is built a part
  a frame (a budget of work a frame, as `World.REACH_STEPS` is for reaches), its listeners told
  when it is whole, and what they do is spread the same way if R1 finds them costly. In
  `perf --save=<the level-60 save> --seconds=120` at speed 1 and at speed 4, after the first 5
  seconds, no frame's `World.sync` is over 8 ms and no frame's `script_ms` is over 16 ms because
  of a stage change (compared as two processes side by side).
- **R2a. The stage ahead is hidden.** While a stage is made ahead in a zoned view, everything the
  view answers (`zone_look`, `shapes`, `doorways`, `is_open`, `ceiling_over`, `visuals_at`,
  `open_rects_near`, `built_depths`) and everything drawn is the shown stage's alone;
  `level_built` is heard for the new stage, and `level_freed` for the one left, in the frame of
  the swap, in today's order. The decoration made for it ahead is not drawn, lit or heard before
  the swap. A stage made ahead that the party then does not go to (a wipe, a retreat, an order,
  another area) is freed without either signal.
- **R3. Never seen half-built.** A stage is whole before any tile of it can be on screen or be
  asked about: if the camera, a question (`shapes`, `doorways`, `is_open`, `ceiling_over`,
  `visuals_at`, `open_rects_near`) or `built_depths` reaches a stage that is part-built, the rest
  is built then, at once, as today. A loaded save, an area travelled to, `show_labyrinth` and a
  catch-up build what they need at once.
- **R4. Nothing the game shows changes.** A stage built in steps is, node for node and tile for
  tile, the stage built whole; the decoration on it is the decoration made today from the same
  seed. Every existing test passes unedited.
- **R5. Nothing left behind.** A part-built stage the focus leaves is finished or freed, never
  kept half-made; `level_freed` is told only of a stage `level_built` was told of.
- **R6. The average does not pay for it.** `script_ms` over the 120 s is no more than 1% higher
  at either speed (side-by-side pairs, three of each, in the pull request; a stage made ahead
  inside a window that holds no change of stage is work the window before it did at once, so
  "no higher" cannot be met at speed 1), and a new game's first frame is no more than 50 ms
  slower. A frame with nothing to build allocates nothing for the building, and a stage is not
  made ahead earlier than it need be to be whole at the crossing.
- **R6a. A monster made ahead sways as it would have.** A sprite made before its stage is shown
  takes its phase as the world takes it, from the count of sprites at that moment: after a
  change of stage every monster's phase is what the unchanged code gives it, each its own.
  `CharacterSprite` gains no public method for this (it is at gdlint's 20: a static or a
  parameter), and nothing outside it writes its private count.
- **R7. Written down.** `docs/architecture.md` says how a stage's view is built; `CLAUDE.md`'s
  "Measuring a stutter" drops the stage change from what a slow frame may be.

## Acceptance

In `tests/acceptance/test_195_a_stage_is_built_ahead.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R2 | `test_r2_a_stage_is_built_over_several_frames` | With the focus moved toward the next stage, no one call of `set_focus` does more than the budget (a counter beside the work, as `SpriteBounds.measured` is), and `level_built` is heard once, when it is whole |
| R2a | `test_r2a_the_stage_ahead_is_hidden` | Zoned, mid-build and built: every answer equals the shown stage's, no node of the stage ahead is visible, no signal was heard; after the crossing the signals come in today's order; after a wipe mid-build the stage ahead is gone and nothing was heard |
| R3 | `test_r3_a_question_finishes_the_stage` | Each question asked of a part-built stage answers as a whole one does; a `show_labyrinth` and a far jump of the focus leave nothing part-built |
| R4 | `test_r4_built_in_steps_is_built_whole` | For three seeds and two areas, flat and winding: every layer's used cells and their tiles, the doorways, the ladders and the decoration's nodes are equal to those of a stage built at once |
| R5 | `test_r5_a_stage_left_is_not_kept_half_made` | The focus turned back mid-build: the stage is whole or gone, and `level_freed` pairs with `level_built` |
| R4 | the unedited suite | |
| R2, R6 | the `perf` tables in the pull request | |

For the lead to look at: a walk across a stage change at speed 4, shot before and after.

## Out of scope

- What a stage looks like, and how many stages are kept built.
- The cost of a kill's frame and of a still frame (spec 194).

## Paths

- `game/entities/character_sprite.gd` and what it hands its phase to, for R6a only; a second new
  script under `game/world/` for the sprites made ahead
- `sim/expedition/` for a read-only answer to "which stage does the party walk toward", if none
  exists (no new state, no hash part; `Expedition` stays within its caps)
- `game/world/labyrinth_view.gd` and a new script beside it for the stepped build (the view is
  at 465 lines; keep the build's working out of it), `game/world/world.gd`, `game/ambience/`
- `tools/godot/perf_steps.gd`
- `tests/acceptance/test_195_a_stage_is_built_ahead.gd`
- `CLAUDE.md`, `docs/architecture.md`

## Open questions

None.
