class_name BardLook
extends AbilityLook
## The look of one of the Bard's abilities: what [BardDrawer] hands the ability's events and acts
## to. It begins one act a use through [member drawer], works out once as it begins whatever of
## its shape does not change (kept with [method BardDrawer.keep]), keeps what its later landings
## start in that shape, and draws it with runs of pixels rather than a call a pixel. Shared by
## the looks: an arc of sound ([method arc]), a ring ([method ring]), a halo ([method halo]), a
## wave along the floor ([method DrawerEffects.floor_wave]) and notes thrown from the drawer's pool.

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
		over, Vector2(0.0, -rng.randf_range(12.0, 18.0)), NOTE_LIFE, rng.randf() * 6.0, tone()
	)


## [param count] notes thrown up from [param at], [param spread] pixels a second across at most
## and [param lift] up at least.
func throw_notes(at: Vector2, count: int, spread: float, lift: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var velocity := Vector2(rng.randf_range(-spread, spread), -lift - rng.randf() * lift)
		var from := at + Vector2(rng.randf_range(-4.0, 4.0), 0.0)
		drawer.notes().throw(from, velocity, NOTE_LIFE, rng.randf() * 6.0, tone())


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
		_run_out(y, cx, a, b, facing, colour)
		_run_out(y, cx, b, b, facing, hot)
		if thick >= 3 and b - a >= 2:
			_run_out(y, cx, a, a, facing, tone().dim)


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
	var wide: float = roundf(lerpf(HALO_FROM, HALO_MOST, DrawerMath.ease_out(share)))
	var colour: Color = tone().hot if share < 0.25 else tone().colour
	ring(centre, Vector2(wide, maxf(roundf(wide * 0.5), 1.0)), colour, share >= 0.6)


## One run of [param colour] on row [param y] from [param a] to [param b] pixels out from
## column [param x], the way [param facing] says.
func _run_out(y: int, x: int, a: int, b: int, facing: float, colour: Color) -> void:
	var low: int = x + a if facing >= 0.0 else x - b
	drawer.px_rect(Rect2i(low, y, b - a + 1, 1), colour)


## Seconds from the use to the last landing of [param effect].
static func last_after(effect: AbilityEffect) -> float:
	return effect.delay + (maxi(effect.repeats, 1) - 1) * effect.every


## The downbeat belongs to the instrument. Each tune anticipates its own shape.
func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"upbeat", event, ability.windup)


func _upbeat(act: ClassDrawer.Act) -> void:
	var t: float = act.age / act.life
	var at: Vector2 = BardDrawer.instrument(act.from, act.facing)
	var bright: Color = tone().hot if t > 0.72 else tone().colour
	match act.ability_id:
		&"ballad":
			for side: float in [-1.0, 1.0]:
				var tip := at + Vector2(5.0 + 9.0 * (1.0 - t), side * 7.0 * sin(PI * t))
				tip.x = at.x + (tip.x - at.x) * act.facing
				BardNotes.glyph(drawer, roundi(tip.x), roundi(tip.y), bright, tone().hot)
		&"crescendo":
			for i: int in 3:
				var span: float = 4.0 + (1.0 - t * t) * (5.0 + i * 5.0)
				arc(at, span, 1, 55.0, act.facing, tone().dim, bright, 14.0)
		&"earworm":
			for i: int in 3:
				var arm := Vector2(4.0 + 9.0 * t, 0.0) * act.facing
				var start := at + Vector2(0, (i - 1) * (6.0 - t * 3.0))
				drawer.px_line(start, start + arm, bright if i == 1 else tone().dim)
				drawer.px(start + arm, tone().hot)
		&"bassline":
			for i: int in 5:
				var p := act.from + Vector2((i - 2) * 4, -1)
				var h: float = (3.0 + 9.0 * t) * absf(sin(PI * t * 2.0 + i * 0.8))
				drawer.px_line(p, p + Vector2.UP * h, tone().dim)
				drawer.px(p + Vector2.UP * h, bright)


