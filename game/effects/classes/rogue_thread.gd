class_name RogueThread
extends RogueLook
## Red Thread ("thread"). At the use a line runs from the Rogue's hand to the target and stays,
## sagging and swaying a little, a hot hook in the target, drops falling from along its length to
## the floor; at the ability's later landing (the tearing out) it snaps taut and white, comes out
## of the target with a spray and whips back to the Rogue in [constant WHIP]. The line follows both
## ends and ends if either dies before the tearing out.
##
## Barbed flashes three barbs hot along the thread at each of its landings. Rip lands as a second,
## shorter tug and spray. With Tangle thin threads run from the target to each fighter it reached
## within its radius, and go with the main thread. Longer Thread keeps drops falling from the
## target for as long as its bleed lasts after the pull ("bleed").
##
## The thread and the bleed wait on the fight; a thread already whipping back plays out.


## What one thread does as it goes.
class Hooked:
	extends RefCounted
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
## Tearing out: seconds white and taut, then the whip back's seconds, its arc in pixels; drops.
const TAUT: float = 0.05
const WHIP: float = 0.2
const ARC: float = 9.0
const TEAR_SPRAY: int = 10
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


func landed(
	event: SimEvent, effect: AbilityEffect, augment: StringName, reached: int, _felled: bool
) -> void:
	if augment == &"longer_thread":
		var bleed: ClassDrawer.Act = drawer.begin(&"bleed", event, INF)
		bleed.target = reached
		bleed.at = drawer.middle_of(reached)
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
			drawer.spray(thread_act.at, TEAR_SPRAY, -thread_act.facing)
			if thread.rip_tick > event.tick:
				thread_act.end_tick = thread.rip_tick + PAST_LAST
			else:
				thread_act.end_tick = -1
				thread_act.life = thread_act.age + TAUT + WHIP
		&"rip":
			if thread.torn < 0.0 or thread.ripped >= 0.0:
				return
			thread.ripped = thread_act.age
			thread_act.end_tick = -1
			thread_act.life = thread_act.age + RIP_LIFE
			drawer.spray(thread.out_at, RIP_SPRAY, -thread_act.facing)
		&"barbed":
			if thread.torn < 0.0:
				thread.barbed = thread_act.age


## Tangle reached another fighter: a thin thread to it, if it stands within the radius as far as
## the fight now tells (once the fight is over, the status at the use is enough).
func status(event: SimEvent) -> void:
	var thread_act: ClassDrawer.Act = drawer.find(&"thread", event.source_id)
	var thread: Hooked = drawer.shape_of(thread_act) as Hooked if thread_act != null else null
	if thread == null or thread_act.reach <= 0.0 or event.target_id == thread_act.target:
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
				drawer.drop(spot, Vector2(rng.randf_range(-5.0, 5.0), 0.0))


## A thread whipping back or tugged plays out; one still in its target, and a bleed, end with the
## fight.
func ending(act: ClassDrawer.Act) -> void:
	var thread: Hooked = drawer.shape_of(act) as Hooked
	if act.look == &"thread" and thread != null and thread.torn >= 0.0:
		var done: float = thread.torn + TAUT + WHIP
		if thread.ripped >= 0.0:
			done = thread.ripped + RIP_LIFE
		if act.age < done:
			act.end_tick = -1
			act.life = done
			return
	if act.end_tick < 0:
		act.end_tick = 0


func draw(act: ClassDrawer.Act) -> void:
	if act.look != &"thread":
		return
	var thread: Hooked = drawer.shape_of(act) as Hooked
	if thread == null:
		return
	if thread.torn < 0.0:
		_draw_hooked(act, thread)
		return
	var since: float = act.age - thread.torn
	if since < TAUT:
		drawer.px_line(thread.hand_at, thread.out_at, Color.WHITE)
	elif since < TAUT + WHIP:
		_draw_whip(act, thread, (since - TAUT) / WHIP)
	if thread.ripped >= 0.0 and act.age - thread.ripped < RIP_LIFE:
		var share: float = (act.age - thread.ripped) / RIP_LIFE
		var toward: Vector2 = (thread.hand_at - thread.out_at).normalized()
		var long: float = RIP_LONG * (1.0 - share)
		var colour: Color = Color.WHITE if share < 0.3 else tone().hot
		drawer.px_line(thread.out_at, thread.out_at + toward * long, colour)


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
	drawer.drop(_point(act, share), Vector2(0.0, 0.0))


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
	for i: int in range(1, POINTS + 1):
		var point: Vector2 = _point(act, float(i) / POINTS)
		drawer.px_line(previous, point, tone().colour)
		previous = point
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
			drawer.px(at + Vector2(-act.facing, -2.0), tone().hot)
	for id: int in thread.tangled:
		if drawer.standing(id):
			drawer.px_line(act.at, drawer.middle_of(id), tone().dim)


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
