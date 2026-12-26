class_name TinkerSentry
extends TinkerLook
## Sentry. At the use a small turret (a dark box edged in the class colour, a hot eye, two feet
## and a barrel) is tossed down on the floor [constant AHEAD] pixels in front of the Tinker, and
## four corner brackets close round the target and stay with it ("turret"). At each of its
## landings a short hot streak crosses from the barrel to the target, the barrel kicks back a
## pixel, the brackets flash white and a casing (one dim pixel) is thrown up behind the turret and
## falls. The turret stands until the last landing the Tinker holds for it has been seen, or goes
## with the target if it dies (a streak toward where it stood playing out).
##
## Long Belt's five more landings fire the same. Twin Barrels puts a second barrel on the turret
## and a second streak at each of its landings, to the fighter it struck. Tracer's shot is a
## longer white streak that leaves a dim line a moment. Last Round opens a square burst across its
## radius round the target at its landing. Suppress locks bars on each fighter slowed ("locks"),
## the turret gone with its target or not.
##
## The turret waits on the fight; a streak begun, a burst and the bars play out.


## What a turret keeps: where it stands, whether it has a second barrel, and the act's age at its
## last shot, Twin Barrels' and Tracer's (-INF for none), and its shots so far.
class Turret:
	extends TinkerLook.Kept
	var spot: Vector2 = Vector2.ZERO
	var hand: Vector2 = Vector2.ZERO
	var twin: bool = false
	var shot: float = -INF
	var shots: int = 0
	var twin_shot: float = -INF
	var twin_to: int = -1
	var traced: float = -INF
	var ammunition: int = 0
	var finale: float = -INF


## The fighters Suppress slowed.
class Locked:
	extends TinkerLook.Kept
	var on := PackedInt32Array()


const ID: StringName = &"sentry"
## Pixels in front of the Tinker's feet the turret stands; seconds it is in the air, and pixels it
## rises on the way.
const AHEAD: float = 14.0
const TOSS: float = 0.2
const TOSS_HIGH: float = 10.0
## Seconds the brackets take to close, and the pixels they start out; their arms' pixels, and
## the pixels from a fighter's middle to their sides.
const CLOSE: float = 0.2
const CLOSE_FROM: float = 8.0
const ARM: int = 3
const BRACKET_WIDE: int = 9
## A shot: the seconds its streak takes to cross, its life, the seconds the barrel is kicked back
## and the brackets white.
const CROSS: float = 0.05
const STREAK: float = 0.1
const KICK: float = 0.07
const LIT: float = 0.1
## A casing: its speeds (pixels a second) back and up, its fall, bounce and life.
const CASING_BACK: Vector2 = Vector2(24, 54)
const CASING_UP: Vector2 = Vector2(60, 90)
const CASING_FALL: float = 420.0
## Suppress' bars: the seconds they show, and how fast (pixels a second) and far they come down.
const LOCK_LIFE: float = 0.85
const LOCK_FALL: float = 13.0
const LOCK_DOWN: float = 7.0
const CASING_BOUNCE: float = 0.4
const CASING_LIFE: float = 0.6
## Where a shot goes in: a square opening from and to these pixels from its middle to its sides,
## for as long as the streak lives.
const DENT: Vector2 = Vector2(2, 8)
## Tracer: the seconds its streak is white, the pixels it runs past the target, and the seconds
## its dim line stays.
const TRACE_WHITE: float = 0.1
const TRACE_LONGER: float = 10.0
const TRACE_LINE: float = 0.4
## Ones and zeros of Last Round's burst.
const BITS: int = 10
## Tiles: the least reach a burst is drawn across.
const NEAR_TILE: float = 0.5


