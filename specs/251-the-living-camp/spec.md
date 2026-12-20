# 251 — The living camp

- **Status:** landed on dev (2026-12-20)
- **Milestone:** Camp works
- **Depends on:** 059, 114, 212, 225, 236, 241
- **Pull request:** [#252](https://github.com/zakpruitt/colony/pull/252)

## Intent

The Camp window becomes the big window and most of it is a scene you look into: the camp at the labyrinth's
mouth under a dusk sky, the fire burning, and the heroes who are not in the party standing at it as the game's
real figures, alive. It changes nothing the game counts. It is the stage the camp works are built on: gathering
trips, the kiln, the Beacon and the upgrades as things (252 on) each arrive as something new to see in it.

## Requirements

- **R1. Nothing the game counts changes.** No file under `sim/` or `data/` changes; no save field, event,
  price or rate. The recorded state hashes and old saves in the tests stand unedited.
- **R2. The Camp is the big window, the scene on top and the tabs under it.** Its content is 792 UI pixels
  wide in both rooms (960x540 and 1280x720). From the top: the scene (R3), the four tab buttons, the tab.
  - The Upgrades and Colony tabs show their rows in two columns of `ShopRow.WIDTH` (390, unchanged) with 12
    between, filled down the left column first, then the right, in shop order; the number keys keep that
    order (`1` is the top left row). The foot (Auto-buy) stays under the rows, outside what scrolls.
  - The scene is as tall as the room leaves once the tab row, three rows (144) and the foot are given their
    room: never under 120 UI pixels, never over 232. In the 960x540 room that is 149.
  - Every tab takes the room left under the scene down to `HudFrame.FRAME_GAP` above the button bar, and
    scrolls past it. The Heroes and Pets tabs are laid out across the whole width by their `fit_width`.
  - The scene always shows: a short room (the Camp cascaded under a hero window) shortens the tab, to one row
    at the least, never the scene.
  - At its default place in each room the window stands under the top band and above the button bar, at
    least `UiRoot.PLACE_GAP` in from the room's edges. It may cover the goals and the stage list.
- **R3. The scene is a camp under an open sky.** Today's small picture (`campsite.gd`: the four of the party,
  the towers that count total ranks, the pines, the moon) goes. In its place, drawn on a grid of `SCALE` (2)
  UI pixels to a sprite pixel, the ground line a fixed height above the scene's foot so a taller room shows
  more sky:
  - a dusk sky in bands, lightest at the horizon, a few stars, a far ridge, and at the scene's left the dark
    mouth of the labyrinth in a cliff. Every colour is a `UiColours` name. Behind where a figure stands the
    sky is lighter than `UiColours.MID`, so a black figure reads against it;
  - the game's own sheets at `SCALE`: the campfire (`ambience/campfire.png`: `logs` and `flame_0` to
    `flame_3`, the flame changing 8 times a second) at the middle spot, a tent (`props/camp.png`, `tent`)
    either side behind the seats, a bedroll (`ambience/bedroll.png`) by each tent, and a warm pool of
    firelight on the ground under the fire.
  - Everything stands at a named spot of `CampSpots` (Interfaces). The spots `kiln` and `beacon` are kept
    empty for later specs.
