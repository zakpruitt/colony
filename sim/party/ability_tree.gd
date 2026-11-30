class_name AbilityTree
extends RefCounted
## The rules of a class's abilities and their augments (see [member HeroClassDef.abilities]):
## which nodes there are, which may be taken next, the points that pay for them, and what a hero
## with some of them fights with. A node is an ability after the first, by its id, or an augment,
## by [code]<ability id>.<augment id>[/code]. The first ability is known from the start.

## The nodes of every class that lists its abilities: all but the first, and every augment.
const _NODES: int = HeroClassDef.ABILITIES - 1 + HeroClassDef.ABILITIES * AbilityDef.AUGMENTS


## Every node of [param class_def]: its abilities after the first in its order, then each
## ability's augments, ability by ability.
static func nodes(class_def: HeroClassDef) -> Array[StringName]:
	var found: Array[StringName] = []
	for i: int in range(1, class_def.abilities.size()):
		found.append(class_def.abilities[i])
	for ability_id: StringName in class_def.abilities:
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			continue
		for each: AugmentDef in ability.augments:
			found.append(_node_of(ability_id, each.id))
	return found


## The nodes of [param class_def] that may be taken next by a hero holding [param taken], in
## [method nodes] order: an ability not yet known, or an augment of a known ability, not taken,
## whose needed augment (if any) is taken.
static func open(class_def: HeroClassDef, taken: Array[StringName]) -> Array[StringName]:
	var found: Array[StringName] = []
	for i: int in class_def.abilities.size():
		var ability_id: StringName = class_def.abilities[i]
		var known: bool = i == 0 or taken.has(ability_id)
		if not known:
			found.append(ability_id)
			continue
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			continue
		for each: AugmentDef in ability.augments:
			var node: StringName = _node_of(ability_id, each.id)
			if taken.has(node):
				continue
			if each.needs == &"" or taken.has(_node_of(ability_id, each.needs)):
				found.append(node)
	var ordered: Array[StringName] = []
	for node: StringName in nodes(class_def):
		if found.has(node):
			ordered.append(node)
	return ordered


## The points a hero of level [param level_number] has earned for nodes: one a level after the
## first, until every node is paid for.
static func points_at(level_number: int) -> int:
	return clampi(level_number - 1, 0, _NODES)


## The paragon points a hero of level [param level_number] has earned: one a level after the
## level that paid for the last node.
static func paragon_points_at(level_number: int) -> int:
	return maxi(level_number - 1 - _NODES, 0)


## The abilities a hero of [param class_def] holding [param taken] fights with: the first and
## each taken ability, in the class's order, each with its taken augments applied. A node id that
## is not one of the class's is ignored.
static func loadout(class_def: HeroClassDef, taken: Array[StringName]) -> Array[AbilityDef]:
	var fights: Array[AbilityDef] = []
	for i: int in class_def.abilities.size():
		var ability_id: StringName = class_def.abilities[i]
		if i > 0 and not taken.has(ability_id):
			continue
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			continue
		var held: Array[StringName] = []
		for each: AugmentDef in ability.augments:
			if taken.has(_node_of(ability_id, each.id)):
				held.append(each.id)
		fights.append(ability.augmented(held))
	return fights


## The node id of augment [param augment_id] of ability [param ability_id].
static func _node_of(ability_id: StringName, augment_id: StringName) -> StringName:
	return StringName("%s.%s" % [ability_id, augment_id])
