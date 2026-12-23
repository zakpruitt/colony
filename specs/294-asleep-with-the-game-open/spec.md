# 294 — Asleep with the game open

- **Status:** landed, provisional
- **Milestone:** M3
- **Depends on:** 001, 019, 062, 226, 293
- **Pull request:** [#295](https://github.com/zakpruitt/colony/pull/295)

## Intent

Close the game and the hours away are played; leave it open while the computer sleeps and all but a minute of them is thrown away,
without a word. A long sleep is now time away like any other. The report that tells of it also waits to be read: it went by itself
after 12 seconds, which is easily missed and short for a window with buttons on it.

## Requirements

- **R1. A long sleep is played.** When more than 60 real seconds pass between two frames, all of them are played as time away is on
  starting: behind the *Catching up...* bar, at most the hours the Colony keeps, and then the report opens. It takes no longer with the window in the background.
- **R2. It is the same game that goes on.** Nothing a save would leave out is lost: the fight goes on where it was, and a journey
  asked for is still made. The windows left open open again. The journal and the tally begin afresh, as on starting.
- **R3. A short stall is as before.** Up to 60 seconds are caught up in play, with no bar and no report.
- **R4. Quitting part way loses nothing.** While the hours are played the save on disk still says they are owed.
- **R5. The report stays until it is closed**: by its button, a *Show*, `Esc`, or another window opened.
- **R6. A report not yet closed is added to.** Asleep again with it still open, the one that opens next tells of both times away.
  Once closed, the next tells only of its own.

## Interfaces

```gdscript
# SimDriver
func halt() -> int     # stops; the real time received and not stepped, in microseconds, which it forgets
func resume() -> void  # goes on from now

# AwayReplay
func add(seconds: float) -> void  # more time away, told in the same report
```

A frame that passes the driver's cap steps no tick. `AwayWindow.SHOW_SECONDS` and `is_under` go.

## Acceptance

`tests/acceptance/test_294_asleep_with_the_game_open.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_long_sleep_is_played` | an hour's ticks to the tick, the bar, then the report; two days are capped |
| R1 | `test_r1_the_clock_of_the_driver_tells_of_the_sleep` | the gap found by the driver's own clock, told once |
| R1 | `test_r1_as_quick_in_the_background` | the same share of each frame at 10 frames a second |
| R2 | `test_r2_the_same_game_goes_on` | the same simulation, the journey asked for before them made; one of each view after; the journal open again |
| R3 | `test_r3_a_short_stall_is_as_before` | 50 s: no bar, no report, all stepped |
| R4 | `test_r4_quitting_part_way_loses_nothing` | the save's stamp is an hour old while the hour is played |
| R5 | `test_r5_the_report_waits_to_be_closed` | open after an hour; its button closes it |
| R6 | `test_r6_an_unread_report_is_added_to` | two sleeps in one report; after closing, one |

`test_062`'s report closing after 12 seconds is replaced by R5.

For Zak's playtest: let the computer sleep with the game open for a few minutes. No test can do that.

## Out of scope

Keeping the journal and the tally between sessions. What the replay plays or counts.

## Paths

- `game/main.gd`, `game/sim_driver.gd`, `game/save/away_replay.gd`, `game/ui/windows/away_window.gd`
- `tests/`, `docs/`, `specs/`

## Open questions

None.
