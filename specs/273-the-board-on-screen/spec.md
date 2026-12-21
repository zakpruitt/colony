# 273 — The notice board on screen

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 259, 265, 267, 271, 272
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The camp's three requests are counted and paid in the simulation and seen nowhere. After this the Camp
has a Board tab that shows each request as a pinned note with who asks, how far it is and what it pays,
handed in or taken down with a click; a board stands in the camp with a note on it for each; and the
game says when one is done. View only.

## Requirements

- **R1. The Board tab.** The Camp window gains a sixth tab, `Board`, after Works, shown from the start.
  While the board is shut (`Requests.is_open()` false) it reads, in soft, `Beat an area's guardian and
  the Camp will have work for the party.` and nothing else. Open, it shows three notes side by side, one
  a place.
- **R2. A note.** A posted request's note shows: its line, with the area named; under it, in the area's colour,
  what it asks in plain words from its kind (`Kill 120 in Mossy Hollow`, `Slay 2 champions in …`, `Open 3
  caches in …`, `Finish 4 quests in …`, `Beat the guardian of …`); a `UiBar` and `37 / 120`; what it
  pays (`Pays 1,240 gold and 3 tonics`, the gold what `gold_at` answers now, the material with its
  icon); and one button. Not done, the button is `Take down`, with the tip `Nothing is paid. The place
  stays empty for 2 hours.`, and a first click arms it (`Sure?`, as the Reset button arms) for 3
  seconds. Done, the note is edged in gold, its bar is full and the button is `Hand in`, in gold. An
  empty place shows a bare pin and `A new request in 0:42` (real time, as trips word theirs).
- **R3. Clicks.** `Hand in` calls `Requests.hand_in`, armed `Take down` calls `Requests.dismiss`; the
  note changes on the event (`REQUEST_PAID`, `REQUEST_DISMISSED`), not on the click. A hand-in heard
  fresh bursts the note as a buy does a row, floats `+1,240` in gold from it and glints the purse.
- **R4. The board in the camp.** At a new spot `board` (340, at the camp's right end past the
  apothecary; `CampSpots.REACH` becomes 372) a notice board stands once the board is
  open, on a new Deepglow sheet the lane draws (posts and planks in the dark, a small roof): one paper a
  posted request, pale, and gold for one that is done; none for an empty place. A request posted with
  the Camp open flutters its paper once. Pointing at it tips `The board` and a line a request (`Kill
  120 in Mossy Hollow: 37`, `done` in gold for a done one); clicking it shows the Board tab. Showing
  the Board tab from its button pans the scene to it (`CampScene.show_spot`) when it is not wholly in
  view.
- **R5. It says when one is done.** The Camp button's count gains `Requests.waiting()`, and the Board
  tab's button carries a marker with that number, as the Works tab's does. `REQUEST_DONE` heard fresh
  writes the journal `The board: Kill 120 in Mossy Hollow is done` in gold and `REQUEST_PAID` writes
  `Handed in: +1,240 gold, +3 tonics`; `REQUEST_POSTED` writes nothing. The away report's story gains
  `2 requests on the board are done.` (`A request on the board is done.` for one) after the works'
  lines, counted over the replay.
- **R6. Cost.** The notes are worded on an event that can move them (the four request events, a kill
  or other counted thing only through a bar's number changing, a tab shown) and never on a still
  frame: 60 still frames with the tab open word nothing and build nothing. The bar's number is read at
  most ten times a second while the tab is shown and not at all while it is not. Closed, nothing
  advances.
- **R7. Nothing counted changes.** No file under `sim/` or `data/` changes; an hour's hash with the tab
  open is the hash with the Camp closed.

## Interfaces

```gdscript
# game/ui/windows/board_tab.gd
class_name BoardTab
extends VBoxContainer
var notes: Array[BoardNote]            # three, by place
func setup(simulation: Simulation, world: World) -> void
func refresh() -> void

# game/ui/windows/board/board_note.gd
class_name BoardNote
extends Control
var words: Label
var asks: Label
var bar: UiBar
var pays: Label
var button: UiButton

# game/ui/windows/board/request_words.gd: the one place a request is worded
class_name RequestWords
static func asks(request: RequestDef, area: StringName) -> String
static func pays(request: RequestDef, gold: int) -> String

# game/ui/windows/camp/camp_board.gd
class_name CampBoard
extends Control
signal picked

# game/ui/windows/shop_window.gd
func board_waiting() -> int

# game/save/away_report.gd
var requests_done: int
```

The events are heard through the listener `ShopWindow` has and the journal's own; no listener of the
world's is added.

## Acceptance

`tests/acceptance/test_273_the_board_on_screen.gd`, extending `MainFixture`, one test a requirement: R1
the tab's place and name, the shut line, three notes once a guardian is beaten; R2 the words of a note
for each kind, the bar and its numbers, the pay with and without a material, the armed take-down and
its lapse, the done look, the empty place's time; R3 each click's event and the note after it, the
burst, the float and the glint fresh and none stale; R4 no board shut, the papers for posted, done and
empty, the tip, the click, the pan from the tab's button; R5 the Camp button's count, the marker, the
two journal lines and none for a posting, the away lines for one and two; R6 the still frames, and the
bar not read with another tab shown; R7 the hash.

For Zak's playtest, with shots in the pull request (the shut tab, three notes with one done and one
empty place, the board in the camp, both rooms): whether the board gives a session a direction, and
whether three notes side by side read at a glance.

## Out of scope

Any request, number or wait of the simulation. A request shown in the HUD's goals list (a later spec,
once the board is judged). Sound. A keeper for the board.

## Paths

- `game/ui/windows/board_tab.gd`, `game/ui/windows/board/` (new), `game/ui/windows/shop_window.gd`
  (the tab, the counts, the pan), `game/ui/windows/camp/` (the board, its spot, the scene's member and
  calls)
- `assets/sprites/props/camp_board.px` and what is baked from it, `assets/style/deepglow.txt`,
  `tools/tests/test_121_deepglow_sheets.py`, `docs/wiki/sprites/`
- `game/hud/journal.gd`, `game/hud/away_story.gd`, `game/save/away_replay.gd`,
  `game/save/away_report.gd`, and what words the Camp button's count
- `tests/acceptance/test_273_the_board_on_screen.gd`, `tests/support/`; `test_265`, `test_269` and
  `test_272` where they pin `REACH`; tests that count the Camp
  window's tabs or pin the Camp button's count, only there, each named in the pull request (`grep -rn
  "tab_names\|tab_buttons" tests/`: of them those that open the Camp); `test_031_away_report.gd` and
  `test_259_something_is_waiting.gd` where a line or count they pin gains a request
- `game/dev/showcase*.gd`, `game/dev/camp_preview.gd`, `docs/architecture.md`, `docs/guides/ui.md`,
  `docs/wiki/`

## Open questions

None.
