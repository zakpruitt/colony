class_name Trader
extends RefCounted
## The trader who comes to the camp for a while with [constant PLACES] offers ([TradeDef]), goes,
## and comes again, on ticks, whatever the party does. A field of [Simulation] with its own
## queue, as [Requests] is: a trade waits for the next step, which applies it.
##
## He is drawn by a great work: nobody comes until the first stage of one is built.

## How many offers he has a visit.
const PLACES: int = 3
## Game minutes from a great work's first stage to his first visit, that he stays, and that he is
## gone between two visits.
const FIRST_MINUTES: int = 20
const STAY_MINUTES: int = 360
const AWAY_MINUTES: int = 540

var _party: Party
var _expedition: Expedition
var _works: Works
## The game's seed, which each visit's draw is forked from.
var _seed: int
var _known: bool = false
var _here: bool = false
## Ticks until he leaves, or while he is gone until he comes.
var _left: int = 0
## Per place: the trade offered (&"" for none) and whether it is taken.
var _offers: Array[StringName] = []
var _taken: Array[bool] = []
## The places asked for and not yet applied, in order.
var _asked: Array[int] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party, expedition: Expedition, works: Works, seed_value: int) -> void:
	_party = party
	_expedition = expedition
	_works = works
	_seed = seed_value
	_none.make_read_only()
	_clear()


## Asks to take the offer at [param place] on the next step, with
## [constant SimEvent.Kind.TRADE_DONE]; nothing happens unless [method can_trade] then.
func trade(place: int) -> void:
	_asked.append(place)


## True once a great work has drawn him: he is here, or on his way.
func is_known() -> bool:
	return _known


func is_here() -> bool:
	return _here


## Ticks until he leaves while he is here, else until he comes; 0 before he is known.
func ticks_left() -> int:
	return _left


## The trade offered at [param place]; &"" for none, and while he is gone.
func offer_at(place: int) -> StringName:
	return _offers[place] if place >= 0 and place < PLACES else &""


func is_taken(place: int) -> bool:
	return place >= 0 and place < PLACES and _taken[place]


## True when the offer at [param place] could be taken now: he is here, it is not taken and the
## colony holds what he wants.
func can_trade(place: int) -> bool:
	var id: StringName = offer_at(place)
	if not _here or id == &"" or _taken[place]:
		return false
	return held(Content.trade(id).wants) >= wants_of(id)


## True when any offer could be taken now.
func any_to_trade() -> bool:
	for place: int in PLACES:
		if can_trade(place):
			return true
	return false


## How much trade [param id] asks for now: gold as its kills are worth at the best of the
## open areas' safe stages ([method AreaTravel.kill_gold]), wherever the party stands.
func wants_of(id: StringName) -> int:
	var def: TradeDef = Content.trade(id)
	return _worth(def.wants_count) if def.wants == TradeDef.GOLD else def.wants_count


## How much trade [param id] gives now, as [method wants_of].
func gives_of(id: StringName) -> int:
	var def: TradeDef = Content.trade(id)
	return _worth(def.gives_count) if def.gives == TradeDef.GOLD else def.gives_count


## How much the colony holds of [param thing]: gold, a resource or a material.
func held(thing: StringName) -> int:
	if thing == TradeDef.GOLD:
		return _party.gold
	if Content.resource_def(thing) != null:
		return _party.resource(thing)
	return _works.material(thing)


## His state as plain values, for the state hash.
func hash_parts() -> Array:
	return ["trader", _here, _left, _offers, _taken]


## Gives him the state a save holds ([TraderSave]), already checked: here or gone for
## [param left] more ticks, with [param offers] and which of them are [param taken].
func restore(here: bool, left: int, offers: Array[StringName], taken: Array[bool]) -> void:
	_known = true
	_here = here
	_left = left
	_offers = offers.duplicate()
	_taken = taken.duplicate()


