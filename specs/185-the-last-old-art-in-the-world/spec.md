# 185 — The last old art in the world

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 180
- **Pull request:** —

## Intent

A few pieces of the world are still in the old look: the ladder between a stage's floors is a
brown wooden one, the surface is a bright sky and grass, the XP mote is blue and cyan, the spark
is a master-palette sheet, the stars of a stun are yellow with a dark outline, and mending motes
are the Ranger's green whoever mends. This spec brings each into Deepglow, so nothing drawn in
the world is outside it.

Zak asked for the game to be finished in Deepglow and will iterate on the result. Lanes may
design small props themselves; where a rule here is silent the lane chooses, and says so.

## Requirements

- **R1. The ladder.** `assets/sprites/tiles/ladder.px` is a Deepglow sheet: a dark ladder
  (`fill`, `mid`, the area's dark steps) with its rails and rungs caught by the area's light on
  the top-left, drawn in Mossy Hollow's names and shown in each area's own as the ambience's
  props are. It reads against each area's wall, and a hero climbing it is not lost on it. Its
  parts and size are unchanged.
- **R2. The surface.** `assets/sprites/tiles/surface.px` is a Deepglow sheet: a night sky near
  `fill` and dark ground with a lit edge, wherever the game shows it. If the game no longer shows
  it anywhere, the lane says so and stops on this requirement for the lead's ruling rather than
  deleting it.
- **R3. The XP mote.** `assets/sprites/fx/mote.px` is a Deepglow sheet in `bone` with a `white`
  core, as experience is the `bone` line in the frames. No blue or cyan.
- **R4. The spark.** `assets/sprites/fx/spark.px` is a Deepglow sheet (`white`, tinted in code as
  now); what it looks like in play does not change.
- **R5. A stun's stars.** They are `bone` with a `white` centre, no outline, circling as now.
- **R6. Mending motes.** They rise in the colour of the class of the hero who put the mending
  on, with `white`, as the other statuses' motes have theirs. If the view cannot know who put
  it on without a change in `sim/`, they are `bone` and `white`, and the lane says so.
- **R7. Nothing else is left.** The lane searches `game/` for any other colour not from
  `UiColours` or `Deepglow` drawn in the world (a `Color(` literal other than white, black or a
  transparency, a `Color.` name) and `assets/sprites/` outside `ui/` and `fonts/` for a sheet
  with no `palette = deepglow`, converts what is a plain case of the same kind, and lists
  anything larger for the lead.
- **R8. Nothing else moves.** No timing, size, place or sim change. A test that asserts an old
  colour is changed, that assert only, each listed in the pull request.
- **R9. Seen.** The lane shoots a climb on a ladder in each area's light it can reach cheaply
  (Mossy Hollow at least, one other), the surface if shown, a kill with XP motes, a stun and a
  mend, crops each 3x under `.shots/185/`, looks, and says what reads well and what does not.
- **R10. The documents follow.** `docs/style-bible.md` where it describes these pieces (not "The
  master palette" section, nor "Pictures and icons"); `docs/wiki/sprites/` copies; wiki pictures
  and clips that show a ladder, a stun or a mend retaken with
  `python tools/wiki_media.py --only=…`.

## Interfaces

None added.

## Acceptance

In `tests/acceptance/test_185_the_last_old_art_in_the_world.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_ladder` | The source is Deepglow; its parts and size as before; shown in another area, its light is that area's |
| R2 | `test_r2_the_surface` | The source is Deepglow; its parts and size as before |
| R3 | `test_r3_the_xp_mote` | Every opaque pixel is `bone` or `white` |
| R4 | `test_r4_the_spark` | The source is Deepglow, every opaque pixel `white` |
| R5 | `test_r5_a_stuns_stars` | The colours drawn for a stunned monster's stars are `bone` and `white` |
| R6 | `test_r6_mending_motes` | A Cleric's mend rises in the Cleric's colour, a Ranger's in the Ranger's |
| R7 | `test_r7_nothing_else_is_left` | No sheet under `assets/sprites/` outside `ui/` lacks `palette = deepglow` |
| R8 | none new | The suite |
| R9 | none | The shots and the report |
| R10 | none | Zak reads the pages |

## Out of scope

- `assets/sprites/ui/` (spec 184), the fonts, removing the master palette from `tools/art.py`.
- Impact particles, crit sparks, a taller rubble, the beast's and the Rogue's body moves.
- `sim/`, `data/`.

## Paths

- `assets/sprites/tiles/ladder.*`, `assets/sprites/tiles/surface.*`, `assets/sprites/fx/mote.*`,
  `assets/sprites/fx/spark.*`
- `game/effects/status_marks.gd`, `game/effects/fx_mote.gd`, and under `game/` the file that
  draws the ladder, the surface, and any file R7 converts (each listed in the pull request)
- `tests/acceptance/test_185_the_last_old_art_in_the_world.gd`, and its `.uid`
- Any test that asserts an old colour of these pieces: that assert only
- `docs/style-bible.md` (as R10 says), `docs/wiki/`

## Open questions

None.
