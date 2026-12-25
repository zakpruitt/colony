class_name Requests
extends RefCounted
## The camp's notice board: [constant PLACES] requests ([RequestDef]), each a small job for the
## party in one area, paid when the player hands it in. A field of [Simulation] with its own
## queue, as [Draughts] is: a hand-in or a take-down waits for the next step, which applies it.
##
## The board is shut until a guardian is first beaten; it then opens, and an empty place whose
## wait is over takes a request drawn by weight from those not on it, in the area the party is
## in two times in three ([method _area_for]). A posted request counts what the step's events say
## happened in its area, from the step after it is posted, up to its count; done, it waits to be
## handed in for any length of time.

## How many requests the board holds.
const PLACES: int = 3
## Game minutes a place stays empty after a request is handed in, and after one is taken down.
const PAID_MINUTES: int = 60
const DISMISSED_MINUTES: int = 180
## A request is posted in the area the party is in this many times in
## [constant OWN_AREA_DENOMINATOR], when that area can take it.
const OWN_AREA_NUMERATOR: int = 2
const OWN_AREA_DENOMINATOR: int = 3
## Game minutes an empty place waits before it tries again when no request could be drawn.
const RETRY_MINUTES: int = 60

const _HAND_IN: int = 0
const _DISMISS: int = 1

var _party: Party
var _expedition: Expedition
var _works: Works
## The game's seed, which each draw is forked from.
var _seed: int
var _open: bool = false
## Per place: the request posted (&"" for none), its area, how far it is, and the ticks until an
## empty place fills.
var _ids: Array[StringName] = []
var _areas: Array[StringName] = []
var _progress: Array[int] = []
var _waits: Array[int] = []
## Hand-ins and take-downs asked for and not yet applied, in order: [what, place].
var _asked: Array[Vector2i] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party, expedition: Expedition, works: Works, seed_value: int) -> void:
	_party = party
	_expedition = expedition
	_works = works
	_seed = seed_value
	_none.make_read_only()
	for place: int in PLACES:
		_ids.append(&"")
		_areas.append(&"")
		_progress.append(0)
		_waits.append(0)


## Asks to hand in the request at [param place] on the next step: if it is done then, its reward
## is paid, with [constant SimEvent.Kind.REQUEST_PAID], and the place waits
## [constant PAID_MINUTES]. Otherwise nothing happens.
func hand_in(place: int) -> void:
	_asked.append(Vector2i(_HAND_IN, place))


## Asks to take down the request at [param place] on the next step: if one not done is there
## then, the place is emptied, with [constant SimEvent.Kind.REQUEST_DISMISSED], and waits
## [constant DISMISSED_MINUTES]. Otherwise nothing happens.
func dismiss(place: int) -> void:
	_asked.append(Vector2i(_DISMISS, place))


## True once a guardian has been beaten and the board has opened.
func is_open() -> bool:
	return _open


## The request at [param place]; &"" when the place is empty.
func request_at(place: int) -> StringName:
	return _ids[place] if _has(place) else &""


## The area of the request at [param place]; &"" when the place is empty.
func area_at(place: int) -> StringName:
	return _areas[place] if _has(place) else &""


## How far the request at [param place] is, up to its count; 0 when the place is empty.
func progress_at(place: int) -> int:
	return _progress[place] if _has(place) else 0


## True when the request at [param place] has reached its count and waits to be handed in.
func done_at(place: int) -> bool:
	if not _has(place):
		return false
	return _progress[place] >= Content.request(_ids[place]).count


## The ticks until the empty [param place] fills; 0 for a place with a request.
func wait_at(place: int) -> int:
	return _waits[place] if place >= 0 and place < PLACES and _ids[place] == &"" else 0


## The gold handing in the request at [param place] would pay now: its kills' worth at the
## best of the open areas' safe stages ([method AreaTravel.kill_gold]), wherever the party stands,
## grown by the gold upgrades and the mastery of the request's own area, as a cache's gold is by
## its area's. 0 when the place is empty.
func gold_at(place: int) -> int:
	if not _has(place):
		return 0
	var def: RequestDef = Content.request(_ids[place])
	var base: int = maxi(roundi(def.gold_kills * _expedition.travel.kill_gold()), 1)
	var grown: float = (
		_party.upgrades.multiplier(UpgradeDef.Stat.GOLD) * _expedition.mastery.bonus(_areas[place])
	)
	return roundi(base * grown)


