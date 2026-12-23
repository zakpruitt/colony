# 287 — Requests and the trader

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 273, 280, 283, 284, 285, 286
- **Pull request:** [#288](https://github.com/zakpruitt/colony/pull/288)

## Intent

Zak said yes to making the Board and Trader tabs one. Seven tabs is a lot to look through, and these two hold
three cards each with half the tab empty under them. The trader's is empty most of the time, as he is mostly
away. Together they are one place for what the camp is asked for, seen at once.

## Requirements

- **R1. Six tabs.** The sixth and last is "Requests": the board's three requests, and under a hairline the trader.
  What waits on either is counted on its tag. The notice board, the trader and their tiles, in the camp and on the main
  screen, open it; the strip's Board tile is lit on it.
- **R2. Seen at once.** With three requests posted and the trader here, all six cards show whole with nothing to
  scroll, at the smallest room too. So do the two cards that say what is to come, before either has.
- **R3. An offer reads as a recipe.** "28 embers > 7 old bones", each with its icon, and under it what the
  colony holds of what he wants, and the button. The button's tip says how much is held of what he gives.
- **R4. A request is as tall as its words.** Its button stands beside what it pays.
- **R5. Still frames cost nothing.** A still frame words nothing of this.

## Out of scope

The strip's Board tile and its name. What is asked for or offered. Any number of the game.

## Acceptance

`tests/acceptance/test_287_requests_and_the_trader.gd`, one test for each requirement. Tests of 114, 225, 256, 273,
276, 277, 280, 283, 284 and 285 that pin what this changes are moved with it.

## Paths

`game/ui/windows/`, `game/dev/`, `tests/`, `docs/`, `specs/287-requests-and-the-trader/`, `specs/README.md`
