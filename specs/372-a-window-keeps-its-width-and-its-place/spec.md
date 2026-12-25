# 372 — A window keeps its width and its place

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 058, 214, 305
- **Pull request:** [#371](https://github.com/zakpruitt/colony/pull/371)

## Intent

A close read of the screen layer outside the Camp (`game/hud/`, `game/ui/`) found it sound: no
number that disagrees with the simulation, no click through a window, and no cost worth a lane (the
HUD is 0.74 ms of 3.86 ms of script a frame on a level-100 save). Two things a player meets.

The Journal is as wide as its longest line. At 960x540 it is 391 px wide; a trip's line (`The Witch
Doctor came back muddy to the ears and would not say why. +48 glowcaps, +2,240 gold`, 514 px) made
it 601 px, to x = 889 of 960 and over the stage list, and it shrank again when the line left the
list. A mastery line made it 425 px.

A window closed while it is being dragged (Esc or its key with the title bar held) does not keep
where it was dragged to: the place is noted only when the mouse lets go, so the window goes back to
its default place the next time the game's window changes size.

## Requirements

- **R1. The Journal is one width.** A sentence longer than the room for it goes on to further
  lines inside that room, with its time on the first; nothing of a line is cut. The window is as
  wide with the longest line the game writes as with short ones, at 960x540 and 1280x720, and the
  last line can still be scrolled to.
- **R2. A window closed mid-drag stays where it was dragged.** Closing a window while its title
  bar is held ends the drag as letting go does: the place is kept, and kept as one the player
  chose.
- **R3. Nothing else moves.** The older tests of the Journal and of windows pass, changed only
  where they pin a row's height this spec changes; the pull request lists each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_372_a_window_keeps_its_width_and_its_place.gd`, each seen to fail first: R1
the window's width with the trip line above in the list and without it, at both sizes, the whole
sentence on its label and its time level with the sentence's first line; R2 a window dragged and
closed with the button still down (by its key and by Esc), then the game's window resized: its
place. Screenshots of the Journal holding the long line, at 960x540 and 1280x720, go in the
worktree's `.shots/` and the pull request names them.

## Out of scope

What the Journal's lines say and how many it keeps. The ticker. The place panel's status line,
which is cut where it does not fit: another spec's.

## Paths

`game/ui/windows/journal_view.gd`, `game/ui/ui_window.gd`, `tests/`, `docs/`,
`specs/372-a-window-keeps-its-width-and-its-place/`

## Open questions

None.
