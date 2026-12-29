class_name ClockmakerStopTheClock
extends ClockmakerLook
## Stop the Clock. While it winds up, a huge clock face opens behind the enemies, its hands running
## slower and slower ("stopping"). At the use the watch clicks, and hangs in the air while the hands
## stand still ("stopped"). Each enemy that is stopped loses its colour, and each blow that waits on
## one leaves a star at it, a bigger one for a critical blow. As its time goes on they burst; with
## the last of the enemies the hands run again, and the face breaks up.
##
## Five More Minutes: when time would have gone on the long hand twitches, and stands still again.
## Interest: the stars swell, and an arc grows along the rim. Tidy Up: a small brush goes over each
## ally ("dusted"). Running Late: each enemy drags the hands of a small clock behind it ("late").
## Wrong Time: a small face closes round the strongest enemy, and the huge one shrinks into it
## ("frozen"); it stays until that one moves again.


## An enemy that stands still, and the blows that wait on it.
class Held:
	extends RefCounted
	var who: int = -1
	## For each blow, the star's place from the enemy's middle (x, y), and the age of the act it
	## came at (z); and whether it was a critical one.
	var stars := PackedVector3Array()
	var heavy: Array[bool] = []
	## The age its time went on at.
	var freed: float = INF
	var pale: ClockmakerTouch = null


## What one use holds. Times are ages of its act.
class Stop:
	extends RefCounted
	var middle: Vector2 = Vector2.ZERO
	var size: int = MOST
	var held: Array[Held] = []
	var stars: int = 0
	var swells: bool = false
	## When the long hand twitches, when time goes on at the latest, and when it did.
	var twitches: float = INF
	var ends: float = INF
	var closes: float = INF


## Fighters something small is drawn at, and where each last was.
class Some:
	extends RefCounted
	var who: Array[int] = []
	var at := PackedVector2Array()


const ID: StringName = &"stop_the_clock"
const FIVE_MORE_MINUTES: StringName = &"five_more_minutes"
const INTEREST: StringName = &"interest"
const TIDY_UP: StringName = &"tidy_up"
const RUNNING_LATE: StringName = &"running_late"
const WRONG_TIME: StringName = &"wrong_time"
## The face behind the enemies: its size at least and at most, how far it reaches past the first and
## the last of them, how much of it is under the floor, and the seconds it takes to open.
const LEAST: int = 30
const MOST: int = 40
const PAST: float = 16.0
const SUNK: float = 4.0
const OPENS: float = 0.35
## Where the hands stand still, as shares of the round; how far the long one runs before that, and
## how fast, in rounds a second, once time goes on.
const LONG_AT: float = 0.06
const SHORT_AT: float = 0.86
const WINDS: float = 1.6
const RUNS: float = 5.0
## The twitch of the long hand: its seconds, and how far it goes.
const TWITCH: float = 0.3
const TWITCHES: float = 0.035
## The watch in the air, from the Clockmaker's feet the way it faces; the seconds it takes to get
## there, and back into its hand.
const HANGS: Vector2 = Vector2(12, -27)
const FLIES: float = 0.12
## A star: the length of its arms, and of a critical blow's; how much longer they grow with
## Interest; the seconds it flares as it comes; and how far from the enemy's middle one may be to a
## side, and up or down, as shares of its height, with the least of either.
const ARM: int = 2
const HEAVY_ARM: int = 4
const SWELLS: float = 2.0
const FLARES: float = 0.12
const SPREAD: Vector2 = Vector2(0.5, 0.45)
const SPREAD_LEAST: Vector2 = Vector2(13, 11)
const CORNERS: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
## The seconds a star takes to burst and how far it does, and how many of them shed sparks.
const BURSTS: float = 0.3
const BURST_FAR: float = 11.0
const SHED: int = 8
## The wave along the floor as time goes on: its seconds.
const WAVE: float = 0.4
## Tidy Up: seconds the brush goes over an ally, how often there and back, how far to a side, and
## how many specks of dust fly.
const DUSTS: float = 0.9
const SWEEPS: float = 2.0
const SWEEP: float = 9.0
const DUST: int = 3
## Running Late: how far behind its enemy the pin of the hands may be, and seconds from one tick of
## theirs to the next.
const ROPE: float = 7.0
const LATE_TICK: float = 0.6
## The small face: its size, the seconds a ring takes to close on its enemy, and those it takes to
## go.
const SMALL: int = 13
const SHUTS: float = 0.3
const SMALL_GOES: float = 0.25


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"stopping", event, ability.windup + 0.1)
	var stop: Stop = _read(ability)
	drawer.keep(act, stop)
	_stand_behind_them(act, stop)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var stop: Stop = _read(ability)
	var act: ClassDrawer.Act = drawer.begin(&"stopped", event, stop.ends + CLOSES)
	drawer.keep(act, stop)
	_stand_behind_them(act, stop)
	var stopping: ClassDrawer.Act = drawer.find(&"stopping", event.source_id)
	if stopping != null:
		stopping.life = stopping.age
	drawer.figures.take(act)
	click(act)


