extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/201-loose-ends-of-the-room-round/spec.md, one per requirement (R1's
## rule is tried in tools/tests/, R5 is the rest of the suite): a fight ended by hand, a chamber
## looked at, an expedition made alone, and the stage list's answers no other test holds.

const SEED: int = 1
## R3's run: its length, and the state hash at the end of each of its minutes and the fingerprint
## of its events, as the unchanged code played them.
const RUN_MINUTES: int = 20
const RUN_HASHES: Array[int] = [
	3621998613,
	1689366097,
	2048568955,
	2458210489,
	3018687947,
	2806828759,
	1100222215,
	3834725889,
	3128658198,
	2909828823,
	1143626242,
	2850633686,
	1080229989,
	3000928153,
	3347752153,
	2002827096,
	1902394191,
	266691271,
	812348893,
	4126926065,
]
const RUN_EVENTS: int = 3528158516

# --- R3 ------------------------------------------------------------------------


func test_r3_a_run_is_what_it_was() -> void:
	var sim: Simulation = winding_simulation(SEED)
	var hashes: Array[int] = []
	var lines: PackedStringArray = []
	var fights: int = 0
	for minute: int in RUN_MINUTES:
		for i: int in ticks_in(60.0):
			sim.step()
			for e: SimEvent in sim.drain_events():
				lines.append(
					(
						"%d %d %d %d %d %s"
						% [e.kind, e.tick, e.source_id, e.target_id, e.amount, e.ability_id]
					)
				)
				if e.kind == SimEvent.Kind.ENCOUNTER_STARTED:
					fights += 1
		for area: StringName in Content.area_ids():
			lines.append("%s %s" % [area, sim.expedition.travel.progress_of(area)])
		hashes.append(sim.state_hash())
	assert_eq(hashes, RUN_HASHES, "the state hash at each minute's end")
	assert_eq("\n".join(lines).hash(), RUN_EVENTS, "the run's events, %d of them" % lines.size())
	assert_gt(fights, 20, "the party fights through the run: %d fights" % fights)
	assert_gt(sim.expedition.deepest_depth, 2, "and goes deeper than the first stages")
