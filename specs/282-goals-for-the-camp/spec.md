# 282 — The goals know the Camp

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 037, 042, 254, 257, 276, 281
- **Pull request:** [#283](https://github.com/zakpruitt/colony/pull/283)

## Intent

The goals at the top left send the player to guardians, talents and upgrades, and never to the Camp's works.
The tiles under them (276) say what is running, so a player who has built nothing is told nothing. One goal
now names the next thing to build at the Camp, shows how much of its price is held, and opens it at a click.

## Requirements

- **R1. The next thing to build.** At most one goal is about the Camp. It is read from every workshop whose
  area is open and has a next level, and every great work whose material a built workshop makes and has a next
  stage. One the party can pay for comes first, then a workshop not built yet, then the one with the largest
  share of its price held; among equals, the content's own order. With none there is no goal.
- **R2. What it says.** "Build the Kiln" for a workshop's first level, then the thing and the part of it that
  comes next: "Kiln: Woodpile", "The Beacon: Tower". Beside it is its price ("25,000 gold", "120 firebrick").
  While it cannot be paid its bar is the share held; once it can, the row is gold with an arrow, as an
  upgrade's is. Its tip says how to come by the price.
- **R3. Its place.** One that can be paid for comes right after the depth. One that cannot comes last. While the goal
  shows a thing that can be paid for, the tile under the goals that would say "Build" or "Raise" of the same
  thing is not shown; an idle workshop's, which waits for a batch, still is.
- **R4. A click** opens the Camp's Works tab on it, and the tip says so.
- **R5. Done.** Built or raised while it shows, the goal ticks, flashes and is written down as others are
  ("Goal: built the Kiln", "Goal: Kiln, Woodpile", "Goal: The Beacon, Tower").
- **R6. Still frames cost nothing.** Gold coming in reads the goals again only when the share moves by a
  whole hundredth or the price can be paid.
- **R7. The help** says in its Camp line that new areas open works to build, within its five lines.

## Out of scope

Goals for trips, batches, draughts, requests and the trader: the tiles under the goals show those. More than
one Camp goal at once.

## Acceptance

`tests/acceptance/test_282_goals_for_the_camp.gd`, one test for each requirement.

## Paths

`game/hud/goals.gd`, `game/hud/camp_goal.gd`, `game/ui/frame/goal_row.gd`, `game/ui/frame/camp_watch.gd`, `game/ui/windows/help_panel.gd`,
`tests/`, `docs/`, `specs/282-goals-for-the-camp/`
