# 321 — The session holds

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 019, 045, 058, 293, 294, 302, 303
- **Pull request:** [#324](https://github.com/zakpruitt/colony/pull/324)

## Intent

A read of what starts, saves and wakes the game found places where time or a setting can be lost, and where
a sleep with the game open throws away more than it must.

## Requirements

- **R1. A sleep during the catch-up bar is played too.** If more than a minute passes unseen while the bar
  of time away is running (the lid shut on it), that time is added to what the bar plays, under the same cap
  as any time away. Today it is never played and nothing says so.
- **R2. A sleep keeps the session.** After a sleep with the game open, the tally's Session counts are what
  they were plus what the sleep played, and the defeat streak the defeat note counts is not reset. The
  Session tip stays true: since the game was opened or loaded.
- **R3. The wheel raises nothing.** A turn of the mouse wheel over a window does not change which window is
  in front. A click on the defeat note where it lies over a window does not raise that window.
- **R4. One writer for the settings file.** Sound, the windows' places and what help has been seen are read,
  merged and written by one function, which writes a file beside the real one and renames it. A write cut
  short leaves the old file whole, and nothing one of them saved is lost by another's write.
- **R5. The note at rest costs nothing.** While the defeat note shows and nothing it says has changed, a
  frame works out no suggestion, words nothing and lays nothing out; a fade changes its alpha or its
  colours alone (it goes out by steps of colour, as the style bible has it), with no wording and no
  layout. The value passed to the view and never read goes.
- **R6. The report names the guardian that fell.** The away report's furthest guardian is the monster that
  was beaten, also when the party went on to another area in the same time away.

## Interfaces

None that other work relies on. `user://colony.settings` keeps its name and its keys: a file written before
this spec loads as it did.

## Acceptance

`tests/acceptance/test_321_the_session_holds.gd`, one test for each requirement. R1 gives the replay a gap
mid-bar and asserts the ticks played; and a gap under a minute adds nothing. R2 plays, sleeps and compares
the Session counts and the streak. R3 sends a wheel event and a click over the note and asserts the order of
the windows. R4 writes from both owners in turn and reads both back, and leaves a half-written file beside
the real one. R6 beats a guardian, travels, and reads the report.

## Out of scope

Keeping the tally between sessions. The goals' own state over a sleep (hidden, the counts of quests passed):
spec 322 is changing those files. The Camp window. `sim/`.

## Paths

`game/main.gd`, `game/sim_driver.gd`, `game/save/`, `game/window_settings.gd`, `game/audio/sound_settings.gd`,
a new file for the settings writer beside them, `game/ui/ui_windows.gd`, `game/hud/hud.gd`,
`game/hud/tally.gd`, `game/hud/defeat_note.gd`, `game/ui/frame/defeat_note_view.gd`,
`game/ui/windows/tally_window.gd`, `tests/`, `docs/`, `specs/321-the-session-holds/`

## Open questions

None.
