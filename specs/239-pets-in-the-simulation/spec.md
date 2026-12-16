# 239 — Pets in the simulation

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Pets
- **Depends on:** 229
- **Pull request:** [#239](https://github.com/zakpruitt/colony/pull/239)

## Intent

Zak wants pets: rare finds, dropped as Terraria drops things, that join the party and do something
of their own. A new game has none. Three to begin with, each from one kind of monster and that
area's guardian, so an old area is worth going back to. This spec is the simulation's half and
shows nothing: the data, the drop, the pet in a fight, the save. 240 draws them, 241 tells of a
find and lets the player choose.

## Requirements

- **R1. A pet is data.** `data/pets/<id>.tres`, a `PetDef`: `id`, `display_name`, `description`,
  `order`, its drops (`monsters`, and beside it `one_in`: a drop is one in that many kills),
  `every` (seconds between two uses), `at_start` (seconds into a fight of the first) and `effect`,
  an `AbilityEffect`. `validate()` refuses a bad name or description (as other definitions), no
  drops, lists of unequal length, an unknown or repeated monster, a `one_in` below 1, an `every`
  of 0 or less, a negative `at_start`, and no effect. Pets are a kind of content
  (`Content.Kind.PETS`, ids by `order` then id).
- **R2. Three pets.** Every number is data:

  | Pet | Drops | What it does |
  |---|---|---|
  | `gloop` Gloop, a little slime | Slime 1 in 300, Slime King 1 in 15 | every 8 s, first at 2 s: the monster nearest the front hero is slowed for 4 s (`SLOWED`, 1.25: a quarter longer between its strikes) |
  | `wick` Wick, a lost grave-light | Wraith 1 in 1000, Bone Lord 1 in 15 | every 8 s, first at 4 s: the standing hero with the lowest share of health is healed 4% of its maximum; with nobody hurt it waits, and acts on the first tick somebody is |
  | `singe` Singe, a spark with legs | Fire imp 1 in 2000, Deep Maw 1 in 15 | every 6 s, first at 2 s: the monster nearest the front hero burns for 3 s, each second a quarter of the four heroes' mean damage as the fight began |

- **R3. A find.** Each monster killed rolls once for each pet it can drop that the colony has not
  found; a find reports `PET_FOUND` (source: the dead monster; target: the pet's place in
  `Content.pet_ids()`; amount: the monster's kind's in `Content.monster_ids()`), and the pet waits at camp. A found pet never drops again. A colony
  starts with none and no number of kills promises one. Away time rolls as play does. The roll's
  stream is forked from the expedition's under the pet, the monster's id **and the tick**: monster
  ids come round again (`Expedition.VISIT_SPAN`), and a roll by id alone would repeat a miss for
  ever. It draws nothing from any other stream.
- **R4. One goes down with the party.** `Simulation.pets.field(id)` applies on the next step:
  that pet, if found, goes with the party in place of any other; `&""` sends it back to camp. An
  unknown, unfound or already fielded pet does nothing. `PET_FIELDED` is reported (target: the
  pet's place, or -1 for none). It takes no hero's place. A fight keeps the pet it began with.
- **R5. In a fight it helps and is never in the way.** The pet is no fighter: it is in neither
  side's list, holds no ground, is aimed at by nobody, cannot be hurt, and changes neither when a
  fight ends nor who is said to have won. Its effect follows the rules heroes' do (the dead and
  the untouchable get nothing, a kill by it pays and drops as any kill). Each use reports
  `PET_ACTED` (source: `PetDef.COMBATANT_ID`; target: who it lands on), and the healing, damage
  and statuses that follow have that source. It acts only while a hero stands.
- **R6. Flavour, not power.** For seeds 1, 2 and 3, ten real hours of
  `sim --buy-upgrades --spend-talents --winding --travel`, with each pet fielded from the start
  (`--pet=ID`, which gives and fields it) and with none: each pet's gold gained, averaged over the
  seeds, is within 5% of none's. Over it, the lane lowers that pet's numbers in R2 (never the
  drops) and writes both tables in the pull request and `docs/balance.md`.
- **R7. Saved, and old saves load.** The save gains `pets`: `{"found": [ids in
  Content.pet_ids() order], "fielded": id or ""}`. The version stays 13: a save with no `pets`
  key loads with none. Refused by name, as other fields are: an unknown id (`pets.found[1]`), one
  listed twice, a fielded pet not found (`pets.fielded`).
- **R8. A game with no pet found is the game as it was.** Its state hash is what it was before
  this spec; a pet found or fielded adds a part. With one found and none fielded, every fight,
  reward and place is still as it was.

## Interfaces

```gdscript
# sim/defs/pet_def.gd
class_name PetDef  extends ContentDef
const COMBATANT_ID: int = 90   # over every hero's id, under Expedition.FIRST_MONSTER_ID

# sim/defs/content.gd
static func pet(id: StringName) -> PetDef
static func pet_ids() -> Array[StringName]

# sim/party/pets.gd: a field of Simulation with its own queue, as Wardrobe is
class_name Pets
var fielded: StringName        # &"" for none; read-only outside
func found() -> Array[StringName]
func has(id: StringName) -> bool
func field(id: StringName) -> void
func apply(tick: int) -> Array[SimEvent]   # in Simulation.step after wardrobe.apply

# sim/expedition/pet_finds.gd: PetFinds.on_kill(run, dead, def), as ResourceDrops.on_kill
# sim/combat/battle_pet.gd: the pet in one fight, held by Battle
# sim/pet_save.gd: write, read, check, as WardrobeSave
# SimEvent.Kind gains PET_FOUND, PET_FIELDED, PET_ACTED (at the end of the enum)
```

`Expedition`, `Battle` and `Simulation` are near their caps: they gain a field and a call, no
public method. A status finds its source with `Battle.combatant(status.source_id)`
(`BattleStatuses._work`), so the pet's must answer there after its use.

## Acceptance

`tests/acceptance/test_239_pets_in_the_simulation.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_pet_is_data` | each bad definition, on a copy, is refused; the ids' order |
| R2 | `test_r2_three_pets` | each pet's effect, its amount and its ticks, in a made fight; Wick waits while nobody is hurt |
| R3 | `test_r3_a_find` | over 200,000 rolls each chance is within 15% of its data; the same monster id on another tick rolls anew; a monster that drops none, and a pet already found, never drop one |
| R4 | `test_r4_one_goes_down` | fielded, swapped, sent back; unfound and unknown refused; a fight under way keeps its pet |
| R5 | `test_r5_never_in_the_way` | no monster ever aims at it; a party that falls has lost though the pet is there; a kill by burning pays |
| R6 | `tools/tests/godot/test_239_sim_pet.py` | `--pet` fields a pet and refuses an unknown one (the measured tables are the pull request's) |
| R7 | `test_r7_saved_and_old_saves_load` | a round trip, a save without the key, each refusal's wording |
| R8 | `test_r8_no_pet_no_change` | recorded hashes hold; found but not fielded, the expedition's hash is the same |

A recorded hash elsewhere that moves must be shown to come from a run that found a pet; any other
is a fault.

## Out of scope

- Anything on screen or heard (240, 241). No listener hears the new events yet.
- Pet levels, feeding, names the player gives, more than one fielded, duplicates, trading, buying,
  a pity count, a drop-rate upgrade.

## Paths

- `sim/defs/pet_def.gd`, `sim/defs/content.gd`, `sim/party/pets.gd`,
  `sim/expedition/pet_finds.gd`, `sim/expedition/expedition.gd`, `sim/combat/battle_pet.gd`,
  `sim/combat/battle.gd`, `sim/combat/battle_abilities.gd`, `sim/combat/battle_statuses.gd`,
  `sim/pet_save.gd`, `sim/simulation.gd`, `sim/sim_event.gd`
- `data/pets/`
- `tools/dev.py`, `tools/godot/run_sim.gd`, `tools/godot/validate_data.gd`,
  `tools/tests/godot/test_239_sim_pet.py`, `tools/tests/godot/test_140_sim_summary.py`
- `tests/acceptance/test_239_pets_in_the_simulation.gd`, `tests/support/`,
  `tests/unit/test_save_progress.gd`, `tests/acceptance/test_093_side_paths_and_caches.gd`
  (`SAVE_KEYS`), `test_072_content_table.gd`, `test_078_sim_base_types.gd`, and other existing
  tests that list every content kind, event kind or save key, changed only to hold the new ones
  and named in the pull request
- `docs/architecture.md`, `docs/standards.md` (a row: to add a pet), `docs/balance.md`, `docs/wiki/`

## Open questions

None.
