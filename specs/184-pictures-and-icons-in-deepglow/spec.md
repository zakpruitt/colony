# 184 — Pictures and icons in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 063, 177, 179
- **Pull request:** —

## Intent

The windows, the frame and the world are in Deepglow; the small pictures in them are not. The
talent pictures, the camp's upgrade pictures, the button bar's icons, the status icons, the skull
and the coin are still drawn in the 32 colours of the master palette, with an ink outline, and
stand out as bright stickers on the dark panels. This spec redraws every one as a Deepglow
picture: a dark shape lit by one colour.

Zak asked for the game to be finished in Deepglow and will iterate on the result. Each picture
keeps what it shows; where a rule here is silent the lane chooses, and says what it chose. Lanes
may design small art themselves (Zak reworks after).

## Requirements

- **R1. Every sheet is a Deepglow sheet.** `pictures_knight`, `_rogue`, `_mage`, `_cleric`,
  `_ranger`, `_bard`, `_tinker`, `_witch_doctor`, `_upgrades`, `_paragon`, `_skills`,
  `_artifacts`, `hud_icons`, `status_icons` and `window_icons` (all under `assets/sprites/ui/`)
  carry `palette = deepglow`, name only colours of `assets/style/deepglow.txt`, and pass
  `python tools/art.py lint`. Sizes, part names and part order are unchanged, so nothing that
  reads a part moves.
- **R2. A picture is a dark shape lit by one colour.** Its body is `fill` and `mid`; its light is
  one colour's steps (`_dim`, the colour, `_hot`), with `white` allowed for one to three pixels
  of the hottest point. No ink outline: the lit edge carries the shape, light from the top-left.
  Every picture reads on a `fill` panel and on a `mid` one (a shape of `fill` alone is lost on
  `fill`: its outline is lit).
- **R3. Whose colour.** A class's ability pictures are lit in that class's colour and nothing
  else, so the four of one class differ by shape alone and none is mistaken for another at 1x.
  Upgrades are lit in `bone` (`soft` as its dim step), with `gold` only on what is gold in the
  thing itself (a coin, a purse). Paragon and artifacts are lit in `gold`. Microskills
  (`pictures_skills`) are lit in `bone`.
- **R4. Icons.** A window icon is one flat shape in `bone` with `soft` shading, no body and no
  outline, read on the button bar lit and unlit. The skull is `bone` on `fill`; the coin `gold`.
  The four class portraits in `hud_icons` that nothing reads are removed, if no test or code
  names them. A status icon (7x7) is a shape in the colour its mark has in the world
  (`StatusMarks`: burning `ember`, bleeding `rogue`, chilled `mage`, mending as spec 185 leaves
  it or `bone`) or `bone` where the world gives it none; every one of the 14 differs in shape
  from the rest, as two may share a colour.
- **R5. The pictures look right where they stand.** A closed talent node (its picture at 25%), a
  taken one, one to take, a camp row, a tooltip's card at 2x, the button bar, a hero frame's
  status row and a fallen hero's skull all read. If a frame or tint in code was made for the old
  pictures and now fights the new ones (a tint that multiplies a colour away), the lane fixes
  that draw, and lists it.
- **R6. Nothing else moves.** No layout, size or word changes; spec 063's tests pass unedited
  but for an assert of an old colour, that assert only, each listed in the pull request.
- **R7. Seen.** The lane shoots the picture specimen
  (`--scene=res://game/ui/picture_specimen.tscn`), the hero window's talent tab, the camp, the
  button bar and a fight with statuses on the frames, at both rooms, crops each 3x under
  `.shots/184/`, looks, and says which pictures read well and which do not.
- **R8. The documents follow.** `docs/style-bible.md`'s "Pictures and icons" states R2 to R4 and
  no longer says these sheets are in the master palette; the wiki's copies in
  `docs/wiki/sprites/` are replaced, and any wiki picture or clip that shows a picture is retaken
  with `python tools/wiki_media.py --only=…`.

## Interfaces

None added.

## Acceptance

In `tests/acceptance/test_184_pictures_and_icons_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_sheet_is_a_deepglow_sheet` | Each source says `palette = deepglow`; every part named before is still there, same size |
| R2 | `test_r2_a_picture_is_a_dark_shape_lit_by_one_colour` | Every opaque pixel of every picture is `fill`, `mid`, `white` or a step of one colour; no pixel is `ink` |
| R3 | `test_r3_whose_colour` | A class's pictures use its colour; upgrades `bone` (and `gold`), paragon and artifacts `gold`, skills `bone`; no two pictures of a sheet are the same pixels |
| R4 | `test_r4_icons` | Window icons `bone` and `soft` only; skull, coin; no two status icons the same shape |
| R5 | none | The shots |
| R6 | none new | The suite |
| R7 | none | The shots and the report |
| R8 | none | Zak reads the pages |

## Out of scope

- What any picture shows, new pictures, larger pictures.
- `resource_icons` (already Deepglow), the fonts, the world's sheets (spec 185).
- Removing the master palette from `tools/art.py`: a later spec, once nothing uses it.
- "The master palette" section of the style bible (that later spec's).

## Paths

- `assets/sprites/ui/` (the fifteen sheets of R1: `.px`, `.png`, `.json`)
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`, and a draw that R5 names
- `tests/acceptance/test_184_pictures_and_icons_in_deepglow.gd`, and its `.uid`
- Any test that asserts an old colour of a picture: that assert only
- `docs/style-bible.md` ("Pictures and icons" only), `docs/wiki/`

## Open questions

None.
