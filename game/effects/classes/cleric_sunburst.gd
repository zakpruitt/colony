class_name ClericSunburst
extends ClericLook
## Sunburst ("sun"). Through the wind-up a sun-disc is held over the Cleric's head, a hot disc
## [constant DISC] pixels round with a white middle and a dim ring round it, short rays growing
## off it; a ring closes in on it from [constant CLOSE_FROM] pixels out over the wind-up. It is
## held on until the ability's landing. There it throws [constant RAYS] thin rays out to the
## room's walls, floor and ceiling as the room is drawn: each runs out from the disc in a moment
## and is eaten from the disc outward, gone in [constant RAY_LIFE], white at first and then the
## class colour and hot by turns. Each enemy it struck takes a few sparks and each ally it mended
## a small rising ring. The Cleric's figure is not lifted or moved.
##
## Second Dawn holds the disc on until its own landing and throws the rays again there; with High
## Noon those rays are white and twice as thick.
##
## The disc waits on the fight; rays already thrown and the rings play out.


## What one Sunburst shows as it goes.
class Sun:
	extends Pulse.Host
	## Seconds of the wind-up.
	var windup: float = 0.0
	## The rays' ways out, one pixel long, worked out once.
	var ways := PackedVector2Array()
	## The room the fight is in as drawn ([method ClericDrawer.room_of]), asked once.
	var room: Array = []
	## The tick of Second Dawn's landing (-1 for none held), and whether High Noon is held.
	var dawn_tick: int = -1
	var noon: bool = false
	## The act's age the disc went at (-1 while held).
	var gone: float = -1.0
	## Each throw of rays, the first [member throws] of [constant THROWS]: its start (the act's
	## age) and whether it is High Noon's; and the tick of the last.
	var thrown := PackedFloat32Array()
	var wide := PackedByteArray()
	var throws: int = 0
	var thrown_tick: int = -1
	## Each ray's ends, [constant RAYS] a throw: from the disc, to where it leaves the room.
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	## The allies mended, the first [member allies_count], and the act's age each was.
	var allies := PackedInt32Array()
	var allies_since := PackedFloat32Array()
	var allies_count: int = 0


const ID: StringName = &"sunburst"
## The disc: its radius, its dim ring's, and how far over the head its middle is.
const DISC: int = 3
const DISC_RING: float = 6.0
const DISC_OVER: float = 7.0
## The ring closing in through the wind-up: from how far out.
const CLOSE_FROM: float = 44.0
## The short rays of the wind-up: from how far out, how long at first and at most.
const SHORT_FROM: float = 5.0
const SHORT_FIRST: float = 3.0
const SHORT_MOST: float = 8.0
## Seconds the wind-up's look may outlast it, frames apart from the use.
const SLACK: float = 0.3
## The rays: how many, their seconds, the share of it they run out in, and their white share.
const RAYS: int = 12
const RAY_LIFE: float = 0.4
const RAY_RUN: float = 0.25
const RAY_WHITE: float = 0.25
## Sparks from each enemy struck.
const SPARKS: int = 3
## Throws of rays a use may make: its own landing's and Second Dawn's.
const THROWS: int = 2


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"sun", event, ability.windup + SLACK)
	act.at = disc_at(event.source_id)
	var sun := Sun.new()
	sun.windup = ability.windup
	var turn: float = drawer.rng().randf() * TAU / RAYS
	for i: int in RAYS:
		var angle: float = turn + TAU * i / RAYS
		sun.ways.append(Vector2(cos(angle), sin(angle)))
	sun.thrown.resize(THROWS)
	sun.wide.resize(THROWS)
	sun.from.resize(THROWS * RAYS)
	sun.to.resize(THROWS * RAYS)
	sun.allies.resize(ClericLook.MOST)
	sun.allies_since.resize(ClericLook.MOST)
	drawer.keep(act, sun)


