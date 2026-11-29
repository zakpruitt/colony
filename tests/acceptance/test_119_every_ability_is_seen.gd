extends ColonyTest
## Acceptance test for specs/119-the-tinker/spec.md, R6 (every ability is seen), with the Tinker
## in the Mage's place from the start. The other requirements are in test_119_the_tinker.gd.

const TINKER: StringName = &"tinker"
## The play each seed and path is watched for.
const SEEN_MINUTES: int = 60
const SEEDS: Array[int] = [1, 2, 3]
const FULL_MINUTES: int = 30

# --- R6 ------------------------------------------------------------------------


func test_r6_every_ability_is_seen() -> void:
	for seed_value: int in SEEDS:
		for path: int in 3:
			var missed: PackedStringArray = _unseen_standing_in(
				TINKER, seed_value, path, SEEN_MINUTES, []
			)
			assert_eq(missed, PackedStringArray(), "seen in play:\n" + "\n".join(missed))

	# A full tree starves no action: at level 30 with all fifteen nodes, deep in Mossy Hollow.
	var sim: Simulation = _full_party(TINKER)
	assert_not_null(sim, "the full party")
	if sim == null:
		return
	var tinker: Hero = sim.party.heroes[MAGE_PLACE]
	assert_eq(tinker.class_id, TINKER, "the Tinker in the Mage's place")
	assert_eq(tinker.talents().size(), 15, "holding all fifteen")
	var taken: Dictionary[String, int] = {}
	for node: StringName in tinker.talents():
		taken["%d %s" % [tinker.id, node]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = FULL_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, -1, taken, uses)
	gut.p("the full party: %s" % _uses_text(taken, uses))
	var unseen: PackedStringArray = _unseen_of("the full party", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
