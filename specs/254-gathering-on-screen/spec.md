# 254 — Gathering on screen

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 251, 253
- **Pull request:** —

## Intent

The player can send a benched hero gathering, see in the camp that the hero is away and for how long, call
the hero home and collect what was brought back. Spec 253 holds the rules; this is the Heroes tab and the
camp scene showing them and asking for them. No rule or number is decided here.

## Requirements

- **R1. Send, on a benched hero's card.** A card under "At Camp" whose hero has no trip shows a `Send` button
  left of its swap button. Pressing it lights the card and shows, under the bench's cards, the sending panel:
  a heading "Send the Ranger to gather" (the hero's class), one button for each open area in
  `Content.area_ids()` order with its resource's icon and its name, the first chosen, and one row for each
  trip in `Content.trip_ids()` order: its name, its length in real time ("2 h") and "about 60 clay" (what
  `Gathering.haul_for` gives for this hero, with the chosen area's resource), and a `Send` button. Pressing a
  row's button asks `Gathering.send` and closes the panel. `Esc`, pressing the card's button again (it reads
  `Cancel`), or leaving the tab closes it with nothing asked. Only one panel is open at a time, and none
  while a swap is being chosen.
- **R2. A hero out, on its card.** In place of `Level N` the card reads "Gathering clay in the Claypits,
  back in 1:12" (the resource's plural, the area's name, `UiFormat.hours_minutes` of the real time left) in
  `soft`. It has no swap and no `Send` button; its one button is `Call home`, whose tooltip says "Comes home
  now with 15 clay" (the haul for the time out, as 253's R5 cuts it). Pressing it asks `Gathering.call_home`.
- **R3. A hero back, on its card.** The card reads "Back with 60 clay" in the class's colour and its one
  button is `Collect`, offering. Pressing it asks `Gathering.collect`. Once collected the card is an
  ordinary benched hero's again.
- **R4. A hero out, in the camp.** The seat of a hero who is out holds no figure. A pennant stands there: a
  pole and a flag in the hero's class colour, drawn on the scene's grid, with "1:12" under it in `soft` where
  the name would be. Pointing at it tips "Ranger, level 57. Gathering in the Claypits. Back in 1:12."
  Clicking it shows the Heroes tab.
- **R5. A hero back, in the camp.** A hero who is back stands at the seat as a figure again with a sack at
  its feet, and the words under it read "60 clay" in `gold`. Its tip ends "Back with 60 clay." Clicking it
  shows the Heroes tab.
- **R6. Time reads in real time, and is cheap.** `UiFormat.hours_minutes(seconds)` gives "1:12" for an hour
  and twelve minutes, "0:05" for five minutes, and "under a minute" below one; times come from
  `GamePace.real_of_ticks`. A card and a pennant reword only when their words change (once a real minute
  while a trip runs), and nothing is worded while the Camp is closed.
- **R7. It follows the simulation.** A trip sent, ended, called home or collected by any means (a loaded
  save, time away) shows the same on the card and in the camp by the next refresh, with nothing asked twice:
  a button pressed twice in one tick asks once.

## Interfaces

```gdscript
# game/ui/ui_format.gd
static func hours_minutes(seconds: float) -> String

# game/ui/windows/camp/trip_panel.gd
class_name TripPanel
extends VBoxContainer
signal sent(hero_id: int, area_id: StringName, trip_id: StringName)
var area_buttons: Array[UiButton]
var send_buttons: Array[UiButton]     # one a trip, in Content.trip_ids() order
var haul_labels: Array[Label]
func show_for(hero: Hero, simulation: Simulation) -> void
func choose_area(area_id: StringName) -> void

# game/ui/windows/roster_card.gd
const SEND: String = "Send"
const CALL_HOME: String = "Call home"
const COLLECT: String = "Collect"
var trip_button: UiButton             # Send, Call home or Collect; hidden on a card going down
## Words the card and its buttons for the hero's trip: none, out or back.
func show_trip(state: Gathering.State, words: String, tip: String) -> void

# game/ui/windows/roster_tab.gd
var trip_panel: TripPanel

# game/ui/windows/camp/camp_scene.gd
## The pennant standing at each seat whose hero is out, by seat; null where there is none.
var pennants: Array[Control]
## The sack at each seat whose hero is back, by seat; null where there is none.
var sacks: Array[Control]
```

The haul a hero called home now would bring is the simulation's to say, so the tip asks it and no window
repeats the rule:

```gdscript
# sim/party/gathering.gd: what call_home would leave the hero holding now; 0 with no trip out.
# The CALL_HOME command uses it too.
func called_haul(hero_id: int) -> int
```

## Acceptance

`tests/acceptance/test_254_gathering_on_screen.gd`, extending `MainFixture`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_send` | The button on a benched card only; the panel's heading, areas (open ones only), rows and hauls, which change with the area; a row's `Send` starts that trip; `Esc`, `Cancel` and a tab change ask nothing; no panel while a swap is chosen |
| R2 | `test_r2_a_hero_out` | The line's words at a set time left, the lone `Call home` button, its tip's haul, and that pressing it brings the hero back with that haul |
| R3 | `test_r3_a_hero_back` | The line, the offering `Collect`, the party's resource after it, and the card ordinary again |
| R4 | `test_r4_a_pennant` | No figure at the seat, a pennant in the class's colour, the time under it, its tip, and a click showing the Heroes tab |
| R5 | `test_r5_a_sack` | The figure back at its seat, a sack, the words in `gold`, the tip |
| R6 | `test_r6_time_reads` | `hours_minutes` at 4,320 s, 300 s and 59 s; 30 real seconds of a trip reword no label; nothing is worded with the Camp closed |
| R7 | `test_r7_it_follows` | A save with one hero out and one back, loaded, shows both; a button pressed twice in a tick asks once |

For Zak's playtest, with shots in the pull request from `game/dev/camp_preview.tscn` (one hero at the fire,
one out, one back): whether the pennant and the sack read at a glance, and whether sending is quick enough
to do every two hours.

Words on screen use only what the UI fonts hold (printable ASCII): a comma, not a middle dot. Where a
trip's words do not fit beside the button they break after the comma onto a second line.

## Out of scope

The Camp button's count and the away report's lines (259). A journal line, a banner or a sound for a trip.
A key for sending. Sending from the camp scene itself. Any change to `data/`, or to `sim/` beyond the one query below, which changes nothing a run counts. New sprite sheets:
the pennant and the sack are drawn in code, in `UiColours` names, for Zak to rework.

## Paths

- `game/ui/windows/camp/` (`trip_panel.gd` new, `camp_scene.gd`), `game/ui/windows/roster_card.gd`,
  `game/ui/windows/roster_tab.gd`, `game/ui/windows/shop_window.gd`, `game/ui/ui_format.gd`
- `sim/party/gathering.gd` (`called_haul` only), `tests/acceptance/test_253_gathering_trips.gd` (a test of it)
- `game/dev/camp_preview.gd`
- `tests/acceptance/test_254_gathering_on_screen.gd`, `tests/unit/` (a test of `hours_minutes`)
- Tests that pin a benched card's parts or the scene's seats, only where they do, each change named in the
  pull request: `tests/acceptance/` 114, 212, 226, 251
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
