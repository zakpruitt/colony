# 343 — The frame, measured once

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 329
- **Pull request:** [#343](https://github.com/zakpruitt/colony/pull/343)

## Intent

The same read of the frame found three small things beside its bugs. The ticker measures its whole
line every time the frame is laid out: a layout takes about 30 microseconds without it and 440 to 590
with a 57-character line showing, about 200 times in five minutes of play. "The id of the area at this
index" is written out six times. And one function has no caller. A player sees no difference.

## Requirements

- **R1. The ticker's line is measured once.** A line's width is asked of `FrameInk.of`, as
  `docs/guides/performance.md` asks of a frame piece, and not measured on each layout. The pull request
  gives a layout's microseconds with a long line showing, before and after.
- **R2. One place knows the area at an index.** `AreaNews.area_at` answers it for the frame: the copies
  in `journal.gd`, `defeat_note.gd`, `side_path_tally.gd` and `milestones.gd` (two) call it.
- **R3. Nothing nothing calls.** `Purse.target()` goes, after a search of `game/`, `tools/` and
  `tests/`; with a caller in `game/` it stays and the pull request says so.
- **R4. Nothing on screen changes.** The frame's tests pass, changed only where they call a name this
  spec removes; the pull request lists each.

## Interfaces

Nothing in `sim/` changes.

## Acceptance

`tests/acceptance/test_343_the_frame_measured_once.gd`. R1 lays the frame out many times with one long
line showing and asserts the line is measured once (a counter on the measuring, or `FrameInk`'s own).
R2 and R3 are read from the code by the reviewer. This spec changes nothing the game does: the frame's
older tests are run on the unchanged code first and seen to pass.

## Out of scope

`hud.gd`, `goals.gd` and `stage_list.gd`, which spec 342 holds.

## Paths

`game/ui/frame/ticker.gd`, `game/ui/frame/purse.gd`, `game/ui/frame/milestones.gd`,
`game/hud/area_news.gd`, `game/hud/journal.gd`, `game/hud/defeat_note.gd`,
`game/hud/side_path_tally.gd`, `tests/`, `docs/`, `specs/343-the-frame-measured-once/`

## Open questions

None.
