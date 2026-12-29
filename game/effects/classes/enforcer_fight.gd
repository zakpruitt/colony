class_name EnforcerFight
extends RefCounted
## A fight with bare hands, as the Enforcer's Drop the Gloves has it: which blow comes when, from
## which hand and for which of the two it fights ([class Punch]), and where each of those two is
## drawn while it has hold of them ([class Foe]). Times are ages of its act.

## A blow: a jab, the punch that comes from below, or the last one, for the tooth.
enum What { JAB, UPPERCUT, HOOK }


class Punch:
	extends RefCounted
	var at: float
	var what: What
	## The hand it comes from: 0 the one behind, 1 the one before.
	var hand: int
	## Whether it is for the next one, not for the one it holds; and how high over that one's middle
	## it goes.
	var on_next: bool = false
	var high: float = 0.0


## One of those it fights.
class Foe:
	extends RefCounted
	var id: int = -1
	## Where it stands, how far it is drawn from there, in pixels to the right and up, and how far
	## it is turned over backwards.
	var feet: Vector2 = Vector2.ZERO
	var shift: float = 0.0
	var up: float = 0.0
	var turned: float = 0.0
	## Half its width, its height, how far it floats over its feet, whether it is too heavy to be
	## thrown, and how far it is thrown else, as a share of how far a small one is.
	var half: float = 8.0
	var tall: float = 16.0
	var hover: float = 0.0
	## The box of its head from its feet ([method EnforcerHead.box_of]).
	var head: Rect2i
	var heavy: bool = false
	var light: float = 1.0
	## When it was struck last, the way that went, and how hard.
	var struck: float = -INF
	var way: float = 1.0
	var hard: float = 1.0
	## When it was seen to be down.
	var fell: float = INF

	func stands() -> bool:
		return id >= 0 and fell == INF

	## The middle of it as it is drawn now.
	func middle() -> Vector2:
		return feet + Vector2(shift, -(tall * 0.5 + hover + up))


## The first beat after the uppercut that is left to it.
const AFTER_UP: float = 0.1
## One that a blow fells may be seen down as long before the blow's own time.
const TOLD_LATE: float = 0.05
## How far over and under a middle jabs go, by turns.
const HIGH: float = 3.0
const LOW: float = -3.0

var blows: Array[Punch] = []
var one := Foe.new()
## The next one, once there is somebody to turn to.
var next := Foe.new()
var foes: Array[Foe] = [one, next]
## When the uppercut comes, when the first after it for the one it holds and the last, and when the
## first and the last for the next one.
var up_at: float = 0.0
var more_from: float = INF
var next_from: float = INF
var next_until: float = -INF
var one_until: float = 0.0


## The blows of [param held], the ability as its hero has it; [param five], [param tooth] and
## [param others] are the effects that its augments add to it, or null.
func _init(
	held: AbilityDef, five: AbilityEffect, tooth: AbilityEffect, others: AbilityEffect
) -> void:
	_add_jabs(held.effects[0], 1, false)
	up_at = held.effects[1].delay
	_add(up_at, What.UPPERCUT, 1)
	one_until = up_at
	if five != null:
		more_from = five.delay
		_add_jabs(five, 0, false)
		one_until = blows[-1].at
	if tooth != null:
		_add(tooth.delay, What.HOOK, 1)
		one_until = tooth.delay
	if others != null:
		next_from = others.delay
		_add_jabs(others, 1, true)
		next_until = blows[-1].at


## Whether it still has a blow after the uppercut for the one it holds.
func goes_on() -> bool:
	return one_until > up_at


## Whether it is time for the next one at [param now], if there is one.
func is_time_for_next(now: float) -> bool:
	return now > up_at + AFTER_UP and now < next_until + AFTER_UP


## Whether it has turned to the next one at [param now].
func is_on_next(now: float) -> bool:
	return next.stands() and is_time_for_next(now)


## Whether it has both of them at [param now], one on each hand.
func has_both(now: float) -> bool:
	return is_on_next(now) and goes_on() and one.stands()


## The one that [param blow] is for.
func whom(blow: Punch) -> Foe:
	return next if blow.on_next else one


## Whether [param blow] is one it throws: the one it is for has not been down before it.
func is_thrown(blow: Punch) -> bool:
	var foe: Foe = whom(blow)
	return foe.id >= 0 and foe.fell > blow.at - TOLD_LATE


## When the last blow comes that is still for somebody at [param now].
func last_blow(now: float) -> float:
	var last: float = -INF
	for blow: Punch in blows:
		if whom(blow).stands():
			last = maxf(last, blow.at)
	if now < up_at + AFTER_UP and next_from < INF:
		last = maxf(last, up_at + AFTER_UP)  # it has yet to look for the next one
	return last


func _add_jabs(effect: AbilityEffect, hand: int, on_next: bool) -> void:
	for i: int in maxi(effect.repeats, 1):
		_add(effect.delay + i * effect.every, What.JAB, hand)
		blows[-1].on_next = on_next
		blows[-1].high = HIGH if i % 2 == 0 else LOW


func _add(at: float, what: What, hand: int) -> void:
	var blow := Punch.new()
	blow.at = at
	blow.what = what
	blow.hand = hand
	blows.append(blow)
