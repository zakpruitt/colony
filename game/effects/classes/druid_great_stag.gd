class_name DruidGreatStag
extends DruidLook
## Great Stag. While it winds up a ring of light opens behind the Druid ("calling"). From the use on
## a stag of light comes out of it, runs through the party, lowers its antlers and charges through
## the enemies, all behind the figures, with leaves and sparks in its track ("stag", [class Shown],
## its way a [DruidRun] and its frames [DruidDeer]'s). Leaves whirl up round each ally as it heals
## them, and its antlers throw up each enemy they strike ([DruidTrampled]).
##
## The Herd: two hinds run the same way behind it. Trample: the enemies are pressed flat, with hoof
## marks on them, until their stun ends. Fresh Grass: grass comes up wherever it has run
## ([DruidGrass]). Round Again: it rears past the last enemy, turns and comes back, into the ring.
## On the Horns: the strongest goes up on its antlers, turns over and comes down.


## What one use shows. Times are the act's ages.
class Shown:
	extends RefCounted
	var run := DruidRun.new()
	## How far the ring reaches from its middle each way, all of it under the rock.
	var ring: Vector2 = RING
	## How much of the time that takes it has opened for (0 to 1), for how long its dashes have run
	## round, and whether the call it was opened for has come to nothing.
	var opened: float = 0.0
	var turns: float = 0.0
	var is_lost: bool = false
	## So long after the stag each hind runs.
	var herd := PackedFloat32Array()
	var grass: DruidGrass
	## When the grass begins to mend, and when it goes.
	var mends: float = INF
	var withers: float = INF
	## The heals and the blows there have been, the newest last, and what each enemy went through.
	var whirls: Array[Whirl] = []
	var blows: Array[Strokes] = []
	var trampled: Dictionary[int, DruidTrampled] = {}
	## Where leaves were let go, and when (z).
	var flurries: Array[Vector3] = []
	## When the fight ended, and when the deer go out for that.
	var ended: float = INF
	var goes: float = INF


## Leaves that whirl up round those a deer has healed.
class Whirl:
	extends RefCounted
	var ids := PackedInt32Array()
	var since: float = 0.0
	var leaves: int = 0


## The strokes of antlers over those a deer has struck.
class Strokes:
	extends RefCounted
	var places := PackedVector2Array()
	var since: float = 0.0
	var size: float = 1.0
	var way: float = 1.0


const ID: StringName = &"great_stag"
const THE_HERD: StringName = &"the_herd"
const TRAMPLE: StringName = &"trample"
const FRESH_GRASS: StringName = &"fresh_grass"
const ROUND_AGAIN: StringName = &"round_again"
const ON_THE_HORNS: StringName = &"on_the_horns"
## The ring: how far behind the Druid it stands, from any wall and from the rock over it, how many
## pixels have to be open over it outside the room, its size, the seconds it takes to open and to
## close, those a deer takes to come out of it, and how fast its dashes run round.
const RING_BEHIND: float = 26.0
const FROM_WALL: float = 10.0
const FROM_ROCK: float = 4.0
const OPEN_OVER: float = 44.0
const RING := Vector2(8.0, 25.0)
const OPENS: float = 0.4
const CLOSES: float = 0.14
const COMES_OUT: float = 0.3
const RING_TURNS: float = 5.0
## How far past the last enemy it runs, and how far on one that is to turn does at least.
const PAST: float = 44.0
const PAST_TO_TURN: float = 62.0
## Its outline in its track: how many behind a charging deer, how far apart; and the seconds one is
## seen for as the deer goes out.
const OUTLINES: int = 2
const OUTLINES_APART: float = 9.0
const GOES_OUT: float = 0.1
## The light on the floor in its track, in seconds behind it: bright, then in dashes, then dim and
## in shorter ones; and how far it is from one dash to the next.
const TRACK := Vector3(0.12, 0.28, 0.5)
const TRACK_STEP: int = 4
## The leaves that whirl round one that is healed, all from its feet at once: their seconds, how far
## round it, how often, and how high the first of them goes and the last; how many for the stag, and
## for a hind.
const WHIRLS: float = 0.55
const WHIRLS_WIDE: float = 11.0
const WHIRLS_ROUND: float = 1.3
const WHIRLS_HIGH := Vector2(10.0, 36.0)
const LEAVES: int = 6
const FEW_LEAVES: int = 3
## The strokes of the antlers: their seconds, how far they go up and how far apart they end.
const STROKE: float = 0.2
const STROKE_HIGH: float = 20.0
const STROKE_WIDE: float = 7.0
const HIND_SIZE: float = 0.6
const HORNS_SIZE: float = 1.5
## How long an enemy ahead of the antlers waits for them at most before it is thrown.
const WAITS: float = 0.12
## The seconds a flurry of leaves lasts, the sparks its hooves strike a second, and those of a blow.
const FLURRY: float = 1.0
const HOOF_SPARKS: float = 42.0
const BLOW_SPARKS: int = 4
const HIND_SPARKS: int = 2
## How long the deer run on once a fight has ended, before they go out.
const RUNS_ON: float = 0.3

