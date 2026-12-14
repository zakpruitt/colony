# 203 — The UI's pieces, made calm

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 177, 178, 179
- **Pull request:** [#205](https://github.com/zakpruitt/colony/pull/205)

## Intent

Zak played `dev` and found the world finished and the UI a first pass: every piece wears the same
box, gold means ten things, the bars never stop moving and nothing answers the mouse. This spec
changes the shared pieces every screen is made of (the plate, the button, the bar, the tooltip),
so the specs after it can lay the frame and the windows out from calm parts. The direction, with a
mock-up, is `specs/203-the-pieces-made-calm/direction.md`.

After this spec the game works as before and looks part-way there: the pieces are new, the layouts
are not. That is expected.

## Requirements

Colours are `UiColours` names. "A plate" is what the style bible calls a panel.

- **R1. A plate is plain; only a window is marked and lifted.** `UiTheme.FRAME` and `UiTheme.TIP`
  are `fill` with a one-pixel `edge` border and no corner marks. `UiTheme.WINDOW` keeps the `bone`
  mark at its top left corner (4 pixels along each side) and loses the bottom right one; outside
  its border it draws a one-pixel black line all round and, under that, a shadow 3 pixels tall,
  the window's width, black at 45%. `UiTheme.WINDOW_BACK` is a new variation, the same without the
  mark (a window that is not in front; nothing uses it yet). A tooltip draws the one-pixel black
  line outside its border too, and no shadow. A window's title bar is `fill` with the `edge` line
  under it, and its title is bold `bone`.
- **R2. A button has five looks, and `lit` no longer means gold.**

  | Look | Plate | Border | Text | More |
  |---|---|---|---|---|
  | at rest | `fill` | `edge` | `bone` | |
  | under the mouse | `mid` | `soft` | `bone` | |
  | chosen (`lit`) | `mid` | `edge` | `bone` | a 2-pixel `bone` line along its bottom, inside the border |
  | offering (`offers`) | `fill` | `gold` | `gold` | under the mouse: `mid`, `gold_hot` border and text |
  | off (disabled) | `fill` | `edge`, dashed 2 on 2 off | `faint` | |

  `offers` is new: a button that gives the player something when pressed (buy, recruit, learn). A
  button that is both chosen and offering looks offering. A button's text is the plain weight.
  The shop's buy button and the roster's recruit button set `offers` where they set `lit` today
  (while the party can pay); every other caller of `lit` keeps it and so turns from gold to bone.
- **R3. A quiet button has no box.** `UiButton.quiet` is new, for a button that shares a plate with
  its neighbours (a tab, a button of the bar; no caller sets it in this spec). At rest it draws no
  plate and no border, its text `soft`; under the mouse a `mid` plate with no border and `bone`
  text; chosen, no plate, `bone` text and a 2-pixel `bone` line under its text, as wide as the
  text (and its icon, when it has one beside the text) and 2 pixels above the button's bottom;
  off, `faint` text and no dashes. Its padding and size are as an ordinary button's.
- **R4. A button answers the mouse.** From at rest to under the mouse, and back, the plate, the
  border and the text ease between the two looks over 0.08 s (`UiButton.EASE_SECONDS`): half way
  through each is the colour half way between. While the left mouse button is held on it, its
  text, icon and key are drawn one pixel lower, and come back on release. A button that is not
  easing does no work in a frame: its `_process` is off, and it is drawn again only when its look
  changes. A disabled button does not ease or sink.
- **R5. A key beside a button's text is quieter.** Without a cap, the key's letter is `faint`. A
  key cap is as it was (`soft` on `fill`, an `edge` border, two pixels of it below).
- **R6. A bar is thin light on a track, and still.** A bar is a `mid` track with no border, the
  fill in its colour from the left in whole pixels (at least one for any fraction above 0) and a
  one-pixel `white` leading edge at the fill's end (none when empty or full). The sliding bands
  are gone. `UiBar.tick` and `UiBar.step()` stay, as the clock everything that blinks shares, but
  a bar is not redrawn when the clock steps: a filled bar on screen for 2 s with nothing changing
  is drawn no more than once. The thin bar (3 pixels or less) is as it was. `UiBar.glint()` is
  new: one band, 3 pixels wide, of `white` at 60% over the fill, crosses the fill from its left
  end to its leading edge in 0.4 s (`UiBar.GLINT_SECONDS`) and is gone; the bar is redrawn only
  while it crosses. `UiBar.draw_bar` takes where a glint is as a last, optional parameter, so a
  piece that paints its own tube can show one.
- **R7. A tooltip has more room and fades in.** `UiTheme.TIP_PAD` is 8 by 5. A tooltip's title
  with no colour given is bold `bone` (it was `gold`); a card's kind stays `soft`. When it shows,
  after the rest it has now, its `modulate.a` goes from 0 to 1 over 0.08 s
  (`UiTip.FADE_SECONDS`); it hides at once. It does no work in a frame while nothing shows and
  the mouse rests on nothing of its own, as now.
- **R8. Tabs and scroll bars match.** The theme's `TabBar` and `TabContainer` looks are a quiet
  button's (open: `bone` text over a 2-pixel `bone` line; others `soft`, `bone` under the mouse,
  `faint` off; no boxes; plain weight). A scroll bar's grabber is 3 pixels wide: `edge`, `faint`
  under the mouse, `soft` held.
