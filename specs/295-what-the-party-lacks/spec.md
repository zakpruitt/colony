# 295 — What the party lacks

- **Status:** landed, provisional
- **Milestone:** M3
- **Depends on:** 037, 041, 224, 293
- **Pull request:** [#296](https://github.com/zakpruitt/colony/pull/296)

## Intent

A party left alone keeps losing to the Slime King while its goal says *level 19 of about 9*. Measured on seeds 1, 2 and 3 over eight
hours: with talents spent the King falls after 47 to 52 minutes, at level 11; with none spent it never falls, in 43 lost
battles. So the level is not what is missing, and the game should say what is.

## Requirements

- **R1. The goal counts what is missing.** With every hero at the level a guardian is balanced for or over it, and talent points
  unspent, the guardian's goal counts those: *72 talents to spend*, its bar the share spent. With none unspent it says the
  level alone. Below the level it says what it said.
- **R2. A click goes there.** Then its tooltip says talents are what the heroes lack, and a click opens the Talents tab of the
  first hero with points. Under the Hold order both stay the order's.
- **R3. So does the defeat note.** Beaten by a guardian at that level with points unspent, its reason is *Their level is enough, but
  72 talent points are not spent*.
- **R4. And the report after time away**: in gold, under the heroes' levels, *72 talent points to spend*.

## Interfaces

```gdscript
static func PartyLevels.unspent(party: Party) -> int
var AwayReport.talent_points: int
```

## Acceptance

`tests/acceptance/test_295_what_the_party_lacks.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_goal_counts_what_is_missing` | below the level, over it with points, over it with none |
| R2 | `test_r2_a_click_goes_there` | the hint, the action and the window; under Hold the Orders |
| R3 | `test_r3_the_defeat_note_says_it` | the reason, and the level's below it |
| R4 | `test_r4_the_report_says_it` | the gold line after a replay; none with nothing to spend |

## Out of scope

Spending talents for the player, the guardians' strength, when a wary party goes back.

## Paths

- `game/hud/`, `game/save/`, `tests/`, `docs/`, `specs/`

## Open questions

None.
