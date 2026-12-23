class_name WitchDoctorPinprick
extends WitchDoctorLook
## Pinprick ("doll"). At the use a small doll (the sheet's stamp, twice its size) floats up in
## front of the Witch Doctor over [constant RISE], bobbing, tied to the target by a dotted line
## that crawls toward it. At each landing that reaches the target a pin of bone flies into the
## doll from its side (from [constant PIN_FROM] pixels out to [constant PIN_TO], in
## [constant PIN_FLY]), a white point at its head and a glint on the doll; on the target the same
## pin shows in the same place, a white point with a hot cross for [constant CROSS_LIFE] fading by
## [constant PIN_LIFE], and puffs of smoke rise. The third, hard pin is drawn two pixels wide.
## After the last landing held the doll and its line dissolve over [constant FADE].
##
## Fourth Pin adds a fourth, hard pin from a fourth side at its landing. Needle Storm adds four
## quick pins, the doll staying until the last. Shared Pain shows the pin on each fighter beside
## the target it struck. Nerve jolts the target. Voodoo Mark turns needles toward it.
##
## The doll and its line end with the fight, unless a landing was handed on as it ended (the one
## that ended it), whose pin plays out and after which the doll dissolves; a pin on a fighter
## plays out.


## What one Pinprick shows as it goes.
class Doll:
	extends Pulse.Host
	## The Witch Doctor's feet and the way to the target; the target's feet, followed while it
	## stands.
	var feet: Vector2 = Vector2.ZERO
	var facing: float = 1.0
	var target: Vector2 = Vector2.ZERO
	## The tick of the last landing held on the target.
	var last_tick: int = -1
	## The pins: each one's start, its angle from the doll, whether it is hard, whether it is in
	## the doll (and on the target) or only on a fighter beside it, and where on that fighter it
	## shows; the first [member pins].
	var since := PackedFloat32Array()
	var angle := PackedFloat32Array()
	var hard := PackedByteArray()
	var in_doll := PackedByteArray()
	var on := PackedVector2Array()
	var pins: int = 0
	## How many of its own small pins and of Needle Storm's have gone in.
	var small: int = 0
	var storm: int = 0
	var shared_at: float = -INF
	var shared_x: float = 0.0
	var shared_radius: float = 0.0
	## The act's age the doll begins to dissolve at, and the fight ended at; INF before.
	var fade_since: float = INF
	var cut: float = INF
	## The act's age the last pin was handed on at.
	var handed: float = -INF


const ID: StringName = &"pinprick"
## The doll's middle from the Witch Doctor's feet (toward the target, up), its seconds rising
## and the pixels it rises by, its bob and its stamp's top left from its middle.
const DOLL_AT: Vector2 = Vector2(18, -27)
const RISE: float = 0.3
const RISE_BY: float = 8.0
const BOB: float = 1.5
const BOB_SPEED: float = 3.0
const STAMP_AT: Vector2i = Vector2i(-5, -8)
## The dotted line: where it leaves the doll and meets the target, its sag, one lit pixel in how
## many, and how fast the dots crawl (pixels a second).
const LINE_FROM: float = 7.0
const LINE_TO: Vector2 = Vector2(-6, -10)
const SAG: float = 4.0
const DOTS: int = 4
const CRAWL: float = 14.0
## A pin: its flight from and to (pixels from the doll's middle), seconds, length, and the angles
## (radians, 0 from the target's side) its own three come from, Fourth Pin's and Needle Storm's.
const PIN_FROM: float = 18.0
const PIN_TO: float = 3.0
const PIN_FLY: float = 0.08
const PIN_LONG: float = 6.0
const OWN_ANGLES: Array[float] = [-0.55, 0.1, 0.75]
const FOURTH_ANGLE: float = -1.4
const STORM_ANGLES: Array[float] = [-0.95, -0.25, 0.4, 1.05]
## The pin on a fighter: its point from the feet (along the angle, and how high), the seconds its
## cross shows, its point and its shaft.
const ON_OUT: Vector2 = Vector2(5, 4)
const ON_UP: float = 8.0
const CROSS_LIFE: float = 0.22
const PIN_LIFE: float = 0.45
const SHAFT_LIFE: float = 0.3
## A glint on the doll: seconds, and pixels from its middle along the pin.
const GLINT_LIFE: float = 0.3
const GLINT_OUT: float = 4.0
## Puffs of smoke at each pin on a fighter.
const PUFFS: int = 4
## The pin's length on a fighter; the arms of a hard one's cross; how far a pin going in jerks the
## doll, and for how many seconds.
const ON_LONG: float = 11.0
const HARD_ARM: int = 6
const JERK_BY: float = 3.0
const JERK: float = 0.14
## Seconds the doll and its line take to dissolve.
const FADE: float = 0.3
## Seconds before the fight's end a pin handed on still counts as the one that ended it.
const RECENT: float = 0.15
## Pins a use keeps.
const MOST_PINS: int = 16
## The sheet's doll.
const DOLL: Array[String] = [".ooo.", ".OoO.", ".ooo.", "..o..", "ooooo", "..o..", ".o.o.", ".o.o."]

