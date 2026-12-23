class_name RogueThread
extends RogueLook
## Red Thread ("thread"). At the use a line runs from the Rogue's hand to the target and stays,
## sagging and swaying a little, a hot hook in the target, drops falling from along its length to
## the floor; at the ability's later landing (the tearing out) it snaps taut and white for [constant
## TAUT], a black cut opens across the target along it ([constant CUT_LIFE]; none if the fight is
## crowded as it lands, [method RogueLook.held_back]) and a spray is thrown back along it, and then
## it whips back to the Rogue in [constant WHIP]. The line follows both ends and ends if either dies
## before the tearing out.
##
## Barbed flashes three barbs hot along the thread at each of its landings. Rip lands as a second,
## shorter tug and spray. With Tangle thin threads run from the target to each fighter it reached
## within its radius, and go with the main thread. Longer Thread keeps drops falling from the
## target for as long as its bleed lasts after the pull ("bleed").
##
## The thread and the bleed wait on the fight; a thread already whipping back plays out.


## What one thread does as it goes.
class Hooked:
	extends BlackLanding
	## The act's age at the tearing out (-1 while hooked), at Rip's tug (-1 for none), and at
	## the last barbs.
	var torn: float = -1.0
	var ripped: float = -1.0
	var barbed: float = -INF
	## Seconds from the use to the tearing out.
	var tear: float = 0.0
	## The tick Rip is due on (-1 for none held).
	var rip_tick: int = -1
	## Where the hook was as it came out, and the hand then.
	var out_at: Vector2 = Vector2.ZERO
	var hand_at: Vector2 = Vector2.ZERO
	## The other fighters Tangle reached.
	var tangled := PackedInt32Array()
	var snared: bool = false
	## Game seconds since the last drop.
	var dripped: float = 0.0


## The drops of a bleed.
class Bleed:
	extends RefCounted
	var dripped: float = 0.0


const ID: StringName = &"red_thread"
## The thread's points, its sag in pixels at the use, and its sway.
const POINTS: int = 12
const SAG: float = 5.0
const SWAY: float = 0.8
## Seconds between drops from the thread, and from a bleeding target.
const DRIP_EVERY: float = 0.09
const BLEED_EVERY: float = 0.15
## Tearing out: seconds white and taut, then the whip back's seconds, its arc in pixels; drops,
## their speed along the thread at least and at most, and their longest seconds.
const TAUT: float = 0.12
const WHIP: float = 0.2
const ARC: float = 9.0
const TEAR_SPRAY: int = 14
const TEAR_SPEED: Vector2 = Vector2(60.0, 210.0)
const TEAR_LIFE: float = 0.36
## The cut: its seconds, those it opens in, its half length and half depth in pixels.
const CUT_LIFE: float = 0.36
const CUT_OPENS: float = 0.06
const CUT_HALF: float = 11.0
const CUT_DEEP: float = 2.6
## Rip: its seconds, its tug's length, drops.
const RIP_LIFE: float = 0.2
const RIP_LONG: float = 10.0
const RIP_SPRAY: int = 6
## Barbed: a landing's seconds hot, and the shares along the thread its barbs are at.
const BARB_LIFE: float = 0.18
const BARBS: Array[float] = [0.25, 0.5, 0.75]
## Tiles a fighter Tangle reached may stand from the target past the radius.
const TANGLE_SLACK: float = 1.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var thread_act: ClassDrawer.Act = drawer.begin(&"thread", event, INF)
	thread_act.from = RogueDrawer.hand(thread_act.from, thread_act.facing)
	thread_act.at = drawer.middle_of(event.target_id)
	var thread := Hooked.new()
	for effect: AbilityEffect in ability.effects:
		var own: bool = Content.ability(ID).effects.has(effect)
		if own and effect.does == AbilityEffect.Does.DAMAGE and effect.delay > 0.0:
			thread.tear = effect.delay
	var rip: AbilityEffect = RogueLook.added_unchanged(ability, &"rip")
	if rip != null:
		thread.rip_tick = event.tick + Combatant.seconds_to_ticks(rip.delay)
	var tangle: AbilityEffect = RogueLook.added_unchanged(ability, &"tangle")
	if tangle != null:
		thread_act.reach = tangle.radius
	drawer.keep(thread_act, thread)
	thread_act.end_tick = event.tick + Combatant.seconds_to_ticks(thread.tear) + PAST_LAST


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"longer_thread":
		var bleed: ClassDrawer.Act = drawer.begin(&"bleed", event, INF)
		bleed.target = drawer.reached(0)
		bleed.at = drawer.middle_of(bleed.target)
		bleed.end_tick = event.tick + Combatant.seconds_to_ticks(effect.seconds)
		drawer.keep(bleed, Bleed.new())
		return
	var thread_act: ClassDrawer.Act = drawer.find(&"thread", event.source_id)
	var thread: Hooked = drawer.shape_of(thread_act) as Hooked if thread_act != null else null
	if thread == null:
		return
	match augment:
		ID:
			if thread.torn >= 0.0:
				return
			thread.torn = thread_act.age
			thread.out_at = thread_act.at
			thread.hand_at = thread_act.from
			_throw_back(thread)
			if thread.rip_tick > event.tick:
				thread_act.end_tick = thread.rip_tick + PAST_LAST
			else:
				thread_act.end_tick = -1
				thread_act.life = thread_act.age + maxf(TAUT + WHIP, CUT_LIFE)
		&"rip":
			if thread.torn < 0.0 or thread.ripped >= 0.0:
				return
			thread.ripped = thread_act.age
			thread_act.end_tick = -1
			thread_act.life = thread_act.age + RIP_LIFE
			drawer.spray(thread.out_at, RIP_SPRAY, -thread_act.facing, tone())
		&"barbed":
			if thread.torn < 0.0:
				thread.barbed = thread_act.age


