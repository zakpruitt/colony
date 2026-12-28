class_name ClockmakerDrawer
extends ClassDrawer
## The looks of the Clockmaker's abilities: clock faces, a key, a watch, and the ghosts of blows
## that happen again. Each ability's look is a [ClockmakerLook] of its own, which this hands the
## ability's events and acts to; here is what the four share: the canvas behind the figures
## ([ClockmakerBehind]) and how each fighter stood in its last blow ([ClockmakerPoses]).

## What of the fight each look hears, whoever's it is: a blow that a fighter dodged, one that waits
## on a fighter that stands still, and a fighter stood up.
const HEARD: Array[SimEvent.Kind] = [
	SimEvent.Kind.MISSED, SimEvent.Kind.BLOW_WAITS, SimEvent.Kind.REVIVED
]

var _behind := ClockmakerBehind.new()
var _poses: ClockmakerPoses


func _init() -> void:
	_book_asks_middles = true
	add_look(ClockmakerWindUp.ID, ClockmakerWindUp.new(self))
	add_look(ClockmakerOnceMore.ID, ClockmakerOnceMore.new(self))
	add_look(ClockmakerTurnItBack.ID, ClockmakerTurnItBack.new(self))
	add_look(ClockmakerStopTheClock.ID, ClockmakerStopTheClock.new(self))


func class_id() -> StringName:
	return &"clockmaker"


func setup(stage: World) -> void:
	_poses = ClockmakerPoses.new(stage)
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)


## Moves on how each fighter stood too, before the looks draw from it.
func advance(delta: float, catching_up: bool) -> void:
	_poses.advance(delta)
	super(delta, catching_up)


## Ends the ghosts too.
func clear() -> void:
	super()
	for ghost: Node2D in _world.fx.nodes(ClockmakerGhost.BUDGET):
		_world.fx.remove(ghost)


## How each fighter stood in its last blow.
func poses() -> ClockmakerPoses:
	return _poses


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if not _here():
		return
	_poses.hear(event)
	if event.kind in HEARD and _world.may_animate(event):
		for look: AbilityLook in _looks.values():
			(look as ClockmakerLook).heard(event)


## True while a hero of the class is in the party.
func _here() -> bool:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.class_id == class_id():
			return true
	return false


func _draw() -> void:
	super()
	_behind.queue_redraw()
