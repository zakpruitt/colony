# 177 — The UI's theme in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 058, 062, 122
- **Pull request:** —

## Intent

The world is in Deepglow and the UI over it is not: its panels are the old palette's blue-grey, its
buttons green when on, its title yellow. The world sheet Zak approved carries a mock-up of the UI in
the same look (`mock/ui-mock.html` in this folder: "The screen" and "The pieces"; open it in a
browser, its styles are the measure). This spec builds the base of it: the UI's colours as one named
list, the theme every control inherits, and the shared pieces (panel, button, key cap, marker, bar,
tooltip, tab, scroll bar). The frame of the screen (178) and the windows (179) then use them. After
this spec every panel, button and tooltip in the game is already dark with a lit corner, and nothing
in the shared pieces names the old palette.

Zak asked for a first pass he will iterate on: where the mock-up is silent, choose, and say what
you chose.

## Requirements

- **R1. The UI's colours are one list.** `UiColours` (`game/ui/ui_colours.gd`) names them and
  nothing else in the shared pieces holds a colour: `fill` (#0b0a14, a panel), `mid` (#1a1a2e, a
  title bar, a bar's track, a row under the mouse), `edge` (#2f3354), `bone` (#e6efff, text),
  `soft` (#8d96b8, quieter text), `faint` (#535a7c, the quietest, and what is off), `gold`
  (#ffc94a, what you gain or can act on) and `white`. They are read from
  `assets/style/deepglow.txt` (`fill`, `mid`, `bone`, `white` and `gold` are there; `edge`, `soft`
  and `faint` are added). `UiColours.colour(name)` answers one of these, a class's colour
  (`knight`, `knight_hot`, `knight_dim`, …) or an area's light; `UiColours.of_class(class_id)` and
  `of_area(area_id)` give the tone. An unknown name is magenta and fails a test.
- **R2. Old names still resolve, in one place.** Until 178 and 179 land, callers outside this
  spec's Paths pass old palette names (`&"silver"`, `&"yellow"`, …) to `UiText.label`,
  `WindowText.set_colour`, `UiBar` and `UiTheme.box`. `UiColours.colour` maps each old name to a
  UI colour through one table, `UiColours.OLD` (`silver` to `bone`, `slate` to `faint`, `steel`
  to `edge`, `night` and `ink` to `fill`, `dusk` to `mid`, `yellow` and `sand` to `gold`, `white`
  to `white`; a state colour such as `green`, `red`, `orange` or `cyan`, to the nearest of
  `bone`, `soft`, `gold`: the lane fills the table and lists it in the pull request). No file in
  this spec's Paths passes an old name. The table is deleted by the spec that ends the round.
- **R3. A panel is dark with a lit corner.** Every window, frame panel and tooltip is `fill`
  with a one-pixel `edge` border, a `bone` corner mark at its top left (4 UI pixels along each
  side, over the border) and a `faint` one at its bottom right. A window's title bar is `mid`
  with an `edge` line under it and the title in `gold`, bold. This is one stylebox or one drawn
  piece every panel shares (`UiTheme.WINDOW`, `FRAME`, `TIP`), not a copy a panel.
- **R4. A button has four looks,** each told apart without colour meaning a state: at rest `fill`
  with an `edge` border and `bone` text; under the mouse `mid` with a `bone` border; lit (a toggle
  that is on, or pressed) a `gold` border, `gold` text and a 2-pixel band along its bottom inside
  the border of `gold` at 30% over `fill`; off (disabled) `faint` text and a dashed `edge`
  border (2 on, 2 off). Lit under the mouse is lit with `gold_hot` text. Paddings and
  `UiTheme.BUTTON_HEIGHT` do not change, so no layout moves; the button bar's size (spec 068)
  does not change.
- **R5. A key cap and a marker.** A button's key (`UiButton`'s cap and corner key) is `soft` text
  on `fill` with an `edge` border whose bottom side is 2 pixels. A marker (`UiBadge`) is `fill`
  text on a `gold` tag that pulses between full and 35% (two steps, as it pulses now).
- **R6. A bar is light in a tube.** `UiBar` draws a `mid` track with an `edge` border, its fill
  in the colour it is given, a 1-pixel `white` leading edge at the fill's end (none at 0 or
  when full), and a shimmer: slanted bands of `white` at 34% over the fill, 2 pixels wide every
  16, sliding one band's spacing each 1.6 s in 8 steps. The bar redraws only when a step, its
  fraction or its colour changes (5 redraws a second, none when hidden or empty).
  `UiBar.thin` is the experience line: 3 pixels, no border, `bone` on `mid`, no edge, no shimmer.
  `UiBar.draw_bar` (the static others draw with) draws the same tube. A bar given no colour is
  `bone`.
- **R7. Tooltips, tabs, scroll bars.** A tooltip is a panel (R3) with `bone` text. A tab at rest
  is `fill` with an `edge` border and `soft` text; under the mouse `mid` with `bone` text; the
  open one `fill` with a `gold` line along its top and `gold` text; off `faint`. A scroll bar is a
  `fill` track with a `faint` grabber, `soft` under the mouse, `bone` held.
- **R8. Text.** Plain text is `bone`; `UiText.label`'s default colour is `bone`. No glow or blur
  is drawn on the UI layer: lit things are lit by colour against `fill`.
- **R9. Nothing moves, nothing costs.** No control's size or place changes (tests 059, 06x, 068
  pass unedited). No per-frame work is added but the bar's shimmer step. Tests that assert an old
  colour of a shared piece (a button's box, a panel's fill, a bar's fill) are changed to the new
  one, that assert only, each listed in the pull request.
- **R10. Seen.** The lane shoots the game at both rooms with: the frame of the screen in a fight;
  the hero window; the camp; a tooltip; a button under the mouse, lit and off (a throwaway scene
  under `.shots/` for the states a shot cannot hold). It crops each 3x under `.shots/177/`, looks,
  and says what reads well and what does not: in particular anything of 178's or 179's that now
  looks wrong against the new base, so those specs can name it.
- **R11. The documents follow.** `docs/style-bible.md` gains "The UI in Deepglow" (the list of
  R1, the looks of R3 to R7, the rule that the UI says states in words, brightness and blinking,
  not colour); its old UI colour text goes. `docs/standards.md` says a UI colour is a `UiColours`
  name. `docs/wiki/technical.html` if it names the UI's colours.

## Interfaces

```gdscript
class_name UiColours
## One of the UI's colours, a class's or an area's light, by name; magenta for a name it lacks.
static func colour(colour_name: StringName) -> Color
static func of_class(class_id: StringName) -> DeepglowTone
static func of_area(area_id: StringName) -> DeepglowTone
## Old palette names callers outside the shared pieces still pass, and the UI colour each means.
const OLD: Dictionary[StringName, StringName]
```

`UiTheme.box(fill, edge, pad_x, pad_y)` keeps its shape and takes `UiColours` names.

## Acceptance

In `tests/acceptance/test_177_the_ui_theme_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_uis_colours_are_one_list` | Each name answers its hex; a class's and an area's too; an unknown one is magenta |
| R2 | `test_r2_old_names_resolve_in_one_place` | Every old name a file under `game/` passes resolves through `OLD` to a UI colour; no file in this spec's Paths passes one (read from source) |
| R3 | `test_r3_a_panel_is_dark_with_a_lit_corner` | A window, a frame panel and a tooltip: fill, border, the two corner marks' colours and places; the title bar and title |
| R4 | `test_r4_a_button_has_four_looks` | Each state's fill, border, text; the lit band; the dashed border; `BUTTON_HEIGHT` and the bar's size unchanged |
| R5 | `test_r5_a_key_cap_and_a_marker` | The cap's colours and thick bottom; the marker's colours and pulse |
| R6 | `test_r6_a_bar_is_light_in_a_tube` | Track, border, fill, leading edge (none at 0 and full), bands that move a step each 0.2 s; redraws counted over 2 s; the thin bar |
| R7 | `test_r7_tips_tabs_and_scroll_bars` | Each state's colours read from the theme |
| R8 | in R1's and R3's | The default label colour |
| R9 | none new | The suite, with each changed assert listed |
| R10 | none | The shots and the report |
| R11 | none | Zak reads the pages |

## Out of scope

- The frame of the screen's own pieces (hero frames, place, goals, purse, stage list, boss bar,
  ticker): spec 178. The windows' contents (hero, camp, map, tally, journal, orders, away): 179.
  They keep working through R2 and are restyled there.
