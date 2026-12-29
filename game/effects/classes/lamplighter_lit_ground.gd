class_name LamplighterLitGround
extends LamplighterLook
## Lit Ground. Light gathers in the lamp as it winds up, falls from it in a streak and is at the
## ally's feet as the ability is used ("falls"). There a pool of it opens: a flat ellipse on the
## floor, a dome of light over it, motes going up ("light"). It goes along with an ally that still
## runs in, and lies where that first stands. What the ally holds shines till the light it was lent
## is out, and each of its critical hits throws a few sparks.
##
## Room for Everyone: the pool runs out along the floor under the whole party, and what each of them
## holds shines. Come Along: the pool is the foot of a beam, which falls from a small light over the
## ally's head and goes wherever the ally does, for longer. Night Light: the motes are bigger and
## slower. Flying Sparks: one at a time jumps out of the pool, in time to be at the nearest enemy as
## its blow lands ("struck"). Last Flare: the pool draws together, turns white and runs out along
## the floor, to flare at every enemy's feet as it burns them ("flare").


## What one light is and does. Times are seconds after the use.
class Light:
	extends RefCounted
	var ally: int = -1
	## The middle of the pool, whether it still goes with its ally, where the feet of that were a
	## frame ago and for how long they have been there.
	var x: float = 0.0
	var goes: bool = true
	var feet: float = 0.0
	var stood: float = 0.0
	## The first and the last column of the floor that it lies on.
	var walls: Vector2
	## When the pool is gone, and the beam; 0 for no beam.
	var pool: float = 0.0
	var beam: float = 0.0
	var lent := Lent.new()
	var for_all: bool = false
	## Till when its ally mends, for which the motes are big.
	var mends: float = 0.0
	## What a spark does, when each of them lands and how many have; when it flares.
	var spark: AbilityEffect
	var sparks := PackedFloat32Array()
	var landed: int = 0
	var flares: float = INF
	## Where that spark is, as last drawn, while one is on its way; when the fight was over.
	var aloft := PackedVector2Array()
	var ended: float = INF


## Where the feet are of those that the last flare reached, and how high it stands at each.
class Reached:
	extends RefCounted
	var feet := PackedVector2Array()
	var tall := PackedFloat32Array()


