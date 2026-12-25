class_name DefChecks
extends RefCounted
## The validation rules definitions share: naming, and the fighting numbers of hero classes and
## monsters, and what of a class's abilities can do nothing.

## Statuses that pay once each whole second, so one that lasts less pays nothing.
const _BY_THE_SECOND: Array[AbilityEffect.Status] = [
	AbilityEffect.Status.BURNING,
	AbilityEffect.Status.BLEEDING,
	AbilityEffect.Status.MENDING,
	AbilityEffect.Status.CHILLED,
]
## Where an effect may land that reaches as far as its radius; the others land on one fighter.
const _BY_RADIUS: Array[AbilityEffect.Lands] = [
	AbilityEffect.Lands.AROUND_TARGET,
	AbilityEffect.Lands.ALLIES,
	AbilityEffect.Lands.ENEMIES,
	AbilityEffect.Lands.GROUND,
]


## Problems with a definition's id, display name and, when [param text_field] is not empty, the
## text in that field, one line each and in that order.
static func naming_problems(
	id: StringName, display_name: String, text: String = "", text_field: String = ""
) -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id is empty")
	if display_name.is_empty():
		problems.append("display_name is empty")
	if not text_field.is_empty() and text.is_empty():
		problems.append("%s is empty" % text_field)
	return problems


## Problems with the fighting numbers every combatant definition has, one line each.
static func combat_problems(
	id: StringName,
	display_name: String,
	max_health: int,
	damage: int,
	attack_interval: float,
	attack_range: float,
	move_speed: float,
	crit_chance: float
) -> PackedStringArray:
	var problems: PackedStringArray = []
	if id.is_empty():
		problems.append("id is empty")
	if display_name.is_empty():
		problems.append("display_name is empty")
	if max_health < 1:
		problems.append("max_health %d is below 1" % max_health)
	if damage < 1:
		problems.append("damage %d is below 1" % damage)
	if attack_interval <= 0.0:
		problems.append("attack_interval %s is not positive" % attack_interval)
	if attack_range <= 0.0:
		problems.append("attack_range %s is not positive" % attack_range)
	if move_speed <= 0.0:
		problems.append("move_speed %s is not positive" % move_speed)
	if crit_chance < 0.0 or crit_chance > 1.0:
		problems.append("crit_chance %s is outside 0 to 1" % crit_chance)
	return problems


## Problems with the numbers of [param def] that must not be negative: a line for each of
## [param fields], its exported numbers by name, that is below 0.
static func negative_problems(def: ContentDef, fields: Array[StringName]) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: StringName in fields:
		var value: float = def.get(field)
		if value < 0.0:
			problems.append("%s: %s %s is below 0" % [def.key(), field, def.get(field)])
	return problems


## What [param ability] holds that can do nothing for a class with [param heal_power], its augments'
## effects too, one line each: an augment that widens no radius, a status that ends before its
## first second pays, and an effect measured by healing power the class has none of.
static func idle_problems(ability: AbilityDef, heal_power: int) -> PackedStringArray:
	var problems := PackedStringArray()
	for i: int in ability.effects.size():
		var where: String = "%s: effects[%d]" % [ability.id, i]
		problems.append_array(_idle_effect(ability.effects[i], where, heal_power))
	for augment: AugmentDef in ability.augments:
		if augment == null:
			continue
		var where: String = "augment %s.%s" % [ability.id, augment.id]
		if augment.widens > 0.0 and not _has_radius(ability, augment):
			problems.append("%s: widens %s, but no radius counts" % [where, augment.widens])
		for i: int in augment.adds.size():
			var added: String = "%s: adds[%d]" % [where, i]
			problems.append_array(_idle_effect(augment.adds[i], added, heal_power))
	return problems


## True if [param ability] has an effect that reaches by a radius once [param augment] and those
## it needs are taken.
static func _has_radius(ability: AbilityDef, augment: AugmentDef) -> bool:
	var taken: Array[StringName] = []
	var step: AugmentDef = augment
	while step != null and not taken.has(step.id):
		taken.append(step.id)
		step = ability.augment(step.needs)
	for effect: AbilityEffect in ability.augmented(taken).effects:
		if effect != null and effect.radius > 0.0 and effect.lands in _BY_RADIUS:
			return true
	return false


static func _idle_effect(
	effect: AbilityEffect, where: String, heal_power: int
) -> PackedStringArray:
	var problems := PackedStringArray()
	if effect == null:
		return problems
	var lasting: bool = effect.does == AbilityEffect.Does.STATUS
	if lasting and effect.status in _BY_THE_SECOND and effect.seconds < 1.0:
		var label: String = str(AbilityEffect.Status.keys()[effect.status]).to_lower()
		problems.append("%s: %s pays by the second, but lasts %s" % [where, label, effect.seconds])
	if heal_power <= 0 and _by_healing(effect):
		problems.append("%s: measured by healing power, and the class has none" % where)
	return problems


## True if the size of [param effect] is a multiple of its user's healing power.
static func _by_healing(effect: AbilityEffect) -> bool:
	match effect.does:
		AbilityEffect.Does.DAMAGE:
			return effect.damage_from_healing
		AbilityEffect.Does.HEAL:
			return effect.scale == AbilityEffect.Scale.FIGHTER_HEALING
		AbilityEffect.Does.STATUS:
			var healing: bool = effect.scale == AbilityEffect.Scale.FIGHTER_HEALING
			return healing and effect.status in AbilityEffect.IN_POINTS
	return false
