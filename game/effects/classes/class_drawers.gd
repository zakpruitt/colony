class_name ClassDrawers
extends RefCounted
## The class drawers ([ClassDrawer]), one a class, and what they are told.
##
## A class's drawer is the script named for its id beside this one ([constant DRAWER]), found as
## the world is built. The abilities of a class without one are drawn by [AbilityEffects].
##
## The [World] makes them ([member World.class_drawers]), puts each beside its effects layer and
## advances them after each sync's events. [CombatEffects] has them hear the world's events after
## [AbilityEffects] ([method listen]).
## For an ability a drawer takes, and for an event [method World.may_animate] allows, its drawer
## is told of the wind-up beginning, the use (the ability as its user holds it, augments and
## all), each later landing (its effect, counted as [LaterLayout] counts them) and each blow or
## heal its use dealt there and then ([method dealt_at_once]). A wipe and a change of stage or
## area clear every drawer; a fight's end ends only what waited on the fight (a wind-up's acts, a
## patch), so the blow that ends it is seen; a fighter that dies, or is stunned or stopped, loses
## what it began in its wind-up.
## [AbilityEffects] asks [method takes] and draws no ring or heavy blow for an ability a drawer
## has taken.

## The script of a class's drawer, by its id.
const DRAWER: String = "res://game/effects/classes/%s_drawer.gd"

## Each script found, by class id: kept, so that a world built later reads none again.
static var _scripts: Dictionary[StringName, GDScript] = {}

var _world: World
var _sparks := preload("res://game/effects/cast_sparks.gd").new()
var _layout: LaterLayout
var _drawers: Dictionary[StringName, ClassDrawer] = {}
## The same drawers in a list, gone through each frame and event without making one.
var _list: Array[ClassDrawer] = []
## The drawer of each ability taken.
var _taking: Dictionary[StringName, ClassDrawer] = {}
## Per fighter: the last ability it used, as the event of it.
var _uses: Dictionary[int, SimEvent] = {}
## Per hero id: the nodes it held as the fight began, and the abilities as it held them then.
var _taken: Dictionary[int, Array] = {}
var _held: Dictionary[int, Dictionary] = {}


## Call once: makes the drawers beside [param world]'s effects layer (before it, so under
## the numbers and names).
func setup(world: World) -> void:
	_world = world
	_layout = LaterLayout.new(world.simulation)
	world.add_child(_sparks)
	if world.effects_layer != null:
		world.move_child(_sparks, world.effects_layer.get_index())
	for class_id: StringName in Content.hero_class_ids():
		var script: GDScript = script_of(class_id)
		if script != null:
			var made: ClassDrawer = script.new()
			_place(made)


## The script of class [param class_id]'s drawer, or null for a class that has none.
static func script_of(class_id: StringName) -> GDScript:
	var path: String = DRAWER % class_id
	if not _scripts.has(class_id) and ResourceLoader.exists(path):
		_scripts[class_id] = load(path)
	return _scripts.get(class_id, null)


## From now on the drawers hear the world's events, after whatever listens to them already.
func listen() -> void:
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


## The ability whose use dealt [param event], a blow or a heal, there and then, a blow that waited
## (BLOW_WAITS) as well; [code]&""[/code] for a status's, an ordinary strike's or heal's, and a
## later landing's. The first landing of an effect with no delay, which comes in the tick of the
## use, is the use's own, unless its blow waited.
func dealt_at_once(event: SimEvent) -> StringName:
	if event.status >= 0:
		return &""
	if event.later:
		if event.has_waited():
			return &""
		var use: SimEvent = _uses.get(event.source_id, null)
		if use == null or use.tick != event.tick or use.ability_id != event.ability_id:
			return &""
	return event.ability_id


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
		SimEvent.Kind.ABILITY_STARTED:
			_tell_use(event)
		SimEvent.Kind.ABILITY_USED:
			_uses[event.source_id] = event
			_tell_use(event)
		SimEvent.Kind.EFFECT_LANDED:
			if takes(event.ability_id) and _world.may_animate(event):
				var effect: AbilityEffect = _layout.effect_of(event)
				if effect != null:
					_taking[event.ability_id]._landed(event, effect)
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED:
			var ability_id: StringName = dealt_at_once(event)
			if takes(ability_id) and _world.may_animate(event):
				_taking[ability_id]._struck(event, ability_id)
				_sparks.contact(_taking[ability_id], event, ability_id)
		SimEvent.Kind.DIED:
			_lose(event.source_id)
		SimEvent.Kind.STATUS_BEGAN:
			if event.status in AbilityEffect.HOLDING:
				_lose(event.target_id)
		SimEvent.Kind.ENCOUNTER_STARTED:
			_layout.began()
			_uses.clear()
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