const LEAF: Array[Array] = [
	["...###", ".##oO#", "#oOOo#", "#moo#.", "#m##..", ".#...."],
	[".####..", "#mooO#.", ".#oOoo#", "..#####"],
	["..#.", ".#O#", ".#o#", "#oo#", "#m#.", ".#.."],
]

static var _leaves: Array[DruidStamp] = []
static var _fall: DruidLeaves


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	DruidDeer.make_ready()
	DruidGrass.make_ready()
	DruidTrampled.make_ready()
	if _fall != null:
		return
	for pose: Array in LEAF:
		var rows := PackedStringArray(pose)
		_leaves.append(DruidStamp.new(rows, Vector2i(rows[0].length() / 2, rows.size() - 1)))
	_fall = DruidLeaves.new(DruidLeaves.LEAF, 7, 30.0, 26.0, FLURRY, 30.0)


func started(event: SimEvent, ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = drawer.find(&"calling", event.source_id)
	var act: ClassDrawer.Act = begin(&"calling", event, ability.windup + SLACK)
	var shown: Shown = _called(act)
	var left := drawer.shape_of(before) as Shown if before != null else null
	if left != null and left.is_lost and left.run.way == shown.run.way:
		shown = left
		shown.is_lost = false
		before.life = 0.0
	drawer.keep(act, shown)


## The ring shuts, unless the next call begins before it has: that takes it over as it stands.
func dropped(act: ClassDrawer.Act) -> bool:
	(drawer.shape_of(act) as Shown).is_lost = true
	act.life = act.age + CLOSES
	return true


func used(event: SimEvent, ability: AbilityDef) -> void:
	var calling: ClassDrawer.Act = drawer.find(&"calling", event.source_id)
	var act: ClassDrawer.Act = begin(&"stag", event, INF)
	var shown: Shown = null
	if calling != null:
		shown = drawer.shape_of(calling) as Shown
		calling.life = 0.0
	_lay_out(act, ability, shown if shown != null else _called(act))


## The ring that [param act]'s Druid calls it out of, behind where the fight has that: also outside
## the room if a tunnel goes out there, and else as far behind it as the room goes.
func _called(act: ClassDrawer.Act) -> Shown:
	var shown := Shown.new()
	var run: DruidRun = shown.run
	run.way = act.facing
	var user: float = ground.place_of(act.source, act.from.x)
	var foot := Vector2(roundf(user - run.way * RING_BEHIND), drawer.floor_row() - 1.0)
	var high: float = _open_over(foot)
	if high < OPEN_OVER:
		var room: Vector2 = ground.room() + Vector2(FROM_WALL, -FROM_WALL)
		foot.x = roundf(clampf(foot.x, room.x, room.y))
		high = ground.room_over(0.0, foot)
	run.ring = foot.x
	shown.ring = RING * minf((high - FROM_ROCK) / (RING.y * 2.0), 1.0)
	return shown


## How many pixels are open over all of a ring at [param foot]; 0 for one that is partly in the
## rock.
func _open_over(foot: Vector2) -> float:
	var least: float = INF
	for side: int in SIDES:
		var high: float = ground.room_over(side * FROM_WALL, foot)
		least = minf(least, high if high < INF else 0.0)
	return minf(least, ground.room_over(0.0, foot))


## What [param ability] does in time, for [param shown], which [param act] shows.
func _lay_out(act: ClassDrawer.Act, ability: AbilityDef, shown: Shown) -> void:
	drawer.keep(act, shown)
	var run: DruidRun = shown.run
	run.heals = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL).delay
	run.strikes = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE).delay
	var again: AbilityEffect = DrawerEffects.added_by(ability, ROUND_AGAIN)
	if again != null:
		run.strikes_again = again.delay
		for effect: AbilityEffect in ability.effects:
			if effect.does == AbilityEffect.Does.HEAL and effect.delay > again.delay:
				run.heals_again = effect.delay
	run.out = _middles(act)
	run.back = run.out
	run.end = _end_of_way(act, run)
	var herd: AbilityEffect = DrawerEffects.added_by(ability, THE_HERD)
	if herd != null:
		for i: int in maxi(herd.repeats, 1):
			shown.herd.append(herd.delay + i * herd.every - run.strikes)
	var grows: AbilityEffect = DrawerEffects.added_by(ability, FRESH_GRASS)
	if grows != null:
		_sow(act, shown, grows.delay, grows.seconds)


