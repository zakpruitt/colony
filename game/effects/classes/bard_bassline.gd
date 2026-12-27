class_name BardBassline
extends BardLook
## Bassline ("bars"). At the use a small wave runs along the floor at the Bard's feet, and a row
## of bars ([constant BAR_WIDE] pixels wide, one every [constant BAR_APART]) races along the floor
## from the Bard toward the target, its front arriving as the landing is due: the bars at the
## front rise to [constant BAR_HIGH] pixels with a hot top, those behind it stay low and jitter,
## and sparks are kicked up at the front. At the landing, when it reaches someone, a column of bars
## stands at the target, tallest in the middle and stepping down across the radius held, their hot
## tops falling after them ([constant COLUMN_LIFE]); a ring opens and a wave runs along the floor
## to that radius and three notes are thrown up; the bars fall over [constant FALL] either way.
## The target is not thrown up.
##
## Sub Bass widens the column, the ring and the wave with the radius. Reverb raises bars again
## across its radius round where the boom was at its landing, and lets them fall. Groove and Feel
## the Beat raise a note over each ally they reach: Groove bounces chevrons at its feet, Feel the
## Beat has two bars jump at each of its shoulders. The Drop drives bars down over each stunned
## enemy.
##
## Racing bars end with the fight; falling bars, the column, a ring, a wave and the notes play out.


## What one Bassline shows as it goes.
class Bars:
	extends Pulse.Host
	## Where the row starts and the column its front arrives at, and the way it runs.
	var x0: float = 0.0
	var x1: float = 0.0
	var way: float = 1.0
	## Seconds from the use to the landing: the front arrives then.
	var arrive: float = 0.0
	## How many bars the row has.
	var count: int = 0
	## The Bard's feet, for the small wave at the use.
	var feet_x: float = 0.0
	## The boom's wave: start (the act's age), place and half-width; -INF before it.
	var boom_since: float = -INF
	var boom_x: float = 0.0
	var boom_half: float = 0.0
	## Reverb's bars: start, place and half-width.
	var reverb_since: float = -INF
	var reverb_x: float = 0.0
	var reverb_half: float = 0.0
	## The act's age the fight ended at, or INF; game seconds of sparks owed.
	var cut: float = INF
	var shed: float = 0.0


const ID: StringName = &"bassline"
## The bars: their width, the pixels from one to the next, their height at the front, how wide
## the front's swell is, how low and how much those behind it jitter, and their fall's seconds.
const BAR_WIDE: int = 3
const BAR_APART: int = 4
const BAR_HIGH: float = 15.0
const FRONT: float = 8.0
const LOW: float = 2.0
const JITTER: float = 3.0
const FALL: float = 0.6
## Pixels past the target the row runs on, and ahead of the Bard it starts.
const PAST: float = 8.0
const AHEAD: float = 10.0
## The small wave at the Bard's feet, and the boom's: seconds and half-width.
const SMALL_LIFE: float = 0.35
const SMALL_HALF: float = 12.0
const BOOM_LIFE: float = 0.4
const BOOM_NOTES: int = 3
## The column at the boom: its middle bar's height and its outermost ones', the seconds it stands
## and those it is down by, and the seconds each bar out rises after the one before.
const COLUMN_HIGH: float = 32.0
const COLUMN_LOW: float = 8.0
const COLUMN_STANDS: float = 0.12
const COLUMN_LIFE: float = 0.37
const COLUMN_LAG: float = 0.008
## The ring at the boom: its middle over the floor's row and its half height, in pixels, and the
## seconds it opens in.
const RING_UP: float = 4.0
const RING_HALF: float = 3.0
const RING_OPENS: float = 0.2
## Reverb's bars: seconds, and height at most.
const REVERB_LIFE: float = 0.6
const REVERB_HIGH: float = 10.0
## Sparks a second kicked up at the front.
const SPARKS: float = 34.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var target: CharacterSprite = drawer.world().character(event.target_id)
	var bars := Bars.new()
	bars.way = 1.0 if target.position.x >= source.position.x else -1.0
	bars.feet_x = source.position.x
	bars.x0 = source.position.x + AHEAD * bars.way
	bars.x1 = target.position.x
	if (bars.x1 - bars.x0) * bars.way < 0.0:
		bars.x0 = source.position.x
	bars.count = floori((absf(bars.x1 - bars.x0) + PAST) / BAR_APART) + 1
	var life: float = 0.0
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later() and effect.does == AbilityEffect.Does.DAMAGE:
			if effect.lands == AbilityEffect.Lands.GROUND:
				life = maxf(life, BardLook.last_after(effect) + REVERB_LIFE)
			elif bars.arrive <= 0.0:
				bars.arrive = BardLook.last_after(effect)
	life = maxf(life, bars.arrive + FALL)
	var act: ClassDrawer.Act = drawer.begin(&"bars", event, life + 0.1)
	drawer.keep(act, bars)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"the_drop":
		Pulse.add(drawer, event, &"bars", augment, _sound)
	var act: ClassDrawer.Act = drawer.find(&"bars", event.source_id)
	if augment == &"groove" or augment == &"feel_the_beat":
		Pulse.add(drawer, event, &"bars", augment, _chord)
		if act != null:
			act.life = maxf(act.life, act.age + Pulse.LIFE)
		for i: int in drawer.reached_count():
			note_over(drawer.reached(i), event.tick)
		return
	var bars: Bars = drawer.shape_of(act) as Bars if act != null else null
	if bars == null:
		return
	if augment == &"reverb":
		bars.reverb_since = act.age
		bars.reverb_x = event.x * World.TILE
		bars.reverb_half = event.radius * World.TILE
	elif augment == ID and bars.boom_since == -INF:
		bars.boom_since = act.age
		bars.boom_x = event.x * World.TILE
		bars.boom_half = event.radius * World.TILE
		throw_notes(Vector2(bars.boom_x, drawer.floor_row() - 14.0), BOOM_NOTES, 15.0, 22.0)
		act.life = maxf(act.life, act.age + BOOM_LIFE)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var bars: Bars = drawer.shape_of(act) as Bars
	if bars == null or act.age >= bars.arrive or act.age >= bars.cut:
		return
	bars.shed += delta
	var rng: RandomNumberGenerator = drawer.rng()
	var front: float = front_x(bars, act.age)
	while bars.shed >= 1.0 / SPARKS:
		bars.shed -= 1.0 / SPARKS
		var at := Vector2(front + rng.randf_range(-3.0, 3.0), drawer.floor_row() - 14.0)
		var way := Vector2(rng.randf_range(-10.0, 10.0), -rng.randf_range(30.0, 60.0))
		drawer.spark(at, way, tone().hot, 0.35, 120.0, 0.3)


