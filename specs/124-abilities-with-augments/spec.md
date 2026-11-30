# 124 — Abilities with augments, in the simulation

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 050, 051, 109
- **Pull request:** [#122](https://github.com/zakpruitt/colony/pull/122)

## Intent

Zak wants each class to have four abilities and each ability its own small tree of augments that make
it do more (a second cut, a wider burst, a burn left behind), bought with a point a level. Today a
talent node *is* an ability: nothing can change another ability. This spec adds the shapes and rules
that design needs (an augment, a class's four abilities, the points) and proves them on made-up data.
No class uses them yet, so the game plays exactly as it does.

## Requirements

- **R1.** Nothing the game does changes. Every `data/` file is as it was, no hero class lists abilities,
  and `python tools/dev.py sim --seed=7 --minutes=10 --spend-talents` prints the summary it prints on
  `dev` before the lane (the lane records it first and quotes both in the pull request).
- **R2.** An ability may hold augments, each with an id, a name, a one-line description, the id of the
  augment it needs (or none) and what it changes. The data check fails, naming the ability and the
  augment, when: an ability has augments but not exactly 5; two share an id; one needs an augment that
  is not in the same ability, or itself, or the needs form a loop; one changes nothing; an effect it
  adds fails `AbilityEffect.validate()` or lands on the wrong side for its ability.
- **R3.** An augment changes its ability in two ways only: it adds effects, applied after the ability's
  own in the order the augments stand in the ability; and it widens every effect of the ability that
  has a radius above 0 by a number of tiles. `AbilityDef.augmented(taken)` gives the ability with the
  taken augments applied: an ability with the same id and fields, the longer effect list and the wider
  radii. With nothing taken it gives the ability itself. An id in `taken` that is not one of its
  augments is ignored. The stored ability is never changed (asking twice gives equal answers).
- **R4.** A hero class may list its abilities. The data check fails when the list is neither empty nor
  exactly 4 ids, when an id is not an ability, is listed twice or is a passive, or when a listed ability
  does not have 5 augments. An ability may be listed by one class only.
- **R5.** A class's nodes are its abilities after the first (3) and every augment (20): 23 in all. A
  node's id is the ability's id, or `<ability id>.<augment id>`. `AbilityTree.open` answers which nodes
  may be taken next: an ability not yet known; an augment whose ability is known, that is not taken,
  and whose needed augment (if any) is taken. The first ability is known from the start and is never a
  node.
- **R6.** Points come from levels alone: `AbilityTree.points_at(level)` is `level - 1`, at most 23, so
  the last node is paid for at level 24. `AbilityTree.paragon_points_at(level)` is `level - 24`, never
  below 0. Both numbers follow from the node count, not from constants of their own.
- **R7.** `AbilityTree.loadout(class_def, taken)` gives the abilities a hero with those nodes fights
  with: the first ability and each taken ability, in the class's order, each `augmented` by its taken
  augments. A node id that is not one of the class's is ignored.

## Interfaces

```gdscript
# sim/defs/augment_def.gd
class_name AugmentDef
extends Resource
## One node of an ability's tree. A sub-resource of its AbilityDef.
@export var id: StringName
@export var display_name: String
@export var description: String  # one line
@export var needs: StringName  # an augment of the same ability, or empty
@export var adds: Array[AbilityEffect] = []
@export var widens: float = 0.0  # tiles

# sim/defs/ability_def.gd
const AUGMENTS: int = 5
@export var augments: Array[AugmentDef] = []
func augment(augment_id: StringName) -> AugmentDef
func augmented(taken: Array[StringName]) -> AbilityDef

# sim/defs/hero_class_def.gd
const ABILITIES: int = 4
@export var abilities: Array[StringName] = []

# sim/party/ability_tree.gd
class_name AbilityTree
extends RefCounted
static func nodes(class_def: HeroClassDef) -> Array[StringName]
static func open(class_def: HeroClassDef, taken: Array[StringName]) -> Array[StringName]
static func points_at(level_number: int) -> int
static func paragon_points_at(level_number: int) -> int
static func loadout(class_def: HeroClassDef, taken: Array[StringName]) -> Array[AbilityDef]
```

`points_at` and `paragon_points_at` take no class: every class has 23 nodes (R4), and the count is
`HeroClassDef.ABILITIES - 1 + HeroClassDef.ABILITIES * AbilityDef.AUGMENTS`.

## Acceptance

In `tests/acceptance/test_124_abilities_with_augments.gd`. The abilities and the class are built in the
test (`AbilityDef.new()`, `HeroClassDef.new()`); where a rule looks an id up in `Content`, the test uses
abilities that exist and gives them augments on a duplicate.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_no_class_lists_abilities_and_no_ability_has_augments` | True of every class and ability in `data/`; the sim summary is in the pull request |
| R2 | `test_r2_an_augment_tree_that_is_wrong_is_refused` | A sound five validates; each of the seven mistakes gives a problem naming the augment |
| R3 | `test_r3_an_augment_adds_effects_and_widens` | Two taken of five: the effects are the base's then theirs in the ability's order, a radius 1.5 effect is 2.5, a radius 0 effect stays 0; nothing taken returns the same object; an unknown id changes nothing; the stored ability still has its own effects |
| R4 | `test_r4_a_class_lists_four_abilities_or_none` | None and four validate; three, a repeat, a passive, a missing id and an ability with no augments each give a problem |
| R5 | `test_r5_what_may_be_taken_next` | At the start: abilities 2 to 4 and the first ability's augments that need nothing; an augment with a need opens when it is taken; a taken node is not offered; all 23 taken offers nothing |
| R6 | `test_r6_a_point_a_level_then_paragon` | Levels 1, 2, 24, 25, 40 give 0, 1, 23, 23, 23 points and 0, 0, 0, 1, 16 paragon points |
| R7 | `test_r7_a_hero_fights_with_what_it_has_taken` | Nothing taken: the first ability alone, unchanged; ability 3 and two of its augments taken: first and third, in class order, the third with its added effects; an augment of an ability not known adds nothing |

## Out of scope

- Any content: no file under `data/` changes. The 32 abilities and their trees are later lanes.
- `Hero`, `Simulation`, saves, events, `TalentTreeDef`, paths and ranks: a later lane makes the switch
  and deletes them.
- Effects that land later, repeat, or stay on the floor: the next spec.
- Anything on screen, the wiki's game pages, `tools/dev.py`.
- Stat-only augments (more damage, shorter cooldown): Zak wants every augment to be something seen.

## Paths

- `sim/defs/augment_def.gd`, `sim/defs/augment_def.gd.uid`
- `sim/defs/ability_def.gd`
- `sim/defs/hero_class_def.gd`
- `sim/party/ability_tree.gd`, `sim/party/ability_tree.gd.uid`
- `tests/acceptance/test_124_abilities_with_augments.gd`, and its `.uid`
- `docs/architecture.md`
- `docs/standards.md`

## Open questions

None.
