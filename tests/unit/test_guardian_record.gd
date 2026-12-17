extends ColonyTest
## GuardianRecord knows a guardian by its combatant id, which names its stage and chamber but not
## its area.


func test_a_guardian_is_forgotten_as_the_party_reaches_another_area() -> void:
	var sim := Simulation.new(1)
	var id: int = Expedition.monster_id(5, 2, 0, 0)
	var record := GuardianRecord.new()
	record.observe(SimEvent.new(SimEvent.Kind.GUARDIAN_SLAIN, 10, id), sim)
	record.observe(SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, 10), sim)
	assert_true(record.has(id), "known for its gold after its fight is over")
	record.observe(SimEvent.new(SimEvent.Kind.AREA_CHANGED, 400), sim)
	assert_false(record.has(id), "a common monster of the next area may carry the same id")
