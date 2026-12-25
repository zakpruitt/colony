class_name RangerVolley
extends RangerLook
## Skyward Volley. At the use streaks go up from the bow into the dark ("up"), and marks blink on
## the floor across the radius held where the arrows will come down, two a landing, for every
## landing its flights will make, Second Flight's too ("marks"). At each landing that landing's two
## arrows come down as steep streaks onto their marks and stay stuck in the floor ("arrows"),
## short shafts, the class colour then dim, with a hot nock, for [constant STUCK]; a white line
## stands where each goes in, and sparks and a leaf at each as it lands.
##
## Last Arrow lands as one arrow twice as thick with a ring of the class colour opening where it
## lands ("last"). With Barbed Heads or Pinned Down the shafts stay for as long as the bleeding or
## slowing they lay across their patch lasts, their nocks flaring white at each landing.
##
## The marks and the arrows of one use share one [RangerVolley.Rain]; both acts begin at the use.
## The marks wait on the fight; the arrows wait on it only for a patch, and an arrow still coming
## down as the fight ends finishes its fall.


## Where one use's arrows come down, and when each did.
class Rain:
	extends RefCounted
	## Each arrow's place on the floor, two a landing, in the order the landings come.
	var spots := PackedFloat32Array()
	## The arrows act's age as each arrow landed; -1 while it is still to come.
	var landed := PackedFloat32Array()
	## How many landings have come.
	var heard: int = 0
	var barbed := PackedVector2Array()
	var pinned := PackedVector2Array()
	var status_at: float = -INF
	var second_at: int = -1
	## The arrows act's age at the last landing, when the shafts are a patch's.
	var flared: float = -INF


const ID: StringName = &"skyward_volley"
## The streaks up: how many, how far up they go and out, their seconds.
const UP_LINES: int = 3
const UP_RISE: float = 110.0
const UP_OUT: float = 24.0
const UP_LIFE: float = 0.3
## A landing's two arrows land on these of six spots spread evenly across the radius, landing by
## landing, so the first landings spread wide.
const SLOTS: Array[int] = [1, 4, 2, 5, 0, 3]
## The most a mark strays from its spot, as a share of the radius.
const STRAY: float = 0.05
## An arrow coming down: its seconds, how far above the floor and back toward the shooter it
## starts; then its seconds stuck, and those it blinks out over.
const FALL: float = 0.18
const FALL_FROM: float = 66.0
const FALL_SLANT: float = 10.0
const STUCK: float = 2.0
const GOING: float = 0.3
## The streak behind an arrow coming down, in pixels; the line where one goes in: its seconds and
## height; the seconds a stuck shaft is bright.
const TRAIL: float = 30.0
const STRIKE: float = 0.14
const STRIKE_TALL: float = 13.0
const SHAFT_BRIGHT: float = 0.4
## Seconds an arrow that lands after the fight's end stays, stuck.
const LANDED: float = 0.05
## Sparks as an arrow lands; the Last Arrow's.
const LANDING_SPARKS: int = 3
const LAST_SPARKS: int = 10
## The ring under the Last Arrow: its seconds, widest reach and depth as a share of it.
const RING_LIFE: float = 0.4
const RING_REACH: float = 18.0
const RING_DEEP: float = 0.4
## Seconds the nocks flare at a landing.
const NOCK_FLARE: float = 0.25
## Seconds a landing's leaf drifts.
const LEAF_DRIFT: float = 1.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.source_id):
		var fan := drawer.begin(&"fan", event, ability.windup)
		fan.from = RangerDrawer.bow(fan)
		fan.reach = ability.effects[0].radius


