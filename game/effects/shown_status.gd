class_name ShownStatus
extends RefCounted
## One status on one fighter as the events have told it: what it is, who put it there
## with which ability, and the ticks it began, first works and ends on. Kept by a [StatusBook].

var kind: AbilityEffect.Status
## The fighter who put the strongest of it there, and the ability.
var source_id: int = -1
var ability_id: StringName = &""
## The simulation tick of its first STATUS_BEGAN, and the last tick any of it is on.
var begin_tick: int = 0
var end_tick: int = 0
## How strong it is, as the battle measures it (points, a multiplier or a chance), worked out from
## its ability; -1 when that cannot be known. A shield's amount is what it has left after the
## blows the events say it absorbed, and [member full] what it held when put on.
var amount: float = -1.0
var full: float = -1.0

## By who put some of it there: the last tick theirs is on, and the ability it came of last.
var _ends: Dictionary[int, int] = {}
var _abilities: Dictionary[int, StringName] = {}


func _init(kind_in: AbilityEffect.Status, begin: int) -> void:
	kind = kind_in
	begin_tick = begin


## Fighter [param source]'s [param ability] puts it on, for the first time or again, until tick
## [param until], [param strength] strong: as the battle has it ([method CombatStatus.put_on]), the
## stronger takes over and the later end holds.
func put_on(source: int, ability: StringName, until: int, strength: float) -> void:
	if _ends.is_empty() or weaker_than(strength):
		source_id = source
		ability_id = ability
		amount = strength
		full = strength
	end_tick = maxi(end_tick, until)
	var theirs: int = _ends.get(source, until)
	_ends[source] = maxi(theirs, until)
	_abilities[source] = ability


## True if a status that works each second does so on [param tick] for fighter [param source]: a
## whole number of seconds after it began, while some of what they put there lasts.
func works_for(source: int, tick: int) -> bool:
	var since: int = tick - begin_tick
	var each: int = Simulation.TICKS_PER_SECOND
	var until: int = _ends.get(source, -1)
	return since >= each and since % each == 0 and tick <= until


## The ability of fighter [param source]'s that put it there last; [code]&""[/code] for none.
func ability_from(source: int) -> StringName:
	return _abilities.get(source, &"")


## True if a status of the same kind with [param other] amount is stronger, as
## [method CombatStatus.weaker_than] has it; false when either strength is unknown.
func weaker_than(other: float) -> bool:
	if amount < 0.0 or other < 0.0:
		return false
	if kind in [AbilityEffect.Status.HASTED, AbilityEffect.Status.WEAKENED]:
		return other < amount
	return other > amount


## The name the screen gives a status: "Burning", "Shielded".
static func status_name(status: int) -> String:
	return str(AbilityEffect.Status.keys()[status]).capitalize()