## The grass that mends from [param mends] on, for so many [param seconds].
func _sow(act: ClassDrawer.Act, shown: Shown, mends: float, seconds: float) -> void:
	var run: DruidRun = shown.run
	if shown.grass == null:
		var from: float = run.ring + run.way * RING.x
		shown.grass = DruidGrass.new(self, from, run.end + run.way * DruidDeer.NOSE, act.salt)
	shown.mends = mends
	shown.withers = mends + seconds


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"stag", event.source_id)
	if act == null:
		act = _late(event, effect)
	var shown := drawer.shape_of(act) as Shown
	match effect.does:
		AbilityEffect.Does.HEAL:
			var whirl := Whirl.new()
			whirl.ids = those_reached()
			whirl.since = act.age
			whirl.leaves = FEW_LEAVES if augment == THE_HERD else LEAVES
			shown.whirls.append(whirl)
		AbilityEffect.Does.DAMAGE:
			_strike(act, shown, augment)
		_ when augment == TRAMPLE:
			for i: int in drawer.reached_count():
				var id: int = drawer.reached(i)
				_one(shown, id).press(act.age, act.age + effect.seconds)
				if shown.grass != null and not drawer.world().guardians.has(id):
					shown.grass.keep_down(drawer.reached_at(i).x, act.age + effect.seconds)
		_:
			_sow(act, shown, act.age, effect.seconds)
			for i: int in drawer.reached_count():
				shown.grass.come_up_at(self, drawer.reached_at(i).x, act.age)


## The stag of a use that the game skipped, as far as it is by now.
func _late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = begin(&"stag", event, INF)
	act.age = age_of_use(event, effect)
	_lay_out(act, drawer.world().class_drawers.held_by(event.source_id, ID), _called(act))
	return act


## The antlers of the stag, or a hind for [constant THE_HERD], strike those the landing reached.
func _strike(act: ClassDrawer.Act, shown: Shown, augment: StringName) -> void:
	var blow := Strokes.new()
	blow.since = act.age
	blow.way = shown.run.facing(act.age)
	var small: bool = augment == THE_HERD
	blow.size = HIND_SIZE if small else HORNS_SIZE if augment == ON_THE_HORNS else 1.0
	for i: int in drawer.reached_count():
		var place: Vector2 = body_of(drawer.reached(i))
		blow.places.append(place)
		_throw_sparks(place, blow.way, HIND_SPARKS if small else BLOW_SPARKS)
		var one: DruidTrampled = _one(shown, drawer.reached(i))
		if augment == ON_THE_HORNS:
			one.toss(act.age, blow.way)
			continue
		var waits: float = clampf(shown.run.until_at(place.x, act.age), 0.0, WAITS)
		one.hop(act.age + waits, DruidTrampled.SMALL_HOPS if small else DruidTrampled.HOPS)
	shown.blows.append(blow)


func _one(shown: Shown, id: int) -> DruidTrampled:
	if not shown.trampled.has(id):
		shown.trampled[id] = DruidTrampled.new()
	return shown.trampled[id]


func _throw_sparks(at: Vector2, way: float, count: int) -> void:
	for i: int in count:
		var up := Vector2(way * (14.0 + 16.0 * i), -90.0 + 14.0 * i)
		drawer.spark(at, up, spark_colours()[i % 4], 0.5, 220.0, 0.35)


## A stun of its that was shaken off, or ended before its time.
func status_ended(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"stag", event.source_id)
	if act == null or event.status != AbilityEffect.Status.STUNNED:
		return
	var shown := drawer.shape_of(act) as Shown
	if shown.trampled.has(event.target_id):
		shown.trampled[event.target_id].get_up(act.age)
		var sprite: CharacterSprite = drawer.world().character(event.target_id)
		if shown.grass != null and sprite != null:
			shown.grass.keep_down(sprite.position.x, act.age)


