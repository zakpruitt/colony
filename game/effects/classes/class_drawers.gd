class_name ClassDrawers
extends RefCounted
## The eight class drawers ([ClassDrawer]), one a class, and what they are told.
##
## The [World] makes them ([member World.class_drawers]), puts each beside its effects layer and
## advances them after each sync's events. [CombatEffects] has them hear the world's events after
## [AbilityEffects] ([method listen]), whose [AbilityCredit] says what each blow and heal was.
## For an ability a drawer takes, and for an event [method World.may_animate] allows, its drawer
## is told of the wind-up beginning, the use (the ability as its user holds it, augments and
## all), each later landing (its effect, counted as [LaterLayout] counts them) and each blow or
## heal credited to it. A wipe and a change of stage or area clear every drawer; a fight's end
## ends only what waited on the fight (a wind-up's acts, a patch), so the blow that ends it is
## seen; a fighter that dies or is stunned loses what it began in its wind-up.
## [AbilityEffects] asks [method takes] and draws no ring or heavy blow for an ability a drawer
## has taken.

## The eight drawers by class id, in Content.hero_class_ids() order.
const SCRIPTS: Dictionary[StringName, Script] = {
	&"bard": preload("res://game/effects/classes/bard_drawer.gd"),
	&"cleric": preload("res://game/effects/classes/cleric_drawer.gd"),
	&"knight": preload("res://game/effects/classes/knight_drawer.gd"),
	&"mage": preload("res://game/effects/classes/mage_drawer.gd"),
	&"ranger": preload("res://game/effects/classes/ranger_drawer.gd"),
	&"rogue": preload("res://game/effects/classes/rogue_drawer.gd"),
	&"tinker": preload("res://game/effects/classes/tinker_drawer.gd"),
	&"witch_doctor": preload("res://game/effects/classes/witch_doctor_drawer.gd"),
}

var _world: World
var _sparks := preload("res://game/effects/cast_sparks.gd").new()
var _credit: AbilityCredit
var _layout: LaterLayout
var _drawers: Dictionary[StringName, ClassDrawer] = {}
## The same drawers in a list, gone through each frame and event without making one.
var _list: Array[ClassDrawer] = []
## The drawer of each ability taken.
var _taking: Dictionary[StringName, ClassDrawer] = {}
## Per hero id: the nodes it held as the fight began, and the abilities as it held them then.
var _taken: Dictionary[int, Array] = {}
var _held: Dictionary[int, Dictionary] = {}


## Call once: makes the eight drawers beside [param world]'s effects layer (before it, so under
## the numbers and names).
func setup(world: World) -> void:
	_world = world
	_layout = LaterLayout.new(world.simulation)
	world.add_child(_sparks)
	if world.effects_layer != null:
		world.move_child(_sparks, world.effects_layer.get_index())
	for class_id: StringName in SCRIPTS:
		var script: GDScript = SCRIPTS[class_id]
		var made: ClassDrawer = script.new()
		_place(made)


## From now on the drawers hear the world's events, after whatever reads them into
## [param credit] (the [AbilityEffects]' [AbilityCredit]).
func listen(credit: AbilityCredit) -> void:
	_credit = credit
	_world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.ABILITY_STARTED,
			SimEvent.Kind.ABILITY_USED,
			SimEvent.Kind.EFFECT_LANDED,
			SimEvent.Kind.HIT,
			SimEvent.Kind.HEALED,
			SimEvent.Kind.DIED,
			SimEvent.Kind.STATUS_BEGAN,
			SimEvent.Kind.ENCOUNTER_STARTED,
			SimEvent.Kind.ENCOUNTER_ENDED,
			SimEvent.Kind.PARTY_WIPED,
			SimEvent.Kind.AREA_CHANGED,
			SimEvent.Kind.DEPTH_CHANGED
		]
	)


## The drawer of class [param class_id], or null.
func drawer(class_id: StringName) -> ClassDrawer:
	return _drawers.get(class_id, null)


## True if a drawer draws [param ability_id].
func takes(ability_id: StringName) -> bool:
	return _taking.has(ability_id)


