class_name RogueKnives
extends RogueLook
## Fan of Knives. At the use five knives fly from the Rogue's hand in a spread, each a short hot
## streak ("fan"): three end in the target and stay in it, short dim hilts with a hot edge, for
## [constant STUCK] (going with it if it dies), the class colour then dim; each leaves the line it
## flew along in the air for [constant TRACE], eaten from the hand, and a white nick as it goes in;
## two stick in the floor short of it and stay [constant FLOOR_STAY] ("floor"). Each other fighter
## the ability strikes takes a knife too.
##
## More Knives lands as a second fan. With Knives in the Floor the knives in the floor stay for as
## long as its patch lasts and flash hot at each of its landings, a short cut rising from each.
##
## The knives in the floor wait on the fight; those in the air and in fighters play out.


## The knives of one fan or more, in the air and in fighters.
class Fan:
	extends RefCounted
	## Each knife's start and end: its user's hand and where it ends against its target's feet.
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	## The act's age as each set off.
	var since := PackedFloat32Array()
	## The fighter each ends in.
	var into := PackedInt32Array()
	## The fighters given a knife of their own, the target apart.
	var struck := PackedInt32Array()
	var reverse: bool = false
	var barbed := PackedInt32Array()
	var pinned := PackedInt32Array()
	var stunned := PackedInt32Array()


## The knives in the floor.
class Floor:
	extends RefCounted
	## Each knife's place on the floor (x), and the act's age as it lands.
	var x := PackedFloat32Array()
	var lands := PackedFloat32Array()
	## The act's age at the patch's last landing.
	var flared: float = -INF


const ID: StringName = &"fan_of_knives"
## Seconds a knife takes to fly, and between one setting off and the next.
const FLIGHT: float = 0.16
const APART: float = 0.04
## Which of the five end in the floor (the others in the target), in the order they set off.
const IN_FLOOR: Array[bool] = [false, true, false, true, false]
## Where the three in the target end, against its middle, toward the thrower: up and down.
const IN_TARGET: Array[float] = [-4.0, 0.0, 4.0]
## Pixels short of the target the two in the floor stick, at most, and as a share of the way.
const SHORT_OF: Array[float] = [24.0, 14.0]
const SHORT_SHARE: Array[float] = [0.6, 0.35]
## Seconds a knife stays in a fighter, and in the floor, and those it blinks out over.
const STUCK: float = 1.5
const FLOOR_STAY: float = 2.0
const GOING: float = 0.3
## A streak's length behind its tip, its hot part, its white tip.
const TAIL: float = 9.0
const BODY: float = 4.0
const TIP: float = 1.5
## The line a knife leaves in the air, from its setting off: its seconds, the points it is drawn
## through; the nick as one goes in: its seconds and half length; the seconds a hilt is bright.
const TRACE: float = 0.42
const TRACE_POINTS: int = 7
const NICK: float = 0.12
const NICK_HALF: float = 5.0
const HILT_BRIGHT: float = 0.2
## A hilt's length out of a fighter; a knife in the floor's length.
const HILT: float = 4.0
const FLOOR_KNIFE: float = 6.0
## Knives in the Floor: a landing's seconds hot, and its cut's rise.
const FLARE: float = 0.25
const RISE: float = 8.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var fan: ClassDrawer.Act = drawer.begin(&"fan", event, 0.0)
	var knives := Fan.new()
	drawer.keep(fan, knives)
	var floor_act: ClassDrawer.Act = drawer.begin(&"floor", event, 0.0)
	floor_act.at = Vector2(floor_act.at.x, drawer.floor_row())
	drawer.keep(floor_act, Floor.new())
	_throw(fan, floor_act)
	var patch: AbilityEffect = RogueLook.added_unchanged(ability, &"knives_in_the_floor")
	if patch != null:
		floor_act.reach = patch.radius * World.TILE
		floor_act.end_tick = DrawerEffects.last_landing(patch, event.tick) + PAST_LAST


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"more_knives":
			var first: ClassDrawer.Act = drawer.find(&"fan", event.source_id)
			var floor_act: ClassDrawer.Act = drawer.find(&"floor", event.source_id)
			if first == null or floor_act == null or not drawer.standing(first.target):
				return
			var fan: ClassDrawer.Act = drawer.begin(&"fan", event, 0.0)
			fan.target = first.target
			fan.from = first.from
			fan.facing = first.facing
			fan.at = first.at
			var second := Fan.new()
			second.reverse = true
			drawer.keep(fan, second)
			_throw(fan, floor_act)
		&"knives_in_the_floor":
			var floor_act: ClassDrawer.Act = drawer.find(&"floor", event.source_id)
			var stuck: Floor = drawer.shape_of(floor_act) as Floor if floor_act != null else null
			if stuck != null:
				stuck.flared = floor_act.age


