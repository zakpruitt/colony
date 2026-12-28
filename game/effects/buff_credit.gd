class_name BuffCredit
extends RefCounted
## Whose damage each point of a hero's blow is: what the buffs of other heroes added to it is
## theirs. Read from the statuses on the two fighters as the blow is told ([AbilityCredit]), each
## a factor on the blow:
## [br]- mighty on the one who strikes, on all but a status working;
## [br]- marked on the one struck, on every blow;
## [br]- hasted on the one who strikes, on an ordinary strike: how much longer its swing (its
## class's wind-up and wait) takes without it;
## [br]- keen on the one who strikes, on a blow its chance made critical: the half that being so
## added, by how much of the whole chance the status was ([member SimEvent.keen]).
##
## A blow that happens again ([member SimEvent.again]) has none: nothing on the two changed it.
##
## The one who strikes keeps the blow divided by all the factors, and the rest is shared by what
## each is above 1. A buff of its own is one of them, so its share comes back to it.

## Whose classes say how long a swing takes; without it haste adds nothing.
var party: Party

## The factors on the blow being shared: all of them multiplied, and how far above 1 those of each
## hero are, the one who strikes among them.
var _times: float = 1.0
var _above: Dictionary[int, float] = {}


## The points of [param blow], a hero's HIT that [param credit] has just heard, by the hero they
## count for: the one who struck, and each whose buff added a point or more. They sum to the blow.
func split(blow: SimEvent, credit: AbilityCredit) -> Dictionary[int, int]:
	var striker: int = blow.source_id
	_times = 1.0
	_above.clear()
	if _is_hero(striker) and not blow.again:
		if blow.status < 0:
			_count(credit.statuses.find(striker, AbilityEffect.Status.MIGHTY), blow)
		_count(credit.statuses.find(blow.target_id, AbilityEffect.Status.MARKED), blow)
		if blow.is_ordinary():
			_count(credit.statuses.find(striker, AbilityEffect.Status.HASTED), blow)
		if blow.keen > 0.0:
			_count(credit.statuses.find(striker, AbilityEffect.Status.KEEN), blow)
	if _above.is_empty():
		return {striker: blow.amount}
	var kept: float = blow.amount / _times
	var shared: float = 0.0
	for hero_id: int in _above:
		shared += _above[hero_id]
	var parts: Dictionary[int, float] = {striker: kept}
	for hero_id: int in _above:
		var added: float = (blow.amount - kept) * _above[hero_id] / shared
		parts[hero_id] = parts.get(hero_id, 0.0) + added
	return _in_points(parts, blow.amount)


## Counts [param buff] among the factors on [param blow], as its giver's. One that no hero gave is
## the striker's own.
func _count(buff: ShownStatus, blow: SimEvent) -> void:
	if buff == null:
		return
	var factor: float = buff.amount
	match buff.kind:
		AbilityEffect.Status.HASTED:
			factor = _swings(blow.source_id, buff.amount)
		AbilityEffect.Status.KEEN:
			factor = 1.0 / (1.0 - blow.keen * (1.0 - 1.0 / Blow.CRITICAL))
	if factor <= 1.0:
		return
	var giver: int = buff.source_id if _is_hero(buff.source_id) else blow.source_id
	_times *= factor
	_above[giver] = _above.get(giver, 0.0) + factor - 1.0


## How many swings hero [param id] has in the time of one, with its wait [param haste] times as
## long.
func _swings(id: int, haste: float) -> float:
	var hero: Hero = party.hero(id) if party != null else null
	if hero == null:
		return 1.0
	var its: HeroClassDef = hero.def()
	return (its.windup + its.attack_interval) / (its.windup + its.attack_interval * haste)


## [param parts], which sum to [param amount], in whole points that do too: each rounded down, then
## a point each for those that lost most by it, the first on a tie. One left with none is left out.
static func _in_points(parts: Dictionary[int, float], amount: int) -> Dictionary[int, int]:
	var points: Dictionary[int, int] = {}
	var left: int = amount
	for id: int in parts:
		points[id] = floori(parts[id])
		left -= points[id]
	for i: int in left:
		var most: int = -1
		for id: int in parts:
			if most < 0 or parts[id] - points[id] > parts[most] - points[most]:
				most = id
		points[most] += 1
	for id: int in parts:
		if points[id] == 0:
			points.erase(id)
	return points


static func _is_hero(id: int) -> bool:
	return id >= 0 and id < PetDef.COMBATANT_ID
