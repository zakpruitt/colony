extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/173-the-party-waits-short-of-a-gate/spec.md, one per requirement it
## tests: where the heroes who are not opening a gate wait while it is worked, which way they face
## there, and that they go back to their places when the work ends.

## A level at which every hero can open every gate of its class.
const ABLE: int = 12
## Frames played once a gate's work has started, for the heroes to reach their places.
const SETTLE_FRAMES: int = 90
## Pixels a hero may stand off its place once it has arrived.
const NEAR: float = 0.6
## Frames in a second.
const SECOND_FRAMES: int = 60

## The side path being worked, and the floor of the room it leaves, in world pixels.
var _path: SidePath
var _span: Vector2 = Vector2.ZERO

# --- Helpers -------------------------------------------------------------------


## Stands a party before the first gate of [param kind], going [param way] along the course, and
## plays until its heroes have been at the work a while.
func _working_at(kind: StringName, way: int = 1) -> void:
	var found: Vector3i = _first_of_gate(kind)
	_sim = winding_simulation(found.x)
	_sim.set_auto_push(false)
	set_party_level(_sim, ABLE)
	_path = _stand_before(_sim, found.y, found.z, way)
	_show(_sim, 1, true)
	_world.side_props.follows_mouse = false
	assert_true(_play_until(SimEvent.Kind.GATE_STARTED, 300), "%s: the work starts" % kind)
	for i: int in SETTLE_FRAMES:
		_play_frame()
	assert_eq(_sim.expedition.state, Expedition.State.WORKING, "%s: still working" % kind)
	var level: LabyrinthLevel = _sim.labyrinth.level(found.y)
	_span = QuestProps.floor_span(_world.labyrinth_view, found.y, _room_of(level, _path))


func _done_with_world() -> void:
	_world.free()
	_fx.free()


## The way from the opener to the gate: 1 right, -1 left.
func _way() -> float:
	var gate: Vector2 = _world.side_props.worked_spot()
	var opener: CharacterSprite = _world.character(_sim.expedition.worker_id())
	return signf(gate.x - opener.position.x)


## Where each living hero but the opener stands while the gate is worked, by id: behind the opener
## WAIT_GAP apart in the party's order if the simulation has it nearer the gate than the opener,
## else where the simulation has it.
func _places() -> Dictionary[int, Vector2]:
	var run: Expedition = _sim.expedition
	var gate: Vector2 = _world.side_props.worked_spot()
	var opener: float = _world.character(run.worker_id()).position.x
	var way: float = _way()
	var short: float = (gate.x - opener) * way
	var places: Dictionary[int, Vector2] = {}
	var waiting: int = 0
	for hero: Hero in _sim.party.heroes:
		if hero.id == run.worker_id() or not hero.is_alive():
			continue
		var own: Vector2 = _feet(hero.id)
		if (gate.x - own.x) * way >= short:
			places[hero.id] = own
			continue
		waiting += 1
		var x: float = clampf(opener - way * QuestProps.WAIT_GAP * waiting, _span.x, _span.y)
		places[hero.id] = Vector2(x, gate.y)
	return places


## The ids of the heroes [method _places] puts behind the opener.
func _waiting() -> Array[int]:
	var found: Array[int] = []
	var places: Dictionary[int, Vector2] = _places()
	for id: int in places:
		if places[id] != _feet(id):
			found.append(id)
	return found


## Where every hero's sprite stands, by id.
func _positions() -> Dictionary[int, Vector2]:
	var at: Dictionary[int, Vector2] = {}
	for hero: Hero in _sim.party.heroes:
		at[hero.id] = _world.character(hero.id).position
	return at


## Plays a frame and fails for any hero that moved further in it than a run's step.
func _frame_without_jumps(what: String, stepping: bool = true) -> Array[SimEvent]:
	var before: Dictionary[int, Vector2] = _positions()
	var events: Array[SimEvent] = _play_frame(stepping)
	var step: float = World.RUN_SPEED * _frame_seconds * maxi(_world.speed, 1) + World.SETTLE
	for id: int in before:
		var moved: float = _world.character(id).position.distance_to(before[id])
		if moved > step + 0.001:
			_wrong.append("%s: hero %d moved %.1f px in a frame" % [what, id, moved])
	return events


## Fails for any hero not standing where the simulation has it.
func _all_at_their_places(what: String) -> void:
	for hero: Hero in _sim.party.heroes:
		var at: Vector2 = _world.character(hero.id).position
		if at.distance_to(_feet(hero.id)) > NEAR:
			_wrong.append("%s: hero %d at %s, not %s" % [what, hero.id, at, _feet(hero.id)])
	_nothing_wrong(what)


# --- R1 ------------------------------------------------------------------------


