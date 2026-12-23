class_name FightPace
extends RefCounted
## How a guardian's fight stands against the clock, for the [BossBarView]: the time it has left,
## where the guardian's health would be on an even fall to nothing at the limit, and both in words.
##
## A fight ends lost once it is [method limit] ticks in. [method follow] reads the fight each
## frame. From [method stop] on it keeps the last tick, and, unless the guardian fell, the last
## health seen in the fight: a guardian that won is healed as the fight ends.

## The first share of the fight in which nothing is said of the pace: the party is walking in.
const QUIET_PARTS: int = 10
## The time is short in the last of this many parts of the fight, and nearly out in the last of
## these.
const SHORT_PARTS: int = 4
const LAST_PARTS: int = 10

var _battle: Battle
var _guardian: Combatant
var _fighting: bool = false
var _tick: int = 0
var _health: int = 0
var _limit: int = limit()


## The ticks into a fight at which it ends, lost.
static func limit() -> int:
	return Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)


## Reads [param battle], in which [param guardian] fights, as it is now.
func follow(battle: Battle, guardian: Combatant) -> void:
	_battle = battle
	_guardian = guardian
	_fighting = true
	_tick = mini(battle.tick, _limit)
	_health = maxi(guardian.health, 0)


## The fight is over: everything stays where it stopped.
func stop() -> void:
	if not _fighting:
		return
	_fighting = false
	_tick = mini(_battle.tick, _limit)
	if not _guardian.is_alive():
		_health = 0


## Lets go of the fight.
func forget() -> void:
	_fighting = false
	_battle = null
	_guardian = null
	_health = 0


func is_fighting() -> bool:
	return _fighting


## True once a fight is over because its time ran out.
func timed_out() -> bool:
	return not _fighting and _battle != null and _tick >= _limit and _guardian.is_alive()


## The guardian's health, and as a share of its most.
func health() -> int:
	return _health


func health_share() -> float:
	if _guardian == null:
		return 0.0
	return clampf(float(_health) / maxf(_guardian.max_health, 1.0), 0.0, 1.0)


## The share of the fight's time left, which is also the share of its health the guardian has
## left on an even fall.
func left_share() -> float:
	return 1.0 - float(_tick) / _limit


## True once the fight is old enough for its pace to mean something.
func has_pace() -> bool:
	return _tick * QUIET_PARTS >= _limit


## True in the last quarter of the time, and in its last tenth.
func is_short() -> bool:
	return (_limit - _tick) * SHORT_PARTS <= _limit


func is_nearly_out() -> bool:
	return (_limit - _tick) * LAST_PARTS <= _limit


## The time left in real seconds and, once there is a pace, how the fight ends if the guardian
## goes on losing health as fast as it has; "" with no fight.
func words() -> String:
	if not _fighting:
		return ""
	var time: String = "%d s of the fight left" % ceili(GamePace.real_of_ticks(_limit - _tick))
	if not has_pace():
		return time
	return "%s\n%s" % [time, _outlook()]


func _outlook() -> String:
	var most: float = maxf(_guardian.max_health, 1.0)
	var lost: float = most - _health
	if lost * _limit >= most * _tick:
		var falls_at: float = _tick * most / lost
		var spare: int = floori((_limit - falls_at) / GamePace.TICKS_A_SECOND + 0.0001)
		return "On pace to win with %d s to spare" % spare
	var share: float = 1.0 - lost * _limit / (most * _tick)
	var percent: int = clampi(ceili(share * 100.0 - 0.0001), 1, 100)
	return "Too slow: at this rate it lives with %d%% left" % percent
