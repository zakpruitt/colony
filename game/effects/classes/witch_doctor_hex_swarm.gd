class_name WitchDoctorHexSwarm
extends WitchDoctorLook
## Hex Swarm ("swarm"). Through the wind-up [constant SPIRITS] spirits leave the head of the skull
## staff one after another, each a hot 2x2 head with a short tail fading to dim, loop across to
## the target and circle it in an ellipse that tightens at the last; smoke puffs at the staff, and
## in the last [constant CLOSE] seconds a dashed curse ring closes on the target's feet. When the
## use's blow reaches the target a halo stands on it, a small wave runs along the floor, a dozen
## motes rise, and a dashed ring round its feet widens over [constant RING_LIFE], hot at first and
## blinking out at the end, with the curse mark on the target: white for its first moment, violet
## after, blinking out with the ring.
##
## Spreading Swarm and Plague stand the curse mark on each fighter beside the target they reach.
## Lingering Hex flares the mark on the target again at its landing. Second Swarm sends three
## spirits from the staff to the enemy it reached at its landing, and the mark stands on it as
## they arrive. Wither curls two talons inward.
##
## The spirits end with the fight (they wait on the use); the ring, the marks, the halo, the wave
## and the motes play out, and spirits of a Second Swarm already flying arrive.


## What one Hex Swarm shows as it goes.
class Swarm:
	extends Pulse.Host
	## The staff's head the spirits leave, and the middle of the ellipse they circle (over the foot
	## of the target's figure, a floating one's in the air, followed while it stands).
	var staff: Vector2 = Vector2.ZERO
	var aim: Vector2 = Vector2.ZERO
	## Seconds of the wind-up seen: the spirits fly through it; 0 for a use whose wind-up was not.
	var windup: float = 0.0
	## The tick of the use, and of the last landing held.
	var used_tick: int = -1
	var last_tick: int = -1
	## The use's blow: its start (the act's age) and the target's feet; -INF before.
	var hit_since: float = -INF
	var hit_at: Vector2 = Vector2.ZERO
	var spread: float = 0.0
	## The marks on fighters beside the target: each one's feet and start, the first [member
	## marked].
	var mark_at := PackedVector2Array()
	var mark_since := PackedFloat32Array()
	var marked: int = 0
	## Lingering Hex's flare: its start and place.
	var again_since: float = -INF
	var again_at: Vector2 = Vector2.ZERO
	## Second Swarm: its start and the feet of the enemy it reached.
	var second_since: float = -INF
	var second_at: Vector2 = Vector2.ZERO
	## The act's age the fight ended at, or INF; game seconds of smoke owed.
	var cut: float = INF
	var shed: float = 0.0


const ID: StringName = &"hex_swarm"
const SPIRITS: int = 6
## The share of the wind-up between one spirit leaving and the next, and of it a spirit takes to
## loop across at most (seconds, at most [constant FLY]).
const LEAVE_APART: float = 0.06
const FLY_SHARE: float = 0.5
const FLY: float = 0.38
## The ellipse the spirits circle: its half-width and half-height, its middle over the target's
## feet, how fast they go round (radians a second), and how much and for how long at the end of
## the wind-up it tightens.
const ORBIT: Vector2 = Vector2(13, 6)
const ORBIT_UP: float = 9.0
const TURN: float = 7.5
const TIGHTEN: float = 0.8
const TIGHTEN_LAST: float = 0.18
## A spirit's tail: its pixels, and the seconds behind the head each is.
const TAIL: int = 6
const TAIL_STEP: float = 0.026
## The curse ring closing through the last of the wind-up: its seconds, half-widths, dashes.
const CLOSE: float = 0.3
const CLOSE_FROM: float = 20.0
const CLOSE_TO: float = 7.0
const DASHES: int = 7
## The ring round the target's feet after the blow: its seconds, its half-width from and to, its
## height's share of its width, how far over the floor its middle is, its hot share at first and
## the share at which it blinks out.
const RING_LIFE: float = 0.9
const RING_FROM: float = 9.0
const RING_TO: float = 14.0
const FLAT: float = 0.75
const RING_UP: float = 8.0
const RING_HOT: float = 0.2
const RING_BLINK: float = 0.75
## The curse mark: the share of its life it is white for, and its top left from the feet.
const MARK_WHITE: float = 0.15
const MARK_AT: Vector2i = Vector2i(-3, -11)
## The small wave at the blow: seconds and half-width; motes thrown.
const WAVE_LIFE: float = 0.45
const WAVE_HALF: float = 22.0
const MOTES: int = 12
## Smoke at the staff: puffs a second through the first of the wind-up, and for how long.
const SMOKE_RATE: float = 16.0
const SMOKE_SHARE: float = 0.75
## Second Swarm's spirits: how many, and their seconds in the air.
const SECOND_SPIRITS: int = 3
const SECOND_FLY: float = 0.3
## The sheet's curse mark; and its white flash, drawn a pixel thin, since a white area blooms
## through the glow.
const CURSE: Array[String] = ["O.O", ".O.", "O.O"]
const CURSE_FLASH: Array[String] = ["O....O", ".O..O.", "..OO..", "..OO..", ".O..O.", "O....O"]