func started(event: SimEvent, ability: AbilityDef) -> void:
	var build := drawer.begin(&"build", event, ability.windup)
	build.from = TinkerDrawer.on_figure(build.from, TinkerDrawer.HAND, build.facing)
	build.at = Vector2(build.from.x + AHEAD * build.facing, drawer.floor_row() - 1)


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"turret", event, INF)
	act.end_tick = TinkerLook.last_of(ability, event.tick) + PAST_LAST
	var turret := Turret.new()
	turret.spot = Vector2(roundf(act.from.x + act.facing * AHEAD), drawer.floor_row() - 1.0)
	turret.hand = TinkerDrawer.on_figure(act.from, TinkerDrawer.HAND, act.facing)
	turret.twin = DrawerEffects.added_by(ability, &"twin_barrels") != null
	var belt := DrawerEffects.added_by(ability, &"long_belt")
	if belt != null:
		turret.ammunition = ability.effects[0].repeats + belt.repeats
	drawer.keep(act, turret)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find_of(&"turret", event.source_id, ID)
	var turret: Turret = drawer.shape_of(act) as Turret if act != null else null
	if augment == &"last_round":
		var centre: Vector2 = round_target(act, event)
		var half: float = maxf(event.radius, NEAR_TILE) * World.TILE
		open_square(burst_at(event, centre), centre, half, BITS)
	elif augment == &"suppress":
		var locked := Locked.new()
		for i: int in drawer.reached_count():
			locked.on.append(drawer.reached(i))
		drawer.keep(drawer.begin(&"locks", event, LOCK_LIFE), locked)
	if turret == null:
		return
	match augment:
		ID, &"long_belt":
			turret.shot = act.age
			turret.shots += 1
			turret.busy = maxf(turret.busy, act.age + STREAK)
			_casing(act, turret)
		&"twin_barrels":
			turret.twin_shot = act.age
			turret.twin_to = drawer.reached(0)
			turret.busy = maxf(turret.busy, act.age + STREAK)
		&"last_round":
			turret.finale = act.age
			turret.busy = maxf(turret.busy, act.age + STREAK)
		&"tracer":
			turret.traced = act.age
			turret.busy = maxf(turret.busy, act.age + TRACE_WHITE)
	seen_last(act, event)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"turret" and act.end_tick >= 0 and not drawer.standing(act.target):
		target_gone(act)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"build":
		var open := DrawerMath.ease_out(act.age / act.life)
		for side: float in [-1.0, 1.0]:
			var end := act.at + Vector2(side * 8 * open, 0)
			TinkerPaint.line(drawer, act.at, end, tone().dim)
			drawer.px(end, tone().colour)
		TinkerPaint.outline(drawer, TinkerPaint.square(act.from, 3), tone().colour, 2)
		return
	if act.look == &"locks":
		_draw_locks(act)
		return
	if act.look != &"turret":
		super(act)
		return
	var turret: Turret = drawer.shape_of(act) as Turret
	if turret == null:
		return
	var f: float = act.facing
	var spot: Vector2 = turret.spot
	if act.age < TOSS:
		var share: float = act.age / TOSS
		spot = (
			turret.hand.lerp(turret.spot, share)
			- Vector2(0.0, TOSS_HIGH * 4.0 * share * (1.0 - share))
		)
	var x: int = roundi(spot.x)
	var y: int = roundi(spot.y)
	var kicked: int = 1 if act.age - turret.shot < KICK else 0
	var edge: Color = tone().colour
	TinkerPaint.outline(drawer, Rect2i(x - 3, y - 5, 7, 4), edge)
	drawer.px_rect(Rect2i(x - 2, y - 4, 5, 2), tone().dim)
	drawer.px_rect(Rect2i(x - 2, y - 1, 1, 1), tone().dim)
	drawer.px_rect(Rect2i(x + 2, y - 1, 1, 1), tone().dim)
	drawer.px_rect(Rect2i(x - 3, y, 1, 1), edge)
	drawer.px_rect(Rect2i(x + 3, y, 1, 1), edge)
	var eye: Color = tone().hot if int(act.age * 3.0) % 4 != 3 else Color.WHITE
	drawer.px_rect(_span(x, 0, 1, f, y - 4, 1), eye)
	drawer.px_rect(_span(x, 4 - kicked, 3, f, y - 4, 1), edge)
	var muzzle := Vector2(x + f * (6 - kicked), y - 4)
	var second := Vector2(x + f * 6, y - 3)
	if turret.twin:
		drawer.px_rect(_span(x, 4, 3, f, y - 3, 1), edge)
	if act.age < TOSS:
		return
	_draw_rig(act, turret)
	var middle: Vector2 = drawer.middle_of(act.target)
	if act.age - turret.finale < STREAK:
		TinkerPaint.line(drawer, muzzle, middle, tone().hot, 2)
	if drawer.standing(act.target):
		_draw_brackets(act, turret)
	var shot: float = act.age - turret.shot
	if shot < STREAK:
		var end: Vector2 = middle + Vector2(0.0, (turret.shots % 3 - 1) * 2.0)
		_streak(muzzle, end, shot, tone().hot)
		_dent(end, shot)
		_muzzle(muzzle, f, shot)
	var twin: float = act.age - turret.twin_shot
	if twin < STREAK and drawer.knows(turret.twin_to):
		_muzzle(second, f, twin)
		_streak(second, drawer.middle_of(turret.twin_to), twin, tone().hot)
		_dent(drawer.middle_of(turret.twin_to), twin)
	var traced: float = act.age - turret.traced
	if traced < TRACE_WHITE:
		var past: Vector2 = middle + (middle - muzzle).normalized() * TRACE_LONGER
		TinkerPaint.line(drawer, muzzle, past, Color.WHITE)
	elif traced < TRACE_LINE:
		TinkerPaint.line(drawer, muzzle, middle, tone().dim)


