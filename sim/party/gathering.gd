class_name Gathering
extends RefCounted
## Benched heroes sent on gathering trips ([TripDef]) to open areas. A field of [Simulation] with
## its own queue, as [Roster] is: a command waits for the next step, which applies it.
##
## A trip's haul of the area's resource is fixed as it starts, by the hero's level then. It runs
## on ticks, whatever the party does; on the tick its length ends the hero is back, and the haul
## waits with it, never lost, until it is collected. One called home before it has gathered anything
## has nothing to wait with: its trip is over. A hero with a trip stays on the bench, as a benched
## hero in every other way, but is not swapped in ([method Roster.swap]).
##
## The colony has [constant PACKS] packs, and a trip takes one until its haul is collected: what the
## game's prices are fitted to is what three heroes bring, however many wait at camp.
##
## A class's knack ([member HeroClassDef.knack]) adds a quarter to a haul from its area. On the tick
## a trip ends it takes a tale ([TaleDef]), and one that ran its whole length may turn up a find
## ([FindDef]) with its [member TripDef.find_chance]; both are drawn from a stream of the game's
## seed, the hero's class and that tick, which nothing else draws from. The find is given with the
## haul when it is collected.

enum State { NONE, OUT, BACK }
enum Asked { SEND, CALL_HOME, COLLECT }

## How many heroes may have a trip at a time, out or back with a haul.
const PACKS: int = 3
## The level at which a hero brings back a trip's whole [member TripDef.haul].
const HAUL_LEVEL: int = 50
## A hero sent to its class's knack area brings this over [constant KNACK_DENOMINATOR] of the haul.
const KNACK_NUMERATOR: int = 5
const KNACK_DENOMINATOR: int = 4

var _party: Party
var _expedition: Expedition
## The camp, told of each haul collected so it marks the resource gathered.
var _camp: Camp
## The works, whose store a find of material goes into.
var _works: Works
## The game's seed, which each trip's draws are forked from.
var _seed: int
## The roster, weakly: it holds this to refuse a swap naming a hero with a trip.
var _roster: WeakRef
## Each hero's trip, by hero id.
var _trips: Dictionary[int, Trip] = {}
## Commands asked for and not yet applied, in order: [kind, hero id, area id, trip id].
var _asked: Array[Array] = []
## How many of [member _trips] are out: the steps with none do no work.
var _out: int = 0
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


## One hero's trip.
class Trip:
	var area: StringName
	var trip: StringName
	## Ticks until the hero is back; 0 once back.
	var ticks_left: int
	## The whole haul while out; what waits once back.
	var haul: int
	var back: bool = false
	## What it found ([FindDef] id) and how much, fixed as it ended; &"" and 0 for nothing.
	var find: StringName = &""
	var find_amount: int = 0
	## Its tale's [TaleDef] id, drawn as it ended; &"" for none.
	var tale: StringName = &""

	func _init(
		area_id: StringName, trip_id: StringName, left: int, haul_in: int, is_back: bool
	) -> void:
		area = area_id
		trip = trip_id
		ticks_left = left
		haul = haul_in
		back = is_back


func _init(
	party: Party, expedition: Expedition, roster: Roster, camp: Camp, works: Works, seed_value: int
) -> void:
	_party = party
	_expedition = expedition
	_camp = camp
	_works = works
	_seed = seed_value
	_roster = weakref(roster)
	_none.make_read_only()


## Asks to send benched hero [param hero_id] to area [param area_id] on trip [param trip_id], on
## the next step, with [constant SimEvent.Kind.TRIP_STARTED]. Nothing happens unless a pack is free
## then, the hero is benched, has no trip and is named in no waiting swap, the area is open and the
## trip exists.
func send(hero_id: int, area_id: StringName, trip_id: StringName) -> void:
	_asked.append([Asked.SEND, hero_id, area_id, trip_id])


## Asks to end hero [param hero_id]'s trip on the next step, if it is out, with
## [constant SimEvent.Kind.TRIP_ENDED]: its haul is cut to the share of the trip it was out. Cut
## to 0, the hero has no trip after.
func call_home(hero_id: int) -> void:
	_asked.append([Asked.CALL_HOME, hero_id, &"", &""])


## Asks to give the party hero [param hero_id]'s haul on the next step, if it is back, with
## [constant SimEvent.Kind.TRIP_COLLECTED]; the hero has no trip after.
func collect(hero_id: int) -> void:
	_asked.append([Asked.COLLECT, hero_id, &"", &""])


func state_of(hero_id: int) -> State:
	var trip: Trip = _trips.get(hero_id)
	if trip == null:
		return State.NONE
	return State.BACK if trip.back else State.OUT


## The area and trip of the hero's trip; &"" with none.
func area_of(hero_id: int) -> StringName:
	var trip: Trip = _trips.get(hero_id)
	return trip.area if trip != null else &""


