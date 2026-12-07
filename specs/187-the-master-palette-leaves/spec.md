# 187 — The master palette leaves

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 180, 184, 185
- **Pull request:** —

## Intent

Every sprite is now a Deepglow sheet but the three fonts, which use one colour of the old
32-colour master palette (`white`). `tools/art.py` still reads `assets/style/palette.txt`, lints
a sheet with no `palette` line by the old rules, and the documents still describe two looks.
This spec moves the fonts over and removes the master palette, so there is one list of colours
(`assets/style/deepglow.txt`) and one set of rules. It also finishes the one piece of the world
still in a fixed class colour that is not that class's: the mended wanderer's light.

Nothing the player sees changes, but for the wanderer's light.

## Requirements

- **R1. The fonts are Deepglow sheets.** `assets/fonts/pixel.px`, `ui.px` and `ui_bold.px` say
  `palette = deepglow` and draw in `white`. Their baked PNGs are byte-identical to today's, and
  the font lint's rules (one colour, the cell, the advance) still apply and still fail a bad
  glyph.
- **R2. Every sheet says its palette.** `tools/art.py` fails a source with no
  `palette = deepglow` line, naming the file. There is no other palette.
- **R3. The master palette is gone.** `assets/style/palette.txt` is deleted. `tools/art.py` has
  no code that loads it, no master-palette lint (the ink outline rule, the 32-colour rule) and
  no symbols for it; `tools/dev.py` and the tests no longer name it but to check it is gone. A
  test helper that read it (`ColonyTest.master_palette()` and its like) is removed, and a test
  that used it to show "this is not an old colour" instead shows "this is a Deepglow colour",
  that assert only, each listed in the pull request. A test that only checked the old lint is
  removed with it, listed with the reason; no other test is removed.
- **R4. The mended wanderer's light is the mender's.** `game/world/quest_story.gd`'s sparkles,
  light columns and light mote take the class colour of the hero who mends the wanderer (its
  steps as now: the colour, `_hot`, `white`), not the Ranger's whoever it is. If no hero is
  known, `bone` and `white`.
- **R5. The documents describe one look.** `docs/style-bible.md` loses "The master palette" and
  every line that sets a rule by it (the "Status marks" line under the effects, the workflow
  table's outlined column if nothing is outlined, the worked example if it is in the old
  palette), and says once that every sheet is a Deepglow sheet. `docs/architecture.md`,
  `docs/standards.md`, `CLAUDE.md` (the Map table's `assets/` row and the colour rule), the
  `create-sprite` skill and `docs/wiki/technical.html` and `gallery.html` follow.
  `docs/design/` is history and is left. The comment on `HudFrame.ICONS_PATH` no longer says
  there is a portrait per class.
- **R6. Nothing else moves.** Every baked PNG but those R4 needs none of is byte-identical
  before and after (`python tools/art.py bake` leaves the tree clean), and `art lint` passes.

## Interfaces

None added. `palette = deepglow` becomes required in a `.px` header.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `tools/tests/test_187_one_palette.py` | The three fonts are Deepglow sheets in `white`; a glyph in another colour fails the font lint |
| R2 | `tools/tests/test_187_one_palette.py` | A made-up source with no palette line fails, named |
| R3 | `tools/tests/test_187_one_palette.py` | `palette.txt` is absent; `art.py` and `dev.py` do not name it |
| R4 | `tests/acceptance/test_187_the_master_palette_leaves.gd`, `test_r4_the_mended_wanderers_light_is_the_menders` | A Cleric's mending lights in the Cleric's colour, a Ranger's in the Ranger's |
| R5 | none | Read |
| R6 | none | `git status` clean after a bake, in the pull request |

## Out of scope

- Any sheet's art. `sim/`, `data/`.
- `docs/design/`, old specs.
- The UI's grey tints (`ui_icon.gd`, `monster_thumb.gd`) and `AmbienceMood.AMBIENT`.

## Paths

- `assets/fonts/*.px` (and their baked files if a header is baked in), `assets/style/palette.txt`
- `tools/art.py`, `tools/dev.py`, `tools/tests/`
- `game/world/quest_story.gd`, and the file that tells it who mends; `game/hud/hud_frame.gd`
  (the comment)
- `tests/acceptance/test_171_*` and `test_174_*`: the asserts that the wanderer's light is the
  Ranger's become the mender's (the Cleric's in the default party), those asserts only
- `game/art/pixel_sheet.gd` (the comment on `palette`)
- `tests/colony_test.gd`, `tests/support/`, and any test that names the master palette, as R3
  says; `tests/acceptance/test_187_the_master_palette_leaves.gd` and its `.uid`
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `CLAUDE.md` (as R5 says),
  `.claude/skills/create-sprite/`, `docs/wiki/`

## Open questions

None.
