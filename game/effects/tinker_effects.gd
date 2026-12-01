class_name TinkerEffects
extends RefCounted
## The Tinker's work on screen, drawn for [SpellEffects] in its particles (the spell budget, kinds
## &"gadget", &"sentry", &"scan" and &"welder"): all hard lines and squares in the gear colours,
## never a ring.
##
## At use ([method land]): a lobbed gadget's square burst, a small sentry standing in front of its
## fighter, a straight beam with brackets round the one it scans, a welder's zig-zag arc. At each
## later landing on a single enemy ([method landed_later]): the sentry standing again for its
## shot, or the welder's sparks. Whether a landing is on an enemy is read from the hero's own
## nodes, never from the fight, which is gone by the time the landing that ends it is heard.

## Pixels a lobbed gadget rises above the straight line to its target.
const LOB_HEIGHT: float = 14.0
## Seconds a sentry stands as it is set down (until its first shot) and again at each shot; pixels
## it stands in front of its fighter.
const SENTRY_STAND: float = 0.7
const SENTRY_SHOT_STAND: float = 0.5
const SENTRY_AHEAD: float = 10.0
## The sentry's squares, each its place from the floor before it (x toward its target) and colour:
## a box with a lit eye, two feet and a barrel.
const SENTRY_CELLS: Array[Array] = [
	[Vector2(-2, -5), &"steel"],
	[Vector2(0, -5), &"silver"],
	[Vector2(2, -5), &"steel"],
	[Vector2(-2, -3), &"steel"],
	[Vector2(0, -3), &"cyan"],
	[Vector2(2, -3), &"steel"],
	[Vector2(-2, -1), &"slate"],
	[Vector2(2, -1), &"slate"],
	[Vector2(4, -4), &"steel"],
	[Vector2(6, -4), &"steel"],
]
## The scan's four corner brackets round its target's chest: each its tip and a square along each
## side, as seen from the top left corner.
const SCAN_CORNERS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)
]
const SCAN_BRACKET: Array[Vector2] = [Vector2(6, 8), Vector2(4, 8), Vector2(6, 6)]

var _world: World
var _simulation: Simulation
var _rng: RandomNumberGenerator
## Per hero id: its nodes as last read, and the [member Hero.talents_changed] they were read at.
var _taken: Dictionary[int, Array] = {}
var _taken_at: Dictionary[int, int] = {}
## The node id of each augment asked about, made once.
var _node_ids: Dictionary[AugmentDef, StringName] = {}


func _init(world: World, simulation: Simulation, rng: RandomNumberGenerator) -> void:
	_world = world
	_simulation = simulation
	_rng = rng


## The look of [param kind] as fighter [param event]'s ability lands at use.
func land(kind: StringName, event: SimEvent) -> void:
	match kind:
		&"gadget":
			_square_burst(event.target_id)
		&"sentry":
			_sentry(event.source_id, event.target_id, SENTRY_STAND)
		&"scan":
			_scan(event.source_id, event.target_id)
		&"welder":
			_arc(event.source_id, event.target_id)


## A later landing of one fighter's ability on a single fighter (EFFECT_LANDED, radius 0): a
## sentry's shot or a welder's sparks when it is on an enemy. One on its own side (Patch Up), or
## of any other ability, shows nothing here.
func landed_later(event: SimEvent) -> void:
	var kind: StringName = SpellEffects.KINDS.get(event.ability_id, &"")
	if kind != &"sentry" and kind != &"welder":
		return
	var user: CharacterSprite = _world.character(event.source_id)
	if user == null or not _on_foes(event):
		return
	var at := Vector2(event.x * World.TILE, user.position.y - SpellEffects.AIM_HEIGHT)
	if kind == &"sentry":
		var muzzle: Vector2 = _sentry(event.source_id, -1, SENTRY_SHOT_STAND, at.x)
		_dashes(&"sentry", muzzle, at + Vector2(0, 6), 0.12)
		_flash(&"sentry", at + Vector2(0, 6))
	else:
		_sparks(&"welder", at, 5)


## Whether the effect [param event] tells of lands on its user's enemies. Its index counts the
## ability's own effects, then the adds of each augment the hero holds, in the ability's order, as
## [method AbilityDef.augmented] lays them.
func _on_foes(event: SimEvent) -> bool:
	var ability: AbilityDef = Content.ability(event.ability_id)
	var hero: Hero = _simulation.party.hero(event.source_id)
	if ability == null or hero == null:
		return false
	var index: int = event.target_id
	var effect: AbilityEffect = ability.effects[index] if index < ability.effects.size() else null
	if effect == null:
		index -= ability.effects.size()
		var taken: Array = _taken_by(hero)
		for augment: AugmentDef in ability.augments:
			if not taken.has(_node_id(ability.id, augment)):
				continue
			if index < augment.adds.size():
				effect = augment.adds[index]
				break
			index -= augment.adds.size()
	if effect == null:
		return false
	return effect.lands != AbilityEffect.Lands.SELF and effect.lands != AbilityEffect.Lands.ALLIES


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


