# 149 — Drawers paint in one go

- **Status:** withdrawn (2026-12-01)
- **Milestone:** M10
- **Depends on:** 143, 146
- **Pull request:** [#150](https://github.com/zakpruitt/colony/pull/150), closed unmerged

## Intent

A class's drawer paints its looks one pixel at a time, each pixel a canvas command of its own
(`ClassDrawer._put` calls `draw_rect`). With the Knight's four abilities drawn, a fight of four Knights
costs 0.45 to 0.8 ms a frame more than before they were, and six more classes are to come. This spec
makes a drawer hand the engine its pixels together, so a look's cost is the working out of its pixels
and little more. Nothing on screen changes.

## Outcome

Built and measured, not merged: the premise was wrong. On the fight this spec names, the per-pixel
`draw_rect` commands cost the renderer about 15 microseconds a frame; one multimesh in their place
gave the same frame time (95th percentile 5.9 to 6.6 ms against `dev`'s 6.0 to 6.3, 5.7 with the
drawers hidden). The cost is GDScript working out each pixel: about 115 ns for a call, 200 to 250 ns
for a pixel however it reaches the engine, and 1070 ns for a crescent pixel that asks a colour
callable. A real saving is in each class's own files (fewer calls a pixel, no callable a pixel, a
shape kept as a strip of rectangles), and for a party of one hero a class the looks cost about 0.1 ms
a class.

## Requirements

- **R1.** Nothing a drawer shows changes: for the same acts and sparks at the same ages, the pixels a
  drawer paints (place and colour, a later pixel over an earlier one at the same place) are the ones
  it paints on `dev`. `ClassDrawer`'s functions for a class's code (`px`, `px_rect`, `px_line`,
  `px_ring`, `px_crescent`) keep their names, arguments and meaning, and no class's drawer file is
  edited.
- **R2.** A redraw of a drawer issues a number of canvas commands that does not grow with the number
  of pixels: at most 4, however many acts and sparks are live.
- **R3.** A redraw builds no array, dictionary or string beyond buffers the drawer keeps from frame to
  frame (they may grow, and are not freed and made again each frame).
- **R4.** The fight spec 146 measured (four Knights holding every node, every ability made ready again
  every 2 s, monsters that cannot fall, 40 s of uncapped frames) has a 95th percentile frame within
  0.3 ms of the same fight with the drawers' `visible` off, and lower than on `dev`. If the lane cannot
  reach that it reports what it measured and where the time goes, and does not merge a change that
  is no faster.
- **R5.** What tests read still holds: `recording` and `recorded` give the pixels painted, `redraws`
  counts as today, and a drawer with nothing live does not redraw.
- **R6.** `docs/style-bible.md` (Ability drawers) says in a line how a drawer paints, if what it says
  today is no longer true.

Which engine call carries the pixels is the lane's choice, made by measuring at least two (one mesh of
quads, a multimesh, a texture the drawer writes its pixels into); the report gives each one's figures.
It must draw whole, opaque world pixels in the glow as today and work in the compatibility and the
forward renderers the game runs in.

## Interfaces

None new or changed. `ClassDrawer` keeps 19 public methods.

## Acceptance

In `tests/acceptance/test_149_drawers_paint_in_one_go.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_same_pixels` | For Cinder Cleave, Skyfall, Ember Guard and Whirl of Coals with every node, at five ages each, `recorded` equals a fingerprint captured on `dev` (places and colours rounded to 8 bits, seen to pass on the unchanged code first); a pixel painted twice shows the later colour |
| R2 | `test_r2_a_few_commands_however_many_pixels` | A drawer with 24 acts and 160 sparks live issues no more commands a redraw than one with a single act, and at most 4 (counted where the drawer issues them) |
| R3 | `test_r3_buffers_are_kept` | Over 60 redraws of a full drawer its buffers are the same objects and their capacity stops growing after the first few |
| R4 | none | The lane's measurement, in its report |
| R5 | `test_r5_what_tests_read` | `recorded` is filled when `recording`, empty otherwise; `redraws` stops one after the last act ends |
| R6 | none | Zak reads the page |

For Zak's playtest: the lane shoots the Knight's four abilities with every node at both rooms before
and after and says whether it can see any difference at 3x.

## Out of scope

- Any look: what an act draws, its numbers, its colours.
- Sparks' flight, acts' clocks, the caps, who is told what.
- The cost of working out a look's pixels in a class's file (the Knight's scorch and cut): a class's
  own lane.
- `FxPool`, `CombatEffects`, monsters' bits and pieces.

## Paths

- `game/effects/classes/class_drawer.gd`
- `tests/acceptance/test_149_drawers_paint_in_one_go.gd`, and its `.uid`
- `tests/acceptance/test_143_a_drawer_for_each_class.gd`, `test_146_the_knights_abilities_drawn.gd`
  (only where one reads how a drawer issues its drawing, not what it draws; the lane lists each assert
  it changed and why)
- `docs/style-bible.md` (Ability drawers only)

## Open questions

None.
