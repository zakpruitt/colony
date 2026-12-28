class_name MonsterDef
extends ContentDef
## A monster: the numbers it fights with at [member base_level] and what it is worth. Where it
## lives is the areas' to say ([AreaDef]). One .tres file per monster under
## res://data/monsters.

enum Size { SMALL, LARGE, BOSS }

## The numbers that may be 0 and never less.
const NOT_NEGATIVE: Array[StringName] = [&"gold_min", &"gold_max", &"xp", &"armor", &"windup"]

@export var id: StringName
@export var display_name: String
@export var size: Size
## The level its numbers are for. Met at a higher one it has more health and damage, by
## [constant Combatant.DEPTH_GROWTH] a level (a guardian's damage by
## [constant Combatant.GUARDIAN_DAMAGE_GROWTH]); below it, never less.
@export var base_level: int
@export var max_health: int
@export var damage: int
@export var armor: int
## Seconds from a strike to the next wind-up: strikes come [member windup] further apart than this.
@export var attack_interval: float
@export var windup: float  # seconds before a strike lands or launches
@export var attack_range: float  # tiles
@export var move_speed: float  # tiles per second
@export var crit_chance: float  # 0 to 1
@export var xp: int
@export var gold_min: int
@export var gold_max: int
## A guardian holds an area's way on at its guardian stages and never appears in an ordinary
## encounter.
@export var guardian: bool = false
## The share of its first damage a guardian's hits gain every [constant Battle.FURY_SECONDS] of a
## fight; 0 for the rest.
@export var fury: float = 0.0
## The ids of the abilities this monster fights with, in the order it tries them; empty for most.
@export var abilities: Array[StringName] = []


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the monster is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.combat_problems(
		id, display_name, max_health, damage, attack_interval, attack_range, move_speed, crit_chance
	)
	problems.append_array(DefChecks.negative_problems(self, NOT_NEGATIVE))
	if gold_min > gold_max:
		problems.append("gold_min %d is above gold_max %d" % [gold_min, gold_max])
	if base_level < 1:
		problems.append("base_level %d is below 1" % base_level)
	if guardian and fury <= 0.0:
		problems.append("fury %s is not above 0: a guardian's is" % fury)
	elif not guardian and fury != 0.0:
		problems.append("fury %s: only a guardian may have one" % fury)
	for ability_id: StringName in abilities:
		if not Content.monster_ability_ids().has(ability_id):
			problems.append("abilities: %s is not a monster ability" % ability_id)
	return problems