## A square burst on fighter [param id]: a square of cyan that grows out from its chest, and a
## white square at its heart.
func _square_burst(id: int) -> void:
	var target: CharacterSprite = _world.character(id)
	if target == null:
		return
	var at: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var core: FxParticle = _particle(&"gadget")
	if core != null:
		core.color = Palette.color(&"white")
		core.size = 5
		core.life = 0.14
		core.start(at)
	for side: int in 4:  # each side a row of squares moving out with it, so the square stays one
		for step: int in 5:
			var along: float = lerpf(-2.0, 2.0, step / 4.0)
			var offset := Vector2(along, 2.0) if side < 2 else Vector2(2.0, along)
			if side % 2 == 1:
				offset = -offset
			var bit: FxParticle = _particle(&"gadget")
			if bit == null:
				return
			bit.color = Palette.color(&"cyan" if step % 2 == 0 else &"white")
			bit.velocity = offset * 22.0
			bit.life = 0.32
			bit.start(at + offset)
	_sparks(&"gadget", at, 6)


## A small sentry, a box of squares with its barrel out, standing on the floor in front of fighter
## [param id] toward fighter [param target] (or the place [param toward], in pixels) for
## [param seconds]; the muzzle's place.
func _sentry(id: int, target: int, seconds: float, toward: float = NAN) -> Vector2:
	var user: CharacterSprite = _world.character(id)
	if user == null:
		return Vector2.ZERO
	var aim: CharacterSprite = _world.character(target)
	if aim != null:
		toward = aim.position.x
	var facing: float = 1.0 if is_nan(toward) or toward >= user.position.x else -1.0
	var feet: Vector2 = user.position + Vector2(SENTRY_AHEAD * facing, 0.0)
	for cell: Array in SENTRY_CELLS:
		var bit: FxParticle = _particle(&"sentry")
		if bit == null:
			break
		var color_name: StringName = cell[1]
		var place: Vector2 = cell[0]
		bit.color = Palette.color(color_name)
		bit.size = 2
		bit.life = seconds
		bit.start(feet + place * Vector2(facing, 1.0))
	return feet + Vector2(7.0 * facing, -4.0)


## A straight beam from fighter [param from]'s hand to fighter [param to], and brackets at the four
## corners round the one it scans.
func _scan(from: int, to: int) -> void:
	var user: CharacterSprite = _world.character(from)
	var target: CharacterSprite = _world.character(to)
	if user == null or target == null:
		return
	var at: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var facing: float = signf(at.x - user.position.x) if at.x != user.position.x else 1.0
	var hand: Vector2 = user.position + Vector2(5.0 * facing, -SpellEffects.AIM_HEIGHT)
	_dashes(&"scan", hand, Vector2(at.x, hand.y), 0.3)
	for corner: Vector2 in SCAN_CORNERS:
		for place: Vector2 in SCAN_BRACKET:
			var bit: FxParticle = _particle(&"scan")
			if bit == null:
				return
			bit.color = Palette.color(&"cyan")
			bit.life = 0.5
			bit.start(at + corner * place)


## The welder's arc: a hard zig-zag of squares from fighter [param from]'s torch to fighter
## [param to], and sparks where it bites.
func _arc(from: int, to: int) -> void:
	var user: CharacterSprite = _world.character(from)
	var target: CharacterSprite = _world.character(to)
	if user == null or target == null:
		return
	var at: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var facing: float = signf(at.x - user.position.x) if at.x != user.position.x else 1.0
	var torch: Vector2 = user.position + Vector2(5.0 * facing, -SpellEffects.AIM_HEIGHT + 2.0)
	var steps: int = clampi(ceili(torch.distance_to(at) / 6.0), 2, 16)
	var last: Vector2 = torch
	for i: int in steps:
		var next: Vector2 = torch.lerp(at, float(i + 1) / steps)
		if i < steps - 1:
			next.y += 3.0 if i % 2 == 0 else -3.0
		_dashes(&"welder", last, next, 0.16)
		last = next
	_sparks(&"welder", at, 8)


## A line of single squares of [param kind] from [param from] to [param to], one every two
## pixels, every third white, for [param seconds].
func _dashes(kind: StringName, from: Vector2, to: Vector2, seconds: float) -> void:
	var steps: int = clampi(ceili(from.distance_to(to) / 2.0), 1, 60)
	for i: int in steps + 1:
		var bit: FxParticle = _particle(kind)
		if bit == null:
			return
		bit.color = Palette.color(&"white" if i % 3 == 0 else &"cyan")
		bit.life = seconds
		bit.start(from.lerp(to, float(i) / steps).round())


## [param count] sparks of [param kind] spraying up from [param at] and falling.
func _sparks(kind: StringName, at: Vector2, count: int) -> void:
	var colors: Array = SpellEffects.FAMILIES[&"gear"]
	for i: int in count:
		var bit: FxParticle = _particle(kind)
		if bit == null:
			return
		var color_name: StringName = colors[i % colors.size()]
		bit.color = Palette.color(color_name)
		bit.velocity = Vector2(_rng.randf_range(-50.0, 50.0), -_rng.randf_range(30.0, 80.0))
		bit.gravity = 320.0
		bit.floor_y = at.y + SpellEffects.AIM_HEIGHT
		bit.life = _rng.randf_range(0.25, 0.45)
		bit.start(at)


## A small white puff of [param kind] at [param at], where a shot strikes.
func _flash(kind: StringName, at: Vector2) -> void:
	var flash: FxParticle = _particle(kind)
	if flash == null:
		return
	flash.shape = FxParticle.Shape.PUFF
	flash.color = Palette.color(&"white")
	flash.size = 3
	flash.life = 0.14
	flash.start(at)


func _particle(kind: StringName) -> FxParticle:
	return SpellEffects._pooled(_world.fx, kind)
