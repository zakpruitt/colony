class_name WitchDoctorLook
extends AbilityLook
## The look of one of the Witch Doctor's abilities: what [WitchDoctorDrawer] hands the ability's
## events and acts to. It begins one act a use through [member drawer], works out once as it
## begins whatever of its shape does not change (kept with [method WitchDoctorDrawer.keep]),
## keeps what its later landings start in that shape, and draws it with runs of pixels rather
## than a call a pixel. Shared by the looks: a ring ([method ring], an ellipse that may be
## dashed), a halo ([method halo]), a wave along the floor
## ([method DrawerEffects.floor_wave]), a disc ([method disc]), and motes and smoke thrown as
## the drawer's sparks.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
const Pulse = preload("res://game/effects/classes/recipient_pulse.gd")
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
## The allies a mote rises over in one tick, and the fighters a look keeps a piece for, at most.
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
	_moted.resize(MOST)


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
	if _moted_count < MOST:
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
	var wide: float = roundf(lerpf(HALO_FROM, HALO_MOST, DrawerMath.ease_out(share)))
	var colour: Color = tone().hot if share < 0.25 else tone().colour
	ring(centre, Vector2(wide, maxf(roundf(wide * 0.5), 1.0)), colour, 12 if share >= 0.6 else 0)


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


## Eases [param share] (0 to 1) in.
static func ease_in(share: float) -> float:
	var held: float = clampf(share, 0.0, 1.0)
	return held * held


## The share (0 to 1) [param at] has come from [param from] to [param to].
static func share_of(at: float, from: float, to: float) -> float:
	return clampf((at - from) / maxf(to - from, 0.0001), 0.0, 1.0)


## Preview the point of origin so the spell appears to emerge from the staff.
func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.target_id):
		drawer.begin(&"staff_light", event, ability.windup)


func _staff_light(act: ClassDrawer.Act) -> void:
	var t: float = act.age / act.life
	var staff: Vector2 = WitchDoctorDrawer.staff_head(act.from, act.facing)
	var bright: Color = tone().hot if t > 0.65 else tone().colour
	match act.ability_id:
		&"big_juju":
			var centre := Vector2(act.at.x, drawer.floor_row() - 50.0)
			for s: int in [-1, 1]:
				var at := centre + Vector2(s * 6, 0)
				var p := staff.lerp(at, DrawerMath.ease_out(t))
				p.y += 11.0 * s * sin(PI * t)
				ring(p, Vector2(5, 3) * t, tone().dim)
				line(p - Vector2.RIGHT * 2, p + Vector2.RIGHT * 2, bright)
				drawer.px(p + Vector2.DOWN, tone().hot)
		&"pinprick":
			var p := act.from + Vector2(act.facing * 18.0, -21.0)
			for i: int in 3:
				var way := Vector2.RIGHT.rotated(i * TAU / 3.0 + t) * Vector2(act.facing, 1)
				var tip := p + way * (12 - 8 * t)
				line(tip, tip + way * 6, tone().colour)
				drawer.px(tip, bright)
		&"soul_siphon":
			var p := drawer.middle_of(act.target)
			for i: int in 2:
				var at := p if i == 0 else staff
				ring(at, Vector2(11, 6) * (1 - t * 0.7), bright, 4, t * (1 - 2 * i))


## Curses constrict around their victim. Energy transferred to allies opens out.
func _curse(part: StringName, id: int, t: float) -> void:
	var mid: Vector2 = drawer.middle_of(id)
	var feet: Vector2 = drawer.world().character(id).position
	var flare: float = sin(PI * t)
	var bright: Color = tone().hot if t < 0.32 else tone().colour
	match part:
		&"wither", &"drain_strength", &"dread":
			for side: int in [-1, 1]:
				var p := mid + Vector2(side * (12 - 7 * t), 10 * t - 3)
				if part == &"dread":
					p.y -= 6
					line(p, p + Vector2(-side * 3, 1), bright)
					line(p, p + Vector2(side * 2, -2), tone().dim)
				line(p, p + Vector2(side * 3, -6) * flare, tone().colour)
				drawer.px(p, tone().hot)
		&"plague", &"hollow":
			var p := feet + Vector2.UP * (8 - 5 * t)
			ring(p, Vector2(13.0 - 4.0 * t, 3), tone().colour, 5, 2.0 * t - t * t)
			if part == &"hollow":
				ring(mid, Vector2.ONE * (8 - t * 6), tone().colour, 4, -t)
		&"bleed", &"lingering_hex":
			for side: int in [-1, 1]:
				var p := mid + Vector2(side * 5, 10 * t - 4)
				line(p, p + Vector2(-side * 2, -5.0 * flare), bright)
				drawer.px(p + Vector2(side, 0), tone().colour)
		&"nerve", &"jawbreaker":
			for side: int in [-1, 1]:
				var p := mid + Vector2(side * 8, 0)
				if part == &"jawbreaker":
					for k: int in 2:
						var fang := p + Vector2(-side * k * 4, -8)
						line(fang, fang + Vector2(-side * 2, 9) * flare, bright)
				else:
					var bend := p + Vector2(side * 4, -3) * flare
					line(p, bend, tone().hot)
					line(bend, p + Vector2(0, -9) * flare, tone().colour)
		&"voodoo_mark":
			for i: int in 4:
				var way := Vector2.RIGHT.rotated(i * PI / 2 + t * PI)
				var p := mid + way * (15.0 - 10.0 * flare)
				line(p, p + way * 6, tone().colour)
				drawer.px(p, tone().hot)
		&"skulls_favour":
			for side: int in [-1, 1]:
				var p := mid + Vector2(side * 8, 6.0 - t * 12.0)
				var tip := p + Vector2(side * 6, -8) * flare
				line(p, tip, bright)
				line(p + Vector2.DOWN * 3, tip, tone().colour)


## [param at], a place at fighter [param id]'s feet, raised to the foot of its figure: as far as it
## floats over them.
func _lifted(at: Vector2, id: int) -> Vector2:
	return at - Vector2(0.0, drawer.hover_of(id))
