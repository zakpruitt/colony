extends ColonyTest
## Acceptance test for specs/117-the-ranger/spec.md, R6 (every ability is seen), with the Ranger
## in the Mage's place from the start. The other requirements are in test_117_the_ranger.gd.

const RANGER: StringName = &"ranger"
## The play each seed and path is watched for.
const SEEN_MINUTES: int = 60
const SEEDS: Array[int] = [1, 2, 3]
const FULL_MINUTES: int = 30


## Only the Ranger's entries of [param taken], keyed "<hero id> <ability id>".
static func _ranger_only(taken: Dictionary[String, int], ranger: Hero) -> Dictionary[String, int]:
	var kept: Dictionary[String, int] = {}
	for key: String in taken:
		if int(key.get_slice(" ", 0)) == ranger.id:
			kept[key] = taken[key]
	return kept


## What the Ranger did not use enough in [constant SEEN_MINUTES] of play from level 1 on seed
## [param seed_value], winding, buying upgrades, each hero putting path [param path] first.
func _unseen(seed_value: int, path: int) -> PackedStringArray:
	var sim: Simulation = winding_simulation(seed_value)
	var ranger: Hero = stand_in(sim.party, RANGER, MAGE_PLACE)
	var taken: Dictionary[String, int] = {}
	var uses: Dictionary[String, int] = {}
	var ticks: int = SEEN_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, path, taken, uses)
	var what: String = "seed %d, path %d, at stage %d" % [seed_value, path, sim.expedition.depth]
	var held: Dictionary[String, int] = _ranger_only(taken, ranger)
	gut.p("%s: %d of the Ranger's nodes, %s" % [what, held.size(), _uses_line(held, uses)])
	assert_gt(held.size(), 0, "%s: the Ranger took nodes" % what)
	return _unseen_of(what, ticks, held, uses, [])


static func _uses_line(held: Dictionary[String, int], uses: Dictionary[String, int]) -> String:
	var parts: PackedStringArray = []
	for key: String in held:
		parts.append("%s %d" % [key.get_slice(" ", 1), uses.get(key, 0)])
	return ", ".join(parts)


# --- R6 ------------------------------------------------------------------------


func test_r6_every_ability_is_seen() -> void:
	for seed_value: int in SEEDS:
		for path: int in 3:
			var missed: PackedStringArray = _unseen(seed_value, path)
			assert_eq(missed, PackedStringArray(), "seen in play:\n" + "\n".join(missed))

	# A full tree starves no action: at level 30 with all fifteen nodes, deep in Mossy Hollow.
	var sim: Simulation = _full_party(RANGER)
	assert_not_null(sim, "the full party")
	if sim == null:
		return
	var ranger: Hero = sim.party.heroes[MAGE_PLACE]
	assert_eq(ranger.class_id, RANGER, "the Ranger in the Mage's place")
	assert_eq(ranger.talents().size(), 15, "holding all fifteen")
	var taken: Dictionary[String, int] = {}
	for node: StringName in ranger.talents():
		taken["%d %s" % [ranger.id, node]] = 0
	var uses: Dictionary[String, int] = {}
	var ticks: int = FULL_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, -1, taken, uses)
	gut.p("the full party: %s" % _uses_line(taken, uses))
	var unseen: PackedStringArray = _unseen_of("the full party", ticks, taken, uses, [])
	assert_eq(unseen, PackedStringArray(), "seen with every node:\n" + "\n".join(unseen))
