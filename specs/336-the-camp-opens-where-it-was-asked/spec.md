# 336 — The Camp opens where it was asked

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 287, 293, 318, 329, 334
- **Pull request:** [#352](https://github.com/zakpruitt/colony/pull/352)

## Intent

A click on a tile of the frame's watch, or on a row of the away report, opens the Camp at the thing
named. It gets there through three signals, one of which its owner never emits, and by an id that means
two things: on the Works tab `beacon` is the Beacon, on the watch it is "whichever great work matters
most". The two are told apart by a flag, a title reworded as it runs and two translations elsewhere,
and a report's row about the Beacon opens the right panel only because the Beacon is first in the
content's order. Beside that stand widths passed about that never change, and a few things nothing
calls. This spec makes the route one step and takes the rest away. A player sees no difference.

## Requirements

- **R1. One step from a click to the tab.** `ShopWindow` has one public method that shows a thing by its
  id (a work, the board, the heroes gathering). The frame's watch and the away report call it. The
  signal `CampStrip.picked`, which `CampStrip` never emits, its `unused_signal` ignore and its
  connection are gone. The away report keeps asking through the watch's `picked`, as `Main`
  connects it: `Hud` answers both in one place, and a method of its own for the report would be
  `Hud`'s fifteenth public one, its cap.
- **R2. An id means one thing.** The watch's shared tile for the great works has an id of its own. A
  great work's own id always opens that great work: a report's row about the Elder Tree opens the Elder
  Tree whatever else can be paid for, and this has a test with both payable. The ids of the watch's
  tiles live on the class that reads them; `CampStrip` holds only those of the Works tab's row.
- **R3. A width that never changes is set once.** The tabs' `fit_width` functions are gone: each tab is
  given its width when it is set up. The null checks in `ShopWindow` that exist only because a page is
  fitted before the other tabs are made are gone with the early calls that need them.
- **R4. Nothing only a test calls, and nothing twice.** `BoardTab.waiting()`, `CampBeacon.SHEET` and the
  class `CampKiln` (one path: it is written where the apothecary's is), and `CampThings.look_of` (it
  only forwards) go. `CampScene._parts_of` reads the part names the sheet already holds, not the
  sheet's file again. Each is searched for in `game/`, `tools/` and `tests/` first; one with a caller
  in `game/` stays and the pull request says so.
- **R5. Nothing on screen changes.** The tests of 258, 272, 276, 278, 284, 287, 293 and 318 pass, changed
  only where they name an id, a signal or a class this spec moves; the pull request lists each.

## Interfaces

```gdscript
# ShopWindow
func show_thing(id: StringName) -> void
```

The name is the lane's to better. `ShopWindow.show_work` stays if something outside the window calls
it for a work alone.

## Acceptance

`tests/acceptance/test_336_the_camp_opens_where_it_was_asked.gd`: R1 from the watch and from the
report, for a workshop, a great work, the draughts, the board and the heroes gathering. R2 as written,
seen to fail first if today's code opens the wrong panel with both payable, and reported if it does
not. R3 and R4 are read from the code by the reviewer. This spec changes nothing the game does: the
older tests named in R5 are run on the unchanged code first and seen to pass.

## Out of scope

A base class for the Works tab's three panels. Shared formulas between the camp scene's pieces.
`ShopWindow`'s shelves as a class of their own. Whether the trader's and a pet's "new" marks outlast a
sleep. Any word on screen.

## Paths

`game/ui/windows/shop_window.gd`, `game/ui/windows/camp/`, `game/ui/frame/camp_watch.gd`,
`game/hud/hud.gd`, `game/hud/away_story.gd`, `game/ui/windows/roster_tab.gd`,
`game/ui/windows/pets_tab.gd`, `game/ui/windows/works_tab.gd`, `game/ui/windows/board_tab.gd`, `tests/`,
`docs/`, `specs/336-the-camp-opens-where-it-was-asked/`

## Open questions

None.