## Tangle reached another fighter: a thin thread to it, if it stands within the radius as far as
## the fight now tells (once the fight is over, the status at the use is enough).
func status(event: SimEvent) -> void:
	var thread_act: ClassDrawer.Act = drawer.find(&"thread", event.source_id)
	var thread: Hooked = drawer.shape_of(thread_act) as Hooked if thread_act != null else null
	if thread == null:
		return
	if event.target_id == thread_act.target and event.status == AbilityEffect.Status.SLOWED:
		thread.snared = true
	if thread_act.reach <= 0.0 or event.target_id == thread_act.target:
		return
	if thread.tangled.has(event.target_id) or not drawer.standing(event.target_id):
		return
	var battle: Battle = drawer.world().simulation.expedition.battle
	var other: Combatant = battle.combatant(event.target_id) if battle != null else null
	var aimed: Combatant = battle.combatant(thread_act.target) if battle != null else null
	if other == null or aimed == null or absf(other.x - aimed.x) <= thread_act.reach + TANGLE_SLACK:
		thread.tangled.append(event.target_id)  # a fight over tells nothing: its status is enough


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"thread":
			_tick_thread(act, delta)
		&"bleed":
			if not drawer.standing(act.target):
				act.end_tick = -1
				act.life = act.age
				return
			act.at = drawer.middle_of(act.target)
			var bleed: Bleed = drawer.shape_of(act) as Bleed
			if bleed == null:
				return
			bleed.dripped += delta
			if bleed.dripped >= BLEED_EVERY:
				bleed.dripped = 0.0
				var rng: RandomNumberGenerator = drawer.rng()
				var spot := act.at + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(0.0, 3.0))
				drawer.drop(spot, Vector2(rng.randf_range(-5.0, 5.0), 0.0), tone())


