extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/174-the-old-spell-effects-go/spec.md: R1 and R6 (R5, that a drawn
## ability has no ring under it, is test_380_every_drawer's for every class; the others have none).

const WANDERER: StringName = &"hurt_wanderer"

# --- Helpers -------------------------------------------------------------------


## A flat simulation whose party (every hero at level 6) stands a step outside a room holding a
## hurt wanderer, walking in, auto-push off; null if no seed has one.
func _before_a_wanderer() -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value)
		var e: Expedition = sim.expedition
		for depth: int in range(1, 4):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				if e.chambers.quest_in(depth, room.index) != WANDERER:
					continue
				sim.set_auto_push(false)
				e.depth = depth
				e.target_depth = depth
				e.deepest_depth = depth
				e.x = room.rect.position.x - 0.1
				e.facing = 1
				raise_party(sim, 6)
				return sim
	return null


# --- R6 ------------------------------------------------------------------------


func test_r6_the_wanderers_heal_light_is_deepglow() -> void:
	var sim: Simulation = _before_a_wanderer()
	assert_not_null(sim, "a seed has a hurt wanderer on stages 1 to 3")
	if sim == null:
		return
	_show(sim)
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, 60), "the party finds the wanderer")
	var cleric: DeepglowTone = Deepglow.of_class(&"cleric")
	var columns: Dictionary[Color, bool] = {}
	var motes: Dictionary[Color, bool] = {}
	var seen: Dictionary[FxParticle, bool] = {}
	for i: int in 3000:
		_play_frame()
		for node: Node in _world.effects_layer.get_children():
			var bit := node as FxParticle
			if bit == null or bit.kind != &"light_column" or seen.has(bit):
				continue
			seen[bit] = true
			if bit.shape == FxParticle.Shape.COLUMN:
				columns[bit.color] = true
				assert_eq(bit.height, 40, "a column 40 pixels high")
				var wide: bool = bit.size == 9
				assert_true(wide or bit.size == 3, "a column 9 or 3 pixels wide")
				assert_eq(bit.color, cleric.colour if wide else cleric.hot, "the mender's colour")
			else:
				motes[bit.color] = true
				assert_eq(bit.size, 1, "a mote of one pixel")
				assert_lt(bit.velocity.y, 0.0, "rising")
				assert_eq(bit.color, cleric.colour, "a mote in the mender's, the Cleric's")
		if sim.expedition.state != Expedition.State.WORKING and not seen.is_empty():
			break
	assert_eq(columns.size(), 2, "a wide and a narrow column")
	assert_eq(motes.size(), 1, "motes")