- **R9. Nothing else changes, and the cost of a frame does not rise.** Every window opens, every
  key works, every layout test of the two rooms passes (`test_06`, `test_059`). On
  `python tools/dev.py perf --save=.shots/zak13.save --seconds=60` the report's `script_ms`
  average is no higher than on `dev` before this spec by more than 0.05 ms (run both on a quiet
  machine and put both numbers in the pull request).
- **R10. The style bible says what is true.** `docs/style-bible.md`, "The UI in Deepglow" and
  "The pieces", describe the pieces as R1 to R8 make them, and its rule becomes: gold is what you
  can take or have just gained; what is chosen or on is `bone` with a line under it.

## Interfaces

```gdscript
# game/ui/ui_theme.gd
const WINDOW_BACK: StringName = &"UiWindowBack"
const TIP_PAD: Vector2i = Vector2i(8, 5)
# PanelBox gains what R1 needs (which marks, the outer line, the shadow); the names are the lane's.

# game/ui/ui_button.gd
const EASE_SECONDS: float = 0.08
var offers: bool   # a setter that redraws on a change
var quiet: bool    # a setter that redraws on a change
## What the last draw painted, for tests: the plate's and the border's colours (clear when not
## drawn), the text's colour, how far the content was sunk (0 or 1), and a chosen button's line.
var plate_drawn: Color
var border_drawn: Color
var text_drawn: Color
var sunk_drawn: int
var band_drawn: Rect2   # as now, the line of R2 or R3

# game/ui/ui_bar.gd
const GLINT_SECONDS: float = 0.4
func glint() -> void
static func draw_bar(
	canvas: CanvasItem, rect: Rect2, fraction_in: float, color: Color,
	_shade_color: Color, _empty: Color, glint_at: float = -1.0
) -> void   # glint_at: 0 to 1 along the fill, below 0 for none

# game/ui/ui_tip.gd
const FADE_SECONDS: float = 0.08
```

`UiBar.strokes` loses its step and takes the glint's place instead; `UiBar.shimmers()` and the
band constants go. `UiButton.band_colour()` goes (the line is `bone`).

## Acceptance

