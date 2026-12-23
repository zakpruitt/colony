# 288 — The camp's rank counts

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 276, 281, 287
- **Pull request:** [#289](https://github.com/zakpruitt/colony/pull/289)

## Intent

The Camp has a rank and a bar to the next, and they give nothing. Asked whether they should, Zak left it to
the lead: "whatever you think is best". The bar already has the player working towards a rank, so reaching one
gives the whole colony a little.

## Requirements

- **R1. Each rank helps.** Each rank past the first gives every hero 2% more XP, benched ones by their share as
  ever: nothing at Campfire, 14% at the last. It is a factor of its own, so what Deep Lore and a draught say
  they give stays true.
- **R2. It follows the camp.** What is built counts within ten seconds of game time, and from the first moment
  of a loaded save. No save holds it.
- **R3. It says so.** The plate says what the rank gives, and its tooltip its place among the ranks, what it
  gives, and how much more has to stand for the next and what that gives.
- **R4. It moves no milestone far.** Over the first 100 hours, on the mean of three seeds, each milestone of
  `docs/balance.md` comes no more than 10% sooner.

## Out of scope

The Elder Tree. What counts towards a rank, and where the ranks stand. A banner for a rank reached.

## Acceptance

`tests/acceptance/test_288_the_camps_rank_counts.gd`, a test each for R1 to R3; R4 is measured, in
`docs/balance.md`.

## Paths

`sim/party/`, `sim/simulation.gd`, `game/ui/windows/camp/`, `tests/`, `docs/`, `specs/288-the-camps-rank-counts/`
