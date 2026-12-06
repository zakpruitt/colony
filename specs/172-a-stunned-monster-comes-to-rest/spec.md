# 172 — A stunned monster comes to rest

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 144, 161, 169, 170
- **Pull request:** —

## Intent

A stunned monster's script is not asked for a pose (`MonsterLife.advance` with `still`), so it stays
in whatever pose the stun caught: a clay hound hangs in the air mid-leap, a slime stays stretched at
the top of its hop, the Deep Maw's jaw stays wide, and every piece its script draws stops where it
was. A stun should read as "stopped and helpless", not "paused": the monster comes to its rest pose
and stands (or floats) there under its circling stars until the stun ends.

## Requirements

- **R1. A stunned monster eases to rest.** When a stun begins on a monster, its figure eases from
  the pose it had to its script's pose at rest (`u = 0`, not attacking, its own clock stopped where
  it was) over `MonsterLife.STUN_SETTLE` (0.15 s of real time, tunable), the way a wind-up that
  interrupts an attack already eases (`MonsterBody.ease_from`). After that it is still: no part
  moves and its script's clock does not run until the stun ends. A monster that floats
  (`MonsterMoves.hover()` above 0) rests at its hover height; one on the floor rests on the floor.
- **R2. Its pieces come with it.** What the script draws (`draw`) is drawn for the pose the figure
  has: at rest once it has settled, not for the frozen moment. Bits already in the air
  (`MonsterBits`) fall and fade as they do on `dev`; none begins while it is stunned.
- **R3. The stun's own look is as on `dev`.** The stars, the status's tint, the loss of its wind-up
  (`cancel_attack`), a hit's flash and knock and a death during a stun play as they do now. A hit on
  a stunned monster does not wake its script.
- **R4. It picks up cleanly.** When the stun ends the script is asked again from rest: its clock
  runs on from where it stopped, with no jump in any part's place between the last stunned frame
  and the first free one beyond what one frame of its idle moves.
- **R5. Heroes are untouched.** A stunned hero stands in the pose it had, as on `dev`.
- **R6. No new cost.** A stunned monster's script is asked for a pose only while it settles; once at
  rest, `MonsterLife.poses` does not rise until the stun ends.
- **R7. It looks right.** The lane shoots a clay hound stunned mid-leap, a slime at the top of its
  hop, a cave bat and the Deep Maw with its jaw open, each just before the stun, 0.1 s in and 0.5 s
  in, at both rooms, crops 3x under `.shots/172/`, and says what it saw.
- **R8.** `docs/wiki/combat.html` says what a stun looks like on a monster; `docs/style-bible.md`'s
  monster section says a stunned monster rests.

## Interfaces

```gdscript
# MonsterLife
## Real seconds a monster takes to come to its rest pose when a stun begins.
const STUN_SETTLE: float = 0.15
```

How `MonsterLife` learns that a stun began or ended (the `still` it is already handed each frame, or
a call from its sprite) is the lane's, said in the pull request.

## Acceptance

In `tests/acceptance/test_172_a_stunned_monster_comes_to_rest.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_stunned_monster_eases_to_rest` | A clay hound stunned mid-leap and a slime mid-hop: after `STUN_SETTLE` every part is where the script's rest pose puts it, part-way there half-way through, and nothing moves in the next second; a cave bat rests at its hover height, not on the floor |
| R2 | `test_r2_its_pieces_come_with_it` | A monster whose script draws pieces (the wraith's lamp): stunned mid-attack, after settling its recorded pieces are those of the rest pose; no bit begins while stunned |
| R3 | `test_r3_a_hit_does_not_wake_it` | A hit on a stunned, settled monster: the flash and knock play, the script is not asked; a death plays |
| R4 | `test_r4_it_picks_up_cleanly` | The stun ends: no part's place jumps by more than a pixel between the two frames; the script's clock runs on from where it stopped |
| R5 | `test_r5_a_stunned_hero_is_as_before` | A stunned hero keeps the pose it had |
| R6 | `test_r6_a_resting_stun_asks_nothing` | `poses` rises only during the settle |
| R7 | none | The shots, in the lane's report |
| R8 | none | Zak reads the pages |

Run `test_144`, `test_161`, `test_169` and `test_170` one at a time as well.

## Out of scope

- Any monster's moves, looks or sheets; a new stunned pose or frame drawn for a monster.
- The stars, the status colours, what a stun does in the simulation.
- Heroes; a hero's drone, cloth or sparks.
- Anything in `sim/` or `data/`.

## Paths

- `game/entities/monsters/monster_life.gd`, `game/entities/monsters/monster_body.gd`
- `game/entities/character_sprite.gd` (only what hands a monster its stun, and a held monster's
  step coming down to the floor)
- `game/entities/monsters/monster_moves.gd` (the comments that say when `pose` is asked)
- `tests/acceptance/test_161_the_old_monster_rig_goes.gd` (its `ON_DEV` fingerprints of the monsters
  its sequence stuns in an attack's tail, which now ease to rest: those lines only, each listed in
  the pull request)
- `tests/acceptance/test_172_a_stunned_monster_comes_to_rest.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only its `CLEARING` list, if needed)
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `docs/wiki/combat.html`, `docs/style-bible.md` (the monster section)

## Open questions

None.
