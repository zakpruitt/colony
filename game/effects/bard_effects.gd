class_name BardEffects
extends RefCounted
## The Bard's songs on screen, drawn for [SpellEffects] in its particles (the spell budget, kinds
## &"sound_arc", &"swell", &"tune" and &"bass"), all in the Bard's pinks.
##
## At use ([method land]): Ballad's arcs of sound fly from the Bard to its target, reaching it as
## its first strike lands; Crescendo's smallest swell leaves the Bard; a short phrase of Earworm's
## wavering staff, a note riding it, flows from the Bard to its target, reaching it as the tune
## starts; Bassline's row of bars races along the floor to its target, reaching it as it booms.
## At each later landing that hurts enemies ([method landed_later]): an arc striking for Ballad, a
## wave bending round the target for Crescendo, each later one bigger, notes circling the
## target's head for Earworm (round everyone near it for one that lands around it), bars leaping
## up from the floor for Bassline. Which effect a landing is comes from [LaterLayout]. A landing
## that helps the party, or only gives a status beside a blow of the same moment, draws nothing
## here: the statuses' marks show it. Every look is a small fixed count of particles whatever the
## distance, so the tune and its echoes keep well under a third of the spell budget.

## The kinds drawn here.
const OWN: Array[StringName] = [&"sound_arc", &"swell", &"tune", &"bass"]
## The Bard's colours, darkest first, and the one each tip is drawn in.
const PINKS: Array[StringName] = [&"orchid", &"pink", &"peach"]
const TIP: StringName = &"white"
## Ballad: how many arcs fly at use and the pixels between them.
const ARCS: int = 3
const ARC_GAP: float = 7.0
## An arc's squares (two pixels each), from its middle, as it faces right: a ")" eleven pixels
## tall.
const ARC_CELLS: Array[Vector2] = [
	Vector2(-3, -5), Vector2(-1, -3), Vector2(0, 0), Vector2(-1, 3), Vector2(-3, 5)
]
## A note's squares from its head: the head, then its stem.
const NOTE_CELLS: Array[Vector2] = [Vector2(0, 0), Vector2(1, -2)]
## Crescendo: each wave's radius in pixels and how fast it widens, by its size (0, the swell at
## use, to 4); the squares in its arc; how far round the arc goes each side of its middle; seconds
## it shows.
const WAVE_RADIUS: Array[float] = [3.0, 6.0, 9.0, 12.0, 15.0]
const WAVE_SPEED: Array[float] = [20.0, 35.0, 50.0, 65.0, 80.0]
const WAVE_SQUARES: Array[int] = [5, 7, 9, 11, 13]
const WAVE_SPREAD: float = 1.1
const WAVE_LIFE: float = 0.35
## Earworm: the staff phrase's three lines, pixels apart; its squares on each line, STAFF_STEP
## pixels apart; how far each line wavers and how many pixels make one wave.
const STAFF_LINES: int = 3
const STAFF_GAP: float = 3.0
const STAFF_SQUARES: int = 5
const STAFF_STEP: float = 4.0
const STAFF_WAVER: float = 2.0
const STAFF_WAVELENGTH: float = 20.0
## The notes circling the target's head: how many, how far out (wider by the landing's radius in
## tiles, for one around the target), how high over its feet, how far round they have turned at
## each tick, and the seconds each shows (less than the tune's beat, so landings never pile up).
const CIRCLING: int = 3
const CIRCLE_RADIUS: Vector2 = Vector2(9.0, 3.0)
const CIRCLE_HEIGHT: float = 20.0
const CIRCLE_TURN: float = 0.9
const CIRCLE_LIFE: float = 0.35
## Bassline: the racing bars' heights, tallest in front, and the pixels between them; the bars
## that leap up where it booms, and how high.
const RACING_BARS: Array[int] = [8, 6, 4, 3, 2]
const BAR_GAP: float = 4.0
const BOOM_BARS: int = 7
const BOOM_HEIGHTS: Array[int] = [5, 9, 13, 7, 11, 6, 10]

var _world: World
var _layout: LaterLayout
## Seconds from use to the first landing of Ballad (its arcs' flight), Earworm (the staff's) and
## Bassline (the bars' race), read from their data once.
var _arc_flight: float
var _staff_flight: float
var _bar_race: float


func _init(world: World, layout: LaterLayout) -> void:
	_world = world
	_layout = layout
	_arc_flight = _first_delay(&"ballad")
	_staff_flight = _first_delay(&"earworm")
	_bar_race = _first_delay(&"bassline")


