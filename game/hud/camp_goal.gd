class_name CampGoal
extends RefCounted
## The one goal about the Camp: the next workshop level or great work stage to build, how much of
## its price is held, and what to do about it. [Goals] places it among the others and
## [ShopWindow] opens it. It reads the simulation and keeps nothing.

const HUNDRED: int = 100


## The goal to show now, or null when nothing is left to build or nothing can be built yet. One
## that can be paid for comes first, then a workshop not built, then the largest share held;
## among equals the first in the content's order, workshops before great works.
static func next(simulation: Simulation) -> Goals.Goal:
	var best: StringName = &""
	var most: float = -1.0
	for id: StringName in ids():
		var held: float = share(simulation, id)
		if held < 0.0:
			continue
		var rank: float = held
		if held >= 1.0:
			rank = 3.0
		elif _built(simulation, id) == 0 and Content.workshop(id) != null:
			rank = 2.0
		if rank > most:
			most = rank
			best = id
	return _goal(simulation, best) if best != &"" else null


## Every workshop's id, then every great work's.
static func ids() -> Array[StringName]:
	var all: Array[StringName] = Content.workshop_ids().duplicate()
	all.append_array(Content.great_work_ids())
	return all


## The share of [param id]'s next price held, 0 to 1; -1 when it has no next or cannot be begun.
static func share(simulation: Simulation, id: StringName) -> float:
	var price: int = _price(simulation, id)
	if price <= 0:
		return -1.0
	return clampf(float(_held(simulation, id)) / price, 0.0, 1.0)


## A number that changes when the goal's words or its bar's hundredth would, for [param id].
static func reading(simulation: Simulation, id: StringName) -> int:
	return _built(simulation, id) * HUNDRED * 10 + floori(share(simulation, id) * float(HUNDRED))


## True when what [param goal] asks for stands.
static func is_done(simulation: Simulation, goal: Goals.Goal) -> bool:
	return _built(simulation, goal.work) >= goal.target


## True when [param goal] can be paid for now.
static func is_payable(goal: Goals.Goal) -> bool:
	return goal.kind == Goals.Kind.CAMP and goal.progress < 0.0


static func _built(simulation: Simulation, id: StringName) -> int:
	if Content.workshop(id) != null:
		return simulation.works.level(id)
	return simulation.works.stage(id)


## What [param id]'s next level or stage costs; 0 when there is none or it cannot be begun.
static func _price(simulation: Simulation, id: StringName) -> int:
	var built: int = _built(simulation, id)
	var shop: WorkshopDef = Content.workshop(id)
	if shop != null:
		var may: bool = simulation.expedition.travel.is_open(shop.opened_by)
		return shop.level_gold[built] if may and built < shop.levels() else 0
	var work: GreatWorkDef = Content.great_work(id)
	var maker: WorkshopDef = _maker(work.material)
	var made: bool = maker != null and simulation.works.level(maker.id) > 0
	return work.stage_prices[built] if made and built < work.stages() else 0


static func _held(simulation: Simulation, id: StringName) -> int:
	if Content.workshop(id) != null:
		return simulation.party.gold
	return simulation.works.material(Content.great_work(id).material)


## The workshop that makes [param material], or null.
static func _maker(material: StringName) -> WorkshopDef:
	for id: StringName in Content.workshop_ids():
		if Content.workshop(id).output == material:
			return Content.workshop(id)
	return null


static func _goal(simulation: Simulation, id: StringName) -> Goals.Goal:
	var built: int = _built(simulation, id)
	var held: float = share(simulation, id)
	var shop: WorkshopDef = Content.workshop(id)
	var work: GreatWorkDef = Content.great_work(id)
	var called: String = shop.display_name if shop != null else work.display_name
	var part: String = shop.level_names[built] if shop != null else work.stage_names[built]
	var paid_in: String = "gold" if shop != null else Content.material(work.material).plural
	var first: bool = shop != null and built == 0
	var goal := Goals.Goal.new(
		"build/%s/%d" % [id, built + 1],
		Goals.Kind.CAMP,
		"Build the %s" % called if first else "%s: %s" % [called, part],
		-1.0 if held >= 1.0 else held,
		"%s %s" % [UiFormat.group_thousands(_price(simulation, id)), paid_in],
		_hint(work, held >= 1.0)
	)
	goal.work = id
	goal.target = built + 1
	goal.done = "Goal: built the %s" % called if first else "Goal: %s, %s" % [called, part]
	return goal


static func _hint(work: GreatWorkDef, payable: bool) -> String:
	if payable:
		return "The colony has what it costs: build it at the Camp (%s)." % _key()
	if work == null:
		return "Built at the Camp (%s) once the party has the gold." % _key()
	var maker: WorkshopDef = _maker(work.material)
	return (
		"The %s at the Camp (%s) makes %s."
		% [maker.display_name, _key(), Content.material(work.material).plural]
	)


static func _key() -> String:
	return KeyBook.label(ShopWindow.ID)
