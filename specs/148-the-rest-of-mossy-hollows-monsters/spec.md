# 148 — The rest of Mossy Hollow's monsters

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 144
- **Pull request:** [#149](https://github.com/zakpruitt/colony/pull/149)

## Intent

The slime and the cave bat move by their own scripts in Deepglow (spec 144). The other three monsters
of Mossy Hollow, the spider, the goblin and the Slime King, are still old-palette figures on the old
rig and stand out against the green caves. This spec moves them over the same way, from the approved
sheets and notes in `specs/144-monsters-that-move-by-their-own-script/` (`sheets/`, `NOTES.md`,
`mock/`), so the whole first area is in the new style.

## Requirements

- **R1.** `assets/sprites/monsters/spider.px`, `goblin.px` and `slime_king.px` are, byte for byte, the
  sheets of those names in spec 144's `sheets/`, baked; the art lint passes. The Slime King's crown
  and sunken coins are in the area's light as those sheets have them, not gold.
- **R2.** Each of the three has a script (`game/entities/monsters/<id>_moves.gd`) and moves by it; no
  other monster moves differently than on `dev`.
- **R3. The spider**, as `NOTES.md` has it: it hangs 16 pixels up on a thread, a dim line with a pale
  bead every 7 pixels, the beads running down it at 20 pixels a second (the card's words, not the
  mock-up's code), from its back up to the ceiling above it; it bobs and sways, tucks its legs (frame
  1) for a moment now and then, and a strand of venom hangs under it. Attack: it pulls up 4 and tucks,
  then drops the 16 to the floor by the blow, bites (two hot pixels under its fangs for a quarter of a
  second) and at the blow throws three web lines fanning forward 26 pixels and five motes; its legs
  are tucked again as it climbs back.
- **R3a.** A dead monster's script draws nothing of its own (no thread, strand, bubble or bead) while
  its figure topples: this holds for every scripted monster, the slime and the bat too, and is the
  rig's doing, not each script's.
- **R4.** The spider's thread ends at the ceiling as the room is drawn (`RoomShape.ceiling_row` for its
  column, not the room's rectangle), is never longer than 96 pixels (above that it ends dim in the
  dark), and goes with the spider: none for a dead, toppled or unseen one.
