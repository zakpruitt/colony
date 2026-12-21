# 256 — The Works tab

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 251, 255
- **Pull request:** —

## Intent

The player can build the kiln, queue batches, raise its levels and see what it has made, on a fifth tab of
the Camp window. Spec 255 holds the rules; this tab shows them and asks for them. The kiln in the camp scene
is spec 261's.

## Requirements

- **R1. A fifth tab, Works.** The Camp's tabs are Upgrades, Colony, Heroes, Pets, Works, in that order;
  `Q` and `E` go round all five, and the tab takes the room the others take and scrolls past it. Its tip:
  "Workshops that turn what the areas give into something new."
- **R2. Before the kiln can be built.** While the kiln's area (`WorkshopDef.opened_by`) is not open, the tab
  shows the kiln's name in `faint` and one line in `soft`: "Opens with Ember Deep" (the area's name).
- **R3. The kiln's panel.** Once it can be built, in two columns as the upgrade rows lie (each
  `ShopRow.WIDTH` wide, 12 between): at the left the heading, recipe, state, queue button, its reason and the
  foot; at the right the level rows. In the small room every part shows with no scrolling. The parts are:
  - a heading: "Kiln" and, once built, its level's name at the right ("Woodpile");
  - the recipe on one line, with the resources' icons: "400 clay + 150 embers" then an arrow, "10 firebrick"
    and the time a batch takes now in real time ("2:00" or "1:30", `UiFormat.hours_minutes`). Each resource
    amount is `bone` while the party holds it and `soft` with "(have 120)" in `faint` while it does not;
  - the state, one line: "Not built"; "Idle" in `gold` (it wants a batch); "Firing a batch, done in 0:48"
    and, with batches waiting, ", 1 more waiting"; and at its right the batches held against what the level
    holds, "1 / 2";
  - a `Queue a batch` button, offering while `Works.can_queue`, off otherwise with the reason under it in
    `soft`: "The kiln is full", "Needs 280 more clay", "Needs 30 more embers" or "Build the kiln first";
  - the four levels, one row each: its name, what it gives in `soft` ("Holds 2 batches", "A batch takes
    1:30", "Holds 4 batches"; the first: "Fires one batch at a time"), and at the right a tick for a level
    built, a price button (the coin and the gold) for the next one, offering while it can be paid, and
    nothing for those after it;
  - a foot: "In store: 30 firebrick" and "Batches fired: 12".
- **R4. Asking.** `Queue a batch` asks `Works.queue`; a level's price button asks `Works.build`. A press
  while the button is off, and a second press in one tick, ask nothing.
- **R5. Heard.** `BATCH_FIRED` heard fresh with the tab showing flashes the store's number (as a row's pips
  glint); `WORKSHOP_BUILT` heard fresh rolls the heading's level name. Stale events move nothing.
- **R6. Cheap.** The tab rewords only what changed (the countdown once a real minute), and nothing while the
  Camp is closed or another tab shows.

## Interfaces

```gdscript
# game/ui/windows/works_tab.gd
class_name WorksTab
extends VBoxContainer
const QUEUE: String = "Queue a batch"
var heading: Label
var level_label: Label
var recipe_labels: Array[Label]
var time_label: Label
var state_label: Label
var held_label: Label
var queue_button: UiButton
var reason_label: Label
var level_rows: Array[Control]
var level_buttons: Array[PriceButton]   # null where a level has none
var store_label: Label
var fired_label: Label
func setup(simulation: Simulation, world: World, width: float) -> void
func add_tips(tips: UiTip) -> void
func refresh() -> void
func fit_width(width: float) -> void

# game/ui/windows/shop_window.gd
enum Page { UPGRADES, COLONY, HEROES, PETS, WORKS }
var works: WorksTab
var works_scroll: ScrollContainer
```

## Acceptance

`tests/acceptance/test_256_the_works_tab.gd`, extending `MainFixture`, one test a requirement: R1 the five
tabs and `Q`/`E` round them in both rooms, nothing cut; R2 the closed panel's two lines; R3 every line's
words and colours in each state (not built, idle, firing, firing with one waiting, full, short of each
resource, each level built); R4 a queue and a build reach the simulation, an off button and a double press
do not; R5 the flash and the roll, and neither for a stale event; R6 30 real seconds of firing reword
nothing, and nothing is worded on another tab or closed.

For Zak's playtest: whether the panel says what to do next at a glance, and whether "Idle" pulls the eye.

## Out of scope

The kiln and potter in the camp scene (261). The Beacon's rows (258). The Camp button's count (259). A key
for queueing. Taking a batch back. Any change to `sim/` or `data/`.

## Paths

- `game/ui/windows/works_tab.gd` (new), `game/ui/windows/shop_window.gd`
- `tests/acceptance/test_256_the_works_tab.gd`
- Tests that count the Camp's tabs or go round them, only there, each named in the pull request:
  `tests/acceptance/` 059, 114, 212, 225, 241, 251; and `test_198`'s `ORDER`, if the tab is a listener of the world's, one line
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
