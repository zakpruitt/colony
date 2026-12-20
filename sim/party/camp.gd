class_name Camp
extends RefCounted
## The camp's commands: buying upgrade ranks, by hand or by itself. A field of [Simulation] with
## its own queue, as [Roster] is: a command waits for the next step, which applies it.

## Auto-buy buys at most one upgrade per this many seconds of game time.
const AUTO_BUY_SECONDS: float = 1.0

## True while the camp buys upgrades by itself. Read-only outside this class: call
## [method set_auto_buy].
var auto_buy: bool:
	get:
		return _auto_buy
	set(_value):
		push_error("Camp.auto_buy is read-only; call set_auto_buy()")

var _party: Party
var _expedition: Expedition
var _auto_buy: bool = false
## The switch asked for by [method set_auto_buy], applied on the next step: 1 on, 0 off, -1 none.
var _pending_auto_buy: int = -1
## Upgrades asked for by [method buy_upgrade], bought in order on the next step.
var _pending_buys: Array[StringName] = []
## The resources the party has held, noted as each step begins: a resource can only be spent in a
## step's commands, after the note, so none given is missed.
var _gathered: Dictionary[StringName, bool] = {}
## What [method apply] and [method buy_by_itself] return on the many steps with nothing to do:
## shared and read-only, so a quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	_none.make_read_only()


## Asks to buy the next rank of upgrade [param id] at the next step. It is bought
## then if the id is known, the rank is below the maximum and the party has the
## gold and the resource it costs, or a swap that covers it; otherwise nothing happens.
func buy_upgrade(id: StringName) -> void:
	_pending_buys.append(id)


## Turns auto-buy on or off, from the next step. While on, the camp buys the cheapest
## upgrade it can pay both prices of (earlier in the shop on a tie) at most once every
## [constant AUTO_BUY_SECONDS], exactly as [method buy_upgrade] would.
func set_auto_buy(enabled: bool) -> void:
	_pending_auto_buy = 1 if enabled else 0


## True once the party has held resource [param id] (the journal notes the first): it holds some
## now, or held some at the start of an earlier step or when a save was made. A rank paid wholly
## by a swap does not make its named resource gathered.
func has_gathered(id: StringName) -> bool:
	return _party.resource(id) > 0 or _gathered.has(id)


## Marks resource [param id] gathered at once when [param amount] of it was just given (a haul
## collected), so a buy that spends it all on the same step does not hide it. An amount of 0 or
## less marks nothing: the party held none of it.
func note_given(id: StringName, amount: int) -> void:
	if amount > 0:
		_gathered[id] = true


## Sets which resources the party has held, as a save holds them.
func restore_gathered(ids: Array[StringName]) -> void:
	_gathered.clear()
	for id: StringName in ids:
		_gathered[id] = true


## Sets auto-buy as a save holds it, at once.
func restore(auto_buy_on: bool) -> void:
	_auto_buy = auto_buy_on


## Called by [method Simulation.step] first: notes the resources held, turns auto-buy as asked
## and buys the upgrades asked for. Returns the events, stamped [param tick]; on a step with
## nothing bought, a shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if _party.has_resources():
		_note_held()
	if _pending_auto_buy >= 0:
		_auto_buy = _pending_auto_buy == 1
		_pending_auto_buy = -1
	if _pending_buys.is_empty():
		return _none
	var events: Array[SimEvent] = []
	var buys: Array[StringName] = _pending_buys
	_pending_buys = []
	for id: StringName in buys:
		_buy(id, tick, events)
	return events


## Called by [method Simulation.step] after [method Roster.apply]: while auto-buy is on, buys
## on the ticks that start a whole [constant AUTO_BUY_SECONDS], so there is never more than one
## in any such span and nothing about it needs saving. Returns the events as [method apply] does.
func buy_by_itself(tick: int) -> Array[SimEvent]:
	if not _auto_buy:
		return _none
	var every: int = Combatant.seconds_to_ticks(AUTO_BUY_SECONDS)
	if tick % every != 0:
		return _none
	var id: StringName = _party.upgrades.cheapest_affordable(_party)
	if id == &"":
		return _none
	var events: Array[SimEvent] = []
	_buy(id, tick, events)
	return events


## Marks every resource the party holds now as gathered.
func _note_held() -> void:
	for id: StringName in Content.resource_ids():
		if _party.resource(id) > 0 and not _gathered.has(id):
			_gathered[id] = true


## Buys the next rank of [param id] if it is known, below the maximum and affordable: takes
## the gold and the resources [method Upgrades.payment] names, raises the rank and the heroes'
## health, and reports [constant SimEvent.Kind.UPGRADE_BOUGHT].
func _buy(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	var upgrades: Upgrades = _party.upgrades
	if not upgrades.can_pay(id, _party):
		return
	var paid: Dictionary[StringName, int] = upgrades.payment(id, _party)
	_party.gold -= upgrades.cost(id)
	for resource_id: StringName in paid:
		_party.set_resource(resource_id, _party.resource(resource_id) - paid[resource_id])
	var before: Dictionary[int, int] = {}
	for hero: Hero in _party.heroes:
		before[hero.id] = hero.max_health()
	upgrades.set_rank(id, upgrades.rank(id) + 1)
	_raise_health(before)
	var position: int = Content.upgrade_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.UPGRADE_BOUGHT, tick, position, -1, upgrades.rank(id)))


## Heals every standing hero (and its fighter, mid-battle) by the maximum health
## it gained since [param before], its maximum health by hero id.
func _raise_health(before: Dictionary[int, int]) -> void:
	for hero: Hero in _party.heroes:
		var gain: int = hero.max_health() - before[hero.id]
		if gain == 0:
			continue
		if hero.is_alive():
			hero.health += gain
		var fight: Battle = _expedition.battle
		var fighter: Combatant = fight.combatant(hero.id) if fight != null else null
		if fighter != null:
			fighter.max_health += gain
			if fighter.is_alive():
				fighter.health += gain
