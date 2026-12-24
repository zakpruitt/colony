class_name BoltTrails
extends RefCounted
## The squares a bolt drops behind it as it flies, and the flash where it lands. [CombatEffects]
## makes it and calls [method follow] once a frame; its particles come from there.

## A trail square is dropped every this many pixels of a bolt's flight.
const STEP: float = 2.0
const LIFE: float = 0.16

var _fx: CombatEffects
var _world: World
## Per bolt (instance id): where its trail last dropped a square; and the bolts already flashed.
var _trail_from: Dictionary[int, Vector2] = {}
var _flashed: Dictionary[int, bool] = {}


## Call once: the bolts on [param world]'s effects layer are followed, with [param fx]' particles.
func setup(fx: CombatEffects, world: World) -> void:
	_fx = fx
	_world = world


## Drops trail squares behind every bolt in flight, and flashes each where it lands.
func follow() -> void:
	var seen: Dictionary[int, bool] = {}
	for child: Node in _world.effects_layer.get_children():
		var bolt: Bolt = child as Bolt
		if bolt == null or bolt.is_queued_for_deletion():
			continue
		var id: int = bolt.get_instance_id()
		seen[id] = true
		var from: Vector2 = _trail_from.get(id, bolt.from)
		var gap: Vector2 = bolt.position - from
		var steps: int = mini(floori(gap.length() / STEP), 12)
		for i: int in steps:
			var piece: FxParticle = _fx.new_particle(&"trail")
			if piece == null:
				break
			piece.color = bolt.color
			piece.size = 2
			piece.life = LIFE * float(i + 1) / steps
			piece.start(from + gap * float(i + 1) / steps)
		if steps > 0:
			_trail_from[id] = bolt.position
		if bolt.arrived() and not _flashed.has(id):
			_flashed[id] = true
			_fx.flash_at(bolt.position, bolt.head_color, 7)
			for i: int in 4:
				var bit: FxParticle = _fx.new_particle(&"flash")
				if bit == null:
					break
				bit.color = bolt.color
				bit.velocity = Vector2.from_angle(TAU * (i + 0.5) / 4.0) * 60.0
				bit.life = 0.18
				bit.start(bolt.position)
	for id: int in _trail_from.keys():
		if not seen.has(id):
			_trail_from.erase(id)
	for id: int in _flashed.keys():
		if not seen.has(id):
			_flashed.erase(id)
