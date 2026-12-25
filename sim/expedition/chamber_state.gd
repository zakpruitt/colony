class_name ChamberState
extends RefCounted
## What the expedition remembers about one chamber the party has fought in or met a side
## quest in.

## How many times the chamber has refilled: 0 for its first monsters.
var visit: int = 0
## The depth of the chamber's level, given when the record is made: its refill time
## depends on it.
var depth: int
## True for a guardian's chamber, which stays empty longer once beaten.
var guardian: bool = false
## The tick the party last cleared it, or -1 while it holds monsters.
var cleared_tick: int = -1
## The monsters the party met in it on this visit: the fight's own, then any survivors of a wipe.
## Empty until the party meets them (reading a chamber never fills it) and once it is cleared.
var monsters: Array[Combatant] = []
## True once the party has walked past this visit's quest with nobody able to do it, so the miss
## is reported once per visit; and the tick it did, from which the room's time to refill counts.
var missed: bool = false
var missed_tick: int = -1
## True while the party stands in the chamber, which does not refill round it. Set by [Chambers]
## alone. Not in the state hash: it follows from where the party stands.
var occupied: bool = false


## The record of a chamber on the level at [param level_depth], holding its first monsters.
func _init(level_depth: int) -> void:
	depth = level_depth


## True while its time to refill counts: it is cleared, or its quest was passed by.
func is_spent() -> bool:
	return cleared_tick >= 0 or missed


## The tick its time to refill is over, while it counts ([method DepthTiming.refill_seconds] after
## it was cleared or its quest passed by).
func refill_tick() -> int:
	var since: int = cleared_tick if cleared_tick >= 0 else missed_tick
	return since + Combatant.seconds_to_ticks(DepthTiming.refill_seconds(self))


## True if by [param tick] it has refilled, though the record still says what it held before: its
## time is over and the party is not in it. Every question of what a chamber holds now asks this.
func has_refilled(tick: int) -> bool:
	return is_spent() and not occupied and tick >= refill_tick()
