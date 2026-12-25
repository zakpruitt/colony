# 331 — Content checks that catch

- **Status:** landed, provisional
- **Milestone:** Saves that hold
- **Depends on:** —
- **Pull request:** [#328](https://github.com/zakpruitt/colony/pull/328)

## Intent

Content is data, and each content class says what is wrong with a file through `validate()`, which the
`data` step runs. A reviewer found mistakes that pass it and break the game when played: an area with no
monster on its first stage, which the party walks through winning empty fights; negative numbers on a
monster, a request and a hero class, one of which takes gold below zero and so makes a save the game
refuses; and a guardian's stage the goals on screen cannot follow. This spec makes `validate()` refuse
each. It changes no content and no rule of play.

## Requirements

- **R1. An area has someone on its first stage.** An area is refused unless at least one of its
  monsters comes from stage 1.
- **R2. Nothing that must not be negative is.** A monster's gold (least and most), XP, armour and
  wind-up; a hero class's health and damage for a level, armour, wind-up and healing power: each is
  refused below zero, by one check in `DefChecks` that names the field. A request that names a material
  is refused unless it asks for one or more of it.
- **R3. A guardian stands where the goals look.** An area's first guardian stage is refused unless it
  is a multiple of the spacing between guardians, which is where the goals on screen look for one.
- **R4. Today's content passes.** Every file under `data/` validates as it does today, with no change
  to any of them.

## Interfaces

`validate() -> PackedStringArray` on each class, as today; each new problem names the file's id and the
field.

## Acceptance

`tests/acceptance/test_331_content_checks_that_catch.gd`: for each field of R1 to R3, a definition made
in the test with that one mistake gives a problem that names the field, and the same definition without
it gives none. R4 is the `data` step and `test_331`'s own pass over `Content`.

## Out of scope

Any content file. What a save accepts. The goals on screen (they keep looking where they look). Checks
of any class not named here.

## Paths

`sim/defs/area_def.gd`, `sim/defs/monster_def.gd`, `sim/defs/request_def.gd`,
`sim/defs/hero_class_def.gd`, `sim/defs/def_checks.gd`, `tests/`, `docs/`,
`specs/331-content-checks-that-catch/`

## Open questions

None.