## Called by [method Simulation.step] last: starts the first wait once a great work is begun,
## then the trades asked for, in order, then a tick off his stay or his absence, and his coming or
## going when it ends. Returns the events, stamped [param tick]; on a step with nothing done, a
## shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if not _known:
		_asked.clear()
		if not _works.great.any():
			return _none
		_known = true
		_left = _ticks(FIRST_MINUTES)
		return _none
	var told: Array[SimEvent] = _none
	if not _asked.is_empty():
		told = []
		for place: int in _asked:
			_trade(place, tick, told)
		_asked.clear()
	_left -= 1
	if _left > 0:
		return told
	if told.is_read_only():
		told = []
	if _here:
		told.append(SimEvent.new(SimEvent.Kind.TRADER_LEFT, tick, -1, -1, _taken.count(true)))
		_here = false
		_left = _ticks(AWAY_MINUTES)
		_clear()
	else:
		_here = true
		_left = _ticks(STAY_MINUTES)
		_draw_offers(tick)
		told.append(SimEvent.new(SimEvent.Kind.TRADER_CAME, tick, -1, -1, _left))
	return told


static func _ticks(minutes: int) -> int:
	return minutes * 60 * Simulation.TICKS_PER_SECOND


func _clear() -> void:
	_offers = []
	_taken = []
	for place: int in PLACES:
		_offers.append(&"")
		_taken.append(false)


func _trade(place: int, tick: int, told: Array[SimEvent]) -> void:
	if not can_trade(place):
		return
	var id: StringName = _offers[place]
	var def: TradeDef = Content.trade(id)
	var given: int = gives_of(id)
	_add(def.wants, -wants_of(id))
	_add(def.gives, given)
	_taken[place] = true
	var index: int = Content.trade_ids().find(id)
	told.append(SimEvent.new(SimEvent.Kind.TRADE_DONE, tick, place, index, given))


func _add(thing: StringName, count: int) -> void:
	if thing == TradeDef.GOLD:
		_party.gold += count
	elif Content.resource_def(thing) != null:
		_party.set_resource(thing, _party.resource(thing) + count)
	else:
		_works.restore_material(thing, _works.material(thing) + count)


## The gold [param kills] average kills are worth, with the gold upgrades.
func _worth(kills: int) -> int:
	var each: float = _expedition.travel.kill_gold()
	var grown: float = _party.upgrades.multiplier(UpgradeDef.Stat.GOLD)
	return maxi(roundi(kills * each * grown), 1)


## Draws a visit's offers, by weight, no two wanting the same thing.
func _draw_offers(tick: int) -> void:
	_clear()
	var rng: SimRng = SimRng.new(_seed).fork("trader/%d" % tick)
	var choices: Array[StringName] = []
	for id: StringName in Content.trade_ids():
		var def: TradeDef = Content.trade(id)
		if _is_known_here(def.wants) and _is_known_here(def.gives) and _has_use(def.gives):
			choices.append(id)
	for place: int in PLACES:
		if choices.is_empty():
			return
		var chosen: StringName = _draw(rng, choices)
		_offers[place] = chosen
		var wants: StringName = Content.trade(chosen).wants
		choices = choices.filter(
			func(id: StringName) -> bool: return Content.trade(id).wants != wants
		)


static func _draw(rng: SimRng, choices: Array[StringName]) -> StringName:
	var total: int = 0
	for id: StringName in choices:
		total += Content.trade(id).weight
	var roll: int = rng.next_int(1, total)
	for id: StringName in choices:
		roll -= Content.trade(id).weight
		if roll <= 0:
			return id
	return choices[-1]


## True for gold, a resource whose area is open, and a material a built workshop makes.
func _is_known_here(thing: StringName) -> bool:
	if thing == TradeDef.GOLD:
		return true
	for area: StringName in _expedition.travel.open_ids():
		if Content.area(area).resource == thing:
			return true
	for id: StringName in Content.workshop_ids():
		if Content.workshop(id).output == thing and _works.level(id) > 0:
			return true
	return false


## False for a material that only great works take, once every one that takes it is finished.
func _has_use(thing: StringName) -> bool:
	for id: StringName in Content.draught_ids():
		if Content.draught(id).material == thing:
			return true
	var taken_by_any: bool = false
	for id: StringName in Content.great_work_ids():
		var def: GreatWorkDef = Content.great_work(id)
		if def.material != thing:
			continue
		taken_by_any = true
		if _works.stage(id) < def.stages():
			return true
	return not taken_by_any
