class_name MageRift
extends MageLook
## Eventide Rift ("rift"). At the use two dashed rings open round the target over
## [constant OPEN], one inside the other and turning opposite ways, the outer a little flattened,
## half the radius held across; rays fall into them; they hold until the ability's later landing
## (the burst), closing over the [constant CLOSING] before it. At the burst a cross of light snaps
## out from the middle, as wide as the radius, and thins over [constant CROSS_LIFE], with a halo
## opening over [constant HALO_LIFE] and sparks; then a dozen motes of star dust drift down. The
## target itself is not squeezed or moved.
##
## Wider Rift widens the rings and the cross with the radius and stands a third, dim ring outside
## the two. Collapse is a second, smaller cross at its landing. With Star Dust dust keeps drifting
## down across its radius for as long as its patch lasts, brighter at each of its landings
## ("dust"). Afterglow raises a small star over each ally it reaches ("glow"). Drawn In closes
## a pair of star clamps on each fighter it holds.
##
## The rings, and the dust's patch, wait on the fight; a cross begun, its halo and the stars over
## the allies play out.


## What one rift shows as it goes.
class Rift:
	extends RefCounted
	## Seconds from the use to the burst, and to Collapse (-1 for none held).
	var burst: float = 0.0
	var collapse: float = -1.0
	## Whether Wider Rift is held: a third ring.
	var wider: bool = false
	var bound := PackedVector2Array()
	## The rays' ways in, and where each is in its fall.
	var angles := PackedVector2Array()
	var phases := PackedFloat32Array()
	## Each cross's start (the act's age) and its size as a share of the radius.
	var cross_since := PackedFloat32Array()
	var cross_size := PackedFloat32Array()
	## The act's age at the burst (-1 before), and as the fight ended.
	var burst_at: float = -1.0
	var over: float = INF
	## Star Dust: the tick its patch's last landing is due on (-1 for none held), its radius.
	var dust_tick: int = -1
	var dust_reach: float = 0.0


## Star Dust's dust.
class Dust:
	extends RefCounted
	var shed: float = 0.0
	var flared: float = -INF


## The allies Afterglow reached.
class Glow:
	extends RefCounted
	var allies := PackedInt32Array()


const ID: StringName = &"eventide_rift"
## The rings: seconds to open and to close, the outer's radius as a share of the effect's, the
## shares of the outer the others are, how flat each is, and how fast each turns.
const OPEN: float = 0.4
const CLOSING: float = 0.15
const RING_SHARE: float = 0.5
const INNER: float = 0.6
const OUTSIDE: float = 1.45
const OUTER_FLAT: float = 0.8
const OUTSIDE_FLAT: float = 0.76
const OUTER_TURN: float = 1.5
const INNER_TURN: float = -2.2
const OUTSIDE_TURN: float = -0.8
## Rays: how many, seconds of each one's fall, how far out each starts (shares of the outer's
## radius), its fall's speed and its length.
const RAYS: int = 8
const RAY_LIFE: float = 0.26
const RAY_FROM: Vector2 = Vector2(1.5, 1.0)
const RAY_SPEED: float = 80.0
const RAY_LONG: float = 7.0
## The cross: its seconds, the share of it its upright arm goes up and down, the halo's seconds.
const CROSS_LIFE: float = 0.3
const CROSS_UP: float = 0.8
const CROSS_DOWN: float = 0.5
const HALO_LIFE: float = 0.5
## The share of the cross's life its arms have class-colour edges, and how far out they reach.
const CROSS_EDGED: float = 0.4
const CROSS_EDGE: float = 0.6
const COLLAPSE_SIZE: float = 0.6
const BURST_SPARKS: int = 14
## Star dust after the burst: how many motes, across and up from the middle (shares of the
## radius), their seconds (least, most).
const MOTES: int = 12
const MOTE_SPREAD: Vector2 = Vector2(0.7, 0.4)
const MOTE_SHORT: float = 0.7
const MOTE_LONG: float = 1.3
## Star Dust: motes a second across its radius, those at a landing, how long it lingers after.
const DUST_RATE: float = 10.0
const DUST_FLARE: int = 8
const DUST_AFTER: float = 0.6
## Afterglow: its seconds and how far its stars rise over a head.
const GLOW_LIFE: float = 0.9
const GLOW_RISE: float = 8.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.target_id):
		var part := drawer.begin(&"part", event, ability.windup)
		part.at = drawer.middle_of(part.target)
		part.reach = ability.effects[0].radius * World.TILE