## What [param ability], as its user holds it, does to the face.
func _read(ability: AbilityDef) -> Stop:
	var stop := Stop.new()
	var plain: float = 0.0
	stop.ends = 0.0
	for effect: AbilityEffect in ability.effects:
		if effect.status == AbilityEffect.Status.STOPPED:
			plain = effect.seconds if plain == 0.0 else minf(plain, effect.seconds)
			stop.ends = maxf(stop.ends, effect.seconds)
	stop.twitches = plain if DrawerEffects.added_by(ability, FIVE_MORE_MINUTES) != null else INF
	stop.swells = DrawerEffects.added_by(ability, INTEREST) != null
	return stop


## Puts the face of [param stop] behind the enemies that stand.
func _stand_behind_them(act: ClassDrawer.Act, stop: Stop) -> void:
	var first: float = INF
	var last: float = -INF
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for enemy: Combatant in battle.monsters:
			if enemy.is_alive() and drawer.standing(enemy.id):
				var x: float = feet_of(enemy.id).x
				first = minf(first, x)
				last = maxf(last, x)
	if first > last:
		first = act.at.x
		last = act.at.x
	stop.size = clampi(roundi((last - first) / 2.0 + PAST), LEAST, MOST)
	stop.middle = Vector2((first + last) / 2.0, drawer.floor_row() - stop.size + SUNK)


## An enemy stands still.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"stopped", event.source_id)
	if act == null or event.status != AbilityEffect.Status.STOPPED:
		return
	var stop: Stop = drawer.shape_of(act) as Stop
	if _held(stop, event.target_id) != null:
		return
	var held := Held.new()
	held.who = event.target_id
	held.pale = ClockmakerTouch.lay(drawer, held.who, ClockmakerTouch.Does.PALES, act)
	stop.held.append(held)


static func _held(stop: Stop, who: int) -> Held:
	for held: Held in stop.held:
		if held.who == who and held.freed == INF:
			return held
	return null


## A blow waits on an enemy that stands still.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.BLOW_WAITS:
		return
	for act: ClassDrawer.Act in drawer._acts:
		var stop: Stop = drawer.shape_of(act) as Stop if act.look == &"stopped" else null
		var held: Held = _held(stop, event.target_id) if stop != null else null
		if held != null and stop.stars < CombatEffects.MAX_NUMBERS:
			stop.stars += 1
			held.stars.append(_place_of(held, act.age))
			held.heavy.append(event.flag)


## Time goes on for an enemy: all that waited lands on it.
func status_ended(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"stopped", event.source_id)
	if act == null or event.status != AbilityEffect.Status.STOPPED:
		return
	var stop: Stop = drawer.shape_of(act) as Stop
	var held: Held = _held(stop, event.target_id)
	if held != null:
		_free(act, stop, held)


