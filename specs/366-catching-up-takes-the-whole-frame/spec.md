# 366 — Catching up takes the whole frame

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 294, 321
- **Pull request:** [#365](https://github.com/zakpruitt/colony/pull/365)

## Intent

A player who comes back after a night waits behind the `Catching up...` bar while every tick away
is played. A reviewer loading saves of a 40-hour game measured 86.6 seconds for 20 hours away and
47.6 for 10 (a busy machine, with nothing limiting its frames). In the game as a player runs it the
wait is longer still: the replay is given 10 milliseconds of each frame, and on a 60 Hz screen a
frame is 16.7, so for two fifths of the wait the game does nothing but hold a bar on screen. The
wait also grows with what the player buys, as Provisions raises the time kept from 8 hours to 24.

## Requirements

- **R1. While the bar is up, the replay has the frame.** On a screen of 60 Hz or faster, at least
  80% of the real time the bar is up is spent stepping the simulation, and the bar still moves at
  least eight times a second. Screens refresh in whole frames, so a slice a little longer than one
  frame wastes the next: the slice is long enough that a frame missed costs little, not tuned to
  one refresh rate. Under a lower limit (the window in the background) the replay keeps the same
  share of a longer frame as today, and no slice is longer than a fifth of a second.
- **R2. What is played is unchanged.** For the same save and the same time away, the simulation
  ends in the same state and the report says the same, whatever the slice.
- **R3. Measured.** The pull request gives the real seconds to catch up 8 and 20 hours away on one
  save of a late game, with the screen's refresh limiting the frames as a player's does, twice on
  `dev` and twice on the branch in turn. The wait is at least a quarter shorter; if it is not, the
  lane stops and reports what it measured.
- **R4. The wiki agrees.** `loop.html` says how long eight hours take, by the new measure.
- **R5. Nothing else moves.** The tests of 294 and 321 pass, changed only where they pin the
  slice's size; the pull request lists each.

## Interfaces

None in `sim/`. `Main.slice_usec` keeps its meaning (the real time to replay in a frame).

## Acceptance

`tests/acceptance/test_366_catching_up_takes_the_whole_frame.gd`: R1 the slice at 60, 144 and 30
frames a second as a share of that frame's time, and its cap, seen to fail first; R2 the same time
away replayed in slices of one millisecond, ten, and the new size ends in the same state hash and
the same report, seen to pass on the unchanged code. R3 is the pull request's table. Saves of a
late game, and the scenes a reviewer loaded them with, are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_late/`; `python tools/dev.py shot` turns the
screen's limit off, so the measuring scene turns it on again or limits itself to 60 frames a second.

## Out of scope

A way to skip the replay; saving part-way through it, so that closing the game there does not
start it again; playing time away by a coarser rule than the game's own. Each is a question for
Zak.

## Paths

`game/main.gd` (the slice and `_catch_up`), `game/save/away_replay.gd`, `tests/`, `docs/`,
`specs/366-catching-up-takes-the-whole-frame/`

## Open questions

None.