func status(event: SimEvent) -> void:
	var act := drawer.find(&"rift", event.source_id)
	if (
		act != null
		and event.status == AbilityEffect.Status.STUNNED
		and drawer.standing(event.target_id)
	):
		var rift := drawer.shape_of(act) as Rift
		rift.bound.append(drawer.middle_of(event.target_id))


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var own: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	if own == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"rift", event, INF)
	act.at = drawer.middle_of(event.target_id)
	act.reach = own.radius * World.TILE
	var rift := Rift.new()
	rift.burst = own.delay
	rift.wider = own.radius > Content.ability(ID).effects[1].radius
	var last: int = event.tick + Combatant.seconds_to_ticks(own.delay)
	var collapse: AbilityEffect = DrawerEffects.added_by(ability, &"collapse")
	if collapse != null:
		rift.collapse = collapse.delay
		last = maxi(last, event.tick + Combatant.seconds_to_ticks(collapse.delay))
	var dust: AbilityEffect = DrawerEffects.added_by(ability, &"star_dust")
	if dust != null:
		rift.dust_tick = DrawerEffects.last_landing(dust, event.tick)
		rift.dust_reach = dust.radius * World.TILE
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in RAYS:
		var angle: float = TAU * (i + rng.randf_range(0.0, 0.8)) / RAYS
		rift.angles.append(Vector2(cos(angle), sin(angle)))
		rift.phases.append(RAY_LIFE * i / RAYS)
	act.end_tick = last + PAST_LAST
	drawer.keep(act, rift)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID, &"collapse":
			_cross(event, augment == &"collapse")
		&"star_dust":
			var dust: ClassDrawer.Act = drawer.find(&"dust", event.source_id)
			if dust == null:
				return
			dust.at.x = event.x * World.TILE
			var field := drawer.shape_of(dust) as Dust
			field.flared = dust.age
			_motes(dust.at + Vector2(0.0, -16.0), dust.reach, DUST_FLARE, true)
			if event.tick >= dust.end_tick - PAST_LAST:
				dust.end_tick = -1
				dust.life = dust.age + DUST_AFTER
		&"afterglow":
			var glow_act: ClassDrawer.Act = drawer.begin(&"glow", event, GLOW_LIFE)
			var glow := Glow.new()
			for i: int in drawer.reached_count():
				glow.allies.append(drawer.reached(i))
			drawer.keep(glow_act, glow)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var dust: Dust = drawer.shape_of(act) as Dust
	if act.look != &"dust" or dust == null:
		return
	dust.shed += delta
	var every: float = 1.0 / DUST_RATE
	while dust.shed >= every:
		dust.shed -= every
		_motes(act.at + Vector2(0.0, -20.0), act.reach, 1, false)


## A cross begun, its halo and the stars over the allies play out; the rings, and the dust's
## patch, end with the fight.
func ending(act: ClassDrawer.Act) -> void:
	var rift: Rift = drawer.shape_of(act) as Rift
	if act.look != &"rift" or rift == null:
		return
	var done: float = 0.0
	for since: float in rift.cross_since:
		done = maxf(done, since + HALO_LIFE)
	rift.over = act.age
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"part":
			var share := act.age / act.life
			var radius := act.reach * 0.6 * (1.0 - share)
			for side: float in [-1.0, 1.0]:
				var edge := act.at + Vector2(side * radius, 0)
				var extent := Vector2(share * 3, share * -13)
				drawer.line(edge - extent, edge + extent, tone().dim)
				drawer.star(edge + extent * side, 1, tone().colour)
		&"dust":
			var dust := drawer.shape_of(act) as Dust
			DrawerEffects.floor_wave(
				drawer, act.at.x, act.age - dust.flared, 0.4, act.reach, tone()
			)
			for i: int in 7:
				var at := act.at + Vector2((i - 3) * act.reach / 3.0, -2.0)
				var rise := 2.0 + sin(act.age * 3.0 + i * 2.5) * 2.0
				if act.age - dust.flared < 0.4:
					rise += 6.0 * sin((act.age - dust.flared) * PI / 0.4)
				drawer.line(at, at + Vector2.UP * rise, tone().dim)
				drawer.px(at + Vector2.UP * rise, tone().colour)
		&"rift":
			_draw_rift(act)
		&"glow":
			_draw_glow(act)


