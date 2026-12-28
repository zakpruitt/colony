# 404 — The eight new figures

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 402
- **Pull request:** [#404](https://github.com/zakpruitt/colony/pull/404)

## Intent

The eight heroes Zak picked on the roster page stand in the game as drawn there: each in its own colour, with its own
silhouette, its scarf, its portrait and the picture of its artifact. Their moves come with their own specs (406 to 413);
this one gives those the figure, and the few other poses their moves are drawn in.

## Requirements

- **R1. The figures are the ones Zak picked.** `assets/sprites/heroes/<id>.px` is this spec's `sheets/<id>.px`, byte for
  byte, for all eight. The figure's `crown` may be moved by a pixel or two where a hat sits wrongly, here and in the
  spec's copy. No class looks like another any more: `looks_like` is empty on all of them.
- **R2. Their colours,** each with its `_hot` and `_dim` by the list's rule (72% of the way to white, 42%):

  | id | Colour | | id | Colour |
  |---|---|---|---|---|
  | `shellback` | `ffae10` amber | | `lamplighter` | `35e4ff` cyan |
  | `charmer` | `b8d020` snake green | | `clockmaker` | `ffaebe` rose |
  | `reaper` | `8494ff` pale blue | | `druid` | `7dff5a` leaf green |
  | `enforcer` | `dcf1ff` ice | | `shepherd` | `ccb0ff` lilac |

- **R3. What moves with what.** Parts draw in the file's order. The Shellback's `stalks`, with its eyes on them, move
  with its head: turned, bobbed and laid down with it. The Shepherd's `pet`, its lamb, rides the body until 405 gives it
  legs of its own.
- **R4. Eyes are found on whatever part they are drawn on.** Each of the eight blinks, and its picture in the frames,
  the windows and the Camp shows its eyes and what makes it itself: the Shellback's stalks, the Druid's mask, the
  Clockmaker's hat brim, the Lamplighter's lamp and the whole curl of the Shepherd's crook, though the face then stands
  to one side. A picture that cuts off what names the hero is wrong, even if a test passes.
- **R5. Their ribbons** (`HeroCloth.CLOTHS`: anchor, links, link length). The Charmer has none here: its scarf is
  alive, and 405 draws it.

  | id | Anchor | Links, length | | id | Anchor | Links, length |
  |---|---|---|---|---|---|---|
  | `shellback` | 12, 14 | 11, 2.0 | | `clockmaker` | 10, 14 | 9, 1.9 |
  | `reaper` | 10, 15 | 12, 2.0 | | `druid` | 9, 15 | 8, 1.8 |
  | `enforcer` | 8, 16 | 11, 2.0 | | `shepherd` | 10, 14 | 9, 1.8 |
  | `lamplighter` | 11, 14 | 10, 1.9 | | | | |

- **R6. Poses.** A class may have a second sheet, `<id>_poses.px`, on the figure's canvas: a part named `<pose>_<part>`
  stands in for the figure's own `<part>` while that pose is held, with its own pivot; parts the pose does not name stay
  as they are. A pose is held until another is asked for, or its hero falls or is put away; it moves, blinks, flashes,
  is rimmed and wears a status's tint as the figure does, and wears the colourway the hero wears. The four sheets of
  poses are this spec's: the Shellback without its shell (`bare`), the Charmer at its flute (`play`), the Clockmaker
  without its watch (`bare`), the Enforcer wound up, swinging, with its stick raised and with neither stick nor gloves
  (`wind`, `swing`, `up`, `bare`). They are loaded with the world, never in a fight.
- **R7. Their artifacts' pictures,** eight parts of `assets/sprites/ui/pictures_artifacts.px`, named for the artifacts
  (`shellbacks_old_shell`, `charmers_flute`, `reapers_hourglass`, `enforcers_puck`, `lamplighters_matchbox`,
  `clockmakers_key`, `druids_acorn`, `shepherds_bell`), as the three there are drawn: 16x16, dark shapes lit in gold,
  each told from the others at a glance at 1x.
- **R8. Every rule for a hero's figure holds for them:** no pixel sinks under the floor in any move, each stands back at
  rest after it, hats sit on them, the bars and status marks clear their heads, and their figures are on record
  (`python tools/dev.py record`). Nothing on record for the heroes of today moves.

## Interfaces

```gdscript
# game/entities/character_sprite.gd (the work in a small class of its own, game/entities/hero_poses.gd)
## Holds pose [param pose] of the figure's sheet of poses, until another is held; &"" is the
## figure itself, and so is a pose it has not got.
func hold_pose(pose: StringName) -> void
```

An ability's drawer calls it (`knight_guard.gd` and the rest show how a drawer reaches its hero's sprite).