func test_r1_nobody_stands_on_a_gate_being_worked() -> void:
	var waited: int = 0
	var kept: int = 0
	for kind: StringName in Content.gate_ids():
		_working_at(kind)
		var run: Expedition = _sim.expedition
		var gate: Vector2 = _world.side_props.worked_spot()
		var opener: CharacterSprite = _world.character(run.worker_id())
		var places: Dictionary[int, Vector2] = _places()
		for id: int in places:
			var at: Vector2 = _world.character(id).position
			var what: String = "%s, hero %d" % [kind, id]
			assert_gte(
				absf(at.x - gate.x) + NEAR,
				absf(opener.position.x - gate.x),
				"%s: no nearer the gate than its opener" % what
			)
			assert_almost_eq(at.x, places[id].x, NEAR, "%s: at its place across" % what)
			assert_almost_eq(at.y, places[id].y, NEAR, "%s: at its place's height" % what)
			if places[id] == _feet(id):
				kept += 1
				continue
			waited += 1
			assert_almost_eq(at.y, gate.y, NEAR, "%s: on the gate's floor" % what)
			assert_between(at.x, _span.x - NEAR, _span.y + NEAR, "%s: on the room's floor" % what)
		_done_with_world()
	assert_gt(waited, 0, "some heroes wait behind an opener")
	assert_gt(kept, 0, "some heroes already stood further back")
	# A dead hero is not placed, and those behind it close up.
	_working_at(&"rune_seal")
	var gone: Array[int] = _waiting()
	assert_gt(gone.size(), 1, "two heroes wait at the rune seal")
	if gone.size() < 2:
		_done_with_world()
		return
	var dead: int = gone[0]
	_sim.party.hero(dead).health = 0
	var feet: Vector2 = _feet(dead)
	assert_eq(_world.quest_props.goal_for(dead, feet), feet, "the dead hero is not placed")
	for i: int in SETTLE_FRAMES:
		_play_frame()
	assert_false(_places().has(dead), "the dead hero has no place")
	var next: CharacterSprite = _world.character(gone[1])
	var working: CharacterSprite = _world.character(_sim.expedition.worker_id())
	assert_almost_eq(
		absf(next.position.x - working.position.x),
		QuestProps.WAIT_GAP,
		NEAR,
		"the next living hero waits first"
	)
	_done_with_world()


# --- R2 ------------------------------------------------------------------------


func test_r2_they_face_the_gate() -> void:
	var seen: int = 0
	for kind: StringName in Content.gate_ids():
		for walked: int in [1, -1]:
			_working_at(kind, walked)
			var way: int = roundi(_way())
			for id: int in _waiting():
				seen += 1
				var sprite: CharacterSprite = _world.character(id)
				var what: String = "%s walked %d, hero %d" % [kind, walked, id]
				assert_eq(sprite._facing, way, "%s: faces the gate" % what)
			_done_with_world()
	assert_gt(seen, 0, "some heroes wait")


# --- R3 ------------------------------------------------------------------------


func test_r3_it_ends_with_the_work() -> void:
	# The gate opens.
	_working_at(&"locked_gate")
	assert_gt(_waiting().size(), 0, "heroes wait at the gate")
	var opened: bool = false
	for i: int in 300 * FRAMES_PER_TICK:
		if _has(_frame_without_jumps("opening"), SimEvent.Kind.GATE_OPENED):
			opened = true
			break
	assert_true(opened, "the gate opens")
	for i: int in SECOND_FRAMES:
		_frame_without_jumps("after the gate opened", false)
	_nothing_wrong("no hero jumps as the gate opens")
	_all_at_their_places("a second after the gate opened")
	_done_with_world()
	# A fight breaks off the work.
	_working_at(&"locked_gate")
	assert_gt(_waiting().size(), 0, "heroes wait at the gate")
	var run: Expedition = _sim.expedition
	var level: LabyrinthLevel = _sim.labyrinth.level(run.depth)
	var room: LabyrinthChamber = level.chambers[_room_of(level, _path)]
	var fill: ChamberState = run._fill(run.depth, room.index)
	fill.monsters = [Combatant.from_monster(Content.monster(&"slime"), run.depth, 900)]
	run._start_battle(room)
	assert_eq(run.state, Expedition.State.FIGHTING, "a fight starts")
	for i: int in SECOND_FRAMES:
		_frame_without_jumps("as the fight starts", false)
	_nothing_wrong("no hero jumps as the fight starts")
	_all_at_their_places("a second into the fight")
	_done_with_world()
	# A world catching up on a stall places them at once.
	_working_at(&"locked_gate")
	assert_gt(_waiting().size(), 0, "heroes wait at the gate")
	run = _sim.expedition
	var ticks: int = 0
	while run.state == Expedition.State.WORKING and ticks < 300:
		_sim.step()
		ticks += 1
	for i: int in World.STALL_TICKS + 1:
		_sim.step()
	_play_frame(false)
	_all_at_their_places("a catching-up world")
	_done_with_world()
