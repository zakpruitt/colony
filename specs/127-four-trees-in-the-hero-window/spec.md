# 127 — The four trees in the hero window

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 126
- **Pull request:** [#128](https://github.com/zakpruitt/colony/pull/128)

## Intent

A hero of a class with four abilities (spec 126) can take nodes, but the hero window's Talents tab draws
three paths and knows nothing of them. This spec gives such a hero its own tab: four columns, one an
ability, each with its five augments under it, so the player sees what each ability can become and
spends a point with two clicks. A hero of a class with paths keeps the tab it has. No class in the game
has four abilities yet, so the first to move over is the first the player sees it for.

## Requirements

For a hero whose class lists abilities, in place of the Talents tab's three panels:

- **R1.** Four columns side by side, in the class's order. At the head of each: the ability's picture
  (`UiIcon`'s, by the ability's id; a plain frame with the class's colour if there is none), its name,
  and under the name one line: "Known" for the first ability and any taken, "Learn: 1 point" for one
  not yet taken.
- **R2.** Under each head its five augments, one a row: a small mark and the augment's name. An augment
  that needs another stands directly under it, indented one step, joined to it by a line, so the tree
  reads top to bottom. Rows keep the order of the ability's `augments` otherwise.
- **R3.** Every node (three heads and twenty rows; the first head is never one) shows one of four states,
  by more than colour: **taken** (lit, a tick), **open** (bright frame, pulsing while the hero has a
  point), **closed** (dim, a lock: its ability is not known or its needed augment is not taken),
  and open without a point (bright frame, no pulse).
- **R4.** Clicking an open node while the hero has a point asks "Learn <name>?" with Learn and Not yet,
  as the Talents tab asks today. Learn sends `Simulation.take_talent(hero_id, node_id)`; the node shows
  taken on the next refresh. Clicking a closed or taken node, or any node with no point, asks nothing.
- **R5.** Hovering a node shows a card: its name, its description, and for a closed node what it needs
  ("Needs <ability name>" or "Needs <augment name>").
- **R6.** The top row and what is under the trees are the Talents tab's own: the points left, the Reset
  button with its price and its reason when it cannot be used, and the three paragon cells, which fill
  once all 23 nodes are taken. The window's title line names the class alone (no path name).
- **R7.** It fits. In the UI's smallest room (960x540) and at 1280x720 every name is whole (none cut,
  none over its neighbour) for a class whose ability and augment names are up to 16 characters, and the
  window is no taller than the Talents tab makes it today.
- **R8.** A hero of a class with paths has the Talents tab exactly as today: `test_055`, `test_060`,
  `test_064` and `test_111` pass unedited.

## Interfaces

```gdscript
# game/ui/windows/hero_abilities_tab.gd
class_name HeroAbilitiesTab
extends Control
func _init(simulation: Simulation, hero_id: int, width: float, tip: UiTip) -> void
func refresh(delta: float) -> void
func base_height() -> float
func press_node(node_id: StringName) -> void
func confirm() -> void
func cancel() -> void
func node(node_id: StringName) -> AbilityNode

# game/ui/windows/ability_node.gd
class_name AbilityNode
extends Control
enum State { TAKEN, OPEN, OPEN_NO_POINT, CLOSED }
func state() -> State
func is_pulsing() -> bool
```

`HeroWindow` builds one tab or the other from `hero.def().abilities.is_empty()`; what the two share
(the top row, the paragon cells, the ask) is moved into a piece both use, not copied. The colours are
today's UI colours (`UiTheme`, `Palette`): the Deepglow windows are a later lane.

## Acceptance

In `tests/acceptance/test_127_four_trees_in_the_hero_window.gd`, with the made-up class of spec 126's
test put on the shared fixture (`tests/support/`), not copied.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_four_columns_with_their_heads` | Four heads left to right in class order, the first "Known", the others "Learn: 1 point" |
| R2 | `test_r2_augments_stand_under_what_they_need` | A needed augment's row is directly above its dependant, the dependant further right, a join between them; the others in the ability's order |
| R3 | `test_r3_each_node_shows_its_state` | Level 1: nothing pulses. Level 2: open nodes pulse, the augments of unknown abilities and those with an untaken need are closed. After taking: taken, and its dependant open |
| R4 | `test_r4_two_clicks_take_a_node` | A real click on an open node, then on Learn: `TALENT_TAKEN` with that node; a click on a closed node asks nothing; Not yet takes nothing |
| R5 | `test_r5_a_card_says_what_a_node_is_and_needs` | The hover card of an open, a closed-by-ability and a closed-by-augment node |
| R6 | `test_r6_points_reset_and_paragon` | The points label counts down; Reset gives the nodes back for its price; with 23 taken at level 25 a paragon cell takes a point |
| R7 | `test_r7_it_fits_both_rooms` | At both rooms: no label wider than its column, no two rows overlap, the window's height no more than a path hero's |
| R8 | none | The four named tests, unedited, in the check |

For Zak's playtest: shots of the tab at both rooms from a throwaway scene with the made-up class
(the lane looks at them and says what it saw); whether a column reads as a tree.

## Out of scope

- Pictures for augments, and new pictures for abilities: each class's lane brings its four.
- A showcase moment, the help panel's words, the wiki: the first class's lane, when there is a hero to
  show it with.
- The journal's, goals' and frame tip's words.
- Deepglow colours in the window.
- Removing `HeroTalentsTab` or anything it uses.

## Paths

- `game/ui/windows/hero_abilities_tab.gd`, `game/ui/windows/ability_node.gd`, a shared piece under
  `game/ui/windows/` for the top row and paragon, and their `.uid` files
- `game/ui/windows/hero_talents_tab.gd`, `game/ui/windows/hero_window.gd`, `game/ui/windows/hero_windows.gd`
- `tests/acceptance/test_127_four_trees_in_the_hero_window.gd`, and its `.uid`
- `tests/acceptance/test_126_a_hero_with_four_abilities.gd` (only to take its class from the fixture)
- `tests/support/` (the fixture for the made-up class)
- `sim/party/ability_tree.gd` and its unit test (only read-only static questions the tab would otherwise
  answer itself: a node's id, whether an ability is known, what closes a node), so no rule is copied into `game/`
- `docs/architecture.md`

## Open questions

None.
