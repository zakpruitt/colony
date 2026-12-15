extends ColonyTest
## Spec 220's R4 in the simulation: several paragon points put into a stat with one command, as
## many as the hero has up to the count asked, and one event for them.


func _paragon_events(sim: Simulation) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for event: SimEvent in sim.drain_events():
		if event.kind == SimEvent.Kind.PARAGON_SPENT:
			found.append(event)
	return found


func test_spend_many_paragon_points() -> void:
	var sim := Simulation.new(1)
	var hero: Hero = sim.party.heroes[0]
	raise(hero, AbilityTree.last_paying_level() + 25)
	sim.drain_events()
	assert_eq(hero.paragon.points(), 25, "setup: 25 points")
	sim.training.spend_paragon(hero.id, TrainingDef.Stat.POWER, 10)
	sim.step()
	var spent: Array[SimEvent] = _paragon_events(sim)
	assert_eq(hero.paragon.points(), 15, "ten went in")
	assert_eq(hero.paragon.rank(TrainingDef.Stat.POWER), 10, "the rank ten higher")
	assert_eq(spent.size(), 1, "one event")
	if spent.size() == 1:
		assert_eq(spent[0].amount, 10, "its value the rank after")
		assert_eq(spent[0].source_id, hero.id, "the hero's")
	# Fewer left than asked: all of them.
	hero.paragon.set_rank(TrainingDef.Stat.TOUGHNESS, 11)
	assert_eq(hero.paragon.points(), 4, "setup: 4 left")
	sim.training.spend_paragon(hero.id, TrainingDef.Stat.QUICKNESS, 10)
	sim.step()
	spent = _paragon_events(sim)
	assert_eq(hero.paragon.points(), 0, "all four went in")
	assert_eq(hero.paragon.rank(TrainingDef.Stat.QUICKNESS), 4, "four higher")
	assert_eq(spent.size(), 1, "one event")
	if spent.size() == 1:
		assert_eq(spent[0].amount, 4, "the rank after")
	# None left: nothing, and no event.
	sim.training.spend_paragon(hero.id, TrainingDef.Stat.POWER, 10)
	sim.step()
	assert_eq(_paragon_events(sim).size(), 0, "no event with none")
	assert_eq(hero.paragon.rank(TrainingDef.Stat.POWER), 10, "nothing changes")
	# One by default, as before.
	raise(hero, AbilityTree.last_paying_level() + 27)
	sim.drain_events()
	sim.training.spend_paragon(hero.id, TrainingDef.Stat.POWER)
	sim.step()
	assert_eq(hero.paragon.rank(TrainingDef.Stat.POWER), 11, "one by default")
	# Paragon.spend says how many went in.
	assert_eq(hero.paragon.spend(TrainingDef.Stat.POWER, 5), 1, "one was left")
	assert_eq(hero.paragon.spend(TrainingDef.Stat.POWER, 5), 0, "none left")
	assert_eq(hero.paragon.spend(TrainingDef.Stat.POWER, 0), 0, "none asked")
