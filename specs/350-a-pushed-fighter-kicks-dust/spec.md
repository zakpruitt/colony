# 350 — A pushed fighter kicks dust

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 349
- **Pull request:** [#350](https://github.com/zakpruitt/colony/pull/350)

## Intent

A fighter thrown back by a push is meant to kick up dust for a third of a second, and the code for it
is all there. It has never shown in play. `AbilityEffects._used` looks for a push among the effects of
the ability as `data/` writes it, and the only two pushes in the game are added by augments: Bash Back
on Ember Guard and Shockwave on Skyfall. The class drawers already know each ability as its hero holds
it, augments and all; the effects ask the bare one.

## Requirements

- **R1. A push from an augment kicks dust.** When a Knight holding Bash Back lands Ember Guard, or
  one holding Shockwave lands Skyfall, each fighter the push throws sheds its dust, at the rate spec
  349 set. A Knight without the augment raises none.
- **R2. One place knows an ability as its user holds it.** `AbilityEffects` asks the class drawers
  for it (`ClassDrawers`, where `_held_by` already works it out) instead of `Content.ability`, where
  it reads an ability's effects on a use or a miss. `LaterLayout`, which works the held augments out
  a second time, asks the same place if that takes its copy away without changing what it answers;
  if it does not, it stays and the pull request says why.
- **R3. Nothing else on screen changes.** An ability with no augment held is drawn as today; pose
  hashes and the effects' older tests stand.

## Interfaces

Nothing in `sim/` changes. `ClassDrawers` gains one public method for "this ability as this fighter
holds it"; its private one goes or forwards to it.

## Acceptance

`tests/acceptance/test_350_a_pushed_fighter_kicks_dust.gd`. R1 plays a real fight with a Knight who
holds Bash Back, lets Ember Guard land with enemies near and counts dust puffs at each pushed
fighter, then the same without the augment: none; and the same for Shockwave on Skyfall. R2 is read
by the reviewer. R3 is the older tests (010, 161, 349 among them). A short clip or two screenshots of
the dust under a pushed enemy go in the worktree's `.shots/` and the pull request names them.

## Out of scope

How the dust looks. Any other effect an augment adds.

## Paths

`game/effects/ability_effects.gd`, `game/effects/classes/class_drawers.gd`,
`game/effects/later_layout.gd`, `tests/`, `docs/`, `specs/350-a-pushed-fighter-kicks-dust/`

## Open questions

None.
