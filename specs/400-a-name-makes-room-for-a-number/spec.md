# 400 — A name makes room for a number

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 394, 399
- **Pull request:** [#399](https://github.com/zakpruitt/colony/pull/399)

## Intent

The name of a move stands over its fighter for 1.2 seconds, and the numbers of the blows fly past it. Spec 296 allows a
name to lie over a number in a third of a crowded fight's frames. The new game's four use more moves than the old: 35%
where it was 22%, and 389 left the test on the old party for that reason. With this spec a name that has been read goes
when a number needs its place, and the rule holds for every party of four roles.

## Requirements

- **R1. A name gives way once it is read.** A name that has shown for 0.6 seconds and lies over a damage or heal number
  goes at once, the way a name always goes (its last blinks). A younger one stays, and so does one that lies over
  nothing, for the 1.2 seconds it has today. Where names start, how they rise and how they part do not change, and no
  blow loses its number for it.
- **R2. Every party's fight can be read.** Counted as `test_296` counts, a name lies over a number in at most three
  frames of ten, for a new game's four and for every other party of one hero for each role; and no name lies over
  another name for longer than a third of a second, as today (R1 leaves how names part alone; the longest the lane found
  in 39 fights of each party was 0.30, and 0.32 before). In the lead's trial over nine seeds the share came to 20 to
  26%, with 32 to 43 names gone early in four minutes of fighting.
- **R3. It costs a frame nothing to speak of:** no more than 0.02 ms on average in `python tools/dev.py perf`.

## Acceptance

In `tests/acceptance/test_400_a_name_makes_room_for_a_number.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_read_name_gives_way` | a number over a name of 0.5 s and one of 0.7 s; a name with nothing under it lasts 1.2 s; the numbers told and shown |
| R2 | `test_r2_every_partys_fight_can_be_read` | the two counts, for each party of `ColonyTest.class_parties()` |
| R3 | reported in the pull request | `perf` before and after |

For Zak's playtest: whether a name ever goes before it could be read.

## Notes for the lane

- The names are `AbilityEffects`' (`game/effects/ability_effects.gd`: `_announce`, `_find_room`, `_part_names`), the
  numbers `FightNumbers`'. Setting a name's `age` to its life less `FxText.BLINK_TIME` lets it go as it always does.
- What `test_296` counts with (`_grown`, `_count_crossings`, `_covers`) goes on a fixture that both tests use, and
  `test_296` plays a new game's four again.
- Tried and left out: parting two names while they are still 6 or 10 pixels away from each other. It lifts them into
  others and doubles what it should cure.

## Out of scope

The names' colours, size and places; which moves are named; numbers.

## Paths

- `game/effects/ability_effects.gd`
- `tests/acceptance/`, `tests/support/`
- `docs/style-bible.md` ("Names"), `docs/wiki/combat.html`, `docs/guides/world.md`
- `specs/400-a-name-makes-room-for-a-number/`

## Open questions

None.