## How many requests are done and not handed in.
func waiting() -> int:
	var count: int = 0
	for place: int in PLACES:
		if done_at(place):
			count += 1
	return count


## The board as plain values, for the state hash.
func hash_parts() -> Array:
	return ["requests", _open, _ids, _areas, _progress, _waits]


## Gives [param place] the state a save holds ([RequestSave]), already checked, and opens the
## board: request [param id] (&"" for none) in [param area], [param progress] along, or empty for
## [param wait] more ticks.
func restore(place: int, id: StringName, area: StringName, progress: int, wait: int) -> void:
	_open = true
	_ids[place] = id
	_areas[place] = area if id != &"" else &""
	_progress[place] = progress if id != &"" else 0
	_waits[place] = wait if id == &"" else 0


## Opens the board with its places empty and waiting for nothing: they fill on the next step.
## Nothing when it is open.
func open_board() -> void:
	_open = true


## Called by [method Simulation.step] with the events the expedition stepped this tick, after it
## stepped: opens the board once a guardian is beaten, a tick off each empty place's wait, then
## the hand-ins and take-downs asked for, in order, then what [param events] count, then a request
## drawn for each empty place whose wait is over. Returns the events, stamped [param tick]; on a
## step with nothing done, a shared read-only empty list.
func apply(tick: int, events: Array[SimEvent]) -> Array[SimEvent]:
	if not _open:
		if _expedition.travel.guardians_beaten.is_empty():
			_asked.clear()
			return _none
		_open = true
	var told: Array[SimEvent] = _none
	for place: int in PLACES:
		if _ids[place] == &"" and _waits[place] > 0:
			_waits[place] -= 1
	if not _asked.is_empty():
		told = []
		var asked: Array[Vector2i] = _asked
		_asked = []
		for each: Vector2i in asked:
			_answer(each.x, each.y, tick, told)
	for event: SimEvent in events:
		var kind: int = _kind_of(event)
		if kind >= 0:
			told = _count(kind as RequestDef.Kind, tick, told)
	for place: int in PLACES:
		if _ids[place] == &"" and _waits[place] <= 0:
			told = _post(place, tick, told)
	return told


## True when [param place] is a place on the board and holds a request.
func _has(place: int) -> bool:
	return place >= 0 and place < PLACES and _ids[place] != &""


## The kind of request [param event] counts for; -1 for none.
static func _kind_of(event: SimEvent) -> int:
	match event.kind:
		SimEvent.Kind.DIED:
			return RequestDef.Kind.KILLS if event.source_id >= Expedition.FIRST_MONSTER_ID else -1
		SimEvent.Kind.CHAMPION_SLAIN:
			return RequestDef.Kind.CHAMPIONS
		SimEvent.Kind.CACHE_OPENED:
			return RequestDef.Kind.CACHES
		SimEvent.Kind.QUEST_DONE:
			return RequestDef.Kind.QUESTS
		SimEvent.Kind.GUARDIAN_SLAIN:
			return RequestDef.Kind.GUARDIAN
	return -1


## Answers a hand-in or a take-down ([param what]) of [param place], adding its event to
## [param told].
func _answer(what: int, place: int, tick: int, told: Array[SimEvent]) -> void:
	if not _has(place):
		return
	var def: RequestDef = Content.request(_ids[place])
	var index: int = Content.request_ids().find(def.id)
	var done: bool = done_at(place)
	if what == _HAND_IN and done:
		var gold: int = gold_at(place)
		_party.gold += gold
		if def.material != &"":
			_works.restore_material(
				def.material, _works.material(def.material) + def.material_count
			)
		_empty(place, PAID_MINUTES)
		told.append(SimEvent.new(SimEvent.Kind.REQUEST_PAID, tick, place, index, gold))
	elif what == _DISMISS and not done:
		_empty(place, DISMISSED_MINUTES)
		told.append(SimEvent.new(SimEvent.Kind.REQUEST_DISMISSED, tick, place, index, 0))