## The curse mark and its flash, as runs.
var curse := WitchDoctorStamp.new(CURSE, 2)
var flash := WitchDoctorStamp.new(CURSE_FLASH, 1)


func started(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var swarm := Swarm.new()
	swarm.windup = maxf(ability.windup, 0.1)
	_aim(swarm, event)
	var act: ClassDrawer.Act = drawer.begin(&"swarm", event, swarm.windup + 0.2)
	drawer.keep(act, swarm)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(&"swarm", event.source_id)
	var swarm: Swarm = drawer.shape_of(act) as Swarm if act != null else null
	if swarm == null or swarm.used_tick >= 0 or act.age > swarm.windup + 0.2:
		if not drawer.standing(event.target_id):
			return
		swarm = Swarm.new()
		_aim(swarm, event)
		act = drawer.begin(&"swarm", event, 0.0)
		drawer.keep(act, swarm)
	act.target = event.target_id
	swarm.used_tick = event.tick
	var spread: AbilityEffect = DrawerEffects.added_by(ability, &"spreading_swarm")
	if spread != null:
		swarm.spread = spread.radius * World.TILE
	swarm.last_tick = event.tick
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later():
			swarm.last_tick = maxi(swarm.last_tick, DrawerEffects.last_landing(effect, event.tick))
	swarm.mark_at.resize(MOST)
	swarm.mark_since.resize(MOST)
	act.life = act.age + RING_LIFE + 0.1
	if swarm.last_tick > event.tick:
		act.end_tick = swarm.last_tick + WitchDoctorLook.PAST_LAST


func struck(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT:
		return
	var act: ClassDrawer.Act = drawer.find(&"swarm", event.source_id)
	var swarm: Swarm = drawer.shape_of(act) as Swarm if act != null else null
	if swarm == null or swarm.hit_since != -INF or event.tick != swarm.used_tick:
		return
	if event.target_id != act.target or drawer.world().character(event.target_id) == null:
		return
	swarm.hit_since = act.age
	var feet: Vector2 = drawer.world().character(event.target_id).position
	swarm.hit_at = _lifted(feet, event.target_id)
	motes(swarm.hit_at + Vector2(0.0, -3.0), MOTES, 8.0, 60.0)
	if act.end_tick < 0:
		act.life = maxf(act.life, act.age + RING_LIFE)


## Spreading Swarm and Plague: the curse mark on each fighter beside the target they reach.
func status(event: SimEvent) -> void:
	match event.status:
		AbilityEffect.Status.WEAKENED:
			Pulse.add(drawer, event, &"swarm", &"wither", _curse)
		AbilityEffect.Status.SLOWED:
			Pulse.add(drawer, event, &"swarm", &"plague", _curse)
		AbilityEffect.Status.BLEEDING:
			Pulse.add(drawer, event, &"swarm", &"bleed", _curse)
	var act: ClassDrawer.Act = drawer.find(&"swarm", event.source_id)
	var swarm: Swarm = drawer.shape_of(act) as Swarm if act != null else null
	if swarm == null or event.tick != swarm.used_tick or event.target_id == act.target:
		return
	if drawer.standing(event.target_id):
		var feet: Vector2 = drawer.world().character(event.target_id).position
		_mark(act, swarm, _lifted(feet, event.target_id))


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"swarm", event.source_id)
	var swarm: Swarm = drawer.shape_of(act) as Swarm if act != null else null
	if swarm == null or drawer.reached_count() <= 0:
		return
	match augment:
		&"lingering_hex":
			Pulse.add(drawer, event, &"swarm", augment, _curse)
			swarm.again_since = act.age
			swarm.again_at = _lifted(drawer.reached_at(0), drawer.reached(0))
		&"second_swarm":
			swarm.second_since = act.age
			swarm.second_at = _lifted(drawer.reached_at(0), drawer.reached(0))
		_:
			return
	if event.tick >= swarm.last_tick:
		act.end_tick = -1
		act.life = act.age + SECOND_FLY + RING_LIFE


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var swarm: Swarm = drawer.shape_of(act) as Swarm
	if swarm == null:
		return
	if swarm.hit_since == -INF and drawer.standing(act.target):
		swarm.aim.x = drawer.world().character(act.target).position.x
	if act.age >= swarm.windup * SMOKE_SHARE or act.age >= swarm.cut:
		return
	swarm.shed += delta
	while swarm.shed >= 1.0 / SMOKE_RATE:
		swarm.shed -= 1.0 / SMOKE_RATE
		smoke(swarm.staff + Vector2(0.0, 2.0), 1, 3.0)


## The spirits end; the ring, the marks and a Second Swarm already flying play out.
func ending(act: ClassDrawer.Act) -> void:
	var swarm: Swarm = drawer.shape_of(act) as Swarm
	if swarm == null:
		return
	swarm.cut = act.age
	var done: float = swarm.hit_since + RING_LIFE
	for i: int in swarm.marked:
		done = maxf(done, swarm.mark_since[i] + RING_LIFE)
	done = maxf(done, swarm.again_since + RING_LIFE)
	done = maxf(done, swarm.second_since + SECOND_FLY + RING_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	var swarm: Swarm = drawer.shape_of(act) as Swarm
	if swarm == null:
		return
	if swarm.used_tick < 0 and act.age < swarm.cut:
		_draw_spirits(act, swarm)
		_draw_closing(act, swarm)
	var since: float = act.age - swarm.hit_since
	if since >= 0.0 and since < RING_LIFE:
		var share: float = since / RING_LIFE
		halo(swarm.hit_at + Vector2(0.0, -ORBIT_UP), since)
		DrawerEffects.floor_wave(drawer, swarm.hit_at.x, since, WAVE_LIFE, WAVE_HALF, tone())
		if share < RING_BLINK or int(act.age * 16.0) % 2 == 0:
			var wide: float = RING_FROM + (RING_TO - RING_FROM) * DrawerMath.ease_out(share)
			var colour: Color = tone().hot if share < RING_HOT else tone().colour
			var centre := Vector2(swarm.hit_at.x, swarm.hit_at.y - RING_UP)
			ring(centre, Vector2(wide, wide * FLAT), colour, DASHES, act.age * 2.0)
		mark(swarm.hit_at, share, act.age)
		if swarm.spread > 0.0:
			for side: int in [-1, 1]:
				var p := (
					swarm.hit_at + Vector2(side * swarm.spread * DrawerMath.ease_out(share), -3)
				)
				var w: float = (1.0 - share) * 6.0
				line(p, p + Vector2(-side * w, -w * 0.6), tone().colour)
				line(p, p + Vector2(-side * w, w * 0.3), tone().dim)
				drawer.px(p, tone().hot)
	for i: int in swarm.marked:
		mark(swarm.mark_at[i], (act.age - swarm.mark_since[i]) / RING_LIFE, act.age)
	mark(swarm.again_at, (act.age - swarm.again_since) / RING_LIFE, act.age)
	if swarm.second_since != -INF:
		_draw_second(act, swarm)


## The curse mark on a fighter standing at [param feet], [param share] of the way through its
## life (nothing outside 0 to 1): a thin white cross at first, the class colour after, blinking
## out at the end.
func mark(feet: Vector2, share: float, age: float) -> void:
	if share < 0.0 or share >= 1.0:
		return
	if share >= RING_BLINK and int(age * 16.0) % 2 == 1:
		return
	var at := Vector2i(roundi(feet.x) + MARK_AT.x, roundi(feet.y) + MARK_AT.y)
	if share < MARK_WHITE:
		flash.draw(drawer, at, Color.WHITE, Color.WHITE)
	else:
		curse.draw(drawer, at, tone().colour, tone().colour)


## Where spirit [param i] is at the act's age [param age], or Vector2.INF while it is not out:
## leaving the staff, looping across, then circling the target, the ellipse tightening at the
## last of the wind-up.
static func spirit_at(swarm: Swarm, i: int, age: float) -> Vector2:
	var leaves: float = swarm.windup * LEAVE_APART * i
	if age < leaves or age >= swarm.windup:
		return Vector2.INF
	var fly: float = minf(FLY, swarm.windup * FLY_SHARE)
	var tight: float = WitchDoctorLook.share_of(age, swarm.windup - TIGHTEN_LAST, swarm.windup)
	var shrink: float = 1.0 - TIGHTEN * WitchDoctorLook.ease_in(tight)
	var angle: float = age * TURN + i * TAU / SPIRITS
	var round_at := swarm.aim + Vector2(cos(angle) * ORBIT.x, sin(angle) * ORBIT.y) * shrink
	var u: float = (age - leaves) / fly
	if u >= 1.0:
		return round_at
	var e: float = DrawerMath.ease_out(u)
	var loop: float = (1.0 if i % 2 == 1 else -1.0) * sin(u * PI) * (6.0 + i * 2.0)
	return swarm.staff.lerp(round_at, e) + Vector2(0.0, loop - sin(u * PI) * 5.0)


func _aim(swarm: Swarm, event: SimEvent) -> void:
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var target: CharacterSprite = drawer.world().character(event.target_id)
	var facing: float = 1.0 if target.position.x >= source.position.x else -1.0
	swarm.staff = WitchDoctorDrawer.staff_head(source.position, facing)
	var foot := Vector2(target.position.x, drawer.floor_row() - ORBIT_UP)
	swarm.aim = _lifted(foot, event.target_id)


func _mark(act: ClassDrawer.Act, swarm: Swarm, feet: Vector2) -> void:
	if swarm.marked >= MOST:
		return
	swarm.mark_at[swarm.marked] = feet
	swarm.mark_since[swarm.marked] = act.age
	swarm.marked += 1
	act.life = maxf(act.life, act.age + RING_LIFE)


func _draw_spirits(act: ClassDrawer.Act, swarm: Swarm) -> void:
	for i: int in SPIRITS:
		var head: Vector2 = spirit_at(swarm, i, act.age)
		if head == Vector2.INF:
			continue
		for q: int in range(TAIL, 0, -1):
			var at: Vector2 = spirit_at(swarm, i, act.age - q * TAIL_STEP)
			if at != Vector2.INF:
				drawer.px(at, tone().colour if q <= TAIL / 2 else tone().dim)
		drawer.px_rect(Rect2i(roundi(head.x) - 1, roundi(head.y) - 1, 2, 2), tone().hot)


func _draw_closing(act: ClassDrawer.Act, swarm: Swarm) -> void:
	var from: float = swarm.windup - CLOSE
	if act.age < from or act.age >= swarm.windup:
		return
	var share: float = WitchDoctorLook.share_of(act.age, from, swarm.windup)
	var wide: float = lerpf(CLOSE_FROM, CLOSE_TO, WitchDoctorLook.ease_in(share))
	var centre := Vector2(swarm.aim.x, swarm.aim.y + ORBIT_UP - RING_UP)
	ring(centre, Vector2(wide, wide * FLAT), tone().colour, DASHES, -act.age * 3.0)


## Second Swarm: three spirits loop from the staff to the enemy it reached, then the mark stands
## on it.
func _draw_second(act: ClassDrawer.Act, swarm: Swarm) -> void:
	var since: float = act.age - swarm.second_since
	if since < SECOND_FLY:
		var to := Vector2(swarm.second_at.x, swarm.second_at.y - ORBIT_UP)
		for i: int in SECOND_SPIRITS:
			var u: float = clampf(since / SECOND_FLY - i * 0.12, 0.0, 1.0)
			if u <= 0.0:
				continue
			var lift: float = sin(u * PI) * (8.0 + i * 3.0)
			var at: Vector2 = swarm.staff.lerp(to, DrawerMath.ease_out(u))
			var tip := at + Vector2.UP * lift
			var tail := swarm.staff.lerp(to, DrawerMath.ease_out(maxf(0.0, u - 0.06)))
			line(tail + Vector2.UP * lift, tip, tone().colour)
			drawer.px_rect(Rect2i(roundi(tip.x) - 1, roundi(tip.y) - 1, 2, 2), tone().hot)
		return
	mark(swarm.second_at, (since - SECOND_FLY) / RING_LIFE, act.age)
