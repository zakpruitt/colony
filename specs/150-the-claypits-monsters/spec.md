# 150 — The Claypits' monsters

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 144, 148
- **Pull request:** [#152](https://github.com/zakpruitt/colony/pull/152)

## Intent

Mossy Hollow's five monsters move by their own scripts in Deepglow (specs 144 and 148). The Claypits'
four, the mud golem, the clay hound, the ogre and the Clay Colossus, are still old-palette figures on
the old rig: orange on an orange cave. This spec moves them over the same way, from the approved
sheets and notes in `specs/144-monsters-that-move-by-their-own-script/` (`sheets/`, `NOTES.md` under
"Claypits", `mock/`).

## Requirements

Each monster's moves, numbers and pieces are `NOTES.md`'s; what is written here is what must be seen
and what the notes leave open.

- **R1.** `assets/sprites/monsters/mud_golem.px`, `clay_hound.px`, `ogre.px` and `clay_colossus.px`
  are, byte for byte, the sheets of those names in spec 144's `sheets/`, baked; the art lint passes.
  What was gold or ember in the mock-up (the ogre's buckle and crystal, the Colossus's kiln) is the
  area's light, as those sheets and the notes' "Gold and ember" have it.
- **R2.** Each of the four has a script (`game/entities/monsters/<id>_moves.gd`) and moves by it; no
  other monster moves differently than on `dev`. Every script's clock is mapped so its blow's furthest
  reach or landing is on the blow itself (as the slime's, the goblin's and the Slime King's are). The
  hound's blow is its bite: the bar, the jaws and the motes begin at the blow, in the middle of the
  leap, and it lands after as the notes have it.
- **R3. The mud golem**: its arm sways and its head dips as it breathes; its chest glows, a hot disc
  that pulses, with a bead running down the crack and a strand between its legs; bits fall off it.
  Attack, an overhead slam: the arm goes up and over, the body leans back then forward, and at the
  blow a small wave runs along the floor in front of it with eleven shards.
- **R4. The clay hound** has three drawn frames (sit, bow, leap), each with its own pivots for tail,
  body and head. It sits, wagging and panting, tilting its head now and then, and drools. Attack: it
  bows, shivering and creeping back; leaps 17 forward and 9 up; bites at the blow (a hot bar at its
  mouth, two streaks closing like jaws, five motes); lands, trots back in three hops and bounces,
  happy, its tail wagging. Dust at take-off and at landing.
- **R5. The ogre** has two heads that look opposite ways, the right one nodding, the left one
  drooling; a club that sways; a staff whose crystal pulses with a bead running down its pole. Attack:
  the club goes up as the crystal swells and its light streams in an arc to the club, whose nine studs
  turn white one after another; the club comes down with a trail, and at the blow a full wave, twelve
  shards and a hot flash with twelve motes where it lands. After, the slack head laughs.
- **R6. The Clay Colossus** stands still. Its kiln burns, eleven flames reshuffled eight times a
  second; one eye slides along its slit; the kiln runs over in a dashed trickle with two beads, drops
  at the foot and a strand from the other lip; sparks rise from the kiln and the shoulders. Attack, a
  stomp: both arms go overhead, the body rises and drops, the flames grow, and at the blow a full
  wave, sixteen shards and sixteen sparks.
- **R7.** Each is hit, dies (its script drawing nothing once dead), is stunned, travels, is rimmed,
  blinks, glows and is hidden unseen as specs 144 and 148 have it, and a cancelled wind-up eases back.
  The Clay Colossus's guardian fight reads as today (its bar, name, entrance and death), and so do
  the quests and the words that name these monsters.
- **R7a.** A wind-up that begins while a monster is still coming back from its last blow (the hound
  attacks every 0.7 s and its way home takes longer) eases from the pose it interrupts over the same
  0.22 s a cancelled wind-up takes; no monster jumps in one frame. This is the rig's doing
  (`MonsterLife`), for every scripted monster.
- **R8.** A room of eight of them (the four mixed) costs within 0.3 ms a frame of the same room on
  `dev` at the mean and 0.35 ms at the 99th percentile; every texture is made when the monster is added; no script searches
  the tree, formats a string or builds an array each frame, and a shape that does not change (an arc,
  a trail, the studs' places) is worked out once.
- **R9.** `docs/style-bible.md` (Monsters in Deepglow) has a line for each of the four,
  `docs/wiki/monsters.html` and `docs/wiki/gallery.html` show the new pictures, and the baked sheets
  are copied to `docs/wiki/sprites/monsters/`.

The shake of the screen and the flash of light the notes give a landing are not built here.

## Interfaces

None new: `MonsterMoves`, `MonsterBody` and `MonsterFrames` as landed. If the hound's frames need the
rig to move a part's pivot with its frame and it does not, that is a change to `MonsterFrames` or
`MonsterLife` named in the pull request, and the bat's, the spider's and the Slime King's tests still
pass unedited.

## Acceptance

In `tests/acceptance/test_150_the_claypits_monsters.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each `.px` equals its sheet in spec 144's folder; `palette = deepglow`; no pixel is a gold or ember of the master palette |
| R2 | `test_r2_each_has_a_script_and_lands_on_the_blow` | `MonsterMoves.of` gives a script for the four; for the golem, the ogre and the Colossus, its lowest or furthest forward is at the blow, less 0.02 s before and after; the hound's bite bar first shows at the blow and not 0.02 s before; a skeleton's fingerprint is `dev`'s |
| R3 | `test_r3_the_mud_golem` | The chest's disc is drawn and its size changes; a bead is lower on the crack a moment later; in an attack the arm is up before the blow and down at it; a wave and eleven bits begin at the blow |
| R4 | `test_r4_the_clay_hound` | Frame 0 at rest with a wagging tail; in an attack frame 1, then frame 2 while it is 17 forward and up, a hot bar at its mouth at the blow, back at its place in three hops; each frame's parts turn about that frame's pivots |
| R5 | `test_r5_the_ogre` | The two heads turn opposite ways; the crystal's disc pulses; in the wind-up dots lie along an arc from crystal to club and the studs whiten in order; a wave, twelve bits and a flash at the blow; the left head bobs after |
| R6 | `test_r6_the_clay_colossus` | Eleven flames on the kiln that change; the eye's bar moves along the slit; a trickle below the kiln; in an attack both arms are overhead and the flames taller, then a wave, sixteen shards and sixteen sparks at the blow |
| R7 | `test_r7_as_every_scripted_monster` | For each: a hit flashes it, death topples it and its script draws and sheds nothing, a stall clears its bits, unseen it shows nothing, a cancelled wind-up lands nothing |
| R7a | `test_r7a_a_wind_up_eases_from_the_way_home` | A hound struck into a second wind-up 0.7 s after its blow, stepped a frame at a time: at the frame the wind-up begins its figure moves at most 3 pixels, and through the ease no frame moves more than 3 pixels beyond what the script's own pose moves in it (the leap itself is about 7 a frame); the same for a slime attacked again mid-landing |
| R8 | none | The lane's measurement, in its report |
| R9 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight with the four in the Claypits and the Colossus's guardian
fight on `dev`'s caves at both rooms (a throwaway scene that `extends Main`, as CLAUDE.md's "Looking
at the game" has it), the four at rest enlarged 3x beside their world sheet cards, and a slowed sheet
of each attack. It says what it saw: do dark figures read on the orange cave, is the Colossus's kiln
clear, does the hound's leap read, does anything of the old style still stand out.

## Out of scope

- The eight monsters of the Old Crypt and Ember Deep, and removing the old body plans (`Style`).
- A monster's own pool of light, the screen's shake, a landing's flash of light, hurt and death moves
  of a monster's own, and what a kill pays out.
- Redrawing any sheet.
- `MonsterDef`, anything in `sim/` or `data/`.

## Paths

- `assets/sprites/monsters/mud_golem.*`, `clay_hound.*`, `ogre.*`, `clay_colossus.*`
- `game/entities/monsters/mud_golem_moves.gd`, `clay_hound_moves.gd`, `ogre_moves.gd`,
  `clay_colossus_moves.gd`, with their `.uid`
- `game/entities/monsters/monster_frames.gd`, `monster_life.gd` (only for what Interfaces allows and
  for R7a)
- `game/hud/monster_thumb.gd` (only so a thumb's size is whole pixels: the ogre's sheet is 53 tall and
  is shown at half size)
- `tests/acceptance/test_150_the_claypits_monsters.gd`, and its `.uid`
- `tests/acceptance/test_148_the_rest_of_mossy_hollows_monsters.gd` (only its R2's "no monster outside
  this list has a script", which breaks with every area: it becomes "every monster with a script has
  a Deepglow sheet and every monster without one has none", and its `SCRIPTED` list is left as the
  five of Mossy Hollow)
- Tests that pin the parts, pixels, colours, body plan or bounds of one of the four, or use one as "a
  monster on the old rig", may follow; that last kind moves to a monster of the same body plan still
  on the rig (the skeleton for a figure with a head, the crystal beetle for one on legs):
  `test_004`, `test_007`, `test_013`, `test_020`, `test_024`, `test_038` (only samples in which one of
  the four is toppled), `test_049`, `test_054`, `test_057`, `test_066`,
  `tests/unit/test_hud_defeat_note.gd`, `tests/unit/test_world_fallen.gd`,
  `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd` (984 of its 985 lines: a helper that
  must go there first moves another out to `tests/support/`), `tools/tests/test_art.py`,
  `tools/tests/test_007_part_pivots.py` (the lane lists each assert it changed and why in the pull
  request body; an assert about how a fight reads is kept and re-pinned, not dropped or loosened for
  monsters this spec does not move; a failing test not on this list is a stop and a question)
- `docs/style-bible.md` (Monsters in Deepglow only), `docs/wiki/monsters.html`,
  `docs/wiki/gallery.html`, `docs/wiki/sprites/monsters/`
- Spec 144's `sheets/`, `mock/` and `NOTES.md` are the reference and are not edited

## Open questions

None.
