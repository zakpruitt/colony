# 141 — The summon system goes

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 140
- **Pull request:** [#142](https://github.com/zakpruitt/colony/pull/142)

## Intent

Since the Witch Doctor's totems went (spec 137) no ability calls a fighter into a battle, and Zak's
decision for the art round (2026-11-30) is that the beast, the turret and the drone are drawn as part
of their abilities, not fighters of their own. The simulation's summon system, its sprites and its
words are code nothing in the game reaches. This spec deletes it, so the ability visuals that come next
are built on a battle that holds heroes and monsters and nothing else.

## Requirements

- **R1.** Nothing the game does changes: every test that is not about summons passes unedited but for
  names that moved, and no recorded state hash changes.
- **R2.** The summon system is gone from `sim/`, `game/` and `tools/`: `SummonDef`, `BattleSummons`,
  `AbilityEffect.Does.SUMMON` with its `summon`, `count` and `summon_cap` fields, whatever of
  `Battle`, `BattleAbilities`, `BattleStatuses`, `Combatant` and `SimEvent` only summons used (a
  summoned fighter's owner, its life, the events of its coming and going), `SummonSprites`, and
  whatever of `World`, `CharacterSprite`, `FightMoves`, `AbilityEffects`, `LaterEffects`, the tally
  and the hero window only summons used. No file there says summon, summoned or summoner, in code,
  comment or text a player reads.
- **R3.** The data check still passes, and an ability file that names a summon is refused by it as any
  unknown field is.
- **R4.** The docs are true: `docs/architecture.md`, `docs/standards.md`, the wiki's pages and the
  skills say nothing of summons as a thing the game has.

## Interfaces

Removed, as R2 lists. `AbilityEffect.Does` keeps its other values in their order, so every ability
file reads as before. Nothing added.

## Acceptance

In `tests/acceptance/test_141_the_summon_system_goes.gd`, written before the code and seen to fail,
except R1, which is the suite.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | the unedited suite | Every recorded state hash as on `dev`; the pull request lists each test file it changed and why |
| R2 | `test_r2_no_summon_code` | No script under `sim/`, `game/` or `tools/` holds the word summon in any form, whole files read; `AbilityEffect.Does` has no `SUMMON` and its other values keep their numbers; the removed scripts do not exist |
| R3 | `test_r3_the_data_holds_no_summon` | Every ability's effects are of a kind that exists; the data check passes |
| R4 | none | Zak reads the pages |

`test_115_summoned_allies.gd` and `test_116_summoned_allies_on_screen.gd` lose their subject and go. A
check in them, or a part of another test that builds a summon, that is not about summons (a tally row
for a hero, a status mark, a fight that ends) is kept without the summon, in a situation at least as
hard; the pull request lists each dropped test with what it checked, and each kept check with where
it lives.

## Out of scope

- How the beast, the turret and the drone are drawn: the ability visuals lane.
- Any ability, number or drawing that exists today.

## Paths

- `sim/defs/summon_def.gd`, `sim/combat/battle_summons.gd`, `game/world/summon_sprites.gd` (removed,
  with their `.uid`)
- `sim/combat/`, `sim/defs/ability_def.gd`, `sim/defs/ability_effect.gd`, `sim/defs/content.gd`,
  `sim/sim_event.gd`, and any other file under `sim/` only to delete what R2 names
- `game/` (only to delete what R2 names)
- `tools/` (a rule, cap or tool that names a removed file), `tools/tests/`
- `tests/` (as Acceptance says), new `.uid` files
- `assets/sprites/summons/` (removed: the placeholder no code draws)
- `docs/`, `.claude/skills/`, `CLAUDE.md` (only a sentence made untrue)

## Open questions

None.
