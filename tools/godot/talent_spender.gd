class_name TalentSpender
extends RefCounted
## The headless run's way of spending talent and paragon points, for
## `python tools/dev.py sim --spend-talents` and the tests that compare it: each hero takes the
## first node of [method AbilityTree.open] on each point, and puts every paragon point into Power.


## Asks [param sim] to spend every point each hero has: one talent command per unspent talent
## point (the first open node) and one Power command per paragon point. Call it before a step; the
## commands apply on that step.
static func spend(sim: Simulation) -> void:
	for hero: Hero in sim.party.heroes:
		var taking: Array[StringName] = hero.talents()
		for point: int in hero.talent_points():
			var open: Array[StringName] = AbilityTree.open(hero.def(), taking)
			if open.is_empty():
				break
			taking.append(open[0])
			sim.training.take_talent(hero.id, open[0])
		for point: int in hero.paragon.points():
			sim.training.spend_paragon(hero.id, TrainingDef.Stat.POWER)
