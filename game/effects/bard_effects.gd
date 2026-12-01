class_name BardEffects
extends RefCounted
## The Bard's songs on screen, drawn for [SpellEffects] in its particles (the spell budget, kinds
## &"sound_arc", &"swell", &"tune" and &"bass"), all in the Bard's pinks.
##
## At use ([method land]): Ballad's arcs of sound fly from the Bard to its target, reaching it as
## its first strike lands; Crescendo's first, smallest wave rolls out; Earworm's wavering staff of
## notes stands from the Bard to its target while the tune plays; Bassline's row of bars races
## along the floor to its target. At each later landing on enemies ([method landed_later]): an arc
## striking for Ballad, a wave for Crescendo, each later one bigger, notes circling the target's
## head for Earworm, bars leaping up from the floor for Bassline. Whether a landing is on enemies,
## and which of its ability's effects it is, is read from the hero's own nodes, never from the
## fight, which is gone by the time the landing that ends it is heard. A landing that helps the
## party draws nothing here: the statuses' marks show it.

## The kinds drawn here.
const OWN: Array[StringName] = [&"sound_arc", &"swell", &"tune", &"bass"]
## The Bard's colours, darkest first, and the one each tip is drawn in.
const PINKS: Array[StringName] = [&"orchid", &"pink", &"peach"]
const TIP: StringName = &"white"
## Ballad: how many arcs fly at use, the pixels between them, and the seconds they take to reach
## the target (its first strike's delay).
const ARCS: int = 3
const ARC_GAP: float = 7.0
const ARC_FLIGHT: float = 0.5
## An arc's squares (two pixels each), from its middle, as it faces right: a ")" eleven pixels
## tall.
const ARC_CELLS: Array[Vector2] = [
	Vector2(-3, -5), Vector2(-1, -3), Vector2(0, 0), Vector2(-1, 3), Vector2(-3, 5)
]
## A note's squares from its head: the head, the stem, the flag.
const NOTE_CELLS: Array[Vector2] = [Vector2(0, 0), Vector2(1, -1), Vector2(1, -2), Vector2(2, -3)]
## Crescendo: each wave's radius in pixels and how fast it widens, by its size (0 to 3); the
## squares in its arc; how far round the arc goes each side of its middle; seconds it shows.
const WAVE_RADIUS: Array[float] = [5.0, 8.0, 11.0, 14.0]
const WAVE_SPEED: Array[float] = [30.0, 45.0, 60.0, 75.0]
const WAVE_SQUARES: Array[int] = [7, 9, 11, 13]
const WAVE_SPREAD: float = 1.1
const WAVE_LIFE: float = 0.35
## Earworm: the staff's three lines, pixels apart; a square every STAFF_STEP pixels; how far each
## line wavers and how many pixels make one wave; seconds it stands (the tune's length).
const STAFF_LINES: int = 3
const STAFF_GAP: float = 3.0
const STAFF_STEP: float = 4.0
const STAFF_WAVER: float = 2.0
const STAFF_WAVELENGTH: float = 20.0
const STAFF_LIFE: float = 1.3
## The notes circling the target's head: how many, how far out, how high over its feet, and how
## far round they have turned at each tick.
const CIRCLING: int = 3
const CIRCLE_RADIUS: Vector2 = Vector2(9.0, 3.0)
const CIRCLE_HEIGHT: float = 20.0
const CIRCLE_TURN: float = 0.9
## Bassline: the racing bars, the pixels between them and the tallest's height; seconds they take
## to reach the target (the boom's delay); the bars that leap up where it booms, and how high.
const RACING_BARS: Array[int] = [8, 6, 4, 3, 2]
const BAR_GAP: float = 4.0
const BAR_RACE: float = 0.5
const BOOM_BARS: int = 7
const BOOM_HEIGHTS: Array[int] = [5, 9, 13, 7, 11, 6, 10]

var _world: World
var _simulation: Simulation
## Per hero id: its nodes as last read, and the [member Hero.talents_changed] they were read at.
var _taken: Dictionary[int, Array] = {}
var _taken_at: Dictionary[int, int] = {}
## The node id of each augment asked about, made once.
var _node_ids: Dictionary[AugmentDef, StringName] = {}