`tests/acceptance/test_203_the_pieces_made_calm.gd`, one test per requirement R1 to R8, each
reading what the piece recorded as it drew (headless Godot still calls `_draw`) or the theme's
styleboxes, never a pixel:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_plate_is_plain_and_a_window_lifted` | the marks and outer strokes of `FRAME`, `TIP`, `WINDOW`, `WINDOW_BACK`; the title bar's box and the title's colour and weight |
| R2 | `test_r2_a_button_has_five_looks` | each row of the table from `plate_drawn`, `border_drawn`, `text_drawn`, `band_drawn`, `dashes_drawn`; chosen and offering together; the shop's buy and the roster's recruit offer while the party can pay and not when it cannot |
| R3 | `test_r3_a_quiet_button_has_no_box` | its four looks; the line's width with and without an icon |
| R4 | `test_r4_a_button_answers_the_mouse` | the colours at 0, 0.04 and 0.08 s in and out; sunk while held; `is_processing()` false at rest and after the ease; no draw over 30 quiet frames; a disabled one unmoved |
| R5 | `test_r5_a_bare_key_is_faint` | `key_colour` with and without a cap |
| R6 | `test_r6_a_bar_is_still_until_it_glints` | the strokes at several fractions (no band among them); draws over 2 s of ticks; a glint's band at 0, 0.2 and 0.4 s and the draws it costs; `draw_bar` with `glint_at` |
| R7 | `test_r7_a_tooltip_fades_in` | the padding, the title's colour, `modulate.a` at 0, 0.04 and 0.08 s, hidden at once |
| R8 | `test_r8_tabs_and_scroll_bars_match` | the theme's tab and scroll boxes and colours |
| R9 | the suite; the two `perf` numbers in the pull request | |
| R10 | read by the reviewer | |

Tests that pin a look this spec changes follow it: `test_177`'s R3 to R7 above all (its R1 and R2
stay), and asserts in `test_058`, `test_068`, `test_074`, `test_075`, `test_178`, `test_179`,
`test_194` and `test_199` that name a button's gold when chosen, the bars' bands or `shimmers`, a
frame plate's marks, the title's gold or the tooltip's padding. Change the assert to the new look;
delete or skip none. A test that fails for another reason is a finding to report, not to edit.

For Zak's playtest: whether the ease is felt, the window's lift over a lit room.

Shots for the pull request, before and after, at 1280x720 and `--ui-room=960x540`: the main
screen, the Camp window and a hero's Talents tab (a throwaway scene under `.shots/`: a `Main`
whose `_load_or_new()` reads `.shots/zak13.save`, a copy of Zak's save in the main checkout).

## Out of scope

- Any layout: no piece of the frame and no window's content moves or changes size, beyond what the
  tooltip's padding does to a tooltip.
- Setting `quiet` anywhere, using `WINDOW_BACK`, calling `glint()`: the specs after this one do.
- Opening and closing windows with an ease, default places, the title bar's hint text (spec 204).
- The pieces that paint their own tube still ask to be redrawn as the clock steps; the frame's
  specs remove that.
- `UiBadge`, `UiIcon`, key caps' shape, fonts, sprites.

## Paths

- `game/ui/ui_theme.gd`, `game/ui/ui_button.gd`, `game/ui/ui_bar.gd`, `game/ui/ui_tip.gd`
- `game/ui/windows/shop_row.gd`, `game/ui/windows/roster_card.gd` (only `lit` to `offers` on the
  buy and recruit buttons)
- `game/ui/windows/window_text.gd` (only `set_colour`: given a `UiButton` it hands the colour's name to
  the button, `UiButton.set_text_colour(name)`, and adds no override, so the engine never draws a
  button's text; any assert that read a button's `font_color` reads `UiButton.text_drawn` instead)
- `game/ui/frame/defeat_note_view.gd` (only how it clears a button's colour: through
  `WindowText.set_colour` with an empty name)
- `tests/acceptance/test_203_the_pieces_made_calm.gd`
- `tests/acceptance/test_177_the_ui_theme_in_deepglow.gd`, and the asserts named under Acceptance
  in `test_058_sharp_ui_and_windows.gd`, `test_068_…`, `test_074_…`, `test_075_…`, `test_178_…`,
  `test_179_…`, `test_194_…`, `test_199_…`; any other test under `tests/` only where one of its
  asserts pins a look R1 to R8 change, and only that assert
- `docs/style-bible.md` ("The UI in Deepglow" to "The UI layer")
- `tools/godot/perf_steps.gd` if a copy there breaks

## Open questions

None.
