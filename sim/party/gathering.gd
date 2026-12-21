class_name Gathering
extends RefCounted
## Benched heroes sent on gathering trips ([TripDef]) to open areas. A field of [Simulation] with
## its own queue, as [Roster] is: a command waits for the next step, which applies it.
##
## A trip's haul of the area's resource is fixed as it starts, by the hero's level then. It runs
## on ticks, whatever the party does; on the tick its length ends the hero is back, and the haul
## waits with it, never lost, until it is collected. A hero with a trip stays on the bench, as a
## benched hero in every other way, but is not swapped in ([method Roster.swap]).

enum State { NONE, OUT, BACK }
enum Asked { SEND, CALL_HOME, COLLECT }

## The level at which a hero brings back a trip's whole [member TripDef.haul].
const HAUL_LEVEL: int = 50

var _party: Party
var _expedition: Expedition
## The camp, told of each haul collected so it marks the resource gathered.
var _camp: Camp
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

	func _init(
		area_id: StringName, trip_id: StringName, left: int, haul_in: int, is_back: bool
	) -> void:
		area = area_id
		trip = trip_id
		ticks_left = left
		haul = haul_in
		back = is_back


func _init(party: Party, expedition: Expedition, roster: Roster, camp: Camp) -> void:
	_party = party
	_expedition = expedition
	_camp = camp
	_roster = weakref(roster)
	_none.make_read_only()


## Asks to send benched hero [param hero_id] to area [param area_id] on trip [param trip_id], on
## the next step, with [constant SimEvent.Kind.TRIP_STARTED]. Nothing happens unless the hero is
## benched, has no trip and is named in no waiting swap, the area is open and the trip exists.
func send(hero_id: int, area_id: StringName, trip_id: StringName) -> void:
	_asked.append([Asked.SEND, hero_id, area_id, trip_id])


## Asks to end hero [param hero_id]'s trip on the next step, if it is out, with
## [constant SimEvent.Kind.TRIP_ENDED]: its haul is cut to the share of the trip it was out.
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


## What a trip started now would bring: [member TripDef.haul] times (50 + the hero's level) / 100,
## rounded down; 0 for an unknown hero or trip.
func haul_for(hero_id: int, trip_id: StringName) -> int:
	var hero: Hero = _party.hero(hero_id)
	var def: TripDef = Content.trip(trip_id)
	if hero == null or def == null:
		return 0
	return def.haul * (HAUL_LEVEL + hero.level) / 100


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


## Gives hero [param hero_id] a trip as a save holds it ([TripSave]), already checked.
func restore(
	hero_id: int, area_id: StringName, trip_id: StringName, left: int, haul: int, back: bool
) -> void:
	_trips[hero_id] = Trip.new(area_id, trip_id, 0 if back else left, haul, back)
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
		parts.append([hero_id, trip.area, trip.trip, trip.ticks_left, trip.haul, trip.back])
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
	var haul: int = haul_for(hero_id, trip_id)
	_trips[hero_id] = Trip.new(area_id, trip_id, Content.trip(trip_id).ticks(), haul, false)
	_out += 1
	var place: int = Content.area_ids().find(area_id)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_STARTED, tick, hero_id, place, haul))


func _can_send(hero_id: int, area_id: StringName, trip_id: StringName) -> bool:
	if _trips.has(hero_id) or Content.trip(trip_id) == null:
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
	events.append(SimEvent.new(SimEvent.Kind.TRIP_ENDED, tick, hero_id, -1, trip.haul, called))


func _collect(hero_id: int, tick: int, events: Array[SimEvent]) -> void:
	var trip: Trip = _trips.get(hero_id)
	if trip == null or not trip.back:
		return
	_trips.erase(hero_id)
	var resource: StringName = Content.area(trip.area).resource
	_party.set_resource(resource, _party.resource(resource) + trip.haul)
	_camp.note_given(resource, trip.haul)
	var place: int = Content.resource_ids().find(resource)
	events.append(SimEvent.new(SimEvent.Kind.TRIP_COLLECTED, tick, hero_id, place, trip.haul))


func _count_out() -> void:
	_out = 0
	for hero_id: int in _trips:
		if not _trips[hero_id].back:
			_out += 1
