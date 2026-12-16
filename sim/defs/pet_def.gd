class_name PetDef
extends ContentDef
## A pet: a rare find that a monster drops, which goes down with the party and does one thing of
## its own in a fight, every so often. One .tres file per pet under res://data/pets.
##
## Its effect is aimed by the pet's own rule ([BattlePet]): one that helps lands on the standing
## hero with the lowest share of health, and only while one is hurt; one that hurts lands on the
## monster nearest the front hero.

## The pet's id in a fight: over every hero's, under [constant Expedition.FIRST_MONSTER_ID].
const COMBATANT_ID: int = 90
## Where a pet's sheet is baked, named for its id ([method sheet]).
const SHEETS_DIR: String = "res://assets/sprites/pets"

@export var id: StringName
@export var display_name: String
@export var description: String  # one short line, what it is
@export var order: int  # its place among the pets, lowest first
## The [MonsterDef] ids that drop it; [member one_in] beside them.
@export var monsters: Array[StringName] = []
## For each of [member monsters], in the same place: a kill drops it one in this many times.
@export var one_in: Array[int] = []
## Seconds from one use to the next.
@export var every: float = 0.0
## Seconds into a fight of the first use.
@export var at_start: float = 0.0
## What a use does.
@export var effect: AbilityEffect


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## The baked sheet the pet is drawn from, named for its id.
func sheet() -> String:
	return "%s/%s.png" % [SHEETS_DIR, id]


## One line per problem; empty when the pet is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(
		id, display_name, description, "description"
	)
	if not ResourceLoader.exists(sheet()):
		problems.append("sheet: no pet sheet at %s; draw and bake it" % sheet())
	if monsters.is_empty():
		problems.append("monsters is empty: nothing drops it")
	if monsters.size() != one_in.size():
		problems.append(
			"monsters has %d and one_in %d: one chance a monster" % [monsters.size(), one_in.size()]
		)
	for i: int in monsters.size():
		if Content.monster(monsters[i]) == null:
			problems.append("monsters[%d]: unknown monster '%s'" % [i, monsters[i]])
		elif monsters.find(monsters[i]) < i:
			problems.append("monsters[%d]: '%s' is in it twice" % [i, monsters[i]])
	for i: int in one_in.size():
		if one_in[i] < 1:
			problems.append("one_in[%d]: %d is below 1" % [i, one_in[i]])
	if every <= 0.0:
		problems.append("every %s is not above 0" % every)
	if at_start < 0.0:
		problems.append("at_start %s is negative" % at_start)
	if effect == null:
		problems.append("effect is missing: a pet does something")
	else:
		for problem: String in effect.validate():
			problems.append("effect: " + problem)
	return problems
