# 332 — The away report counts as the Camp does

- **Status:** landed, provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 266, 318
- **Pull request:** [#332](https://github.com/zakpruitt/colony/pull/332)

## Intent

Spec 318 gave the Camp one count of what waits for the player (`CampWaits`): a tile is gold, a tab's tag
counts and the Camp's button sums by one rule. The report the player reads on coming back still asks the
works by a rule of its own (`WorksTab.waiting`), which knows an idle workshop and a great work's stage
but not a workshop that can be built. So after a night away with the gold for the Apothecary, the Works
tab shows its tag and the report says nothing of it. This spec makes the report tell every work the tab
counts, by the tab's rule.

## Requirements

- **R1. The report tells what the tab counts.** As a replay ends, the works the report names as waiting
  are exactly those `CampWaits.work_waits` is true for: a workshop that can be built, a workshop
  standing idle that could take a batch, a draught that can be poured, a great work whose next stage can
  be paid for. Its rows for the three it tells today read as they do today, in today's order.
- **R2. A workshop that can be built has its row.** `The apothecary can be built.`, with the name the
  idle row uses, placed before the idle rows; a click on it opens that workshop on the Works tab, as a
  click on an idle row does.
- **R3. One rule.** `WorksTab.waiting` is gone; nothing in `game/` decides what waits at a work but
  `CampWaits.work_waits`.
- **R4. A comment that is true.** In `RosterTab._tip_cards` the comment over the swap button's tip says
  "the first one attached under the mouse answers"; that holds only for the way a test points at a
  control. It says what holds in play, or goes.

## Interfaces

`AwayReport` gains what R2 needs beside `idle_workshops`; the fields it has keep their names and
meaning. `CampWaits.work_waits(simulation, id)` is unchanged.

## Acceptance

`tests/acceptance/test_332_the_away_report_counts_as_the_camp_does.gd`: R1 over a replay that ends with
each of the four kinds waiting, and with none: the ids the report names are those the Works tab's tag
counts in a window opened on the same simulation. R2: the row's words, its place, and where its click
leads. R3 is a `harness` text rule or a plain search in the test's own comment for the lead, whichever
the lane finds is already the custom; no new kind of check. Tests of 266 and 276 that call
`WorksTab.waiting` move with this.

## Out of scope

What the report says of anything but the works. The words of today's rows. What `CampWaits` counts.
`board_tab.gd` and the trader's tab.

## Paths

`game/save/away_replay.gd`, `game/save/away_report.gd`, `game/hud/away_story.gd`,
`game/ui/windows/works_tab.gd`, `game/ui/windows/roster_tab.gd` (the one comment), `tests/`, `docs/`,
`specs/332-the-away-report-counts-as-the-camp-does/`

## Open questions

None.
