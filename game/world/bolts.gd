class_name Bolts
extends RefCounted
## The shots and heals in flight in the [World]: launched from the events onto its effects layer,
## kept on their targets as those move, and gone as they arrive.

## The bolts in flight, oldest first. Read it; the bolts are launched and freed here.
var flying: Array[Bolt] = []

var _world: World
## The bolts launched since they were last flown: they are placed, not moved, in their first frame.
var _new: Array[Bolt] = []


func _init(world: World) -> void:
	_world = world


## Launches the bolt of [param event], a PROJECTILE_LAUNCHED heard [param age] seconds late, from
## its shooter at its target; none when either has no sprite or its flight is already over.
func launch(event: SimEvent, age: float) -> void:
	var source: CharacterSprite = _world.character(event.source_id)
	var target: CharacterSprite = _world.character(event.target_id)
	var flight: float = float(event.amount) / Simulation.TICKS_PER_SECOND
	if source == null or target == null or age >= flight:
		return
	var aim := Vector2(0, -World.AIM_HEIGHT)
	var bolt: Bolt = Bolt.launch(
		source.position + aim,
		target.position + aim,
		flight,
		age,
		HitColours.thrown_by(_world.simulation, event.source_id, _world.looks),
		event.target_id,
		event.flag
	)
	_world.effects_layer.add_child(bolt)
	flying.append(bolt)
	_new.append(bolt)


## Moves every bolt on by [param delta] seconds toward where its target now is, and frees those
## that had arrived.
func fly(delta: float) -> void:
	if flying.is_empty():
		return  # most frames: nothing in flight, and nothing to copy
	for bolt: Bolt in flying.duplicate():
		if bolt.arrived():
			flying.erase(bolt)
			_world.effects_layer.remove_child(bolt)
			bolt.free()
			continue
		var target: CharacterSprite = _world.character(bolt.target_id)
		if target != null:
			bolt.to = target.position + Vector2(0, -World.AIM_HEIGHT)
		bolt.advance(0.0 if _new.has(bolt) else delta)
	_new.clear()


## Every bolt in flight vanishes.
func clear() -> void:
	for bolt: Bolt in flying:
		_world.effects_layer.remove_child(bolt)
		bolt.free()
	flying.clear()
	_new.clear()
