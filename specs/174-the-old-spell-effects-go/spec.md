# 174 — The old spell effects go

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 143, 146, 147, 151, 153, 156, 158, 162, 163, 171
- **Pull request:** —

## Intent

Every class has a drawer and every ability is drawn by one, so the effects that drew abilities before
them draw nothing in a played game: `SpellEffects` and its kinds, `TinkerEffects`, `BardEffects`,
`WitchDoctorEffects`, and the plain look of later effects (`LaterEffects`). They are about 2,100
lines that every event still passes through and every lane still has to read. This spec deletes
them. The game looks the same but for one thing: the heal light on a wanderer mended at a quest,
the last picture those files drew, becomes Deepglow.

## Requirements

- **R1. Every ability has a drawer.** Each ability under `data/abilities/` is taken by a class's
  drawer (`ClassDrawers.takes`). The test is written first and passes on the unchanged code; if it
  fails, stop and report: the rest of this spec assumes it.
- **R2. The old effects draw nothing today.** Before deleting anything, the lane shows it: in a
  stepped fight for each of the eight classes, using each of its abilities, with patches laid and
  landing, `SpellEffects.live()` stays 0 and `LaterEffects.marks()` stays 0. This is a test seen to
  pass on the unchanged code (then deleted with the classes, R3), named in the pull request with
  its result. If either rises, stop and report which ability raised it.
- **R3. The files go.** `game/effects/spell_effects.gd`, `tinker_effects.gd`, `bard_effects.gd`,
  `witch_doctor_effects.gd` and `later_effects.gd`, with their `.uid` files, are deleted.
  `CombatEffects.spell_effects` and `World.later_effects` go with what set them up and advanced
  them. `LaterLayout` stays: `ClassDrawers` counts landings with it. No name of a deleted class is
  left in `game/`, `tools/` or `tests/`, comments included.
- **R4. What only they used goes too.** `FxPool`'s `spell` budget, if nothing else draws from it;
  any `FxParticle` shape, constant or helper that only the deleted files used. The lane lists each
  in the pull request. A thing something else still uses stays.
- **R5. Damage to many still gets no ring from a drawn ability.** `AbilityEffects` asked
  `SpellEffects.RINGLESS` and `ClassDrawers.takes` whether to draw its ring on the floor; it asks
  the drawers alone. What is drawn does not change.
- **R6. The wanderer's heal light is Deepglow.** `QuestStory` draws the light over a mended
  wanderer itself (it called `SpellEffects.light_column_at`): the same column and rising motes, of
  the same sizes and lives, in the mending colours of its sparkles (the Ranger's colour for the
  wide column and the motes, its hot shade for the narrow one), under the pool's `ability` budget
  or the one its sparkles use. No `Palette` name is left in it.
- **R7. The showcase still shows a later effect.** The showcase's `later_effects` moment keeps its
  label and place (135 moments). Its made-up ability, which no drawer takes and only the deleted
  class drew, goes: the moment gives the Knight Cinder Cleave holding Backswing (a hit that lands
  later) and Scorched Floor (a patch), ready at once. It is seen when a Scorched Floor landing is
  heard and the Knight's drawer holds a scorch act (read from `acts()`; no new public method).
  This one moment's picture changes, from the plain mark to the Knight's scorch; R9 says so.
- **R8. The tests follow.** A test of a deleted class's own behaviour is deleted (`test_128`, the
  spell parts of `test_057` and `lively_moves_test_base.gd`). An assert that a deleted class draws
  nothing for a drawn ability (`spells.live()`, `SpellEffects.KINDS`, `LaterEffects.Mark` in tests
  136 to 139, 143, 146, 147, 151, 153, 156, 158, 162, 163 and `test_076`) is removed; an assert
  about the pool, the drawer or the budget beside it stays. No other assert changes. The pull
  request lists every test deleted and every assert removed, by file.
- **R9. The game looks the same.** The lane shoots the showcase before and after
  (`--count=135`), pairs the shots by label and looks at every moment in which an ability is used
  or a patch lies: none has lost or gained a picture. It says so, moment by moment, in its report.
- **R10. The documents follow.** `docs/architecture.md` and `docs/style-bible.md` no longer
  describe the deleted classes (what replaced each is already there); `docs/wiki/technical.html`
  if it names them; `docs/deepglow-roadmap.md`'s "Removal" item says what is left of it (the
  master palette and old sheets).

## Interfaces

None added. Removed: `CombatEffects.spell_effects`, `World.later_effects`, the classes named in R3.

`combat_effects.gd` is at 749 lines of its 750 and may only shrink. `quest_story.gd` gains the heal
light: keep it under gdlint's caps.

## Acceptance

In `tests/acceptance/test_174_the_old_spell_effects_go.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_ability_has_a_drawer` | Each `.tres` under `data/abilities/` is taken by a drawer |
| R2 | none kept | The lane's throwaway test and its result, in the pull request |
| R3 | `test_r3_the_old_effects_are_gone` | None of the five scripts exists; no deleted class's name is in a `.gd` under `game/`, `tools/` or `tests/` (this test's own list apart) |
| R4 | none | The list in the pull request |
| R5 | `test_r5_a_drawn_ability_has_no_ring` | A drawn ability that damages many, used in a stepped fight: no ring from `AbilityEffects` |
| R6 | `test_r6_the_wanderers_heal_light_is_deepglow` | A wanderer mended in a stepped run: a column and motes appear, each the Ranger's colour or its hot shade |
| R7 | the showcase's own test | The `later_effects` moment is seen |
| R8 | none new | The suite |
| R9 | none | The shots and the report |
| R10 | none | Zak reads the pages |

## Out of scope

- `Palette` anywhere else (the HUD and windows still use it; their specs come first).
- `LaterLayout`, `AbilityEffects`' other pictures, `StatusMarks`, `CombatEffects`' hits and loot.
- Any drawer's look; anything in `sim/` or `data/`; any sheet.

## Paths

- `game/effects/spell_effects.gd`, `tinker_effects.gd`, `bard_effects.gd`,
  `witch_doctor_effects.gd`, `later_effects.gd` and their `.uid` files (deleted)
- `game/effects/combat_effects.gd`, `game/effects/ability_effects.gd`, `game/effects/fx_pool.gd`,
  `game/effects/fx_particle.gd`, `game/effects/later_layout.gd` (comments)
- `game/effects/classes/class_drawer.gd`, `class_drawers.gd` (comments that name a deleted class)
- `game/world/world.gd`, `game/world/quest_story.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`
- `tests/acceptance/test_174_the_old_spell_effects_go.gd`, and its `.uid`
- `tests/acceptance/test_128_later_effects_seen.gd` and its `.uid` (deleted)
- `tests/acceptance/` tests 057, 076, 136 to 139, 143, 146, 147, 151, 153, 156, 158, 162, 163,
  `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd`, `tests/support/`: as R8 says
- `tests/acceptance/` test 107: the budget its heal-light assert reads, that word only
- Any other file under `game/`, `tools/` or `tests/` that names a deleted class: that line only,
  listed in the pull request
- `docs/architecture.md`, `docs/style-bible.md`, `docs/wiki/technical.html`,
  `docs/deepglow-roadmap.md`, `docs/wiki/roadmap.html`

## Open questions

None.
