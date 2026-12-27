# 389 — One hero for each role

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 388
- **Pull request:** [#394](https://github.com/zakpruitt/colony/pull/394)

## Intent

The party becomes a tank, a damage hero, a support and a healer. This spec gives every class one of those four roles and
starts a new game with the first hero of each: the Knight, the Rogue, the Bard and the Cleric. The Mage, who started
until now, is found and recruited like the Tinker and the Witch Doctor. What each hero does in a fight changes in later
specs; here only the spots do.

## Requirements

- **R1. Four roles: Tank, Damage, Support and Healer.** The Knight is a tank, the Rogue and the Mage are damage, the
  Bard and the Tinker are support, and the Cleric and the Witch Doctor are healers. The line stands in that order, the
  tank in front. A hero's window names its role with that word, and `Striker` and `Caster` are nowhere in the game or
  the wiki.
- **R2. A new game starts with the Knight, the Rogue, the Bard and the Cleric,** in that order.
- **R3. The Mage is found and recruited.** Its artifact is the `Mage's Star Chart`, with a picture of its own, and its
  price 300 gold and 40 glowcaps.
- **R4. The three to find are equally easy to find:** the Mage's, the Tinker's and the Witch Doctor's artifacts are
  each in 5 caches of 100. The Tinker and the Witch Doctor cost what they do today.
- **R5. Whose strikes mend is said by the class, not by its role.** The Cleric's ordinary strike goes to a hurt ally,
  as today, and nobody else's does: the Witch Doctor is a healer and fights as it does now. A class whose strikes mend
  and whose healing is below 1 is refused.
- **R6. The game keeps its hours.** The Slime King has 16,500 health in place of 19,000. The new four reach every
  milestone of `tools/tests/runs/test_sim_hours.py` within its band of today's hour and inside its window. The table
  below is what the lead measured; the lane records the test's tables again from its own runs.
- **R7. A save from before is set aside.** `SAVE_VERSION` is 14; a save of version 13 is kept beside as `.refused` and
  a new game begins. Nothing is converted.

| Milestone, in real hours | Today | With this spec |
|---|---|---|
| The Slime King beaten | 0.353 | 0.367 |
| Level 10 | 0.376 | 0.389 |
| The Clay Colossus beaten | 2.118 | 2.216 |
| Level 24, every talent held | 2.707 | 2.775 |
| The Bone Lord beaten | 5.693 | 5.823 |
| The Deep Maw beaten | 12.360 | 12.817 |

Those are twelve seeds up to level 24 and three after it, as the test plays them. With the King at 19,000 the new four
beat him at 0.467 hours, a third later than today and outside his window. If the lane's own runs put a milestone
outside its band, it moves the King's health alone and says so.

## Interfaces

```gdscript
# sim/defs/hero_class_def.gd
enum Role { TANK, DAMAGE, SUPPORT, HEALER }
## Its ordinary strike goes to the most hurt ally below the healing threshold, before any enemy.
@export var strikes_mend: bool = false

# sim/party/party.gd
const STARTING_CLASSES: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]
```

`Combatant.role` is a hero's. A monster has none, and nothing asks for it: `from_monster` no longer sets one.

## Acceptance

In `tests/acceptance/test_389_one_hero_for_each_role.gd` unless said.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_four_roles` | each class's role and its word in the hero's window; two classes of every role but the tank, which has one; four heroes of four roles, given in any order, line up tank, damage, support, healer |
| R2 | `test_r2_a_new_game_starts_with_one_of_each` | the four, their order and their ids |
| R3 | `test_r3_the_mage_is_recruited` | the artifact's name, its own picture and the price; found in a cache, paid for, on the bench |
| R4 | `test_r4_as_easy_to_find` | the three chances; over many caches each of the three is found about as often as the others |
| R5 | `test_r5_only_the_cleric_strikes_to_mend` | with an ally hurt, the Cleric's strike heals it and the Witch Doctor's hits the enemy; `validate()` refuses a class that mends with no healing |
| R6 | `tools/tests/runs/test_sim_hours.py` | the tables, recorded again |
| R7 | `test_r7_an_older_save_is_set_aside` | a version-13 save is refused, kept as `.refused`, and a new game plays |

For Zak's playtest: the Star Chart's picture.

## Notes for the lane

- **Tests that stand on the Mage as a starter** are most of the work: some 200 files name it, many as hero 3. One that
  only needs "a hero at the back" takes the Bard, who is hero 3 now. One that needs the Mage puts it in the Rogue's
  place (Knight, Mage, Bard, Cleric): one of each role, which is all a save may hold after the next spec. One that
  needs the Mage and the Rogue together sets the party itself (`ColonyTest.stand_in`) and does not save it.
- The version is pinned in `test_093`, `test_096`, `test_109`, `test_112`, `test_140` and `test_227`.
  `tests/support/old_save.json` is made again as a version-14 save of the new four.
- The Slime King's health is pinned in `test_224` (`WALLS`), and the levels that lose to him and beat him in
  `test_224` R1 and R4b, `test_020` R5 and `test_036` R5 and R6: measure those again, and change `guardian_level` in
  `data/areas/` only if they say so.
- What takes the Mage for a starter in the game's own code: `game/ambience/ambience_demo.gd`, `game/dev/` (the
  showcase's moments, its stand-ins, `camp_preview.gd`), `tools/godot/wiki_scene.gd`, `tools/wiki_media.py`, and
  `test_sim_options.py` and `test_sim_saves.py` under `tools/tests/runs/`. A stand-in takes the place of the hero of
  its own role. The rune stone's moment is the Bard's.
- The Bard's artifact, its price and the lute's picture go: a starting class leaves those fields at their defaults.
- `docs/balance.md` gets a section with the hours before and after, as each spec that moves them adds.
- Every game in `tests/recorded/` that starts from a new party moves. The guardians' games are played at the levels
  the areas give.

## Out of scope

What any ability does, targeting, the taunt, the guardian's clock, the Heroes tab, the rule for who may be swapped
with whom, the second tank.

## Paths

- `sim/defs/hero_class_def.gd`, `sim/party/party.gd`, `sim/combat/battle.gd`, `sim/combat/combatant.gd`,
  `sim/simulation.gd` (the version), and comments in `sim/` that name the old roles
- `data/heroes/`, `data/monsters/slime_king.tres`, `data/areas/`
- `assets/sprites/ui/`
- `game/ui/windows/hero_window.gd`, `game/dev/`, `game/ambience/`
- `tests/`, `tools/tests/runs/`, `tools/wiki_media.py`, `tools/godot/wiki_scene.gd`
- `docs/architecture.md`, `docs/balance.md`, `docs/guides/`, `docs/combat/`, `docs/wiki/`
- `specs/389-one-hero-for-each-role/`

## Open questions

None.
