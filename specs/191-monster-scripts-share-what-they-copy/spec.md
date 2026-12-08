# 191 — Monster scripts share what they copy

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 170
- **Pull request:** [#194](https://github.com/zakpruitt/colony/pull/194)

## Intent

The seventeen monster scripts were written an area at a time, each lane copying helpers from the
last. Spec 170 gave `rect` and `on_body` one home; the rest were left. Eleven scripts hold the
same `_mock`, and smaller groups the same ring, wave, strand, smoke, halo, bead and row. A new
monster's script starts by copying them again. After this spec each has one home on `MonsterMoves`
or beside it, and a new script calls it. Nothing on screen changes.

## What stands today

Counted on `dev` at `1f50c8d`, in `game/entities/monsters/*_moves.gd`, comments and blank lines
left out. Functions of one name whose bodies are the same, line for line:

| Function | Same body in |
|---|---|
| `_mock` | clay_colossus, clay_hound, crystal_beetle, deep_maw, ghoul, goblin, mud_golem, ogre, skeleton, slime_king, slime (11) |
| `_work_out_ring` | crystal_beetle, deep_horror |
| `_within` | ghoul, skeleton |
| `_draw_halo` | crystal_beetle, deep_horror (the wraith's differs) |
| `_draw_smoke` | bone_lord, wraith (the skeleton's differs) |
| `_draw_strand` | bone_lord, deep_horror, deep_maw (cave_bat's, mud_golem's and the skeleton's differ) |
| `_draw_wave` | clay_colossus, deep_maw, mud_golem; and, with another body, slime_king, slime (bone_lord's, the ogre's and the skeleton's differ) |
| `_draw_bead` | slime_king, slime (the ogre's differs) |
| `_row` | deep_horror, fire_imp; and, with another body, deep_maw, mud_golem, ogre |
| `_wave_runs` | bone_lord, clay_colossus, deep_maw, mud_golem, ogre, skeleton |
| `_luck` | bone_lord, skeleton, wraith |
| `_cot` | ghoul, skeleton |
| `_length` | four bodies among fourteen scripts: the lane lists them |

About 212 lines are second and later copies. No test names any of these on a monster's script.

## Requirements

- **R1. Today's pictures are pinned first.** Before any code moves, a test records for each of
  the seventeen monsters what its script draws and how it poses its body through an idle second,
  a walk, a wind-up, a blow and a stun, stepped on a fixed clock: a fingerprint a monster, of the
  recorded pieces and the parts' transforms. It is seen to pass twice running on the unchanged
  code and passes unchanged at the end.
- **R2. One home for each shared body.** Every group in the table becomes one function: on
  `MonsterMoves`, or as a static function of one small class beside it where it needs nothing of
  a script (the lane's choice; `MonsterMoves` stays at 15 public methods or fewer). Where one name
  has two shared bodies (`_draw_wave`, `_row`), each body gets a name that says what it draws.
- **R3. A script that differs keeps its own, named for what it does.** No script declares a
  function under a name that now has a shared home. The pull request lists each one kept and how
  it differs.
- **R4. The rule holds it.** `MONSTER_HELPERS` in `tools/dev.py` gains the moved names, so the
  `harness` step fails on a monster script that declares one, naming file and line, tried on a
  made-up tree as `_rect` and `_on_body` are.
- **R5. Nothing else changes.** Every existing test passes unedited. No call is added to a pose or a draw
  beyond the one a moved helper needs, and nothing is allocated a frame that is not today.
- **R6. The docs follow.** `docs/standards.md`'s "Monster" row and `docs/architecture.md`'s
  paragraph on monsters name the helpers a script takes from `MonsterMoves`.

## Interfaces

The lane names the shared functions; each is documented as a contract.

## Amended 2026-12-08, after the first review

- The shared drawing helpers (`draw_strand`, `draw_wave`, `draw_smoke`, `draw_halo`, `draw_bead`
  and the slimes' ripple) live in one small class of statics beside `MonsterMoves`, each taking
  the moves it draws for, so that `MonsterMoves` ends with at least four public methods of room
  under its row in `CAPS` and no script calls another's private function.
- The table had two strands the wrong way round: bone_lord's is the solid line that differs,
  cave_bat's and mud_golem's are the shared body. The code is right.
- A function that is the shared strand line for line under another name (`_draw_drool` in
  fire_imp and ogre, goblin's `_draw_drip`, spider's `_draw_venom`) calls the shared one too.
- R1's fingerprint also holds where each live bit is (its floored position), recorded on the
  unchanged scripts.

## Acceptance

In `tests/acceptance/test_191_monster_scripts_share.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_monster_moves_as_before` | Each monster's fingerprint, equal to the one recorded on `dev` |
| R2, R3 | the harness rule on the real tree | No monster script declares a moved name |
| R4 | `tools/tests/test_191_monster_scripts_share.py` | A made-up script declaring `_mock` fails, with its file and line |
| R5 | the unedited suite | |
| R6 | read by the reviewer | |

For the lead to look at: the gallery and the showcase's monster moments, before and after.

## Out of scope

- How any monster moves or looks; `MonsterLife`, `MonsterBody`, `MonsterBits`, `MonsterFrames`.
- Functions whose bodies differ (`_draw_trail`, `_draw_rays`, `_draw_disc`, `_work_out_shapes`):
  they share a name, not a job.

## Paths

- `game/entities/monsters/`
- `tests/acceptance/test_191_monster_scripts_share.gd`,
  `tools/tests/test_191_monster_scripts_share.py`
- `tools/dev.py`
- `docs/standards.md`, `docs/architecture.md`

## Open questions

None.