## [param ability_id] as fighter [param id] holds it: a hero's with the augments it held as the
## fight began (as it stands, for one not read then), anyone else's as the data has it; null for
## no ability.
func held_by(id: int, ability_id: StringName) -> AbilityDef:
	var ability: AbilityDef = Content.ability(ability_id)
	var hero: Hero = _world.simulation.party.hero(id) if id < Expedition.FIRST_MONSTER_ID else null
	if ability == null or hero == null:
		return ability
	if not _taken.has(id):
		_taken[id] = hero.talents()
	if not _held.has(id):
		_held[id] = {}
	var held: Dictionary = _held[id]
	if not held.has(ability_id):
		var augments: Array[StringName] = []
		for each: AugmentDef in ability.augments:
			if _taken[id].has(AbilityTree.node_of(ability_id, each.id)):
				augments.append(each.id)
		held[ability_id] = ability.augmented(augments)
	return held[ability_id]


## Puts [param made] in the place of its class's drawer, the one there freed: a test's stand-in.
func put(made: ClassDrawer) -> void:
	var old: ClassDrawer = _drawers.get(made.class_id(), null)
	if old != null:
		old.queue_free()
		_drawers.erase(made.class_id())
		_list.erase(old)
	_place(made)


## Moves every drawer on by [param delta] real seconds; with [param catching_up], clears them.
func advance(delta: float, catching_up: bool) -> void:
	for each: ClassDrawer in _list:
		each.advance(delta, catching_up)
	if catching_up:
		_sparks.clear()
	else:
		_sparks.advance(delta)


func _place(made: ClassDrawer) -> void:
	made._contact = _sparks.contact
	made.setup(_world)
	_world.add_child(made)
	if _world.effects_layer != null:
		_world.move_child(made, _world.effects_layer.get_index())
	_drawers[made.class_id()] = made
	_list.append(made)
	_taking.clear()
	for each: ClassDrawer in _list:
		for ability_id: StringName in each.abilities():
			_taking[ability_id] = each


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ABILITY_STARTED, SimEvent.Kind.ABILITY_USED:
			_tell_use(event)
		SimEvent.Kind.EFFECT_LANDED:
			if takes(event.ability_id) and _world.may_animate(event):
				var effect: AbilityEffect = _layout.effect_of(event)
				if effect != null:
					_taking[event.ability_id]._landed(event, effect)
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED:
			var credited: StringName = _credit.ability_id if _credit != null else &""
			if takes(credited) and _world.may_animate(event):
				_taking[credited]._struck(event, credited)
				_sparks.contact(_taking[credited], event, credited)
		SimEvent.Kind.DIED:
			_lose(event.source_id)
		SimEvent.Kind.STATUS_BEGAN:
			if event.status == AbilityEffect.Status.STUNNED:
				_lose(event.target_id)
		SimEvent.Kind.ENCOUNTER_STARTED:
			_layout.began()
			_taken.clear()
			_held.clear()
			for hero: Hero in _world.simulation.party.heroes:
				_taken[hero.id] = hero.talents()
		SimEvent.Kind.ENCOUNTER_ENDED:
			_sparks.fight_over()
			for each: ClassDrawer in _list:
				each.fight_over()
		SimEvent.Kind.PARTY_WIPED:
			_clear()
		SimEvent.Kind.AREA_CHANGED, SimEvent.Kind.DEPTH_CHANGED:
			_clear()


## Tells a drawer of an ABILITY_STARTED or ABILITY_USED of an ability it takes.
func _tell_use(event: SimEvent) -> void:
	if not takes(event.ability_id):
		return
	var taking: ClassDrawer = _taking[event.ability_id]
	var used: bool = event.kind == SimEvent.Kind.ABILITY_USED
	if used:
		taking.used_by(event.source_id)
		_sparks.throw(event.source_id, event.ability_id)
	if not _world.may_animate(event):
		return
	var ability: AbilityDef = held_by(event.source_id, event.ability_id)
	if ability == null:
		return
	if used:
		taking._used(event, ability)
	else:
		_sparks.gather(taking, event, ability)
		taking._started(event, ability)


func _lose(id: int) -> void:
	_sparks.lose(id)
	for each: ClassDrawer in _list:
		each.lost(id)


func _clear() -> void:
	_sparks.clear()
	for each: ClassDrawer in _list:
		each.clear()