## Four corner brackets round the target's picture, closing in as the turret lands, white just
## after a shot.
func _draw_brackets(act: ClassDrawer.Act, turret: Turret) -> void:
	var out: int = roundi(CLOSE_FROM * (1.0 - clampf((act.age - TOSS) / CLOSE, 0.0, 1.0)))
	var lit: bool = act.age - turret.shot < LIT or act.age - turret.twin_shot < LIT
	var box: Rect2i = drawer.box_of(act.target, BRACKET_WIDE).grow(out)
	TinkerPaint.outline(drawer, box, Color.WHITE if lit else tone().colour, ARM)


## A streak [param age] seconds into its crossing from [param from] to [param to].
func _streak(from: Vector2, to: Vector2, age: float, colour: Color) -> void:
	var head: float = age / CROSS
	var tail: float = (age - (STREAK - CROSS)) / CROSS
	TinkerPaint.part(drawer, from, to, tail, head, tone().colour, 3)
	TinkerPaint.part(drawer, from, to, tail, head, colour)


## The mark a shot [param age] seconds old leaves at [param at]: a square's corners opening round
## a white middle.
func _dent(at: Vector2, age: float) -> void:
	var share: float = age / STREAK
	var half: int = roundi(lerpf(DENT.x, DENT.y, DrawerMath.ease_out(share)))
	TinkerPaint.outline(drawer, TinkerPaint.square(at, half), tone().hot, maxi(half / 2, 1))
	if share < 0.5:
		drawer.px_rect(TinkerPaint.square(at, 1), Color.WHITE)


## A casing thrown up from behind the turret's box, falling.
func _casing(act: ClassDrawer.Act, turret: Turret) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	var at: Vector2 = turret.spot + Vector2(-act.facing, -5.0)
	var velocity := Vector2(
		-act.facing * rng.randf_range(CASING_BACK.x, CASING_BACK.y),
		-rng.randf_range(CASING_UP.x, CASING_UP.y)
	)
	drawer.spark(at, velocity, tone().dim, CASING_LIFE, CASING_FALL, CASING_BOUNCE)


## A rectangle [param tall] rows from row [param y], [param long] pixels from [param from] pixels
## out from [param x] toward [param facing].
static func _span(x: int, from: int, long: int, facing: float, y: int, tall: int) -> Rect2i:
	if facing >= 0.0:
		return Rect2i(x + from, y, long, tall)
	return Rect2i(x - from - long + 1, y, long, tall)


func _muzzle(at: Vector2, f: float, age: float) -> void:
	var reach := (1.0 - age / STREAK) * 10.0
	for side: float in [-1.0, 1.0]:
		TinkerPaint.line(drawer, at, at + Vector2(f * reach, side * reach * 0.6), tone().colour)
		TinkerPaint.line(drawer, at, at + Vector2(0.0, side * reach * 0.5), tone().hot)
	TinkerPaint.line(drawer, at, at + Vector2(f * reach * 0.6, 0.0), Color.WHITE)


func _draw_rig(act: ClassDrawer.Act, turret: Turret) -> void:
	var f := act.facing
	var mast := turret.spot + Vector2(-2 * f, -6)
	var extension := DrawerMath.ease_out((act.age - TOSS) / CLOSE)
	var top := mast + Vector2.UP * extension * 4.0
	TinkerPaint.line(drawer, mast, top, tone().dim)
	drawer.px(top, tone().colour)
	for i: int in maxi(turret.ammunition - turret.shots, 0):
		var bullet := mast + Vector2(-f * (3.0 + 2 * (i % 5)), (i / 5) * 4 + 1)
		TinkerPaint.line(drawer, bullet, bullet + Vector2.DOWN * 2, tone().dim)
		drawer.px(bullet, tone().hot if i == 0 else tone().colour)


## Suppress' bars, two chevrons that sink over each fighter it slowed while that one stands.
func _draw_locks(act: ClassDrawer.Act) -> void:
	var locked: Locked = drawer.shape_of(act) as Locked
	if locked == null:
		return
	for id: int in locked.on:
		if not drawer.standing(id):
			continue
		var lock := drawer.middle_of(id) + Vector2.DOWN * minf(LOCK_DOWN, act.age * LOCK_FALL)
		for side: float in [-1.0, 1.0]:
			var bar := lock + Vector2(side * 5, -3)
			TinkerPaint.line(drawer, bar, lock, tone().colour)
			TinkerPaint.line(drawer, bar + Vector2.UP * 3, lock + Vector2.UP * 3, tone().dim)
