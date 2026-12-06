class_name WitchDoctorLook
extends RefCounted
## The look of one of the Witch Doctor's abilities: what [WitchDoctorDrawer] hands the ability's
## events and acts to. It begins one act a use through [member drawer], works out once as it
## begins whatever of its shape does not change (kept with [method WitchDoctorDrawer.keep]),
## keeps what its later landings start in that shape, and draws it with runs of pixels rather
## than a call a pixel. Shared by the looks: a ring ([method ring], an ellipse that may be
## dashed), a halo ([method halo]), a wave along the floor ([method floor_wave]), a disc
## ([method disc]), and motes and smoke thrown as the drawer's sparks.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## Points round a unit ring, at most, that a ring is drawn from.
const RING_POINTS: int = 96
## A halo: its seconds, and its half-width at first and at most (its half-height is half that).
const HALO_LIFE: float = 0.45
const HALO_FROM: float = 4.0
const HALO_MOST: float = 10.0
## A mote: its seconds in the air at most.
const MOTE_LIFE: float = 0.9
## A puff of smoke: its seconds.
const SMOKE_LIFE: float = 0.8
## The allies a mote rises over in one tick, at most; and fighters a look keeps a piece for.
const MOST_MOTED: int = 16
const MOST: int = 16
## The share of a dashed ring's every stretch that is left out.
const GAP: float = 0.45

var drawer: WitchDoctorDrawer
## A unit ring's points, worked out once.
var _unit := PackedVector2Array()
## The allies a mote has risen over in tick [member _moted_tick], the first [member _moted_count].
var _moted := PackedInt32Array()
var _moted_count: int = 0
var _moted_tick: int = -1


func _init(by: WitchDoctorDrawer) -> void:
	drawer = by
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))
	_moted.resize(MOST_MOTED)


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached [param count] fighters, their ids
## [method WitchDoctorDrawer.reached] from 0 on: [param augment] is the id of the augment that
## adds [param effect], or the ability's own id for one of its own.
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _count: int) -> void:
	pass


## A blow or heal ([param event]) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over. An act that waits on it is let end with it (its end tick set to 0 or above);
## one under way is let play out (its end tick -1, its life to when it is done).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## A mote rises over ally [param id]'s head, once in tick [param on_tick] however many of the
## ability's effects reach it.
func mote_over(id: int, on_tick: int) -> void:
	if id >= Expedition.FIRST_MONSTER_ID or not drawer.standing(id):
		return
	if on_tick != _moted_tick:
		_moted_tick = on_tick
		_moted_count = 0
	for i: int in _moted_count:
		if _moted[i] == id:
			return
	if _moted_count < MOST_MOTED:
		_moted[_moted_count] = id
		_moted_count += 1
	var rng: RandomNumberGenerator = drawer.rng()
	var over: Vector2 = drawer.head_of(id) + Vector2(rng.randf_range(-2.0, 2.0), -3.0)
	drawer.spark(over, Vector2(0.0, -rng.randf_range(14.0, 20.0)), tone().hot, MOTE_LIFE)
	drawer.spark(over + Vector2(0.0, 2.0), Vector2(0.0, -12.0), tone().colour, MOTE_LIFE * 0.8)


## [param count] motes thrown up from about [param at], [param spread] pixels either side and
## up to [param lift] pixels a second up beyond the least.
func motes(at: Vector2, count: int, spread: float, lift: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var from := at + Vector2(rng.randf_range(-spread, spread), 0.0)
		var way := Vector2(rng.randf_range(-spread, spread) * 2.0, -20.0 - rng.randf() * lift)
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		drawer.spark(from, way, colour, rng.randf_range(0.5, MOTE_LIFE), 30.0)


## [param count] puffs of smoke rising from about [param at], [param spread] pixels either side.
func smoke(at: Vector2, count: int, spread: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var from := at + Vector2(rng.randf_range(-spread, spread), -rng.randf() * 4.0)
		var way := Vector2(rng.randf_range(-3.0, 3.0), -rng.randf_range(10.0, 20.0))
		drawer.spark(from, way, tone().dim, SMOKE_LIFE)


## An ellipse about [param centre], [param radius] across and down, in [param colour], painted
## as runs along its rows and never on or under the floor's row; with [param dashes] above 0
## that many stretches round it, each with [constant GAP] of it left out, turned by
## [param turn] (a share of a stretch).
func ring(
	centre: Vector2, radius: Vector2, colour: Color, dashes: int = 0, turn: float = 0.0
) -> void:
	var count: int = _unit.size()
	if radius.x < 0.5:
		return
	var floor_y: int = roundi(drawer.floor_row())
	var step: int = maxi(1, count / maxi(8, ceili((radius.x + radius.y) * 4.0)))
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	var i: int = 0
	while i < count:
		var point: Vector2 = _unit[i]
		var lit: bool = dashes <= 0 or fposmod(float(i) / count * dashes + turn, 1.0) >= GAP
		i += step
		var x: int = roundi(centre.x + point.x * radius.x)
		var y: int = roundi(centre.y + point.y * radius.y)
		if not lit or y >= floor_y:
			if have:
				drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)
				have = false
			continue
		if have and y == row and absi(x - last) <= 1:
			last = x
			continue
		if have:
			drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)
		have = true
		row = y
		first = x
		last = x
	if have:
		drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)


