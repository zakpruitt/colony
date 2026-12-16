# 245 — Pets worth taking

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Finds
- **Depends on:** 239, 241
- **Pull request:** [#244](https://github.com/zakpruitt/colony/pull/244)

## Intent

Zak: pets are "more of a cosmetic than a huge gain but could make them a bit more powerful". Each one's
help is about doubled, so it is seen to matter in a fight, and no pet becomes one a player must take.

## Requirements

- **R1. Twice the help.** In `data/pets/`: Gloop's slow is 1.5 (was 1.25), Wick's heal 8% of maximum
  health (4%), Singe's burn 0.6 of the heroes' mean damage a second (0.25). Drops and timing stay.
- **R2. Still flavour.** Over ten real hours on seeds 1 to 3, each pet's gold gained is within 5% of
  none's; the table is in `docs/balance.md`.
- **R3. What is said is true.** The Pets tab reads its numbers from the data; the wiki gives the new ones.

## Interfaces

None.

## Acceptance

`test_239` R2 holds the three numbers as played in a fight; `test_241` R2 the tab's words. R2 is the
measured table.

## Out of scope

Pet levels, new pets, drop rates.

## Paths

- `data/pets/`, `game/ui/windows/pet_row.gd` (a comment's example), `tests/acceptance/test_239_pets_in_the_simulation.gd`,
  `tests/acceptance/test_241_pets_at_camp.gd`, `docs/balance.md`, `docs/wiki/monsters.html`

## Open questions

None.
