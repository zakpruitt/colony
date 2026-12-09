extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/173-the-party-waits-short-of-a-gate/spec.md, one per requirement it
## tests: where the heroes who are not opening a gate wait while it is worked, which way they face
## there, and that they go back to their places when the work ends.

## A level at which every hero can open every gate of its class.
const ABLE: int = 12
## Frames played once a gate's work has started, for the heroes to reach their places.
const SETTLE_FRAMES: int = 15 * FRAMES_PER_TICK
## Pixels a hero may stand off its place once it has arrived.
const NEAR: float = 0.6
## Frames in a second.
const SECOND_FRAMES: int = 60
## Pixels from each gate's middle to its opener (the first number: half the gate's width and
## GATE_CLEAR) and to each hero lined up behind it, in the party's order (WAIT_GAP apart).
const BEHIND: Dictionary[StringName, Vector4] = {
	&"hidden_crack": Vector4(20, 34, 48, 62),
	&"locked_gate": Vector4(25, 39, 53, 67),
	&"rubble": Vector4(25, 39, 53, 67),
	&"rune_seal": Vector4(23, 37, 51, 65),
}

## The side path being worked, and the floor of the room it leaves, in world pixels.
var _path: SidePath
var _span: Vector2 = Vector2.ZERO
## The way the party walked the course to the gate.
var _walked: int = 1

# --- Helpers -------------------------------------------------------------------


## Stands a party before the first gate of [param kind], going [param way] along the course, and
## plays until its heroes have been at the work a while.
func _working_at(kind: StringName, way: int = 1) -> void:
	var found: Vector3i = _first_of_gate(kind)
	_sim = winding_simulation(found.x)
	_sim.set_auto_push(false)
	set_party_level(_sim, ABLE)
	_walked = way
	_path = _stand_before(_sim, found.y, found.z, way)
	_show(_sim, true)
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


## The way from the side the party came from to the gate: 1 right, -1 left. Back along the main
## course for a ladder's gate, the room's side of the tunnel for a tunnel's.
func _way() -> int:
	var gate: Vector2 = _world.side_props.worked.spot()
	var level: LabyrinthLevel = _sim.labyrinth.level(_sim.expedition.depth)
	var from: float = level.course.point_at(_path.at - _walked * 2.0).x * TILE
	if _is_tunnel(_path):
		from = _path.course.point_at(0.0).x * TILE
	return 1 if gate.x > from else -1


## The ids of every living hero but the opener, in the party's order from the front.
func _waiting() -> Array[int]:
	var found: Array[int] = []
	for hero: Hero in _sim.party.heroes:
		if hero.id != _sim.expedition.work.worker_id() and hero.is_alive():
			found.append(hero.id)
	return found


## Where the hero [param place] places behind the gate's middle stands (0 the opener), from
## [constant BEHIND], kept on the room's floor.
func _expected_x(kind: StringName, place: int) -> float:
	var gate: Vector2 = _world.side_props.worked.spot()
	var x: float = gate.x - _way() * BEHIND[kind][place]
	return clampf(x, _span.x, _span.y)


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
	var step: float = World.RUN_SPEED * _frame_seconds * GamePace.RATE + World.SETTLE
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
	var clamped: int = 0
	for kind: StringName in Content.gate_ids():
		for walked: int in [1, -1]:
			_working_at(kind, walked)
			var run: Expedition = _sim.expedition
			var gate: Vector2 = _world.side_props.worked.spot()
			var opener: CharacterSprite = _world.character(run.work.worker_id())
			var how: String = "%s walked %d" % [kind, walked]
			assert_almost_eq(opener.position.x, _expected_x(kind, 0), NEAR, "%s: opener" % how)
			var line: Array[int] = _waiting()
			assert_eq(line.size(), _sim.party.heroes.size() - 1, "%s: all but the opener" % how)
			for place: int in line.size():
				var at: Vector2 = _world.character(line[place]).position
				var what: String = "%s, hero %d" % [how, line[place]]
				var x: float = _expected_x(kind, place + 1)
				if x != gate.x - _way() * BEHIND[kind][place + 1]:
					clamped += 1
				assert_almost_eq(at.x, x, NEAR, "%s: in its place in the line" % what)
				assert_almost_eq(at.y, gate.y, NEAR, "%s: on the gate's floor" % what)
				assert_between(
					at.x, _span.x - NEAR, _span.y + NEAR, "%s: on the room's floor" % what
				)
				assert_gt(
					absf(at.x - gate.x),
					absf(opener.position.x - gate.x),
					"%s: behind the opener" % what
				)
			# Worked out once a tick, not for each hero each frame.
			var before: int = _world.quest_props._waits_worked
			var ticks: int = 0
			for i: int in SECOND_FRAMES:
				if _frames_played % FRAMES_PER_TICK == 0:
					ticks += 1
				_play_frame()
			var worked: int = _world.quest_props._waits_worked - before
			assert_between(worked, 1, ticks, "%s: worked out at most once a tick" % how)
			_done_with_world()
	gut.p("lines that met the room's end: %d" % clamped)
	# A dead hero is not placed, and those behind it close up.
	_working_at(&"locked_gate")
	var before_death: Array[int] = _waiting()
	var dead: int = before_death[0]
	_sim.party.hero(dead).health = 0
	for i: int in SETTLE_FRAMES:
		_play_frame()
	var feet: Vector2 = _feet(dead)
	assert_eq(_world.quest_props.goal_for(dead, feet), feet, "the dead hero is not placed")
	var next: CharacterSprite = _world.character(before_death[1])
	assert_almost_eq(next.position.x, _expected_x(&"locked_gate", 1), NEAR, "the next closes up")
	var last: CharacterSprite = _world.character(before_death[2])
	assert_almost_eq(last.position.x, _expected_x(&"locked_gate", 2), NEAR, "and the one after")
	_done_with_world()


# --- R2 ------------------------------------------------------------------------


func test_r2_they_face_the_gate() -> void:
	var seen: int = 0
	for kind: StringName in Content.gate_ids():
		for walked: int in [1, -1]:
			_working_at(kind, walked)
			var way: int = _way()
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
	var fill: ChamberState = run.chambers.fill(run.depth, room.index)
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
