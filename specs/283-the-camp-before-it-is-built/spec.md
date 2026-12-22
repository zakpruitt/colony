# 283 — The Camp before it is built

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 254, 256, 273, 276, 280, 282
- **Pull request:** [#284](https://github.com/zakpruitt/colony/pull/284)

## Intent

A new player opens the Camp to six dim tiles that say "Locked", a button that does nothing, a Board and a
Trader tab with one line in an empty pane, and a Works tab that names the kiln and never says what a kiln is
for. The rounds before this one were made for a full camp. The first look should be a small camp with room to
grow, and each thing still to come should say what it will do.

## Requirements

- **R1. The strip grows with the camp.** A tile of the strip (276) shows once its thing can be used or built;
  one that is locked is not there, and Gathering comes with the first hero at camp. The tiles keep the width they have when all
  six stand and close up to the left. The round's button comes with Gathering or the board, whichever is
  first. With none of these the strip takes no room at all: the tab has it,
  and the window reaches down to the button bar as ever. Gathering says "4 idle" of heroes at camp, short
  enough to stand clear of its name.
- **R2. A closed work says what it is.** Before its area opens, a workshop's panel shows, with its name and
  "Opens with …", the workshop's picture and what it does, worded from its data: "Fires clay and embers into
  firebrick.", "Brews glowcaps and old bones into tonics."
- **R3. So does the shut board**: its picture, "The notice board" and "Three requests at a time from the colony,
  paid in gold and in what the works make.", over the line that says what opens it.
- **R4. So does the trader's tab** before anyone comes: his picture, "The trader" and "He gives what the colony is
  short of for what it has too much of, three offers a visit.", over the line that says what draws him.
- **R5. Still frames cost nothing.** A still frame words, lays out and draws nothing of these.

## Out of scope

The Upgrades, Colony, Heroes and Pets tabs. Hiding a tab. The scene's own empty plots.

## Acceptance

`tests/acceptance/test_283_the_camp_before_it_is_built.gd`, one test for each requirement.

## Paths

`game/ui/windows/camp/camp_strip.gd`, `game/ui/windows/camp/camp_tile.gd`, `game/ui/windows/works/`,
`game/ui/windows/board_tab.gd`, `game/ui/windows/trader/trader_tab.gd`, `tests/`, `docs/`,
`specs/283-the-camp-before-it-is-built/`