## The disc is held on to the last landing; one whose wind-up was not drawn begins it here.
func used(event: SimEvent, ability: AbilityDef) -> void:
	var own: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	if own == null:
		return
	var act: ClassDrawer.Act = drawer.find(&"sun", event.source_id)
	if act == null:
		started(event, ability)
		act = drawer.find(&"sun", event.source_id)
		var fresh: Sun = drawer.shape_of(act) as Sun if act != null else null
		if fresh != null:
			fresh.windup = 0.0
	var sun: Sun = drawer.shape_of(act) as Sun if act != null else null
	if sun == null:
		return
	sun.room = ClericDrawer.room_of(drawer.world())
	var last: int = DrawerEffects.last_landing(own, event.tick)
	var dawn: AbilityEffect = DrawerEffects.added_by(ability, &"second_dawn")
	if dawn != null:
		sun.dawn_tick = DrawerEffects.last_landing(dawn, event.tick)
		last = maxi(last, sun.dawn_tick)
	sun.noon = DrawerEffects.added_by(ability, &"high_noon") != null
	act.life = INF
	act.end_tick = last + PAST_LAST


## Each landing's tick throws the rays once; its enemies take sparks, its allies mended rings.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"blinding_rays" or augment == &"high_noon":
		Pulse.add(drawer, event, &"sun", augment, _glare)
	var act: ClassDrawer.Act = drawer.find(&"sun", event.source_id)
	var sun: Sun = drawer.shape_of(act) as Sun if act != null else null
	if sun == null or sun.room.is_empty():
		return
	var dawn: bool = augment == &"second_dawn" or augment == &"high_noon"
	if sun.thrown_tick != event.tick and sun.throws < THROWS:
		_throw(act, sun, dawn and sun.noon)
		sun.thrown_tick = event.tick
		var last: bool = sun.dawn_tick < 0 or dawn
		if last:
			sun.gone = act.age
			act.end_tick = -1
			act.life = act.age + maxf(RAY_LIFE, ClericLook.UP_LIFE)
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in drawer.reached_count():
		if effect.does == AbilityEffect.Does.HEAL and sun.allies_count < ClericLook.MOST:
			sun.allies[sun.allies_count] = drawer.reached(i)
			sun.allies_since[sun.allies_count] = act.age
			sun.allies_count += 1
		elif effect.does == AbilityEffect.Does.DAMAGE:
			var at: Vector2 = drawer.reached_at(i, true)  # where it stood: the rays may kill it
			for k: int in SPARKS:
				var velocity := Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-70.0, -10.0))
				var colour: Color = Color.WHITE if k == 0 else tone().hot
				drawer.spark(at, velocity, colour, rng.randf_range(0.25, 0.5), 220.0, 0.4)


func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MENDING:
		Pulse.add(drawer, event, &"sun", &"warm_light", _bless)
	elif event.status == AbilityEffect.Status.SHIELDED:
		Pulse.add(drawer, event, &"sun", &"rise", _bless)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var sun: Sun = drawer.shape_of(act) as Sun
	if sun != null and sun.gone < 0.0 and drawer.standing(act.source):
		act.at = disc_at(act.source)


## Rays already thrown and the rings play out; a disc still held ends with the fight.
func ending(act: ClassDrawer.Act) -> void:
	var sun: Sun = drawer.shape_of(act) as Sun
	if sun == null:
		return
	var done: float = 0.0
	for i: int in sun.throws:
		done = maxf(done, sun.thrown[i] + RAY_LIFE)
	for i: int in sun.allies_count:
		done = maxf(done, sun.allies_since[i] + ClericLook.UP_LIFE)
	if sun.gone < 0.0:
		sun.gone = act.age
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	var sun: Sun = drawer.shape_of(act) as Sun
	if sun == null:
		return
	if sun.gone < 0.0:
		_draw_disc(act, sun)
	for i: int in sun.throws:
		var since: float = act.age - sun.thrown[i]
		if since < 0.0 or since >= RAY_LIFE:
			continue
		for j: int in RAYS:
			var k: int = i * RAYS + j
			_draw_ray(sun.from[k], sun.to[k], since / RAY_LIFE, sun.wide[i] == 1, j)
			if since > RAY_LIFE * RAY_RUN and j % 2 == 0:
				var p := sun.to[k].move_toward(sun.from[k], 4.0)
				_star(p, 3.0 * (1.0 - since / RAY_LIFE))
	for i: int in sun.allies_count:
		ring_up(sun.allies[i], act.age - sun.allies_since[i])