const ID: StringName = &"lit_ground"
const ROOM_FOR_EVERYONE: StringName = &"room_for_everyone"
const COME_ALONG: StringName = &"come_along"
const NIGHT_LIGHT: StringName = &"night_light"
const FLYING_SPARKS: StringName = &"flying_sparks"
const LAST_FLARE: StringName = &"last_flare"
## Seconds the light falls for before the use, and its tail after it; what is kept of its act past
## the use, for that to find it.
const FALLS: float = 0.18
const TAIL: float = 0.12
const SLACK: float = 0.1
## The motes that are drawn into the lamp: how many, from how far.
const GATHERS: int = 7
const GATHERS_FROM: float = 13.0
## The pool: its half-width, the seconds it opens and closes for, and those it runs out in to
## everyone; how far past the feet of the outermost it goes then.
const HALF: float = 29.0
const OPENS: float = 0.2
const CLOSES: float = 0.25
const RUNS_OUT: float = 0.3
const PAST_FEET: float = 13.0
## An ally that has stood for as long, in seconds, has arrived.
const ARRIVED: float = 0.15
## The foot of the beam on the floor, and the small light at its top, over the feet.
const FOOT: float = 20.0
const WISP: float = 49.0
## The dome over each other ally ([constant LamplighterPool.SIZES]). How the light over the floor is
## shaded: as it opens, against the tone's colour, and from then on, against its dim.
const SMALL: int = 1
const BRIGHT: float = 0.6
const SHADE: float = 0.72
## Shimmers of the light, and pixels its edge runs, a second.
const SHIMMERS: float = 7.0
const EDGE_RUNS: float = 16.0
## The motes: how many for the pool and for each other ally, in how many seconds the first are up,
## how high they go, how many seconds that takes, and how much longer where one mends in it.
const MOTES: int = 11
const MOTES_EACH: int = 4
const MOTES_IN: float = 0.35
const MOTE_UP: float = 20.0
const MOTE_LIFE: float = 1.1
const NIGHT_SLOWER: float = 2.0
## A spark: seconds on its way, how high over it goes, and the seconds of the star where it lands.
const FLIES: float = 0.32
const FLIES_OVER: float = 20.0
const STAR: float = 0.22
## Before the flare: when the pool begins to draw together, how long it takes, to which half-width,
## and when it runs out. How high its crest is; how long a flare stands, how high at least and over
## the middle of what it burns, and how much of that it is wide to either side.
const TOGETHER_FROM: float = 0.65
const TOGETHER: float = 0.35
const TOGETHER_HALF: float = 6.0
const RUNS: float = 0.2
const CREST: int = 9
const FLARE: float = 0.4
const FLARE_TALL: float = 15.0
const FLARE_OVER: float = 4.0
const FLARE_WIDE: float = 0.33
## The sparks of a critical hit by one who stands in the light, and how fast they fly.
const CRIT_SPARKS: int = 5
const SPARKS_FAST: float = 70.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"falls", event, ability.windup + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var falls: ClassDrawer.Act = drawer.find(&"falls", event.source_id)
	if falls != null:
		falls.life = falls.age
	var light := Light.new()
	light.ally = event.target_id
	light.pool = ability.effects[0].seconds
	var longer: AbilityEffect = DrawerEffects.added_by(ability, COME_ALONG)
	light.beam = longer.seconds if longer != null else 0.0
	light.for_all = DrawerEffects.added_by(ability, ROOM_FOR_EVERYONE) != null
	var mending: AbilityEffect = DrawerEffects.added_by(ability, NIGHT_LIGHT)
	light.mends = mending.seconds if mending != null else 0.0
	var sparks: AbilityEffect = DrawerEffects.added_by(ability, FLYING_SPARKS)
	light.spark = sparks
	for i: int in maxi(sparks.repeats, 1) if sparks != null else 0:
		light.sparks.append(sparks.delay + i * sparks.every)
	var flare: AbilityEffect = DrawerEffects.added_by(ability, LAST_FLARE)
	light.flares = flare.delay if flare != null else INF
	var act: ClassDrawer.Act = drawer.begin(&"light", event, maxf(light.pool, light.beam))
	light.x = act.at.x
	light.walls = walls_beside(Vector2(light.x, drawer.floor_row() - 2.0))
	drawer.keep(act, light)


## Whoever is keen by it has the light on what they hold.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"light", event.source_id)
	if act != null and event.status == AbilityEffect.Status.KEEN:
		var seconds: float = float(event.amount) / Simulation.TICKS_PER_SECOND
		(drawer.shape_of(act) as Light).lent.lend(event.target_id, act.age + seconds)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"light", event.source_id)
	if augment == FLYING_SPARKS:
		if act != null:
			(drawer.shape_of(act) as Light).landed += 1
			(drawer.shape_of(act) as Light).aloft.clear()
		var star: ClassDrawer.Act = drawer.begin(&"struck", event, STAR)
		star.at = drawer.reached_at(0, true)
		throw_sparks(star.at, CRIT_SPARKS, SPARKS_FAST)
	elif augment == LAST_FLARE:
		var reached := Reached.new()
		for i: int in drawer.reached_count():
			var feet: Vector2 = drawer.reached_at(i)
			var middle: float = feet.y - drawer.reached_at(i, true).y
			reached.feet.append(feet)
			reached.tall.append(maxf(FLARE_TALL, middle + FLARE_OVER))
		drawer.keep(drawer.begin(&"flare", event, FLARE), reached)


