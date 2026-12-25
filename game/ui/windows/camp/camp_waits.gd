class_name CampWaits
extends RefCounted
## What waits for the player at the camp, counted in one place for the tabs' tags, the Camp
## button's and the Works tab's gold tiles ([ShopWindow]): the heroes back with a haul, the works
## with something to do and the requests done.
##
## Nothing it counts moves but in a step of the simulation, so [method refresh], called every
## frame, counts again when the tick is not the one it last counted at, and asks nothing otherwise.

## The heroes back, and the requests done.
var heroes: int = 0
var requests: int = 0
## The works that wait ([method work_waits]), in the order of the Works tab's row.
var works: Array[StringName] = []
## How many times what waits was counted.
var counted: int = 0

var _simulation: Simulation
## The simulation's tick at the last count; -1 before the first.
var _counted_at: int = -1
## Every work, in the order of the Works tab's row, asked for once: content is loaded once and
## never changes while the game runs, so it cannot go stale.
var _order: Array[StringName] = []


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_order = WorksTab.order()


## True while work [param id] has something for the player to do: a workshop that can be built for
## the gold held, or stands idle with a batch's worth in the purse while something still takes what
## it makes; a draught that can be poured; a great work whose next stage can be paid for.
static func work_waits(simulation: Simulation, id: StringName) -> bool:
	if id == DraughtsPanel.ID:
		return DraughtWords.waits(simulation)
	var at: Works = simulation.works
	if Content.great_work_ids().has(id):
		return at.can_raise(id)
	if at.level(id) == 0:
		return at.can_build(id)
	if not at.idle(id) or not at.can_queue(id):
		return false
	return simulation.trader.has_use(Content.workshop(id).output)


## Counts what waits, if the simulation has stepped since the last count.
func refresh() -> void:
	if _simulation.tick == _counted_at:
		return
	_counted_at = _simulation.tick
	counted += 1
	heroes = _simulation.gathering.waiting()
	requests = _simulation.requests.waiting()
	works.clear()
	for id: StringName in _order:
		if work_waits(_simulation, id):
			works.append(id)
