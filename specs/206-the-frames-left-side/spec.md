# 206 — The frame's left side: one plate for the place, and goals without boxes

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203
- **Pull request:** [#208](https://github.com/zakpruitt/colony/pull/208)

## Intent

The top left of the screen is three bordered panels (the place, the countdown, the goals) with
boxes inside them: nine outlined rectangles to say where the party is and what to do next. After
this spec it is two plain plates that line up, 6 pixels from the room's edges all round: the
place, with the countdown as the line along its foot; and the goals, as rows parted by hairlines.
The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names. The pieces are spec 203's.

- **R1. One margin.** `HudFrame.FRAME_TOP` is 6, as `FRAME_EDGE` and `FRAME_GAP` are, so every
  piece of the frame stands 6 pixels from the room's edge and from its neighbour.
  `PlacePanel.HEIGHT` is 36, so the top row of the frame still ends inside
  `HudFrame.TOP_BAND` in the 960x540 room. Every piece laid out from those (the boss bar, the
  purse, the stage list, a banner's top, the windows' default places) follows without a change
  of its own.
- **R2. The place plate, two rows.** One `UiTheme.FRAME` plate. At its left the stage number,
  bold `bone` at twice the font's size, standing across both rows (`gold` and lifted while a
  stage is just reached, as now). Right of it, first row: the area's name, a quiet button
  (`soft`, chosen while the map is open; a click opens the map; its marker as now); then
  `Safe N` in `faint` (stepping up in `gold` as now). At the right end of the first row: the
  target as `-`, the number in bold `bone`, `+` (the two quiet buttons, no `Target` word; the
  word is in their tooltips), a one-pixel `edge` line 14 tall, and the Auto switch, a quiet
  button reading `Auto on` (chosen) or `Auto off`. Second row: what the party is doing, plain
  `bone`, from the left; the countdown's note at the right. No button on the plate has a border
  at rest. The plate is as wide as its two rows need and never wider than 330; where the status
  would run under the note it ends in `...`.
- **R3. The countdown is the plate's foot.** `Hud.countdown` stays a `FramePiece` and has no
  plate of its own. Its note (`Further in 0:34`, `Stable in 8:29`, `Stable`, `Holding`) is
  right-aligned on the place plate's second row, `soft` with the time in `bone`. Its bar is a
  line 2 pixels tall along the inside of the plate's bottom edge, the plate's inner width: `mid`
  with a `gold` fill while the note counts, not drawn otherwise. What comes next (`then stage
  4`, `staying on stage 3`, `Orders (O) to go in`) is no longer on screen: it is the second
  sentence of the countdown's tooltip. While the countdown has nothing to say (on the way to
  another area) the note and the line are gone and the plate is unchanged. The line is drawn
  again only when its filled length changes by a pixel.
- **R4. The goals are rows on one plate.** One `UiTheme.FRAME` plate under the place plate, its
  left edge on the same line. No title and no `G hide` on it (the key is in the plate's tooltip
  and the help). A row is a 3x3 `soft` square (a tick once met), the sentence in plain `bone`,
  the detail right-aligned in `soft`, and for a goal with progress a line 2 pixels tall under
  the sentence, `bone` on `mid`, the sentence's column wide. A row has no border; rows are
  parted by a one-pixel `edge` line across the plate's inner width. A row to act on has no line
  but its price in `gold` and the `gold` `>` that blinks. The row under the mouse is `mid`. A
  goal met flashes as now (a `gold` border on `mid` for 0.5 s) and shows its `gold` tick and
  sentence for 3 s.
- **R5. Rows move, they do not jump.** When the goals change (one met and gone, one added, the
  order changed), each row that stays eases from where it was to its new place over 0.15 s
  (`GoalsView.MOVE_SECONDS`), and the plate's height eases with them; a new row is at its place
  at once. After a stall (`catch_up`) rows are at their places at once.
