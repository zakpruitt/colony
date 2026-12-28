class_name HeroClassDef
extends ContentDef
## A hero class: the numbers a level-1 hero of this class fights with, and how
## they grow per level. One .tres file per class under res://data/heroes.

## What a class is in a party of four; the line stands in this order, the tank in front.
enum Role { TANK, DAMAGE, SUPPORT, HEALER }

## How many abilities a class that lists them lists.
const ABILITIES: int = 4
## The numbers that may be 0 and never less.
const NOT_NEGATIVE: Array[StringName] = [
	&"health_per_level", &"damage_per_level", &"heal_per_level", &"armor", &"windup", &"heal_power"
]

@export var id: StringName
@export var display_name: String
@export var role: Role
@export var max_health: int
@export var damage: int
@export var armor: int
## Seconds from a strike to the next wind-up: strikes come [member windup] further apart than this.
@export var attack_interval: float
@export var windup: float  # seconds before a strike lands or launches
@export var attack_range: float  # tiles
@export var move_speed: float  # tiles per second
@export var crit_chance: float  # 0 to 1
@export var heal_power: int  # 0 for classes that do not heal
## Its ordinary strike goes to the most hurt ally below the healing threshold, before any enemy.
@export var strikes_mend: bool = false
@export var health_per_level: int
@export var damage_per_level: int
@export var heal_per_level: int  # 0 for classes that do not heal
## The class's natural microskill, and the hero level its heroes learn their skill at: exactly one
## of each ([method natural_skill], [method skill_level]).
@export var microskills: Array[StringName] = []
@export var microskill_levels: Array[int] = []
## A class not in [constant Party.STARTING_CLASSES] is recruited: its artifact, found in a cache,
## brings its hero to camp, and its request (gold, and optionally a count of one resource) is
## the price that recruits it. A starting class leaves all of these at their defaults.
@export var artifact_name: String = ""
## A picture id; &"" for the shared placeholder.
@export var artifact_picture: StringName = &""
## The chance, per cache opened, that the artifact is in it: at most 1. At 0 no cache holds it and
## the class is not in play ([method in_play]).
@export var artifact_chance: float = 0.0
@export var recruit_gold: int = 0
## A [ResourceDef] id, or &"" for none.
@export var recruit_resource: StringName = &""
@export var recruit_resource_count: int = 0
## The class whose pictures and sheet this class's heroes are drawn with until it has its own;
## &"" for its own.
@export var looks_like: StringName = &""
## The class's abilities, as [AbilityDef] ids: exactly [constant ABILITIES] actions, each with its
## tree of augments, the first known from the start (see [AbilityTree]), or none for a class still
## being built ([method is_finished]). An ability belongs to one class only.
@export var abilities: Array[StringName] = []
## The [AreaDef] id of the area this class's heroes bring more from on a gathering trip
## ([method Gathering.has_knack]); &"" for none.
@export var knack: StringName = &""


## The class this class's heroes are drawn as: [member looks_like], or its own id.
func look() -> StringName:
	return id if looks_like == &"" else looks_like


## Whether the game may hand this class out: a new game starts with it, or a cache may hold its
## artifact.
func in_play() -> bool:
	return Party.STARTING_CLASSES.has(id) or artifact_chance > 0.0


## Whether it has its four abilities; one that has none is still being built.
func is_finished() -> bool:
	return abilities.size() == ABILITIES


## The class's natural microskill: what a new hero of it holds; &"" for a class with none.
func natural_skill() -> StringName:
	return microskills[0] if not microskills.is_empty() else &""


## The level a hero of this class learns its skill at.
func skill_level() -> int:
	return microskill_levels[0] if not microskill_levels.is_empty() else 1


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the class is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.combat_problems(
		id, display_name, max_health, damage, attack_interval, attack_range, move_speed, crit_chance
	)
	problems.append_array(DefChecks.negative_problems(self, NOT_NEGATIVE))
	if strikes_mend and heal_power < 1:
		problems.append("heal_power %d is below 1 for a class whose strikes mend" % heal_power)
	if microskills.size() != 1:
		problems.append("microskills has %d entries, not 1" % microskills.size())
	if microskill_levels.size() != 1:
		problems.append("microskill_levels has %d entries, not 1" % microskill_levels.size())
	for i: int in mini(microskills.size(), microskill_levels.size()):
		if Content.microskill(microskills[i]) == null:
			problems.append("microskill %s does not exist" % microskills[i])
		if microskill_levels[i] < 1:
			problems.append(
				"microskill %s level %d is below 1" % [microskills[i], microskill_levels[i]]
			)
	_check_look(problems)
	_check_abilities(problems)
	if knack != &"" and Content.area(knack) == null:
		problems.append("knack: %s is not an area" % knack)
	if not Party.STARTING_CLASSES.has(id):
		_check_request(problems)
	return problems


## A look must be a class that is drawn as itself.
func _check_look(problems: PackedStringArray) -> void:
	if looks_like == &"":
		return
	var other: HeroClassDef = Content.hero_class(looks_like)
	if other == null:
		problems.append("looks_like: %s is not a hero class" % looks_like)
	elif other.looks_like != &"":
		problems.append("looks_like: %s itself looks like %s" % [looks_like, other.looks_like])


## The abilities are [constant ABILITIES] actions with trees, each of no other class, or none while
## the class is not in play.
func _check_abilities(problems: PackedStringArray) -> void:
	if abilities.is_empty():
		if in_play():
			problems.append("abilities: none, for a class that is in play")
		return
	if abilities.size() != ABILITIES:
		problems.append("abilities: %d listed, not %d" % [abilities.size(), ABILITIES])
	for i: int in abilities.size():
		var ability_id: StringName = abilities[i]
		if abilities.find(ability_id) < i:
			problems.append("abilities: %s is listed twice" % ability_id)
			continue
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			problems.append("abilities: %s is not an ability" % ability_id)
			continue
		if not ability.is_action():
			problems.append("abilities: %s is a passive" % ability_id)
		if ability.augments.size() != AbilityDef.AUGMENTS:
			problems.append(
				(
					"abilities: %s has %d augments, not %d"
					% [ability_id, ability.augments.size(), AbilityDef.AUGMENTS]
				)
			)
		problems.append_array(DefChecks.idle_problems(ability, heal_power))
		for other_id: StringName in Content.hero_class_ids():
			if other_id != id and Content.hero_class(other_id).abilities.has(ability_id):
				problems.append("abilities: %s is %s's too" % [ability_id, other_id])


## The artifact and the request of a class that is recruited.
func _check_request(problems: PackedStringArray) -> void:
	if artifact_name.is_empty():
		problems.append("artifact_name: empty for a class that is recruited")
	if artifact_chance < 0.0 or artifact_chance > 1.0:
		problems.append("artifact_chance: %s is not from 0 to 1" % artifact_chance)
	if recruit_gold < 1:
		problems.append("recruit_gold: %d is below 1" % recruit_gold)
	if recruit_resource != &"" and Content.resource_def(recruit_resource) == null:
		problems.append("recruit_resource: %s is not a resource" % recruit_resource)
	if recruit_resource_count < 0:
		problems.append("recruit_resource_count: %d is below 0" % recruit_resource_count)
	elif recruit_resource == &"" and recruit_resource_count > 0:
		problems.append("recruit_resource_count: %d of no resource" % recruit_resource_count)
	elif recruit_resource != &"" and recruit_resource_count == 0:
		problems.append("recruit_resource_count: 0 of %s" % recruit_resource)
