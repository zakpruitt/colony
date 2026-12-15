# 217 — Tips that keep up

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 216
- **Pull request:** [#218](https://github.com/zakpruitt/colony/pull/218)

## Intent

Zak, after playing the icon trees: "I want the tooltips to be snappier. They appear too slowly."
Since spec 216 a talent's words are only on its card, so the player reads a tree by moving the
pointer from node to node, and each node makes them wait 0.4 seconds. After this spec a tip
comes almost at once, and while reading one, the next comes with no wait at all.

## Requirements

For every `UiTip` (plain tips and cards, in windows and on the frame of the screen):

- **R1. A short rest.** `UiTip.DELAY` is 0.12 seconds (from 0.4) and `UiTip.FADE_SECONDS`
  0.05 (from 0.08).
- **R2. Warm, no rest.** When the pointer comes onto a control with a tip while a tip is
  showing, or within `UiTip.WARM_SECONDS` (0.5) of one hiding, that control's tip shows on the
  next frame, whole (no fade). A tip whose control went away under the pointer (its window
  closed, it was hidden or freed) leaves nothing warm. A click or a turn of the wheel changes
  nothing: the player who clicks a node to learn it reads the next one as fast. Each `UiTip`
  (the windows', the button bar's, the frame's) is warm for itself.
- **R3. Nothing else changes.** Where a tip stands, what it says, that it hides at once, that
  it never shows over something in front (`covered`), and that a still tip costs nothing a
  frame are as now.

## Interfaces

```gdscript
# UiTip
const DELAY: float = 0.12
const FADE_SECONDS: float = 0.05
const WARM_SECONDS: float = 0.5
```

## Acceptance

In `tests/acceptance/test_217_tips_that_keep_up.gd`, moving the pointer with `point_at` and
real mouse motion both.

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_r1_a_short_rest` | a cold tip is hidden at 0.10 s and showing at 0.13 s, and whole 0.05 s later |
| R2 | `test_r2_warm_no_rest` | from a showing tip to another control: the second's words show on the next frame at full alpha; the same 0.4 s after leaving every control; after 0.6 s away it rests again; after its control's window closed it rests again; after a click and after a wheel notch the next still shows at once |
| R3 | `test_r3_nothing_else_changes` | a tip under a window in front stays hidden however warm; a showing, still tip adds no draw over 60 frames |

Existing tests that wait `UiTip.DELAY` keep passing unedited; one that expects a second tip to
wait while the first is showing is changed to R2, only that assert. One that waits a hard-coded time
longer than the new `DELAY` for a tip not to show may wait a part of `DELAY` instead.

## Out of scope

- What any tip says, its look, its width or where it stands.
- A setting for the delay.

## Paths

- `game/ui/ui_tip.gd`
- `tests/acceptance/test_217_tips_that_keep_up.gd`; other tests only where an assert expects a
  second tip to wait, and only that assert
- `docs/style-bible.md` (the motion table's row for tips), `docs/wiki/` where a page states the
  delay

## Open questions

None.
