class_name CombatStatus
extends RefCounted
## A status on one fighter: what it is, who put it there, how strong it is and until when. Put on
## again it never gets weaker or shorter. One that works each second
## ([constant AbilityEffect.EACH_SECOND]) adds up: each effect that put it on is a [Dose], with a
## strength and an end of its own. Statuses live only as long as the fight.


## What one effect of one fighter does each second of a status, and until when.
class Dose:
	extends RefCounted
	var source_id: int
	## The ability by which its fighter put the status there last, this dose of it or another.
	var ability_id: StringName
	var effect: AbilityEffect
	var points: float
	var end_tick: int


var kind: AbilityEffect.Status
## The combatant who put the strongest of it there, and the ability.
var source_id: int
var ability_id: StringName
## The strongest put on. Points for SHIELDED (what is left to absorb) and what works each second;
## a multiplier or a chance for the others (see [enum AbilityEffect.Status]).
var amount: float
## The tick it took hold; put on again while it is on, it keeps it.
var begin_tick: int
## The tick it ends on: the last of its [member doses]' ends for a status that has them.
var end_tick: int
## The next tick a status that works each second does so.
var pulse_tick: int
## What a status that works each second is made of, in the order first put on; empty for the others.
var doses: Array[Dose] = []


func _init(
	kind_in: AbilityEffect.Status,
	source: int,
	ability: StringName,
	amount_in: float,
	begin_tick_in: int,
	ticks: int
) -> void:
	kind = kind_in
	source_id = source
	ability_id = ability
	amount = amount_in
	begin_tick = begin_tick_in
	end_tick = begin_tick + ticks
	pulse_tick = begin_tick + Simulation.TICKS_PER_SECOND


## True if [param other] of the same kind is stronger than this one: for what makes strikes
## come sooner or deal less, a smaller amount; for the rest, a larger one.
func weaker_than(other: float) -> bool:
	if kind in [AbilityEffect.Status.HASTED, AbilityEffect.Status.WEAKENED]:
		return other < amount
	return other > amount


## [param effect] of fighter [param source]'s [param ability] puts it on, [param strength] strong,
## until tick [param until]. The stronger amount and the later end hold. In a status that works each
## second an effect new to it adds its own dose, and one it has starts that dose over.
func put_on(
	source: int, ability: StringName, effect: AbilityEffect, strength: float, until: int
) -> void:
	if weaker_than(strength):
		amount = strength
		source_id = source
		ability_id = ability
	end_tick = maxi(end_tick, until)
	if not kind in AbilityEffect.EACH_SECOND:
		return
	var mine: Dose = null
	for dose: Dose in doses:
		if dose.source_id == source:
			dose.ability_id = ability
			if dose.effect == effect:
				mine = dose
	if mine == null:
		mine = Dose.new()
		mine.source_id = source
		mine.ability_id = ability
		mine.effect = effect
		doses.append(mine)
	mine.points = strength
	mine.end_tick = until


## The points it works for on tick [param tick], by who put them there, first put on first. Forgets
## the doses that are over.
func each_second(tick: int) -> Dictionary[int, float]:
	var points: Dictionary[int, float] = {}
	var still_on: Array[Dose] = []
	for dose: Dose in doses:
		if tick <= dose.end_tick:
			var others: float = points.get(dose.source_id, 0.0)
			points[dose.source_id] = others + dose.points
			still_on.append(dose)
	doses = still_on
	return points


## The ability by which fighter [param source] put it there last, for a status that works each
## second; [code]&""[/code] once none of theirs is on.
func ability_from(source: int) -> StringName:
	for dose: Dose in doses:
		if dose.source_id == source:
			return dose.ability_id
	return &""
