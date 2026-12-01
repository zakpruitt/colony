class_name WitchDoctorEffects
extends RefCounted
## The Witch Doctor's curses on screen, drawn for [SpellEffects] in its particles (the spell
## budget, kinds &"swarm", &"doll", &"siphon" and &"juju", and &"siphon_mend" for the party's
## mending), in the Witch Doctor's violet ([method Deepglow.of_class]) with bone.
##
## At use ([method land]): spirits that circle the target and close in on it, a doll held by the
## Witch Doctor, a wavering stream from the target back to its staff, a skull hanging over the
## target. At each later landing ([method landed_later]): a pin into the doll for each of
## Pinprick's hits, a draw at the target or the party's mending for Soul Siphon, the skull
## dropping for Big Juju's blow. Which effect a landing is comes from [LaterLayout], never from the
## fight; where it lands, from the event and the sprites, and whom the mending reaches, from the
## bodies drawn standing. Every look is a small fixed count of particles whatever the distance: a
## doll stands once for a laying and only its pins are added, the swarms take a few slots kept for
## them, and everything that stands through a laying's landings lasts a share of the world's
## speed, so a laying keeps under a third of the spell budget at any speed.

## The spirits of a swarm: how many, the seconds they circle, the pixels they start out from the
## target's chest and how fast they turn (radians a second).
const SPIRITS: int = 5
const ORBIT_SECONDS: float = 0.5
const ORBIT_FROM: float = 16.0
const ORBIT_TURN: float = 9.0
## Pixels a spirit moves before it leaves a square of trail behind.
const TRAIL_STEP: float = 3.0
## The swarms that can circle at once; a new one past these takes the place of the oldest.
const ORBIT_SLOTS: int = 4
## The doll: seconds (of game time) it stands as it is held up and again from each pin, and its
## place from the Witch Doctor's feet, x toward the target. Its squares, each a place from its
## middle and whether it is a stitch.
const DOLL_STAND: float = 0.6
const DOLL_PIN_STAND: float = 0.55
const DOLL_AT: Vector2 = Vector2(9, -15)
const DOLL_CELLS: Array[Array] = [
	[Vector2(0, -3), false],
	[Vector2(-1, -2), false],
	[Vector2(0, -2), false],
	[Vector2(1, -2), false],
	[Vector2(-2, -1), false],
	[Vector2(-1, -1), false],
	[Vector2(0, -1), true],
	[Vector2(1, -1), false],
	[Vector2(2, -1), false],
	[Vector2(-1, 0), false],
	[Vector2(0, 0), true],
	[Vector2(1, 0), false],
	[Vector2(-1, 1), false],
	[Vector2(1, 1), false],
	[Vector2(-1, 2), false],
	[Vector2(1, 2), false],
]
## The ways a pin goes in, from the top left round to the top right, each a step along it.
const PIN_WAYS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)
]
## The stream: its squares (a fixed few, whatever the distance), the seconds it shows, and the
## pixels it wavers.
const STREAM_BITS: int = 10
const STREAM_SECONDS: float = 0.9
const STREAM_WAVE: float = 3.0
## The squares of the small cross that rises on each hero the party's mending reaches.
const MEND_CROSS: Array[Vector2] = [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
## Seconds (of game time) a cross shows: less than the time between the stream's landings, so two
## never stand at once on one hero at any speed.
const MEND_SECONDS: float = 0.28
## The skull: its squares (2 pixels each, a place from its middle in squares, eye or bone), the
## pixels it hangs above the target's feet, and the seconds its fall takes.
const SKULL_CELLS: Array[Array] = [
	[Vector2(-1, -2), false],
	[Vector2(0, -2), false],
	[Vector2(1, -2), false],
	[Vector2(-2, -1), false],
	[Vector2(-1, -1), true],
	[Vector2(0, -1), false],
	[Vector2(1, -1), true],
	[Vector2(2, -1), false],
	[Vector2(-2, 0), false],
	[Vector2(-1, 0), false],
	[Vector2(0, 0), false],
	[Vector2(1, 0), false],
	[Vector2(2, 0), false],
	[Vector2(-1, 1), false],
	[Vector2(1, 1), false],
]
const SKULL_HANG: float = 36.0
const SKULL_FALL: float = 0.18

var _world: World
var _simulation: Simulation
var _rng: RandomNumberGenerator
var _tone: DeepglowTone
var _bone: Color
var _white: Color
var _layout: LaterLayout
## [constant ORBIT_SLOTS] swarms, made once and used again; [member _circling] of them in use.
var _orbits: Array[Orbit] = []
var _circling: int = 0
## Per Witch Doctor's id: its doll, kept to stand again while the laying's pins go in.
var _dolls: Dictionary[int, Doll] = {}


## A swarm circling one fighter: whom, its seconds so far, and its spirits.
class Orbit:
	var busy: bool = false
	var target: int
	var time: float = 0.0
	var heads: Array[FxParticle] = []
	var last: Array[Vector2] = []

	func _init(spirits: int) -> void:
		heads.resize(spirits)
		last.resize(spirits)


## A doll held up by one Witch Doctor: its squares and its middle.
class Doll:
	var bits: Array[FxParticle] = []
	var middle: Vector2

	## True while every square of it still stands.
	func standing(fx: FxPool) -> bool:
		if bits.is_empty():
			return false
		for bit: FxParticle in bits:
			if not is_instance_valid(bit) or not fx.has(bit):
				return false
		return true


func _init(
	world: World, simulation: Simulation, layout: LaterLayout, rng: RandomNumberGenerator
) -> void:
	_world = world
	_simulation = simulation
	_layout = layout
	_rng = rng
	_tone = Deepglow.of_class(&"witch_doctor")
	_bone = Palette.color(&"sand")
	_white = Palette.color(&"white")
	for i: int in ORBIT_SLOTS:
		_orbits.append(Orbit.new(SPIRITS))


## The look of [param kind] as fighter [param event]'s ability lands at use.
func land(kind: StringName, event: SimEvent) -> void:
	match kind:
		&"swarm":
			_swarm(event.target_id)
		&"doll":
			_doll(event.source_id, event.target_id, DOLL_STAND)
		&"siphon":
			_stream(event.source_id, event.target_id)
		&"juju":
			_hang_skull(event)


## A later landing of one fighter's ability (EFFECT_LANDED): a pin for each of Pinprick's hits on
## its target, a draw or the party's mending for Soul Siphon, the skull's drop for Big Juju's own
## blow. Any other landing shows nothing here.
func landed_later(event: SimEvent) -> void:
	var kind: StringName = SpellEffects.KINDS.get(event.ability_id, &"")
	if kind != &"doll" and kind != &"siphon" and kind != &"juju":
		return
	var user: CharacterSprite = _world.character(event.source_id)
	if user == null:
		return
	var at := Vector2(event.x * World.TILE, user.position.y - SpellEffects.AIM_HEIGHT)
	if kind == &"juju":
		if event.target_id == 0:  # its own blow, not an augment's
			_drop_skull(at.x, user.position.y)
		return
	var effect: AbilityEffect = _layout.effect_of(event)
	if effect == null:
		return
	if kind == &"doll":
		if effect.does == AbilityEffect.Does.DAMAGE and effect.lands == AbilityEffect.Lands.TARGET:
			var doll: Vector2 = _doll(event.source_id, -1, DOLL_PIN_STAND, at.x)
			_pin(doll, event.tick + event.target_id)
			_puff(&"doll", at, 4)
	elif effect.does == AbilityEffect.Does.HEAL:
		_mend_party()
	elif effect.does == AbilityEffect.Does.DAMAGE:
		_puff(&"siphon", at, 5)
		_motes_to(&"siphon", at, user.position + Vector2(0, -SpellEffects.AIM_HEIGHT), 2)


## Moves every swarm on by [param delta] real seconds; [SpellEffects] calls it each frame.
func advance(delta: float) -> void:
	if _circling == 0:
		return
	for i: int in range(_orbits.size() - 1, -1, -1):
		if _orbits[i].busy:
			_circle(_orbits[i], delta)


## Forgets every swarm and doll (their particles are the spell budget's, taken with the rest).
func clear() -> void:
	for orbit: Orbit in _orbits:
		orbit.busy = false
	_circling = 0
	_dolls.clear()


# --- Hex Swarm -----------------------------------------------------------------


## Spirits round fighter [param id]'s chest, to circle it and close in.
func _swarm(id: int) -> void:
	if _world.character(id) == null:
		return
	var orbit: Orbit = _free_orbit()
	orbit.busy = true
	_circling += 1
	orbit.target = id
	orbit.time = 0.0
	for i: int in SPIRITS:
		var head: FxParticle = _particle(&"swarm")
		orbit.heads[i] = head
		orbit.last[i] = Vector2.INF
		if head == null:
			continue
		head.color = _tone.hot if i % 2 == 0 else _tone.colour
		head.size = 2
		head.life = 10.0  # kept young while it circles, and taken when it closes in
	_circle(orbit, 0.0)


## A slot for a new swarm: a free one, or the oldest, its spirits taken.
func _free_orbit() -> Orbit:
	var oldest: Orbit = _orbits[0]
	for orbit: Orbit in _orbits:
		if not orbit.busy:
			return orbit
		oldest = orbit if orbit.time > oldest.time else oldest
	_end_orbit(oldest)
	return oldest


## Takes [param orbit]'s spirits and frees its slot.
func _end_orbit(orbit: Orbit) -> void:
	for i: int in orbit.heads.size():
		var head: FxParticle = orbit.heads[i]
		if is_instance_valid(head) and _world.fx.has(head):
			_world.fx.remove(head)
		orbit.heads[i] = null
	orbit.busy = false
	_circling -= 1


func _circle(orbit: Orbit, delta: float) -> void:
	orbit.time += delta
	var target: CharacterSprite = _world.character(orbit.target)
	var done: bool = target == null or orbit.time >= ORBIT_SECONDS
	if done:
		_end_orbit(orbit)
		if target != null:
			_puff(&"swarm", target.position + Vector2(0, -SpellEffects.AIM_HEIGHT), 6)
		return
	var centre: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var share: float = orbit.time / ORBIT_SECONDS
	var reach: float = ORBIT_FROM * (1.0 - share)
	for i: int in orbit.heads.size():
		var head: FxParticle = orbit.heads[i]
		if not is_instance_valid(head):
			continue
		var angle: float = TAU * i / SPIRITS + ORBIT_TURN * orbit.time
		var at: Vector2 = centre + Vector2(cos(angle) * reach, sin(angle) * reach * 0.6)
		head.age = 0.0
		head.start(at)
		if orbit.last[i] == Vector2.INF or orbit.last[i].distance_to(at) >= TRAIL_STEP:
			var bit: FxParticle = _particle(&"swarm")
			if bit != null:
				bit.color = _tone.dim
				bit.life = 0.12
				bit.start(at)
			orbit.last[i] = at


# --- Pinprick ------------------------------------------------------------------


## The doll, held up in front of fighter [param id] toward fighter [param target] (or the place
## [param toward], in pixels) for [param seconds]; its middle.
func _doll(id: int, target: int, seconds: float, toward: float = NAN) -> Vector2:
	var user: CharacterSprite = _world.character(id)
	if user == null:
		return Vector2.ZERO
	var stand: float = seconds / maxi(_world.speed, 1)
	var kept: Doll = _dolls.get(id)
	if kept != null and kept.standing(_world.fx):
		for bit: FxParticle in kept.bits:
			bit.age = 0.0
			bit.life = stand
		return kept.middle
	var aim: CharacterSprite = _world.character(target)
	if aim != null:
		toward = aim.position.x
	var facing: float = 1.0 if is_nan(toward) or toward >= user.position.x else -1.0
	var middle: Vector2 = user.position + DOLL_AT * Vector2(facing, 1.0)
	var doll: Doll = kept if kept != null else Doll.new()
	_dolls[id] = doll
	doll.middle = middle
	doll.bits.clear()
	for cell: Array in DOLL_CELLS:
		var bit: FxParticle = _particle(&"doll")
		if bit == null:
			break
		var place: Vector2 = cell[0]
		var stitch: bool = cell[1]
		bit.color = _tone.colour if stitch else _bone
		bit.life = stand
		bit.start(middle + place)
		doll.bits.append(bit)
	return middle


## A pin going into the doll at [param middle], its way chosen by [param turn].
func _pin(middle: Vector2, turn: int) -> void:
	var way: Vector2 = PIN_WAYS[posmod(turn, PIN_WAYS.size())]
	for step: int in 4:
		var bit: FxParticle = _particle(&"doll")
		if bit == null:
			return
		bit.color = _tone.hot if step == 3 else _white
		bit.life = DOLL_PIN_STAND / maxi(_world.speed, 1)
		bit.start(middle + way * (step + 1))


# --- Soul Siphon ---------------------------------------------------------------


## A wavering stream of a few squares from fighter [param to]'s chest back to fighter
## [param from]'s staff, each drifting toward the staff.
func _stream(from: int, to: int) -> void:
	var user: CharacterSprite = _world.character(from)
	var target: CharacterSprite = _world.character(to)
	if user == null or target == null:
		return
	var start: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var facing: float = signf(start.x - user.position.x) if start.x != user.position.x else 1.0
	var staff: Vector2 = user.position + Vector2(4.0 * facing, -SpellEffects.AIM_HEIGHT - 6.0)
	var seconds: float = STREAM_SECONDS / maxi(_world.speed, 1)
	var toward: Vector2 = (staff - start) / seconds
	for i: int in STREAM_BITS:
		var bit: FxParticle = _particle(&"siphon")
		if bit == null:
			return
		var s: float = float(i) / (STREAM_BITS - 1)
		var wave: float = sin(s * TAU * 1.5) * STREAM_WAVE * sin(PI * s)
		bit.color = _tone.hot if i % 3 == 0 else _tone.colour
		bit.velocity = toward * (1.0 - s)
		bit.life = seconds * (1.0 - 0.5 * s)
		bit.start(start.lerp(staff, s) + Vector2(0, wave))


## The party mends: a small rising violet cross on each hero whose body is drawn standing (a
## fallen hero's lies dead on screen from the moment its death is heard).
func _mend_party() -> void:
	var seconds: float = MEND_SECONDS / maxi(_world.speed, 1)
	for hero: Hero in _simulation.party.heroes:
		var drawn: CharacterSprite = _world.character(hero.id)
		if drawn == null or not drawn.visible or drawn.is_dead():
			continue
		var chest: Vector2 = drawn.position + Vector2(0, -SpellEffects.AIM_HEIGHT - 2.0)
		for place: Vector2 in MEND_CROSS:
			var bit: FxParticle = _particle(&"siphon_mend")
			if bit == null:
				return
			bit.color = _tone.hot if place == Vector2.ZERO else _tone.colour
			bit.velocity = Vector2(0, -16.0 * MEND_SECONDS / seconds)
			bit.life = seconds
			bit.start(chest + place)


## [param count] motes of [param kind] flying from [param from] to [param to].
func _motes_to(kind: StringName, from: Vector2, to: Vector2, count: int) -> void:
	for i: int in count:
		var bit: FxParticle = _particle(kind)
		if bit == null:
			return
		bit.color = _tone.hot
		bit.life = 0.3 / maxi(_world.speed, 1)
		bit.velocity = (to - from) / bit.life + Vector2(0, _rng.randf_range(-12.0, 12.0))
		bit.start(from)


# --- Big Juju ------------------------------------------------------------------


## The skull hangs over fighter [param event]'s target until its blow is due.
func _hang_skull(event: SimEvent) -> void:
	var target: CharacterSprite = _world.character(event.target_id)
	var ability: AbilityDef = Content.ability(event.ability_id)
	if target == null or ability == null or ability.effects.is_empty():
		return
	var seconds: float = ability.effects[0].delay / maxi(_world.speed, 1)
	_skull(Vector2(target.position.x, target.position.y - SKULL_HANG), Vector2.ZERO, seconds)


## The skull drops onto the floor at [param x], [param floor_y] the floor's row, and dust flies.
func _drop_skull(x: float, floor_y: float) -> void:
	var top := Vector2(x, floor_y - SKULL_HANG)
	var fall: float = SKULL_HANG / SKULL_FALL
	_skull(top, Vector2(0, fall), SKULL_FALL)
	for i: int in 8:
		var dust: FxParticle = _particle(&"juju")
		if dust == null:
			return
		dust.color = _tone.colour if i % 2 == 0 else _bone
		dust.velocity = Vector2(_rng.randf_range(-70.0, 70.0), -_rng.randf_range(30.0, 80.0))
		dust.gravity = 300.0
		dust.floor_y = floor_y
		dust.life = SKULL_FALL + _rng.randf_range(0.2, 0.35)
		dust.start(Vector2(x, floor_y - 3.0))


func _skull(middle: Vector2, velocity: Vector2, seconds: float) -> void:
	for cell: Array in SKULL_CELLS:
		var bit: FxParticle = _particle(&"juju")
		if bit == null:
			return
		var place: Vector2 = cell[0]
		var eye: bool = cell[1]
		bit.color = _tone.hot if eye else _bone
		bit.size = 2
		bit.velocity = velocity
		bit.life = seconds
		bit.start(middle + place * 2.0)


# --- Shared --------------------------------------------------------------------


## A small puff of [param kind] at [param at], [param size] pixels, as short as the world's speed
## makes the landings that send it.
func _puff(kind: StringName, at: Vector2, size: int) -> void:
	var flash: FxParticle = _particle(kind)
	if flash == null:
		return
	flash.shape = FxParticle.Shape.PUFF
	flash.color = _tone.hot
	flash.size = size
	flash.life = 0.16 / maxi(_world.speed, 1)
	flash.start(at)


func _particle(kind: StringName) -> FxParticle:
	return SpellEffects._pooled(_world.fx, kind)
