# 209 — The frame's middle: a guardian's thin bar, the catch-up plate, the defeat note

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203, 206
- **Pull request:** [#212](https://github.com/zakpruitt/colony/pull/212)

## Intent

Three pieces show in the middle of the screen at the moments that matter most: a guardian's
health, the bar that fills while the game catches up, and the note after a defeat. They still
wear the first look: a thick bar with an outlined number on it, corner marks painted by hand.
After this spec they match the calm pieces: a thin bar with its number beside it, plain plates,
and a short ease as each comes and goes. The direction is
`specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names.

- **R1. A guardian's bar is thin and its number sits off it.** `BossBarView` is a plain plate
  (`UiTheme.FRAME`). First row: the guardian's name in bold in the area's light, at the left;
  its health as `<now> / <most>` at the right, plain, `now` in `bone` and the rest in `faint`,
  with no outline. Under the row the bar, `BAR_HEIGHT` 6, the plate's inner width, the area's
  light on `mid`. The plate is `HEIGHT` 30 tall. Its width rule (`MAX_WIDTH`, `ROOM_SHARE`) and
  its place are as now.
- **R2. The bar trails, flashes and glints as a hero's does.** Lost health stays behind the fill
  in the light's dim and closes over `TRAIL_SECONDS` 0.35; the fill eases over 0.3 s; the white
  flash on a hit stays `FLASH_SECONDS` 0.08. A guardian that heals a tenth or more of its health
  in one change glints once (`UiBar.glint`'s band, `UiBar.GLINT_SECONDS`).
- **R3. The bar arrives and leaves.** When a guardian's fight begins the plate fades in over
  `SHOW_SECONDS` 0.12 while dropping 4 pixels to its place; when it ends the plate fades out
  over `HIDE_SECONDS` 0.2 (after the bar has emptied, on a kill). `is_showing()` is true from
  the fight's first tick and false from its end, whatever the ease is doing. While the world is
  catching up there is no ease. `place()` gives the resting place; the drop is drawn, never in
  `position`.
- **R4. The catch-up plate is plain.** `CatchUpBar`'s panel is a plain plate with no corner
  marks; its caption plain `bone`; its bar 6 tall, `gold` on `mid`, the panel's inner width.
  `PANEL_SIZE` becomes 220x40.
- **R5. The defeat note is plain and its buttons quiet until pointed at.** `DefeatNoteView` is a
  plain plate; its headline bold `bone`, its reason plain `soft`; its buttons ordinary
  `UiButton`s at rest, the first (the one the game suggests) `offers`. It fades in over 0.12 s
  and out as now; a click on it still stops at it, as now.
- **R6. Nothing drawn while nothing changes.** With a guardian at full health and nothing
  moving, the boss bar draws no more than once in 60 frames; the catch-up plate and the defeat
  note draw nothing while hidden. `perf --save=.shots/zak13.save --seconds=60`: the average
  script time a frame is no more than 0.05 ms above `dev`'s, both runs taken with no other lane
  running tests.
- **R7. Both rooms.** At 1280x720 and 960x540 the boss bar clears the place plate and the purse,
  and a banner (`UiMoment.BANNER_TOP`) still opens under it.

## Interfaces

```gdscript
# BossBarView
const HEIGHT: float = 30.0
const BAR_HEIGHT: float = 6.0
const TRAIL_SECONDS: float = 0.35
const SHOW_SECONDS: float = 0.12
const HIDE_SECONDS: float = 0.2
const DROP: float = 4.0
func drawn_above() -> float   # how far above its place it is drawn now, 0 at rest
func shown_alpha() -> float   # 0 hidden, 1 at rest

# CatchUpBar
const PANEL_SIZE: Vector2 = Vector2(220, 40)
```

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_209_the_frames_middle.gd::test_r1_a_guardians_bar_is_thin` | the plate is `FRAME` and 30 tall; `bar_rect()` is 6 tall and the inner width; the name is bold in the area's light; the number's two colours are `bone` and `faint`; no outline strings are drawn |
| R2 | `…::test_r2_the_bar_trails_and_glints` | after a hit the trail's end is behind the fill's and meets it by 0.35 s; a heal of a tenth glints once and a smaller one does not |
| R3 | `…::test_r3_the_bar_arrives_and_leaves` | at 0, 0.06 and 0.12 s of a fight `shown_alpha()` and `drawn_above()` are 0/4, between, 1/0; `position` is the resting place throughout; `is_showing()` flips at once; catching up, alpha is 1 at once |
| R4 | `…::test_r4_the_catch_up_plate_is_plain` | no mark rects drawn; panel 220x40; bar 6 tall |
| R5 | `…::test_r5_the_defeat_note_is_plain` | the plate is `FRAME`; the first button `offers`, the rest neither `lit` nor `offers`; alpha rises over 0.12 s |
| R6 | `…::test_r6_a_still_bar_draws_nothing` | 60 quiet frames at full health add at most one to `BossBarView.draws`; the perf numbers are in the pull request |
| R7 | `…::test_r7_it_fits_both_rooms` | in both rooms, in a guardian's fight, the bar's rect meets neither the place plate's nor the purse's, and `UiMoment.BANNER_TOP` is below the bar's foot |

Existing asserts that pin the old look (the bar's height, the outlined number, the corner marks,
the old panel size) in `test_024`, `test_041`, `test_061` and its base, `test_062`, `test_178`
are changed to the new look, each only where it pins it; none is deleted.

## Out of scope

- Banners, the level and purchase moments, bubbles over heads (the moments' spec).
- Where the boss bar sits and how wide it is.
- What the defeat note says or offers.

## Paths

- `game/ui/frame/boss_bar_view.gd`, `game/ui/frame/catch_up_bar.gd`,
  `game/ui/frame/defeat_note_view.gd`
- `game/ui/ui_moment.gd` (only `BANNER_TOP`, if the bar's height moves it)
- `tests/acceptance/test_209_the_frames_middle.gd`
- the asserts named under Acceptance in `tests/acceptance/test_024_…`, `test_041_…`,
  `test_061_…`, `frame_061_test_base.gd`, `test_062_…`, `test_178_…`; any other test only where
  one of its asserts pins a look R1, R4 or R5 change, and only that assert
- `docs/style-bible.md` ("The UI in Deepglow")
- `tools/godot/perf_steps.gd` if a copy there breaks

## Open questions

None.
