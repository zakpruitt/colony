# 121 — Deepglow sheets: a second colour list, and sprites that name their own colours

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 002, 007
- **Pull request:** [#123](https://github.com/zakpruitt/colony/pull/123)

## Intent

The Deepglow look (black figures, one bright colour each, no ink outline) cannot be written as a `.px`
file today: the lint allows only the 32 colours of `assets/style/palette.txt` and wants an ink edge on
every character. This spec lets a `.px` file say it is a Deepglow sheet and name its colours from a second
list, so the art lanes after it can paste the mock-ups' rows in as they are. No sprite in the game changes.

## Requirements

- **R1.** Nothing the game does changes. After the lane, `python tools/art.py bake` rewrites no file under
  `assets/` (`git status` is clean) and `python tools/art.py lint` passes with the 81 `.px` sheets and 3
  fonts as they are.
- **R2.** `assets/style/deepglow.txt` exists and is, byte for byte, `specs/121-deepglow-sheets/deepglow.txt`:
  86 lines of `<hex> <name>`, every name and every hex different. The lint fails, naming the line, on a
  malformed line, a name given twice or a hex given twice.
- **R3.** A `.px` file whose header has `palette = deepglow` is a Deepglow sheet. Its header then holds one
  `colour <symbol> = <name>` line for each symbol it draws with: a symbol is one printable character other
  than `.` and a space, a name is one from `deepglow.txt`. It parses and bakes to the PNG those colours
  give. The parse fails, naming the line, on a name not in the list, a symbol given twice, a symbol that is
  `.`, and a grid symbol with no `colour` line.
- **R4.** In a Deepglow sheet every line after the first `[part]` header that is not itself a part header is
  a row of the grid, so a row may begin with `#` (the mock-ups' symbol for the black fill). A `#` comment
  is still allowed in the header. A sheet without `palette = deepglow` reads exactly as it does today.
- **R5.** The lint does not ask a Deepglow sheet for an ink outline. It still checks its size: `hero`
  32x32, `item` and `tile` 16x16, and any other category any size up to 64x64 (so `monster_small`,
  `monster_large` and `boss` are free up to 64x64 in a Deepglow sheet, and fixed as today in the others).
- **R6.** The lint checks a PNG against the list its `.px` names: every opaque pixel of a Deepglow sheet's
  PNG is a colour of `deepglow.txt`, and of the other sheets a colour of `palette.txt`, as today. A
  Deepglow PNG holding an ENDESGA-only colour fails, and so does the reverse.
- **R7.** The baked `.json` of a Deepglow sheet has `"palette": "deepglow"`; the `.json` of every other
  sheet is unchanged (no `palette` field).
- **R8.** `docs/style-bible.md` and the `create-sprite` skill say how to write a Deepglow sheet, with the
  knight's `head` part from the class sheet as the worked example.

## Interfaces

A Deepglow sheet:

```
category = hero
size = 32x32
pivot = 15,31
palette = deepglow
colour # = fill
colour + = mid
colour o = knight
colour O = knight_hot
colour m = knight_dim

[body]
................................
(32 rows of 32 symbols)
```

`tools/art.py`:

```python
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"

def load_colour_list(path: Path) -> dict[str, tuple[int, int, int]]:
    """Name -> rgb for a `<hex> <name>` list. Raises ArtError if it is malformed."""
```

`Sprite` gains `palette: str` (`""` for a sheet of the master palette, `"deepglow"` otherwise) and
`colours: dict[str, tuple[int, int, int]]` (symbol -> rgb, for a Deepglow sheet). How `parse_px`, `render`
and the lint take the second list is the lane's business.

## Acceptance

In `tools/tests/test_121_deepglow_sheets.py` (the art tool's tests are Python and need no Godot), each on a
made-up tree in a temporary folder except R1 and R2, which read the repository.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_sheet_in_the_game_bakes_to_the_bytes_it_has` | Baking each `.px` under `assets/` in memory gives the PNG and `.json` on disk; the lint reports nothing |
| R2 | `test_r2_the_deepglow_list_is_the_specs_list` | The two files are equal; a list with a repeated name, a repeated hex or a bad line fails with its line number |
| R3 | `test_r3_a_sheet_names_its_colours` | A sheet with five `colour` lines bakes to those RGB values; each of the four mistakes fails with its line number |
| R4 | `test_r4_a_row_may_begin_with_a_hash` | A Deepglow grid whose rows begin with `#` bakes with those pixels filled; the same text without `palette = deepglow` fails as it does today |
| R5 | `test_r5_no_outline_and_free_monster_sizes` | An unoutlined Deepglow hero passes; a 60x53 Deepglow `monster_large` passes; a 33x32 Deepglow hero and a 65x40 Deepglow boss fail; a 60x53 master-palette `monster_large` still fails |
| R6 | `test_r6_a_png_is_checked_against_its_own_list` | A Deepglow PNG with one pixel changed to ENDESGA `be4a2f` fails; a master-palette PNG with one pixel changed to `ff7a2c` fails |
| R7 | `test_r7_the_json_names_the_palette` | The Deepglow `.json` has the field; a master-palette `.json` has no such key |
| R8 | none | Zak reads the two pages |

## Out of scope

- Any sprite. No file under `assets/sprites/` or `assets/fonts/` is added, changed or removed.
- Reading `deepglow.txt` in the game (`Palette`, class and area colours as data): the next spec.
- Shaders, light, glow, materials that move.
- Removing the master palette or the outline rule: the round's last lane.
- Frames or animation in the `.px` format. Parts stay layers on one canvas.

## Paths

- `tools/art.py`
- `tools/tests/test_121_deepglow_sheets.py`
- `assets/style/deepglow.txt`
- `docs/style-bible.md`
- `.claude/skills/create-sprite/SKILL.md`
- `docs/wiki/technical.html`

## Open questions

None.
