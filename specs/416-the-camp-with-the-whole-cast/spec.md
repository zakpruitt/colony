# 416 — The Camp with the whole cast

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 398, 402
- **Pull request:** [#406](https://github.com/zakpruitt/colony/pull/406)

## Intent

With thirteen heroes up to nine wait at camp. The camp has seats for four, and each hero who waits can be sent
gathering: nine out at once would bring three times what the game's prices are fitted to, and be nine errands to run.
This makes room for nine, and keeps the errands and the income what they are with three.

## Requirements

- **R1. Three packs.** At most three heroes are out gathering or back with a haul not collected. With three, the others'
  `Gather` is dull and its tip says "Three are out already.", or "Collect from one who is back first." while one of them
  has come back; asking for a fourth does nothing in the simulation either. Beside the heading `At Camp` stands how many
  are out, `2 of 3 out`, once there are more than three at camp. `Send again` sends those who came back last, as today.
- **R2. The Heroes tab holds thirteen.** Every role's row shows the one going down and up to three others side by side,
  with the longest names (Lamplighter, Clockmaker), a trip's bar, a haul, a recruit's price and both buttons, at
  1280x720 and in the 960x540 room, nothing cut and nothing overlapping. The order within a row is the one the game
  lists its classes in, and a card keeps its place while its hero is out.
- **R3. Nine have a place.** Everyone at camp stands somewhere in the camp's scene: the first four at the fire as today,
  five more about the camp in the open between the things there (by the tent, the kiln, the board, the trader's, the
  tree), facing what they stand by, none hidden and none in front of a thing that can be pressed, at every rank of every
  upgrade and building. A pennant stands for one who is out, a sack for a haul, as at the fire. Each lives its idle life
  there, says its lines, and can be pointed at and pressed. The nine who are not among a new game's four may all be there
  at once, so the places are as far apart as the widest of the thirteen figures and what goes with it (the Shepherd's
  lamb, 405) ask.
- **R4. It costs what it did.** The Camp open with nine at camp takes no more than twice the frame time it takes with
  three, and nothing while it is closed.
- **R5. A role's hidden heroes** are told of in its row as today ("2 more are out there. Their artifacts lie in caches
  down side paths."), beside two cards as beside one, and wrap inside the row in both rooms.
- **R6. What is built is still seen** (258 R5, 261 R6), though the kiln and the Beacon stand further along. The camp
  looks along to what a tab builds by every way that tab comes up: its button, Q and E, a goal, the window opening on
  it. Nobody begins a tale while the camp glides past. From end to end it takes no more notches of the wheel and presses
  of an arrow than before (11 and 3).

## Interfaces

```gdscript
# sim/party/gathering.gd
## How many heroes may have a trip at a time, out or back with a haul.
const PACKS: int = 3
```

## Acceptance

In `tests/acceptance/test_416_the_camp_with_the_whole_cast.gd`. Until the eight are finished the tests put them on the
bench as they are: a hero in the data can stand there (402).

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_three_packs` | a fourth is refused by the simulation and its button; one collected frees a pack; a save with three out; the words |
| R2 | `test_r2_thirteen_fit` | both rooms, every state of a card, the longest names |
| R3 | `test_r3_nine_have_a_place` | nine places apart from each other, from the pets and from everything of the camp at every rank; pennant, sack, line, tip and press at the ninth |
| R4 | `test_r4_what_it_costs` | what is drawn and moved a frame with three and with nine |
| R5 | `test_r5_the_hidden_are_counted` | none, one and three |
| R6 | `test_r6_what_is_built_is_seen` | each way onto the Works tab, for the kiln and the Beacon; a tale waits for the camp to stand still |

**Shots:** the Camp with nine at camp, two out and one back, looked along from end to end, at the first and the last
rank of everything; the Heroes tab with thirteen in both rooms.

## Notes for the lane

- `RosterRow.PLACES` is three already; `CampScene.SEAT_SPOTS` four. Spots go in `CampSpots` and nowhere else.
- `game/dev/camp_preview.gd` shows the Camp in six looks: give it nine at camp.
- A heading's words and a tip's go through `WindowText` and `UiColours`.

## Out of scope

What a trip brings, how soon heroes are found and what they cost (417), the party's rest in the labyrinth, the eight's
moves.

## Paths

- `sim/party/gathering.gd`, `sim/trip_save.gd`
- `game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`, `game/ui/windows/shop_window.gd`,
  `game/ui/windows/camp/`
- `game/dev/camp_preview.gd`, `game/hud/goals.gd` (R6, if the one place the tab changes isn't enough)
- `tools/godot/gather_player.gd`
- `tests/acceptance/test_416_the_camp_with_the_whole_cast.gd`, the older tests of the Camp and of gathering,
  `tests/support/`
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/guides/performance.md`, `docs/wiki/camp.html`

## Open questions

None.