## Another fighter struck takes a knife of its own.
func struck(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT or not drawer.standing(event.target_id):
		return
	var fan: ClassDrawer.Act = drawer.find(&"fan", event.source_id)
	var knives: Fan = drawer.shape_of(fan) as Fan if fan != null else null
	if knives == null or event.target_id == fan.target or knives.struck.has(event.target_id):
		return
	knives.struck.append(event.target_id)
	var sprite: CharacterSprite = drawer.world().character(event.target_id)
	var end: Vector2 = drawer.middle_of(event.target_id) - sprite.position
	_knife(fan, knives, event.target_id, end + Vector2(-fan.facing * 3.0, 0.0), fan.age)


## Knives in the floor that wait on the fight end with it.
func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"floor":
		act.end_tick = 0


## One fan owns every knife and its pin, including the ones in bystanders.
func status(event: SimEvent) -> void:
	var fan: ClassDrawer.Act = drawer.find(&"fan", event.source_id)
	var knives: Fan = drawer.shape_of(fan) as Fan if fan != null else null
	if knives == null:
		return
	match event.status:
		AbilityEffect.Status.BLEEDING:
			knives.barbed.append(event.target_id)
		AbilityEffect.Status.SLOWED:
			knives.pinned.append(event.target_id)
		AbilityEffect.Status.STUNNED:
			knives.stunned.append(event.target_id)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"fan":
			_draw_fan(act)
		&"floor":
			_draw_floor(act)


## Five knives from the user's hand now: three into [param fan]'s target, two into the floor
## short of it ([param floor_act]).
func _throw(fan: ClassDrawer.Act, floor_act: ClassDrawer.Act) -> void:
	var knives: Fan = drawer.shape_of(fan) as Fan
	var stuck: Floor = drawer.shape_of(floor_act) as Floor
	var target: CharacterSprite = drawer.world().character(fan.target)
	if knives == null or stuck == null or target == null:
		return
	var middle: Vector2 = drawer.middle_of(fan.target) - target.position
	var way: float = absf(target.position.x - fan.from.x)
	var high: int = 0
	var low: int = 0
	for i: int in IN_FLOOR.size():
		var since: float = fan.age + APART * i
		if not IN_FLOOR[i]:
			var end := (
				middle + Vector2(-fan.facing * 3.0, IN_TARGET[high] * (-1 if knives.reverse else 1))
			)
			_knife(fan, knives, fan.target, end, since)
			high += 1
			continue
		var short: float = minf(SHORT_OF[low], way * SHORT_SHARE[low])
		var x: float = roundf(target.position.x - fan.facing * short)
		if knives.reverse:
			x += fan.facing * 6
		knives.from.append(RogueDrawer.hand(fan.from, fan.facing))
		knives.to.append(Vector2(x, drawer.floor_row() - 1.0))
		knives.since.append(since)
		knives.into.append(-1)
		stuck.x.append(x)
		stuck.lands.append(floor_act.age + APART * i + FLIGHT)
		floor_act.life = maxf(floor_act.life, floor_act.age + APART * i + FLIGHT + FLOOR_STAY)
		low += 1


## A knife from the user's hand at [param since] into fighter [param into], ending [param end]
## from its feet.
func _knife(fan: ClassDrawer.Act, knives: Fan, into: int, end: Vector2, since: float) -> void:
	knives.from.append(RogueDrawer.hand(fan.from, fan.facing))
	knives.to.append(end)
	knives.since.append(since)
	knives.into.append(into)
	fan.life = maxf(fan.life, since + FLIGHT + STUCK)


## The knives in the air as short streaks, and those in fighters as dim hilts with a hot edge.
func _draw_fan(act: ClassDrawer.Act) -> void:
	var knives: Fan = drawer.shape_of(act) as Fan
	if knives == null:
		return
	_draw_pins(act, knives)
	for i: int in knives.from.size():
		var t: float = act.age - knives.since[i]
		var end: Vector2 = _end_of(knives, i)
		if t >= 0.0 and t < TRACE and end != Vector2.INF:
			_draw_trace(knives.from[i], end, t, _lift_of(knives, i))
	for i: int in knives.from.size():
		var t: float = act.age - knives.since[i]
		var end: Vector2 = _end_of(knives, i)
		if t < 0.0 or end == Vector2.INF:
			continue
		var into: int = knives.into[i]
		if t < FLIGHT:
			_draw_streak(knives.from[i], end, t / FLIGHT, _lift_of(knives, i))
		elif into >= 0 and t < FLIGHT + STUCK:
			if t > FLIGHT + STUCK - GOING and DrawerMath.blinked(t):
				continue
			var away: float = signf(knives.from[i].x - end.x)
			var hilt: Color = tone().colour if t < FLIGHT + HILT_BRIGHT else tone().dim
			drawer.px_line(end + Vector2(away, -1.0), end + Vector2(away * HILT, -2.0), hilt)
			if t < FLIGHT + NICK:
				var nick := Vector2(-away * 2.0, NICK_HALF) * (1.0 - (t - FLIGHT) / NICK * 0.5)
				drawer.px_line(end - nick, end + nick, Color.WHITE)
			drawer.px(end, tone().hot)


## Where knife [param i] goes in: in its fighter as it stands now, INF once that one has fallen.
func _end_of(knives: Fan, i: int) -> Vector2:
	if knives.into[i] < 0:
		return knives.to[i]
	var sprite: CharacterSprite = drawer.world().character(knives.into[i])
	if sprite == null or sprite.is_dead():
		return Vector2.INF
	return knives.to[i] + sprite.position


## How far knife [param i]'s way bows up.
static func _lift_of(knives: Fan, i: int) -> float:
	var lift: float = (12.0 - i * 3) if i < 5 else 8.0
	return 15.0 - lift if knives.reverse else lift


## The line behind a knife [param t] seconds after it set off from [param from] to [param to]:
## there as far as the knife has flown, eaten from the hand, the class colour near the knife.
func _draw_trace(from: Vector2, to: Vector2, t: float, lift: float) -> void:
	var front: float = minf(t / FLIGHT, 1.0)
	var tail: float = clampf((t - 0.08) / (TRACE - 0.08), 0.0, 1.0)
	if tail >= front:
		return
	var previous: Vector2 = _way(from, to, tail, lift)
	for i: int in range(1, TRACE_POINTS + 1):
		var next: Vector2 = _way(from, to, lerpf(tail, front, float(i) / TRACE_POINTS), lift)
		var near: bool = i > TRACE_POINTS / 2
		drawer.px_line(previous, next, tone().colour if near else tone().dim)
		previous = next


## Where a knife is [param t] of its way (as the eye has it, eased) along its bow.
static func _way(from: Vector2, to: Vector2, t: float, lift: float) -> Vector2:
	return from.lerp(to, t) - Vector2(0, 4 * lift * t * (1 - t))


## A knife [param share] of its way from [param from] to [param to]: a short streak, dim behind,
## the class colour, a white tip.
func _draw_streak(from: Vector2, to: Vector2, share: float, lift: float) -> void:
	var t: float = share * (1.5 - share * 0.5)
	var tip: Vector2 = _way(from, to, t, lift)
	var back: Vector2 = (from - to + Vector2(0, 4 * lift * (1 - 2 * t))).normalized()
	var hilt: Vector2 = tip + back * BODY
	drawer.px_line(hilt - back.orthogonal() * 2, hilt + back.orthogonal() * 2, tone().colour)
	drawer.px_line(tip + back * TAIL, tip + back * BODY, tone().dim)
	drawer.px_line(tip + back * BODY, tip + back * TIP, tone().hot)
	drawer.px_line(tip + back * TIP, tip, Color.WHITE)


## The knives in the floor, slanting, a hot edge where they enter; hot at a landing of the patch,
## a short cut rising from each.
func _draw_floor(act: ClassDrawer.Act) -> void:
	var stuck: Floor = drawer.shape_of(act) as Floor
	if stuck == null:
		return
	var y: float = roundf(act.at.y) - 1.0
	var flare: float = act.age - stuck.flared
	var going: bool = act.end_tick < 0 and act.life - act.age < GOING
	if going and DrawerMath.blinked(act.age):
		return
	var f: float = act.facing
	if flare < FLARE:
		var t: float = flare / FLARE
		for side: int in [-1, 1]:
			var toe := act.at + Vector2(side * act.reach * t, -1)
			drawer.px_line(toe, toe + Vector2(-side * 6, -sin(t * PI) * 11), tone().hot)
	for i: int in stuck.x.size():
		if act.age < stuck.lands[i]:
			continue
		var x: float = stuck.x[i]
		var top := Vector2(x - f * 3.0, y - FLOOR_KNIFE)
		if flare < FLARE:
			var hot: Color = Color.WHITE if flare < FLARE * 0.3 else tone().hot
			drawer.px_line(top, Vector2(x, y), hot)
			var rise: float = RISE * flare / FLARE
			drawer.px_line(Vector2(x, y - 2.0 - rise), Vector2(x, y - 5.0 - rise), tone().hot)
			continue
		drawer.px_line(top, Vector2(x - f, y - 2.0), tone().dim)
		drawer.px(Vector2(x, y - 1.0), tone().hot)
		drawer.px(Vector2(x, y), tone().colour)


func _draw_pins(act: ClassDrawer.Act, knives: Fan) -> void:
	if act.age < FLIGHT or act.age >= 1.1:
		return
	var t: float = minf(1.0, (act.age - FLIGHT) / 0.3)
	for id: int in knives.barbed:
		if drawer.standing(id):
			var wound: Vector2 = drawer.middle_of(id) - Vector2(3 * act.facing, 0)
			for side: int in [-1, 1]:
				var at := wound + Vector2(0, side * 4)
				var barb := at + Vector2(-6 * act.facing, 3 * side * t)
				drawer.px_line(at, barb, tone().colour)
				drawer.px_line(barb, barb + Vector2(0, t * 5), tone().colour)
				drawer.px(barb, tone().hot)
	for id: int in knives.pinned:
		if drawer.standing(id):
			var sprite: CharacterSprite = drawer.world().character(id)
			var foot: Vector2 = sprite.position - Vector2(0, SpriteBounds.hover(sprite))
			for side: int in [-1, 1]:
				var anchor := foot + Vector2(side * 8, -1)
				drawer.px_line(anchor, foot - Vector2(0, 5), tone().dim)
				var blade := anchor + Vector2(0, -7 * (1 - t))
				drawer.px_line(blade, blade + Vector2(-side * 3, -7), tone().colour)
				drawer.px(blade, tone().hot)
	for id: int in knives.stunned:
		if drawer.standing(id):
			var head: Vector2 = drawer.middle_of(id) - Vector2(0, 5)
			for side: int in [-1, 1]:
				var tip := head + Vector2(side * (13 - 6 * t), 0)
				drawer.px_line(tip, tip + Vector2(4 * side, -3), tone().hot)
				drawer.px_line(tip, tip + Vector2(4 * side, 3), tone().colour)
