# 278 — The Camp watch

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 037, 061, 062, 276
- **Pull request:** [#276](https://github.com/zakpruitt/colony/pull/276)

## Intent

The camp works while the party fights, and the main screen said nothing of it but a count on a button. A small
plate under the goals shows what the Camp has running, with the bars of the Camp's own strip, so a batch or a
trip is watched without opening a window. View only.

## Requirements

- **R1. What runs is on the main screen.** Under the goals' plate, as wide as it, two tiles to a row: the kiln and
  the apothecary while a batch is in hand, Gathering while a hero is out, each with its time left and its bar. What
  does not run or wait has no tile; with none there is no plate. The draught keeps its own mark on the place plate.
- **R2. What waits is gold.** A workshop that could be fed or built, a hero back, a request done and a Beacon stage
  that can be raised show a gold tile, by the same rules as the strip.
- **R3. A click goes there.** It opens the Camp where the strip's tile would.
- **R4. It makes way.** It is hidden while the Camp is open and with the goals (`G`).
- **R5. Still.** It looks four times a second at most, not at all while hidden, and a frame in which nothing
  changed words and draws nothing.

## Interfaces

`CampReadings` words a `CampTile` for both `CampStrip` and `CampWatch`. `Hud.camp_watch` is the plate.

## Acceptance

`tests/acceptance/test_278_the_camp_watch.gd`, one test a requirement.

## Out of scope

`sim/`, `data/`, the save, the Camp window, a key of its own, choosing what it shows.

## Paths

- `game/ui/frame/camp_watch.gd`, `game/ui/windows/camp/camp_readings.gd`, `game/ui/windows/camp/camp_strip.gd`,
  `game/hud/hud.gd`
- `tests/acceptance/test_278_the_camp_watch.gd`
- `docs/wiki/camp.html`, `docs/architecture.md`, `specs/`
