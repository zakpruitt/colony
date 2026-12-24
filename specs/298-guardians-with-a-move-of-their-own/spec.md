# 298 — Guardians with a move of their own, in the simulation

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 020, 024, 050, 124, 274
- **Pull request:** [#304](https://github.com/zakpruitt/colony/pull/304)

## Intent

A guardian fights by the same rules as a slime, only with more health: nothing it does is its own. After
this each of the four guardians has one signature move, an ability like a hero's, that it winds up for
long enough to be seen coming and that leaves the party something to live through: slowed, stunned,
weakened or burning. A fight with a guardian is then a different fight in each area, and a party that
brings a shield or a healer feels it. This spec is the rules and the data; how the move looks is the
next spec's. Guardians fall about when they do today.

## Requirements

- **R1. A monster can have abilities.** `MonsterDef` lists ability ids, as `HeroClassDef` does. A monster
  met in a fight holds those abilities and uses them by the rules a hero's abilities follow (cooldown,
  wind-up, aim, reach, conditions, effects, statuses), aimed at the heroes. A monster with none fights
  exactly as today: the state hash of a run in which no guardian is met is unchanged.
- **R2. They are data of their own.** A monster's ability is an `AbilityDef` resource under
  `data/monster_abilities/`. `Content.ability(id)` finds it; `Content.ability_ids()` still lists exactly
  the heroes' 32, and `Content.monster_ability_ids()` lists the monsters'. An id is unique across both
  folders, and `MonsterDef.validate()` refuses an id that names no monster ability. A monster's ability
  has no augments.
- **R3. Each guardian has one signature.** Names and ideas are fixed; every number is tunable data, and
  the lane sets them inside R5's bands. None is ready as the fight starts.

  | Guardian | Signature | What it does |
  |---|---|---|
  | Slime King | Royal Slam | After a wind-up of about 1.5 s, hits every hero within 2 tiles hard and leaves each SLOWED for some seconds |
  | Clay Colossus | Quake | After about 2 s, hits every hero wherever it stands and STUNS those within 2 tiles for about 1.5 s |
  | Bone Lord | Grave Chill | After about 1.5 s, hits every hero and leaves each WEAKENED for some seconds |
  | Deep Maw | Ember Breath | After about 1.5 s, leaves every hero BURNING for some seconds (a guardian fights alone and no hero passes it, so every hero is in front of it) |

  A signature comes round every 8 to 12 seconds, so a 90-second fight holds several.
- **R4. It is told as any ability is.** A signature gives `ABILITY_STARTED` (with its wind-up) and
  `ABILITY_USED` with the guardian as the source and the ability's id, and its statuses give
  `STATUS_BEGAN` on the heroes, as a hero's ability does on a monster. A guardian stunned or killed in
  its wind-up does not land the move.
- **R5. Guardians fall about when they do.** The guardians' own strikes are made lighter (data) so that,
  over seeds 1 to 3 of `python tools/dev.py sim --minutes=1200 --winding --travel --buy-upgrades
  --spend-talents`, the hour each `guardian_beaten` and each area's opening is reached moves by at most
  8 % from the unchanged code, and no later milestone of `docs/balance.md` by more than 5 %. The bands are on the mean of the three seeds, as `docs/balance.md` judges its own; no one seed moves a
  guardian by more than 12 %, and the page and the test carry each seed's numbers. The test may run past
  1200 minutes, to where the Deep Maw falls. Within that,
  a signature is worth feeling: over a guardian fight the party wins, at least a fifth of the damage the
  heroes take comes from the signature and what it leaves.
- **R6. The game does not stumble on it.** With no new look, the running game plays a guardian fight
  with signatures without an error: the name of the move shows over the guardian as an ability's name
  shows over a hero, a hero's status marks and frame icons show what was put on it, and the tally, the
  journal and the away report count the fight as before.
