class_name CharmDef
extends ContentDef
## A charm: a keepsake one kind of monster drops rarely. A hero wears one, and it gives that hero
## a trick, its [member ability], a passive of one effect. Found again it grows stronger: its rank
## comes from how many times it was found ([method rank_at]), and each rank after the first adds
## [member per_rank] to what [member grows]. One .tres file per charm under res://data/charms.

## What a rank adds to: the passive's chance; the effect's multiplier, or a status's amount; or
## the seconds its status lasts.
enum Grows { CHANCE, POWER, SECONDS }

## The highest rank; a charm found [method finds_for] it times drops no more.
const HIGHEST_RANK: int = 5
## The finds in all each rank is reached at, rank 1 first.
const _FINDS: Array[int] = [1, 3, 6, 10, 15]

@export var id: StringName
@export var display_name: String
@export var description: String  # one line, what it does, with no number
@export var order: int  # its place among the charms, lowest first
## The [MonsterDef] id that drops it, and one in how many of its kills does.
@export var monster: StringName
@export var one_in: int = 500
## What it does at rank 1: a passive of one effect, whose id and display name are the charm's.
@export var ability: AbilityDef
@export var grows: Grows = Grows.CHANCE
## What each rank after the first adds to what [member grows].
@export var per_rank: float = 0.0

## The ability at each rank, made the first time it is asked for: index rank - 1.
var _ranked: Array[AbilityDef] = []


## The rank of a charm found [param finds] times in all: 0 for none, at most
## [constant HIGHEST_RANK].
static func rank_at(finds: int) -> int:
	var rank: int = 0
	for needed: int in _FINDS:
		if finds >= needed:
			rank += 1
	return rank


## The finds in all rank [param rank] is reached at: 0 for rank 0 or below; the highest rank's
## past it.
static func finds_for(rank: int) -> int:
	if rank <= 0:
		return 0
	return _FINDS[mini(rank, HIGHEST_RANK) - 1]


## What the charm does at [param rank] (1 to [constant HIGHEST_RANK]; others are held to it): the
## ability, with what [member grows] raised by [member per_rank] a rank after the first. Kept once
## made: asking again allocates nothing. The stored ability is never changed.
func ability_at(rank: int) -> AbilityDef:
	var at: int = clampi(rank, 1, HIGHEST_RANK)
	if _ranked.is_empty():
		_ranked.resize(HIGHEST_RANK)
	if _ranked[at - 1] == null:
		_ranked[at - 1] = _made(at)
	return _ranked[at - 1]


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the charm is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(
		id, display_name, description, "description"
	)
	if Content.monster(monster) == null:
		problems.append("monster: unknown monster '%s'" % monster)
	else:
		for other_id: StringName in Content.charm_ids():
			if other_id != id and Content.charm(other_id).monster == monster:
				problems.append("monster: '%s' drops %s already" % [monster, other_id])
	if one_in < 1:
		problems.append("one_in %d is below 1" % one_in)
	if per_rank == 0.0:
		problems.append("per_rank is 0: a rank adds nothing")
	problems.append_array(_ability_problems())
	return problems


## The problems of [member ability], at rank 1 and at the highest.
func _ability_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if ability == null:
		problems.append("ability is missing: a charm does something")
		return problems
	if ability.is_action():
		problems.append("ability is an action, not a passive")
	if ability.id != id or ability.display_name != display_name:
		problems.append("ability: its id and display name are not the charm's")
	if ability.effects.size() != 1:
		problems.append("ability has %d effects, not 1" % ability.effects.size())
	var own: PackedStringArray = ability.validate()
	for problem: String in own:
		problems.append("ability: " + problem)
	if own.is_empty() and ability.effects.size() == 1:
		for problem: String in _made(HIGHEST_RANK).validate():
			problems.append("ability at rank %d: %s" % [HIGHEST_RANK, problem])
	return problems


## The ability at [param rank], made anew.
func _made(rank: int) -> AbilityDef:
	if rank <= 1 or ability == null or ability.effects.size() != 1:
		return ability
	var added: float = per_rank * (rank - 1)
	var made: AbilityDef = ability.duplicate()
	var effect: AbilityEffect = ability.effects[0].duplicate()
	match grows:
		Grows.CHANCE:
			made.chance += added
		Grows.POWER:
			if effect.does == AbilityEffect.Does.STATUS:
				effect.amount += added
			else:
				effect.multiplier += added
		Grows.SECONDS:
			effect.seconds += added
	made.effects = [effect]
	return made
