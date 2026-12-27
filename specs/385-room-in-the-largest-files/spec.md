# 385 — Room in the largest files

- **Status:** landed, provisional
- **Milestone:** The code, kept easy to add to
- **Depends on:** 377, 379, 381
- **Pull request:** [#386](https://github.com/zakpruitt/colony/pull/386)

## Intent

Five scripts stood within 70 lines of the 1,000 a file may have: the HUD (992), the showcase's moments (993), a
stage's decoration (975), the goals (962) and the script every balance number comes from (934, one function of
it 285 lines long). The next thing added to any of them would have had to begin with moving something out. Each
did more than one job; each job now has a script of its own. The windows also each made their scroll box by
hand, in nine places; they ask for one. Nothing the game does or shows changes.

## Requirements

- **R1. Each of the five has room.** None is over 850 lines, and what was moved out has one job:
  - `Hud`: what the place panel and the countdown say is `PlaceWords`.
  - `Goals`: the goal about the guardian and the one about the stage are `StageGoals`; the one about a skill
    being learned joins the others in `SkillGoals`.
  - `ShowcaseMoments`: bringing the game to a place, a fight or a level is `ShowcaseCuts`.
  - `AmbienceLevel`: what moves by itself (dust, drips, critters, embers, glints) is `AmbienceMotion`.
  - `run_sim.gd`: what the player does is `RunPlayer`, what is counted is `RunBook`, and the three classes it
    held are scripts of their own (`GatherPlayer`, `WorksPlayer`, `GuardianBook`).
- **R2. They stay so.** Each has a row in the caps the `harness` step holds.
- **R3. A window's scroll box is made in one place,** `WindowContent.scroll_box`, and the `harness` step names one
  made elsewhere.
- **R4. Nothing moves.** The games on record are what they were; the headless tool prints the same, to the byte.

## Interfaces

Moved, with the names they had unless said: `Hud.words` (`PlaceWords`: `area`, `status`, `road`, `reason`,
`filled`, `worded`, `status_text()`, `stable_text()`, `stable_progress()`), `StageGoals.guardian_level(area, stage)`,
`StageGoals.holding_hint()`, `StageGoals.wary_hint()`, `AmbienceLevel.motion`, `ShowcaseMoments.cuts`.

## Acceptance

| Requirement | Shown by |
|---|---|
| R1, R2 | the `harness` step's caps (`tools/devkit/caps.py`) |
| R3 | the `harness` step's rules (`tools/devkit/rules.py`, `tools/tests/test_rules.py`) and the windows' own tests |
| R4 | `test_380_recorded_games` and the figures on record, untouched; the tests of the HUD, the goals, the ambience and the showcase, asking the new homes the same questions; eight runs of `dev.py sim` with every option between them, before and after, compared byte for byte (in the pull request) |

## Out of scope

Any rule, number, word or picture. `ShopWindow`, `HeroSparks`, `RosterTab` and `AbilityEffects` (850 to 890 lines):
each does one job, and has a hundred lines of room.

## Paths

`game/hud/`, `game/dev/`, `game/ambience/`, `game/ui/windows/`, `game/world/`, `tools/godot/`, `tools/devkit/caps.py`,
`tools/devkit/rules.py`, `tools/tests/`, `tests/`, `docs/`, `specs/385-room-in-the-largest-files/`

## Open questions

None.