## Racing bars end; falling ones, a wave and Reverb's bars play out. Bars whose landing was
## handed on (the one that ended the fight) are falling, not racing, even before they arrive.
func ending(act: ClassDrawer.Act) -> void:
	var bars: Bars = drawer.shape_of(act) as Bars
	if bars == null:
		return
	var boomed: bool = bars.boom_since != -INF
	if not boomed:
		bars.cut = act.age
	var done: float = maxf(SMALL_LIFE, bars.boom_since + BOOM_LIFE)
	done = maxf(done, bars.reverb_since + REVERB_LIFE)
	if boomed or act.age >= bars.arrive:
		done = maxf(done, bars.arrive + FALL)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"upbeat":
		_upbeat(act)
		return
	var bars: Bars = drawer.shape_of(act) as Bars
	if bars == null:
		return
	DrawerEffects.floor_wave(drawer, bars.feet_x, act.age, SMALL_LIFE, SMALL_HALF, tone())
	var racing_cut: bool = (
		bars.boom_since == -INF and bars.cut < bars.arrive and act.age >= bars.cut
	)
	if not racing_cut and act.age < bars.arrive + FALL:
		_draw_row(act, bars)
	DrawerEffects.floor_wave(
		drawer, bars.boom_x, act.age - bars.boom_since, BOOM_LIFE, bars.boom_half, tone()
	)
	var phase: float = (act.age - bars.boom_since) / BOOM_LIFE
	if phase < 1.0:
		var wide: float = bars.boom_half * DrawerMath.ease_out(phase)
		for side: int in [-1, 1]:
			var end := Vector2(bars.boom_x + side * wide, drawer.floor_row() - 2)
			var peak := end + Vector2(-side * 3, -sin(PI * phase) * 10)
			drawer.px_line(end, peak, tone().colour)
			drawer.px_line(peak, peak + Vector2(-side * 3, 4), tone().hot)
	_draw_boom(bars, act.age - bars.boom_since)
	_draw_reverb(act, bars)


## Where the row's front is at [param age].
static func front_x(bars: Bars, age: float) -> float:
	var share: float = clampf(age / maxf(bars.arrive, 0.05), 0.0, 1.0)
	return lerpf(bars.x0, bars.x1, share)


