# 246 — Charms in the simulation

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Finds
- **Depends on:** 239, 245
- **Pull request:** [#245](https://github.com/zakpruitt/colony/pull/245)

## Intent

After the fourth area opens, near hour 7, nothing new is ever found, and no monster is worth hunting for
its own sake. A charm is a keepsake one kind of monster drops rarely. A hero wears one, and it gives that
hero a trick: never a plain stat. Found again it grows stronger, so every area stays worth a visit for a
hundred hours. This is the simulation's half; 247 shows it.

## Requirements

- **R1. A charm is data.** `data/charms/<id>.tres`, a `CharmDef`: `id`, `display_name`, `description`
  (one line, what it does, with no number), `order`, `monster`, `one_in`, `ability` (a passive
  `AbilityDef` of one effect, whose id and display name are the charm's), `grows` (`CHANCE`, `POWER` or
  `SECONDS`) and `per_rank`. `validate()` refuses: bad naming; an unknown monster, or one another charm
  names; `one_in` below 1; no ability, an action, or one not valid by its own `validate()`; more or fewer
  effects than one; `per_rank` 0; and an ability that is not valid at the highest rank (a chance over 1).
- **R2. Thirteen charms**, one for each monster that is no guardian. Numbers are at rank 1; the last
  column is what each rank after adds.

  | `id`, name | Monster | What it does | A rank adds |
  |---|---|---|---|
  | `jelly_bead` Jelly Bead | slime | struck, 15%: the striker is slowed (1.4) for 3 s | chance 5% |
  | `bat_ear` Bat Ear | cave_bat | struck, 10%: the wearer is nimble (0.5) for 2 s | chance 3% |
  | `silk_knot` Silk Knot | spider | every 6th strike: the one struck is weakened (0.8) for 3 s | 0.5 s |
  | `goblin_coin` Goblin Coin | goblin | on a kill: hasted (0.75) for 3 s | 0.5 s |
  | `mud_heart` Mud Heart | mud_golem | as a fight starts: a shield of 8% of maximum health for 8 s | 2% |
  | `hound_whistle` Hound Whistle | clay_hound | as a fight starts: hasted (0.7) for 4 s | 1 s |
  | `ogre_knuckle` Ogre Knuckle | ogre | on a crit: 0.5 damage around the one struck, 1.5 tiles | 0.125 |
  | `knucklebone` Knucklebone | skeleton | every 5th strike is 1.5 times as strong | 0.125 |
  | `ghoul_tooth` Ghoul Tooth | ghoul | a hit, 10%: the wearer heals 2% of maximum health | 0.5% |
  | `wraith_lantern` Wraith Lantern | wraith | below 30% health, once a fight: untouchable for 2 s | 0.5 s |
  | `imp_cinder` Imp Cinder | fire_imp | a hit, 12%: the one struck burns for 3 s, 0.3 damage a second | 0.075 |
  | `beetle_shard` Beetle Shard | crystal_beetle | struck, 15%: 0.6 damage back at the striker | 0.15 |
  | `horror_eye` Horror's Eye | deep_horror | a hit, 10%: the one struck is marked (1.2) for 4 s | chance 2% |

  Every `one_in` is 500. `order` is the order above.
- **R3. A find.** Each monster killed rolls once for its kind's charm while that charm is under its
  highest rank; the stream is forked from the expedition's under the charm, the monster's id and the
  tick, as `PetFinds` does, and draws from no other. Away time rolls as play does. A find reports
  `CHARM_FOUND` (source: the dead monster; target: the charm's place in `Content.charm_ids()`; amount:
  its rank now).
- **R4. Ranks.** A charm's rank is 1 to 5, reached at 1, 3, 6, 10 and 15 finds in all. A find that
  does not reach a rank still reports, with the rank unchanged, and is counted. At 15 it drops no more.
- **R5. Worn.** `Simulation.charms.wear(class_id, charm_id)` applies on the next step, for any class the
  colony has recruited, benched or not. A hero wears at most one and a charm is worn by at most one:
  wearing one another hero wears takes it from that hero; `&""` takes it off. An unknown class, an
  unfound charm or one that hero already wears does nothing. Each class whose charm changed reports
  `CHARM_WORN` (source: the hero's id, or -1 for a benched hero; target: the charm's place, or -1),
  the one it was taken from first.
- **R6. In a fight** the charm's ability is the wearer's last passive, after its loadout, by the rules
  every passive follows. A fight keeps the charms and ranks it began with. It counts as no talent, takes
  no point, and is in no ability tree. Its events carry the charm's id as `ability_id`.
- **R7. It moves the pace little.** `sim` gains `--charms`: whenever one of the four wears nothing and a
  charm found is unworn, the first such hero wears the first such charm. With the flags of
  `docs/balance.md`, seeds 1 to 3, ten real hours: no area opens more than 15% sooner than without, and
  gold gained, averaged, is within 10%. With `--charms=max` (the first four by `order` at rank 5 worn
  from the start) gold is within 20%. Over either, lower R2's numbers (never `one_in`) and say which.
  The pull request and `docs/balance.md` hold the tables and how many charms and finds each run had.
- **R8. Saved, and old saves load.** The save gains `charms`: `{"finds": {id: count}, "worn": {class:
  id}}`, the version unchanged; a save without it loads with none. Refused by name: an unknown charm or
  class, a count outside 1 to 15, a worn charm not found, a charm worn twice.
- **R9. A game with no charm found is the game as it was,** its hashes too. One found and not worn
  changes no fight. A recorded hash that moves must be shown to come from a run that wore or found one.
- **R10. The screen does not mind.** A charm's events in the played game raise no error and draw only
  what its hit, heal or status draws already (numbers, status icons). The Tally credits its damage to
  the charm by name.

## Interfaces

```gdscript
# sim/defs/charm_def.gd
class_name CharmDef  extends ContentDef
enum Grows { CHANCE, POWER, SECONDS }   # POWER: the effect's multiplier, or a status's amount
const HIGHEST_RANK: int = 5
static func rank_at(finds: int) -> int
static func finds_for(rank: int) -> int
func ability_at(rank: int) -> AbilityDef   # kept once made: asking again allocates nothing

# sim/defs/content.gd
static func charm(id: StringName) -> CharmDef
static func charm_ids() -> Array[StringName]
static func charm_of(monster: StringName) -> StringName   # &"" for none

# sim/party/charms.gd: a field of Simulation with its own queue, as Pets is
class_name Charms
func finds(id: StringName) -> int
func rank(id: StringName) -> int            # 0 while not found
func worn_by(class_id: StringName) -> StringName
func wearer(id: StringName) -> StringName   # the class, or &""
func wear(class_id: StringName, id: StringName) -> void
func give(id: StringName) -> bool           # one find; tools, tests and CharmFinds
func apply(tick: int) -> Array[SimEvent]

# sim/expedition/charm_finds.gd: CharmFinds.on_kill(run, dead, def), and rolls(...) as PetFinds has
# sim/charm_save.gd: write, read, check, as PetSave
# SimEvent.Kind gains CHARM_FOUND, CHARM_WORN (at the end)
```

`expedition.gd` is at its 750-line cap: it gains one field and one call, so something of its own moves
out first. `Simulation`, `Hero` and `Battle` gain no public method.

## Acceptance

`tests/acceptance/test_246_charms_in_the_simulation.gd`, one test a requirement, named for it:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_charm_is_data` | each refusal on a copy; the ids' order |
| R2 | `test_r2_thirteen_charms` | the table; each charm's effect lands in a made fight |
| R3 | `test_r3_a_find` | over 200,000 rolls the chance is within 15%; the same id on another tick rolls anew; a guardian drops none |
| R4 | `test_r4_ranks` | the rank at 1, 2, 3, 6, 10, 15 finds; none past 15; each rank's number |
| R5 | `test_r5_worn` | worn, taken off, taken from another, benched; every refusal |
| R6 | `test_r6_in_a_fight` | last after the loadout; a fight under way keeps what it began with |
| R7 | `tools/tests/godot/test_246_sim_charms.py` | the flag wears charms and refuses a bad value |
| R8 | `test_r8_saved_and_old_saves_load` | a round trip, a save without it, each refusal's wording |
| R9 | `test_r9_no_charm_no_change` | recorded hashes hold; found and unworn, the fights are the same |
| R10 | `test_r10_the_screen_does_not_mind` | a played fight with all four wearing one; the Tally's row |

## Out of scope

Pictures, windows, banners, the journal, the away report (247). Selling, trading, fusing, choosing a
trick, more than one worn, drop-rate upgrades, guardians' charms.

## Paths

- `sim/defs/charm_def.gd`, `sim/defs/content.gd`, `sim/party/charms.gd`, `sim/party/hero.gd`,
  `sim/party/party.gd`, `sim/expedition/`, `sim/charm_save.gd`, `sim/simulation.gd`, `sim/sim_event.gd`,
  `sim/combat/`, `data/charms/`
- `game/effects/`, `game/world/fight_moves.gd`, `game/ui/windows/tally_text.gd`: only what R10 needs
- `tools/dev.py`, `tools/godot/`, `tools/tests/`
- `tests/acceptance/test_246_charms_in_the_simulation.gd`, `tests/support/`,
  `tests/unit/test_save_progress.gd`, `test_072_content_table.gd`, `test_078_sim_base_types.gd`,
  `test_093_side_paths_and_caches.gd`, and other existing tests that list every content kind, event
  kind, save key or summary key, changed only that far and named in the pull request
- `docs/architecture.md`, `docs/standards.md`, `docs/balance.md`, `docs/wiki/`

## Open questions

None.