## The outer ring's radius across at [param age] of [param act]: opening, held, closing just
## before the burst; 0 once it has burst or the fight is over.
func ring_radius(act: ClassDrawer.Act, age: float) -> float:
	var rift: Rift = drawer.shape_of(act) as Rift
	if rift == null or rift.burst_at >= 0.0 or age >= rift.over or age >= rift.burst:
		return 0.0
	var opening: float = DrawerMath.ease_out(age / OPEN)
	var closing: float = clampf((age - (rift.burst - CLOSING)) / CLOSING, 0.0, 1.0)
	return act.reach * RING_SHARE * opening * (1.0 - closing * closing)


func _cross(event: SimEvent, collapse: bool) -> void:
	var act: ClassDrawer.Act = drawer.find(&"rift", event.source_id)
	var rift: Rift = drawer.shape_of(act) as Rift if act != null else null
	if rift == null:
		return
	rift.cross_since.append(act.age)
	rift.cross_size.append(COLLAPSE_SIZE if collapse else 1.0)
	act.reach = maxf(act.reach, event.radius * World.TILE)
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in BURST_SPARKS if not collapse else BURST_SPARKS / 2:
		var velocity := Vector2(rng.randf_range(-80.0, 80.0), rng.randf_range(-90.0, 20.0))
		var colour: Color = tone().hot if i % 2 == 0 else tone().colour
		drawer.spark(act.at, velocity, colour, rng.randf_range(0.3, 0.7), 200.0, 0.4)
	if not collapse:
		rift.burst_at = act.age
		_motes(act.at, act.reach, MOTES, false)
		_star_dust(event, act, rift)
	var waiting: bool = rift.collapse > 0.0 and not collapse and rift.cross_since.size() < 2
	if not waiting:
		act.end_tick = -1
		act.life = act.age + HALO_LIFE


## Star Dust's patch, from the burst on, if it is held.
func _star_dust(event: SimEvent, rift_act: ClassDrawer.Act, rift: Rift) -> void:
	if rift.dust_tick < 0:
		return
	var dust: ClassDrawer.Act = drawer.begin(&"dust", event, INF)
	dust.at = Vector2(rift_act.at.x, drawer.floor_row())
	dust.reach = rift.dust_reach
	dust.end_tick = rift.dust_tick + PAST_LAST
	drawer.keep(dust, Dust.new())


## [param count] motes of star dust about [param at], across [param reach], drifting down;
## [param bright] ones hot and white.
func _motes(at: Vector2, reach: float, count: int, bright: bool) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var spot := (
			at
			+ Vector2(
				rng.randf_range(-1.0, 1.0) * reach * MOTE_SPREAD.x,
				rng.randf_range(-1.0, 1.0) * reach * MOTE_SPREAD.y
			)
		)
		var velocity := Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(8.0, 20.0))
		var colour: Color = tone().colour if rng.randi() % 5 < 3 else tone().hot
		if bright:
			colour = Color.WHITE if i % 2 == 0 else tone().hot
		drawer.spark(spot, velocity, colour, rng.randf_range(MOTE_SHORT, MOTE_LONG))


func _draw_rift(act: ClassDrawer.Act) -> void:
	var rift: Rift = drawer.shape_of(act) as Rift
	if rift == null:
		return
	var radius: float = ring_radius(act, act.age)
	if (
		rift.collapse > 0.0
		and rift.burst_at >= 0.0
		and rift.cross_since.size() == 1
		and act.age < rift.over
	):
		var share := clampf((act.age - rift.burst_at) / (rift.collapse - rift.burst), 0, 1)
		for i: int in 6:
			var ray := Vector2.RIGHT.rotated(TAU * i / 6.0 - share) * act.reach
			drawer.line(
				act.at + ray * (1.0 - share), act.at + ray * (1.0 - share * 0.7), tone().colour
			)
	if radius >= 1.0:
		var age: float = act.age
		var outer := Vector2(radius, radius * OUTER_FLAT)
		var inner: Vector2 = outer * INNER
		var turned: Vector3 = DrawerCanvas.dashes(outer, 6, 2, age * OUTER_TURN)
		drawer.ring(act.at, outer, tone().colour, turned)
		turned = DrawerCanvas.dashes(inner, 4, 2, age * INNER_TURN)
		drawer.ring(act.at, inner, tone().hot, turned)
		if rift.wider:
			var outside := Vector2(radius * OUTSIDE, radius * OUTSIDE * OUTSIDE_FLAT)
			turned = DrawerCanvas.dashes(outside, 3, 3, age * OUTSIDE_TURN)
			drawer.ring(act.at, outside, tone().dim, turned)
		_draw_rays(act, rift, radius)
		for at: Vector2 in rift.bound:
			var span := 11.0 - 5.0 * DrawerMath.ease_out(age / OPEN)
			for side: float in [-1.0, 1.0]:
				var tip := at + Vector2(side * span, 0)
				drawer.line(tip, tip + Vector2(side * 4, -6), tone().colour)
				drawer.line(tip, tip + Vector2(side * 4, 6), tone().colour)
				drawer.star(tip, 1, tone().hot)
	for i: int in rift.cross_since.size():
		_draw_cross(act, act.age - rift.cross_since[i], rift.cross_size[i])


