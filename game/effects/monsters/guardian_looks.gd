class_name GuardianLooks
extends RefCounted
## The guardians' moves on screen, a [GuardianLook] for each, by the ability's id. The [World]
## makes them; this hears the world's events and tells each move's look of its wind-up, its
## landing, whom it struck and what it left, and of a wind-up that came to nothing: its monster
## stunned or fallen, the hero it was aimed at fallen, or nobody left for it to land on. A later
## monster's move is a row of [constant SCRIPTS] and a file beside these.
##
## [AbilityEffects] asks [method takes] and draws no ring and no heavy blow for a move shown here.

const SCRIPTS: Dictionary[StringName, GDScript] = {
	&"royal_slam": preload("res://game/effects/monsters/royal_slam_look.gd"),
	&"quake": preload("res://game/effects/monsters/quake_look.gd"),
	&"grave_chill": preload("res://game/effects/monsters/grave_chill_look.gd"),
	&"ember_breath": preload("res://game/effects/monsters/ember_breath_look.gd"),
}

var _world: World
var _looks: Dictionary[StringName, GuardianLook] = {}


## Call once.
func setup(world: World) -> void:
	_world = world
	for id: StringName in SCRIPTS:
		put(id, SCRIPTS[id])
	world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.ABILITY_STARTED,
			SimEvent.Kind.ABILITY_USED,
			SimEvent.Kind.HIT,
			SimEvent.Kind.MISSED,
			SimEvent.Kind.DIED,
			SimEvent.Kind.STATUS_BEGAN,
			SimEvent.Kind.STATUS_ENDED,
			SimEvent.Kind.ENCOUNTER_ENDED,
			SimEvent.Kind.PARTY_WIPED,
			SimEvent.Kind.AREA_CHANGED,
			SimEvent.Kind.DEPTH_CHANGED
		]
	)


## True if a look here shows [param ability_id].
func takes(ability_id: StringName) -> bool:
	return _looks.has(ability_id)


## Has [param script], a [GuardianLook], show [param ability_id] from now on.
func put(ability_id: StringName, script: GDScript) -> void:
	var look: GuardianLook = script.new()
	look.setup(_world, ability_id)
	_looks[ability_id] = look


## Call each frame, once the frame's events are told and before the sprites move.
func settle() -> void:
	for id: StringName in _looks:
		_looks[id].settle()


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ABILITY_STARTED:
			if takes(event.ability_id) and _world.may_animate(event):
				_looks[event.ability_id].started(event)
		SimEvent.Kind.ABILITY_USED:
			if not takes(event.ability_id):
				return
			if _world.may_animate(event):
				_looks[event.ability_id].landed(event)
			else:
				_looks[event.ability_id].clear()
		SimEvent.Kind.HIT:
			_tell_blow(event)
		SimEvent.Kind.MISSED:
			if event.flag:  # a shield took it: it struck all the same
				_tell_blow(event)
		SimEvent.Kind.DIED:
			_lose(event.source_id)
			for id: StringName in _looks:
				_looks[id].fallen(event.source_id)
		SimEvent.Kind.STATUS_BEGAN:
			if event.status == AbilityEffect.Status.STUNNED:
				_lose(event.target_id, true)
			if takes(event.ability_id) and _world.may_animate(event):
				_looks[event.ability_id].left(event)
		SimEvent.Kind.STATUS_ENDED:
			if _world.fx.count(GuardianLook.CLING) == 0:
				return
			for id: StringName in _looks:
				_looks[id].ended(event)
		SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED:
			for id: StringName in _looks:
				_looks[id].fight_over()
			if event.kind == SimEvent.Kind.PARTY_WIPED:
				_stop_landings()
		SimEvent.Kind.AREA_CHANGED, SimEvent.Kind.DEPTH_CHANGED:
			for id: StringName in _looks:
				_looks[id].clear()


## The party has lost the fight: a landing still playing stops with it.
func _stop_landings() -> void:
	for piece: Node2D in _world.fx.nodes(GuardianLook.LANDING):
		if not (piece as FxMove).cut_short():
			_world.fx.remove(piece)


func _tell_blow(event: SimEvent) -> void:
	if event.source_id < Expedition.FIRST_MONSTER_ID or not _world.may_animate(event):
		return
	for id: StringName in _looks:
		_looks[id].blow(event)


## Fighter [param id] has fallen, or with [param stunned] been stunned: a wind-up of its is lost,
## and one aimed at it if it fell.
func _lose(id: int, stunned: bool = false) -> void:
	for ability_id: StringName in _looks:
		var look: GuardianLook = _looks[ability_id]
		if look.hangs_on(id) and not (stunned and id < Expedition.FIRST_MONSTER_ID):
			look.lost()
