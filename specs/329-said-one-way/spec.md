# 329 — Said one way

- **Status:** provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 318, 323, 324
- **Pull request:** —

## Intent

A reviewer read the Camp as a new player would and found one thing said two ways in several places. The
worst is time: the Works row reads `Kiln 0:50` for fifty minutes while the frame beside it reads `Further
in 0:34` for thirty-four seconds, the same digits sixty times apart, and a draught on the same tab says
`2 h 40 min`. This spec gives every length of time longer than a countdown of seconds one wording with
its units, and gives a handful of the Camp's things one name each. It changes words only.

## Requirements

- **R1. A time carries its units.** One function words a length of real time: `40 s` under a minute,
  `50 min` under an hour, `1 h 24 min` from an hour, and `2 h` when the minutes are none. A countdown
  rounds up to the smallest unit it shows, so it never reads zero while time is left. Every place that
  shows `h:mm` or `under a minute` today uses it: the row of tiles and the frame's watch, the workshop's
  panel, a trip's row and its card, the trader's and a request's wait, the scene's tips, a goal that is
  hours away. `UiFormat.hours_minutes` and `UiFormat.countdown` are gone. The frame's countdowns of seconds (`Further in 0:34`, a
  goal `in 0:38`) keep `m:ss`.
- **R2. It still fits.** With the longest time each can show (`10 h 59 min`), a tile's name and value
  share no pixel and no row of the Camp clips or wraps where it did not, at 1280x720 and at 960x540.
- **R3. XP is XP.** No word on screen says `Experience`: Deep Lore gives `XP`, the Drill Yard `XP on the
  bench`, the Wise draught `XP`.
- **R4. Maximum health is one stat.** The Rampart gives `Maximum health`, as Stout Armor and the Stout
  draught say.
- **R5. Requests hang on the notice board.** The frame's watch tile reads `Requests`, as the tab does.
  The scene's board is titled `The notice board`, as its card on the tab is.
- **R6. A press is named for what it does.** The Elder Tree's tile and the watch say the word its
  panel's button says for the same press, where today they say `Build`.
- **R7. An unlock is told one way.** A workshop not yet open says `Opens when the Clay Colossus falls`,
  as an upgrade's row does, in place of `Opens with the Old Crypt`: the two are one moment.
- **R8. The wiki says what the game does.** The `camp` page says what tonics buy (it says that "comes
  later"); `index` lists the Camp's tabs as they are (it lists Board and Trader); the `heroes` page
  calls what a recruit costs a price, not a request. The wiki's times follow R1.

## Interfaces

`UiFormat.clock` is unchanged. The new function is on `UiFormat`; a caller passes seconds and whether it
is a countdown. The Journal's stamp of when an entry was written is a time of play, not a wait: it keeps
its digits, and `UiFormat` writes them so the text rule has no exception.

## Acceptance

`tests/acceptance/test_329_said_one_way.gd`, one test for each requirement but R8: R1 on the function
(the edges: 59 s, 60 s, 59 min 1 s, an hour, an hour and a second, ten hours) and on each place named,
R2 at both sizes. A `harness` text rule fails a script in `game/` that writes a time as `%d:%02d`
outside `UiFormat`. Tests that pin the old words move with this, each listed in the pull request. For
Zak's playtest: whether a time in the Camp ever has to be worked out.

## Out of scope

Any number, price or rule. The great works' `stage`, an upgrade's `Mastered`, the tabs' names and how
many there are: those are Zak's to rename. The away report's and Help's own sentences. The hero window.

## Paths

`game/ui/ui_format.gd`, `game/hud/goals.gd`, `game/hud/hud.gd`, `game/hud/journal.gd` (only where an
entry's stamp is written), `game/ui/windows/camp/`,
`game/ui/windows/board/`, `game/ui/windows/trader/`, `game/ui/windows/works/`,
`game/ui/windows/roster_tab.gd`, `game/ui/frame/camp_watch.gd`, `data/upgrades/` (the `gives` words of
Deep Lore, the Drill Yard and the Rampart), `tools/dev.py` (the text rule), `tools/tests/`, `tests/`,
`docs/`, `specs/329-said-one-way/`

## Open questions

None.