## The doll, as runs.
var doll := WitchDoctorStamp.new(DOLL, 2, "O")


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var shape := Doll.new()
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var target: CharacterSprite = drawer.world().character(event.target_id)
	shape.feet = source.position
	shape.facing = 1.0 if target.position.x >= source.position.x else -1.0
	shape.target = target.position
	shape.last_tick = event.tick
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later() and effect.lands == AbilityEffect.Lands.TARGET:
			shape.last_tick = maxi(shape.last_tick, DrawerEffects.last_landing(effect, event.tick))
	shape.since.resize(MOST_PINS)
	shape.angle.resize(MOST_PINS)
	shape.hard.resize(MOST_PINS)
	shape.in_doll.resize(MOST_PINS)
	shape.on.resize(MOST_PINS)
	var act: ClassDrawer.Act = drawer.begin(&"doll", event, INF)
	act.end_tick = shape.last_tick + WitchDoctorLook.PAST_LAST
	drawer.keep(act, shape)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"doll", event.source_id)
	var shape: Doll = drawer.shape_of(act) as Doll if act != null else null
	if shape == null:
		return
	if augment == &"nerve":
		Pulse.add(drawer, event, &"doll", augment, _curse)
		return
	if augment == &"shared_pain":
		shape.shared_at = act.age
		shape.shared_x = event.x * World.TILE
		shape.shared_radius = event.radius * World.TILE
		for i: int in drawer.reached_count():
			if drawer.reached(i) != act.target:
				_pin(
					act,
					shape,
					_lifted(drawer.reached_at(i), drawer.reached(i)),
					FOURTH_ANGLE,
					true,
					false
				)
		return
	var on: Vector2 = Vector2.INF
	for i: int in drawer.reached_count():
		if drawer.reached(i) == act.target:
			on = _lifted(drawer.reached_at(i), drawer.reached(i))
	if on == Vector2.INF:
		return
	match augment:
		ID:
			if Content.ability(ID).effects.find(effect) >= 1:
				_pin(act, shape, on, OWN_ANGLES[2], true, true)
			else:
				_pin(act, shape, on, OWN_ANGLES[mini(shape.small, 1)], false, true)
				shape.small += 1
		&"fourth_pin":
			_pin(act, shape, on, FOURTH_ANGLE, true, true)
		&"needle_storm":
			_pin(act, shape, on, STORM_ANGLES[shape.storm % STORM_ANGLES.size()], false, true)
			shape.storm += 1
		_:
			return
	if event.tick >= shape.last_tick and shape.fade_since == INF:
		_last(act, shape)


func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MARKED:
		Pulse.add(drawer, event, &"doll", &"voodoo_mark", _curse)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var shape: Doll = drawer.shape_of(act) as Doll
	if shape != null and drawer.standing(act.target):
		shape.target = drawer.world().character(act.target).position


