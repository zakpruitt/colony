# 210 — Where windows open: clear of the frame

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 204, 206
- **Pull request:** [#215](https://github.com/zakpruitt/colony/pull/215)

## Intent

A window opened for the first time lands on top of the frame: a hero's window, the journal and
the tally all cover the goals, and two hero windows stack so closely that the one behind is
hidden. After this spec a window's first place is clear of the frame's left column and its
foot, and windows opened together stand so each shows its title. A place the player chose is
still kept. The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels. "The left column" is the place plate and the goals plate as they stand
when the window opens; "the foot" is the hero frames, the button bar and the ticker.

- **R1. A first place is clear of the left column and the foot.** For each of the bar's windows
  and a hero's window, opened in a new game with nothing saved, in both rooms (1280x720 and
  960x540): the window's rect meets neither the place plate's, the goals plate's (shown, with
  three goals), a hero frame's, the button bar's nor the ticker's. Where the room cannot hold
  the window clear of all of them (a hero window at 960x540), it keeps clear of the place plate
  and the foot and covers as little of the goals plate as it can.
- **R2. Left windows start beside the goals.** Windows whose default place is on the left (a
  hero's, the journal, the tally, the orders) take their x from the goals plate's right edge
  plus `HudFrame.FRAME_GAP` and their y from the top band's foot plus `HudFrame.FRAME_GAP`,
  moved left only as far as the room needs. Windows on the right (the Camp, the map, help) keep
  clear of the purse and may cover the stage list.
- **R3. Hero windows opened together each show a title.** With two to four hero windows open in
  their default places, every window's title bar is at least 20 pixels tall clear of every
  window in front of it, in both rooms (`HeroWindows.CASCADE` becomes what that needs).
- **R4. Two bar windows on one side do not cover each other** where the room can hold both: the
  second stands below or beside the first, as now, measured from the new places.
- **R5. A chosen place is kept.** A window the player moved opens where it was left
  (`WindowSettings`), in the same game and after a restart, as now; a saved place is never
  changed by this spec.
- **R6. The goals moving does not move an open window.** Places are worked out as a window
  opens, never while it is open.
- **R7. A banner takes no click from a window.** The moment's banner shows over the top of a
  window at its first place; it ignores the mouse, so a click on it lands on what is under it
  (a window's title, a tally's switch, the world). It leaves when its time is up and no sooner.


## Interfaces

No new public names are required; if one is needed, a function that answers the frame's rects
to keep clear of goes on `UiRoot` or `HudFrame`, not on `Hud` (its cap).

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_210_where_windows_open.gd::test_r1_a_first_place_is_clear_of_the_frame` | for every bar window and a hero's, in both rooms, the rects named do not meet; the 960x540 hero case covers no more of the goals than the room forces (the test works that width out) |
| R2 | `…::test_r2_left_windows_start_beside_the_goals` | each left window's x and y are the values named, or as far right as the room holds |
| R3 | `…::test_r3_hero_windows_each_show_a_title` | 2, 3 and 4 hero windows, both rooms: each title bar has 20 clear pixels of height not under a window in front |
| R4 | `…::test_r4_two_on_a_side_stand_apart` | journal then tally, Camp then map: rects do not meet at 1280x720 |
| R5 | `…::test_r5_a_chosen_place_is_kept` | a moved window, closed and opened, and after a new `Main` on the same settings file, is where it was put |
| R6 | `…::test_r6_an_open_window_stays` | a goal done while a window is open does not move it |

Existing asserts that pin the old default places (`test_058`, `test_059`, `test_06x`,
`hero_windows_test_base.gd` and whatever else `test --only=` shows) are changed to the new
places, each only where it pins one. After the change run `test --only=test_06` and
`test_059`, both rooms.

## Out of scope

- A window's size and contents.
- Snapping, docking or remembering layouts by name.

## Paths

- `game/ui/windows/hero_windows.gd`, `game/ui/windows/window_book.gd`,
  `game/ui/windows/window_entry.gd`, `game/ui/ui_windows.gd`, `game/ui/ui_root.gd`
- `game/hud/hud_frame.gd` (only a function answering rects to keep clear of)
- `game/ui/ui_moment.gd` (the banner ignores the mouse; a click no longer sends it away), with
  the asserts on that click in `test_063`, `test_066` and `test_215`, and the sentence in
  `docs/style-bible.md` and the wiki
- `tests/acceptance/test_210_where_windows_open.gd`; other tests only where an assert pins an
  old default place, and only that assert
- `docs/architecture.md` (windows paragraph)

## Open questions

None.
