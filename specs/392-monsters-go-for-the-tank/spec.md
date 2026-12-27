# 392 — Monsters go for the tank

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 387
- **Pull request:** [#389](https://github.com/zakpruitt/colony/pull/389)

## Intent

A party has one tank, and its job is to be the one that is hit. Today a monster strikes whoever is nearest, which is often
the Rogue, and the Knight has to taunt to change that for five seconds in twelve. This spec makes it a rule of the
fight: monsters go for the tank while it stands. The taunt has no job left and goes.

## Requirements

- **R1. While the party's tank stands, a monster's ordinary strike is aimed at it,** wherever the others stand and
  whatever the tank has on it: on an untouchable tank the blow misses, and nobody else is struck in its place. A
  monster's move aimed at the nearest enemy goes the same way.
- **R2. When the tank has fallen, or a party has none, a monster strikes the nearest hero it may aim at,** as today. A
  wind-up already aimed at someone else lands there. A tank stood up again by a revive is the one they turn to.
- **R3. A move that says whom it is for keeps its aim:** the furthest, the weakest, everyone in the room, everyone near.
- **R4. Heroes, and pets, aim as they do today.**
- **R5. The taunt is gone.** Ember Guard shields the Knight and hurts those near it, and taunts nobody; its words say so.
  The status, its mark over a head, its picture in the talent tree, its moment in the showcase and its row in the wiki go
  with it. Every other status of every ability and augment stays the one it was.
- **R6. Rooms stay safe.** In the recorded games no more parties go down than before, and no more heroes fall in ordinary
  rooms. The pull request lists each recorded game that moved and by how much.

## Interfaces

```gdscript
# sim/combat/battle_aim.gd
## The enemy [param c] strikes at: for a monster the party's tank while it stands, else the nearest it may aim at.
func nearest_enemy(c: Combatant) -> Combatant
```

`AbilityEffect.Status.TAUNTING` goes and the statuses after it close up. The `.tres` files name a status by number, so
every one of them follows; the acceptance test holds them by name.

## Acceptance

In `tests/acceptance/test_392_monsters_go_for_the_tank.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_they_strike_the_tank` | a melee and a ranged monster with a damage hero nearer, on both sides of it, strike the tank and nobody else through a whole fight; an untouchable tank is struck at and missed; a guardian's ordinary strikes and a move aimed at the nearest do the same |
| R2 | `test_r2_when_it_has_fallen` | the nearest is struck once the tank is down, or with no tank; the tank stood up again is struck again; the wind-up under way lands where it was aimed |
| R3 | `test_r3_a_move_keeps_its_aim` | one test over every monster ability: whom it may land on is what its data says |
| R4 | `test_r4_heroes_aim_as_before` | heroes and a pet with a crowd of monsters strike the nearest they may |
| R5 | `test_r5_no_taunt` | the statuses of every ability and augment by name, against a list written from `dev`; Ember Guard's effects and words; no picture, mark, showcase moment or wiki row left |
| R6 | the recorded games | as said in R6 |

For Zak's playtest: whether it is plain on screen that monsters go for the Knight, and that the others are left alone.

## Notes for the lane

- A monster has no use for its own `role`; the tank is the living hero whose `role` is `HeroClassDef.Role.TANK`. Spec 389
  renames the other roles beside this one; name only `TANK`.
- `BattleAim` builds no list and no object a call. Asked once a monster a tick: look for the tank in the heroes' own
  list.
- A monster that shoots walks until the tank is in its range. The tank is in front, so its walk is about today's; check
  a room where the party enters from the right.
- Tests of the taunt's own rule go (`test_050`, `test_078`, `test_189`); a test that used the taunt as "some status" takes
  another. `tests/support/` holds a stand-in Taunt.
- Record the games again once, after the behaviour is in and read (`python tools/dev.py record`). Another lane (388, the
  Ranger leaves) records some of the same games: whoever lands second rebases and records again.
- The hours the game is held to (`python tools/dev.py runs --only=test_sim_hours`): if a milestone leaves its band, say
  so in the report with the numbers; do not retune anything.

## Out of scope

Healing, shields' sizes, buffs, guardians' health, damage and time limit, roles' names, the starting party.

## Paths

- `sim/combat/`, `sim/defs/ability_effect.gd`
- `data/abilities/`, `data/monster_abilities/`, `data/pets/`
- `game/effects/`, `game/ui/windows/augment_picture.gd`, `game/dev/`, `assets/sprites/ui/`
- `tests/`, `tools/tests/runs/`
- `docs/architecture.md`, `docs/combat/`, `docs/style-bible.md`, `docs/guides/`, `docs/wiki/`
- `specs/392-monsters-go-for-the-tank/`

## Open questions

None.
