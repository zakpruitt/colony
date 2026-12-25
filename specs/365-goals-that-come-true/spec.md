# 365 — Goals that come true

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 322, 342, 357
- **Pull request:** [#364](https://github.com/zakpruitt/colony/pull/364)

## Intent

The goals at the top left are what a new player reads to learn what the party is doing. In a
first hour four of them mislead. After a defeat the guardian's goal reads `Out of time, 51% left.
Trying again in 6:40, or a level sooner`: it no longer names the guardian, and "51% left" could be
time. Under it `Reach Mossy Hollow 6 … in 0:46` counts down while the party keeps away from that
guardian for another three minutes; at zero nothing happens and the goal vanishes. Having beaten
the Slime King, the player reads `Beat the Slime King` again, for stage 10, and the win looks
uncounted. And `Visit The Claypits` opens the Map when clicked but looks like plain text, where
every other goal to act on ends in gold words and a `>`.

## Requirements

- **R1. A guardian's goal keeps its name.** While the party keeps away from a guardian that beat
  it, the goal reads `Slime King: next try in 6:40, or at level 7`, with the guardian's name, the
  time as today and the level that would end the wait. The note in the middle of the screen still
  says how the fight was lost.
- **R2. No countdown that will not come true.** While the party keeps away from the guardian of
  the stage it is on, the goal to reach the next stage shows no time and reads `Reach Mossy Hollow
  6 … after the Slime King`.
- **R3. A guardian met again is told apart.** A goal for a guardian that is not its area's first
  names its stage: `Beat the Slime King on stage 10`.
- **R4. A goal that opens the Map says so.** `Visit The Claypits` ends in gold `Map >`, as a goal
  that opens the Camp or a hero's window ends in its own words.
- **R5. The wiki agrees** where it quotes these goals.
- **R6. Nothing else moves.** Which goals show, their order and what a click does are today's. The
  tests of 037, 049, 062, 206, 303, 322 and 342 pass, changed only where they pin a word this spec
  changes; the pull request lists each. `python tools/dev.py perf --seconds=60` is run twice
  before and after and the `goals` step is no dearer.

## Interfaces

`GuardianWariness.ends_at_level() -> int`: the lowest level of the party that ends the wait, one
over its lowest at the loss; `check` asks it too, so the rule is written once. The goal reads it
and no private field. A read alone: no rule and no state hash changes, so no saved hash is recorded
again.

## Acceptance

`tests/acceptance/test_365_goals_that_come_true.gd`, each seen to fail first: R1 the goal's words
after a guardian wins by time and by a wipe; R2 the reach goal while the party keeps away and once
it does not; R3 the goal for an area's first guardian and its second; R4 the goal's gold words and
that a click still opens the Map. Screenshots of the goals after a first defeat and with an area
newly opened, at 960x540 and 1280x720, go in the worktree's `.shots/` and the pull request names
them (saves of a first hour are in `C:/Users/pruit/Desktop/dev/colony/.shots/review_first_hour/`).

## Out of scope

How long the party keeps away. The `Hold here` button. The defeat told in five places. The words
`Safe` and `Stable`.

## Paths

`game/hud/goals.gd`, `game/hud/area_news.gd`, `game/ui/frame/goal_row.gd`,
`sim/expedition/guardian_wariness.gd` (the read in Interfaces only), `tests/`, `docs/`,
`specs/365-goals-that-come-true/`

## Open questions

None.
