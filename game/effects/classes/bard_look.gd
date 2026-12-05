class_name BardLook
extends RefCounted
## The look of one of the Bard's abilities: what [BardDrawer] hands the ability's events and acts
## to. It begins one act a use through [member drawer], works out once as it begins whatever of
## its shape does not change (kept with [method BardDrawer.keep]), keeps what its later landings
## start in that shape, and draws it with runs of pixels rather than a call a pixel. Shared by
## the looks: an arc of sound ([method arc]), a ring ([method ring]), a halo ([method halo]), a
## wave along the floor ([method floor_wave]) and notes thrown from the drawer's pool.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## Points round a unit ring, at most, that a ring is drawn from.
const RING_POINTS: int = 96
## A halo: its seconds, and its half-width at first and at most (its half-height is half that).
const HALO_LIFE: float = 0.45
const HALO_FROM: float = 4.0
const HALO_MOST: float = 10.0
## A note: its seconds in the air.
const NOTE_LIFE: float = 0.9
## Fighters a look keeps a piece for, at most; and halos a use keeps.
const MOST: int = 16
## The allies noted over in one tick, at most.
const MOST_NOTED: int = 16

var drawer: BardDrawer
## A unit ring's points, worked out once.
var _unit := PackedVector2Array()
## The allies a note has risen over in tick [member _noted_tick], the first [member _noted_count].
var _noted := PackedInt32Array()
var _noted_count: int = 0
var _noted_tick: int = -1


func _init(by: BardDrawer) -> void:
	drawer = by
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))
	_noted.resize(MOST_NOTED)


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached [param count] fighters, their ids
## [method BardDrawer.reached] from 0 on: [param augment] is the id of the augment that adds
## [param effect], or the ability's own id for one of its own.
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


## A note rises over ally [param id]'s head, once in tick [param on_tick] however many of the
## ability's effects reach it.
func note_over(id: int, on_tick: int) -> void:
	if id >= Expedition.FIRST_MONSTER_ID or not drawer.standing(id):
		return
	if on_tick != _noted_tick:
		_noted_tick = on_tick
		_noted_count = 0
	for i: int in _noted_count:
		if _noted[i] == id:
			return
	if _noted_count < MOST_NOTED:
		_noted[_noted_count] = id
		_noted_count += 1
	var rng: RandomNumberGenerator = drawer.rng()
	var over: Vector2 = drawer.head_of(id) + Vector2(-1.0, -3.0)
	drawer.notes().throw(
		over, Vector2(0.0, -rng.randf_range(12.0, 18.0)), NOTE_LIFE, rng.randf() * 6.0
	)


## [param count] notes thrown up from [param at], [param spread] pixels a second across at most
## and [param lift] up at least.
func throw_notes(at: Vector2, count: int, spread: float, lift: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var velocity := Vector2(rng.randf_range(-spread, spread), -lift - rng.randf() * lift)
		var from := at + Vector2(rng.randf_range(-4.0, 4.0), 0.0)
		drawer.notes().throw(from, velocity, NOTE_LIFE, rng.randf() * 6.0)


## An arc of sound about [param centre], [param radius] out and [param thick] pixels deep,
## spanning [param half] degrees each side of straight ahead ([param facing] 1 right, -1 left), no
## taller than [param tall] each side of the centre and never on or under the floor's row: one
## run a row in [param colour], its outer pixel in [param hot] and, three deep or more, its inner
## pixel dim, so a wide wave is not a pale bar through the glow. With [param blink] every other
## row (by [param salt]) is left out.
func arc(
	centre: Vector2,
	radius: float,
	thick: int,
	half: float,
	facing: float,
	colour: Color,
	hot: Color,
	tall: float,
	blink: bool = false,
	salt: int = 0
) -> void:
	if radius < 1.0:
		return
	var cx: int = roundi(centre.x)
	var cy: int = roundi(centre.y)
	var slope: float = 1.0 / tan(deg_to_rad(clampf(half, 1.0, 89.0)))
	var inner: float = maxf(radius - thick, 0.0)
	var rows: int = mini(floori(radius * sin(deg_to_rad(half))), floori(tall))
	var floor_y: int = roundi(drawer.floor_row())
	for dy: int in range(-rows, rows + 1):
		var y: int = cy + dy
		if y >= floor_y - 1 or (blink and (dy + salt) % 2 == 0):
			continue
		var high: float = absf(dy)
		var out: float = sqrt(maxf(radius * radius - high * high, 0.0))
		var near: float = sqrt(maxf(inner * inner - high * high, 0.0)) if high < inner else 0.0
		near = maxf(near, high * slope)
		if near > out + 0.5:
			continue
		var a: int = roundi(near)
		var b: int = maxi(roundi(out), a)
		_run(y, cx, a, b, facing, colour)
		_run(y, cx, b, b, facing, hot)
		if thick >= 3 and b - a >= 2:
			_run(y, cx, a, a, facing, tone().dim)


## A ring about [param centre], [param radius] across and down, in [param colour], painted as
## runs along its rows; with [param dashed] only every other eighth of it.
func ring(centre: Vector2, radius: Vector2, colour: Color, dashed: bool = false) -> void:
	var count: int = _unit.size()
	if radius.x < 0.5:
		return
	var step: int = maxi(1, count / maxi(8, ceili((radius.x + radius.y) * 4.0)))
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	var i: int = 0
	while i < count:
		var lit: bool = not dashed or (i * 8 / count) % 2 == 0
		var point: Vector2 = _unit[i]
		i += step
		if not lit:
			if have:
				drawer.px_rect(Rect2i(mini(first, last), row, absi(last - first) + 1, 1), colour)
				have = false
			continue
		var x: int = roundi(centre.x + point.x * radius.x)
		var y: int = roundi(centre.y + point.y * radius.y)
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
	ring(centre, Vector2(wide, maxf(roundf(wide * 0.5), 1.0)), colour, share >= 0.6)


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


## One run of [param colour] on row [param y] from [param a] to [param b] pixels out from
## column [param x], the way [param facing] says.
func _run(y: int, x: int, a: int, b: int, facing: float, colour: Color) -> void:
	var low: int = x + a if facing >= 0.0 else x - b
	drawer.px_rect(Rect2i(low, y, b - a + 1, 1), colour)


## Lets [param act] play out to its age [param done] rather than wait on the fight; with nothing
## left to play, it ends with the fight.
static func play_out(act: ClassDrawer.Act, done: float) -> void:
	if act.age < done:
		act.end_tick = -1
		act.life = done
	else:
		act.end_tick = 0


## Seconds from the use to the last landing of [param effect].
static func last_after(effect: AbilityEffect) -> float:
	return effect.delay + (maxi(effect.repeats, 1) - 1) * effect.every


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
