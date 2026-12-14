# 208 — The frame's foot: thin health, one bar of buttons, a plain ticker

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203
- **Pull request:** [#207](https://github.com/zakpruitt/colony/pull/207)

## Intent

The foot of the screen is the loudest part of it: four thick, saturated health bars with their
numbers on them, and above them seven outlined buttons each with an outlined key. After this
spec a hero's health is a thin line of its class's colour with the number under it, the buttons
share one plate, and a gain shows on the frame it belongs to. The direction is
`specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names. `HeroFrameView.SIZE` stays 214x48.

- **R1. A hero's frame, laid out anew.** A plain plate (`fill`, an `edge` border, no corner
  marks). The portrait's box is 28x28 at (6, 6), `mid`, its border the class's colour at 45%
  over `edge`, the 16x16 portrait in its middle. Right of it, from x = 40 to 6 short of the
  right edge: the first row, the class's name in bold in the class's colour, its status marks
  after it, and at the right the level as `Lv N` in plain `soft` with the marker right of it
  when there is one; under it the health line, 6 tall; under that the health as
  `<now> / <most>`, plain, `now` in `bone` and the rest in `faint`, at the left. The experience
  line is 1 pixel tall along the inside of the plate's bottom edge, the plate's inner width,
  `soft` on `mid`.
- **R2. Health is a thin line that trails.** The health line is `UiBar`'s tube in the class's
  colour, eased over 0.3 s as now. When health falls, the length lost stays behind the fill in
  the class's dim colour (`<class>_dim`) for 0.35 s, then eases down to the fill over 0.3 s
  (`HeroFrameView.TRAIL_SECONDS`, `EASE_SECONDS`). When health rises by a tenth of the most or
  more in one step (a heal, a revival, a level), one glint crosses the line (`UiBar`'s, 0.4 s).
  The number under it has no outline.
- **R3. States, by brightness and words.** At a quarter of its health or less the line and the
  number blink (whole and 35%, on the shared clock). A hit flashes the plate's border `white`
  and the portrait's box white at 45% over `mid` for 0.12 s, as now. The chosen hero's plate
  (its window open) has a border of the class's colour. A hero down: name, border and line
  `faint`, the skull, `Down` in `bone` where the health number was; `Recovering` likewise while
  the line fills in `soft`. The level is `gold` while the hero has a point to spend.
- **R4. A level shows on the frame.** On a level gained: the plate's border is `gold` for 0.6 s
  (stepping `gold_hot`, `gold`, `gold_dim` in thirds), the level number steps up in `gold` as
  now, the experience line starts again from empty, and a glint crosses the health line. Not
  for a stale event or while the world is catching up.
- **R5. The frame redraws only when it changes.** It no longer follows the bars' clock: with
  full health and nothing happening a frame is drawn 0 times in 2 s; a blinking one once a
  blink; an easing, trailing or glinting one each frame of that. `HeroFrameView.advance` does
  no layout and words no text unless what it shows changed.
- **R6. The button bar is one plate.** One `UiTheme.FRAME` plate behind the whole row, 2 pixels
  of padding inside its border, no gap between buttons. Each button is quiet (spec 203): its
  icon and name, `soft` at rest, `bone` with a `mid` plate under the mouse, `bone` with the
  2-pixel line while its window is open. In the wide form the key follows the name as a bare
  `faint` letter (no cap). In the stacked form (960x540) the key is a bare `faint` letter at
  the button's top right corner, 2 pixels in from the top and the right, no cap. `Reset` is the
  last, parted from the others by a one-pixel `edge` line 14 tall. The bar is no wider than 317
  at 960x540 and no wider than 518 nor taller than 28 at 1280x720; a marker stands on its
  button's icon as now and reaches no more than 2 pixels outside the plate.
- **R7. The ticker is a plain plate.** `fill`, an `edge` border, no marks; its words, colours,
  place, fade and click as now.
- **R8. Both rooms, and the cost.** `test --only=test_06` and `test_059` pass in both rooms. On
  `python tools/dev.py perf --save=.shots/zak13.save --seconds=60` the `script_ms` average and
  the `_draw` time of `hero_frame_view.gd` are no higher than on `dev` before this spec (the
  frames no longer redraw eight times in 1.6 s, so the second should fall; give both numbers).
- **R9. The style bible and the wiki say what is true** ("The frame of the screen": a hero's
  frame, the ticker; "The UI layer": the button bar; `docs/wiki/` where a page describes them).

## Interfaces

```gdscript
# game/ui/frame/hero_frame_view.gd
const TRAIL_SECONDS: float = 0.35
const LEVEL_FLASH_SECONDS: float = 0.6
const ICON_BOX: Rect2 = Rect2(6, 6, 28, 28)
const HEALTH_BAR: Rect2 = Rect2(40, 20, 168, 6)
const XP_LINE: Rect2 = Rect2(1, 46, 212, 1)
# game/ui/frame/hero_frame_shown.gd: what R2 to R4 paint is asked here (the trail's length, the
# border's colour in a level's flash); names are the lane's.
# game/ui/ui_button.gd: `key_corner` without `key_cap` draws the bare letter of R6.
```

## Acceptance

`tests/acceptance/test_208_the_frames_foot.gd`:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_heros_frame_laid_out_anew` | each part's rectangle, colour and weight for each class; no marks |
| R2 | `test_r2_health_is_a_thin_line_that_trails` | the fill and the trail at 0, 0.2, 0.35, 0.5 and 0.65 s after a hit; a glint after a heal of a tenth and none after a smaller one; no outline drawn |
| R3 | `test_r3_states_by_brightness_and_words` | low, hit, chosen, down, recovering, a point to spend |
| R4 | `test_r4_a_level_shows_on_the_frame` | the border's three steps, the level's step, the line from empty, the glint; nothing for a stale event |
| R5 | `test_r5_the_frame_redraws_only_on_a_change` | draws over 2 s: idle, blinking, easing |
| R6 | `test_r6_the_button_bar_is_one_plate` | the plate, quiet buttons, the bare key in both forms, the line before `Reset`, the widths in both rooms, a marker's reach |
| R7 | `test_r7_the_ticker_is_a_plain_plate` | its box; a line shown, faded and clicked as before |
| R8 | the suite; the `perf` numbers in the pull request | |
| R9 | read by the reviewer | |

Tests that pin the old look follow it, their asserts changed and none removed: `test_011`,
`test_057`, `test_060`, `test_061`, `test_063`, `test_066`, `test_068`, `test_074`, `test_075`,
`test_080`, `test_178`, `test_194`, `test_199`, `test_200` and others that read `HEALTH_BAR`,
`XP_LINE`, `ICON_BOX`, the number's outline, the frame's marks or redraw on the bars' clock, a
bar button's border or key cap.

For Zak's playtest: whether health reads at a glance in a fight; the trail.

Shots for the pull request, before and after, both rooms: the main screen in a fight on
`.shots/zak13.save` (hits landing), a hero down, a level gained (the showcase's `level_up`),
the bar with a window open and a marker showing.

## Out of scope

- `HeroFrameView.SIZE`, where the frames and the bar stand, `Hud` and `UiRoot`.
- Status icons' pictures, portraits, the markers' look. Windows.

## Paths

- `game/ui/frame/hero_frame_view.gd`, `game/ui/frame/hero_frame_shown.gd`,
  `game/ui/frame/ticker.gd`, `game/ui/ui_button_bar.gd`
- `game/ui/ui_button.gd` (only the bare key at the corner)
- `game/ui/frame/milestones.gd` (only if the level's flash is started there)
- `tools/godot/perf_steps.gd`
- `tests/acceptance/test_208_the_frames_foot.gd`, and the tests named under Acceptance, only
  the asserts that pin the old look
- `docs/style-bible.md`, `docs/wiki/` (words only)

## Open questions

None.
