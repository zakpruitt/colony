# 334 — Counted when the game has stepped

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 259, 273, 318
- **Pull request:** [#334](https://github.com/zakpruitt/colony/pull/334)

## Intent

What waits for the player at the Camp is a small count: the heroes back, the works with something to
do, the requests done, the upgrades that can be bought. Around it stand two lists kept by hand. One is
the events that may have moved it (`CampWaits.hear`, `hear_board`, the kinds `ShopWindow` listens for);
the other is every value the closed window's tag depends on, read each frame (`_count_changed`). A
missed line in either is a tag that does not move: pull request 291 mended two, a request paid and a
trade done, and the next way to gain a material can miss again. The lists also save nothing while the
Works tab shows, where every tile asks live each frame.

Nothing the count reads moves unless the simulation has stepped. This spec has the count follow that
one fact, and takes the lists away. A player sees no difference.

## Requirements

- **R1. What waits is counted on a frame the simulation has stepped since the last count.** `CampWaits`
  counts the heroes, the works and the requests again when the simulation's tick is not the one it last
  counted at, and on its first frame. A frame with the same tick counts nothing and asks the simulation
  nothing. No event decides it: `hear`, `hear_board`, `stale`, `board_stale` and what they stand on
  (`_batch_inputs`, `_unbuilt`, `_build_moved`) are gone.
- **R2. The closed window's tag follows the same fact.** With the window closed, `ShopWindow` sums its
  tabs on a frame the simulation has stepped, and on the frame the window closes (what is new among the
  pets and at the trader is seen while it is open). `_count_changed` and `_counted_from` are gone.
- **R3. Whatever gives or takes is counted.** A workshop's input that arrives with no event of its own
  (the party's store set, then a step) lights that workshop's tile, the Works tab's tag and the Camp
  button's by the next frame. This test fails on today's code.
- **R4. The window listens for what it uses.** An event kind nothing in `ShopWindow`'s listener acts on
  any more leaves its list. Each kind that stays has a reader that can be pointed at.
- **R5. Rows out of sight are left alone.** With the window open, the rows of the shelf that shows are
  brought up to date each frame; the other shelf's rows only run on what they were playing. A shelf is
  right in the frame it comes into view, and no tab's tag reads a row.
- **R6. One place says what a tab does as it comes into view.** Clicking a tab and opening the window on
  it run the same lines, once.
- **R7. It costs no more.** `python tools/dev.py perf` before and after, with the window closed and with
  it open on Works: the script time of a frame is no higher beyond the run-to-run noise, and the pull
  request gives the four figures.
- **R8. Nothing on screen changes.** The tests of 194, 259, 273, 291 and 318 that pin the tags, the
  tiles and the button pass. One that sends an event without a step, or reads a flag or a counter this
  spec removes, is changed to step the simulation or to read what R1 leaves; the pull request lists each.

## Interfaces

`CampWaits.refresh()`, `heroes`, `requests`, `works` and the static `work_waits` keep their names and
meaning. `counted` stays as the number of counts made, for the tests that prove a still frame counts
nothing; `board_counted` goes with the second flag. `ShopWindow.waiting_on` is unchanged.

## Acceptance

`tests/acceptance/test_334_counted_when_the_game_has_stepped.gd`, one test for each of R1 to R6. R1:
frames with no step count nothing, a step counts once however many events it sent. R2: the tag moves
on the frame after a step and on the frame of closing. R3 as written, seen to fail first. R5: with
Heroes showing, a Buildings row is not asked for its price; shown, it is right at once. R4 and R6 are
read from the code by the reviewer where a test would only restate it. This spec changes nothing the
game does: the older tests named in R8 are run on the unchanged code first and seen to pass.

## Out of scope

`ShopWindow`'s shelves as a class of their own. The tabs' `fit_width` and the null checks set-up order
forces. The Works tab's tiles, which ask live while they show. What counts as waiting.

## Paths

`game/ui/windows/shop_window.gd`, `game/ui/windows/camp/camp_waits.gd`, `tests/`, `docs/`,
`specs/334-counted-when-the-game-has-stepped/`

## Open questions

None.