## The deer run on a little and go out. Nobody is thrown or lies flat any more.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"stag":
		return
	var shown := drawer.shape_of(act) as Shown
	shown.ended = act.age
	shown.goes = act.age + RUNS_ON
	shown.withers = minf(shown.withers, act.age)
	shown.trampled.clear()
	act.life = act.age + FLURRY


# --- As it runs ---------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var shown := drawer.shape_of(act) as Shown
	shown.turns += delta
	if act.look == &"calling":
		var more: float = -delta / CLOSES if shown.is_lost else delta / OPENS
		shown.opened = clampf(shown.opened + more, 0.0, 1.0)
		return
	var run: DruidRun = shown.run
	if act.age < minf(shown.goes, run.is_gone()):
		_shed(act, shown, delta)
	if shown.ended == INF:
		run.follow(act.age, _middles(act), _end_of_way(act, run), delta)
		if shown.grass != null and act.age < run.is_gone():
			shown.grass.come_up_to(run.place(act.age), run.way, act.age)
		if _is_over(shown, act.age):
			act.life = act.age
	for id: int in shown.trampled:
		shown.trampled[id].pose(self, id, act.age)


## Sparks off its hooves, and leaves wherever it has something to do.
func _shed(act: ClassDrawer.Act, shown: Shown, delta: float) -> void:
	var run: DruidRun = shown.run
	var x: float = run.place(act.age)
	var way: float = run.facing(act.age)
	var random: RandomNumberGenerator = drawer.rng()
	if random.randf() < HOOF_SPARKS * delta and not run.rears(act.age):
		var off := Vector2(-way * random.randf_range(10.0, 60.0), -random.randf_range(30.0, 70.0))
		var foot := Vector2(x - way * random.randf_range(0.0, 12.0), drawer.floor_row() - 2.0)
		drawer.spark(foot, off, spark_colours()[random.randi() % 3], 0.4, 180.0, 0.3)
	if _does_something(run, act.age - delta, act.age):
		shown.flurries.append(Vector3(x + way * 6.0, drawer.floor_row() - 14.0, act.age))


## True if between ages [param from] and [param to] it came out of the ring, healed or struck,
## lowered its antlers for that or was at the end of its way.
static func _does_something(run: DruidRun, from: float, to: float) -> bool:
	return (
		_is_in(COMES_OUT / 2.0, from, to)
		or _is_in(run.heals, from, to)
		or _is_in(run.strikes - DruidRun.LOWERS, from, to)
		or _is_in(run.strikes, from, to)
		or _is_in(run.at_end(), from, to)
		or _is_in(run.strikes_again, from, to)
		or _is_in(run.heals_again, from, to)
	)


static func _is_in(when: float, from: float, to: float) -> bool:
	return to >= when and from < when


## True once nothing that [param shown] has is to be seen any more.
func _is_over(shown: Shown, age: float) -> bool:
	var last: float = shown.run.is_gone() + FLURRY
	if not shown.herd.is_empty():
		last = maxf(last, shown.run.at_end() + shown.herd[-1] + GOES_OUT)
	if shown.grass != null:
		last = maxf(last, shown.withers + DruidGrass.lasts())
	if age < last:
		return false
	for id: int in shown.trampled:
		if not shown.trampled[id].is_over(age):
			return false
	return true


## The middle of the allies and that of the enemies.
func _middles(act: ClassDrawer.Act) -> Vector2:
	var allies: Vector2 = _span(true, act.from.x)
	var enemies: Vector2 = _span(false, act.at.x)
	return Vector2(allies.x + allies.y, enemies.x + enemies.y) / 2.0


## How far it runs: past the last of the enemies, as far as the room goes.
func _end_of_way(act: ClassDrawer.Act, run: DruidRun) -> float:
	var enemies: Vector2 = _span(false, act.at.x)
	var far: float = maxf(enemies.x * run.way, enemies.y * run.way) + PAST
	if run.strikes_again < INF:
		far = maxf(far, run.out.y * run.way + PAST_TO_TURN)
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room != null:
		var columns := Vector2(room.floor_columns()) * World.TILE
		var wall: float = columns.y + World.TILE if run.way > 0.0 else -columns.x
		far = minf(far, wall - DruidDeer.NOSE)
	return far * run.way


