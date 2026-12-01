class_name WitchDoctorEffects
extends RefCounted
## The Witch Doctor's curses on screen, drawn for [SpellEffects] in its particles (the spell
## budget, kinds &"hex", &"doll", &"siphon" and &"juju", and &"siphon_mend" for the party's
## mending), in the Witch Doctor's violet ([method Deepglow.of_class]) with bone.
##
## At use ([method land]): spirits that circle the target and close in on it, a doll held by the
## Witch Doctor, a wavering stream from the target back to its staff, a skull hanging over the
## target. At each later landing ([method landed_later]): a pin into the doll for each of
## Pinprick's hits, a draw at the target or the party's mending for Soul Siphon, the skull
## dropping for Big Juju's blow. What a landing is, is read from the hero's own nodes, never from
## the fight, which is gone by the time the landing that ends it is heard; where it lands, from
## the event and the sprites.

## The spirits of a swarm: how many, the seconds they circle, the pixels they start out from the
## target's chest and how fast they turn (radians a second).
const SPIRITS: int = 5
const ORBIT_SECONDS: float = 0.5
const ORBIT_FROM: float = 16.0
const ORBIT_TURN: float = 9.0
## Pixels a spirit moves before it leaves a square of trail behind.
const TRAIL_STEP: float = 3.0
## The doll: seconds it stands as it is held up and again at each pin, and its place from the
## Witch Doctor's feet, x toward the target. Its squares, each a place from its middle and
## whether it is a stitch.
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
var _orbits: Array[Orbit] = []
## Per hero id: its nodes as last read, and the [member Hero.talents_changed] they were read at.
var _taken: Dictionary[int, Array] = {}
var _taken_at: Dictionary[int, int] = {}
## The node id of each augment asked about, made once.
var _node_ids: Dictionary[AugmentDef, StringName] = {}


## A swarm circling one fighter: whom, its seconds so far, and its spirits.
class Orbit:
	var target: int
	var time: float = 0.0
	var heads: Array[FxParticle] = []
	var last: Array[Vector2] = []


func _init(world: World, simulation: Simulation, rng: RandomNumberGenerator) -> void:
	_world = world
	_simulation = simulation
	_rng = rng
	_tone = Deepglow.of_class(&"witch_doctor")
	_bone = Palette.color(&"sand")
	_white = Palette.color(&"white")


## The look of [param kind] as fighter [param event]'s ability lands at use.
func land(kind: StringName, event: SimEvent) -> void:
	match kind:
		&"hex":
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
	var effect: AbilityEffect = _effect_of(event)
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
	for orbit: Orbit in _orbits.duplicate():
		_circle(orbit, delta)


## Forgets every swarm (its particles are the spell budget's, taken with the rest).
func clear() -> void:
	_orbits.clear()


# --- Hex Swarm -----------------------------------------------------------------


## Spirits round fighter [param id]'s chest, to circle it and close in.
func _swarm(id: int) -> void:
	if _world.character(id) == null:
		return
	var orbit := Orbit.new()
	orbit.target = id
	for i: int in SPIRITS:
		var head: FxParticle = _particle(&"hex")
		if head == null:
			break
		head.color = _tone.hot if i % 2 == 0 else _tone.colour
		head.size = 2
		head.life = 10.0  # kept young while it circles, and taken when it closes in
		orbit.heads.append(head)
		orbit.last.append(Vector2.INF)
	_orbits.append(orbit)
	_circle(orbit, 0.0)


func _circle(orbit: Orbit, delta: float) -> void:
	orbit.time += delta
	var target: CharacterSprite = _world.character(orbit.target)
	var done: bool = target == null or orbit.time >= ORBIT_SECONDS
	if done:
		_orbits.erase(orbit)
		for head: FxParticle in orbit.heads:
			if is_instance_valid(head) and _world.fx.has(head):
				_world.fx.remove(head)
		if target != null:
			_puff(&"hex", target.position + Vector2(0, -SpellEffects.AIM_HEIGHT), 6)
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
			var bit: FxParticle = _particle(&"hex")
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
	var aim: CharacterSprite = _world.character(target)
	if aim != null:
		toward = aim.position.x
	var facing: float = 1.0 if is_nan(toward) or toward >= user.position.x else -1.0
	var middle: Vector2 = user.position + DOLL_AT * Vector2(facing, 1.0)
	for cell: Array in DOLL_CELLS:
		var bit: FxParticle = _particle(&"doll")
		if bit == null:
			break
		var place: Vector2 = cell[0]
		var stitch: bool = cell[1]
		bit.color = _tone.colour if stitch else _bone
		bit.life = seconds
		bit.start(middle + place)
	return middle


