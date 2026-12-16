# 248 — Champions in the simulation

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Finds
- **Depends on:** 246
- **Pull request:** [#247](https://github.com/zakpruitt/colony/pull/247)

## Intent

Every chamber is the same handful of monsters, so there is nothing to look up for. Now and then one of
them is a champion: tougher, plainly marked, and worth a lot. It is the moment a player watching hopes for.
This is the simulation's half and shows nothing; 249 marks them on screen.

## Requirements

- **R1. One in forty.** Each ordinary monster placed in a chamber from an area's stage 2 on is a champion
  one time in 40, at most one a chamber. Guardians never are. The roll is on a stream of its own, so the
  monsters, their count and their places are what they would be without it.
- **R2. Tougher.** A champion has 4 times the health and 1.4 times the damage of its kind at its level.
- **R3. Worth it.** Killed, it pays 3 times its kind's gold and 2 times its XP, always drops the area's
  resource and 2 times as much, and rolls for its kind's charm and pet at ten times the chance. It counts
  as one kill.
- **R4. Told.** An encounter that begins with one reports `CHAMPION_MET` and its death `CHAMPION_SLAIN`
  (source: the monster; amount: its kind's place in `Content.monster_ids()`).
- **R5. The pace holds.** With `docs/balance.md`'s flags, seeds 1 to 3, ten real hours: area openings
  within 15% of those without, gold and XP gained averaged within 15%. Over it, lower the numbers of R2
  or R3 and say which; the tables go in `docs/balance.md`.
  Over 300 hours, by the command of 244's table, seeds 1 to 3: the Colony is maxed at 225 to 290 hours on
  average and on no seed more than 10 hours outside that, and all eight reach level 100 no more than 10
  hours sooner on average than 244's 216.29. (A seed moves by 15 hours or more on any small change, so the
  average is what is held.) What was tried, for the table: gold and XP at 5, at 4, and at 3 and 2, with the
  resource at 3 times, all bring seed 3 to about 219; at 3 and 2 with the resource once, seed 1 is not
  maxed in 300 hours.
- **R6. Saved.** A champion waiting or fighting when the game is saved is one after the load, if its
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
within 10%, and the same chamber with and without; R3 compares a champion's kill with its kind's; R5 is
the measured table.

## Out of scope

New sheets, champions with abilities, named champions, packs, an order to hunt them, guardians. Anything under `game/`
(249): until then a champion is drawn as its kind is, with its own health bar.

## Paths

- `sim/expedition/`, `sim/combat/combatant.gd`, `sim/sim_event.gd`
- `tools/godot/`, `tools/tests/`
- `tests/acceptance/test_248_champions.gd`, `tests/support/`, and existing tests that record a hash, list
  every event kind, changed only that far and named in the pull request
- `tests/acceptance/test_049_areas.gd` (R2 and R10: a champion's health and damage are its kind's times R2's
  numbers, any other's are its kind's)
- `tests/acceptance/test_052_resources.gd` (a champion's drop is exactly 3 times `amount_at`, any other's
  is `amount_at`) and `test_052_resources_kept.gd` (R10's rank on seed 3, with champions' glowcaps)
- `docs/architecture.md`, `docs/balance.md`, `docs/wiki/monsters.html`, `docs/guides/simulation.md`

## Open questions

None.
