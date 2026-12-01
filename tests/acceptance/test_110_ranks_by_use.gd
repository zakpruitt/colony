extends ColonyTest
## Acceptance test for specs/110-skill-paths-ranks-by-use/spec.md, the check of it that is not
## about path ranks: a headless run that spends talents is deterministic. Path ranks went with
## spec 139; R7 and R10 are tools/tests/godot/test_110_capstone_in_fair_time.py.

const SEED: int = 110

# --- R8 ------------------------------------------------------------------------


func test_r8_deterministic_and_hash_kept() -> void:
	var runs: Array[Simulation] = []
	for i: int in 2:
		var sim := Simulation.new(SEED)
		for tick: int in ticks_in(8 * 60.0):
			TalentSpender.spend(sim)
			sim.step()
			sim.drain_events()
		runs.append(sim)
	assert_eq(runs[0].state_hash(), runs[1].state_hash(), "two spending runs agree")
	assert_eq(runs[0].to_save(), runs[1].to_save(), "to the same save")
	var spent: bool = false
	for hero: Hero in runs[0].party.heroes:
		spent = spent or not hero.talents().is_empty()
	assert_true(spent, "the run took nodes")
	var held: Array = []
	for hero: Hero in runs[1].party.heroes:
		held.append(hero.talents())
	var first: Array = []
	for hero: Hero in runs[0].party.heroes:
		first.append(hero.talents())
	assert_eq(first, held, "the same nodes")

	# A node taken changes the hash.
	var fresh := Simulation.new(SEED)
	var knight: Hero = fresh.party.heroes[0]
	raise(knight, 2)
	var bare: int = fresh.state_hash()
	knight.set_talents([&"skyfall"] as Array[StringName])
	assert_ne(fresh.state_hash(), bare, "the nodes are in the hash")
