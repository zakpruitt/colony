class_name GuardianWariness
extends RefCounted
## A party beaten by a guardian is wary of it: until the wariness ends it keeps from that
## guardian as the Hold order keeps it, whatever the order, and hunts where it stands. It ends at
## the first of: the lowest level of the party going down higher than at the loss,
## [constant Expedition.WARY_SECONDS] since the loss, a guardian order given, the party in another
## area, the guardian dead. Held by [Expedition] ([member Expedition.wariness]); not saved.

## The stage of the guardian the party is wary of, in [member _area]; 0 while it is not wary.
var stage: int = 0
## The guardian's health left, in thousandths, when the fight that made the party wary ran out of
## time; 0 when its heroes fell. For the view alone: no rule and no state hash reads it.
var left: int = 0
var _area: StringName = &""
## The tick of the loss, and the lowest level of the party then.
var _since: int = 0
var _level: int = 0


## True while the party keeps from a guardian that beat it.
func is_wary() -> bool:
	return stage > 0


## Game seconds left of the wariness at [param tick] if nothing else ends it first; 0.0 while the
## party is not wary.
func seconds_left(tick: int) -> float:
	if not is_wary():
		return 0.0
	var passed: float = float(tick - _since) / Simulation.TICKS_PER_SECOND
	return maxf(Expedition.WARY_SECONDS - passed, 0.0)


## The level the party's lowest must reach to end the wariness: one over what it was at the loss.
## Of no meaning while the party is not wary.
func ends_at_level() -> int:
	return _level + 1


## True if [param run] keeps from the guardian of [param guarded], a stage of the area it is in:
## the guardian is alive and the order is Hold or the party is wary of it.
func keeps_from(run: Expedition, guarded: int) -> bool:
	var wary: bool = guarded == stage and run.area == _area
	var held: bool = run.guardian_order == Expedition.GuardianOrder.HOLD or wary
	return held and run.chambers.guardian_alive(guarded)


## [param run] has lost to the guardian of [param guarded]: it is wary of it from now
## (WARY_BEGAN), in place of any guardian it was wary of. [param still_left] is [member left].
func begin(run: Expedition, guarded: int, still_left: int = 0) -> void:
	stage = guarded
	left = still_left
	_area = run.area
	_since = run._tick
	_level = _lowest(run)
	run._emit(SimEvent.Kind.WARY_BEGAN, -1, -1, stage)


## [param run] has lost a fight on [param fought], a stage: if a guardian is among the
## [param survivors], the party is wary of it from now ([method begin], which [param still_left]
## goes to).
func after_loss(
	run: Expedition, survivors: Array[Combatant], fought: int, still_left: int = 0
) -> void:
	if holds_guardian(survivors):
		begin(run, fought, still_left)


## True if a guardian is alive among [param monsters].
static func holds_guardian(monsters: Array[Combatant]) -> bool:
	for monster: Combatant in monsters:
		if monster.is_alive() and Content.monster(monster.def_id).guardian:
			return true
	return false


## Ends the wariness now (WARY_ENDED), if there is one.
func end(run: Expedition) -> void:
	if not is_wary():
		return
	var was: int = stage
	stage = 0
	left = 0
	run._emit(SimEvent.Kind.WARY_ENDED, -1, -1, was)


## Ends the wariness of [param run] once a level, the time, another area or the guardian's death
## ends it. An order ends it where the order is applied ([PendingOrders]).
func check(run: Expedition) -> void:
	if not is_wary():
		return
	var over: bool = run.area != _area or _lowest(run) >= ends_at_level()
	over = over or run._tick - _since >= Combatant.seconds_to_ticks(Expedition.WARY_SECONDS)
	if over or not run.chambers.guardian_alive(stage):
		end(run)


## What the wariness adds to the state hash: nothing while the party is not wary.
func hash_parts() -> Array:
	if not is_wary():
		return []
	return [["wary", stage, _area, _since, _level]]


## The lowest level among [param run]'s party.
static func _lowest(run: Expedition) -> int:
	var lowest: int = 0
	for hero: Hero in run._party.heroes:
		if lowest == 0 or hero.level < lowest:
			lowest = hero.level
	return lowest
