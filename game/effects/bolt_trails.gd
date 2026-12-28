class_name BoltTrails
extends RefCounted
## The squares a bolt drops behind it as it flies, and the flash where it lands, which the shot of
## a hero's own strike ([HeroStrike]) has too. [CombatEffects] makes it and calls [method follow]
## once a frame; its particles come from there.

## A trail square is dropped every this many pixels of a bolt's flight.
const STEP: float = 2.0
const LIFE: float = 0.16

## How many times it has gone through the bolts, for tests.
var walks: int = 0

var _fx: CombatEffects
var _world: World
## Per bolt (instance id): where its trail last dropped a square; and the bolts already flashed.
var _trail_from: Dictionary[int, Vector2] = {}
var _flashed: Dictionary[int, bool] = {}


## Call once: the bolts [param world] has in flight are followed, with [param fx]' particles.
func setup(fx: CombatEffects, world: World) -> void:
	_fx = fx
	_world = world


## Drops trail squares behind every bolt in flight, and flashes each where it lands. Nothing to do,
## and nothing done, with none in flight and none of the last frame's to forget.
func follow() -> void:
	for strike: HeroStrike in _world.bolts.landed:
		var thrown: Color = HitColours.thrown_by(_world.simulation, strike.hero, _world.looks)
		_flash(strike.struck_at, UiColours.colour(UiColours.WHITE), thrown)
	var flying: Array[Bolt] = _world.bolts.flying
	if flying.is_empty() and _trail_from.is_empty() and _flashed.is_empty():
		return
	walks += 1
	var seen: Dictionary[int, bool] = {}
	for bolt: Bolt in flying:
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
			_flash(bolt.position, bolt.head_color, bolt.color)
	for id: int in _trail_from.keys():
		if not seen.has(id):
			_trail_from.erase(id)
	for id: int in _flashed.keys():
		if not seen.has(id):
			_flashed.erase(id)


## A flash of [param light] at [param spot], and four bits of [param colour] flying from it.
func _flash(spot: Vector2, light: Color, colour: Color) -> void:
	_fx.flash_at(spot, light, 7)
	for i: int in 4:
		var bit: FxParticle = _fx.new_particle(&"flash")
		if bit == null:
			break
		bit.color = colour
		bit.velocity = Vector2.from_angle(TAU * (i + 0.5) / 4.0) * 60.0
		bit.life = 0.18
		bit.start(spot)
