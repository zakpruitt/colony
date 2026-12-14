# 204 — Windows that stand off the world and ease open

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203
- **Pull request:** [#206](https://github.com/zakpruitt/colony/pull/206)

## Intent

A window today is the frame's panel with a title: it appears and vanishes in one frame, every
window looks in front, and its title bar spends its width on "U or Esc to close". After this spec
a window opens and closes with a short ease, the one in front is told apart, and the title bar
holds a name, a key and a close button. The direction is
`specs/203-the-pieces-made-calm/direction.md`.

## Requirements

"A window" is every `UiWindow`: the bar's six, a hero's, the bench's, the away report.

- **R1. The title bar is a name, a key and a close button.** Left to right: the title in bold;
  for a window with a key, the key in a key cap (as `UiButton` draws one: `soft` on `fill`, an
  `edge` border, two pixels of it below) 6 pixels after the title; then, at the right, the close
  button, a quiet `UiButton` reading `x`. The `<key> or Esc to close` label is gone. The close
  button's tooltip is `Close (<key> or Esc)`, or `Close (Esc)` for a window with no key. The bar
  is dragged as now, and is no taller than it was.
- **R2. The front window is told apart.** The open window in front of the others
  (`UiWindows.front()`) has the `UiTheme.WINDOW` look and a `bone` title; every other open window
  the `UiTheme.WINDOW_BACK` look and a `soft` title. It changes as a window is raised, opened or
  closed, and only then (no work in a frame when the order has not changed).
- **R3. A window eases open.** Opened by the player (its key, its button on the bar, a hero's
  frame, a goal, `Tab`), a window is at once open (`is_open()`), in front, at its place and
  taking clicks; for `UiWindow.OPEN_SECONDS` (0.12 s) it is drawn below its place by a distance
  that eases out from 6 pixels to 0, and its `modulate.a` eases from 0 to 1. `position`, what
  `UiWindows` saves and what `window_at` answers never include the rise.
- **R4. A window eases closed.** Closed by the player (its key, `Esc`, its close button, the
  bar), a window is at once not open: `is_open()` is false, `UiWindows.front()` is the next one,
  it takes no click and no key, its button on the bar is no longer chosen and the settings file
  says closed. For `UiWindow.CLOSE_SECONDS` (0.08 s) it is still drawn, sinking from 0 to 4
  pixels as its `modulate.a` eases from 1 to 0; then it is hidden. Opened again while closing, it
  eases open from the look it has. A window being dragged that closes stops being dragged, as now.
- **R5. Not everything eases.** The windows put back as play starts (`open_waiting`), a window
  opened or closed while the world is catching up, and every window while `UiWindow.eases` is
  false open and close in one frame as they do today. `UiWindow.eases` is a static switch, true
  in the game; `ColonyTest` turns it off before each test, so the suite's windows behave as they
  did, and this spec's tests turn it on.
- **R6. A resting window costs nothing.** A window that is not easing has its `_process` off;
  opening and closing draw it only for the frames of the ease. On
  `python tools/dev.py perf --save=.shots/zak13.save --seconds=60` the `script_ms` average is no
  higher than on `dev` before this spec by more than 0.05 ms.
- **R7. The style bible says what is true** ("The pieces", a window; "The UI layer").

## Interfaces

```gdscript
# game/ui/ui_window.gd
const OPEN_SECONDS: float = 0.12
const CLOSE_SECONDS: float = 0.08
const RISE: float = 6.0
const SINK: float = 4.0
static var eases: bool = true
## How far below its place the window is drawn now (0 at rest), for tests.
func drawn_below() -> float
## True from a close until the ease ends and the window is hidden.
func is_closing() -> bool
var key_cap: Control        # the key beside the title; null with no key
```

`UiWindow.open()` and `close()` keep their signatures; `open_changed` is emitted once, at the
open or the close, never at the ease's end. How the rise is drawn (so that `position` stays the
place) is the lane's.

## Acceptance

`tests/acceptance/test_204_windows_that_stand_off_the_world.gd`:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_title_bar_is_a_name_a_key_and_a_close` | for each of the bar's windows, a hero's and the away report: the title's weight, the cap's letter and place, no hint label, the close button quiet, its tooltip; the bar's height as before; a drag still moves it |
| R2 | `test_r2_the_front_window_is_told_apart` | three windows open: looks and title colours as each is raised and closed |
| R3 | `test_r3_a_window_eases_open` | `is_open`, `front`, `position`, a click taken at 0 s; `drawn_below()` and `modulate.a` at 0, 0.06 and 0.12 s; the saved place has no rise |
| R4 | `test_r4_a_window_eases_closed` | at 0 s not open, not front, no click taken, the bar's button not chosen, settings say closed; still visible until 0.08 s, then hidden; reopened at 0.04 s |
| R5 | `test_r5_not_everything_eases` | `open_waiting`, a catching-up world and `eases` off: one frame |
| R6 | `test_r6_a_resting_window_costs_nothing` | `is_processing()` and draws over 30 quiet frames, open and closed; the `perf` numbers in the pull request |
| R7 | read by the reviewer | |

Tests that name the hint label or pin the title bar's children follow R1 (`test_058`,
`test_060`, `test_067`, `test_177`, `test_179`, `hero_windows_test_base.gd` where they do).
`tests/colony_test.gd` turns `UiWindow.eases` off in `before_each` (and back on in `after_each`).

For Zak's playtest: the feel of the ease; the front window read at a glance.

Shots for the pull request, at 1280x720 and `--ui-room=960x540`: two hero windows and the Camp
open together, before and after; and a `clip` of a window opening and closing if `ffmpeg` is on
`PATH`.

## Out of scope

- Default places (a later spec, once the frame is laid out anew). No window's content.
- The theme (`ui_theme.gd` is spec 203's; if a look is missing, stop and report).
- A window's size, the keys, the order, what is saved.

## Paths

- `game/ui/ui_window.gd`, `game/ui/ui_windows.gd`
- `game/ui/windows/hero_window.gd`, `game/ui/windows/away_window.gd` only where they build or
  read the title bar
- `game/ui/ui_root.gd`, `game/ui/ui_button_bar.gd`, `game/ui/windows/hero_windows.gd` only where
  a call must tell a player's opening from another
- `tests/acceptance/test_204_windows_that_stand_off_the_world.gd`, `tests/colony_test.gd` (the
  switch), and the tests named under Acceptance, only the asserts named
- `docs/style-bible.md`, `docs/architecture.md` (the windows' paragraph)
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only one new row in `CLEARING`, for the
  one function that asks `World.catching_up()` to skip a window's ease)
- `game/ui/windows/away_window.gd` also where it frees itself on closing: it frees itself once its
  close ease is over, so the away report eases closed as any window does

## Open questions

None.