## Where the disc is over the head of the Cleric [param id].
func disc_at(id: int) -> Vector2:
	var head: Vector2 = drawer.head_of(id)
	return Vector2(roundf(head.x), roundf(head.y - DISC_OVER))


## The radius of the ring closing in on the disc at [param act]'s age; 0 once the wind-up is over.
func closing_radius(act: ClassDrawer.Act) -> float:
	var sun: Sun = drawer.shape_of(act) as Sun
	if sun == null or sun.windup <= 0.0 or act.age >= sun.windup:
		return 0.0
	var share: float = act.age / sun.windup
	return lerpf(CLOSE_FROM, DISC_RING, share * share)


## Throws [constant RAYS] rays from the disc to where each leaves the room.
func _throw(act: ClassDrawer.Act, sun: Sun, wide: bool) -> void:
	var k: int = sun.throws
	sun.thrown[k] = act.age
	sun.wide[k] = 1 if wide else 0
	sun.throws += 1
	for j: int in RAYS:
		var way: Vector2 = sun.ways[j]
		sun.from[k * RAYS + j] = act.at + way * (DISC + 2.0)
		sun.to[k * RAYS + j] = ClericDrawer.ray_end(sun.room, act.at, way)


func _draw_disc(act: ClassDrawer.Act, sun: Sun) -> void:
	var x: int = roundi(act.at.x)
	var y: int = roundi(act.at.y)
	for dy: int in range(-DISC, DISC + 1):
		var half: int = roundi(sqrt(float(DISC * DISC - dy * dy)))
		drawer.px_rect(Rect2i(x - half, y + dy, half * 2 + 1, 1), tone().hot)
	drawer.px_rect(Rect2i(x, y, 1, 1), Color.WHITE)
	drawer.ring(act.at, Vector2(DISC_RING, DISC_RING), tone().dim)
	var closing: float = closing_radius(act)
	if closing > DISC_RING + 1.0:
		drawer.ring(act.at, Vector2(closing, closing), tone().colour)
	if act.age >= sun.windup:
		return
	var long: float = lerpf(SHORT_FIRST, SHORT_MOST, act.age / sun.windup)
	for i: int in sun.ways.size():
		var way: Vector2 = sun.ways[i]
		var wobble: float = sin(act.age * 20.0 + i) * 1.5
		var start: Vector2 = act.at + way * SHORT_FROM
		drawer.line(start, start + way * maxf(long + wobble, 1.0), tone().colour)


## Ray [param index] of a throw from [param from] to [param to], [param share] of its life old:
## running out, then eaten from the disc outward; with [param wide], white and two pixels thick.
func _draw_ray(from: Vector2, to: Vector2, share: float, wide: bool, index: int) -> void:
	var tip: Vector2 = from.lerp(to, DrawerMath.ease_out(minf(share / RAY_RUN, 1.0)))
	var tail: Vector2 = from.lerp(to, share * share)
	var colour: Color = tone().hot if index % 2 == 0 else tone().colour
	if wide or share < RAY_WHITE:
		colour = Color.WHITE
	drawer.line(tail, tip, colour)
	if wide:
		var level: bool = absf(to.x - from.x) >= absf(to.y - from.y)
		var side: Vector2 = Vector2.DOWN if level else Vector2.RIGHT
		drawer.line(tail + side, tip + side, colour)


func _glare(part: StringName, id: int, t: float) -> void:
	var at: Vector2 = drawer.middle_of(id)
	var flare: float = sin(PI * t)
	if part == &"high_noon":
		var p := at + Vector2.UP * 6
		drawer.ring(p, Vector2(11, 3) * flare, tone().colour)
		for side: int in [-1, 1]:
			_star(p + Vector2(side * flare * 11.0, 0), 3.0 * flare)
	else:
		for side: int in [-1, 1]:
			var p := at + Vector2(side * 3, -6.0 + t * 5.0)
			drawer.line(p, p + Vector2(side * 9 * flare, -1), tone().hot)
			drawer.line(p, p + Vector2(side * 5 * flare, 3), tone().colour)
