# 213 — The map and the tally: rows, not boxes

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 204
- **Pull request:** [#213](https://github.com/zakpruitt/colony/pull/213)

## Intent

The area map boxes each area and then boxes the monsters inside it; the tally spends two rows
of tabs on six numbers. After this spec the map is a list of areas where the one the party is
in and the ones it may go to are plain at a glance, and the tally is one row of choices over
four bars that move. The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names.

- **R1. An area is a row.** No box around an area: a hairline (`edge`) between rows. A row
  holds, left: the area's name bold in its light, `Stage 1 is level N` in plain `bone`, and
  `Safe N, furthest M` in `soft`; right: its monsters' thumbs in a line with no box round
  them and its guardian last after a 1-pixel `edge` tick, a beaten guardian marked with the
  tick as now; under the name block its resource with its icon and count in plain `bone`.
- **R2. Here, open and shut.** The area the party is in carries a 2-pixel line in the area's
  light down its left side and `Here` in `soft` at the right of its name's line (the gold
  diamond is gone: being here is not a gain). An open area's row lights on hover as a button
  does (`mid`) and is clicked whole. A shut area's row is `faint` throughout, its thumbs dimmed
  as now, with what opens it in `soft`.
- **R3. Choosing is felt.** A click on an open area chooses it as now (the row sinks a pixel as a
  button does, and stays `mid` with a 2-pixel `bone` line down its left while chosen) and the
  chooser shows at the window's foot after a hairline: the stage with `-` and `+` as quiet
  buttons, the risk word in its colour as now, and `Go` at the right, which `offers`. `Go` sends
  the party and the window closes with its ease. What the chooser does and says is unchanged.
- **R4. The tally's choices, without the hint.** Two short rows as now, so the window keeps its
  width (three windows must still stand side by side at 960x540, `test_059`'s R8): the measure
  (`Damage`, `Healing`, `Taken`) as tabs; under them the span (`Last fight`, `Session`) as two
  quiet buttons, the chosen one `lit`, and the span's caption in `soft` at the right of that same
  row (cut with `...` if it would pass the window). The hint `Q E tabs` is gone and lives in the
  tabs' tooltips. The window is no wider than it was.
- **R5. A hero's tally row.** Portrait 16x16, name bold in the class's colour, the number plain
  `bone` right-aligned in a column, the share in `soft` in the next; under them a 2-pixel line
  in the class's colour on `mid`, its length the hero's share of the largest. Rows are sorted
  as now. When a number changes the line eases over 0.3 s and the number rolls over 0.4 s; with
  no fight yet the rows show `0` in `faint` and no line.
- **R6. Both rooms.** Neither window is cut or scrolls at 1280x720; at 960x540 the map may
  scroll.
- **R7. Costs nothing at rest.** With either window open and nothing changing, 60 frames draw
  nothing; the tally redraws only the rows whose numbers changed.

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_213_the_map_and_the_tally.gd::test_r1_an_area_is_a_row` | no box drawn round an area or its thumbs; hairlines between; the colours named |
| R2 | `…::test_r2_here_open_and_shut` | the party's area draws the 2-pixel line in its light and `Here` in `soft`, no gold; a shut area's labels are `faint` |
| R3 | `…::test_r3_choosing_is_felt` | a clicked open row is chosen and drawn `mid` with its line; the chooser's `-` and `+` are quiet and `Go` `offers`; `Go` sends the party and the window is closing |
| R4 | `…::test_r4_choices_without_the_hint` | the span buttons are quiet and the chosen `lit`; the caption shares their row; no label holds the hint; the window's width is what it was on `dev` |
| R5 | `…::test_r5_a_heros_row` | line 2 tall in the class's colour; after a fight the line and number pass middle values; before any, `faint` zeros |
| R6 | `…::test_r6_both_rooms` | no scroll bar at 1280x720 for either |
| R7 | `…::test_r7_still_windows_draw_nothing` | 60 quiet frames add no draws |

Existing asserts that pin the old look (the map's and the tally's own spec tests, `test_177`,
`test_179`, and whatever else `test --only=` shows) are changed to the new look, each only
where it pins it; none is deleted.

## Out of scope

- What the tally counts, the areas, how an area opens.
- Where the windows open (spec 210).

## Paths

- `game/ui/windows/area_map_window.gd`, `area_map_row.gd`, `tally_window.gd`, `tally_text.gd`
- `tests/acceptance/test_213_the_map_and_the_tally.gd`; other tests only where an assert pins
  the old look, and only that assert
- `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/levels.html`, `docs/wiki/combat.html`

## Open questions

None.