## Where the next star of [param held] is, and when: each a little further out and round from the
## one before, so that none lies on another.
func _place_of(held: Held, age: float) -> Vector3:
	var count: int = held.stars.size()
	var far: Vector2 = (SPREAD * drawer.height_of(held.who)).max(SPREAD_LEAST)
	var out: Vector2 = Vector2.from_angle(count * 2.4 - 0.6) * far
	out *= sqrt(fposmod(count * 0.37 + 0.08, 1.0))
	var middle: Vector2 = drawer.middle_of(held.who)
	out.y = minf(out.y, drawer.floor_row() - HEAVY_ARM - middle.y)
	return Vector3(roundf(out.x), roundf(out.y), age)


## Time goes on for [param held]; after the last of them, for the clock.
func _free(act: ClassDrawer.Act, stop: Stop, held: Held) -> void:
	held.freed = act.age
	if is_instance_valid(held.pale):
		held.pale.let_go()
	for i: int in mini(held.stars.size(), SHED):
		var star: Vector3 = held.stars[i]
		var from: Vector2 = drawer.middle_of(held.who) + Vector2(star.x, star.y)
		var up := Vector2(
			drawer.rng().randf_range(-40.0, 40.0), drawer.rng().randf_range(-60.0, -25.0)
		)
		drawer.spark(from, up, lines.hot, 0.4, 160.0)
	for other: Held in stop.held:
		if other.freed == INF:
			return
	_go_on(act, stop)


func _go_on(act: ClassDrawer.Act, stop: Stop) -> void:
	if stop.closes < INF:
		return
	stop.closes = act.age
	act.life = act.age + maxf(CLOSES, WAVE)
	if drawer.figures.of(act) != null:
		click(act)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		TIDY_UP:
			drawer.keep(drawer.begin(&"dusted", event, DUSTS), _those_reached())
		RUNNING_LATE:
			var late: ClassDrawer.Act = drawer.begin(&"late", event, effect.seconds)
			drawer.keep(late, _those_reached())
		WRONG_TIME:
			var frozen: ClassDrawer.Act = drawer.begin(
				&"frozen", event, effect.seconds + SMALL_GOES
			)
			frozen.target = drawer.reached(0)
			ClockmakerTouch.lay(
				drawer, frozen.target, ClockmakerTouch.Does.PALES, frozen, effect.seconds
			)


## Whom the landing the book hands on has reached.
func _those_reached() -> Some:
	var some := Some.new()
	for i: int in drawer.reached_count():
		some.who.append(drawer.reached(i))
		some.at.append(drawer.reached_at(i))
	return some


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	match act.look:
		&"stopping":
			_stand_behind_them(act, drawer.shape_of(act) as Stop)
		&"stopped":
			var stop: Stop = drawer.shape_of(act) as Stop
			if act.age >= stop.ends + 0.1:
				_go_on(act, stop)
			if act.age < stop.closes + FLIES:
				watch_is_out(act)
		&"late":
			_drag(drawer.shape_of(act) as Some)
		&"frozen":
			if not drawer.standing(act.target):
				act.life = minf(act.life, act.age + SMALL_GOES)


## The hands follow whoever drags them as if on a short rope.
func _drag(late: Some) -> void:
	for i: int in late.who.size():
		var who: int = late.who[i]
		if drawer.standing(who):
			var feet: Vector2 = feet_of(who) + shift_of(who) - Vector2(0.0, drawer.hover_of(who))
			var behind: float = feet.x - facing_of(who) * ROPE
			var apart: float = behind - late.at[i].x
			late.at[i] = Vector2(behind - clampf(apart, -ROPE, ROPE), feet.y)


## The fight is over: nothing waits any more.
func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"stopped":
			var stop: Stop = drawer.shape_of(act) as Stop
			_go_on(act, stop)
			DrawerMath.play_out(act, act.life)
		&"late":
			act.life = act.age
		&"frozen":
			DrawerMath.play_out(act, minf(act.life, act.age + SMALL_GOES))