## The height of bar [param i] of [param bars] at [param age], in whole pixels.
static func bar_height(bars: Bars, i: int, age: float) -> int:
	var x: float = bars.x0 + bars.way * (i * BAR_APART + 1)
	var front: float = front_x(bars, age)
	var off: float = (x - front) / FRONT
	var high: float = BAR_HIGH * exp(-off * off)
	if (front - x) * bars.way > 0.0:
		high = maxf(high, LOW + JITTER * absf(sin(age * 13.0 + i * 1.7)))
	if age > bars.arrive:
		high *= 1.0 - clampf((age - bars.arrive) / FALL, 0.0, 1.0)
	return roundi(high)


func _draw_row(act: ClassDrawer.Act, bars: Bars) -> void:
	var floor_y: int = roundi(drawer.floor_row())
	for i: int in bars.count:
		var high: int = bar_height(bars, i, act.age)
		if high <= 0:
			continue
		var x: int = roundi(bars.x0 + bars.way * i * BAR_APART)
		if bars.way < 0.0:
			x -= BAR_WIDE - 1
		drawer.px_rect(Rect2i(x, floor_y - high + 1, BAR_WIDE, high - 1), tone().colour)
		for step: int in range(3, high, 3):
			drawer.px_rect(Rect2i(x, floor_y - step, BAR_WIDE, 1), tone().dim)
		drawer.px_rect(Rect2i(x, floor_y - high, BAR_WIDE, 1), tone().hot)


## The boom [param since] seconds old: the ring opening along the floor to its radius, and the
## column of bars over it. A bar is thin dim rungs under two full steps in the class colour and a
## hot top, so the column is not a pale slab through the glow and its target shows behind it.
func _draw_boom(bars: Bars, since: float) -> void:
	if since < 0.0 or since >= BOOM_LIFE:
		return
	var floor_y: int = roundi(drawer.floor_row())
	var reach: float = bars.boom_half * DrawerMath.ease_out(since / RING_OPENS)
	drawer.ring(
		Vector2(bars.boom_x, floor_y - RING_UP),
		Vector2(reach, RING_HALF),
		tone().hot if since < RING_OPENS else tone().colour,
		EIGHTHS if since > BOOM_LIFE * 0.75 else Vector3.ZERO
	)
	var out: int = floori(bars.boom_half / BAR_APART)
	var falling: float = clampf((since - COLUMN_STANDS) / (COLUMN_LIFE - COLUMN_STANDS), 0.0, 1.0)
	for k: int in out + 1:
		if since < k * COLUMN_LAG:
			break
		var full: float = lerpf(COLUMN_HIGH, COLUMN_LOW, float(k) / maxi(out, 1))
		var high: int = roundi(full * (1.0 - pow(falling, 1.5)))
		var top: int = roundi(full * (1.0 - pow(falling, 3.0)))
		var x: int = roundi(bars.boom_x) - 1
		_draw_boom_bar(x + k * BAR_APART, floor_y, high, top)
		if k > 0:
			_draw_boom_bar(x - k * BAR_APART, floor_y, high, top)


## One bar of the column from pixel [param x], [param high] tall, its hot top [param top] up.
func _draw_boom_bar(x: int, floor_y: int, high: int, top: int) -> void:
	var step: int = 1
	while step < high:
		if high - step > 6:
			drawer.px_rect(Rect2i(x, floor_y - step, BAR_WIDE, 1), tone().dim)
		else:
			var tall: int = mini(2, high - step)
			drawer.px_rect(Rect2i(x, floor_y - step - tall + 1, BAR_WIDE, tall), tone().colour)
		step += 3
	if top > 0:
		drawer.px_rect(Rect2i(x, floor_y - top, BAR_WIDE, 1), tone().hot)


## Reverb: bars rising and falling across its radius round the boom.
func _draw_reverb(act: ClassDrawer.Act, bars: Bars) -> void:
	var since: float = act.age - bars.reverb_since
	if since < 0.0 or since >= REVERB_LIFE:
		return
	var floor_y: int = roundi(drawer.floor_row())
	var swell: float = sin(PI * since / REVERB_LIFE)
	var half: int = roundi(bars.reverb_half)
	var mid: int = roundi(bars.reverb_x)
	for dx: int in range(-half, half + 1, BAR_APART):
		var edge: float = 1.0 - absf(dx) / maxf(half + 1.0, 1.0)
		var jitter: float = 0.6 + 0.4 * absf(sin(since * 13.0 + dx * 0.4))
		var high: int = roundi(REVERB_HIGH * swell * edge * jitter)
		if high <= 0:
			continue
		drawer.px_rect(Rect2i(mid + dx - 1, floor_y - high + 1, BAR_WIDE, high - 1), tone().colour)
		drawer.px_rect(Rect2i(mid + dx - 1, floor_y - high, BAR_WIDE, 1), tone().hot)
