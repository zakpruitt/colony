# 157 — The Old Crypt's monsters

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 144, 148, 150, 154
- **Pull request:** [#159](https://github.com/zakpruitt/colony/pull/159)

## Intent

Three areas' monsters move by their own scripts in Deepglow (specs 144, 148, 150 and 154). The Old
Crypt's four, the skeleton, the ghoul, the wraith and the Bone Lord, are the last old-palette figures
on the old rig. This spec moves them over the same way, from the approved sheets and notes in
`specs/144-monsters-that-move-by-their-own-script/` (`sheets/`, `NOTES.md` under "Old Crypt",
`mock/`). After it every monster in the game is a Deepglow figure with a script.

## Requirements

Each monster's moves, numbers and pieces are `NOTES.md`'s; what is written here is what must be seen
and what the notes leave open.

- **R1.** `assets/sprites/monsters/skeleton.px`, `ghoul.px`, `wraith.px` and `bone_lord.px` are, byte
  for byte, the sheets of those names in spec 144's `sheets/`, baked; the art lint passes. Every
  light on them is the area's.
- **R2.** Each of the four has a script (`game/entities/monsters/<id>_moves.gd`) and moves by it, and
  no monster is left without one. Every script's clock is mapped so its blow is on the blow itself:
  the skeleton's blade is furthest down its cut, the ghoul's lunge is furthest, the wraith's wisps
  leave the lamp, the Bone Lord's first spike breaks the floor.
- **R3. The skeleton** holds a greatsword upright in both hands; blade and head sway, and now and then
  its head chatters; the sword's runes drip, its tip glints, a rag of ten dark segments streams from
  its neck and waves, and its eyes smoke. Attack, a cut: the blade lifts back, then sweeps down
  through a quarter turn and more as it steps in 7, its jaw dropping, a trail along the sweep; at the
  blow a small wave ahead of it, five rays and eight motes.
- **R4. The ghoul** crouches and sways, its jaw hanging open on a lit mouth with two strands; its
  head twitches and its claw scratches now and then; two chain links hang from its manacle. Attack, a
  lunge and a rake: it crouches lower, jaw wider, its eye glaring white, both claws drawn back; it
  lunges 10 forward as the claws rake down one after the other, three trails; the jaw snaps shut; at
  the blow seven motes and four goo spat forward.
- **R5. The wraith** floats 5 up, drifting and leaning, its lamp arm swaying; the lamp is a hot disc
  under the hand with a pale pixel above, and it leaks a strand; six tatters bob under its hem and
  smoke falls from it. Attack: it lifts the lamp and leans back, the lamp swells and its eyes go hot;
  at the blow three wisps fly forward from the lamp and a halo opens on it; it drifts back 4.
- **R6. The Bone Lord** floats 3 up. Its two hands are drawn by its script, not its sheet: dark hands
  with pale knuckles, an orb in each palm, circling its heart on a flat ring opposite each other, one
  lap in 3.7 s, each leaving a short trail, the one behind the body hidden where the body is drawn;
  it drools, a bead runs down its spine, wisps hang under its hem, smoke falls and motes rise off its
  crown. Attack: both hands rise beside its head and spin, fingers up, the orbs larger, its eyes
  flaring to white bars; then both thrust forward and down, and from the blow five bone spikes come
  up out of the floor in front of it one after another, dark with a pale edge and a hot tip, standing
  0.6 s and sinking over 0.3 s, each throwing shards and motes, with a full wave.
- **R7.** Each is hit, dies (its script drawing nothing once dead: no hands, rag, lamp or spikes),
  is stunned, travels, is rimmed, blinks, glows and is hidden unseen as specs 144 and 148 have it, a
  cancelled wind-up eases back and a wind-up that breaks into the way home eases in (spec 150), and
  effects on the wraith's and the Bone Lord's bodies ride their hover. Each is back at its rest pose
  before its next wind-up at its own interval. The Bone Lord's guardian fight reads as today (its
  bar, name, entrance and death), and so do the quests and the words that name these monsters.
