# 159 — A shield in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 152, 155
- **Pull request:** [#160](https://github.com/zakpruitt/colony/pull/160)

## Intent

A shielded fighter is drawn inside a cyan rectangle two pixels outside its body. With dark figures
and thin abilities in class colours that box is now the loudest thing in a fight: a Cleric's Rise or
Sanctified puts four of them across the party, and they hide what is drawn on the heroes. This spec
replaces the box with a ward that belongs to the art: a thin dome over the fighter in its own
colours, which wears away as the shield is used.

## Requirements

- **R1. A dome, not a box.** A shielded fighter has a thin arc over it in place of the rectangle: the
  upper half of an ellipse, one pixel thick, as wide as its body plus 3 pixels a side and reaching 3
  pixels over its head, its two ends coming down to the body's middle height. Nothing is drawn below
  that, and no rectangle anywhere. It follows the fighter as it moves and hovers; like the box
  before it, it stays at the fighter's standing place through a lunge.
- **R2. In the fighter's own light.** The arc is the wearer's pale colour: a hero's class
  (`Deepglow.of_class`), a monster's area, through the colours `HitColours` already keeps for each
  fighter. No cyan, blue or navy of the master palette.
- **R3. It wears away.** With more than two thirds of the shield left the arc is whole, with a slow
  glint, one white pixel, running along it once every two seconds. With more than a third left it is
  dashed (three pixels on, two off). Below that it is dotted (one on, three off), in the same
  colour: the dots alone say it is thin, since a dim colour cannot be seen on a cave's wall. The steps are the ones the box has today, from the same share.
- **R4. It breaks.** When a shield ends with none left (used up, not timed out) six motes of the
  arc's colour fly outward from where the arc was and fade in 0.3 s, through `World.fx` under a
  budget, and only if `World.may_animate` says so for the event that ended it. A shield that times
  out simply goes.
- **R5.** `StatusMarks.drawn(id)` says "ward:whole", "ward:worn" or "ward:thin" in place of
  "outline:cyan", "outline:blue" and "outline:navy". Every other mark, mote, tint and star is drawn
  as on `dev`.
- **R6.** The arc's points are worked out once for a body size and kept (a table by width and
  height), not each frame; the colours are fetched once per fighter, not by name each frame; the
  glint and the dashes come from the frame's time without building an array or a string, and the
  word noted for the tests is a constant, not formatted each frame. With the starting four and four
  monsters all shielded, `StatusMarks`' draw costs no more than on `dev` (the lane times both).
- **R7.** `docs/style-bible.md` (effects) says how a shield is drawn, and `docs/wiki/combat.html`
  where it says how a shield looks.

## Interfaces

`StatusMarks.shield_color(id)` and `SHIELD_COLORS` are removed if nothing outside the file uses them
(nothing does on `dev`). `StatusMarks.shield_left(id)` stays.

## Acceptance

In `tests/acceptance/test_159_a_shield_in_deepglow.gd`. Headless Godot still calls `_draw`, so the
tests read what `StatusMarks` recorded it drew (its words, and the rectangles it painted, kept for
the tests as other drawers keep theirs).

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_dome_not_a_box` | For a shielded Knight and a shielded bat: painted pixels above the body's middle height forming an arc as wide as the body plus 6, its top 3 over the head; none below the middle; no full-height vertical run; the arc moves with the sprite when it is moved and rides a hover |
| R2 | `test_r2_in_its_own_light` | The Knight's arc is the Knight's pale, the Mage's the Mage's, a slime's Mossy Hollow's pale; no painted pixel is cyan, blue or navy of the master palette |
| R3 | `test_r3_it_wears_away` | A whole shield paints an unbroken arc and, over two seconds, one white pixel at different places along it; after blows that leave half, gaps of two; after blows that leave a fifth, single pixels three apart in the same colour; the steps change at two thirds and one third |
| R4 | `test_r4_it_breaks` | A shield used up throws six motes in the arc's colour that are gone by 0.3 s and counted in their budget; a shield that times out throws none; a stale event throws none |
| R5 | `test_r5_the_words` | `drawn(id)` holds "ward:whole", then "ward:worn", then "ward:thin" as the shield is used, and never a word beginning "outline:"; a burning, stunned, taunting fighter's other words are those of `dev` |
| R6 | `test_r6_nothing_built_each_frame` | The same shielded fighter drawn over sixty frames asks for its arc's points once (a counter on the table) and its colours once |
| R7 | none | Zak reads the pages |

For Zak's playtest: the lane shoots the starting party all shielded (a Cleric with Rise or
Sanctified) in a fight at both rooms beside the same moment on `dev`, a shield whole, worn and thin
enlarged 3x, and a shield breaking frame by frame, under `.shots/159/`. It says what it saw: can a
shield still be noticed, can the three steps be told apart, and is what is drawn on a shielded hero
clear now.

## Out of scope

- The Knight's own guard look and any class drawer's ring for a shield (Ward's ring, Star Ward).
- The colours of status motes, marks, tints and stars: those colours carry meaning.
- The shield's icon on the HUD, numbers, and what a shield does.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/status_marks.gd` (and a new small file beside it for the arc's table if the file's
  size asks for one, with its `.uid`)
- `game/effects/combat_effects.gd` (only a budget's row for the motes, if a new one is needed; it is
  near its line cap)
- `tests/acceptance/test_159_a_shield_in_deepglow.gd`, and its `.uid`
- Tests that pin the shield's box or its words may follow, for those alone:
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd` (only a shield's extent in a covering check),
  `tests/acceptance/test_076_one_pool_for_effects.gd` (only a budget's or a clearing function's name)
  (the lane lists each assert it changed and why in the pull request body; an assert that a shield
  shows, dims as it is used and goes when it ends is kept; a failing test not on this list is a stop
  and a question)
- `docs/style-bible.md` (the effects part only), `docs/wiki/combat.html`

## Open questions

None.