func used(event: SimEvent, ability: AbilityDef) -> void:
	var up: ClassDrawer.Act = drawer.begin(&"up", event, UP_LIFE)
	up.from = RangerDrawer.bow(up)
	var centre: float = up.at.x
	var marks: ClassDrawer.Act = drawer.begin(&"marks", event, INF)
	var arrows: ClassDrawer.Act = drawer.begin(&"arrows", event, 0.0)
	var rain := Rain.new()
	var last: int = event.tick
	for effect: AbilityEffect in ability.effects:
		if not _is_flight(effect):
			continue
		var radius: float = maxf(effect.radius, 0.5) * World.TILE
		if not rain.spots.is_empty():
			rain.second_at = rain.spots.size()
		for i: int in maxi(effect.repeats, 1) * 2:
			rain.spots.append(_spot(centre, radius, i))
			rain.landed.append(-1.0)
		marks.reach = maxf(marks.reach, radius)
		last = maxi(last, DrawerEffects.last_landing(effect, event.tick))
	marks.at = Vector2(centre, drawer.floor_row())
	marks.end_tick = last + RangerLook.PAST_LAST
	arrows.at = marks.at
	arrows.life = float(last - event.tick) / Simulation.TICKS_PER_SECOND + FALL + STUCK
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.GROUND and effect.does == AbilityEffect.Does.STATUS:
			var bleeds: int = event.tick + Combatant.seconds_to_ticks(effect.delay + effect.seconds)
			arrows.end_tick = maxi(arrows.end_tick, bleeds)
	drawer.keep(marks, rain)
	drawer.keep(arrows, rain)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"last_arrow":
		var last: ClassDrawer.Act = drawer.begin(&"last", event, FALL + STUCK)
		last.from = last.at
		last.reach = event.radius * World.TILE
		return
	var arrows: ClassDrawer.Act = drawer.find(&"arrows", event.source_id)
	var rain: Rain = drawer.shape_of(arrows) as Rain if arrows != null else null
	if rain == null:
		return
	if arrows.end_tick >= 0:
		rain.flared = arrows.age
	if augment == &"barbed_heads" or augment == &"pinned_down":
		rain.status_at = arrows.age
		for i: int in drawer.reached_count():
			if augment == &"barbed_heads":
				rain.barbed.append(
					drawer.reached_at(i) - Vector2(0, drawer.height_of(drawer.reached(i)) * 0.45)
				)
			else:
				rain.pinned.append(drawer.reached_at(i))
	if augment == &"second_flight" and rain.second_at >= 0:
		rain.heard = maxi(rain.heard, rain.second_at >> 1)
	var first: int = rain.heard * 2
	if not _is_flight(effect) or first + 1 >= rain.spots.size():
		return
	rain.landed[first] = arrows.age
	rain.landed[first + 1] = arrows.age
	rain.heard += 1
	arrows.life = maxf(arrows.life, arrows.age + FALL + STUCK)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look == &"last":
		if act.age >= FALL and act.age - delta < FALL:
			drawer.burst(act.at - Vector2(0.0, 2.0), LAST_SPARKS, act.facing, tone())
		return
	if act.look != &"arrows":
		return
	var rain: Rain = drawer.shape_of(act) as Rain
	if rain == null:
		return
	for i: int in rain.spots.size():
		var since: float = act.age - rain.landed[i]
		if rain.landed[i] >= 0.0 and since >= FALL and since - delta < FALL:
			drawer.burst(Vector2(rain.spots[i], act.at.y - 2.0), LANDING_SPARKS, act.facing, tone())


func ending(act: ClassDrawer.Act) -> void:
	var rain: Rain = drawer.shape_of(act) as Rain
	if act.look != &"arrows" or rain == null:
		return
	var falling: float = -1.0
	for i: int in rain.spots.size():
		var since: float = act.age - rain.landed[i]
		if rain.landed[i] >= 0.0 and since < FALL:
			falling = maxf(falling, FALL - since)
	if falling >= 0.0:
		act.end_tick = -1
		act.life = act.age + falling + LANDED


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"fan":
			var draw_back := act.age / act.life
			for i: int in 3:
				var aim := Vector2.UP.rotated(
					act.facing * (0.38 + (i - 1) * act.reach * draw_back * 0.09)
				)
				var tip := act.from + aim * (7.0 + 9.0 * draw_back)
				drawer.px_line(act.from, tip, tone().colour)
				drawer.px(tip, tone().hot)
		&"up":
			_draw_up(act)
		&"marks":
			var rain: Rain = drawer.shape_of(act) as Rain
			if rain != null and int(act.age * 10.0) % 2 == 0:
				for i: int in rain.spots.size():
					if rain.landed[i] < 0.0:
						_draw_mark(rain.spots[i])
		&"arrows":
			_draw_arrows(act)
		&"last":
			if act.age <= act.life - GOING or not DrawerMath.blinked(act.age):
				_draw_arrow(act, act.at.x, act.age, 2, false)
			if act.age >= FALL and act.age < FALL + RING_LIFE:
				var reach: float = lerpf(
					2.0, maxf(RING_REACH, act.reach), (act.age - FALL) / RING_LIFE
				)
				var centre := Vector2(act.at.x, act.at.y - 1.0)
				drawer.px_ring(centre, Vector2(reach, reach * RING_DEEP), tone().colour)


## True for an effect that rains arrows: the volley's own, and Second Flight's.
static func _is_flight(effect: AbilityEffect) -> bool:
	return (
		effect.lands == AbilityEffect.Lands.GROUND
		and effect.does == AbilityEffect.Does.DAMAGE
		and effect.repeats > 1
	)


## The place of mark [param index] of a flight about [param centre] across [param radius].
func _spot(centre: float, radius: float, index: int) -> float:
	var slot: int = SLOTS[index % SLOTS.size()]
	var even: float = (slot + 0.5) / SLOTS.size() * 2.0 - 1.0
	var stray: float = drawer.rng().randf_range(-STRAY, STRAY)
	return roundf(centre + (even + stray) * radius)


## The streaks going up from the bow into the dark, each eaten from its tail.
func _draw_up(act: ClassDrawer.Act) -> void:
	for i: int in UP_LINES:
		var life: float = act.life * (0.6 + 0.4 * i / maxf(UP_LINES - 1, 1))
		if act.age >= life:
			continue
		var top: Vector2 = act.from + Vector2(act.facing * UP_OUT * (1.0 + i * 0.5), -UP_RISE)
		var head: float = clampf(act.age / (life * 0.3), 0.0, 1.0)
		var tail: float = clampf((act.age - life * 0.3) / (life * 0.7), 0.0, 1.0)
		var colour: Color = Color.WHITE if act.age < life * 0.3 else tone().colour
		if i == 0 and act.age >= life * 0.3:
			colour = tone().hot
		drawer.px_line(act.from.lerp(top, tail), act.from.lerp(top, head), colour)


