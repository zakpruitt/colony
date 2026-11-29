extends ColonyTest
## Acceptance test for specs/120-the-witch-doctor/spec.md, R6 (every ability is seen), with the
## Witch Doctor in the Cleric's place from the start. The other requirements are in
## test_120_the_witch_doctor.gd.

const WITCH_DOCTOR: StringName = &"witch_doctor"
## The play each seed and path is watched for.
const SEEN_MINUTES: int = 60
const SEEDS: Array[int] = [1, 2, 3]
const FULL_MINUTES: int = 30

# --- R6 ------------------------------------------------------------------------


func test_r6_every_ability_is_seen() -> void:
	# No action of the Witch Doctor's waits for a hurt ally: none is excused.
	for seed_value: int in SEEDS:
		for path: int in 3:
			var missed: PackedStringArray = _unseen_standing_in(
				WITCH_DOCTOR, seed_value, path, SEEN_MINUTES, [], CLERIC_PLACE
			)
			assert_eq(missed, PackedStringArray(), "seen in play:\n" + "\n".join(missed))

	# A full tree starves no action: at level 30 with all fifteen nodes, deep in Mossy Hollow.
	var sim: Simulation = _full_party(WITCH_DOCTOR, CLERIC_PLACE)
	assert_not_null(sim, "the full party")
	if sim == null:
		return
	var doctor: Hero = sim.party.heroes[CLERIC_PLACE]
	assert_eq(doctor.class_id, WITCH_DOCTOR, "the Witch Doctor in the Cleric's place")
	assert_eq(doctor.talents().size(), 15, "holding all fifteen")
	var taken: Dictionary[String, int] = {}
	for node: StringName in doctor.talents():
		taken["%d %s" % [doctor.id, node]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = FULL_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, -1, taken, uses)
	gut.p("the full party: %s" % _uses_text(taken, uses))
	var unseen: PackedStringArray = _unseen_of("the full party", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