func _init(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation


## The look of [param kind] as fighter [param event]'s ability lands at use.
func land(kind: StringName, event: SimEvent) -> void:
	var user: CharacterSprite = _world.character(event.source_id)
	var target: CharacterSprite = _world.character(event.target_id)
	if user == null or target == null:
		return
	var from: Vector2 = user.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	var to: Vector2 = target.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	match kind:
		&"sound_arc":
			_flying_arcs(from, to)
		&"swell":
			_wave(from, to, 0)
		&"tune":
			_staff(from, to)
		&"bass":
			_racing_bars(user.position, target.position.x)


## A later landing of one fighter's ability (EFFECT_LANDED): its look when it lands on enemies.
## One on the Bard's own side (Standing Ovation, Groove), or of any other ability, shows nothing.
func landed_later(event: SimEvent) -> void:
	var kind: StringName = SpellEffects.KINDS.get(event.ability_id, &"")
	if not kind in OWN:
		return
	var user: CharacterSprite = _world.character(event.source_id)
	var effect: AbilityEffect = _effect_of(event)
	if user == null or effect == null or not _on_foes(effect):
		return
	var at := Vector2(event.x * World.TILE, user.position.y - SpellEffects.AIM_HEIGHT)
	var from: Vector2 = user.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	match kind:
		&"sound_arc":
			_struck_arc(from, at)
		&"swell":
			_wave(from, at, mini(event.target_id, WAVE_RADIUS.size() - 1))
		&"tune":
			_circling_notes(Vector2(at.x, user.position.y), event.tick)
		&"bass":
			_boom(Vector2(at.x, user.position.y), event.radius * World.TILE)


## The effect [param event] tells of. Its index counts the ability's own effects, then the adds
## of each augment the hero holds, in the ability's order, as [method AbilityDef.augmented] lays
## them; null when the hero or the effect is not found.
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


static func _on_foes(effect: AbilityEffect) -> bool:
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


## Ballad at use: [constant ARCS] arcs one behind another leave the Bard's chest at [param from]
## and fly to [param to], the first reaching it in [constant ARC_FLIGHT] seconds.
func _flying_arcs(from: Vector2, to: Vector2) -> void:
	var facing: float = 1.0 if to.x >= from.x else -1.0
	var speed: float = maxf(absf(to.x - from.x), 1.0) / ARC_FLIGHT
	for a: int in ARCS:
		var start: Vector2 = from - Vector2(ARC_GAP * a * facing, 0.0)
		var life: float = (absf(to.x - start.x)) / speed
		_arc_at(start, facing, Vector2(speed * facing, 0.0), life, PINKS[(a + 2) % PINKS.size()])


## Ballad's later strike: an arc bursting on the place [param at], facing away from [param from],
## and a few motes thrown off it.
func _struck_arc(from: Vector2, at: Vector2) -> void:
	var facing: float = 1.0 if at.x >= from.x else -1.0
	_arc_at(at, facing, Vector2(30.0 * facing, 0.0), 0.25, &"pink")
	for i: int in 3:
		var mote: FxParticle = _particle(&"sound_arc")
		if mote == null:
			return
		mote.color = Palette.color(TIP if i == 0 else &"orchid")
		mote.velocity = Vector2(facing * (20.0 + 15.0 * i), -30.0 + 30.0 * i)
		mote.life = 0.3
		mote.start(at)


## One ")" arc of sound at [param at], facing [param facing], moving at [param velocity] for
## [param life] seconds, in [param color_name] with a white tip.
func _arc_at(
	at: Vector2, facing: float, velocity: Vector2, life: float, color_name: StringName
) -> void:
	for i: int in ARC_CELLS.size():
		var bit: FxParticle = _particle(&"sound_arc")
		if bit == null:
			return
		bit.color = Palette.color(TIP if i == 2 else color_name)
		bit.size = 2
		bit.velocity = velocity
		bit.life = life
		bit.start(at + ARC_CELLS[i] * Vector2(facing, 1.0))


## Crescendo's wave of [param size] (0 to 3, each bigger): a ")" bending round the place
## [param to] on the side away from the Bard at [param from], widening as it passes.
func _wave(from: Vector2, to: Vector2, size: int) -> void:
	var facing: float = 1.0 if to.x >= from.x else -1.0
	var radius: float = WAVE_RADIUS[size]
	var centre: Vector2 = to - Vector2(radius * facing, 0.0)
	var squares: int = WAVE_SQUARES[size]
	var color_name: StringName = PINKS[mini(size, PINKS.size() - 1)]
	for i: int in squares:
		var bit: FxParticle = _particle(&"swell")
		if bit == null:
			return
		var angle: float = lerpf(-WAVE_SPREAD, WAVE_SPREAD, float(i) / (squares - 1))
		var out := Vector2(cos(angle) * facing, sin(angle))
		var middle: bool = i * 2 == squares - 1
		bit.color = Palette.color(TIP if middle or (size == 3 and i % 2 == 0) else color_name)
		bit.size = 2 if size < 2 else 3
		bit.velocity = out * WAVE_SPEED[size]
		bit.life = WAVE_LIFE
		bit.start(centre + out * radius)


## Earworm at use: a staff of [constant STAFF_LINES] wavering lines from the Bard's hand at
## [param from] to the target at [param to], standing while the tune plays, and a note riding it.
func _staff(from: Vector2, to: Vector2) -> void:
	var facing: float = 1.0 if to.x >= from.x else -1.0
	var hand: Vector2 = from + Vector2(5.0 * facing, 0.0)
	var length: float = absf(to.x - hand.x)
	var steps: int = clampi(floori(length / STAFF_STEP), 1, 40)
	for line: int in STAFF_LINES:
		var lift: float = (line - (STAFF_LINES - 1) / 2.0) * STAFF_GAP
		for i: int in steps + 1:
			var bit: FxParticle = _particle(&"tune")
			if bit == null:
				return
			var x: float = hand.x + facing * i * STAFF_STEP
			var waver: float = STAFF_WAVER * sin(TAU * i * STAFF_STEP / STAFF_WAVELENGTH)
			bit.color = Palette.color(&"pink" if line == 1 else &"orchid")
			bit.life = STAFF_LIFE
			bit.start(Vector2(x, lerpf(hand.y, to.y, float(i) / steps) + lift + waver).round())
	_note(hand + Vector2(0, -2), Vector2(facing * length / STAFF_LIFE, 0.0), STAFF_LIFE)


## Earworm's later landing: [constant CIRCLING] notes round the head of the one standing on
## [param feet], turned further round at each [param tick] so the tune's landings read as notes
## going round.
func _circling_notes(feet: Vector2, tick: int) -> void:
	var head: Vector2 = feet + Vector2(0, -CIRCLE_HEIGHT)
	for i: int in CIRCLING:
		var angle: float = tick * CIRCLE_TURN + TAU * i / CIRCLING
		var round_by := Vector2(cos(angle), sin(angle)) * CIRCLE_RADIUS
		var along := Vector2(-sin(angle), cos(angle)) * CIRCLE_RADIUS * 3.0
		_note(head + round_by, along, 0.4)


## A note of the tune: a white head and a pink stem and flag, at [param at], moving at
## [param velocity] for [param life] seconds.
func _note(at: Vector2, velocity: Vector2, life: float) -> void:
	for i: int in NOTE_CELLS.size():
		var bit: FxParticle = _particle(&"tune")
		if bit == null:
			return
		bit.color = Palette.color(TIP if i == 0 else &"pink")
		bit.size = 2 if i == 0 else 1
		bit.velocity = velocity
		bit.life = life
		bit.start(at + NOTE_CELLS[i])


## Bassline at use: a row of bars, tallest in front, racing along the floor from the Bard's feet
## at [param feet] to the place [param to_x], reaching it in [constant BAR_RACE] seconds.
func _racing_bars(feet: Vector2, to_x: float) -> void:
	var facing: float = 1.0 if to_x >= feet.x else -1.0
	var speed: float = maxf(absf(to_x - feet.x), 1.0) / BAR_RACE
	for i: int in RACING_BARS.size():
		var start: Vector2 = feet - Vector2(BAR_GAP * i * facing, 0.0)
		var life: float = absf(to_x - start.x) / speed
		_bar(start, RACING_BARS[i], Vector2(speed * facing, 0.0), life, PINKS[2 - mini(i, 2)])


## Bassline's boom: bars leaping up from the floor across [param width] pixels each side of
## [param feet].
func _boom(feet: Vector2, width: float) -> void:
	var half: float = maxf(width, 6.0)
	for i: int in BOOM_BARS:
		var x: float = lerpf(-half, half, float(i) / (BOOM_BARS - 1))
		var color_name: StringName = TIP if i * 2 == BOOM_BARS - 1 else PINKS[i % PINKS.size()]
		_bar(feet + Vector2(x, 0.0), BOOM_HEIGHTS[i], Vector2.ZERO, 0.35, color_name)


## One bar of [param height] pixels standing on [param feet], moving at [param velocity] for
## [param life] seconds.
func _bar(
	feet: Vector2, height: int, velocity: Vector2, life: float, color_name: StringName
) -> void:
	var bar: FxParticle = _particle(&"bass")
	if bar == null:
		return
	bar.shape = FxParticle.Shape.COLUMN
	bar.color = Palette.color(color_name)
	bar.size = 3
	bar.height = height
	bar.velocity = velocity
	bar.life = life
	bar.start(feet)


func _particle(kind: StringName) -> FxParticle:
	return SpellEffects._pooled(_world.fx, kind)