# --- What is seen -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	match act.look:
		&"stopping":
			var opening: Stop = drawer.shape_of(act) as Stop
			var left: float = 1.0 - clampf(act.age / maxf(act.life - 0.1, 0.01), 0.0, 1.0)
			var long: float = LONG_AT - WINDS * left * left
			var open: float = clampf(act.age / OPENS, 0.0, 1.0)
			_paint(canvas, opening.middle, opening.size, long, open, 0.0)
		&"stopped":
			_draw_stopped(act, canvas)
		&"frozen":
			var gone: float = clampf((act.age - act.life + SMALL_GOES) / SMALL_GOES, 0.0, 1.0)
			if act.age >= SHUTS * 0.5:
				_paint(canvas, drawer.middle_of(act.target), SMALL, LONG_AT, 1.0, gone)


func _paint(
	canvas: DrawerCanvas, middle: Vector2, size: int, long: float, open: float, gone: float
) -> void:
	var short: float = SHORT_AT + (long - LONG_AT) / 12.0
	ClockmakerDial.paint(canvas, middle, size, lines, long, short, open, gone, drawer.floor_row())


func _draw_stopped(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var stop: Stop = drawer.shape_of(act) as Stop
	var since: float = act.age - stop.closes
	if since < 0.0:
		_paint(canvas, stop.middle, stop.size, LONG_AT + _twitch(act.age - stop.twitches), 1.0, 0.0)
		if stop.swells:
			var grown: float = clampf(act.age / stop.ends, 0.0, 1.0)
			ClockmakerDial.rim(
				canvas, stop.middle, stop.size - 1, lines.hot, grown, 0.0, drawer.floor_row()
			)
		return
	var share: float = clampf(since / CLOSES, 0.0, 1.0)
	var frozen: ClassDrawer.Act = drawer.find(&"frozen", act.source)
	if frozen == null:
		_paint(canvas, stop.middle, stop.size, LONG_AT + RUNS * since * since * 2.0, 1.0, share)
	elif share < 1.0:
		var into: Vector2 = drawer.middle_of(frozen.target)
		var size: int = roundi(lerpf(stop.size, SMALL, share))
		_paint(canvas, stop.middle.lerp(into, share), size, LONG_AT, 1.0, 0.0)


## How far the long hand is from where it stands still, [param since] seconds into its twitch.
static func _twitch(since: float) -> float:
	if since < 0.0 or since >= TWITCH:
		return 0.0
	return TWITCHES * (1.0 if fposmod(since, TWITCH / 2.0) < TWITCH / 4.0 else 0.0)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"stopped":
			var stop: Stop = drawer.shape_of(act) as Stop
			draw_click(act, act.age)
			for held: Held in stop.held:
				_draw_stars(act, stop, held)
			_draw_watch(act, stop)
			if stop.stars > 0:
				DrawerEffects.floor_wave(
					drawer, stop.middle.x, act.age - stop.closes, WAVE, stop.size, lines
				)
		&"dusted":
			_draw_brushes(act)
		&"late":
			_draw_late(act)
		&"frozen":
			var share: float = act.age / SHUTS
			if share < 0.4:
				_draw_star(Vector2i(drawer.middle_of(act.target)), HEAVY_ARM + 1, true)
			if share < 1.0:
				var wide: float = roundf(lerpf(SMALL + 8.0, SMALL, DrawerMath.ease_out(share)))
				var round_it: Vector2 = drawer.middle_of(act.target)
				ring(round_it, Vector2(wide, wide), lines.hot)
				ring(round_it, Vector2(wide - 6.0, wide - 6.0), lines.colour)


## The stars of [param held]: each flares as it comes, stands still, and bursts as time goes on.
func _draw_stars(act: ClassDrawer.Act, stop: Stop, held: Held) -> void:
	var middle: Vector2 = drawer.middle_of(held.who)
	for i: int in held.stars.size():
		var star: Vector3 = held.stars[i]
		var at: Vector2 = middle + Vector2(star.x, star.y)
		var heavy: bool = held.heavy[i]
		if held.freed < INF:
			_draw_burst(at, (act.age - held.freed) / BURSTS, heavy)
			continue
		var arm: float = HEAVY_ARM if heavy else ARM
		if stop.swells:
			arm += SWELLS * clampf((act.age - star.z) / maxf(stop.ends - star.z, 0.1), 0.0, 1.0)
		if act.age - star.z < FLARES:
			arm += 2.0
		_draw_star(Vector2i(at.round()), roundi(arm), heavy)


func _draw_star(at: Vector2i, arm: int, heavy: bool) -> void:
	var under: int = int(drawer.floor_row())
	var tall: int = arm + 1 + mini(arm, under - 1 - at.y)
	drawer.px_rect(Rect2i(at.x - arm, at.y, arm * 2 + 1, 1), lines.colour)
	drawer.px_rect(Rect2i(at.x, at.y - arm, 1, tall), lines.colour)
	drawer.px_rect(Rect2i(at.x - 1, at.y, 3, 1), Color.WHITE)
	drawer.px_rect(Rect2i(at.x, at.y - 1, 1, 3), Color.WHITE)
	if heavy:
		for corner: Vector2 in CORNERS:
			drawer.px(Vector2(at) + corner, lines.hot)


func _draw_burst(at: Vector2, share: float, heavy: bool) -> void:
	if share >= 1.0:
		return
	var far: float = BURST_FAR * (1.4 if heavy else 1.0)
	var from: float = lerpf(1.0, far, DrawerMath.ease_out(share))
	for i: int in 4:
		var out: Vector2 = Vector2.from_angle(PI / 4.0 + i * PI / 2.0 + at.x)
		stroke(at + out * from, out, 4.0 * (1.0 - share), Color.WHITE)
	if share < 0.35:
		drawer.px_rect(Rect2i(Vector2i(at.round()) - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)


## The watch hangs in the air beside the Clockmaker, wherever that goes, and falls back into its
## hand as time goes on.
func _draw_watch(act: ClassDrawer.Act, stop: Stop) -> void:
	if drawer.figures.of(act) == null or act.age >= stop.closes + FLIES:
		return
	var hand: Vector2 = hand_of(act)
	var facing: float = facing_of(act.source)
	var there: Vector2 = feet_of(act.source, act.from) + HANGS * Vector2(facing, 1.0)
	var out: float = clampf(act.age / FLIES, 0.0, 1.0)
	if act.age > stop.closes:
		out = 1.0 - (act.age - stop.closes) / FLIES
	ClockmakerWorks.watch(drawer, hand, hand.lerp(there, out), lines)


## Over each ally that is healed a brush goes from side to side, down it, and dust flies ahead of
## it.
func _draw_brushes(act: ClassDrawer.Act) -> void:
	if act.life - act.age < 0.3 and DrawerMath.blinked(act.age):
		return
	var share: float = act.age / DUSTS
	var side: float = cos(share * SWEEPS * TAU)
	var way: float = 1.0 if sin(share * SWEEPS * TAU) < 0.0 else -1.0
	var flown: float = fposmod(share * SWEEPS * 2.0, 1.0)
	for who: int in (drawer.shape_of(act) as Some).who:
		if not drawer.standing(who):
			continue
		var down: float = drawer.height_of(who) * lerpf(0.75, 0.3, share)
		var at: Vector2 = feet_of(who) + Vector2(side * SWEEP, -down)
		ClockmakerWorks.brush(drawer, at, way, lines)
		for i: int in DUST:
			var out := Vector2(way * (5.0 + flown * (5.0 + i * 2.0)), 2.0 - i * 2.0 - flown * 3.0)
			drawer.px(at + out, lines.colour if flown < 0.6 else lines.dim)


## The hands of a small clock that each slowed enemy drags, one of which jumps back now and then.
func _draw_late(act: ClassDrawer.Act) -> void:
	var late: Some = drawer.shape_of(act) as Some
	if act.life - act.age < 0.3 and DrawerMath.blinked(act.age):
		return
	for i: int in late.who.size():
		var who: int = late.who[i]
		if not drawer.standing(who):
			continue
		var behind: float = -facing_of(who)
		var pin: Vector2 = late.at[i] - Vector2(0.0, 3.0)
		var jumps: float = 0.03 if fposmod(act.age + i * 0.2, LATE_TICK) < 0.12 else 0.0
		ClockmakerWorks.dragged_hands(drawer, pin, behind, 0.02 + jumps, lines)