## Rays falling in from outside the rings.
func _draw_rays(act: ClassDrawer.Act, rift: Rift, radius: float) -> void:
	for i: int in rift.angles.size():
		var u: float = fposmod(act.age + rift.phases[i], RAY_LIFE) / RAY_LIFE
		var way: Vector2 = rift.angles[i]
		var out := Vector2(way.x * radius * RAY_FROM.x, way.y * radius * RAY_FROM.y)
		var start: Vector2 = act.at + out - way * RAY_SPEED * RAY_LIFE * u * 0.5
		var long: float = RAY_LONG * (1.0 - u)
		if long < 1.0:
			continue
		drawer.line(start, start - way * long, tone().colour if i % 2 == 0 else tone().hot)


## A cross [param since] seconds old, [param size] of the radius: one-pixel white arms snapping
## out, edged in the class colour near the middle at first; a dim dashed halo opening round it.
func _draw_cross(act: ClassDrawer.Act, since: float, size: float) -> void:
	if since < 0.0:
		return
	var x: int = roundi(act.at.x)
	var y: int = roundi(act.at.y)
	if since < CROSS_LIFE:
		var u: float = since / CROSS_LIFE
		var long: int = roundi(act.reach * size * DrawerMath.ease_out(u))
		var up: int = roundi(long * CROSS_UP)
		var low: int = mini(y + roundi(long * CROSS_DOWN), roundi(drawer.floor_row()) - 1)
		if long > 0:
			if u < CROSS_EDGED:
				var side: int = roundi(long * CROSS_EDGE)
				var rise: int = roundi(up * CROSS_EDGE)
				drawer.px_rect(Rect2i(x - side, y - 1, side * 2 + 1, 3), tone().colour)
				drawer.px_rect(Rect2i(x - 1, y - rise, 3, rise + 1), tone().colour)
			drawer.px_rect(Rect2i(x - long, y, long * 2 + 1, 1), Color.WHITE)
			drawer.px_rect(Rect2i(x, y - up, 1, maxi(low - y + up + 1, 1)), Color.WHITE)
	if since < HALO_LIFE:
		var h: float = since / HALO_LIFE
		var radius: float = 6.0 + act.reach * size * DrawerMath.ease_out(h)
		var halo := Vector2(radius, radius * 0.8)
		drawer.ring(act.at, halo, tone().dim, DrawerCanvas.dashes(halo, 2, 2))


## Afterglow: a small star rising over each ally it reached that still stands.
func _draw_glow(act: ClassDrawer.Act) -> void:
	var glow: Glow = drawer.shape_of(act) as Glow
	if glow == null:
		return
	var share: float = act.age / act.life
	var colour: Color = Color.WHITE if share < 0.3 else tone().colour
	for id: int in glow.allies:
		if not drawer.standing(id):
			continue
		var rising := glow_over(id, share)
		for side: float in [-1.0, 1.0]:
			var wing := rising + Vector2(6 * side, -3 + 5 * share)
			drawer.line(wing, rising + Vector2(0, 2), tone().colour)
			drawer.line(wing + Vector2.DOWN * 3, rising + Vector2(0, 4), tone().dim)
		drawer.star(rising, 1, colour)


## Where the afterglow's star over ally [param id] is, [param share] of its life in: rising from
## just over its head, hat and all.
func glow_over(id: int, share: float) -> Vector2:
	return drawer.head_of(id) - Vector2(0.0, roundf(2.0 + GLOW_RISE * share))
