class_name SwapCamp
extends RefCounted
## When a swap asked of the [Roster] is made, and the camp an [Expedition]'s party makes for one:
## at any camp, as it stands up after a wipe and as it sets out on a journey; and while one waits
## the party camps after its next won fight, hurt or not. Such a camp is held at least
## [constant SECONDS], so it is seen laid out and the newcomer seen arriving. Held by [Expedition].

## Game seconds a camp made with a swap waiting lasts at the least.
const SECONDS: float = 4.0

## True while a swap waits. Set by [Roster] alone.
var waits: bool = false
## The ticks the camp in hand lasts at the least; 0 for one made with no swap waiting.
var _least: int = 0


## True if a swap waiting is made on the step to [param tick] that [param run] is about to take:
## its party rests, stands up again in that step, or leaves on a journey in it.
static func is_now(run: Expedition, tick: int) -> bool:
	match run.state:
		Expedition.State.RESTING:
			return true
		Expedition.State.REVIVING:
			return tick >= run.revive_tick
		Expedition.State.JOURNEYING:
			return false  # on its way already, turned to another area or not
	return AreaTravel.leaves_now(run)


## True if [param run]'s party camps after a fight it won for the swap waiting. One about to leave
## on a journey does not: the swap is made as it sets out, and the camp would be struck at once.
func is_called(run: Expedition) -> bool:
	return waits and run.travel.pending_area == &""


## A camp is made: with a swap waiting, one to be held.
func pitch() -> void:
	_least = Combatant.seconds_to_ticks(SECONDS) if waits else 0


## True once a camp that has lasted [param ticks] may be struck.
func is_over(ticks: int) -> bool:
	return ticks >= _least


## What a swap waiting and the camp in hand add to [param run]'s state hash: nothing with none
## waiting and no camp held for one.
func hash_parts(run: Expedition) -> Array:
	var parts: Array = []
	if waits:
		parts.append(["swap_waits"])
	if _least > 0 and run.state == Expedition.State.RESTING:
		parts.append(["swap_camp", _least])
	return parts