## Speed, strength and healing occupy the feet, shoulders and chest.
func _chord(part: StringName, id: int, t: float) -> void:
	var feet: Vector2 = drawer.world().character(id).position
	var mid: Vector2 = drawer.middle_of(id)
	# Stagger a full chord so the front of the party stays legible.
	if part == &"rousing_chorus":
		t = (t - 0.18) / 0.82
	elif part == &"soothing_verse":
		t = (t - 0.1) / 0.82
	elif part == &"marching_beat":
		t /= 0.74
	if t < 0.0 or t > 1.0:
		return
	var beat: float = sin(PI * t)
	var light: Color = tone().colour if t < 0.68 else tone().dim
	match part:
		&"marching_beat", &"groove":
			var way: float = drawer.world().character(id).seat.facing
			for k: int in 3:
				var row: float = sin(t * TAU + k) * 2.0 if part == &"groove" else 0.0
				var tip := feet + Vector2(way * (t * 15.0 - 2.0 - k * 5.0), -5.0 + row)
				for s: int in [-1, 1]:
					drawer.px_line(tip, tip + Vector2(-3.0 * way, s * 3.0) * beat, light)
		&"soothing_verse":
			for s: int in [-1, 1]:
				var note := mid + Vector2(s * 8.0 * beat, 10.0 - 18.0 * t)
				var arm := Vector2.UP * 3.0 * beat
				drawer.px_line(note - arm, note + arm, light)
				drawer.px_line(note - arm.orthogonal(), note + arm.orthogonal(), tone().dim)
				drawer.px(note, tone().hot)
		&"rousing_chorus", &"standing_ovation":
			for s: int in [-1, 1]:
				var peak := mid + Vector2(s * (8.0 + 3.0 * beat), 5.0 - t * 16.0)
				for k: int in 3 if part == &"standing_ovation" else 2:
					var base := peak + Vector2(s * k * 2, 2 * k)
					drawer.px_line(base, base + Vector2(0, 8.0 * beat), tone().dim)
					drawer.px(base, light)
		&"feel_the_beat":
			for s: int in [-1, 1]:
				var p := mid + Vector2(s * (15.0 - 6.0 * beat), 0)
				drawer.px_line(p + Vector2.UP * 8.0 * beat, p + Vector2.DOWN * 5.0 * beat, light)
				drawer.px_line(
					p + Vector2.DOWN * 5.0 * beat, p + Vector2(-s * 6, 10) * beat, tone().colour
				)


func _sound(part: StringName, id: int, t: float) -> void:
	var mid: Vector2 = drawer.middle_of(id)
	var beat: float = sin(PI * t)
	var light: Color = tone().hot if t < 0.4 else tone().colour
	match part:
		&"resonance", &"deafen":
			var reverse: bool = part == &"deafen"
			var r: float = lerpf(5.0, 15.0, (1.0 - t) if reverse else t)
			for side: int in [-1, 1]:
				arc(mid, r, 1, 55.0, side, tone().dim, light if reverse else tone().colour, 7.0)
				if reverse:
					arc(mid, r + 4, 1, 35.0, side, tone().dim, tone().colour, 7.0)
		&"dizzy":
			for i: int in 3:
				var angle: float = TAU * (t * 1.5 + i / 3.0)
				var p := mid + Vector2(cos(angle) * 13.0, sin(angle) * 6.0) * beat
				BardNotes.glyph(drawer, roundi(p.x), roundi(p.y), light, tone().hot)
		&"off_beat", &"the_drop":
			var p := (
				drawer.world().character(id).position + Vector2.UP * (3.0 + 13.0 * (1.0 - t) ** 3)
			)
			for i: int in 3:
				var tip := p + Vector2((i - 1) * 6, 0)
				if part == &"off_beat":
					tip.y -= absf(sin(i + t * PI)) * 5.0
					BardNotes.glyph(drawer, roundi(tip.x), roundi(tip.y), light, tone().hot)
				else:
					drawer.px_line(tip, tip + Vector2.UP * beat * 9.0, light)
					drawer.px_line(tip - Vector2.RIGHT * 2, tip + Vector2.RIGHT * 2, tone().colour)
		&"catchy", &"singalong":
			# Each repeat takes its own turn even in a tight group.
			if t > 0.5:
				return
			for side: int in [-1, 1]:
				var p := mid + Vector2(side * (4.0 + 6.0 * beat), (t - 0.5) * 14.0)
				if part == &"singalong":
					p.y = mid.y + sin(t * TAU + side) * 4.0
				BardNotes.glyph(drawer, roundi(p.x), roundi(p.y), tone().dim, tone().colour)
