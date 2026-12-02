# 154 — Ember Deep's monsters

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 144, 148, 150
- **Pull request:** [#155](https://github.com/zakpruitt/colony/pull/155)

## Intent

Mossy Hollow's and the Claypits' monsters move by their own scripts in Deepglow (specs 144, 148 and
150). Ember Deep's four, the fire imp, the crystal beetle, the deep horror and the Deep Maw, are still
old-palette figures on the old rig. This spec moves them over the same way, from the approved sheets
and notes in `specs/144-monsters-that-move-by-their-own-script/` (`sheets/`, `NOTES.md` under "Ember
Deep", `mock/`).

## Requirements

Each monster's moves, numbers and pieces are `NOTES.md`'s; what is written here is what must be seen
and what the notes leave open.

- **R1.** `assets/sprites/monsters/fire_imp.px`, `crystal_beetle.px`, `deep_horror.px` and
  `deep_maw.px` are, byte for byte, the sheets of those names in spec 144's `sheets/`, baked; the art
  lint passes. What was ember in the mock-up (the imp's flame and fireball, the Maw's lure and throat)
  is the area's light, as those sheets and the notes' "Gold and ember" have it. The Maw's throat is
  left as its sheet has it.
- **R2.** Each of the four has a script (`game/entities/monsters/<id>_moves.gd`) and moves by it; no
  other monster moves differently than on `dev`. Every script's clock is mapped so its blow is on the
  blow itself: the imp's fireball leaves it, the beetle's lunge is furthest, the horror's eyes are all
  open and its halo begins, the Maw's jaws shut.
- **R3. The fire imp** hovers 10 up, bobbing and drifting, its wings beating between two frames, its
  head turning; a flame of two tongues stands between its horns and follows the head, sparks rising
  from it; it drools. Attack: it rises and leans back, the flame grows, a ball gathers at its hand (a
  disc with a white core that swells); at the blow it lunges forward and the ball flies forward and
  down for half a second.
- **R4. The crystal beetle** scuttles in place; its horn's tip twinkles now and then and four shards
  on its back twinkle in turn. Attack, a charge: it draws back and squats, every twinkle on and the
  horn's edge hot, then lunges 15 forward with dust behind it; at the blow four rays and a halo at the
  horn.
- **R5. The deep horror** floats 4 up and breathes; its four tentacles sway, each out of step; its
  big eye is a pale disc whose pupil looks left and right, and six small eyes open and shut each in
  its own time; it drools and two tentacles drip. Attack: it swells and rises, the tentacles close in,
  the big eye brightens and every small eye opens; at the blow a big halo and six rays fanning
  forward.
- **R6. The Deep Maw** stands 3 into the floor and breathes, its jaws moving between its frames, its
  tail swaying; its lure, a dark stalk arcing up and over to a hot pulsing disc in front of it, sways,
  drips and sheds motes; strands with a running bead hang between its teeth when its mouth is open,
  its lower lip drips and sparks drift from its throat. Attack, a snap: the jaws open wide and the
  lure brightens, then they shut as it lunges 9 forward; at the blow a full wave ahead of it and
  fourteen sparks thrown forward.
- **R7.** Each is hit, dies (its script drawing nothing once dead), is stunned, travels, is rimmed,
  blinks, glows and is hidden unseen as specs 144 and 148 have it, a cancelled wind-up eases back and
  a wind-up that breaks into the way home eases in (spec 150), and effects on the imp's and the
  horror's bodies ride their hover. The Deep Maw's guardian fight reads as today (its bar, name,
  entrance and death), and so do the quests and the words that name these monsters.
- **R8.** A room of eight of them (the four mixed) costs within 0.3 ms a frame of the same room on
  `dev` at the mean and 0.35 ms at the 99th percentile; every texture is made when the monster is
  added; no script searches the tree, formats a string or builds an array each frame or each blow,
  and a shape that does not change (the lure's stalk, the eyes' places, the rays) is worked out once.
- **R9.** `docs/style-bible.md` (Monsters in Deepglow) has a line for each of the four,
  `docs/wiki/monsters.html` and `docs/wiki/gallery.html` show the new pictures, and the baked sheets
  are copied to `docs/wiki/sprites/monsters/`.

The shake of the screen and the flash of light the notes give a blow are not built here.

## Interfaces

None new: `MonsterMoves`, `MonsterBody`, `MonsterFrames` and `MonsterLife` as landed, and not edited.

## Acceptance

In `tests/acceptance/test_154_ember_deeps_monsters.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each `.px` equals its sheet in spec 144's folder; `palette = deepglow`; no pixel is a gold or ember of the master palette |
| R2 | `test_r2_each_has_a_script_and_lands_on_the_blow` | `MonsterMoves.of` gives a script for the four; the imp's ball first flies at the blow and not 0.005 s before; the beetle and the Maw are furthest forward at the blow, less 0.02 s before and after; the horror's halo begins at the blow; a skeleton's fingerprint is `dev`'s |
| R3 | `test_r3_the_fire_imp` | It rests 10 up and its frame changes; the flame's pixels follow the head as it turns; in an attack a disc at its hand grows, then a ball begins at the blow and is further forward and lower a moment later |
| R4 | `test_r4_the_crystal_beetle` | The horn's tip is white at times and the four shards in turn; in an attack every twinkle is on and the horn's edge hot before the blow, it is 15 forward at it, with dust, four rays and a halo |
| R5 | `test_r5_the_deep_horror` | Four tentacles at different angles that change; a pupil that moves; small eyes not all open at rest; in an attack all open and the tentacles nearer each other; a halo and six rays at the blow |
| R6 | `test_r6_the_deep_maw` | Its feet 3 below the floor; the `body` frame changes at rest; the lure's disc in front of it pulses; strands only on the open frames; in an attack frame 2, then frame 0 and 9 forward at the blow, with a wave and fourteen sparks |
| R7 | `test_r7_as_every_scripted_monster` | For each: a hit flashes it, death topples it and its script draws and sheds nothing, a stall clears its bits, unseen it shows nothing, a cancelled wind-up lands nothing and a frame after it the pose is between the wound and the rest pose; an impact on an imp is 10 higher than on a beetle of the same height |
| R8 | none | The lane's measurement, in its report |
| R9 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight with the four in Ember Deep and the Deep Maw's guardian
fight on `dev`'s caves at both rooms (a throwaway scene that `extends Main`, as CLAUDE.md's "Looking
at the game" has it), the four at rest enlarged 3x beside their world sheet cards, and a slowed sheet
of each attack, each monster attacking three times in a row at its own interval. It says what it saw:
do dark figures read in Ember Deep's dim light, can the Maw's fangs be told from its throat, does the
imp's ball read, does anything of the old style still stand out.

## Out of scope

- The four monsters of the Old Crypt, and removing the old body plans (`Style`).
- A monster's own pool of light, the screen's shake, a blow's flash of light, hurt and death moves
  of a monster's own, and what a kill pays out.
- Redrawing any sheet, the Maw's throat too.
- `MonsterDef`, anything in `sim/` or `data/`.

## Paths

- `assets/sprites/monsters/fire_imp.*`, `crystal_beetle.*`, `deep_horror.*`, `deep_maw.*`
- `game/entities/monsters/fire_imp_moves.gd`, `crystal_beetle_moves.gd`, `deep_horror_moves.gd`,
  `deep_maw_moves.gd`, with their `.uid`
- `tests/acceptance/test_154_ember_deeps_monsters.gd`, and its `.uid`
- Tests that pin the parts, pixels, colours, body plan or bounds of one of the four, or use one as "a
  monster on the old rig", may follow. The crystal beetle is the last crawler on the old rig: an
  assert that used it as "a monster on the old rig" moves to the skeleton; an assert about the old
  crawler body plan itself has no monster left and is removed, named in the pull request with what it
  checked: `test_004`, `test_007`, `test_013`, `test_020`, `test_024`, `test_038` (only samples in
  which one of the four is toppled), `test_049`, `test_054`, `test_057`, `test_066`,
  `test_148_the_rest_of_mossy_hollows_monsters.gd`, `test_150_the_claypits_monsters.gd` (only a
  stand-in), `tests/unit/test_hud_defeat_note.gd`, `tests/unit/test_world_fallen.gd`,
  `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd` (at its line cap: a helper that must
  go there first moves another out to `tests/support/`), `tools/tests/test_art.py`,
  `tools/tests/test_007_part_pivots.py` (the lane lists each assert it changed and why in the pull
  request body; an assert about how a fight reads is kept and re-pinned, not dropped or loosened for
  monsters this spec does not move; a failing test not on this list is a stop and a question)
- `docs/style-bible.md` (Monsters in Deepglow only), `docs/wiki/monsters.html`,
  `docs/wiki/gallery.html`, `docs/wiki/index.html`, `docs/wiki/sprites/monsters/`
- Spec 144's `sheets/`, `mock/` and `NOTES.md` are the reference and are not edited

## Open questions

None.