- **R6. Idle costs nothing more.** With nothing changing, neither plate draws: over 2 s of an
  idle screen the place plate, the countdown's line and each goal row are drawn 0 times
  (spec 075's R4 test allows a blinking arrow its draw a blink). On
  `python tools/dev.py perf --save=.shots/zak13.save --seconds=60` the `script_ms` average is no
  higher than on `dev` before this spec by more than 0.05 ms.
- **R7. Both rooms.** At 1280x720 and 960x540 the place plate, the boss bar when a guardian
  stands (centred as now when there is room) and the purse do not overlap, and the goals and
  the stage list end above the button bar. `test --only=test_06` and `test_059` pass in both.
- **R8. The style bible and the wiki say what is true** (`docs/style-bible.md`, "The frame of
  the screen": the place panel, the countdown, the goals; `docs/wiki/` where a page describes
  the top left of the screen or `G`).

## Interfaces

```gdscript
# game/hud/hud_frame.gd
const FRAME_TOP: float = 6.0
# game/ui/frame/place_panel.gd
const HEIGHT: float = 36.0
const MAX_WIDTH: float = 330.0
# game/ui/frame/countdown.gd
func show_road(note: String, next: String, filled: float, plate: Rect2) -> void  # the place plate, in the frame's pixels
var next_text: String     # what comes next, for the tooltip
# game/ui/frame/goals_view.gd
const MOVE_SECONDS: float = 0.15
```

`PlacePanel.target_caption` and `Countdown.next_label` go; `GoalsView.title_label` and
`hint_label` go. Everything else the HUD and `Milestones` reach for keeps its name
(`area_button`, `area_mark`, `stage_label`, `safe_label`, `minus_button`, `plus_button`,
`auto_button`, `status_label`, `step_safe`, `run_step`).

## Acceptance

`tests/acceptance/test_206_the_frames_left_side.gd`, in both rooms where a place is asserted:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_one_margin` | every piece's distance from the room's edges and the top row inside the band at 960x540 |
| R2 | `test_r2_the_place_plate_has_two_rows` | each part's row, order, colour and weight; no bordered button; the width's cap and the status cut short with a long status |
| R3 | `test_r3_the_countdown_is_the_plates_foot` | the note's place and colours for each of its four notes; the line's rectangle and fill at 0, 0.5 and 1; the tooltip's second sentence; nothing while journeying |
| R4 | `test_r4_the_goals_are_rows_on_one_plate` | no title; each row's parts and colours; the hairlines; a row with progress, one to act on, one met; the hovered row |
| R5 | `test_r5_rows_move` | a row's y at 0, 0.075 and 0.15 s after the goal above it goes; at once after `catch_up` |
| R6 | `test_r6_idle_draws_nothing` | draw counts over 2 s; the `perf` numbers in the pull request |
| R7 | `test_r7_both_rooms` | no overlap with a guardian standing and a full purse, both rooms |
| R8 | read by the reviewer | |

Tests that pin the old layout follow it, their asserts changed and none removed: `test_011`,
`test_033`, `test_037`, `test_043`, `test_061`, `test_062`, `test_066`, `test_075`, `test_080`,
`test_178`, `test_194`, `test_199`, `test_200` and others that read `FRAME_TOP`,
`PlacePanel.HEIGHT`, the countdown's panel or labels, the goals' title or a row's border. A
test of what a piece says (its words, when it shows) must still pass unedited.

Shots for the pull request, before and after, both rooms: the main screen on
`.shots/zak13.save`, a fresh game (a countdown counting), and a guardian fight (the boss bar
beside the plate).

## Out of scope

- The purse, the stage list, the hero frames, the button bar, the ticker, the boss bar's own
  look (specs after this one). They move only as R1 moves them.
- What the status, the countdown and the goals say (`Hud.status_text`, `stable_text`, `Goals`).
- Keys.

## Paths

- `game/ui/frame/place_panel.gd`, `game/ui/frame/countdown.gd`, `game/ui/frame/goals_view.gd`,
  `game/ui/frame/goal_row.gd`
- `game/hud/hud_frame.gd`, `game/hud/hud.gd` (the layout, and what it hands the two pieces)
- `tools/godot/perf_steps.gd`
- `tests/acceptance/test_206_the_frames_left_side.gd`, and the tests named under Acceptance,
  only the asserts that pin the old layout
- `docs/style-bible.md`, `docs/wiki/` (words only; its pictures are retaken at the end of the
  pass)

## Open questions

None.
