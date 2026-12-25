# 370 — Works and Requests show what is there

- **Status:** provisional
- **Milestone:** Read back and made plain
- **Depends on:** 324, 341, 355
- **Pull request:** —

## Intent

On the Works tab a workshop's right-hand column lists `Apothecary`, `Drying rack`, `Herbalist`,
`Cellar`: its four levels, but they read as four products, with names not yet built as bright as
the one that is and `level 1 of 4` standing over the other column. Under the left column a row
called `Marks` shows `0 of 25 batches` on a bar; only its tooltip says it counts toward a change in
how the workshop looks. On Requests the trader's portrait and three lines fill the lower half of
the tab for hours before he can come. A request for another area has one line of words where its
neighbours have two, so its bar sits higher than theirs. And once the Beacon is finished nothing
takes firebrick, yet the Kiln still shows a gold `Idle` and counts in the Camp's number whenever a
batch can be paid for.

## Requirements

- **R1. A workshop's levels read as levels.** `level 1 of 4` stands over the column of levels. A
  level already built keeps its tick, the next keeps its price, and those beyond the next are
  drawn in the faint colour, name and words both.
- **R2. The bar toward a new look says so.** The row called `Marks` is called `Looks`, and beside
  its bar reads what is left: `25 more batches change how it looks`, and once every look is earned
  its tick alone. The lane shortens the words if they do not fit at 960x540, keeping their sense.
- **R3. The trader takes no room before he can come.** Until a great work can be seen on the Works
  tab, the Requests tab shows the board alone. From then on it is today's.
- **R4. Request cards line up.** The bars and the pay of the cards on one row stand at the same
  height whether a card's words take one line or two.
- **R5. A workshop nothing wants is not waiting.** When every great work that takes a workshop's
  product is finished and no draught takes it, the workshop's tile reads `Done`, not `Idle`, and it
  is not counted as waiting in the Camp's number, on the frame or on its tab. It can still be
  opened and a batch still queued.
- **R6. The wiki agrees** where it describes these.
- **R7. Nothing else moves.** The older tests of the Works tab, the trader and the board pass,
  changed only where they pin a word, a colour or a place this spec changes; the pull request lists
  each.

## Interfaces

None in `sim/`. Whether a product still has a use is asked of the simulation where it already
answers (`Trader` refuses to offer a material with none); if that answer is private, the lane
stops and says what read it needs.

## Acceptance

`tests/acceptance/test_370_works_and_requests_show_what_is_there.gd`, each seen to fail first: R1
a workshop at level 1 and at level 3; R2 the row with batches to go and with every look earned,
fitting at 960x540; R3 the Requests tab before and after a great work can be seen; R4 a row of
cards with one and two lines; R5 the Kiln before and after the Beacon is finished, on its tile and
in the counts. Screenshots of the Apothecary and of Requests at eight hours, at 960x540 and
1280x720, go in the worktree's `.shots/` and the pull request names them (a reviewer's scenes and
saves are in `C:/Users/pruit/Desktop/dev/colony/.shots/review_camp5/` and `.shots/review_late/`).

## Out of scope

Requests that still pay in a material nothing wants (a rule of the simulation, for a later spec).
Glowcaps running out for the Apothecary once the party has moved on (a question for Zak).

## Paths

`game/ui/windows/works/`, `game/ui/windows/trader/trader_tab.gd`, `game/ui/windows/board/`,
`game/ui/windows/camp/camp_waits.gd`, `game/ui/windows/camp/camp_tile.gd`, `tests/`, `docs/`,
`specs/370-works-and-requests-show-what-is-there/`

## Open questions

None.
