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
			found.append(node_of(ability_id, each.id))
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
			var node: StringName = node_of(ability_id, each.id)
			if taken.has(node):
				continue
			if each.needs == &"" or taken.has(node_of(ability_id, each.needs)):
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
			if taken.has(node_of(ability_id, each.id)):
				held.append(each.id)
		fights.append(ability.augmented(held))
	return fights


## The level that pays for the last node; paragon points come after it.
static func last_paying_level() -> int:
	return _NODES + 1


## The first level above [param level_number] that pays a point, while any is still to come.
static func next_paying_level(level_number: int) -> int:
	return clampi(level_number + 1, 2, last_paying_level())


## The node id of augment [param augment_id] of ability [param ability_id].
static func node_of(ability_id: StringName, augment_id: StringName) -> StringName:
	return StringName("%s.%s" % [ability_id, augment_id])


## The ability node [param node_id] belongs to: itself for an ability.
static func ability_of(node_id: StringName) -> StringName:
	return StringName(String(node_id).get_slice(".", 0))


## The augment node [param node_id] stands for, or null for an ability or an unknown node.
static func augment_of(node_id: StringName) -> AugmentDef:
	var parts: PackedStringArray = String(node_id).split(".")
	if parts.size() != 2:
		return null
	var ability: AbilityDef = Content.ability(StringName(parts[0]))
	return ability.augment(StringName(parts[1])) if ability != null else null


## True when a hero of [param class_def] holding [param taken] knows ability [param ability_id]:
## the class's first, or one taken.
static func is_known(
	class_def: HeroClassDef, taken: Array[StringName], ability_id: StringName
) -> bool:
	var at: int = class_def.abilities.find(ability_id)
	return at == 0 or (at > 0 and taken.has(ability_id))


## What a hero of [param class_def] holding [param taken] still needs before node
## [param node_id] opens, as node ids: for an augment, its ability while it is not known, then the
## augment it needs while that is not taken. An ability, a node taken or one open needs nothing.
static func still_needs(
	class_def: HeroClassDef, taken: Array[StringName], node_id: StringName
) -> Array[StringName]:
	var found: Array[StringName] = []
	var augment: AugmentDef = augment_of(node_id)
	if augment == null or taken.has(node_id):
		return found
	var ability_id: StringName = ability_of(node_id)
	if not is_known(class_def, taken, ability_id):
		found.append(ability_id)
	if augment.needs != &"" and not taken.has(node_of(ability_id, augment.needs)):
		found.append(node_of(ability_id, augment.needs))
	return found