## A pin going into the doll at [param middle], its way chosen by [param turn].
func _pin(middle: Vector2, turn: int) -> void:
	var way: Vector2 = PIN_WAYS[posmod(turn, PIN_WAYS.size())]
	for step: int in 4:
		var bit: FxParticle = _particle(&"doll")
		if bit == null:
			return
		bit.color = _tone.hot if step == 3 else _white
		bit.life = DOLL_PIN_STAND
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
	var toward: Vector2 = (staff - start) / STREAM_SECONDS
	for i: int in STREAM_BITS:
		var bit: FxParticle = _particle(&"siphon")
		if bit == null:
			return
		var s: float = float(i) / (STREAM_BITS - 1)
		var wave: float = sin(s * TAU * 1.5) * STREAM_WAVE * sin(PI * s)
		bit.color = _tone.hot if i % 3 == 0 else _tone.colour
		bit.velocity = toward * (1.0 - s)
		bit.life = STREAM_SECONDS * (1.0 - 0.5 * s)
		bit.start(start.lerp(staff, s) + Vector2(0, wave))


## The party mends: a small rising violet cross on each hero drawn standing.
func _mend_party() -> void:
	for hero: Hero in _simulation.party.heroes:
		var drawn: CharacterSprite = _world.character(hero.id)
		if drawn == null or not drawn.visible or hero.health <= 0:
			continue
		var chest: Vector2 = drawn.position + Vector2(0, -SpellEffects.AIM_HEIGHT - 2.0)
		for place: Vector2 in MEND_CROSS:
			var bit: FxParticle = _particle(&"siphon_mend")
			if bit == null:
				return
			bit.color = _tone.hot if place == Vector2.ZERO else _tone.colour
			bit.velocity = Vector2(0, -16.0)
			bit.life = 0.45
			bit.start(chest + place)


## [param count] motes of [param kind] flying from [param from] to [param to].
func _motes_to(kind: StringName, from: Vector2, to: Vector2, count: int) -> void:
	for i: int in count:
		var bit: FxParticle = _particle(kind)
		if bit == null:
			return
		bit.color = _tone.hot
		bit.life = 0.3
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


## A small puff of [param kind] at [param at], [param size] pixels.
func _puff(kind: StringName, at: Vector2, size: int) -> void:
	var flash: FxParticle = _particle(kind)
	if flash == null:
		return
	flash.shape = FxParticle.Shape.PUFF
	flash.color = _tone.hot
	flash.size = size
	flash.life = 0.16
	flash.start(at)


## The effect the later landing [param event] tells of. Its index counts the ability's own
## effects, then the adds of each augment the hero holds, in the ability's order, as
## [method AbilityDef.augmented] lays them.
func _effect_of(event: SimEvent) -> AbilityEffect:
	var ability: AbilityDef = Content.ability(event.ability_id)
	var hero: Hero = _simulation.party.hero(event.source_id)
	if ability == null or hero == null:
		return null
	var index: int = event.target_id
	if index < ability.effects.size():
		return ability.effects[index]
	index -= ability.effects.size()
	var taken: Array = _taken_by(hero)
	for augment: AugmentDef in ability.augments:
		if not taken.has(_node_id(ability.id, augment)):
			continue
		if index < augment.adds.size():
			return augment.adds[index]
		index -= augment.adds.size()
	return null


## [param hero]'s nodes, read again only after they changed.
func _taken_by(hero: Hero) -> Array:
	if _taken_at.get(hero.id, -1) != hero.talents_changed:
		_taken[hero.id] = hero.talents()
		_taken_at[hero.id] = hero.talents_changed
	return _taken[hero.id]


func _node_id(ability_id: StringName, augment: AugmentDef) -> StringName:
	if not _node_ids.has(augment):
		_node_ids[augment] = AbilityTree.node_of(ability_id, augment.id)
	return _node_ids[augment]


func _particle(kind: StringName) -> FxParticle:
	return SpellEffects._pooled(_world.fx, kind)
