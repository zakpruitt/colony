class_name Works
extends RefCounted
## The camp's workshops ([WorkshopDef]) and the materials they make. A field of [Simulation] with
## its own queue, as [Gathering] is: a command waits for the next step, which applies it.
##
## A built workshop holds batches up to its level's count, paid for as each is queued. One fires
## at a time, on ticks, whatever the party does; on the tick its length ends its material goes
## into the store and the next batch waiting starts. A batch keeps the length it started with, so
## a level raised while it fires shortens only the next. Nothing waits to be collected.
##
## A great work ([GreatWorkDef]) is raised a stage a command, in order, paid from the store. A
## stage changes nothing the party does.

enum Asked { BUILD, QUEUE, RAISE }

## The stages built of each great work.
var great: GreatWorks = GreatWorks.new()

var _party: Party
var _expedition: Expedition
## Each built workshop, by id.
var _shops: Dictionary[StringName, Shop] = {}
## The materials held, by id; none held is no entry.
var _materials: Dictionary[StringName, int] = {}
## Commands asked for and not yet applied, in order: [kind, id].
var _asked: Array[Array] = []
## How many of [member _shops] hold a batch: the steps with none do no work.
var _firing: int = 0
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


## One built workshop.
class Shop:
	var level: int
	## Batches held, the one firing counted.
	var held: int
	## Ticks until the batch firing is done; 0 when none fires.
	var ticks_left: int
	## Batches fired, for good.
	var fired: int

	func _init(level_in: int, held_in: int, left: int, fired_in: int) -> void:
		level = level_in
		held = held_in
		ticks_left = left if held_in > 0 else 0
		fired = fired_in


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	_none.make_read_only()


## Asks to buy workshop [param workshop_id]'s next level on the next step, with
## [constant SimEvent.Kind.WORKSHOP_BUILT]; nothing happens unless [method can_build] then.
func build(workshop_id: StringName) -> void:
	_asked.append([Asked.BUILD, workshop_id])


## Asks to add one batch to workshop [param workshop_id] on the next step, paid then, with
## [constant SimEvent.Kind.BATCH_QUEUED]; nothing happens unless [method can_queue] then. A batch
## added to an idle workshop starts firing on that step.
func queue(workshop_id: StringName) -> void:
	_asked.append([Asked.QUEUE, workshop_id])


## The level workshop [param workshop_id] is built to; 0 when it is not built.
func level(workshop_id: StringName) -> int:
	var shop: Shop = _shops.get(workshop_id)
	return shop.level if shop != null else 0


## True when the workshop's next level could be bought now: there is one, its area is open and
## the party has the gold.
func can_build(workshop_id: StringName) -> bool:
	var def: WorkshopDef = Content.workshop(workshop_id)
	if def == null or not _expedition.travel.is_open(def.opened_by):
		return false
	var next: int = level(workshop_id)
	return next < def.levels() and _party.gold >= def.level_gold[next]


## True when a batch could be queued now: the workshop is built, holds fewer than its level
## allows and the party has every input.
func can_queue(workshop_id: StringName) -> bool:
	var shop: Shop = _shops.get(workshop_id)
	if shop == null:
		return false
	var def: WorkshopDef = Content.workshop(workshop_id)
	if shop.held >= def.level_holds[shop.level - 1]:
		return false
	for resource: StringName in def.inputs:
		if _party.resource(resource) < def.inputs[resource]:
			return false
	return true


## The batches workshop [param workshop_id] holds, the one firing counted.
func held(workshop_id: StringName) -> int:
	var shop: Shop = _shops.get(workshop_id)
	return shop.held if shop != null else 0


## Ticks until the batch firing is done; 0 when idle or not built.
func ticks_left(workshop_id: StringName) -> int:
	var shop: Shop = _shops.get(workshop_id)
	return shop.ticks_left if shop != null else 0


## True when the workshop is built and holds no batch.
func idle(workshop_id: StringName) -> bool:
	var shop: Shop = _shops.get(workshop_id)
	return shop != null and shop.held == 0


## The batches the workshop has fired, for good.
func fired(workshop_id: StringName) -> int:
	var shop: Shop = _shops.get(workshop_id)
	return shop.fired if shop != null else 0


## How many steps of [member WorkshopDef.finish_at] the batches fired have reached: 0 to 3.
func finish(workshop_id: StringName) -> int:
	var def: WorkshopDef = Content.workshop(workshop_id)
	if def == null:
		return 0
	var count: int = 0
	for at: int in def.finish_at:
		if fired(workshop_id) >= at:
			count += 1
	return count


## How much of material [param material_id] the colony holds.
func material(material_id: StringName) -> int:
	return _materials.get(material_id, 0)


## Asks to build great work [param great_work_id]'s next stage on the next step, paid from the
## store then, with [constant SimEvent.Kind.GREAT_WORK_RAISED]; nothing happens unless
## [method can_raise] then.
func raise(great_work_id: StringName) -> void:
	_asked.append([Asked.RAISE, great_work_id])


## The stages of great work [param great_work_id] built: 0 to its last.
func stage(great_work_id: StringName) -> int:
	return great.stage(great_work_id)