- **R7. The wiki and the balance page say so.** `docs/wiki/monsters.html` ("Guardians in a fight", and
  each guardian's row) names each signature and its numbers; `docs/wiki/combat.html` where it says how a
  guardian fights; `docs/balance.md` gets the run of R5.

## Interfaces

```gdscript
# sim/defs/monster_def.gd
## The ids of the abilities this monster fights with, in the order it tries them; empty for most.
@export var abilities: Array[StringName] = []

# sim/defs/content.gd
## Every monster ability's id, sorted.
static func monster_ability_ids() -> Array[StringName]
```

The four ids are `royal_slam`, `quake`, `grave_chill` and `ember_breath`: the next spec draws them by
these names. `AbilityDef.move` is a view hint for a hero's body; what a monster's ability carries there
(a name in `MOVES`, or nothing, with the data check following) is the lane's choice, and no rule reads it.

## Acceptance

`tests/acceptance/test_298_guardians_with_a_move_of_their_own.gd`; R5 in `tools/tests/godot/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_monster_uses_its_abilities` | A monster given an ability uses it on a hero after its cooldown and wind-up; a monster with none gives no ability event, and a run that meets no guardian hashes as before |
| R2 | `test_r2_monster_abilities_are_their_own_data` | The four are found by `Content.ability`; `ability_ids()` has 32; a monster naming an unknown id, or a hero's ability, fails `validate()` |
| R3 | `test_r3_each_guardian_has_its_signature` | For each guardian, a fight held long enough: the signature lands, on whom the table says, leaving the status the table says; and never in the fight's first seconds |
| R4 | `test_r4_a_signature_is_told` | The events, in order, with source and id; a guardian killed in its wind-up gives no `ABILITY_USED` |
| R5 | `test_298_guardians_fall_when_they_did.py` | The milestones' hours against numbers written in the test from the unchanged code, inside the bands; the signature's share of damage taken |
| R6 | `test_r6_the_game_plays_it` | A `Main` in a guardian fight stepped through two signatures: no error, the move's name shown over the guardian, a status icon on a hero's frame |
| R7 | reviewer | The pages read true |

For Zak's playtest: whether each signature is noticed without its look, and whether a guardian is still
beaten when it should be.

## Out of scope

- Any new look, sound, pose or effect for a signature: the next spec's.
- Abilities for ordinary monsters and champions; a second move or phases for a guardian.
- New statuses, new effect kinds, or a change to a hero's ability.
- The guardians' health, XP, gold and drops.

## Paths

- `sim/defs/monster_def.gd`, `sim/defs/content.gd`, `sim/defs/def_checks.gd`, `sim/defs/ability_def.gd`
  (its check only), `sim/combat/`
- `data/monster_abilities/` (new), `data/monsters/slime_king.tres`, `clay_colossus.tres`,
  `bone_lord.tres`, `deep_maw.tres`
- `game/` only where an ability's event from a monster would otherwise fail or show nothing sensible
  (R6): a guard or a name, never a new look, and nothing under `game/effects/classes/`
- `tests/acceptance/test_298_guardians_with_a_move_of_their_own.gd`,
  `tools/tests/godot/test_298_guardians_fall_when_they_did.py` (new; it starts Godot)
- Any existing test that fails only because a guardian now uses an ability, holds a status-giving
  monster, or strikes more lightly may follow it; the pull request lists each and why. Tests that pin
  the guardians' numbers or the milestones (`grep -rn "slime_king\|guardian_beaten" tests tools/tests`)
  are among them.
- `tools/dev.py` and `tools/godot/` only if the `sim` summary needs a number R5's test reads
  (then `tools/tests/test_140_sim_summary.py`'s `SUMMARY_KEYS` follows)
- `docs/wiki/monsters.html`, `docs/wiki/combat.html`, `docs/balance.md`, `docs/architecture.md`,
  `docs/guides/simulation.md`

## Open questions

None.
