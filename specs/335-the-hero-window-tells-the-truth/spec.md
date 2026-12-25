# 335 — The hero window tells the truth

- **Status:** provisional
- **Milestone:** Read back and made plain
- **Depends on:** 060, 200, 214, 232, 233
- **Pull request:** —

## Intent

A read of the windows outside the Camp found the hero window showing things that are not so: a rate of
attack the hero does not fight at, plain looks on a hero who wears a hat, a preview of an ability's
skin at the wrong pace. It also found the Journal sliding under a reader, a benched hero's window
coming back on another hero, and a tab rewording itself for every coin. Each is small; together they
are the difference between a window a player can trust and one they learn to doubt.

## Requirements

- **R1. The attack speed shown is the speed fought at.** The Hero page's attacks a second come from the
  ticks between attacks the fight uses, for every class at any Quickness. A Rogue with 3 points of
  Quickness is shown 3.3 a second today and strikes 3.0; with 15 points, 4.35 shown and 5.0 struck.
  After this the page says what the fight does. The reasons under the number are unchanged.
- **R2. What a hero wears shows from the first frame.** After a load, after the game's sleep has built
  the windows again, and in a benched hero's window made when asked for, the portrait in the window's
  head and the figure on the Hero page wear what the hero wears, without waiting for a change of looks.
- **R3. A skin's preview plays as the fight plays it.** Pointing at an ability's skin on the Looks page
  plays the move at the game's pace, wind-up and recovery, and with the pose that ability has of its
  own where it has one.
- **R4. The Journal holds still under a reader.** With the Journal scrolled away from its top, a new
  entry leaves the lines on screen where they are. At the top, a new entry appears as today.
- **R5. A benched hero's window never comes back on another hero.** After a load or a sleep it shows
  the hero it showed, or stays closed.
- **R6. The Talents tab is reworded when something it shows changes.** Gold moving does not reword it,
  but for the moment the reset's price becomes payable or stops being.

## Interfaces

No command, event or saved field changes. `game/main.gd` is another lane's: if R5 can only be kept by
carrying a value through it, R5 is met by leaving the window closed.

## Acceptance

`tests/acceptance/test_335_the_hero_window_tells_the_truth.gd`, one test for each requirement, each seen
to fail first. R1 compares the page with strikes counted in a staged fight, for the Rogue at 0, 3, 4
and 15 points and one other class. R2 loads a save with a hat and a colourway worn and reads both
pictures on the first frame, then the same after a sleep and for a bench window. R3 compares the
preview's wind-up length and pose with the same ability used in the world. R4 scrolls, writes three
entries and reads the first line on screen. R6 counts rewordings over a fight with the tab open.
Tests of 060 and 232 that pin the old number or pace move with this; the pull request lists them.

## Out of scope

How Quickness is rounded to ticks, which leaves some points doing nothing in a fight: that is balance,
and it is Zak's. Orders' three explanations, the paragon flash's two routes and the talent rules'
forwards (a later spec). The Tally's label lookups.

## Paths

`game/ui/windows/hero_stats_tab.gd`, `game/ui/windows/hero_window.gd`, `game/ui/windows/hero_windows.gd`,
`game/ui/windows/hero_looks_page.gd`, `game/ui/windows/hero_figure.gd`,
`game/ui/windows/hero_abilities_tab.gd`, `game/ui/windows/journal_view.gd`, `game/hud/journal.gd`,
`game/ui/ui_windows.gd`, `tests/`, `docs/`, `specs/335-the-hero-window-tells-the-truth/`

## Open questions

None.