- **R5. The goblin**: it hops in place, its head lifting a pixel at the top of each hop and turning,
  its arm (with the jagged blade) swaying; the blade drips. Attack, a stab: the arm draws back and up
  and then thrusts 7 pixels forward as the body lunges 10 and leans, furthest at the blow itself (its
  clock is mapped as the slime's is); at the blow a wide streak from
  the blade's place 20 pixels forward, six motes and one arc.
- **R6. The Slime King**: it breathes; its crown bobs and rocks over it; five dim bubbles rise in it;
  three dim motes circle its core; three beads run down its flanks; goo drips along its width and
  motes rise off the crown, in the area's light. Attack, a jump: it crouches, jumps 14 up and 5
  forward, the crown a pixel higher at the top, and comes down on the blow with a wave along the floor
  both ways and twelve goo. As with the slime, the mock-up's clock is mapped so the landing is on the
  blow.
- **R7.** Each is hit, dies, is stunned, travels, is rimmed, blinks, glows and is hidden unseen as
  spec 144 has it (its R9 to R13), a cancelled wind-up eases back, and effects on the spider's body
  ride its hover. A guardian's fight (`test_020`, `test_024`) reads as today: the Slime King's bar,
  name, entrance and death are unchanged.
- **R8.** A room of eight of them (the three mixed) costs within 0.3 ms a frame of the same room on
  `dev`, mean and 99th percentile; every texture is made when the monster is added, none in a fight;
  no script searches the tree, formats a string or builds an array each frame.
- **R9.** `docs/style-bible.md` (Monsters in Deepglow) has a line for each of the three,
  `docs/wiki/monsters.html` and `docs/wiki/gallery.html` show the new pictures, and the baked sheets
  are copied to `docs/wiki/sprites/monsters/`.

The numbers are the notes' and are the scripts' constants. The shake of the screen and the flash of
light the notes give a landing are not built here.

## Interfaces

None new: `MonsterMoves` and `MonsterBody` as landed. If a script needs something they do not give
(the ceiling over a monster for the thread), it is one read-only member on `MonsterBody` set by
`MonsterLife`, named in the pull request.

## Acceptance

In `tests/acceptance/test_148_the_rest_of_mossy_hollows_monsters.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each `.px` equals its sheet in spec 144's folder; `palette = deepglow`; no pixel of the Slime King is a gold of the master palette |
| R2 | `test_r2_each_has_a_script_and_no_other_changed` | `MonsterMoves.of` gives a script for the three; a skeleton's pose over an idle and an attack is as on `dev` (a fingerprint of rounded numbers, captured on `dev`) |
| R3 | `test_r3_the_spider` | It rests 16 up; a thread is drawn from its back upward with beads 7 apart that are lower a moment later; frame 1 shows now and then; in an attack it is 4 higher before it is at the floor at the blow; two hot pixels under the fangs after; three lines reach 26 forward and five bits begin at the blow |
| R4 | `test_r4_the_thread_ends_at_the_ceiling` | In a winding room the thread's top is the shape's ceiling over the spider's column; under a ceiling more than 96 up it is 96 long; a dead and an unseen spider draw none |
| R5 | `test_r5_the_goblin` | It hops; the head is a pixel up at the top; a drip begins at the blade; in an attack the arm is behind its rest before the blow and 7 forward at it, the body 10 forward; a streak 20 long, six bits and an arc at the blow |
| R6 | `test_r6_the_slime_king` | Crown bobs and rocks; bubbles, circling motes and beads are drawn inside its outline; in an attack it is squashed, then 14 up, then down at the blow with a wave both ways and twelve goo; every colour is the area's or `fill` |
| R7 | `test_r7_as_every_scripted_monster` | For each: a hit flashes it, death topples it and stops its script and pieces, a stall clears its bits, unseen it shows nothing, a cancelled wind-up lands nothing; an impact on a spider is 16 higher than on a goblin of the same height |
| R8 | none | The lane's measurement, in its report |
| R9 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight with all five Mossy Hollow monsters and the Slime King's
fight on `dev`'s caves at both rooms, the three at rest enlarged 3x beside their world sheet cards, and
a slowed sheet of each attack. It says what it saw: does the thread read, is the Slime King's crown
clear in green, does anything of the old style still stand out in the area.

## Out of scope

- The twelve monsters of the other areas, and removing the old body plans (`Style`): they stay for
  those twelve.
- A monster's own pool of light, the screen's shake, a landing's flash of light, hurt and death moves
  of a monster's own, and what a kill pays out.
- Redrawing any sheet.
- `MonsterDef`, anything in `sim/` or `data/`.

## Paths

- `assets/sprites/monsters/spider.*`, `goblin.*`, `slime_king.*`
- `game/entities/monsters/spider_moves.gd`, `goblin_moves.gd`, `slime_king_moves.gd`, with their `.uid`
- `game/entities/monsters/monster_body.gd`, `monster_life.gd` (only for the one member Interfaces
  allows, and so that a dead monster's script is asked to draw nothing), `game/world/world.gd` (only
  to hand a monster what that member needs), `game/world/labyrinth_view.gd` (the ceiling over a point
  is its to answer, beside `shapes` and `is_open`; `world.gd` is near its 1000 lines)
- `tests/acceptance/test_148_the_rest_of_mossy_hollows_monsters.gd`, and its `.uid`
- Tests that pin the parts, pixels, colours, body plan or bounds of one of the three, or use one as "a
  monster on the old rig" or "a character that does not glow", may follow; that last kind moves to a
  monster of the same body plan still on the rig (the skeleton for the goblin, the crystal beetle for
  the spider): `test_004`, `test_007`, `test_012`, `test_013`, `test_015`, `test_020`, `test_024`,
  `test_031`, `test_038` (only samples in which one of the three is toppled), `test_049`, `test_051`,
  `test_057`, `test_066`, `test_101`, `test_123`, `test_131`,
  `test_144_monsters_that_move_by_their_own_script.gd` (its goblin fingerprint moves to the skeleton),
  `tests/unit/test_hud_defeat_note.gd`, `tests/unit/test_world_fallen.gd`,
  `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd`, `tools/tests/test_art.py`,
  `tools/tests/test_007_part_pivots.py` (the lane lists each assert it changed and why in the pull
  request body; an assert about how a fight reads is kept and re-pinned, not dropped; a failing test
  not on this list is a stop and a question)
- `docs/style-bible.md` (Monsters in Deepglow only), `docs/wiki/monsters.html`,
  `docs/wiki/gallery.html`, `docs/wiki/sprites/monsters/`
- Spec 144's `sheets/`, `mock/` and `NOTES.md` are the reference and are not edited

## Open questions

None.
