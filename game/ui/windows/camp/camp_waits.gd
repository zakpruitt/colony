class_name CampWaits
extends RefCounted
## What waits for the player at the camp, counted in one place for the tabs' tags, the Camp
## button's and the Works tab's gold tiles ([ShopWindow]): the heroes back with a haul, the works
## with something to do and the requests done.
##
## [method refresh], called every frame, counts again only after an event that can have moved a
## count ([method hear], [method hear_board]), or as the gold for a first level comes or goes, of
## which no event tells. A still frame counts nothing.

## The heroes back, and the requests done.
var heroes: int = 0
var requests: int = 0
## The works that wait ([method work_waits]), in the order of the Works tab's row.
var works: Array[StringName] = []
## Whether an event heard may have moved what waits at the fire and the works, and on the board.
var stale: bool = true
var board_stale: bool = true
## How many times the first two, and the requests, were counted.
var counted: int = 0
var board_counted: int = 0

var _simulation: Simulation
## False with no world to hear events from: every frame then counts.
var _hears: bool = false
## Every work, in the order of the Works tab's row, asked for once: content is loaded once and
## never changes while the game runs, so it cannot go stale.
var _order: Array[StringName] = []
## The workshops not built yet, as last counted.
var _unbuilt: Array[StringName] = []
## The places in [method Content.resource_ids] of the resources a workshop's batch takes: a gain
## of one of them can let a batch be queued.
var _batch_inputs: Array[int] = []


func setup(simulation: Simulation, hears: bool) -> void:
	_simulation = simulation
	_hears = hears
	_order = WorksTab.order()
	var resources: Array[StringName] = Content.resource_ids()
	for id: StringName in Content.workshop_ids():
		for input: StringName in Content.workshop(id).inputs:
			var place: int = resources.find(input)
			if place >= 0 and not _batch_inputs.has(place):
				_batch_inputs.append(place)


## True while work [param id] has something for the player to do: a workshop that can be built for
## the gold held, or stands idle with a batch's worth in the purse; a draught that can be poured;
## a great work whose next stage can be paid for.
static func work_waits(simulation: Simulation, id: StringName) -> bool:
	if id == DraughtsPanel.ID:
		return DraughtWords.waits(simulation)
	var at: Works = simulation.works
	if Content.great_work_ids().has(id):
		return at.can_raise(id)
	if at.level(id) == 0:
		return at.can_build(id)
	return at.idle(id) and at.can_queue(id)


## Notes that [param event] may have moved what waits at the fire or the works.
func hear(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.RESOURCE_GAINED and not _batch_inputs.has(event.target_id):
		return
	stale = true


## Notes that an event of the board's may have moved the requests done.
func hear_board() -> void:
	board_stale = true


## Counts again what may have moved.
func refresh() -> void:
	if stale or _build_moved():
		_count()
	if board_stale:
		board_stale = not _hears
		board_counted += 1
		requests = _simulation.requests.waiting()


func _count() -> void:
	stale = not _hears
	counted += 1
	heroes = _simulation.gathering.waiting()
	works.clear()
	_unbuilt.clear()
	for id: StringName in _order:
		if work_waits(_simulation, id):
			works.append(id)
	for id: StringName in Content.workshop_ids():
		if _simulation.works.level(id) == 0:
			_unbuilt.append(id)


## True when a workshop not built can be paid for and could not as last counted, or the reverse.
func _build_moved() -> bool:
	for id: StringName in _unbuilt:
		if _simulation.works.can_build(id) != works.has(id):
			return true
	return false