- **R4. The bench stands at the fire.** Each hero of `Party.bench`, in its order, up to four, stands at
  `seat_0` to `seat_3`: two either side of the fire, facing it. Each is a `CharacterSprite` at `SCALE` made as
  the Looks page makes its figure (`HeroLooks.sheet_for`, `HeroMaterial.scale_to`, the hero's skin, colourway,
  hat and effect; its cloth, sparks and a Tinker's drone with it), in its idle pose (breathing, blinking),
  played at `CALM` (0.6) of the game's pace. Under each is the hero's class name in the class's colour.
  A hero swapped into the party leaves its seat and the one swapped out takes a seat by the next refresh; a
  look bought shows on the figure at once. With an empty bench the fire burns with no one at it.
- **R5. A line says where the party is.** At the scene's top left, in `soft`: "The party is in
  `PlaceText.here(simulation, expedition.depth)`", for example "The party is in Ember Deep 41". It rewords
  when the party moves to another stage or area.
- **R6. A figure can be pointed at and clicked.** Pointing at a benched figure shows a tooltip: the hero's
  class name and level, and "At Camp" (the window's name keeps its capital, as `test_068` asks). Clicking it shows the Heroes tab. Nothing else in the scene answers
  the mouse in this spec, and the scene never takes a click meant for the title bar or the tabs.
- **R7. A still camp costs nothing it does not show.** While the Camp is closed the scene advances no figure
  and no flame and draws nothing. While it is open and nothing changes, the backdrop is not redrawn (it is
  painted once and again only when the scene's size changes); only the figures and the flame move.
- **R8. The Camp no longer has to fit beside the map and the tally.** The rule of spec 059's R8 is changed on
  purpose: the map and the tally still stand side by side clear of each other at their default places in
  both rooms; the Camp is held to R2 alone, and with all three open they may overlap (a click brings one to
  the front), as hero windows may.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_spots.gd
class_name CampSpots
## Where each thing of the camp stands: sprite pixels right of the scene's middle (left is negative), on
## the ground line. A later spec adds its spots here and nowhere else.
const SPOTS: Dictionary[StringName, int] = {
	&"mouth": -176, &"kiln": -120, &"tent_left": -64, &"seat_0": -44, &"seat_1": -24, &"fire": 0,
	&"seat_2": 24, &"seat_3": 44, &"tent_right": 64, &"beacon": 140,
}
static func at(spot: StringName) -> int

# game/ui/windows/camp/camp_scene.gd
class_name CampScene
extends Control
const SCALE: float = 2.0
const CALM: float = 0.6
const LEAST_TALL: float = 120.0
const MOST_TALL: float = 232.0
## A benched hero's figure was clicked.
signal hero_picked(hero_id: int)
## The benched heroes' figures, in seat order.
var figures: Array[CharacterSprite]
func setup(simulation: Simulation, world: World) -> void  # world may be null: no looks then
## Seats the bench as it is now and rewords the party's line; cheap when neither changed.
func refresh() -> void
## Moves the figures and the flame on by delta seconds. The window calls it only while open.
func advance(delta: float) -> void
## Where spot stands in the scene, in its own UI pixels: the feet of what stands there.
func place_of(spot: StringName) -> Vector2
```

`ShopWindow.campsite` keeps its name and becomes the `CampScene`. The numbers in `SPOTS`, `SCALE`, `CALM` and
the two heights are the lane's to tune by eye; the names are fixed.

## Acceptance

`tests/acceptance/test_251_the_living_camp.gd`, extending `MainFixture`, one test a requirement.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_nothing_counted_changes` | A seeded simulation stepped an hour with the Camp open and one stepped with no window open have the same state hash; `git diff --stat origin/dev -- sim data` is empty (named in the pull request) |
| R2 | `test_r2_the_big_window` | Both rooms: content 792 wide; the scene on top, between `LEAST_TALL` and `MOST_TALL`; rows in two columns in shop order and `4` buys the first row of the right column; three rows and the foot show unscrolled on Upgrades; Colony scrolls; the window inside the room at its default place; no label cut or overlapping with the longest texts (as 059's `_fill_longest`). Opened under two cascaded hero windows the scene still shows |
| R3 | `test_r3_a_camp_under_an_open_sky` | The fire, both tents and bedrolls stand at their `CampSpots`; the flame's frame changes within a quarter second; nothing stands at `kiln` or `beacon`; the sky's colour at a seat is lighter than `UiColours.MID` |
| R4 | `test_r4_the_bench_at_the_fire` | With a bench of three: three figures at seats 0 to 2 facing the fire, each of its class's sheet and wearing its hat and colourway; after a swap the seats follow; with no bench, none. A figure advanced 1 s has moved its breath 0.6 s |
| R5 | `test_r5_where_the_party_is` | The line's words at a set area and stage, and again after the stage changes |
| R6 | `test_r6_a_figure_answers` | A click on a figure shows the Heroes tab; its tooltip's words; a click on the sky does nothing and a click on a tab button still works |
| R7 | `test_r7_a_still_camp` | Closed: 60 frames advance no figure (its clock stands) and draw nothing. Open: 60 quiet frames redraw no backdrop |
| R8 | `test_059`'s `test_r8_fits_both_rooms`, reworded | The map and tally clear of each other; the Camp alone held to its own fit |

For Zak's playtest, with a shot of each in the pull request (both rooms, a bench of four and an empty one,
from `game/dev/camp_preview.tscn`): whether the camp reads as a home and not a dungeon room, whether the
black figures read against the sky, whether standing easy at 0.6 pace is calm, and whether 2 UI pixels to a
sprite pixel is big enough (3 would leave buildings no taller than 1.3 heroes on a 1080p screen).

## Out of scope

Upgrades as things in the camp (252). Gathering, pennants, the kiln, the potter, the Beacon. Pets at camp.
A sitting pose. Any change to `CharacterSprite`, `ShopRow`'s layout, the rows' words or prices, the Heroes
or Pets tabs beyond their width. Weather, a day and night cycle, sound. Dragging or placing anything.

## Paths

- `game/ui/windows/camp/` (new), `game/ui/windows/campsite.gd` (removed), `game/ui/windows/shop_window.gd`
- `game/ui/windows/window_book.gd`, `game/ui/ui_root.gd` (the Camp's default place only)
- `game/dev/camp_preview.tscn`, `game/dev/camp_preview.gd` (new: the game with a bench and the Camp open)
- `tests/acceptance/test_251_the_living_camp.gd`
- `tests/acceptance/test_059_shop_map_and_tally_windows.gd` (R8), `tests/acceptance/test_212_the_camp.gd`
  (it names `campsite.draw` and pins the Heroes tab not scrolling)
- `game/ui/windows/area_map_row.gd` (only so a row laid out with no width draws nothing in place of
  dividing by nothing; 059's R8 then opens the windows in the order it did)
- `tests/acceptance/test_037_goals.gd` (its R6 holds the goals clear of the Camp, which R2 lets it cover)
- Any other test that opens the Camp, only where it pins the window's size or place, a tab not scrolling, or
  a row's place across the window, each change named in the pull request: `tests/acceptance/` 017, 022, 052
  (and `resources_052_test_base.gd`), 058, 060, 063, 065, 067, 114, 204, 210, 218, 223, 225, 226, 231, 233,
  234, 236, 237, 241, 243, and `tests/support/shelves.gd`. Run each with `test --only=<name> --jobs=1`.
- `tools/godot/perf_steps.gd`, `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