- State colours' meanings (fighting, resting, down, safe): 178 says them in words.
- The UI font, sizes, layout, keys, what any control does.
- `Palette` outside the shared pieces; the world; `sim/`; `data/`.

## Paths

- `game/ui/ui_colours.gd` (new, with its `.uid`), `game/ui/ui_theme.gd`, `game/ui/ui_button.gd`,
  `game/ui/ui_bar.gd`, `game/ui/ui_badge.gd`, `game/ui/ui_tip.gd`, `game/ui/ui_window.gd`,
  `game/ui/ui_windows.gd`, `game/ui/ui_root.gd`, `game/ui/ui_text.gd`,
  `game/ui/windows/window_text.gd`, `game/ui/ui_button_bar.gd` (colours only)
- `assets/style/deepglow.txt` (the three new names), `tools/art.py` and its tests only if the
  colour list's lint must know them
- `tests/acceptance/test_177_the_ui_theme_in_deepglow.gd`, and its `.uid`
- Any test that asserts an old colour of a shared piece: that assert only
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `tools/dev.py`, `tools/tests/` (a `harness` rule: no `Palette.` in this spec's `game/` Paths)
- `docs/style-bible.md`, `docs/standards.md`, `docs/architecture.md`, `docs/wiki/technical.html`

## Open questions

None.
