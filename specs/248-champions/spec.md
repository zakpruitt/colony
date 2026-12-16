# 248 — Champions

- **Status:** provisional
- **Milestone:** Finds
- **Depends on:** 246
- **Pull request:** —

## Intent

Every chamber is the same handful of monsters, so there is nothing to look up for. Now and then one of
them is a champion: tougher, plainly marked, and worth a lot. It is the moment a player watching hopes for.

## Requirements

- **R1. One in forty.** Each ordinary monster placed in a chamber from an area's stage 2 on is a champion
  one time in 40, at most one a chamber. Guardians never are. The roll is on a stream of its own, so the
  monsters, their count and their places are what they would be without it.
- **R2. Tougher.** A champion has 4 times the health and 1.4 times the damage of its kind at its level.
- **R3. Worth it.** Killed, it pays 6 times its XP and gold, always drops the area's resource and 3 times
  as much, and rolls for its kind's charm and pet at ten times the chance. It counts as one kill.
- **R4. Told.** An encounter that begins with one reports `CHAMPION_MET` and its death `CHAMPION_SLAIN`
  (source: the monster; amount: its kind's place in `Content.monster_ids()`).
- **R5. Plainly marked.** In the world it stands in a slow, bright ring of its area's hot light, its lit
  lines glow hotter than its kind's, and a small crown mark stands by its health bar, which is a half
  longer. A monster beside it is drawn as before. It is drawn from its kind's own sheet.
- **R6. Said.** Met fresh, a callout over it (`Champion!`); slain fresh, the gains are drawn large and the
  journal has a line (`The party slew a champion Ghoul`). Stale, the line alone. The away report counts
  them.
- **R7. The pace holds.** With `docs/balance.md`'s flags, seeds 1 to 3, ten real hours: area openings
  within 15% of those without, gold and XP gained averaged within 15%. Over it, lower the numbers of R2
  or R3 and say which; the tables go in `docs/balance.md`.
- **R8. Saved.** A champion waiting or fighting when the game is saved is one after the load, if its
  chamber's monsters are; an older save loads.

## Interfaces

```gdscript
# sim/combat/combatant.gd:  var champion: bool = false
# sim/expedition/champions.gd
class_name Champions
const ONE_IN: int = 40
static func crown(monsters: Array[Combatant], area: AreaDef, stage: int, rng: SimRng) -> void
# SimEvent.Kind gains CHAMPION_MET, CHAMPION_SLAIN (at the end)
```

A recorded hash of a run that meets a champion moves: it is recorded again, in a commit of its own, with
the pull request showing that the same run with `ONE_IN` out of reach still gives the old number.

## Acceptance

`tests/acceptance/test_248_champions.gd`, one test a requirement, named for it; R1 over 100,000 rolls
within 10%, and the same chamber with and without; R3 compares a champion's kill with its kind's; R7 is
the measured table.

For Zak's playtest: whether 1 in 40 feels like a treat; whether the mark reads in a melee.

## Out of scope

New sheets, champions with abilities, named champions, packs, an order to hunt them, guardians.

## Paths

- `sim/expedition/`, `sim/combat/combatant.gd`, `sim/sim_event.gd`, `game/world/`, `game/entities/`,
  `game/effects/`, `game/hud/`, `game/save/`, `game/dev/`, `assets/sprites/effects/`,
  `assets/style/deepglow.txt`
- `tools/godot/`, `tools/tests/`
- `tests/acceptance/test_248_champions.gd`, `tests/support/`, and existing tests that record a hash, list
  every event kind, or count showcase moments, changed only that far and named in the pull request
- `docs/architecture.md`, `docs/balance.md`, `docs/wiki/`, `docs/guides/`

## Open questions

None.
