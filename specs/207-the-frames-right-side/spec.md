# 207 — The frame's right side: a one-line purse and a quieter stage list

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203, 206
- **Pull request:** [#210](https://github.com/zakpruitt/colony/pull/210)

## Intent

The right edge of the screen is a purse that wraps to a second line and a stage list that is a
tall table: a heading, two rails, twelve rows of 24 pixels and boxes round two of the numbers.
After this spec the purse is one line and the stage list is a spine with ticks, shorter and with
nothing boxed. The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names.

- **R1. The purse is one line.** Gold and every resource the party holds stand on one row,
  whatever their number (four resources today), on a `UiTheme.FRAME` plate 24 tall: 4 pixels
  above and below the 16-pixel icons, `Purse.PAD` at each end. The gold count is bold `gold`
  (`gold_hot` and lifted a pixel as a coin lands, as now); a resource's count is plain `bone`
  (`faint` while it shows none). Counts are shortened as now. In the 960x540 room with gold and
  four resources at 5 digits each (`12.3k`), the purse, the boss bar and the place plate do not
  overlap; if they would, the gap between entries narrows from 8 to no less than 4 before
  anything else gives.
- **R2. A count that changes by more than a coin rolls.** When the gold or a resource on show
  falls (a purchase) or is caught up after 3 s behind, the number runs from the old value to the
  new over 0.4 s (`Purse.ROLL_SECONDS`), easing out, in whole numbers, where it jumped. A coin
  or an icon landing still adds its amount at once. After a stall (`catch_up`) it shows the new
  value at once. The purse is laid out again only when a count's shown text changes width.
- **R3. The stage list has no heading and shorter rows.** The area's name and the line under
  it are gone (the place plate names the area). Rows are 20 tall (`StageList.PITCH`), twelve of
  them, 4 pixels of padding above and below: the list is 248 tall. It stands under the purse,
  `HudFrame.FRAME_GAP` below it, its right edge on the purse's.
- **R4. A spine with ticks, and nothing boxed.** One vertical `edge` line (the spine) replaces
  the two rails. Each row has a tick across the spine: a held stage's is `bone`, 8 wide and 1
  tall; any other's `faint`, 4 wide and 1 tall. The party's row has the `gold` diamond centred
  on the spine (bobbing as now) and its number in bold `bone`; the target's row has its number
  in bold `bone` and the `gold` arrow left of the number. No number has a frame round it. A
  stage within reach has its number plain `bone`, any other `soft`; a dangerous one keeps its
  2x9 `bone` tick before the number, blinking. A guardian's row keeps its skull and name right
  of the spine (`soft`; `bone` on a dangerous stage; `faint` and struck through once beaten).
- **R5. As wide as its names.** The list is as wide as the longest guardian's name among every
  area's guardians in `data/` needs (with the number column, the spine, the skull and 6 pixels
  of padding at the right), worked out once, and never wider than 150.
- **R6. What it did, it does.** A click on a row asks for that target; the hover line, the
  wheel, the arrow back to the party (now a quiet 17x10 mark with no border), `L`, a goal's
  flash (a `gold` outline round the row, blinking) and the smooth scroll all work as before.
- **R7. Idle costs nothing more.** Over 2 s of an idle screen the purse is drawn 0 times and
  the list no more often than its diamond bobs and a dangerous tick blinks. On
  `python tools/dev.py perf --save=.shots/zak13.save --seconds=60` the `script_ms` average is no
  higher than on `dev` before this spec by more than 0.05 ms.
- **R8. The style bible and the wiki say what is true** ("The frame of the screen": the purse,
  the stage list; `docs/wiki/` where a page describes either).

## Interfaces

```gdscript
# game/ui/frame/purse.gd
const HEIGHT: float = 24.0
const ROLL_SECONDS: float = 0.4
# game/ui/frame/stage_list.gd
const PITCH: float = 20.0
const MAX_WIDTH: float = 150.0
func width() -> float     # R5's; StageList.WIDTH goes
```

`StageList.CAPTION_HEIGHT` and the caption go. `StageLayout` answers the new rectangles under
the names it has (`MARK_BOXES`' frames go). `Purse.show_gold` loses its height parameter.
`Hud` rolls the gold it shows the same way (`Hud.shown_gold()` is the rolling number).

## Acceptance

`tests/acceptance/test_207_the_frames_right_side.gd`, in both rooms where a place is asserted:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_purse_is_one_line` | one row with gold and four resources; height; colours and weights; no overlap at 960x540 with 5-digit counts and a guardian standing; the gap narrowing |
| R2 | `test_r2_a_count_rolls` | the gold shown at 0, 0.2 and 0.4 s after a purchase and after a catch-up; a coin adds at once; at once after `catch_up`; layouts counted |
| R3 | `test_r3_no_heading_and_shorter_rows` | no caption; row rectangles; the list's height and place under the purse |
| R4 | `test_r4_a_spine_with_ticks` | what a held, an unheld, the party's, the target's, a dangerous and a guardian's row draw, and that nothing draws a frame round a number |
| R5 | `test_r5_as_wide_as_its_names` | the width against the longest name in `data/`; a made-up longer name capped at 150 and cut with `...` |
| R6 | `test_r6_what_it_did_it_does` | click, hover line, wheel and arrow, `L`, a goal's flash |
| R7 | `test_r7_idle_draws_nothing` | draw counts; the `perf` numbers in the pull request |
| R8 | read by the reviewer | |

Tests that pin the old look follow it, their asserts changed and none removed: `test_033`,
`test_043`, `test_052`, `test_061`, `test_062`, `test_178`, `test_194`, `test_199`, `test_200`,
`test_201` and others that read `StageList.WIDTH`, the caption, the rails, the framed numbers or
the purse's rows.

Shots for the pull request, before and after, both rooms: the main screen on
`.shots/zak13.save` (four resources), a fresh game (dangerous stages), a beaten guardian.

## Out of scope

- The hero frames, the button bar, the ticker (spec 208); the boss bar's look.
- What `DepthLadder` and `StageScroll` decide. Resource icons.

## Paths

- `game/ui/frame/purse.gd`, `game/ui/frame/stage_list.gd`, `game/ui/frame/stage_layout.gd`,
  `game/ui/frame/stage_scroll.gd`
- `game/hud/hud.gd` (the gold's roll; where the purse and the list are placed),
  `tools/godot/perf_steps.gd`
- `tests/acceptance/test_207_the_frames_right_side.gd`, and the tests named under Acceptance,
  only the asserts that pin the old look
- `docs/style-bible.md`, `docs/wiki/` (words only)

## Open questions

None.