## Counts one thing of [param kind] for each request of that kind in the area the party is in,
## not yet done. Returns [param told], a new list when it was the shared empty one and something
## was done.
func _count(kind: RequestDef.Kind, tick: int, told: Array[SimEvent]) -> Array[SimEvent]:
	var here: StringName = _expedition.place
	for place: int in PLACES:
		if not _has(place) or _areas[place] != here:
			continue
		var def: RequestDef = Content.request(_ids[place])
		if def.kind != kind or _progress[place] >= def.count:
			continue
		_progress[place] += 1
		if _progress[place] >= def.count:
			if told.is_read_only():
				told = []
			var index: int = Content.request_ids().find(def.id)
			told.append(SimEvent.new(SimEvent.Kind.REQUEST_DONE, tick, place, index, 0))
	return told


## Empties [param place] for [param minutes] game minutes.
func _empty(place: int, minutes: int) -> void:
	_ids[place] = &""
	_areas[place] = &""
	_progress[place] = 0
	_waits[place] = minutes * 60 * Simulation.TICKS_PER_SECOND


## Draws a request and its area for the empty [param place] from the game's seed, the place and
## the tick. When none can be drawn the place waits [constant RETRY_MINUTES]. Returns
## [param told] as [method _count] does.
func _post(place: int, tick: int, told: Array[SimEvent]) -> Array[SimEvent]:
	var rng: SimRng = SimRng.new(_seed).fork("request/%d/%d" % [place, tick])
	var open: Array[StringName] = _expedition.travel.open_ids()
	var beaten: Array[StringName] = []
	for area: StringName in open:
		if _expedition.travel.is_beaten(area):
			beaten.append(area)
	var choices: Array[StringName] = []
	var total: int = 0
	for id: StringName in Content.request_ids():
		var def: RequestDef = Content.request(id)
		if _ids.has(id) or not _made(def.material):
			continue
		if def.kind == RequestDef.Kind.GUARDIAN and beaten.is_empty():
			continue
		choices.append(id)
		total += def.weight
	if choices.is_empty() or open.is_empty():
		_waits[place] = RETRY_MINUTES * 60 * Simulation.TICKS_PER_SECOND
		return told
	var roll: int = rng.next_int(1, total)
	var chosen: StringName = choices[-1]
	for id: StringName in choices:
		roll -= Content.request(id).weight
		if roll <= 0:
			chosen = id
			break
	var areas: Array[StringName] = (
		beaten if Content.request(chosen).kind == RequestDef.Kind.GUARDIAN else open
	)
	_ids[place] = chosen
	_areas[place] = _area_for(rng, areas)
	_progress[place] = 0
	_waits[place] = 0
	if told.is_read_only():
		told = []
	var index: int = Content.request_ids().find(chosen)
	told.append(SimEvent.new(SimEvent.Kind.REQUEST_POSTED, tick, place, index, 0))
	return told


## The area a request is posted in, drawn from [param rng] among [param areas], those that can
## take it: the party's own [constant OWN_AREA_NUMERATOR] times in [constant OWN_AREA_DENOMINATOR]
## when it is one of them, else one of the others evenly; evenly from all when it is not.
func _area_for(rng: SimRng, areas: Array[StringName]) -> StringName:
	var here: StringName = _expedition.place
	if not areas.has(here):
		return areas[rng.next_int(0, areas.size() - 1)]
	var others: Array[StringName] = areas.duplicate()
	others.erase(here)
	if others.is_empty() or rng.next_int(1, OWN_AREA_DENOMINATOR) <= OWN_AREA_NUMERATOR:
		return here
	return others[rng.next_int(0, others.size() - 1)]


## True when [param material] is none, or a built workshop makes it.
func _made(material: StringName) -> bool:
	if material == &"":
		return true
	for id: StringName in Content.workshop_ids():
		if Content.workshop(id).output == material and _works.level(id) > 0:
			return true
	return false
