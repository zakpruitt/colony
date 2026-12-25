# 362 — A push lands last

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 331, 348
- **Pull request:** [#370](https://github.com/zakpruitt/colony/pull/370)

## Intent

The Knight's Ember Guard has three augments that work on enemies within two tiles: Bash Back
throws them 1.5 tiles, Kindle sets them alight, Stagger makes them hit softer. They land in the
tree's order, so Bash Back throws everyone out of reach first and the other two find nobody.
Stagger needs Bash Back, so it almost never works. Over 120 pack fights and 26 Guards: 0 enemies
burned and 0 weakened, against 26 and 26 with Bash Back taken out; against the Slime King, 0 and
0 of 20 against 15 and 15. Nothing in `validate()` can see it, and four other ways to write an
augment that does nothing pass it too.

## Requirements

- **R1. A push lands after what lands with it.** Among the effects of one ability that land on the
  same tick, a push is applied after every other, whatever their order in the data. With Bash
  Back, Kindle and Stagger taken, a Guard burns and weakens everyone within two tiles and then
  throws them. Skyfall's Shockwave follows the same rule.
- **R2. `validate()` refuses an augment that can do nothing.** A class's `validate()` reports: an
  augment that widens an ability none of whose effects has a radius; a status that pays by the
  second (burning, bleeding, mending) lasting under one second; and an effect measured by healing
  power on a class whose healing power is nothing at every level. Today's content passes all
  three; if it does not, the lane stops and reports what failed.
- **R3. The words agree.** `docs/wiki/combat.html` says a push lands after an ability's other
  effects. `docs/guides/simulation.md` says the same where it speaks of an ability's effects.
- **R4. The game's pace holds.** Every recorded state hash and digest this moves is recorded
  again, old and new listed in the pull request. `tools/tests/godot/test_328_the_game_by_the_hour.py`
  passes with its table unedited; if it does not, the lane stops and reports the hours.

## Interfaces

None new. `Battle` and `BattleAbilities` keep their methods.

## Acceptance

`tests/acceptance/test_362_a_push_lands_last.gd`, each seen to fail first: R1 a staged Guard with
the three augments and two enemies within two tiles, both burning and weakened and then thrown;
the same with the augments' effects written in the other order; a Skyfall with Shockwave whose
other effects reach whom they reached on `dev`. R2 a made-up class for each of the three, refused,
and `Content`'s own classes passing. R3 is read by the reviewer. R4 is the tool tests in CI and
the pull request's list, with the Knight's damage over six seeds of a staged ninety-second fight
before and after (the read measured 6,769 to 6,949).

## Out of scope

Each is a rule for Zak: one burn and one bleed to a fighter; an effect lost when the target dies
of the blow; haste and slow changing only the wait; Second Swarm; Longer Thread's second bleed
beginning halfway through the first. Where an action is begun from.

## Paths

`sim/combat/battle.gd`, `sim/combat/battle_abilities.gd`, `sim/defs/ability_def.gd`,
`sim/defs/hero_class_def.gd`, `sim/defs/def_checks.gd`, `tests/`, `tools/tests/`, `docs/`,
`specs/362-a-push-lands-last/`

## Open questions

None.
