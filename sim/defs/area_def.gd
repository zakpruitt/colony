class_name AreaDef
extends ContentDef
## A place in the labyrinth the party can work in: its own monsters and guardian, and
## stages that get harder from [member base_level]. One .tres file per area under res://data/areas.

@export var id: StringName
@export var display_name: String
## Where the area comes in the list of areas, lowest first.
@export var order: int
## The level of the area's first stage: stage s is level [code]base_level + s - 1[/code].
@export var base_level: int
## The monsters that live in the area.
@export var monsters: Array[StringName]
## The same length as [member monsters]: the first stage each appears at, 1 for at least one of
## them, as a stage with nobody on it is won by walking through.
@export var monster_stages: Array[int]
## The guardian that holds the area's way on.
@export var guardian: StringName
## The stage the guardian first stands at, a multiple of [constant Expedition.GUARDIAN_EVERY], as
## the goals on screen look for one only there; it stands again, stronger, every
## [constant Expedition.GUARDIAN_EVERY] stages after.
@export var guardian_stage: int
## The level a party is about when it first beats the guardian at [member guardian_stage]: its
## lowest hero's, measured in the balance runs. A later guardian adds the stages between.
@export var guardian_level: int
## The area whose guardian must be beaten to open this one; &"" for an area open from the start.
@export var opened_by: StringName
## The resource its monsters drop, a [ResourceDef] id.
@export var resource: StringName
## How many times over a kill's XP counts from [member deep_stage] on; 1 for an area that pays as
## its monsters do.
@export var deep_xp: float = 1.0
## How many times over a kill's gold counts there.
@export var deep_gold: float = 1.0
## The stage from which a kill counts all of [member deep_xp] and [member deep_gold], above
## [member guardian_stage]; 0 for an area with neither.
@export var deep_stage: int = 0


## The level of [param stage] in this area.
func level_at(stage: int) -> int:
	return base_level + stage - 1


## How many times over a kill's XP counts on [param stage]: once up to [member guardian_stage],
## evenly more on each stage after it, [member deep_xp] times from [member deep_stage] on.
func xp_times(stage: int) -> float:
	return lerpf(1.0, deep_xp, _deep_share(stage))


## How many times over a kill's gold counts on [param stage], rising as its XP does to
## [member deep_gold].
func gold_times(stage: int) -> float:
	return lerpf(1.0, deep_gold, _deep_share(stage))


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the area is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	if order < 1:
		problems.append("order %d is below 1" % order)
	if base_level < 1:
		problems.append("base_level %d is below 1" % base_level)
	if monsters.is_empty():
		problems.append("monsters is empty")
	if monsters.size() != monster_stages.size():
		problems.append(
			(
				"monsters (%d) and monster_stages (%d) are of different length"
				% [monsters.size(), monster_stages.size()]
			)
		)
	for i: int in monsters.size():
		var def: MonsterDef = Content.monster(monsters[i])
		if def == null:
			problems.append("monsters[%d]: unknown monster '%s'" % [i, monsters[i]])
		elif def.guardian:
			problems.append("monsters[%d]: '%s' is a guardian" % [i, monsters[i]])
	for i: int in monster_stages.size():
		if monster_stages[i] < 1:
			problems.append("monster_stages[%d] %d is below 1" % [i, monster_stages[i]])
	if monster_stages.slice(0, monsters.size()).find(1) == -1:
		problems.append("%s: monster_stages has no monster from stage 1" % id)
	var boss: MonsterDef = Content.monster(guardian)
	if boss == null:
		problems.append("guardian: unknown monster '%s'" % guardian)
	elif not boss.guardian or boss.size != MonsterDef.Size.BOSS:
		problems.append("guardian: '%s' is not a boss" % guardian)
	if guardian_stage < 1:
		problems.append("guardian_stage %d is below 1" % guardian_stage)
	elif guardian_stage % Expedition.GUARDIAN_EVERY != 0:
		problems.append(
			(
				"%s: guardian_stage %d is not a multiple of %d"
				% [id, guardian_stage, Expedition.GUARDIAN_EVERY]
			)
		)
	if guardian_level < 1:
		problems.append("guardian_level %d is below 1" % guardian_level)
	if opened_by != &"" and (opened_by == id or Content.area(opened_by) == null):
		problems.append("opened_by: unknown area '%s'" % opened_by)
	if Content.resource_def(resource) == null:
		problems.append("resource: unknown resource '%s'" % resource)
	problems.append_array(_deep_problems())
	return problems


## How far [param stage] is from [member guardian_stage] to [member deep_stage]: 0 up to the first,
## 1 from the second on, and 0 everywhere in an area with no deep pay.
func _deep_share(stage: int) -> float:
	if deep_stage <= guardian_stage:
		return 0.0
	return clampf(float(stage - guardian_stage) / (deep_stage - guardian_stage), 0.0, 1.0)


## The problems of the deep pay: an area has its stage and both its factors, or none of the three.
func _deep_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	if deep_stage == 0 and deep_xp == 1.0 and deep_gold == 1.0:
		return problems
	if deep_stage <= guardian_stage:
		problems.append(
			(
				"%s: a deep pay, but deep_stage %d is not above guardian_stage %d"
				% [id, deep_stage, guardian_stage]
			)
		)
	if deep_xp <= 1.0:
		problems.append("%s: a deep pay, but deep_xp %s is not above 1" % [id, deep_xp])
	if deep_gold <= 1.0:
		problems.append("%s: a deep pay, but deep_gold %s is not above 1" % [id, deep_gold])
	return problems
