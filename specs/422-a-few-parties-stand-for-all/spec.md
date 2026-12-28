# 422 — A few parties stand for all

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 420
- **Pull request:** [#414](https://github.com/zakpruitt/colony/pull/414)

## Intent

The checks hold every party of one hero for each role to two promises: none is a trap, and every role counts. With
seven heroes in play that is eight parties. With the whole cast it is 108, and 192 on the days when the old and the new
are both in play: a quarter of an hour of fights at every change. What goes wrong between heroes goes wrong between two
of them, so the checks play a few parties in which every two heroes of different roles meet. Whoever fits numbers can
still ask for all.

## Requirements

- **R1. A few that stand for all.** `python tools/dev.py parties --pairs` plays, of the parties it would play without
  it, a few in which every two heroes of different roles are together at least once:
  - they follow from the heroes in play alone (nobody keeps a list), and are the same each time and for any number of
    `--jobs`;
  - the four a new game starts with are among them;
  - they are at most one and a half times as many as the two largest roles multiplied, which is the least there can be.

  It goes with `--guardian`, `--without`, `--camp`, `--seeds` and `--json`. `--hero` and `--heroes` choose their own
  parties: with either it is refused, in a line that says so.
- **R2. The checks play those few.** Wherever `tools/tests/runs/test_parties.py` plays every party in play, it plays
  these. What it holds of them stays as it is: the levels from the easiest to the hardest, what each role is worth, that
  a level lower loses, that the Camp is worth levels.
- **R3. It is told.** The tables say how many of how many were played ("12 of 108 parties: every two heroes of
  different roles meet in one of them"), and the JSON has both numbers. `--help`, the guide ("Measuring the parties")
  and the table of commands in `CLAUDE.md` know the option, and when to ask for all: before a hero comes into play, and
  after the last number of a fit.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_two_meet`, in `tests/acceptance/test_422_a_few_parties_stand_for_all.gd` | for the heroes in play and for made-up casts of 1, 2, 2, 2, of 3, 4, 4, 4 and of 3, 4, 3, 3 a role: every two of different roles together, how many at most, the first of each role among them, the same when asked twice |
| R1, R3 | `test_422_a_few_that_stand_for_all`, in `tools/tests/runs/test_parties.py` | the command plays those, says of how many, and is refused with `--hero` and with `--heroes` |
| R2 | the tests of `tools/tests/runs/test_parties.py` | their limits unedited |

In the pull request: which parties it plays today, and how long the `runs` step takes with them, and in a copy of the
tree in which the heroes that are finished by then have an `artifact_chance`.

## Notes for the lane

- Taking the starters first, and then again and again whichever party brings together the most pairs that have not met
  yet (the first of equals), gives 5 of 8 today, 16 of 192 with the old and the new, and 12 of 108 with the whole cast.
- The choice wants to stand where a GUT test can ask for it, beside `PartyStand` in `tools/godot/`.
- `test_402_one_hero_and_its_roles_starter` compares the two parties of a hero with the same two among all. One of them
  may not be among the few: compare what is there.

## Out of scope

Any number of a hero or a guardian, how a fight is played, the limits of the checks (414 and 417 have them).

## Paths

- `tools/godot/parties.gd`, `tools/godot/party_stand.gd`, `tools/devkit/parties.py`
- `tools/tests/runs/test_parties.py`, `tools/tests/` (what tests the command's options)
- `tests/acceptance/test_422_a_few_parties_stand_for_all.gd`
- `docs/guides/simulation.md` ("Measuring the parties"), `CLAUDE.md` (the row of `parties`)

## Open questions

None.
