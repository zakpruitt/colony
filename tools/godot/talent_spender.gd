class_name TalentSpender
extends RefCounted
## The headless run's way of spending talent and paragon points, for
## `python tools/dev.py sim --spend-talents`, `python tools/dev.py parties` and the tests that
## compare it: each hero takes the first node of [method AbilityTree.open] on each point, and puts
## every paragon point into Power.


## Asks [param sim] to spend every point each hero has: one talent command per unspent talent
## point (the first open node) and one Power command per paragon point. Call it before a step; the
## commands apply on that step.
static func spend(sim: Simulation) -> void:
	for hero: Hero in sim.party.heroes:
		for node: StringName in _nodes_next(hero):
			sim.training.take_talent(hero.id, node)
		for point: int in hero.paragon.points():
			sim.training.spend_paragon(hero.id, TrainingDef.Stat.POWER)


## Spends every point of [param hero], who is in no simulation, at once.
static func spend_alone(hero: Hero) -> void:
	hero.set_talents(hero.talents() + _nodes_next(hero))
	hero.paragon.spend(TrainingDef.Stat.POWER, hero.paragon.points())


## The node each unspent talent point of [param hero] goes to, in order.
static func _nodes_next(hero: Hero) -> Array[StringName]:
	var taking: Array[StringName] = hero.talents()
	var next: Array[StringName] = []
	for point: int in hero.talent_points():
		var open: Array[StringName] = AbilityTree.open(hero.def(), taking)
		if open.is_empty():
			break
		taking.append(open[0])
		next.append(open[0])
	return next
