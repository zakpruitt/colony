# 284 — The Camp, tidied

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 114, 251, 266, 273, 276, 278, 281, 283
- **Pull request:** [#285](https://github.com/zakpruitt/colony/pull/285)

## Intent

Zak, on the Camp as it stands: "keep refining make it clean and intuitive to use". Nothing new here. The same
time is told in three places at once, the row of works is in another order than the strip above it, nothing
ties a tile to the panel it opens, the great works' tile speaks of the Beacon while the Elder Tree is what
could be built, and a few words mislead. Each thing should be said once, in one order, in the plainest word.

## Requirements

- **R1. One order.** The Works tab's row stands in the strip's order: Kiln, Apothecary, Draughts, the Beacon,
  the Elder Tree. The tab still opens first on the workshop whose area opens first. A gold tag on the row is
  whole: nothing cuts its top off.
- **R2. The strip says where you are.** The tile of what the tab shows is lit: a work's tile on its panel,
  Gathering on the Heroes tab, Board on the Board tab, none on the others.
- **R3. One tile for the great works.** It names and measures the one that matters now: the first whose next
  stage can be paid for, else the first seen and not finished; "Done" once every one seen is. It is called
  "Beacon" or "Tree", its tooltip says which it is, and a click opens that work, in the Camp and on the main
  screen. It is there from the first great work seen, whichever that is.
- **R4. The scene shows, the strip tells.** The bars in the scene keep their place and lose the words under
  them, and the sentence saying where the party is goes: the top left of the screen says it always.
- **R5. Plain words.** The button that gives up a request says "Skip", not "Take down", which on a card that asks
  for monsters slain reads as a fight. On the Heroes tab the classes that could be recruited stand under
  "Ready to join", and once every class has joined the section is gone.
- **R6. Easier to read and hit.** A gold tag stays readable in the dim half of its pulse, and a pet's button stands
  at the middle of its row.

## Out of scope

The Upgrades and Colony tabs. Fewer tabs. Any number of the game.

## Acceptance

`tests/acceptance/test_284_the_camp_tidied.gd`, one test for each requirement. Tests of 114, 177, 212, 251, 265, 266,
270, 273, 276, 277, 280 and 281 that pin what this changes are moved with it.

## Paths

`game/ui/windows/`, `game/ui/frame/camp_watch.gd`, `game/ui/frame/frame_piece.gd`, `game/ui/ui_badge.gd`, `tests/`,
`docs/`, `specs/284-the-camp-tidied/`