## A thread whipping back or tugged plays out; one still in its target, and a bleed, end with the
## fight.
func ending(act: ClassDrawer.Act) -> void:
	var thread: Hooked = drawer.shape_of(act) as Hooked
	if act.look == &"thread" and thread != null and thread.torn >= 0.0:
		var done: float = thread.torn + maxf(TAUT + WHIP, CUT_LIFE)
		if thread.ripped >= 0.0:
			done = thread.ripped + RIP_LIFE
		if act.age < done:
			act.end_tick = -1
			act.life = done
			return
	if act.end_tick < 0:
		act.end_tick = 0


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"bleed":
		for i: int in range(-1, 2):
			var point := act.at + Vector2(i * 3, 1)
			var drip: float = fposmod(act.age * 1.5 + i * 0.35, 1.0)
			var tip := point + Vector2(1, 3 + drip * 5)
			drawer.px_line(point, tip, tone().dim)
			drawer.px(tip, tone().colour)
		return
	if act.look != &"thread":
		return
	var thread: Hooked = drawer.shape_of(act) as Hooked
	if thread == null:
		return
	if thread.torn < 0.0:
		_draw_hooked(act, thread)
		return
	var since: float = act.age - thread.torn
	if since < CUT_LIFE and not held_back(thread):
		_draw_cut(thread, since)
	if since < TAUT:
		var under := Vector2.DOWN
		drawer.px_line(thread.hand_at + under, thread.out_at + under, tone().colour)
		drawer.px_line(thread.hand_at, thread.out_at, Color.WHITE)
	elif since < TAUT + WHIP:
		_draw_whip(act, thread, (since - TAUT) / WHIP)
	if thread.ripped >= 0.0 and act.age - thread.ripped < RIP_LIFE:
		var share: float = (act.age - thread.ripped) / RIP_LIFE
		var toward: Vector2 = (thread.hand_at - thread.out_at).normalized()
		var long: float = RIP_LONG * (1.0 - share)
		var colour: Color = Color.WHITE if share < 0.3 else tone().hot
		drawer.px_line(thread.out_at, thread.out_at + toward * long, colour)
		for side: int in [-1, 1]:
			var gap := thread.out_at + Vector2(side * (2 + share * 7), 0)
			drawer.px_line(gap + Vector2(side, -6), gap + Vector2(side * 2, 3), tone().colour)
			drawer.px_line(gap + Vector2(side * 2, 3), gap + Vector2(0, 6), tone().dim)


func _tick_thread(act: ClassDrawer.Act, delta: float) -> void:
	var thread: Hooked = drawer.shape_of(act) as Hooked
	if thread == null or thread.torn >= 0.0:
		return
	var user: CharacterSprite = drawer.world().character(act.source)
	if not drawer.standing(act.target) or user == null or user.is_dead():
		act.end_tick = -1
		act.life = act.age
		return
	act.from = RogueDrawer.hand(user.position, act.facing)
	act.at = drawer.middle_of(act.target)
	thread.dripped += delta
	if thread.dripped < DRIP_EVERY:
		return
	thread.dripped = 0.0
	var rng: RandomNumberGenerator = drawer.rng()
	var share: float = rng.randf_range(0.15, 0.95)
	drawer.drop(_point(act, share * minf(1.0, act.age / 0.12)), Vector2.ZERO, tone())


## Where the hooked thread is [param share] of its way from the hand to the target: sagging less
## as the pull comes, swaying.
func _point(act: ClassDrawer.Act, share: float) -> Vector2:
	var thread: Hooked = drawer.shape_of(act) as Hooked
	var pull: float = clampf(act.age / thread.tear, 0.0, 1.0) if thread.tear > 0.0 else 0.0
	var sway: float = sin(act.age * 7.0 + share * 3.0) * SWAY
	var sag: float = sin(share * PI) * (SAG * (1.0 - pull * 0.6) + sway)
	return act.from.lerp(act.at, share) + Vector2(0.0, sag)