## The doll and its line end, unless a pin was handed on as the fight ended: then that pin plays
## out and the doll dissolves after it. A pin on a fighter plays out.
func ending(act: ClassDrawer.Act) -> void:
	var shape: Doll = drawer.shape_of(act) as Doll
	if shape == null:
		return
	if shape.fade_since == INF and act.age - shape.handed < RECENT:
		_last(act, shape)
	if shape.fade_since == INF:
		shape.cut = act.age
	var done: float = shape.fade_since + FADE if shape.fade_since < INF else -INF
	for i: int in shape.pins:
		done = maxf(done, shape.since[i] + PIN_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"staff_light":
		_staff_light(act)
		return
	var shape: Doll = drawer.shape_of(act) as Doll
	if shape == null:
		return
	var shown: float = WitchDoctorLook.share_of(act.age, 0.0, RISE)
	if act.age >= shape.fade_since:
		shown = 1.0 - WitchDoctorLook.share_of(act.age, shape.fade_since, shape.fade_since + FADE)
	var middle: Vector2 = doll_middle(shape, act.age)
	if act.age < shape.cut and shown > 0.0:
		_draw_line(act, shape, middle, shown)
		doll.draw(drawer, Vector2i(middle) + STAMP_AT, tone().dim, tone().hot, shown)
	var t: float = (act.age - shape.shared_at) / PIN_LIFE
	if t < 1.0:
		var reach_px: float = shape.shared_radius * DrawerMath.ease_out(t)
		for side: int in [-1, 1]:
			var tip := Vector2(shape.shared_x + side * reach_px, drawer.floor_row() - 7)
			line(tip, tip + Vector2(-side * 8, -4) * (1.0 - t), tone().colour)
			drawer.px(tip, tone().hot)
	for i: int in shape.pins:
		var since: float = act.age - shape.since[i]
		var way := Vector2(cos(shape.angle[i]) * shape.facing, sin(shape.angle[i]))
		if shape.in_doll[i] == 1 and act.age < shape.cut and shown > 0.0:
			_draw_in_doll(middle, way, since, shape.hard[i] == 1)
		_draw_on(shape.on[i], way, since, shape.hard[i] == 1)


## Where the doll's middle is at the act's age [param age], in whole pixels: rising, then
## bobbing, knocked away from the last pin as it goes in.
func doll_middle(shape: Doll, age: float) -> Vector2:
	var rise: float = RISE_BY * (1.0 - DrawerMath.ease_out(age / RISE))
	var bob: float = sin(age * BOB_SPEED) * BOB
	var at: Vector2 = shape.feet + Vector2(DOLL_AT.x * shape.facing, DOLL_AT.y + rise + bob)
	var since: float = age - shape.handed
	if shape.pins > 0 and since >= 0.0 and since < JERK:
		var from: float = shape.angle[shape.pins - 1]
		at -= Vector2(cos(from) * shape.facing, sin(from)) * JERK_BY * (1.0 - since / JERK)
	return at.round()


## Where the pin's point stands on a fighter standing at [param feet], going in along
## [param way].
static func point_on(feet: Vector2, way: Vector2) -> Vector2:
	return (feet + Vector2(way.x * ON_OUT.x, -ON_UP + way.y * ON_OUT.y)).round()


func _pin(
	act: ClassDrawer.Act, shape: Doll, feet: Vector2, angle: float, hard: bool, in_doll: bool
) -> void:
	if shape.pins >= MOST_PINS:
		return
	var i: int = shape.pins
	shape.since[i] = act.age
	shape.angle[i] = angle
	shape.hard[i] = 1 if hard else 0
	shape.in_doll[i] = 1 if in_doll else 0
	shape.on[i] = feet
	shape.pins += 1
	shape.handed = act.age
	var way := Vector2(cos(angle) * shape.facing, sin(angle))
	smoke(point_on(feet, way), PUFFS, 4.0)


## The last landing held: the doll dissolves once its pin is in.
func _last(act: ClassDrawer.Act, shape: Doll) -> void:
	shape.fade_since = act.age + PIN_FLY
	act.end_tick = -1
	act.life = maxf(shape.fade_since + FADE, act.age + PIN_LIFE)


## The dotted line from the doll to the target, sagging up, its dots crawling toward the target;
## only so many of its dots as [param shown] has of the way.
func _draw_line(act: ClassDrawer.Act, shape: Doll, middle: Vector2, shown: float) -> void:
	var from := middle + Vector2(LINE_FROM * shape.facing, 0.0)
	var to := shape.target + Vector2(LINE_TO.x * shape.facing, LINE_TO.y)
	var long: int = absi(roundi(to.x - from.x))
	if long < 2:
		return
	var way: int = signi(roundi(to.x - from.x))
	var crawl: int = int(act.age * CRAWL)
	var lit: int = roundi(long * shown)
	for i: int in range(posmod(crawl, DOTS), lit, DOTS):
		var s: float = float(i) / long
		var y: float = lerpf(from.y, to.y, s) - sin(s * PI) * SAG
		var travel: float = (act.age - shape.handed) / 0.28
		var lit_thread: bool = absf(s - travel) < 0.11
		var tense: Color = tone().colour if travel < 1.0 else tone().dim
		var colour: Color = tone().hot if lit_thread else tense
		drawer.px_rect(Rect2i(roundi(from.x) + way * i, roundi(y), 1, 1), colour)


## A pin going into the doll along [param way], [param since] seconds after its landing: its
## shaft flying in from the side and staying, a white point at its head, a glint on the doll.
func _draw_in_doll(middle: Vector2, way: Vector2, since: float, hard: bool) -> void:
	if since < 0.0:
		return
	var out: float = lerpf(PIN_FROM, PIN_TO, clampf(since / PIN_FLY, 0.0, 1.0))
	var tip: Vector2 = middle + way * out
	var head: Vector2 = middle + way * (out + PIN_LONG)
	_shaft(tip, head, hard)
	drawer.px(middle + way * (out + PIN_LONG + 1.0), Color.WHITE)
	if since < GLINT_LIFE:
		var glow: float = sin(since / GLINT_LIFE * PI)
		var at: Vector2 = (middle + way * GLINT_OUT).round()
		drawer.px(at, Color.WHITE)
		if glow > 0.45:
			var arm: int = 2 if glow > 0.9 else 1
			drawer.px_rect(Rect2i(int(at.x) - arm, int(at.y), arm, 1), tone().hot)
			drawer.px_rect(Rect2i(int(at.x) + 1, int(at.y), arm, 1), tone().hot)
			drawer.px_rect(Rect2i(int(at.x), int(at.y) - arm, 1, arm), tone().hot)
			drawer.px_rect(Rect2i(int(at.x), int(at.y) + 1, 1, arm), tone().hot)


## The same pin on a fighter standing at [param feet]: its shaft for [constant SHAFT_LIFE], a
## white point blinking out by [constant PIN_LIFE] and a hot cross round it for
## [constant CROSS_LIFE].
func _draw_on(feet: Vector2, way: Vector2, since: float, hard: bool) -> void:
	if since < 0.0 or since >= PIN_LIFE:
		return
	var point: Vector2 = point_on(feet, way)
	if since < SHAFT_LIFE:
		# It comes in from further out; one from below stops short of the floor.
		var pull: float = (1.0 - clampf(since / PIN_FLY, 0.0, 1.0)) * 5.0
		var most: float = INF
		if way.y > 0.0:
			most = maxf((drawer.floor_row() - 3.0 - point.y) / way.y, 0.0)
		var head: float = minf(ON_LONG + 2.0 + pull, most)
		_shaft(point + way * minf(1.0 + pull, head), point + way * maxf(head - 1.0, 0.0), hard)
		drawer.px(point + way * head, tone().hot)
	if since > PIN_LIFE * 0.7 and int(since * 20.0) % 2 == 1:
		return
	drawer.px(point, Color.WHITE)
	if since < CROSS_LIFE:
		var x: int = int(point.x)
		var y: int = int(point.y)
		var arm: int = maxi(roundi((HARD_ARM if hard else 3) * (1.0 - since / CROSS_LIFE)), 1)
		drawer.px_rect(Rect2i(x - arm, y, arm, 1), tone().hot)
		drawer.px_rect(Rect2i(x + 1, y, arm, 1), tone().hot)
		drawer.px_rect(Rect2i(x, y - arm, 1, arm), tone().hot)
		var under: int = mini(arm, roundi(drawer.floor_row()) - 1 - y)
		drawer.px_rect(Rect2i(x, y + 1, 1, maxi(under, 0)), tone().hot)


## A pin's shaft from [param tip] to [param head]: one pixel wide, a hard pin's two.
func _shaft(tip: Vector2, head: Vector2, hard: bool) -> void:
	line(tip, head, tone().colour)
	if hard:
		line(tip + Vector2(0, 1), head + Vector2(0, 1), tone().colour)
