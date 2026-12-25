# 322 — Goals and news, trimmed

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 037, 042, 293, 305, 312, 315, 317
- **Pull request:** [#322](https://github.com/zakpruitt/colony/pull/322)

## Intent

The goals list shows three goals. Since spec 317 two of them are nearly always about skills: five skills and
four heroes mean one skill is always missing, and a rank is always next. Goals a player can act on at once
(train a hero, buy an upgrade) are pushed off the list. This spec gives the list back, and trims what the
journal and the away report say twice or say with nothing in it.

## Requirements

- **R1. Skill goals come last.** The goal for a skill's next rank and the goal for a skill nobody carries
  stand after every goal the list had before spec 317, in that order. With a hero to train and an upgrade
  to buy, both of those show and neither skill goal does.
- **R2. "Nobody carries" asks only what can be answered.** That goal shows only while two or more of the
  four going down have learned the same skill, so one of them could change without opening a new gap. With four
  different skills carried it never shows, however many quests were passed. A click on it opens one of
  the heroes who share a skill: the one whose class's natural skill is the missing one if that hero is
  among them, else the first of them. Its other rules stand (the count of quests passed that starts it,
  and its going when the skill is carried).
- **R3. A celebration rebuilds nothing.** While a finished goal celebrates, the goals are built and worded
  again only on a frame where something they read has changed or the celebration ends, as on any other
  frame.
- **R4. A rank is told once.** A skill's new rank reads the same in the journal, the goal and the away
  report (`Lockpicker reached Apprentice`), and reaching it adds one line to the journal, not two.
- **R5. No empty rows in the report.** The away report has a level row only for a hero that gained a level,
  and a wipes row only when the party was wiped.
- **R6. Comments over their own functions.** The doc comments over `_book` in `journal_view.gd`, `_inspect`
  in `hero_window.gd` and `_portrait` in `hero_frame_view.gd` describe the function after each; each moves
  to its own. Nothing the game does changes by this.

## Interfaces

None that other work relies on.

## Acceptance

`tests/acceptance/test_322_goals_and_news_trimmed.gd`, one test for each of R1 to R5. R2 has its failure
case: two heroes on one skill with quests passed shows the goal, four skills apart does not. R3 counts
builds over a celebration. Tests of 317 that pin the old order or the old rule move with this; the pull
request lists them. R6 is read in the diff.

## Out of scope

New goals. How many goals show. The goals' state over a sleep. The defeat note (spec 321 is changing it).
`game/hud/hud.gd`. `sim/`.

## Paths

`game/hud/goals.gd`, `game/hud/skill_goals.gd`, `game/hud/journal.gd`, `game/hud/away_story.gd`,
`game/hud/away_line.gd`, `game/ui/frame/goals_view.gd`, `game/ui/frame/goal_row.gd`,
`game/ui/windows/journal_view.gd`, `game/ui/windows/hero_window.gd`, `game/ui/frame/hero_frame_view.gd`,
`tests/`, `docs/`, `specs/322-goals-and-news-trimmed/`

## Open questions

None.