## The thread hooked in its target: its sagging line, the hook, barbs hot at a Barbed landing and
## Tangle's thin threads.
func _draw_hooked(act: ClassDrawer.Act, thread: Hooked) -> void:
	var previous: Vector2 = act.from
	var along: float = DrawerMath.ease_out(minf(1.0, act.age / 0.12))
	for i: int in range(1, POINTS + 1):
		var point: Vector2 = _point(act, along * i / POINTS)
		drawer.px_line(previous, point, tone().colour)
		previous = point
	var axis: Vector2 = (act.at - act.from).normalized()
	var hilt: Vector2 = previous - axis * 6.0
	drawer.px_line(previous, hilt, tone().hot)
	drawer.px_line(hilt - axis.orthogonal() * 2, hilt + axis.orthogonal() * 2, tone().colour)
	if thread.snared and drawer.standing(act.target):
		_draw_binding(act.target, act.age)
	for id: int in thread.tangled:
		if drawer.standing(id):
			var end: Vector2 = drawer.middle_of(id)
			drawer.px_line(act.at, end, tone().dim)
			drawer.px(act.at.lerp(end, fposmod(act.age * 2.0, 1.0)), tone().hot)
			_draw_binding(id, act.age)
	if along < 1.0:
		return
	var hook: Color = tone().hot if sin(act.age * 16.0) > 0.3 else tone().colour
	drawer.px_line(act.at + Vector2(-1, -1), act.at + Vector2(1, 1), hook)
	drawer.px_line(act.at + Vector2(-1, 1), act.at + Vector2(1, -1), hook)
	var barb: float = act.age - thread.barbed
	if barb < BARB_LIFE:
		var colour: Color = Color.WHITE if barb < BARB_LIFE * 0.3 else tone().hot
		for share: float in BARBS:
			var at: Vector2 = _point(act, share)
			drawer.px(at + Vector2.UP, colour)
			drawer.px(at, colour)
			var tooth := at + Vector2(-act.facing * 3, -4)
			drawer.px_line(at, tooth, colour)
			drawer.px_line(tooth, at + Vector2(-act.facing * 4, -1), tone().colour)


## The spray of the tearing out, thrown along the thread to the hand: gone before it could lie on
## the floor.
func _throw_back(thread: Hooked) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	var toward: Vector2 = (thread.hand_at - thread.out_at).normalized()
	for i: int in TEAR_SPRAY:
		var velocity: Vector2 = toward * rng.randf_range(TEAR_SPEED.x, TEAR_SPEED.y)
		velocity += toward.orthogonal() * rng.randf_range(-45.0, 45.0)
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		drawer.spark(thread.out_at, velocity, colour, TEAR_LIFE * rng.randf_range(0.6, 1.0), 120.0)


## The cut the hook tears as it comes out: black along the thread's line, hot-edged, opening at
## once and closing to a line as the thread whips back.
func _draw_cut(thread: Hooked, since: float) -> void:
	var axis: Vector2 = (thread.out_at - thread.hand_at).normalized()
	var opened: float = DrawerMath.ease_out(since / CUT_OPENS)
	var closing: float = clampf((since - TAUT) / (CUT_LIFE - TAUT), 0.0, 1.0)
	var half: Vector2 = axis * CUT_HALF * lerpf(0.6, 1.0, opened) * (1.0 - closing * 0.6)
	var edge: Color = tone().hot if since < CUT_LIFE * 0.6 else tone().colour
	gash(
		thread.out_at - half,
		thread.out_at + half,
		CUT_DEEP * opened * (1.0 - closing),
		0.0,
		edge,
		edge
	)


## The thread whipping back from where it came out to the hand, [param share] of the way, arcing
## up, hot and then the class colour.
func _draw_whip(_act: ClassDrawer.Act, thread: Hooked, share: float) -> void:
	var eased: float = 1.0 - pow(1.0 - share, 2.0)
	var end: Vector2 = thread.out_at.lerp(thread.hand_at + Vector2(0.0, -ARC), eased)
	var colour: Color = tone().hot if share < 0.3 else tone().colour
	var previous: Vector2 = thread.hand_at
	for i: int in range(1, 7):
		var along: float = i / 6.0
		var lift: float = sin(along * PI) * ARC * eased
		var point: Vector2 = thread.hand_at.lerp(end, along) - Vector2(0.0, lift)
		drawer.px_line(previous, point, colour)
		previous = point


func _draw_binding(id: int, age: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var toe: Vector2 = sprite.position - Vector2(0, 3 + SpriteBounds.hover(sprite))
	var out: float = 6 + 4 * maxf(0, 1 - age * 3)
	drawer.px_ring(toe, Vector2(out, 2), tone().colour)
	drawer.px_line(toe + Vector2(out, 0), toe + Vector2(-out, -5), tone().dim)
	drawer.px_line(toe + Vector2(-out, 0), toe + Vector2(out, -5), tone().colour)
