# 250 — A refused save is kept

- **Status:** landed on dev (2026-12-17)
- **Milestone:** Finds
- **Depends on:** 014, 140
- **Pull request:** [#250](https://github.com/zakpruitt/colony/pull/250)

## Intent

A save the game can read but refuses (another version, a field that makes no sense) starts a new game, though
the backup beside it may be good, and within a minute autosaves write over the refused file. A colony of many
hours can be lost that way. The backup is to be tried first, and a refused file is to stay on disk for good.

## Requirements

- **R1. The backup is tried.** When `colony.save` is refused and `colony.save.bak` is one the game accepts,
  the game goes on from the backup, its time away counted from the backup's own stamp. When neither is
  accepted, a new game starts, as today.
- **R2. A refused file is kept.** Each file refused on starting is renamed beside the save, to
  `colony.save.refused`, or `colony.save.refused.2`, `.3` and so on when that name is taken. No save, and no
  later refusal, writes over one.
- **R3. Nothing else changes.** A good save loads as it does, whatever its backup is, and no file is renamed. A
  damaged file (not JSON) falls back to the backup as it does and is not set aside. The version stays 13, and
  nothing brings an older save forward.

## Interfaces

```gdscript
# game/save/save_store.gd
const REFUSED_SUFFIX: String = ".refused"
## The first of the save and its backup that is whole and that accepts(data) -> bool takes; an empty
## dictionary for neither. A whole file it refuses is set aside.
func read_accepted(accepts: Callable) -> Dictionary
```

## Acceptance

`tests/acceptance/test_250_a_refused_save_is_kept.gd`, one test for each requirement, through `Main`, R2's
saving several times and refusing twice.

## Out of scope

Telling the player on screen, loading a refused file by hand from a menu, mending or converting a save.

## Paths

- `game/save/save_store.gd`, `game/main.gd`
- `tests/acceptance/test_250_a_refused_save_is_kept.gd`
- `tests/acceptance/test_140_the_path_system_goes.gd` (it pins the refused file becoming the backup)
- `tests/colony_test.gd`, `tests/unit/test_colony_test.gd` (the files a test leaves, deleted)
- `tests/support/main_fixture.gd`, `tests/acceptance/test_235_ability_skins.gd` (they loaded saves the game
  refuses, and stood on the new game that followed)
- `docs/architecture.md`, `docs/wiki/`

## Open questions

None.
