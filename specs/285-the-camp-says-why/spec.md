# 285 — The Camp says why

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 212, 225, 256, 259, 284
- **Pull request:** [#286](https://github.com/zakpruitt/colony/pull/286)

## Intent

Zak, on the Camp: "keep refining make it clean and intuitive to use", and yes to a new name for the Colony
tab. Four things still stop a player: two tabs of upgrades, one named as the game and as the camp's top rank
are; a row that cannot be paid for says what is missing in the place of what it does, so nobody can see what
they are saving for; the Camp button counts things no tab then points to; and a workshop tells its queue
three times over.

## Requirements

- **R1. Buildings.** The second tab is "Buildings". Nothing on screen calls the shelf "Colony": its rows'
  cards say "Building, rank 3 of 10", the first tab's "Upgrade, rank 3 of 10".
- **R2. A row says what it does.** A row that waits only for gold keeps saying what the upgrade gives, now and
  next. Its price button shows how much of the gold is held, as a thin bar at its foot that never reads
  full, and its card says how much is missing. A row short of a resource still says which and where from. A
  workshop's next level has the same bar.
- **R3. The tabs account for the button.** What the Camp button counts is what the tabs count together: the
  upgrades and buildings that can be paid for, the heroes back or ready to join, the pets newly found, the works,
  the board and the trader. The tab that is showing carries no tag: what waits there is lit on it.
- **R4. A workshop says its queue once.** The line says what the batch in hand does and when it is done, and
  the slots show the queue; the count and "1 more waiting" are gone from the panel. The heading reads
  "level 3 of 4", as a great work's reads "stage 2 of 4". A great work whose stage can be paid for says nothing
  under its track: its button does.

## Out of scope

Fewer tabs. The simulation's names (`UpgradeDef.Shelf.COLONY`, the headless run's keys) and any number.

## Acceptance

`tests/acceptance/test_285_the_camp_says_why.gd`, one test for each requirement. Tests of 052, 114, 179, 212, 225, 241, 251,
256, 258, 259, 266, 270, 273, 276 and 277 that pin what this changes are moved with it.

## Paths

`game/ui/windows/`, `tests/`, `docs/`, `specs/285-the-camp-says-why/`
