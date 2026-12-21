# 270 — Draughts, poured and seen

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 266, 268
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

Spec 268 lets the simulation pour a draught; nothing on screen can ask for one or shows one running.
After this the player pours a draught at the apothecary, sees it on the party for as long as it lasts,
and is told when it runs out. Nothing the game counts changes.

## Requirements

- **R1. Draughts on the Works tab.** The row of works gains `Draughts` after the workshops and before
  the great works, shown once any workshop whose output a draught is priced in is built. Its panel: the
  heading `Draughts` with, at its right, the one running and its real time left (`Keen draught, 1:12
  left`) or `None poured` in `soft`; then a row a draught in the data's order: its picture, its name in
  bold, what it gives (`Damage and healing +10% for 2 hours`), and a button worded with its price (`6
  tonics`), gold when the store holds it. Under the rows the store (`In store: 18 tonics`) and, while a
  draught runs, in `soft`: `Pouring another ends the one running.` A button that cannot be pressed has
  the line `Needs 4 more tonics` under its row.
- **R2. Pouring.** A press asks `Draughts.pour`, once a tick. With none running one press pours. With one
  running the first press turns the button to `Pour over?` for 3 seconds and a second press in that time
  pours; any other press or the time passing puts it back. A pour heard fresh while the panel shows
  glints the row and rolls the heading's words.
- **R3. On the party.** While a draught runs, the place plate at the top left carries, right of the
  countdown's foot, the draught's small picture and its real time left in hours and minutes (`1:12`,
  under a minute `0:01`), reworded once a real minute; its tip names the draught and what it gives. In
  its last 10 real minutes the time is `gold` and blinks as the frame's other warnings do. Each hero
  going down has a few motes of the draught's colour rising at its feet (one colour a draught, from the
  UI's list; no node a mote, nothing while the world catches up or the room is unseen).
- **R4. Poured and spent, told.** Pouring writes a journal line (`A keen draught is poured: damage and
  healing +10% for 2 hours.`); running out writes `The keen draught has run out.` and shows it on the
  ticker. The away report says, when one ran out while away, `The keen draught ran out.` and, in gold,
  when none runs and the store pays for one, `A draught can be poured.`
- **R5. Counted as waiting.** While none runs and the store pays for the cheapest draught, the Camp
  button's tag and the Works tab's count 1 more, and the `Draughts` button in the row carries the tag.
- **R6. Pictures.** Four draught pictures in Deepglow (a flask, each in its own colour: the keen one
  ember, the stout one clay, the lucky one gold, the wise one the Mage's blue; a first pass by the lane),
  one small mark for the place plate, in the sheets the UI's pictures live in.
- **R8. The shop tells the ranks alone.** The Upgrades and Colony rows' numbers (`Damage and healing
  +15% > +20%`) and every tip and banner that words an upgrade read `Upgrades.ranks_factor`, so a draught
  running changes none of them.
- **R7. Cost.** A still frame with a draught running words nothing and draws no plate again; the motes
  cost no more than a hero's idle sparks.

## Interfaces

None other work relies on. The panel is a class of its own under `game/ui/windows/works/`; the plate's
piece is a frame piece as the countdown is.

## Acceptance

`tests/acceptance/test_270_draughts_poured_and_seen.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_on_the_works_tab` | No `Draughts` before the apothecary is built; after, the four rows from the data, the heading with none and with one running, the store, the needs line |
| R2 | `test_r2_pouring` | One press pours with none running; with one running the first press asks and the second pours, and 3 s or another button puts it back; two presses in a tick ask once |
| R3 | `test_r3_on_the_party` | The mark and the time on the plate while one runs and gone after; the time's colour in the last 10 minutes; motes drawn at each hero's feet in the draught's colour and none after |
| R4 | `test_r4_told` | The journal's two lines, the ticker's, the away report's two |
| R5 | `test_r5_counted` | The tags with tonics for one and none running; gone once poured |
| R6 | `test_r6_pictures` | Each draught has its picture and the art lint passes |
| R7 | `test_r7_cost` | 60 still frames: nothing worded, no plate drawn |
| R8 | `test_r8_the_shop_tells_the_ranks` | A row's numbers and its tip with a keen draught running equal those without |

For Zak's playtest: whether the motes read without cluttering a fight, and whether `Pour over?` is the
right guard.

## Out of scope

Any number of 268, a queue, a key to pour, sounds, the apothecary in the camp scene (the next spec), the
hero window.

## Paths

- `game/ui/windows/works_tab.gd`, `game/ui/windows/works/`, `game/ui/windows/shop_window.gd`, and for R8
  whatever under `game/` words an upgrade from `Upgrades.multiplier` (`grep -rn "multiplier(" game/`)
- `game/ui/frame/` (the plate's piece), `game/hud/` (journal, ticker words, away story),
  `game/save/away_replay.gd`, `game/save/away_report.gd`
- `game/world/` or `game/effects/` for the motes (a new class; `tests/acceptance/test_076_one_pool_for_effects.gd`
  and `test_198_a_kills_frame_fits.gd` if it is a listener or asks `World.catching_up()`)
- `assets/sprites/ui/`, `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`,
  `docs/wiki/sprites/`
- `tests/acceptance/test_270_draughts_poured_and_seen.gd`; `test_266_the_apothecary.gd`,
  `test_259_something_is_waiting.gd` and `test_031_away_report.gd` where they count the row's buttons or
  what waits
- `game/dev/showcase*.gd`, `tools/godot/perf_steps.gd`, `docs/architecture.md`, `docs/guides/`, `docs/wiki/`

- `tests/acceptance/test_080_frame_pieces.gd` (the count and list of frame pieces, for the plate's mark),
  `tests/support/works_fixture.gd` (new: what this test and `test_266` share) and `test_266` only to
  call it

## Open questions

None.