## The delay of [param ability_id]'s first effect, or half a second if it has none.
static func _first_delay(ability_id: StringName) -> float:
	var ability: AbilityDef = Content.ability(ability_id)
	if ability == null or ability.effects.is_empty() or ability.effects[0].delay <= 0.0:
		return 0.5
	return ability.effects[0].delay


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
			var ahead := Vector2(6.0 if to.x >= from.x else -6.0, 0.0)
			_wave(from - ahead, from + ahead, 0)
		&"tune":
			_staff(from, to)
		&"bass":
			_racing_bars(user.position, target.position.x)


## A later landing of one fighter's ability (EFFECT_LANDED): its look when it hurts enemies.
## One on the Bard's own side (Standing Ovation, Groove), a status alone (The Drop, Dizzy), or
## one of any other ability, shows nothing.
func landed_later(event: SimEvent) -> void:
	var kind: StringName = SpellEffects.KINDS.get(event.ability_id, &"")
	if not kind in OWN:
		return
	var user: CharacterSprite = _world.character(event.source_id)
	var effect: AbilityEffect = _layout.effect_of(event)
	if user == null or not LaterLayout.on_foes(effect):
		return
	if effect.does != AbilityEffect.Does.DAMAGE:
		return
	var at := Vector2(event.x * World.TILE, user.position.y - SpellEffects.AIM_HEIGHT)
	var from: Vector2 = user.position + Vector2(0, -SpellEffects.AIM_HEIGHT)
	match kind:
		&"sound_arc":
			_struck_arc(from, at)
		&"swell":
			_wave(from, at, mini(event.target_id + 1, WAVE_RADIUS.size() - 1))
		&"tune":
			_circling_notes(Vector2(at.x, user.position.y), event.tick, event.radius)
		&"bass":
			_boom(Vector2(at.x, user.position.y), event.radius * World.TILE)


## Ballad at use: [constant ARCS] arcs one behind another leave the Bard's chest at [param from]
## and fly to [param to], the first reaching it as Ballad's first strike lands.
func _flying_arcs(from: Vector2, to: Vector2) -> void:
	var facing: float = 1.0 if to.x >= from.x else -1.0
	var speed: float = maxf(absf(to.x - from.x), 1.0) / _arc_flight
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


## Crescendo's wave of [param size] (0 to 4, each bigger): a ")" bending round the place
## [param to] on the side away from [param from], widening as it passes.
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


## Earworm at use: a phrase of [constant STAFF_LINES] wavering lines, [constant STAFF_SQUARES]
## squares long, and a note riding it, flowing from the Bard's hand at [param from] to the target
## at [param to] and reaching it as the tune starts.
func _staff(from: Vector2, to: Vector2) -> void:
	var facing: float = 1.0 if to.x >= from.x else -1.0
	var hand: Vector2 = from + Vector2(5.0 * facing, 0.0)
	var velocity: Vector2 = (to - hand) / _staff_flight
	for line: int in STAFF_LINES:
		var lift: float = (line - (STAFF_LINES - 1) / 2.0) * STAFF_GAP
		for i: int in STAFF_SQUARES:
			var bit: FxParticle = _particle(&"tune")
			if bit == null:
				return
			var back: float = i * STAFF_STEP
			var waver: float = STAFF_WAVER * sin(TAU * back / STAFF_WAVELENGTH)
			bit.color = Palette.color(&"pink" if line == 1 else &"orchid")
			bit.velocity = velocity
			bit.life = _staff_flight
			bit.start(Vector2(hand.x - facing * back, hand.y + lift + waver).round())
	_note(hand + Vector2(0, -STAFF_GAP * 2.0), velocity, _staff_flight)


## Earworm's later landing: [constant CIRCLING] notes round the head of the one standing on
## [param feet], turned further round at each [param tick] so the tune's landings read as notes
## going round; round everyone within [param radius] tiles of it for one that lands around it.
func _circling_notes(feet: Vector2, tick: int, radius: float) -> void:
	var head: Vector2 = feet + Vector2(0, -CIRCLE_HEIGHT)
	var circle: Vector2 = CIRCLE_RADIUS + Vector2(radius * World.TILE, radius * 2.0)
	for i: int in CIRCLING:
		var angle: float = tick * CIRCLE_TURN + TAU * i / CIRCLING
		var round_by := Vector2(cos(angle), sin(angle)) * circle
		var along := Vector2(-sin(angle), cos(angle)) * circle * 3.0
		_note(head + round_by, along, CIRCLE_LIFE)


## A note of the tune: a white head and a pink stem, at [param at], moving at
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
## at [param feet] to the place [param to_x], reaching it as it booms.
func _racing_bars(feet: Vector2, to_x: float) -> void:
	var facing: float = 1.0 if to_x >= feet.x else -1.0
	var speed: float = maxf(absf(to_x - feet.x), 1.0) / _bar_race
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
