# 296 — A fight you can read

- **Status:** landed, provisional
- **Milestone:** M3
- **Depends on:** 056, 123, 205, 291
- **Pull request:** [#297](https://github.com/zakpruitt/colony/pull/297)

## Intent

In a crowded fight the names of abilities pile up on each other, numbers hide under them, coins cover the fighters' feet and
several lights at one place add up to a white patch with nobody visible in it. Zak asked for the tangle to be calmed, so he can
see who is doing what. Deepglow stays as dark as it is: nothing here adds light.

Measured on a level-34 party in Old Crypt, seed 7, 260 ticks: a name covered another in 66 of 664 frames, and a name covered a
number in 385 of 536.

## Requirements

- **R1. Names stay apart.** A name starts clear of the others and, when its fighter walks into another's, slides up clear of it
  instead of lying over it. It never comes back down.
- **R2. Names and numbers stay apart.** A name starts at the nearest of a few places beside and above its fighter's head that is
  clear of the numbers showing, never so far that it stops reading as its fighter's; a new number takes a step whose path crosses no name, while there is one. No blow loses its number for it.
- **R3. Coins lie behind the fighters** while they spill and rest, over the darkness, and fly to the purse in front of them.
- **R4. Much light gives way.** The glow added to a pixel is as it was up to 0.4 of full, and past that gives way, never reaching
  0.62; its colour stays.

## Interfaces

```gdscript
const AbilityEffects.NAME_LIFT, AbilityEffects.NAME_SPOTS, AbilityEffects.NAME_LOOKS
const NumberPlace.KEPT_CLEAR, NumberPlace.NAME_OVERLAP
const World.SPILT_Z
const WorldGlow.KNEE, WorldGlow.LIMIT
```

## Acceptance

`tests/acceptance/test_296_a_fight_you_can_read.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1, R2 | `test_r1_r2_words_apart` | a crowded fight frame by frame: names cross in at most 2% of frames, numbers in a third |
| R2 | `test_r2_a_name_starts_beside_a_number` | a number where the name would be |
| R3 | `test_r3_coins_behind_the_fighters` | a coin's depth as it spills, rests and flies |
| R4 | `test_r4_much_light_gives_way` | the shader is told the knee and the limit; its look is judged on pictures |

## Out of scope

The abilities' own drawings, the size and colour of numbers, how many coins or motes a kill gives.

## Paths

- `game/effects/`, `game/world/`, `tests/`, `docs/`, `specs/`

## Open questions

None.