## A halo about [param centre], [param since] seconds into its [constant HALO_LIFE]: a small
## ring opening out, hot at first, dashed as it goes.
func halo(centre: Vector2, since: float) -> void:
	if since < 0.0 or since >= HALO_LIFE:
		return
	var share: float = since / HALO_LIFE
	var wide: float = roundf(lerpf(HALO_FROM, HALO_MOST, ease_out(share)))
	var colour: Color = tone().hot if share < 0.25 else tone().colour
	ring(centre, Vector2(wide, maxf(roundf(wide * 0.5), 1.0)), colour, 12 if share >= 0.6 else 0)


## A wave along the floor from [param x] out to [param half] pixels each way, [param since]
## seconds into its [param life]: two short bands on the floor's top row running out to their
## ends, shortening as they go, the class colour over their outer ends.
func floor_wave(x: float, since: float, life: float, half: float) -> void:
	if since < 0.0 or since >= life:
		return
	var share: float = since / life
	var reach: int = roundi(half * ease_out(share))
	var band: int = maxi(roundi(half * 0.3 * (1.0 - share)), 1) + 1
	var row: int = roundi(drawer.floor_row()) - 1
	var mid: int = roundi(x)
	var from: int = maxi(reach - band, 0)
	var edge: int = mini(3, reach - from)
	drawer.px_rect(Rect2i(mid + from, row, reach - from + 1, 1), tone().hot)
	drawer.px_rect(Rect2i(mid - reach, row, reach - from + 1, 1), tone().hot)
	drawer.px_rect(Rect2i(mid + reach - edge, row - 1, edge + 1, 1), tone().colour)
	drawer.px_rect(Rect2i(mid - reach, row - 1, edge + 1, 1), tone().colour)


## A line of whole pixels from [param from] to [param to] in [param colour], painted as runs
## along its rows.
func line(from: Vector2, to: Vector2, colour: Color) -> void:
	var steps: int = maxi(roundi(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	var row: int = roundi(from.y)
	var first: int = roundi(from.x)
	var last: int = first
	for i: int in range(1, steps + 1):
		var at: Vector2 = from.lerp(to, float(i) / steps)
		var x: int = roundi(at.x)
		var y: int = roundi(at.y)
		if y == row and absi(x - last) <= 1:
			last = x
			continue
		drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)
		row = y
		first = x
		last = x
	drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)


## A disc about [param centre] of [param radius] pixels in [param colour], a run a row.
func disc(centre: Vector2, radius: float, colour: Color) -> void:
	var cx: int = roundi(centre.x)
	var cy: int = roundi(centre.y)
	var rows: int = floori(radius)
	for dy: int in range(-rows, rows + 1):
		var half: int = floori(sqrt(maxf(radius * radius - dy * dy, 0.0)))
		drawer.px_rect(Rect2i(cx - half, cy + dy, half * 2 + 1, 1), colour)


## Lets [param act] play out to its age [param done] rather than wait on the fight; with nothing
## left to play, it ends with the fight.
static func play_out(act: ClassDrawer.Act, done: float) -> void:
	if act.age < done:
		act.end_tick = -1
		act.life = done
	else:
		act.end_tick = 0


## The tick of the last landing of [param effect], used at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay)
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The effect [param augment_id] adds as [param ability] (as its user holds it) has it, or null
## when it is not held.
static func added_by(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	var index: int = plain.effects.size()
	for augment: AugmentDef in plain.augments:
		var held: bool = not augment.adds.is_empty() and index < ability.effects.size()
		held = held and _same(augment.adds[0], ability.effects[index])
		if augment.id == augment_id:
			return ability.effects[index] if held else null
		if held:
			index += augment.adds.size()
	return null


## Eases [param share] (0 to 1) out.
static func ease_out(share: float) -> float:
	var left: float = 1.0 - clampf(share, 0.0, 1.0)
	return 1.0 - left * left


## Eases [param share] (0 to 1) in.
static func ease_in(share: float) -> float:
	var held: float = clampf(share, 0.0, 1.0)
	return held * held


## The share (0 to 1) [param at] has come from [param from] to [param to].
static func share_of(at: float, from: float, to: float) -> float:
	return clampf((at - from) / maxf(to - from, 0.0001), 0.0, 1.0)


## The effects an augmented ability holds may be copies (a widened radius): the same effect is
## one with the same delay, repeats, does, status and landing.
static func _same(a: AbilityEffect, b: AbilityEffect) -> bool:
	if a == b:
		return true
	return (
		a.delay == b.delay
		and a.repeats == b.repeats
		and a.does == b.does
		and a.status == b.status
		and a.lands == b.lands
	)