# --- How it looks -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var shown := drawer.shape_of(act) as Shown
	if act.look == &"calling":
		_draw_ring(shown, canvas, DrawerMath.ease_out(shown.opened))
		return
	var age: float = act.age
	if shown.grass != null:
		var beats: float = floorf(age - shown.mends)
		var lights: float = shown.mends + beats if beats >= 1.0 else INF
		shown.grass.paint(self, canvas, age, lights, shown.withers)
	_draw_ring(shown, canvas, _how_open(shown, age))
	if age < shown.goes + GOES_OUT:
		_draw_track(shown.run, canvas, age)
		for late: float in shown.herd:
			_draw_hind(shown, canvas, age - late, age >= shown.goes)
		_draw_stag(shown, canvas, age)
	for i: int in shown.flurries.size():
		var let_go: Vector3 = shown.flurries[i]
		_fall.paint(canvas, inks, Vector2(let_go.x, let_go.y), age - let_go.z, act.salt + i)
	for whirl: Whirl in shown.whirls:
		_draw_whirl(whirl, canvas, age - whirl.since, false)


func draw(act: ClassDrawer.Act) -> void:
	if act.look != &"stag":
		return
	var shown := drawer.shape_of(act) as Shown
	for whirl: Whirl in shown.whirls:
		_draw_whirl(whirl, drawer, act.age - whirl.since, true)
	for id: int in shown.trampled:
		shown.trampled[id].paint_marks(self, id, act.age)
	for blow: Strokes in shown.blows:
		_draw_strokes(blow, (act.age - blow.since) / STROKE)


## How far open the ring is (0 to 1): until the last deer is out of it, and as the stag comes back.
func _how_open(shown: Shown, age: float) -> float:
	var run: DruidRun = shown.run
	var shut: float = COMES_OUT + (0.0 if shown.herd.is_empty() else shown.herd[-1])
	shut = minf(shut, shown.goes)
	var open: float = 1.0 - clampf((age - shut) / CLOSES, 0.0, 1.0)
	if run.heals_again < INF and age < shown.goes:
		var again: float = DrawerMath.ease_out((age - run.heals_again + CLOSES) / CLOSES)
		open = maxf(open, again - clampf((age - run.is_gone()) / CLOSES, 0.0, 1.0))
	return open


## The ring, [param open] of it, black inside, its dashes running round it.
func _draw_ring(shown: Shown, canvas: DrawerCanvas, open: float) -> void:
	if open <= 0.05:
		return
	var size: Vector2 = shown.ring * open
	var middle := Vector2(shown.run.ring, drawer.floor_row() - 1.0 - roundf(shown.ring.y))
	for half: int in roundi(size.x) + 1:  # as high as it is so wide
		var out: float = maxf(half - 0.5, 0.0) / size.x
		var high: int = floori(size.y * sqrt(1.0 - out * out))
		var from := Vector2i(int(middle.x) - half, int(middle.y) - high)
		canvas.px_rect(Rect2i(from, Vector2i(half * 2 + 1, high * 2 + 1)), inks[0])
	var under: float = drawer.floor_row()
	var turned: Vector3 = DrawerCanvas.dashes(size, 3, 9, shown.turns * RING_TURNS)
	var outer: Vector2 = size + Vector2(2.0, 2.0)
	canvas.ring(middle, size, inks[2], Vector3.ZERO, DrawerCanvas.RING_POINTS, under)
	canvas.ring(middle, outer, inks[3], turned, DrawerCanvas.RING_POINTS, under)


## The light on the floor where it has just been, where that is earth.
func _draw_track(run: DruidRun, canvas: DrawerCanvas, age: float) -> void:
	var y: int = int(drawer.floor_row()) - 1
	var seen: Rect2i = _out_of(run)
	var last: float = run.place(minf(age, run.is_gone()))
	var tile: int = -1_000_000
	var is_earth: bool = false
	for i: int in 3:
		var far: float = run.place(clampf(age - TRACK[i], 0.0, run.is_gone()))
		var from: int = floori(minf(far, last) / TRACK_STEP)
		for step: int in range(from, floori(maxf(far, last) / TRACK_STEP)):
			var x: int = step * TRACK_STEP
			if floori(float(x) / World.TILE) != tile:
				tile = floori(float(x) / World.TILE)
				is_earth = ground.has_earth(Vector2(x, y))
			if is_earth and seen.has_point(Vector2i(x, y)):
				canvas.px_rect(Rect2i(x, y, TRACK_STEP - i, 1), inks[3 - i])
		last = far