func trip_of(hero_id: int) -> StringName:
	var trip: Trip = _trips.get(hero_id)
	return trip.trip if trip != null else &""


## Ticks until the hero is back; 0 when back or with no trip.
func ticks_left(hero_id: int) -> int:
	var trip: Trip = _trips.get(hero_id)
	return trip.ticks_left if trip != null else 0


## What the trip brings: the whole haul while out, what waits when back; 0 with no trip.
func haul_of(hero_id: int) -> int:
	var trip: Trip = _trips.get(hero_id)
	return trip.haul if trip != null else 0


## What a trip started now to [param area_id] would bring: [member TripDef.haul] times (50 + the
## hero's level) / 100, rounded down, then times [constant KNACK_NUMERATOR] /
## [constant KNACK_DENOMINATOR], rounded down, when the hero's class has a knack for the area; 0
## for an unknown hero or trip. Without an area, no knack is counted.
func haul_for(hero_id: int, trip_id: StringName, area_id: StringName = &"") -> int:
	var hero: Hero = _party.hero(hero_id)
	var def: TripDef = Content.trip(trip_id)
	if hero == null or def == null:
		return 0
	var haul: int = def.haul * (HAUL_LEVEL + hero.level) / 100
	if has_knack(hero_id, area_id):
		haul = haul * KNACK_NUMERATOR / KNACK_DENOMINATOR
	return haul


## True when the hero's class has a knack for the area.
func has_knack(hero_id: int, area_id: StringName) -> bool:
	var hero: Hero = _party.hero(hero_id)
	return hero != null and area_id != &"" and hero.def().knack == area_id


## The [FindDef] id the hero is back with; &"" for nothing, while out and with no trip.
func find_of(hero_id: int) -> StringName:
	var trip: Trip = _trips.get(hero_id)
	return trip.find if trip != null else &""


## How much the hero's find gives: the gold, the extra haul or the material's count, fixed as the
## trip ended; 0 for no find.
func find_amount_of(hero_id: int) -> int:
	var trip: Trip = _trips.get(hero_id)
	return trip.find_amount if trip != null else 0


## The [TaleDef] id of the hero's ended trip; &"" for none, while out and with no trip.
func tale_of(hero_id: int) -> StringName:
	var trip: Trip = _trips.get(hero_id)
	return trip.tale if trip != null else &""


## What [method call_home] asked now would leave hero [param hero_id] holding once the next step
## applies it: the haul cut to the share of the trip it will have been out, the step's own tick
## counted (a hero with one tick left comes back whole); 0 with no trip out.
func called_haul(hero_id: int) -> int:
	var trip: Trip = _trips.get(hero_id)
	if trip == null or trip.back:
		return 0
	return _cut(trip, trip.ticks_left - 1)


## How many heroes are back with a haul not collected.
func waiting() -> int:
	return _trips.size() - _out


## True while any hero has a trip.
func any() -> bool:
	return not _trips.is_empty()


## How many heroes have a trip, out or back with a haul: of [constant PACKS], the packs taken.
func packs_out() -> int:
	return _trips.size()


## Gives hero [param hero_id] a trip as a save holds it ([TripSave]), already checked, whatever the
## packs taken; a find and a tale only when back.
func restore(
	hero_id: int,
	area_id: StringName,
	trip_id: StringName,
	left: int,
	haul: int,
	back: bool,
	find: StringName = &"",
	find_amount: int = 0,
	tale: StringName = &""
) -> void:
	var trip := Trip.new(area_id, trip_id, 0 if back else left, haul, back)
	if back:
		trip.find = find
		trip.find_amount = find_amount if find != &"" else 0
		trip.tale = tale
	_trips[hero_id] = trip
	_count_out()


## Called by [method Simulation.step] after [method Roster.apply]: a tick off every trip out (back
## on the tick its length ends), then the commands asked for, in order. Returns the events,
## stamped [param tick]; on a step with nothing done, a shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	var ended: bool = false
	if _out > 0:
		for hero_id: int in _trips:
			var trip: Trip = _trips[hero_id]
			if not trip.back:
				trip.ticks_left -= 1
				ended = ended or trip.ticks_left <= 0
	if not ended and _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	if ended:
		for hero_id: int in _trips:
			var trip: Trip = _trips[hero_id]
			if not trip.back and trip.ticks_left <= 0:
				_end(hero_id, trip, trip.haul, false, tick, events)
	var asked: Array[Array] = _asked
	_asked = []
	for command: Array in asked:
		var hero_id: int = command[1]
		match command[0]:
			Asked.SEND:
				_send(hero_id, command[2] as StringName, command[3] as StringName, tick, events)
			Asked.CALL_HOME:
				var trip: Trip = _trips.get(hero_id)
				if trip != null and not trip.back:
					_end(hero_id, trip, _cut(trip, trip.ticks_left), true, tick, events)
					if trip.haul == 0:
						_trips.erase(hero_id)
			Asked.COLLECT:
				_collect(hero_id, tick, events)
	return events if not events.is_empty() else _none


