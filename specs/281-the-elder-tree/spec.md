# 281 — The Elder Tree

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 257, 258, 266, 270, 276, 279
- **Pull request:** [#282](https://github.com/zakpruitt/colony/pull/282)

## Intent

The Beacon gives firebrick something large to go to; tonics only have draughts, and once every upgrade is
bought the lucky one has nothing left to buy. The colony's second great work is a tree, watered with tonics:
it grows at the camp where the player sees it, and the labyrinth shows it, as the Beacon does. A tonic is
now a choice: pour it for the party tonight, or give it to the tree for good. Like the Beacon it is a thing
to see and changes no number of the fight, the gold or the XP.

## Requirements

- **R1. The tree is data.** `data/great_works/elder_tree.tres`, "The Elder Tree", paid in tonics:

  | Stage | Name | Tonics | Seen |
  |---|---|---|---|
  | 1 | Seedling | 12 | "It takes root at camp. A leaf drifts by the party now and then." |
  | 2 | Young tree | 30 | "It stands taller than a hero. More leaves find their way down." |
  | 3 | Full crown | 80 | "Its crown shades the camp. Fireflies gather under it." |
  | 4 | In blossom | 200 | "Petals fall over the camp, and all through the labyrinth." |

  Raising, saving and the state hash are 257's, unchanged. With it unraised a run is what it was.
- **R2. The trader knows.** He still offers tonics once the tree is finished, as draughts are poured from
  them; firebrick stays off his list once the Beacon is. Either great work's first stage draws him, and the
  Trader tab says so while nobody is coming.
- **R3. At the camp.** Right of the notice board: nothing while no apothecary is built, then a plot, then the
  tree at its stage, each stage drawn, larger than the one before. From stage 3 fireflies wander under the
  crown, and at stage 4 petals fall from it. Its box's tip says the stage and what the next costs, a click
  opens the Works tab on it, a bar at its foot is the tonics held against the next stage, and a stage raised
  while the Camp is open swells and is announced with its picture, all as the Beacon's.
  Slid along, the scene hides the line saying where the party is, which would cross the Beacon's lamp.
- **R4. On the Works tab.** Its panel is the Beacon's, with its own pictures: a column a stage, the next one's
  button gold when the store can pay. It is in the row once the apothecary is built, and what can be raised
  counts on the Camp button as the Beacon does.
- **R5. In the labyrinth.** Leaves (stages 1 to 3), then petals (stage 4) drift down past the party, more at
  each stage: 1, 3, 6, then 14 in the air at once. They are under the darkness, lit as the party is and
  lost in the black, and one the party walks past stays behind it.
- **R6. Still frames cost nothing.** A frame of the open Camp where nothing changed words nothing; a drift
  makes no node after it is set up; a closed Camp moves nothing.
- **R7. The run waters it.** Under `--works` the headless player sets half of every tonic aside for the next
  stage and pours draughts from the rest; `--no-tree` leaves it out. The summary gains `tree_stages` and
  `tree_tonics`. `docs/balance.md`: the four stages' hours on three seeds, aimed at 10 to 30, 45 to 90, 100
  to 180 and 200 to 300, no milestone of 274's moved by more than 5 %, and how much less a draught runs.

## Out of scope

A strip or watch tile for the tree (the strip has no room for a seventh). A number the tree changes. A third
great work. Sounds of its own (it uses the Beacon's).

## Acceptance

`tests/acceptance/test_281_the_elder_tree.gd`, one test for each of R1 to R6;
`tools/tests/godot/test_274_the_round_in_a_run.py` holds R7's ledger: tonics in, less poured, traded and
given to the tree, are held.

## Paths

- `data/great_works/elder_tree.tres`, `sim/party/trader.gd`
- `game/ui/windows/camp/`, `game/ui/windows/works/great_work_panel.gd`, `game/ui/windows/shop_window.gd`
- `game/ambience/`, `game/world/world.gd`
- `assets/sprites/props/camp_tree.px`, `assets/palette/` (the Deepglow list, if a colour is missing)
- `tools/godot/`, `tools/dev.py`, `tests/`, `tools/tests/`, `docs/`

## Open questions

For Zak: whether a tree is right for the colony, and whether it should give the party something.
