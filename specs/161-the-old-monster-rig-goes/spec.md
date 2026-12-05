# 161 — The old monster rig goes

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 157
- **Pull request:** [#161](https://github.com/zakpruitt/colony/pull/161)

## Intent

Every monster now moves by its own script (specs 144, 148, 150, 154, 157). `CharacterSprite` still
carries the rig they used before: four body plans (`Style`: humanoid, flier, crawler, blob) chosen
from a sheet's part names, with their hover, wing-beat, crawl and squash, and the path that poses a
monster that has no script. No monster reaches that code any more. This spec removes it, so the next
person to read `character_sprite.gd` (965 of its 1000 lines) finds only what runs, and a monster
added without a script fails loudly instead of quietly moving like a blob.

## Requirements

- **R1. Nothing the game shows changes.** Every hero and every monster poses exactly as on `dev`:
  the lane first writes R1's test on the unchanged code, where it captures a fingerprint of each
  hero class and each monster id (every part's place, turn and frame, the rig's shift, scale and
  turn) at fixed times through a seeded sequence of rest, walk, wind-up, attack, cancel, hit, stun
  and death, and sees it pass; the same fingerprints hold after the removal. The suite passes
  with no assert edited.
- **R2. The body plans are gone.** `CharacterSprite.Style`, `_style`, the flier, crawler and blob
  branches of the breath and walk layers, the wing and leg lists and every constant only they used
  are removed. What a hero's figure does (the head and arm on the breath, the step's hop, the lean
  and arm swing of the walk) stays, written without a match on a plan. Whatever a scripted monster
  still takes from `CharacterSprite` (the step's hop on the floor, the facing, the flash) stays.
- **R3. A monster must have a script.** Making a monster's sprite for an id `MonsterMoves.of` has no
  script for is an error that names the id (an `assert` and a pushed error, not a silent fallback),
  and the `data` step of the check fails on a monster in `data/monsters/` with no script, naming it.
  Code that asked whether a monster has a script (a null `MonsterLife`, a "scripted" branch in
  `SpriteBounds`, `World`, `CombatEffects` or the tests' helpers) no longer asks: the answer is
  always yes for a monster.
- **R4.** `character_sprite.gd` ends at least 60 lines shorter than on `dev`; the lane reports the
  count. No file grows past a cap.
- **R5.** `docs/architecture.md` and `docs/standards.md` say a monster is a sheet and a script (what
  to add for a new one), and no longer describe body plans; `docs/style-bible.md` loses any line
  that tells an artist a part's name chooses how a monster moves; `CLAUDE.md` is corrected where it
  speaks of them.

## Interfaces

`CharacterSprite.Style` is removed. Nothing is added.

## Acceptance

In `tests/acceptance/test_161_the_old_monster_rig_goes.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_figure_poses_as_before` | The fingerprints of the nine hero classes and every monster id through the seeded sequence equal those written in the test, captured on `dev` |
| R2 | none new | The source is read by the `harness` step if the lane adds a rule; otherwise the reviewer reads the diff |
| R3 | `test_r3_a_monster_must_have_a_script` | Every id in the monster list has a script; asking for a sprite of a made-up id reports the error naming it; the `data` step's function, given a monster folder with one id no script covers, names that id (in `tools/tests/` if the check lives in `tools/`) |
| R4 | none | The lane's count, in its report |
| R5 | none | Zak reads the pages |

## Out of scope

- The heroes' rig and `CharacterMoves`; `MonsterLife`, `MonsterMoves`, `MonsterBody` beyond dropping
  a branch that asked for a missing script.
- Lifting the helpers the monster scripts copy (`_rect`, `_on_body`, trails) into `MonsterMoves`.
- The master palette, old spell kinds and old class effect files.
- Anything in `sim/` or `data/`.

## Paths

- `game/entities/character_sprite.gd`, `game/entities/character_moves.gd`,
  `game/entities/character_demo.gd`, `game/entities/monsters/monster_life.gd` (only the missing
  script's branch), `game/world/sprite_bounds.gd`, `game/world/world.gd`,
  `game/effects/combat_effects.gd`, `game/art/` (the gallery, if it chose by plan): in each only
  what R2 and R3 name
- `tools/dev.py` or the Godot script its `data` step runs under `tools/godot/`, and `tools/tests/`
- `tests/acceptance/test_161_the_old_monster_rig_goes.gd`, and its `.uid`
- `tests/support/` and `tests/colony_test.gd`: only a helper's branch that asked whether a monster
  has a script, listed in the pull request; no assert changes (a failing assert is a stop and a
  question)
- `docs/architecture.md`, `docs/standards.md`, `docs/style-bible.md`, `CLAUDE.md` (its own commit),
  `.claude/skills/create-sprite/SKILL.md` (only where it speaks of body plans, its own commit)

## Open questions

None.