## [param trip]'s haul cut to the share of its length gone with [param left] ticks left.
static func _cut(trip: Trip, left: int) -> int:
	var length: int = maxi(Content.trip(trip.trip).ticks(), 1)
	var gone: int = clampi(length - left, 0, length)
	return trip.haul * gone / length


## The trips as plain values in hero id order, for the state hash.
func hash_parts() -> Array:
	var parts: Array = []
	for hero_id: int in _sorted_ids():
		var trip: Trip = _trips[hero_id]
		var part: Array = [hero_id, trip.area, trip.trip, trip.ticks_left, trip.haul, trip.back]
		if trip.find != &"" or trip.tale != &"":
			part.append_array([trip.find, trip.find_amount, trip.tale])
		parts.append(part)
	return parts


## The ids of the heroes with a trip, lowest first.
func _sorted_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_trips.keys())
	ids.sort()
	return ids


func _send(
	hero_id: int, area_id: StringName, trip_id: StringName, tick: int, events: Array[SimEvent]
) -> void:
	if not _can_send(hero_id, area_id, trip_id):
		return
	var haul: int = haul_for(hero_id, trip_id, area_id)
	_trips[hero_id] = Trip.new(area_id, trip_id, Content.trip(trip_id).ticks(), haul, false)
	_out += 1
	var place: int = Content.area_ids().find(area_id)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_STARTED, tick, hero_id, place, haul))


func _can_send(hero_id: int, area_id: StringName, trip_id: StringName) -> bool:
	if _trips.has(hero_id) or packs_out() >= PACKS or Content.trip(trip_id) == null:
		return false
	if not _expedition.travel.is_open(area_id):
		return false
	var roster: Roster = _roster.get_ref()
	if roster != null and roster.swap_waits(hero_id):
		return false
	for hero: Hero in _party.bench:
		if hero.id == hero_id:
			return true
	return false


## Hero [param hero_id] is back from [param trip] with [param haul] waiting.
func _end(
	hero_id: int, trip: Trip, haul: int, called: bool, tick: int, events: Array[SimEvent]
) -> void:
	trip.back = true
	trip.ticks_left = 0
	trip.haul = maxi(haul, 0)
	_out -= 1
	_draw(hero_id, trip, called, tick)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_ENDED, tick, hero_id, -1, trip.haul, called))


func _collect(hero_id: int, tick: int, events: Array[SimEvent]) -> void:
	var trip: Trip = _trips.get(hero_id)
	if trip == null or not trip.back:
		return
	_trips.erase(hero_id)
	var find: FindDef = Content.find(trip.find)
	var given: int = TripRules.collected(trip.haul, trip.find, trip.find_amount)
	var resource: StringName = Content.area(trip.area).resource
	_party.set_resource(resource, _party.resource(resource) + given)
	_camp.note_given(resource, given)
	var place: int = Content.resource_ids().find(resource)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_COLLECTED, tick, hero_id, place, given))
	if find == null:
		return
	match find.kind:
		FindDef.Kind.GOLD:
			_party.gold += trip.find_amount
		FindDef.Kind.MATERIAL:
			_works.add_material(TripRules.salvaged(_works), trip.find_amount)
	var found: int = Content.find_ids().find(trip.find)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_FIND, tick, hero_id, found, trip.find_amount))


## On the tick [param trip] ends: its find, if it ran its whole length, then its tale, drawn in
## that order from the hero's own stream for [param tick].
func _draw(hero_id: int, trip: Trip, called: bool, tick: int) -> void:
	var hero: Hero = _party.hero(hero_id)
	var class_id: StringName = hero.class_id if hero != null else &""
	var rng: SimRng = SimRng.new(_seed).fork("trip/%s/%d" % [class_id, tick])
	var def: TripDef = Content.trip(trip.trip)
	if not called and rng.chance(def.find_chance):
		trip.find = FindDef.draw(rng, TripRules.salvaged(_works) != &"")
		trip.find_amount = _find_amount(Content.find(trip.find), trip, def)
	trip.tale = TaleDef.draw(rng, trip.area, class_id, trip.find, called)


## What [param find] found on [param trip] gives, fixed now; 0 for no find.
func _find_amount(find: FindDef, trip: Trip, def: TripDef) -> int:
	if find == null:
		return 0
	match find.kind:
		FindDef.Kind.GOLD:
			return maxi(roundi(find.amount * _expedition.travel.kill_gold()), 1)
		FindDef.Kind.HAUL:
			return maxi(trip.haul * find.amount / 100, 1)
	return maxi(find.amount * (def.game_minutes / FindDef.MATERIAL_MINUTES), 1)


func _count_out() -> void:
	_out = 0
	for hero_id: int in _trips:
		if not _trips[hero_id].back:
			_out += 1