- **R8.** A room of eight of them (the four mixed) costs within 0.3 ms a frame of the same room on
  `dev` at the mean and 0.35 ms at the 99th percentile; every texture is made when the monster is
  added; no script searches the tree, formats a string or builds an array each frame or each blow; a
  shape that does not change (a hand's rows, the rag's places, a sweep's arc, the spikes) is worked
  out when the script is made, never on a first blow; nothing places pixels one `at_pixel` call
  apiece where the figure's transform taken once will do.
- **R9.** `docs/style-bible.md` (Monsters in Deepglow) has a line for each of the four,
  `docs/wiki/monsters.html` and `docs/wiki/gallery.html` show the new pictures, and the baked sheets
  are copied to `docs/wiki/sprites/monsters/`.

The shake of the screen and the flash of light the notes give a blow are not built here.

## Interfaces

None new: `MonsterMoves`, `MonsterBody`, `MonsterFrames` and `MonsterLife` as landed, and not edited.
The old rig's body plans (`Style`) and the code that poses a monster without a script are left in
place, unused by any monster: removing them is the next spec.

## Acceptance

In `tests/acceptance/test_157_the_old_crypts_monsters.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each `.px` equals its sheet in spec 144's folder; `palette = deepglow`; no pixel is a colour of the master palette that the Deepglow list does not hold |
| R2 | `test_r2_every_monster_has_a_script_and_lands_on_the_blow` | `MonsterMoves.of` gives a script for the four, and for every id in the monster list; the skeleton and the ghoul are furthest forward at the blow, less 0.02 s before and after; the wraith's wisps and the Bone Lord's first spike are drawn just after the blow and not 0.005 s before it (read from a rig advanced there, not from a flag) |
| R3 | `test_r3_the_skeleton` | The blade's and head's angles change at rest; the rag's far end moves; in an attack the blade is back before the blow and far forward at it, the body 7 forward, trail pixels along an arc; a wave, five rays and eight motes at the blow |
| R4 | `test_r4_the_ghoul` | A lit bar in the mouth whose height changes; in an attack a white eye pixel before the blow, both claws back then forward one after the other, 10 forward at the blow, three trails, seven motes and four goo |
| R5 | `test_r5_the_wraith` | It rests 5 up; the lamp's disc follows the arm as it turns; six tatters that move; in an attack the lamp is higher and larger and two eye pixels hot; three wisps and a halo at the blow, the wisps further forward a moment later |
| R6 | `test_r6_the_bone_lord` | Two hands opposite each other on the ring, further round a moment later, the one behind drawing nothing over the body; in an attack both beside the head, then forward and down; five spikes one after another from the blow, each gone 0.9 s after it rose |
| R7 | `test_r7_as_every_scripted_monster` | For each: a hit flashes it, death topples it and its script draws and sheds nothing, a stall clears its bits, unseen it shows nothing, a cancelled wind-up lands nothing and eases; over three attacks at its own interval its feet are at its rest pose before each next wind-up and nothing jumps; an impact on a wraith is 5 higher than on a ghoul of the same height; what is drawn just after each one's blow lies on its target's side, facing left and facing right |
| R8 | none | The lane's measurement, in its report |
| R9 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight with the four in the Old Crypt and the Bone Lord's
guardian fight on `dev`'s caves at both rooms (a throwaway scene that `extends Main`, as CLAUDE.md's
"Looking at the game" has it), the four at rest enlarged 3x, and a slowed sheet of each attack, each
monster attacking three times in a row at its own interval. It says what it saw: do dark figures read
in the Old Crypt's light, do the Bone Lord's hands read as hands and pass behind it, do its spikes
read, does anything of the old style still stand out.

## Out of scope

- Removing the old body plans (`Style`), the old rig's posing code and the tests of them.
- A monster's own pool of light, the screen's shake, a blow's flash of light, hurt and death moves
  of a monster's own, what a kill pays out, and what a stun does to a piece in flight.
- Redrawing any sheet.
- `MonsterDef`, anything in `sim/` or `data/`.

## Paths

- `assets/sprites/monsters/skeleton.*`, `ghoul.*`, `wraith.*`, `bone_lord.*`
- `game/entities/monsters/skeleton_moves.gd`, `ghoul_moves.gd`, `wraith_moves.gd`,
  `bone_lord_moves.gd`, with their `.uid`
- `tests/acceptance/test_157_the_old_crypts_monsters.gd`, and its `.uid`
- `tests/support/scripted_monster_fixture.gd`, and its `.uid` (the helpers tests 150 and 154 each had a
  copy of, which this spec's test needs too)
- Tests that pin the parts, pixels, colours, body plan or bounds of one of the four may follow. These
  are the last monsters on the old rig and the last figures on an old sheet, so an assert that used
  one as "a monster on the old rig" or "a figure on an old sheet" has no subject left: it is removed,
  and the pull request lists each with what it checked (a skeleton's fingerprint "as on `dev`" in
  tests 144, 148, 150 and 154; the washed or yellow-glowing or white-flashing skeleton in tests 152
  and 155; an old-rig sample in tests 007 and 013). An assert about how a fight reads, a guardian's
  fight or a monster's size is kept and re-pinned, never dropped: `test_004`, `test_007`, `test_013`,
  `test_015`, `test_020`, `test_024`, `test_038` (only samples in which one of the four is toppled),
  `test_049`, `test_054`, `test_057`, `test_066`, `test_123`, `test_131`,
  `test_144_monsters_that_move_by_their_own_script.gd`,
  `test_148_the_rest_of_mossy_hollows_monsters.gd`, `test_150_the_claypits_monsters.gd`,
  `test_152_hits_in_deepglow.gd`, `test_154_ember_deeps_monsters.gd`,
  `test_155_a_figure_stays_dark.gd`, `tests/unit/test_hud_defeat_note.gd`,
  `tests/unit/test_world_fallen.gd`, `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd`
  (at its line cap: a helper that must go there first moves another out to `tests/support/`),
  `tools/tests/test_art.py`, `tools/tests/test_007_part_pivots.py` (a failing test not on this list
  is a stop and a question)
- `docs/style-bible.md` (Monsters in Deepglow only), `docs/wiki/monsters.html`,
  `docs/wiki/gallery.html`, `docs/wiki/index.html`, `docs/wiki/sprites/monsters/`
- Spec 144's `sheets/`, `mock/` and `NOTES.md` are the reference and are not edited

## Open questions

None.