## A mark on the floor at [param x]: where an arrow will come down.
func _draw_mark(x: float) -> void:
	var y: int = roundi(drawer.floor_row()) - 1
	drawer.px_rect(Rect2i(roundi(x) - 3, y, 7, 1), tone().dim)
	drawer.px_rect(Rect2i(roundi(x) - 1, y, 3, 1), tone().colour)
	drawer.px_rect(Rect2i(roundi(x) - 3, y - 1, 1, 1), tone().colour)
	drawer.px_rect(Rect2i(roundi(x) + 3, y - 1, 1, 1), tone().colour)


## The arrows that have landed, each coming down, then stuck; those of a patch stay and flare.
func _draw_arrows(act: ClassDrawer.Act) -> void:
	var rain: Rain = drawer.shape_of(act) as Rain
	if rain == null:
		return
	var patch: bool = act.end_tick >= 0
	var elapsed := act.age - rain.status_at
	if elapsed < 0.9:
		_draw_traps(rain, elapsed)
	var flaring: bool = act.age - rain.flared < NOCK_FLARE
	for i: int in rain.spots.size():
		if rain.landed[i] < 0.0:
			continue
		var since: float = act.age - rain.landed[i]
		if not patch and since >= FALL + STUCK:
			continue
		if not patch and since > FALL + STUCK - GOING and DrawerMath.blinked(since):
			continue
		_draw_arrow(
			act, rain.spots[i], since, 1, flaring, rain.second_at >= 0 and i >= rain.second_at
		)


## An arrow of [param act] at [param x], [param since] seconds after its landing, [param thick]
## pixels across: coming down steeply, then stuck in the floor with a leaf drifting off it, its
## nock white with [param flaring].
func _draw_arrow(
	act: ClassDrawer.Act, x: float, since: float, thick: int, flaring: bool, returning: bool = false
) -> void:
	var f: float = -act.facing if returning else act.facing
	var floor_y: float = roundf(act.at.y)
	for w: int in thick:
		var side := Vector2(w, 0.0)
		if since < FALL:
			var left: float = 1.0 - pow(since / FALL, 1.35)
			var tip := Vector2(x - f * FALL_SLANT * left, floor_y - 2.0 - FALL_FROM * left) + side
			var back := Vector2(-f * FALL_SLANT, -FALL_FROM).normalized()
			drawer.px_line(tip + back * TRAIL, tip + back * 11.0, tone().dim)
			drawer.px_line(tip + back * 16.0, tip, tone().colour)
			drawer.px_line(tip + back * 6.0, tip, Color.WHITE)
			if thick == 2:
				drawer.px_line(tip, tip + Vector2((w * 2 - 1) * 4, -7), tone().hot)
			continue
		var foot := Vector2(x, floor_y - 2.0) + side
		var stood: float = since - FALL
		drawer.px_line(
			foot + Vector2(-f * 2.0, -6.0),
			foot,
			tone().colour if stood < SHAFT_BRIGHT else tone().dim
		)
		drawer.px(foot + Vector2(-f * 3.0, -7.0), Color.WHITE if flaring else tone().hot)
		if stood < STRIKE:
			var rise: float = STRIKE_TALL * (1.0 - stood / STRIKE)
			drawer.px_line(foot, foot - Vector2(0.0, rise), Color.WHITE)
			for out: float in [-1.0, 1.0]:
				drawer.px_line(foot, foot + Vector2(out * rise * 0.5, -rise * 0.4), tone().hot)
	var drift: float = since - FALL
	if drift >= 0.0 and drift < LEAF_DRIFT:
		var y: float = floor_y - 3.0 - 10.0 * drift + 9.0 * drift * drift
		var leaf := Vector2(x + f * (4.0 + drift * 8.0) + sin(drift * 6.0) * 1.5, y)
		drawer.leaf(Vector2(leaf.x, minf(leaf.y, floor_y - 1.0)), true, tone().colour, tone())


func _draw_traps(rain: Rain, age: float) -> void:
	for wound: Vector2 in rain.barbed:
		for side: float in [-1.0, 1.0]:
			var point := wound + Vector2(side * 3.0, fmod(age * 14.0, 7.0))
			drawer.px_line(point, point + Vector2(-side * 2, -6), tone().colour)
			drawer.px_line(point, point + Vector2(side * 2, -3), tone().hot)
	for foot: Vector2 in rain.pinned:
		for side: float in [-1.0, 1.0]:
			var end := foot + Vector2(side * 8, -1)
			drawer.px_line(end, end - Vector2(side * 15, 6), tone().dim)
			drawer.px_line(end, end - Vector2(side * 2, 4), tone().colour)
			drawer.px(end, tone().hot)