## A critical hit by one whose weapon shines throws a few sparks.
func heard(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HIT and event.flag and is_lit(event.source_id):
		throw_sparks(drawer.middle_of(event.target_id), CRIT_SPARKS, SPARKS_FAST)


## True while what fighter [param id] holds shines in this light.
func is_lit(id: int) -> bool:
	for act: ClassDrawer.Act in drawer._acts:
		var light: Light = drawer.shape_of(act) as Light
		if light != null and light.lent.has(id, act.age):
			return true
	return false


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var light: Light = drawer.shape_of(act) as Light
	if light == null:
		return
	light.lent.leave_the_fallen(drawer)
	if not drawer.standing(light.ally):
		light.beam = 0.0  # what is left of the pool lies where it fell
		light.goes = false
		return
	var feet: float = feet_of(light.ally).x
	light.stood = light.stood + delta if feet == light.feet else 0.0
	light.feet = feet
	light.goes = light.beam > 0.0 or (light.goes and light.stood < ARRIVED)
	if light.goes:
		light.x = feet


## The light that falls goes out in the air.
func dropped(act: ClassDrawer.Act) -> bool:
	var fallen: float = _fallen(act)
	if fallen > 0.0:
		go_out([_falling(lamp_of(act), feet_of(act.target, act.at), fallen)])
	return super(act)


## The fight is over: a pool closes from the width it has, and what shines goes out.
func ending(act: ClassDrawer.Act) -> void:
	var light: Light = drawer.shape_of(act) as Light
	if light == null:
		return
	var gone: float = act.age + CLOSES
	light.pool = minf(light.pool, gone)
	light.beam = minf(light.beam, gone)
	light.ended = act.age
	light.sparks.clear()
	go_out(light.aloft)
	light.lent.end(gone)
	act.life = gone


# --- What is seen -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"falls":
			_draw_gathering(act)
		&"light":
			_draw_light(act)
		&"struck":
			_draw_star(act)
		&"flare":
			_draw_flares(act)


## Motes are drawn into the lamp, and the light in it falls to where the pool will be.
func _draw_gathering(act: ClassDrawer.Act) -> void:
	var lamp: Vector2 = lamp_of(act)
	var fallen: float = _fallen(act)
	if fallen >= 0.0:
		_draw_fall(lamp, feet_of(act.target, act.at), 0.0, fallen)
		return
	var share: float = act.age / maxf(act.life - SLACK - FALLS, 0.01)
	for i: int in GATHERS:
		var way: Vector2 = Vector2.from_angle(TAU * i / GATHERS + 2.5 * share)
		var far: float = GATHERS_FROM * (1.0 - share) * (0.6 + 0.4 * chance(act.salt, i))
		drawer.px(lamp + way * far, tone().hot if share > 0.5 else tone().colour)


## How much of its fall the light has behind it in the wind-up of [param act]; below 0 before.
static func _fallen(act: ClassDrawer.Act) -> float:
	return (act.age - (act.life - SLACK - FALLS)) / FALLS


## Where the light is with [param share] of its fall from [param lamp] to the floor at [param feet]
## behind it: it drops the faster the further it is.
static func _falling(lamp: Vector2, feet: Vector2, share: float) -> Vector2:
	return Vector2(lerpf(lamp.x, feet.x, share), lerpf(lamp.y, feet.y - 2.0, share * share))


## The streak of light from [param lamp] to the floor at [param feet], from the share [param tail]
## of the way to the share [param head].
func _draw_fall(lamp: Vector2, feet: Vector2, tail: float, head: float) -> void:
	var steps: int = maxi(roundi(lamp.distance_to(feet)), 1)
	var end: float = minf(head, 1.0)
	for i: int in range(roundi(steps * tail), roundi(steps * end) + 1):
		var share: float = float(i) / steps
		var at: Vector2 = _falling(lamp, feet, share)
		var near: float = end - share
		drawer.px(at, Color.WHITE if near < 0.3 else tone().hot if near < 0.6 else tone().colour)
		if near < 0.12:
			drawer.px(at + Vector2.UP, tone().hot)


func _draw_light(act: ClassDrawer.Act) -> void:
	var light: Light = drawer.shape_of(act) as Light
	light.aloft.clear()
	for id: int in light.lent.until:
		var left: float = light.lent.until[id] - act.age
		if left > 0.0:
			draw_shine(id, act.age, left)
	if act.age < TAIL:
		_draw_fall(lamp_of(act), Vector2(light.x, act.at.y), act.age / TAIL, 1.0)
	if _beams(act, light):
		_draw_wisp(act, light)
	var open: Vector2 = _open_ends(act, light)
	var ends: Vector2 = _closed(act, light, open)
	var till: float = light.flares - minf(act.age, light.ended)
	var white: bool = act.age < OPENS * 0.6 or (till > 0.0 and till < TOGETHER_FROM - TOGETHER)
	_draw_edge(ends, act.age, Color.WHITE if white else lines.colour)
	_draw_motes(act, light, open, ends)
	if till > 0.0 and till <= RUNS:
		_draw_crests(light, 1.0 - till / RUNS)
	for i: int in light.sparks.size():
		var left: float = light.sparks[i] - act.age
		if i >= light.landed and left > 0.0 and left < FLIES:
			_draw_spark(act, light, 1.0 - left / FLIES)


## True while the beam stands over its ally.
static func _beams(act: ClassDrawer.Act, light: Light) -> bool:
	return act.age < light.beam


## True while the pool lies on the floor. With a beam and nobody else in the light, there is only
## the beam's foot.
static func _lies(act: ClassDrawer.Act, light: Light) -> bool:
	return act.age < light.pool and (light.beam <= 0.0 or light.for_all)


## The ends on the floor of what lies there, open as it is at the age of [param act]: the pool, or
## the beam's foot, no further than the walls; both 0 when nothing does.
func _open_ends(act: ClassDrawer.Act, light: Light) -> Vector2:
	var lies: bool = _lies(act, light)
	if not lies and not _beams(act, light):
		return Vector2.ZERO
	var half: float = (HALF if lies else FOOT) * DrawerMath.ease_out(act.age / OPENS)
	var ends := Vector2(light.x - half, light.x + half)
	if lies and light.for_all:
		var out: float = DrawerMath.ease_out(act.age / RUNS_OUT)
		for id: int in light.lent.until:
			if id != light.ally and drawer.standing(id):
				var feet: float = feet_of(id).x
				ends.x = minf(ends.x, lerpf(light.x - half, feet - PAST_FEET, out))
				ends.y = maxf(ends.y, lerpf(light.x + half, feet + PAST_FEET, out))
	return Vector2(maxf(ends.x, light.walls.x), minf(ends.y, light.walls.y))


## [param open] ([method _open_ends]) as far as it has closed, or drawn together for the flare, at
## the age of [param act]. Once the fight is over it is drawn together no further, and closes from
## there.
func _closed(act: ClassDrawer.Act, light: Light, open: Vector2) -> Vector2:
	var lies: bool = _lies(act, light)
	var flares: bool = lies and light.flares < INF
	var middle := Vector2(light.x, light.x)
	var ends: Vector2 = open
	if flares:
		var since: float = minf(act.age, light.ended) - light.flares + TOGETHER_FROM
		var least: Vector2 = middle + Vector2(-TOGETHER_HALF, TOGETHER_HALF)
		ends = least.lerp(open, (1.0 - clampf(since / TOGETHER, 0.0, 1.0)) ** 2.0)
	if light.ended < INF or not flares:
		var left: float = ((light.pool if lies else light.beam) - act.age) / CLOSES
		ends = middle.lerp(ends, clampf(left, 0.0, 1.0) ** 2.0)
	return ends


## The near edge of what lies on the floor between [param ends], before the figures' feet.
func _draw_edge(ends: Vector2, age: float, colour: Color) -> void:
	if ends.y - ends.x < 4.0:
		return
	var row: float = drawer.floor_row() - 1.0
	var turn: int = -int(age * EDGE_RUNS)
	drawer.line(Vector2(ends.x + 3.0, row), Vector2(ends.y - 3.0, row), colour, 9, 2, turn)
	for side: int in 2:
		var x: float = ends[side]
		var inner: float = x + 3.0 * (1 - 2 * side)
		drawer.line(Vector2(x, row - 1.0), Vector2(inner, row - 1.0), lines.hot)
		drawer.px(Vector2(x, row - 2.0), lines.hot)
		drawer.px(Vector2(x, row - 3.0), lines.colour)


## The light over the floor, and the far edge of what lies on it.
func draw_behind(act: ClassDrawer.Act, canvas: LamplighterBehind) -> void:
	var light: Light = drawer.shape_of(act) as Light
	if light == null:
		return
	var ends: Vector2 = _closed(act, light, _open_ends(act, light))
	var shimmer: int = int(act.age * SHIMMERS)
	var shade: Color = lines.dim * Color(SHADE, SHADE, SHADE)
	if act.age < OPENS * 0.6:
		shade = tone().colour * Color(BRIGHT, BRIGHT, BRIGHT)
	var row: int = roundi(drawer.floor_row())
	var x: int = roundi(light.x)
	if _beams(act, light):
		if light.beam - act.age > CLOSES or not DrawerMath.blinked(act.age):
			canvas.lay(LamplighterPool.beam(x, shimmer), Vector2i(x, row), shade)
	elif _lies(act, light):
		var half: float = minf(light.x - ends.x, ends.y - light.x)
		var size: int = LamplighterPool.size_within(minf(half, HALF))
		canvas.lay(LamplighterPool.dome(size, x, shimmer), Vector2i(x, row), shade)
	if _lies(act, light) and light.for_all:
		for id: int in light.lent.until:
			var at: int = roundi(feet_of(id).x)
			if id != light.ally and at > ends.x and at < ends.y and wears(light.lent, id, act.age):
				canvas.lay(LamplighterPool.dome(SMALL, at, shimmer), Vector2i(at, row), shade)
	if ends.y - ends.x < 10.0:
		return
	var turn: int = int(act.age * EDGE_RUNS)
	canvas.line(
		Vector2(ends.x + 2.0, row - 2), Vector2(ends.y - 2.0, row - 2), lines.dim, 1, 1, turn
	)
	canvas.line(
		Vector2(ends.x + 5.0, row - 3), Vector2(ends.y - 5.0, row - 3), lines.dim, 5, 3, turn
	)


## The small light over its ally's head, from which the beam falls.
func _draw_wisp(act: ClassDrawer.Act, light: Light) -> void:
	var up: float = WISP + roundf(sin(act.age * 3.0))
	var at := Vector2(roundf(light.x), drawer.floor_row() - up)
	var side: float = 1.0 if int(act.age * FLICKERS) % 2 == 0 else -1.0
	drawer.px_rect(Rect2i(Vector2i(at) - Vector2i.ONE, Vector2i(3, 3)), tone().hot)
	drawer.px_rect(Rect2i(Vector2i(at), Vector2i(1, 2)), Color.WHITE)
	drawer.px(at + Vector2(side, -2.0), tone().colour)


## The motes that go up from the floor between [param ends], each again and again from another place
## between those it has while it is [param open].
func _draw_motes(act: ClassDrawer.Act, light: Light, open: Vector2, ends: Vector2) -> void:
	var wide: float = open.y - open.x
	if wide < 8.0:
		return
	var count: int = MOTES
	if _lies(act, light) and light.for_all:
		count += MOTES_EACH * maxi(light.lent.until.size() - 1, 0)
	var life: float = MOTE_LIFE * (NIGHT_SLOWER if light.mends > 0.0 else 1.0)
	var size: int = 2 if act.age < light.mends else 1
	for i: int in count:
		var turn: float = act.age - MOTES_IN * i / count
		if turn < 0.0:
			break
		turn /= life * lerpf(0.75, 1.25, chance(act.salt, i))
		var share: float = fposmod(turn, 1.0)
		var place: float = chance(act.salt + int(turn), 100 + i)
		var up: float = share * MOTE_UP * lerpf(0.7, 1.3, chance(act.salt, 50 + i))
		var at := Vector2(open.x + 3.0 + place * (wide - 6.0), drawer.floor_row() - 3.0 - up)
		if at.x < ends.x or at.x > ends.y:
			continue
		var colour: Color = tone().hot if share < 0.35 else tone().colour
		if share > 0.75:
			colour = tone().dim
		drawer.px_rect(Rect2i(Vector2i(at.round()), Vector2i(size, size)), colour)


## A spark [param share] of its way from the pool to the enemy that its blow lands on.
func _draw_spark(act: ClassDrawer.Act, light: Light, share: float) -> void:
	var foe: int = one_found(light.spark, act.source, act.target)
	if foe < 0:
		return
	var to: Vector2 = drawer.middle_of(foe)
	var from := Vector2(light.x + signf(to.x - light.x) * FOOT * 0.6, drawer.floor_row() - 3.0)
	for i: int in range(5, 0, -1):
		var behind: float = share - i * 0.06
		if behind > 0.0:
			drawer.px(over(from, to, behind, FLIES_OVER), tone().hot if i < 3 else tone().colour)
	var at := Vector2i(over(from, to, share, FLIES_OVER).round())
	light.aloft.append(Vector2(at))
	drawer.px_rect(Rect2i(at - Vector2i.ONE, Vector2i(3, 3)), tone().hot)
	drawer.px(Vector2(at), Color.WHITE)


## A small star where a spark has struck.
func _draw_star(act: ClassDrawer.Act) -> void:
	var share: float = act.age / act.life
	var out: float = roundf(lerpf(3.0, 8.0, DrawerMath.ease_out(share)))
	var colour: Color = Color.WHITE if share < 0.4 else tone().hot
	for quarter: int in 4:
		var way: Vector2 = Vector2.from_angle(quarter * PI / 2.0)
		drawer.px_line(act.at + way * out * share, act.at + way * out, colour)


## The light on its way along the floor to the outermost enemy each way, [param share] of it gone:
## a crest, and the floor lit behind it.
func _draw_crests(light: Light, share: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return
	var far := Vector2(light.x, light.x)
	for monster: Combatant in battle.monsters:
		if drawer.standing(monster.id):
			var x: float = feet_of(monster.id).x
			far = Vector2(minf(far.x, x), maxf(far.y, x))
	var row: int = roundi(drawer.floor_row())
	for side: int in 2:
		if absf(far[side] - light.x) < TOGETHER_HALF:
			continue
		var way: int = 2 * side - 1
		var front: int = roundi(lerpf(light.x + way * TOGETHER_HALF, far[side], share))
		for back: int in CREST:
			var tall: int = CREST - back
			var colour: Color = Color.WHITE if back < 3 else tone().hot
			drawer.px_rect(Rect2i(front - way * back, row - tall, 1, tall), colour)
		drawer.line(
			Vector2(light.x, row - 1), Vector2(front - way * CREST, row - 1), lines.colour, 4, 2
		)


## The light flares at the feet of all that it burns, up to as high as they are.
func _draw_flares(act: ClassDrawer.Act) -> void:
	var left: float = 1.0 - act.age / act.life
	var row: int = roundi(drawer.floor_row())
	var beat: int = int(act.age * FLICKERS)
	var reached: Reached = drawer.shape_of(act) as Reached
	for i: int in reached.feet.size():
		var x: int = roundi(reached.feet[i].x)
		var half: int = roundi(reached.tall[i] * FLARE_WIDE)
		for off: int in range(-half, half + 1):
			var tall: float = reached.tall[i] * (1.0 - absf(off) / (half + 1.0)) * left
			var high: int = roundi(tall * (0.7 + 0.3 * chance(act.salt + off, beat)))
			var colour: Color = tone().hot if absi(off) * 2 <= half else tone().colour
			drawer.px_rect(Rect2i(x + off, row - high, 1, high), colour)
			if off == 0:
				drawer.px_rect(Rect2i(x, row - high / 2, 1, high / 2), Color.WHITE)
