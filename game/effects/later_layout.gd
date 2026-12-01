class_name LaterLayout
extends RefCounted
## Which effect a later landing (EFFECT_LANDED) tells of, for the drawings of classes of four
## abilities ([TinkerEffects], [BardEffects]).
##
## A landing's index counts its ability's own effects, then the adds of each augment the hero
## held, in the ability's order, as [method AbilityDef.augmented] lays them. A fight keeps the
## abilities its heroes held as it began, so the nodes are the ones read at the encounter's start
## ([method began]), never the live battle, which is gone by the time the landing that ends it is
## heard, nor the hero's nodes now, which a point spent mid-fight changes. A hero with no reading
## yet (a game loaded mid-fight) is read once, as it stands.

var _simulation: Simulation
## Per hero id: the nodes it held as the fight began.
var _taken: Dictionary[int, Array] = {}
## The node id of each augment asked about, made once.
var _node_ids: Dictionary[AugmentDef, StringName] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## Reads every hero's nodes as a fight begins (ENCOUNTER_STARTED).
func began() -> void:
	for hero: Hero in _simulation.party.heroes:
		_taken[hero.id] = hero.talents()


## The effect [param event] tells of; null when its hero, ability or effect is not found.
func effect_of(event: SimEvent) -> AbilityEffect:
	var ability: AbilityDef = Content.ability(event.ability_id)
	if ability == null:
		return null
	var index: int = event.target_id
	if index < ability.effects.size():
		return ability.effects[index]
	index -= ability.effects.size()
	if not _taken.has(event.source_id):
		var hero: Hero = _simulation.party.hero(event.source_id)
		if hero == null:
			return null
		_taken[hero.id] = hero.talents()
	var taken: Array = _taken[event.source_id]
	for augment: AugmentDef in ability.augments:
		if not taken.has(_node_id(ability.id, augment)):
			continue
		if index < augment.adds.size():
			return augment.adds[index]
		index -= augment.adds.size()
	return null


## Whether [param effect] lands on its user's enemies (not on itself or its allies).
static func on_foes(effect: AbilityEffect) -> bool:
	if effect == null:
		return false
	return effect.lands != AbilityEffect.Lands.SELF and effect.lands != AbilityEffect.Lands.ALLIES


func _node_id(ability_id: StringName, augment: AugmentDef) -> StringName:
	if not _node_ids.has(augment):
		_node_ids[augment] = AbilityTree.node_of(ability_id, augment.id)
	return _node_ids[augment]
