class_name TinkerLook
extends RefCounted
## The look of one of the Tinker's abilities: what [TinkerDrawer] hands the ability's events and
## acts to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method TinkerDrawer.keep]), and draws them
## with [TinkerPaint]. A square burst ("burst", a [TinkerBurst]) is drawn here for all four.
##
## An act that waits on later landings ends [constant PAST_LAST] ticks after the last landing the
## hero holds for it is due, or [constant SEEN] after that landing is drawn ([method seen_last]).
## At the fight's end ([method ending]) an act that waits ends, unless a streak it began is still
## under way ([member Kept.busy]) or the landing that ended the fight began a flare in it
## ([method flare_for]): either plays out.


## What a look keeps for an act: the age to which a streak it began plays out, and the age to which
## the flare its last landing began does, with that landing's tick.
class Kept:
	extends RefCounted
	var busy: float = -INF
	var flared_to: float = -INF
	var flared_on: int = -1


## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## Game seconds an act that waited on landings stays after its last, at least.
const SEEN: float = 0.1

var drawer: TinkerDrawer


func _init(by: TinkerDrawer) -> void:
	drawer = by


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached someone, fighter [param reached]
## first ([method TinkerDrawer.reached] has them all): [param augment] is the id of the augment
## that adds [param effect], or the ability's own id for one of its own.
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _reached: int) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"burst":
		var burst: TinkerBurst = drawer.shape_of(act) as TinkerBurst
		if burst != null:
			burst.draw(drawer, act.age)


## The fight is over. An act that waits on it ends with it (its end tick set to 0), unless what
## it began is under way, which plays out (its end tick -1, its life to when that is done).
func ending(act: ClassDrawer.Act) -> void:
	var kept: Kept = drawer.shape_of(act) as Kept
	var busy: float = kept.busy if kept != null else -INF
	if kept != null and kept.flared_on >= drawer.ended_on:
		busy = maxf(busy, kept.flared_to)
	if act.age < busy:
		act.end_tick = -1
		act.life = busy
	elif act.end_tick >= 0 or act.life == INF:
		act.end_tick = 0


## [param act], waiting on landings, has had the landing of [param event]: if no landing it waits
## for comes after it, it ends once what it began is done.
func seen_last(act: ClassDrawer.Act, event: SimEvent) -> void:
	if act.end_tick < 0 or event.tick < act.end_tick - PAST_LAST:
		return
	var kept: Kept = drawer.shape_of(act) as Kept
	act.end_tick = -1
	act.life = act.age + SEEN
	if kept != null:
		act.life = maxf(act.life, maxf(kept.busy, kept.flared_to))


## [param act]'s landing [param event] begins a flare in [param kept] that lasts [param seconds]:
## if that landing ends the fight or kills what the act is aimed at, the flare plays out.
func flare_for(act: ClassDrawer.Act, kept: Kept, event: SimEvent, seconds: float) -> void:
	kept.flared_to = maxf(kept.flared_to, act.age + seconds)
	kept.flared_on = event.tick


## [param act], aimed at a fighter that is no longer standing, ends once what it began is done:
## a streak or the flare of the landing that killed it.
func target_gone(act: ClassDrawer.Act) -> void:
	var kept: Kept = drawer.shape_of(act) as Kept
	act.end_tick = -1
	act.life = act.age
	if kept != null:
		act.life = maxf(act.life, maxf(kept.busy, kept.flared_to))


## Where a burst of [param event]'s round the fighter [param act] is aimed at opens: on that
## fighter, or where the landing came down when the act has ended.
func round_target(act: ClassDrawer.Act, event: SimEvent) -> Vector2:
	if act != null:
		return drawer.middle_of(act.target)
	return Vector2(event.x * World.TILE, drawer.floor_row() - TinkerDrawer.NO_PICTURE * 0.5)


## A square burst of [param event]'s user and ability at [param centre]: the burst act it is
## opening in (one begun for it, or one of theirs already showing).
func burst_at(event: SimEvent, centre: Vector2) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"burst", event.source_id, event.ability_id)
	if act == null:
		act = drawer.begin(&"burst", event, 0.0)
		act.at = centre
		drawer.keep(act, TinkerBurst.new())
	return act


## Opens a square [param half] pixels to a side at [param centre] in [param act]'s burst, with a
## white heart, [param bits] ones and zeros and sparks; its life reaches to its end.
func open_square(act: ClassDrawer.Act, centre: Vector2, half: float, bits: int) -> void:
	var burst: TinkerBurst = drawer.shape_of(act) as TinkerBurst
	if burst == null:
		return
	burst.square(centre, act.age, half, TinkerBurst.Kind.OPENING)
	burst.square(centre, act.age, half * TinkerBurst.HEART, TinkerBurst.Kind.HEART)
	burst.bits(drawer.rng(), centre, act.age, bits)
	drawer.shower(centre, bits, 0.0)
	act.life = maxf(act.life, burst.ends())


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## The tick of the last landing of [param effect], laid at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The tick of the last landing of all that [param ability] (as its user holds it) lays when used
## at tick [param from]; [param from] itself if it lays nothing.
static func last_of(ability: AbilityDef, from: int) -> int:
	var last: int = from
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later():
			last = maxi(last, last_landing(effect, from))
	return last


## The effect [param augment_id] adds, as [param ability] (as its user holds it, widened or not)
## has it; null if it is not held. The held effects are the ability's own, then each held
## augment's adds in order: an augment is held if the next of them are its adds.
static func held(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	var index: int = plain.effects.size()
	for augment: AugmentDef in plain.augments:
		if augment.adds.is_empty():
			continue
		if index < ability.effects.size() and _alike(ability.effects[index], augment.adds[0]):
			if augment.id == augment_id:
				return ability.effects[index]
			index += augment.adds.size()
	return null


## True if [param a] and [param b] are the same effect but for their radius.
static func _alike(a: AbilityEffect, b: AbilityEffect) -> bool:
	return (
		a.lands == b.lands
		and a.does == b.does
		and a.status == b.status
		and is_equal_approx(a.multiplier, b.multiplier)
		and is_equal_approx(a.delay, b.delay)
		and is_equal_approx(a.every, b.every)
		and a.repeats == b.repeats
		and is_equal_approx(a.seconds, b.seconds)
	)