func _draw_stag(shown: Shown, canvas: DrawerCanvas, age: float) -> void:
	var run: DruidRun = shown.run
	if age >= run.is_gone() + GOES_OUT:
		return
	var x: float = run.place(age)
	var way: float = run.facing(age)
	var gone: float = absf(x - run.ring)
	var floor_at: float = drawer.floor_row() - 1.0
	var above: float = ground.room_over(way * 14.0, Vector2(x, floor_at))
	var low: bool = run.is_low(age) or above < DruidDeer.TALL
	var out: Rect2i = _out_of(run)
	if age >= shown.goes or age >= run.is_gone():
		DruidDeer.stag(gone, low).paint(canvas, outline, Vector2(x, floor_at), way < 0.0, 1.0, out)
		return
	if run.rears(age):
		var high: bool = ground.room_over(0.0, Vector2(x, floor_at)) > DruidDeer.REARS_TALL
		var stands: DruidStamp = DruidDeer.rearing() if high else DruidDeer.stag(gone, true)
		stands.paint(canvas, inks, Vector2(x, floor_at), way < 0.0, 1.0, out)
		return
	for i: int in range(OUTLINES if low else 1, 0, -1):
		var behind := Vector2(x - way * i * OUTLINES_APART, floor_at)
		var was: DruidStamp = DruidDeer.stag(gone - i * OUTLINES_APART, low)
		was.paint(canvas, outline, behind, way < 0.0, 1.0, out)
	var at := Vector2(x, floor_at - DruidDeer.springs(gone))
	DruidDeer.stag(gone, low).paint(canvas, inks, at, way < 0.0, 1.0, out)


## A hind, [param age] seconds into its run, or its outline as it goes out with [param out].
func _draw_hind(shown: Shown, canvas: DrawerCanvas, age: float, out: bool) -> void:
	var run: DruidRun = shown.run
	if age < 0.0 or age >= run.at_end() + GOES_OUT:
		return
	var x: float = run.place(minf(age, run.at_end()))
	var gone: float = absf(x - run.ring)
	var at := Vector2(x, drawer.floor_row() - 1.0 - DruidDeer.springs(gone, DruidDeer.HIND))
	var worn: PackedColorArray = outline if out or age >= run.at_end() else inks
	DruidDeer.hind(gone).paint(canvas, worn, at, run.way < 0.0, 1.0, _out_of(run))


## Where a deer is seen: on this side of the ring.
static func _out_of(run: DruidRun) -> Rect2i:
	var seen: Rect2i = DruidStamp.ANYWHERE
	seen.position.x = int(run.ring) if run.way > 0.0 else int(run.ring) - seen.size.x
	return seen


## Leaves going up round each of [param whirl], each as high as it goes when it goes out: those
## before the figures with [param front], and those behind them without.
func _draw_whirl(whirl: Whirl, canvas: DrawerCanvas, since: float, front: bool) -> void:
	if since >= WHIRLS:
		return
	for id: int in whirl.ids:
		if not drawer.standing(id):
			continue
		var feet: Vector2 = drawer.world().character(id).position
		for i: int in whirl.leaves:
			var high: float = float(i) / (whirl.leaves - 1)
			var share: float = since / (WHIRLS * lerpf(0.7, 1.0, high))
			if share >= 1.0:
				continue
			var turned: float = (share * WHIRLS_ROUND + float(i) / whirl.leaves) * TAU + id
			if (sin(turned) >= 0.0) != front:
				continue
			var up: float = share * lerpf(WHIRLS_HIGH.x, WHIRLS_HIGH.y, high)
			var wide: float = WHIRLS_WIDE * (0.9 + 0.4 * share * high)
			var at: Vector2 = feet + Vector2(cos(turned) * wide, -1.0 - up)
			_leaves[(i + int(share * 7.0)) % 3].paint(canvas, inks, at, cos(turned) < 0.0)


## Two strokes that go up from each of [param blow], as the tines of an antler do.
func _draw_strokes(blow: Strokes, share: float) -> void:
	if share >= 1.0:
		return
	var head: float = DrawerMath.ease_out(minf(share * 1.6, 1.0))
	var tail: float = clampf(share * 1.6 - 0.6, 0.0, 1.0)
	var ink: Color = inks[3] if share < 0.4 else inks[2]
	for place: Vector2 in blow.places:
		var from := Vector2(place.x, minf(place.y + 8.0 * blow.size, drawer.floor_row() - 1.0))
		for tine: int in SIDES:
			var way := Vector2(tine * STROKE_WIDE + blow.way * 4.0, -STROKE_HIGH) * blow.size
			way.y *= 1.0 if tine == blow.way else 0.7
			var at: Vector2 = from + Vector2(tine * 3.0, 0.0)
			drawer.line(at + way * tail, at + way * head, ink)