## True when great work [param great_work_id] has a next stage and the store holds its price.
func can_raise(great_work_id: StringName) -> bool:
	var def: GreatWorkDef = Content.great_work(great_work_id)
	if def == null:
		return false
	var next: int = stage(great_work_id)
	return next < def.stages() and material(def.material) >= def.stage_prices[next]


## True once any workshop or great work stage is built: before, the works add nothing to the
## state hash or the save.
func any() -> bool:
	return not _shops.is_empty() or great.any()


## Gives workshop [param workshop_id] the state a save holds ([WorksSave]), already checked.
func restore_workshop(
	workshop_id: StringName, level_in: int, held_in: int, left: int, fired_in: int
) -> void:
	_shops[workshop_id] = Shop.new(level_in, held_in, left, fired_in)
	_count_firing()


## Sets the store of material [param material_id], as a save holds it; never below 0. Play gives and
## takes with [method add_material].
func restore_material(material_id: StringName, count: int) -> void:
	if count <= 0:
		_materials.erase(material_id)
	else:
		_materials[material_id] = count


## Adds [param count] of material [param material_id] to the store at once; a negative count takes.
## Taking more than is held is an error, and takes nothing.
func add_material(material_id: StringName, count: int) -> void:
	var left: int = material(material_id) + count
	if left < 0:
		push_error("Works: %d %s held, %d asked for" % [material(material_id), material_id, -count])
		return
	if left == 0:
		_materials.erase(material_id)
	else:
		_materials[material_id] = left


## The first built workshop of [param works], in [method Content.workshop_ids], that makes material
## [param material_id]; &"" when none does.
static func maker_of(works: Works, material_id: StringName) -> StringName:
	for id: StringName in Content.workshop_ids():
		if Content.workshop(id).output == material_id and works.level(id) > 0:
			return id
	return &""


## Called by [method Simulation.step] after [method Gathering.apply]: a tick off every batch
## firing (fired on the tick its length ends, the next starting then), then the commands asked
## for, in order. Returns the events, stamped [param tick]; on a step with nothing done, a shared
## read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	var ended: bool = false
	if _firing > 0:
		for id: StringName in _shops:
			var shop: Shop = _shops[id]
			if shop.held > 0:
				shop.ticks_left -= 1
				ended = ended or shop.ticks_left <= 0
	if not ended and _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	if ended:
		for id: StringName in _shops:
			var shop: Shop = _shops[id]
			if shop.held > 0 and shop.ticks_left <= 0:
				_fire(id, shop, tick, events)
	var asked: Array[Array] = _asked
	_asked = []
	for command: Array in asked:
		var id: StringName = command[1]
		match command[0]:
			Asked.BUILD:
				_build(id, tick, events)
			Asked.QUEUE:
				_queue(id, tick, events)
			Asked.RAISE:
				_raise(id, tick, events)
	return events if not events.is_empty() else _none


## The workshops in id order, the materials held in id order and the great works built in id
## order, as plain values, for the state hash.
func hash_parts() -> Array:
	var parts: Array = []
	for id: StringName in _sorted(_shops.keys()):
		var shop: Shop = _shops[id]
		parts.append([id, shop.level, shop.held, shop.ticks_left, shop.fired])
	for id: StringName in _sorted(_materials.keys()):
		parts.append([id, _materials[id]])
	parts.append_array(great.hash_parts())
	return parts


static func _sorted(keys: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(keys)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func _build(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_build(id):
		return
	var next: int = level(id)
	_party.gold -= Content.workshop(id).level_gold[next]
	var shop: Shop = _shops.get(id)
	if shop == null:
		_shops[id] = Shop.new(1, 0, 0, 0)
	else:
		shop.level = next + 1
	var place: int = Content.workshop_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.WORKSHOP_BUILT, tick, place, -1, next + 1))


func _queue(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_queue(id):
		return
	var def: WorkshopDef = Content.workshop(id)
	for resource: StringName in def.inputs:
		_party.set_resource(resource, _party.resource(resource) - def.inputs[resource])
	var shop: Shop = _shops[id]
	shop.held += 1
	if shop.held == 1:
		shop.ticks_left = def.batch_ticks(shop.level)
		_firing += 1
	var place: int = Content.workshop_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.BATCH_QUEUED, tick, place, -1, shop.held))


func _raise(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_raise(id):
		return
	var def: GreatWorkDef = Content.great_work(id)
	var next: int = stage(id)
	add_material(def.material, -def.stage_prices[next])
	great.restore(id, next + 1)
	var place: int = Content.great_work_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.GREAT_WORK_RAISED, tick, place, -1, next + 1))


## Workshop [param id]'s batch is done: its material into the store, the next batch started.
func _fire(id: StringName, shop: Shop, tick: int, events: Array[SimEvent]) -> void:
	var def: WorkshopDef = Content.workshop(id)
	shop.held -= 1
	shop.fired += 1
	add_material(def.output, def.amount)
	if shop.held > 0:
		shop.ticks_left = def.batch_ticks(shop.level)
	else:
		shop.ticks_left = 0
		_firing -= 1
	var place: int = Content.workshop_ids().find(id)
	var made: SimEvent = SimEvent.new(SimEvent.Kind.BATCH_FIRED, tick, place, -1, def.amount)
	made.flag = shop.held == 0
	events.append(made)


func _count_firing() -> void:
	_firing = 0
	for id: StringName in _shops:
		if _shops[id].held > 0:
			_firing += 1