## Acceptance

In `tests/acceptance/test_404_the_eight_new_figures.gd`; the tests over every figure (130 to 135, `test_380_every_figure`,
231, 233 and `tools/tests/test_art_sheets.py`) take the eight in from the data and `sheets/`, with the rows their
`ClassTable` or the code's tables give.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | in `test_130`, and `test_r1_none_looks_like_another` | the sheets are the approved ones; each class is drawn as itself |
| R2 | `test_r2_two_who_stand_together_are_told_apart` | the three tones of each; no two classes of different roles closer than 10 in OKLab (times 100) |
| R3, R4 | `test_r3_the_eyes_ride_the_head` | the stalks turn, bob and lie with the head; all eight blink; the cut of each picture holds its eyes |
| R5 | in `test_132` | the seven ribbons hang from their anchors |
| R6 | `test_r6_a_pose_is_held` | the parts it names and no others change, at their pivots; back again; a fall, a colourway, a tint, a blink; a pose nobody drew |
| R7 | `test_r7_each_artifact_has_its_picture` | its own part for each, no two alike |

**Shots to look at and to put in the pull request** (`docs/guides/looking.md`): the eight beside the Knight, Rogue and
Cleric at 1x and 3x in each of the four areas, their pictures in the frames and on the Heroes tab, every pose, a hat on
each. Compare them with `.shots/roster_page/` in the main checkout
(`C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/README.md`): Zak picked them as they stand there.

## Notes for the lane

- 402 is being built now and puts the eight in the data (unfinished, with a `looks_like`). Begin with the sheets, the
  colours, the poses and the pictures of artifacts, which need nothing of it; take its branch's first commits
  (`git log origin/dev`, or its branch on the remote) when you need the classes, and rebase when it lands.
- `HeroPortrait._eyes` asks the head alone for its eyes. `HeroLife` already looks through every part.
- The figures and poses were made from the page's rows by a script and looked at: they are right. If a rule of the lint
  or of the rig is against one, say so and what the least change would be; do not redraw it.
- Colours of one role never stand together, so the Reaper's may be near the Mage's.

## Out of scope

Moving materials, idle sparks and companions (405: the living snake, the lamb on its own legs, moths, mist), abilities
and their drawing, colourways and skins (415), the wiki (418), and any change to a hero of today.

## Paths

- `assets/sprites/heroes/`, `assets/sprites/ui/pictures_artifacts.*`, `assets/style/deepglow.txt`
- `data/heroes/` (the eight: `looks_like`)
- `game/entities/character_sprite.gd`, `game/entities/hero_poses.gd`, `game/entities/hero_cloth.gd`,
  `game/entities/hero_life.gd`, `game/entities/sprite_look.gd`, `game/entities/sheet_hulls.gd`,
  `game/ui/hero_portrait.gd`,
  `game/art/hero_looks.gd`, `game/art/gallery.gd`, and the one place in `game/world/` that makes a hero's sprite
- `tools/art.py` (a category for poses)
- `specs/404-the-eight-new-figures/sheets/` (a crown moved)
- `tests/`, `tools/tests/`
- `docs/style-bible.md` ("The cast", poses), `docs/standards.md`, `docs/architecture.md`

## Open questions

None.
