class_name BuffCredit
extends RefCounted
## Whose damage each point of a hero's blow is: what the buffs of other heroes added to it is
## theirs. Read from the statuses on the two fighters as the blow is dealt ([AbilityCredit]), each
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
##
## A blow on an enemy that is stopped is told as it is dealt, and again as it lands
## ([member SimEvent.waited]). Of what falls, whoever stopped the enemy has what the stop added, and
## the rest is shared by the factors it was dealt with.


## The factors on a blow: all of them multiplied, and how far above 1 those of each hero are, the
## one who strikes among them.
class Factors:
	extends RefCounted
	var times: float = 1.0
	var above: Dictionary[int, float] = {}


## Whose classes say how long a swing takes; without it haste adds nothing.
var party: Party

## The factors on the blow being shared, for one that did not wait.
var _now := Factors.new()
## The factors on each blow of the fight that waited, by whom it waits on and its number.
var _waiting: Dictionary[Vector2i, Factors] = {}
## The stop of each fighter that ended last, which is the one that the blows landing after it have
## waited for.
var _stops: Dictionary[int, ShownStatus] = {}


## Reads [param event], before [param credit] hears it: a blow that begins to wait, and a stop that
## ends.
func observe(event: SimEvent, credit: AbilityCredit) -> void:
	match event.kind:
		SimEvent.Kind.BLOW_WAITS:
			var dealt_with := Factors.new()
			_weigh(dealt_with, event, credit)
			_waiting[Vector2i(event.target_id, event.waited)] = dealt_with
		SimEvent.Kind.STATUS_ENDED:
			if event.status == AbilityEffect.Status.STOPPED:
				_stops[event.target_id] = credit.statuses.find(event.target_id, event.status)
		SimEvent.Kind.ENCOUNTER_STARTED:
			_waiting.clear()
			_stops.clear()


## The points of [param blow], a hero's HIT that [param credit] has just heard, by the hero they
## count for: the one who struck, and each whose buff added a point or more. They sum to the blow.
## A pet's is wholly its own.
func split(blow: SimEvent, credit: AbilityCredit) -> Dictionary[int, int]:
	var striker: int = blow.source_id
	if not _is_hero(striker):
		return {striker: blow.amount}
	var factors: Factors = _waiting.get(Vector2i(blow.target_id, blow.waited), null)
	if factors == null:
		factors = _now
		_weigh(factors, blow, credit)
	var stop: ShownStatus = _stops.get(blow.target_id, null) if blow.waited >= 0 else null
	if factors.above.is_empty() and stop == null:
		return {striker: blow.amount}
	var dealt: float = blow.amount / (stop.amount if stop != null else 1.0)
	var kept: float = dealt / factors.times
	var shared: float = 0.0
	for hero_id: int in factors.above:
		shared += factors.above[hero_id]
	var parts: Dictionary[int, float] = {striker: kept}
	for hero_id: int in factors.above:
		var added: float = (dealt - kept) * factors.above[hero_id] / shared
		parts[hero_id] = parts.get(hero_id, 0.0) + added
	if stop != null:
		var giver: int = _giver(stop, blow)
		parts[giver] = parts.get(giver, 0.0) + blow.amount - dealt
	return _in_points(parts, blow.amount)


## Fills [param factors] with those on [param blow] by the statuses there are now.
func _weigh(factors: Factors, blow: SimEvent, credit: AbilityCredit) -> void:
	factors.times = 1.0
	factors.above.clear()
	if blow.again:
		return
	var striker: int = blow.source_id
	if blow.status < 0:
		_count(factors, credit.statuses.find(striker, AbilityEffect.Status.MIGHTY), blow)
	_count(factors, credit.statuses.find(blow.target_id, AbilityEffect.Status.MARKED), blow)
	if blow.is_ordinary():
		_count(factors, credit.statuses.find(striker, AbilityEffect.Status.HASTED), blow)
	if blow.keen > 0.0:
		_count(factors, credit.statuses.find(striker, AbilityEffect.Status.KEEN), blow)


## Counts [param buff] among [param factors], those on [param blow], as its giver's.
func _count(factors: Factors, buff: ShownStatus, blow: SimEvent) -> void:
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
	var giver: int = _giver(buff, blow)
	factors.times *= factor
	factors.above[giver] = factors.above.get(giver, 0.0) + factor - 1.0


## Whose what [param status] adds to [param blow] is: the hero's who put it on, or the striker's own
## if no hero did.
static func _giver(status: ShownStatus, blow: SimEvent) -> int:
	return status.source_id if _is_hero(status.source_id) else blow.source_id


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
