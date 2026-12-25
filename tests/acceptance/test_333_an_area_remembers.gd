extends SidePathFixture
## Acceptance tests for specs/333-an-area-remembers/spec.md.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
## A party no monster of the first two areas slows.
const STRONG: int = 60
const GUARDIAN_SECONDS: int = 1800
const CACHE_SECONDS: int = 600


## Sends [param sim]'s party to [param stage] of [param area] and steps until it has arrived.
func _journey(sim: Simulation, area: StringName, stage: int) -> void:
	var run: Expedition = sim.expedition
	sim.set_destination(area, stage)
	step_until(sim, func() -> bool: return run.state == Expedition.State.JOURNEYING, 3000)
	step_until(sim, func() -> bool: return run.state != Expedition.State.JOURNEYING, 200)
	assert_eq(run.place, area, "setup: arrived")


func test_r1_an_area_remembers_while_the_party_is_away() -> void:
	var found: Vector2i = _find(1, true)
	var sim := Simulation.new(found.x, Labyrinth.Shape.WINDING)
	var run: Expedition = sim.expedition
	raise_party(sim, STRONG)
	run.travel.open[CLAYPITS] = true
	var room: int = before_guardian(sim, 5, 0.0, true).index
	step_until(sim, func() -> bool: return run.travel.is_beaten(MOSSY), 1000)
	step_until(sim, func() -> bool: return run.battle == null, 10)
	var beaten: int = sim.tick
	assert_false(run.chambers.guardian_alive(5), "setup: the guardian is beaten")
	_stand_before(sim, 1, found.y, 1)
	var opened: Callable = func() -> bool: return run._side.opened_tick(1, found.y) >= 0
	step_until(sim, opened, 3000)
	var emptied: int = run._side.opened_tick(1, found.y)
	# Away and back, inside both timers.
	_journey(sim, CLAYPITS, 1)
	assert_true(run.chambers.guardian_alive(5), "the Claypits' own guardian stands")
	assert_true(SidePathRules.is_full(run, 1, found.y), "and its caches are full")
	_journey(sim, MOSSY, 1)
	assert_lt(sim.tick, emptied + ticks_in(CACHE_SECONDS), "setup: back inside the timers")
	assert_false(run.chambers.guardian_alive(5), "the guardian is still gone")
	assert_false(SidePathRules.is_full(run, 1, found.y), "the cache is still empty")
	_journey(sim, MOSSY, 1)
	assert_false(run.chambers.guardian_alive(5), "a journey in the area forgets nothing either")
	assert_false(SidePathRules.is_full(run, 1, found.y), "nor the cache")
	# A loaded game starts every chamber fresh.
	var saved: Dictionary = _through_json(sim.to_save())
	var loaded: Simulation = Simulation.from_save(saved, Labyrinth.Shape.WINDING)
	assert_true(loaded.expedition.chambers.guardian_alive(5), "a load: the guardian stands")
	assert_true(SidePathRules.is_full(loaded.expedition, 1, found.y), "a load: the cache is full")
	# Away until both are over.
	_journey(sim, CLAYPITS, 1)
	while sim.tick < beaten + ticks_in(GUARDIAN_SECONDS):
		sim.step()
	_journey(sim, MOSSY, 1)
	assert_true(run.chambers.guardian_alive(5), "the guardian is back")
	assert_true(SidePathRules.is_full(run, 1, found.y), "the cache is full again")
	var waiting: Array[Combatant] = run.chambers.monsters_in(5, room)
	assert_eq(waiting[0].id, Expedition.monster_id(5, room, 1, 0), "on its second visit")


func test_r1_what_is_remembered_of_an_area_left_is_state() -> void:
	var hashes: Array[int] = []
	for cleared: int in [-1, 0]:
		var sim := Simulation.new(SEED)
		sim.expedition.travel.open[CLAYPITS] = true
		sim.expedition.chambers.record(5, 0).cleared_tick = cleared
		_journey(sim, CLAYPITS, 1)
		hashes.append(sim.state_hash())
	assert_ne(hashes[0], hashes[1], "a chamber cleared in an area left")
