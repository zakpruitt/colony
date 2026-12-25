extends MainFixture
## Acceptance tests for specs/309-the-party-gathers-at-a-quest/spec.md, one per requirement.
##
## Most look over the first visits of several seeds' stages for rooms holding a quest, put the party
## a few tiles of course outside one, walking in from either end, and step the simulation.

const FLAT := Labyrinth.Shape.FLAT
const WINDING := Labyrinth.Shape.WINDING
const CHEST: StringName = &"locked_chest"
const WANDERER: StringName = &"hurt_wanderer"
const WIRE: StringName = &"tripwire"
const ROGUE: int = 2
## A level at which the starting four can do every quest.
const ABLE_LEVEL: int = 12
## Tiles of course outside the room the party is put.
const OUTSIDE: float = 3.0
const SLACK: float = 0.001
## Runs that meet no quest in these ticks, as [shape, seed, ticks, the state hash on the code before
## this spec]. The last opens gates: its hash is recorded again with spec 312's code, which counts
## each as practice.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const QUIET_RUNS: Array[Array] = [
	[FLAT, 9, 2900, 740181052],
	[FLAT, 38, 2900, 2792017872],
	[WINDING, 52, 2100, 3226192841],
]

# --- Helpers -------------------------------------------------------------------


## The rooms holding a quest ([param kind], or any) on a first visit on stages 1 to [param stages]
## of seed [param seed_value], as Vector2i(stage, room).
func _quest_rooms(
	shape: Labyrinth.Shape, seed_value: int, stages: int = 4, kind: StringName = &""
) -> Array[Vector2i]:
	var sim := Simulation.new(seed_value, shape)
	var found: Array[Vector2i] = []
	for stage: int in range(1, stages + 1):
		for room: LabyrinthChamber in sim.labyrinth.level(stage).chambers:
			var quest: StringName = sim.expedition.chambers.quest_in(stage, room.index)
			if quest != &"" and (kind == &"" or quest == kind):
				found.append(Vector2i(stage, room.index))
	return found


## A new game of seed [param seed_value] with every hero at [param level], standing OUTSIDE tiles
## before the room at [param at], walking in the way [param way] along the course.
func _short_of(
	shape: Labyrinth.Shape, seed_value: int, at: Vector2i, way: int, level: int = ABLE_LEVEL
) -> Simulation:
	var sim := Simulation.new(seed_value, shape)
	sim.set_auto_push(false)
	var e: Expedition = sim.expedition
	e.side_paths = Expedition.SidePaths.PRESS_ON
	e.depth = at.x
	e.target_depth = at.x
	e.deepest_depth = at.x
	raise_party(sim, level)
	_stand_out(sim, at, way)
	return sim


func _stand_out(sim: Simulation, at: Vector2i, way: int) -> void:
	var e: Expedition = sim.expedition
	var stretch: Vector2 = sim.labyrinth.level(at.x).course.stretch_of(at.y)
	e._place(stretch.x - OUTSIDE if way > 0 else stretch.y + OUTSIDE)
	e.facing = way


## The first chest room of a flat game, as Vector3i(seed, stage, room), or [param kind]'s.
func _first_flat(kind: StringName) -> Vector3i:
	for seed_value: int in range(1, 200):
		for at: Vector2i in _quest_rooms(FLAT, seed_value, 3, kind):
			return Vector3i(seed_value, at.x, at.y)
	fail_test("no %s" % kind)
	return Vector3i(1, 1, 1)


## Steps [param sim] until one of [param kinds] is told, at most [param limit] ticks, and returns
## every event of those ticks, that tick's last.
func _step_to(sim: Simulation, kinds: Array[SimEvent.Kind], limit: int = 200) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in limit:
		sim.step()
		var told: Array[SimEvent] = sim.drain_events()
		events.append_array(told)
		for event: SimEvent in told:
			if kinds.has(event.kind):
				return events
	fail_test("none of %s in %d ticks" % [kinds, limit])
	return events


static func _about_quests(events: Array[SimEvent]) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for event: SimEvent in events:
		if (
			event.kind
			in [
				SimEvent.Kind.QUEST_FOUND,
				SimEvent.Kind.QUEST_STARTED,
				SimEvent.Kind.QUEST_MISSED,
				SimEvent.Kind.QUEST_DONE
			]
		):
			found.append(event)
	return found


## How many living heroes of [param sim] stand outside the rectangle of the room at [param at].
static func _outside(sim: Simulation, at: Vector2i) -> int:
	var rect := Rect2(sim.labyrinth.level(at.x).chambers[at.y].rect)
	var out: int = 0
	for hero: Hero in sim.party.heroes:
		if hero.is_alive() and not rect.has_point(sim.expedition.hero_position(hero.id)):
			out += 1
	return out


# --- R1 ------------------------------------------------------------------------


func test_r1_the_place_is_where_the_prop_stands() -> void:
	var moved: int = 0
	for shape: Labyrinth.Shape in [FLAT, WINDING]:
		var tried: int = 0
		for seed_value: int in range(1, 13):
			var sim := Simulation.new(seed_value, shape)
			var view: LabyrinthView = zoned_view(sim.labyrinth, 1)
			for at: Vector2i in _quest_rooms(shape, seed_value, 5):
				var what: String = "shape %d seed %d room %s" % [shape, seed_value, at]
				var level: LabyrinthLevel = sim.labyrinth.level(at.x)
				var line: StageCourse = level.course
				var place: float = sim.expedition.chambers.quest_place(at.x, at.y)
				assert_eq(line.chamber_at(place), at.y, "%s: on the room's floor" % what)
				var prop: float = QuestProps.spot_in(view, at.x, at.y).x / World.TILE
				var gap: float = absf(line.point_at(place).x - prop)
				assert_lte(gap, 1.0, "%s: the prop is by the place" % what)
				# Where the prop stood: two thirds across the floor, at least 2 tiles from a wall.
				var rect: Rect2i = level.chambers[at.y].rect
				var middle: float = (rect.position.x + rect.end.x) / 2.0
				var over: float = rect.size.x * 2.0 / 3.0
				if line.heading_at(line.distance_in(at.y, middle)) < 0:
					over = rect.size.x - over
				var before: float = (
					rect.position.x + clampf(over, 2.0, rect.size.x - 2.0)
					if rect.size.x >= 6
					else floorf(middle)
				)
				var near: float = line.distance_in(at.y, before)
				tried += 1
				if absf(line.point_at(near).x - before) <= 1.0:
					assert_almost_eq(place, near, SLACK, "%s: the nearest point" % what)
					assert_almost_eq(prop, before, 0.5 / World.TILE + SLACK, "%s: stays" % what)
					continue
				moved += 1
				var stretch: Vector2 = line.stretch_of(at.y)
				var along: float = stretch.x + (stretch.y - stretch.x) * 2.0 / 3.0
				assert_almost_eq(place, along, SLACK, "%s: two thirds along" % what)
		assert_gt(tried, 20, "many rooms of shape %d" % shape)
	assert_gt(moved, 3, "rooms whose prop had to move among them")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_quest_is_found_once_a_visit() -> void:
	for level: int in [1, ABLE_LEVEL]:
		var first: Vector3i = _first_flat(CHEST)
		var at := Vector2i(first.y, first.z)
		var sim: Simulation = _short_of(FLAT, first.x, at, 1, level)
		var e: Expedition = sim.expedition
		var told: Array[SimEvent] = []
		while told.is_empty() and e.x < sim.labyrinth.level(at.x).course.end:
			assert_eq(e.work.found(), Vector2i(0, -1), "nothing found outside")
			assert_ne(e._key_here(), at, "nothing told outside")
			sim.step()
			told = _about_quests(sim.drain_events())
		assert_eq(e._key_here(), at, "told on the tick the anchor enters")
		assert_eq(told.size(), 1, "and nothing else of a quest that tick")
		assert_eq(told[0].kind, SimEvent.Kind.QUEST_FOUND)
		assert_eq(told[0].source_id, -1)
		assert_eq(told[0].target_id, Content.quest_ids().find(CHEST), "which quest")
		assert_eq(told[0].amount, Content.microskill_ids().find(&"lockpicker"), "which skill")
		assert_eq(told[0].flag, level == ABLE_LEVEL, "whether someone has it")
		assert_eq(e.work.found(), at)
		assert_eq(e.state, Expedition.State.TRAVELLING)
		if level == ABLE_LEVEL:
			continue
		# Missed, then met again from the other end by a party that can: the same walk, not found
		# twice, and begun at the place.
		told = _about_quests(_step_to(sim, [SimEvent.Kind.QUEST_MISSED]))
		assert_eq(told.size(), 1, "missed, and not found again")
		assert_eq(e.work.found(), Vector2i(0, -1), "no longer walked to")
		_stand_out(sim, at, -1)
		sim.step()
		raise_party(sim, ABLE_LEVEL)
		told = _about_quests(_step_to(sim, [SimEvent.Kind.QUEST_STARTED]))
		assert_eq(told.size(), 1, "met again: only its start is told")
		assert_eq(_outside(sim, at), 0, "with everyone in")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_party_walks_to_the_place() -> void:
	var first: Vector3i = _first_flat(CHEST)
	var at := Vector2i(first.y, first.z)
	for way: int in [1, -1]:
		var sim: Simulation = _short_of(FLAT, first.x, at, way)
		var e: Expedition = sim.expedition
		_step_to(sim, [SimEvent.Kind.QUEST_FOUND])
		var place: float = e.chambers.quest_place(at.x, at.y)
		# Orders the other way: another depth, and another area.
		sim.set_target_depth(at.x + 1 if way < 0 else maxi(at.x - 1, 1))
		e.travel.open[&"claypits"] = true
		sim.set_destination(&"claypits", 1)
		var usual: float = PartyPlaces.stride(e, INF)
		var before: float = e.x
		var ticks: int = 0
		while e.state == Expedition.State.TRAVELLING and ticks < 200:
			var left: float = (place - before) * way
			sim.step()
			ticks += 1
			if e.state != Expedition.State.TRAVELLING:
				break
			assert_almost_eq((e.x - before) * way, minf(usual, left), SLACK, "a usual stride on")
			before = e.x
		assert_eq(e.state, Expedition.State.WORKING, "and it begins, whatever was asked")
		assert_almost_eq(e.x, place, SLACK, "at the place")
		assert_eq(e.area, &"mossy_hollow", "the destination waits")
		_step_to(sim, [SimEvent.Kind.QUEST_DONE])
		sim.step()
		assert_eq(e.area, &"claypits", "until the quest is done")


# --- R4 ------------------------------------------------------------------------


func test_r4_all_are_in_when_it_begins() -> void:
	var short: int = 0
	var past: int = 0
	var kinds: Dictionary[SimEvent.Kind, int] = {}
	for shape: Labyrinth.Shape in [FLAT, WINDING]:
		for seed_value: int in range(1, 11):
			for at: Vector2i in _quest_rooms(shape, seed_value):
				for way: int in [1, -1]:
					for level: int in [ABLE_LEVEL, 1]:
						var sim: Simulation = _short_of(shape, seed_value, at, way, level)
						var e: Expedition = sim.expedition
						var stretch: Vector2 = sim.labyrinth.level(at.x).course.stretch_of(at.y)
						var what: String = (
							"shape %d seed %d room %s way %d level %d"
							% [shape, seed_value, at, way, level]
						)
						var told: SimEvent = _walk_in(sim, what)
						if told == null:
							continue
						kinds[told.kind] = kinds.get(told.kind, 0) + 1
						assert_eq(_outside(sim, at), 0, "%s: everyone is in" % what)
						var beyond: float = (e.x - e.chambers.quest_place(at.x, at.y)) * way
						assert_gte(beyond, -SLACK, "%s: at the place or past it" % what)
						past += int(beyond > SLACK)
						if e.work.walk.spacing == PartyPlaces.HERO_SPACING:
							continue
						short += 1
						var last: float = stretch.y if way > 0 else stretch.x
						assert_almost_eq(e.x, last, SLACK, "%s: on the last tile" % what)
						assert_lt(stretch.y - stretch.x, 3.0, "%s: too short a floor" % what)
						_opens_out(sim, what)
	assert_gt(short, 3, "rooms too short for the line among them")
	assert_gt(past, 3, "and rooms walked on through until all were in")
	for kind: SimEvent.Kind in [SimEvent.Kind.QUEST_STARTED, SimEvent.Kind.QUEST_MISSED]:
		var many: int = kinds.get(kind, 0)
		assert_gt(many, 50, "many of kind %d" % kind)

	# A hazard springs at the place too.
	var first: Vector3i = _first_flat(WIRE)
	var wire := Vector2i(first.y, first.z)
	var sprung: Simulation = _short_of(FLAT, first.x, wire, 1, 1)
	_step_to(sprung, [SimEvent.Kind.QUEST_FOUND])
	var events: Array[SimEvent] = _step_to(sprung, [SimEvent.Kind.QUEST_MISSED])
	assert_true(_about_quests(events)[0].flag, "it sprang")
	assert_eq(_of_kind(events, SimEvent.Kind.HIT).size(), 4, "on all four, and not before")
	var place: float = sprung.expedition.chambers.quest_place(wire.x, wire.y)
	assert_almost_eq(sprung.expedition.x, place, SLACK, "at the place")


## Walks [param sim]'s party in to its quest: the event it begins or is missed with.
## On the way no hero leaps: none moves further in a tick than a stride.
func _walk_in(sim: Simulation, what: String) -> SimEvent:
	var e: Expedition = sim.expedition
	var stride: float = PartyPlaces.stride(e, INF) + SLACK
	var most: float = 0.0
	for i: int in 200:
		var before: Array[Vector2] = []
		for hero: Hero in sim.party.heroes:
			before.append(e.hero_position(hero.id))
		sim.step()
		for rank: int in before.size():
			var now: Vector2 = e.hero_position(sim.party.heroes[rank].id)
			most = maxf(most, before[rank].distance_to(now))
		for event: SimEvent in _about_quests(sim.drain_events()):
			if event.kind != SimEvent.Kind.QUEST_FOUND:
				assert_lte(most, stride, "%s: nobody leaps" % what)
				return event
	fail_test("%s: nothing began; found %s, party at %s" % [what, e.work.found(), e._key_here()])
	return null


## A closed-up line is evenly spaced, and opens to its usual spacing as the party walks on.
func _opens_out(sim: Simulation, what: String) -> void:
	var e: Expedition = sim.expedition
	var line: StageCourse = PartyPlaces.course(e)
	for rank: int in 4:
		var at: Vector2 = line.point_at(e.x - e.facing * e.work.walk.spacing * rank)
		var hero: Hero = sim.party.heroes[rank]
		assert_lt(e.hero_position(hero.id).distance_to(at), SLACK, "%s: evenly" % what)
	for i: int in 400:
		if e.state != Expedition.State.WORKING:
			break
		sim.step()
	assert_ne(e.state, Expedition.State.WORKING, "%s: the work ends" % what)
	for i: int in 12:
		sim.step()
	assert_eq(e.work.walk.spacing, PartyPlaces.HERO_SPACING, "%s: it opens out again" % what)


# --- R5 ------------------------------------------------------------------------


func test_r5_who_is_able_is_asked_at_the_place() -> void:
	var first: Vector3i = _first_flat(CHEST)
	var at := Vector2i(first.y, first.z)
	var sim: Simulation = _short_of(FLAT, first.x, at, 1)
	var found: Array[SimEvent] = _about_quests(_step_to(sim, [SimEvent.Kind.QUEST_FOUND]))
	assert_true(found[0].flag, "the rogue can as it is found")
	sim.party.hero(ROGUE).health = 0
	var both: Array[SimEvent.Kind] = [SimEvent.Kind.QUEST_STARTED, SimEvent.Kind.QUEST_MISSED]
	var told: Array[SimEvent] = _about_quests(_step_to(sim, both))
	assert_eq(told[0].kind, SimEvent.Kind.QUEST_MISSED, "nobody can at the place")

	# Unable as it is found, able at the place.
	sim = _short_of(FLAT, first.x, at, 1, 1)
	_step_to(sim, [SimEvent.Kind.QUEST_FOUND])
	raise_party(sim, ABLE_LEVEL)
	told = _about_quests(_step_to(sim, both))
	assert_eq(told[0].kind, SimEvent.Kind.QUEST_STARTED, "someone can at the place")

	# Wiped on the way, and put back outside after: found again.
	sim = _short_of(FLAT, first.x, at, 1)
	_step_to(sim, [SimEvent.Kind.QUEST_FOUND])
	sim.step()
	_wipe(sim)
	told = _about_quests(_step_to(sim, [SimEvent.Kind.PARTY_REVIVED]))
	assert_eq(told.size(), 0, "a wiped party started nothing")
	assert_eq(sim.expedition.work.found(), Vector2i(0, -1))
	sim.expedition.depth = at.x
	sim.expedition.target_depth = at.x
	_stand_out(sim, at, 1)
	told = _about_quests(_step_to(sim, both))
	assert_eq(told[0].kind, SimEvent.Kind.QUEST_FOUND, "found again")
	assert_eq(told[1].kind, SimEvent.Kind.QUEST_STARTED, "and begun")

	# Taken off the stage on the way.
	sim = _short_of(FLAT, first.x, at, 1)
	_step_to(sim, [SimEvent.Kind.QUEST_FOUND])
	sim.expedition.depth = at.x + 1
	sim.expedition._place(sim.labyrinth.level(at.x + 1).course.entry)
	assert_eq(sim.expedition.work.found(), Vector2i(0, -1), "left behind with the stage")
	sim.expedition.depth = at.x
	_stand_out(sim, at, 1)
	told = _about_quests(_step_to(sim, [SimEvent.Kind.QUEST_FOUND]))
	assert_eq(told.size(), 1, "found again on return")


# --- R6 ------------------------------------------------------------------------


func test_r6_gates_are_untouched() -> void:
	# A side path off a room holding a quest: the quest first, then the path.
	var first_quest: int = 0
	for seed_value: int in range(1, 60):
		var sim := winding_simulation(seed_value)
		for index: int in sim.labyrinth.level(1).side_paths.size():
			var at := Vector2i(
				1,
				sim.labyrinth.level(1).course.chamber_at(
					sim.labyrinth.level(1).side_paths[index].at
				)
			)
			# Nobody of the first four spots a trap.
			if at.y < 0 or sim.expedition.chambers.quest_in(1, at.y) in [&"", WIRE]:
				continue
			for way: int in [1, -1]:
				first_quest += 1
				_quest_before_the_path(seed_value, at, way)
		if first_quest >= 6:
			break
	assert_gte(first_quest, 4, "rooms with a quest and a side path tried")


func _quest_before_the_path(seed_value: int, at: Vector2i, way: int) -> void:
	var what: String = "seed %d room %d way %d" % [seed_value, at.y, way]
	var sim: Simulation = _short_of(WINDING, seed_value, at, way)
	var e: Expedition = sim.expedition
	e.side_paths = Expedition.SidePaths.EXPLORE
	for index: int in sim.labyrinth.level(1).side_paths.size():
		var path: SidePath = sim.labyrinth.level(1).side_paths[index]
		if sim.labyrinth.level(1).course.chamber_at(path.at) != at.y:
			e._side._opened[Vector2i(1, index)] = 0  # only this room's paths
	var events: Array[SimEvent] = _step_to(sim, [SimEvent.Kind.CACHE_OPENED], 900)
	var order: Array[SimEvent.Kind] = []
	for event: SimEvent in events:
		if (
			event.kind
			in [
				SimEvent.Kind.QUEST_FOUND,
				SimEvent.Kind.QUEST_STARTED,
				SimEvent.Kind.QUEST_DONE,
				SimEvent.Kind.GATE_STARTED,
				SimEvent.Kind.GATE_OPENED,
				SimEvent.Kind.CACHE_OPENED
			]
		):
			order.append(event.kind)
	assert_eq(
		order,
		(
			[
				SimEvent.Kind.QUEST_FOUND,
				SimEvent.Kind.QUEST_STARTED,
				SimEvent.Kind.QUEST_DONE,
				SimEvent.Kind.GATE_STARTED,
				SimEvent.Kind.GATE_OPENED,
				SimEvent.Kind.CACHE_OPENED
			]
			as Array[SimEvent.Kind]
		),
		"%s: the quest, then the gate, each told once" % what
	)


# --- R7 ------------------------------------------------------------------------


func test_r7_a_run_without_quests_is_unchanged() -> void:
	for row: Array in QUIET_RUNS:
		var shape: Labyrinth.Shape = row[0]
		var seed_value: int = row[1]
		var ticks: int = row[2]
		var hash_before: int = row[3]
		var sim := Simulation.new(seed_value, shape)
		var events: Array[SimEvent] = run_ticks(sim, ticks)
		assert_eq(_about_quests(events).size(), 0, "seed %d meets no quest" % seed_value)
		assert_eq(sim.state_hash(), hash_before, "seed %d plays as it did" % seed_value)


# --- R8 ------------------------------------------------------------------------


func test_r8_the_game_plays_it() -> void:
	# The game's stages are winding ones; a wanderer's quest speaks as it is found. Of twelve games'
	# rooms, the one the party has the least way through, where its line stands closest.
	var seed_value: int = 0
	var at := Vector2i(0, -1)
	var least: float = INF
	for tried: int in range(1, 13):
		var level_of: Labyrinth = winding_simulation(tried).labyrinth
		for room: Vector2i in _quest_rooms(WINDING, tried, 3, WANDERER):
			var stretch: Vector2 = level_of.level(room.x).course.stretch_of(room.y)
			if stretch.y - stretch.x < least:
				least = stretch.y - stretch.x
				seed_value = tried
				at = room
	assert_lt(least, 4.0, "(a room with no way through for a line of four)")
	for level: int in [ABLE_LEVEL, 1]:
		var made: Simulation = winding_simulation(seed_value)
		raise_party(made, level)
		var main: Main = _main_of(made)
		var sim: Simulation = main.simulation
		sim.set_auto_push(false)
		sim.expedition.side_paths = Expedition.SidePaths.PRESS_ON
		sim.expedition.depth = at.x
		sim.expedition.target_depth = at.x
		sim.expedition.deepest_depth = at.x
		_stand_out(sim, at, 1)
		_play_through(main, at, level == ABLE_LEVEL)


## Three and four menders working a quest whose prop is by a wall: each has a spot of its own inside
## the room, and a mutter that comes due while the "QUEST!" still shows is said after the lead's
## first line.
func test_r8_many_workers_by_a_wall() -> void:
	var found := Vector3i(0, 0, -1)
	var nearest: float = INF
	for tried: int in range(1, 33):
		var labyrinth: Labyrinth = winding_simulation(tried).labyrinth
		for room: Vector2i in _quest_rooms(WINDING, tried, 3, WANDERER):
			var level: LabyrinthLevel = labyrinth.level(room.x)
			var rect: Rect2i = level.chambers[room.y].rect
			var column: float = QuestPlaces.column(level, room.y)
			var gap: float = minf(column - rect.position.x, rect.end.x - column)
			if gap < nearest:
				nearest = gap
				found = Vector3i(tried, room.x, room.y)
	var most: float = (QuestProps.WORK_GAP + QuestStage.BEHIND + QuestStage.WALL_GAP) / World.TILE
	assert_lt(nearest, most, "(a prop too near a wall for a fourth worker beyond it)")
	var at := Vector2i(found.y, found.z)
	for count: int in [3, 4]:
		var made: Simulation = winding_simulation(found.x)
		raise_party(made, ABLE_LEVEL)
		for hero: Hero in made.party.heroes.slice(4 - count):
			hero.skill = &"mender"
		var main: Main = _main_of(made)
		var sim: Simulation = main.simulation
		sim.set_auto_push(false)
		sim.expedition.side_paths = Expedition.SidePaths.PRESS_ON
		sim.expedition.depth = at.x
		sim.expedition.target_depth = at.x
		sim.expedition.deepest_depth = at.x
		_stand_out(sim, at, 1)
		_work_by_a_wall(main, at, count)


func _work_by_a_wall(main: Main, at: Vector2i, count: int) -> void:
	var stage: QuestStage = main.world.quest_stage
	var walls: Vector2 = QuestProps.floor_span(main.world.labyrinth_view, at.x, at.y)
	var parts: Array[StringName] = [&"effects", &"hud", &"milestones", &"moment"]
	var mutters: Dictionary[String, bool] = {}
	var seen: bool = false
	for i: int in 3000:
		_frame(main, 1 if i % PlayFixture.FRAMES_PER_TICK == 0 else 0, STEP, parts)
		if not stage.is_working():
			if seen:
				break
			continue
		seen = true
		assert_eq(stage.workers().size(), count, "%d work" % count)
		var taken: Array[float] = []
		for hero: Hero in main.simulation.party.heroes:
			var x: float = stage.goal_for(hero.id, Vector2.INF).x
			assert_between(
				x, walls.x, walls.y, "%d work: hero %d is in the room" % [count, hero.id]
			)
			for other: float in taken:
				assert_gte(absf(x - other), QuestStage.BEHIND - SLACK, "in a spot of its own")
			taken.append(x)
			var line: String = main.world.bubbles.line_of(hero.id)
			for known: QuestLine in Content.quest(WANDERER).lines:
				if known.beat == &"work" and known.text == line:
					mutters["%d %s" % [hero.id, line]] = true
	assert_true(seen, "%d worked it" % count)
	if count == 4:
		assert_eq(mutters.size(), 2, "both mutters are said: %s" % [mutters.keys()])


## Plays the quest at [param at] through in [param main], from before its room until it is done
## ([param able]) or a while after it is missed.
func _play_through(main: Main, at: Vector2i, able: bool) -> void:
	var what: String = "a quest %s" % ("done" if able else "missed")
	var parts: Array[StringName] = [&"effects", &"hud", &"milestones", &"moment"]
	var heard: Array[SimEvent] = []
	main.world.sim_event.connect(func(event: SimEvent) -> void: heard.append(event))
	var lines_before: int = main.hud.journal.lines().size()
	var callouts: int = 0
	var words: int = 0
	var after: int = 0
	var spoken: bool = false
	var lead_spoke: bool = false
	for i: int in 3000:
		_frame(main, 1 if i % PlayFixture.FRAMES_PER_TICK == 0 else 0, STEP, parts)
		var told: Array[SimEvent] = _about_quests(heard)
		if told.size() < 2:
			var early: int = (
				main.world.fx.count(&"quest_callout") + main.world.fx.count(&"quest_text")
			)
			assert_eq(early, 0, "%s: no word before it begins" % what)
			assert_false(main.world.quest_stage.is_working(), "%s: nobody works yet" % what)
			for hero: Hero in main.simulation.party.heroes:
				assert_false(main.world.quest_stage.sits(hero.id), "%s: nobody sits yet" % what)
		if told.is_empty():
			assert_false(_wanderer_speaks(main), "%s: no line said before the find" % what)
		callouts = maxi(callouts, main.world.fx.count(&"quest_callout"))
		words = maxi(words, main.world.fx.count(&"quest_text"))
		spoken = spoken or _wanderer_speaks(main)
		if main.world.quest_stage.is_working():
			_clear_of_the_work(main, at)
			var lead: int = main.simulation.expedition.work.worker_id()
			var speaks: bool = lead >= 0 and main.world.bubbles.bubble_of(lead) != null
			lead_spoke = lead_spoke or speaks
			var called: bool = main.world.fx.count(&"quest_callout") > 0
			assert_false(speaks and called, "%s: no line over the callout" % what)
		if told.size() >= (3 if able else 2):
			after += 1
			if after > 60:
				break
	var kinds: Array[SimEvent.Kind] = []
	for event: SimEvent in _about_quests(heard):
		kinds.append(event.kind)
	var wanted: Array[SimEvent.Kind] = [SimEvent.Kind.QUEST_FOUND, SimEvent.Kind.QUEST_STARTED]
	if able:
		wanted.append(SimEvent.Kind.QUEST_DONE)
	else:
		wanted[1] = SimEvent.Kind.QUEST_MISSED
	assert_eq(kinds, wanted, "%s: each told once" % what)
	assert_eq(callouts, 1 if able else 0, "%s: one callout a worker" % what)
	assert_eq(words, 1, "%s: its words, once" % what)
	assert_eq(lead_spoke, able, "%s: the lead speaks at its work" % what)
	assert_true(spoken, "%s: the wanderer speaks once it is found" % what)
	var about: int = 0
	for line: String in main.hud.journal.lines().slice(lines_before):
		about += int(line.to_lower().contains("wanderer"))
	assert_eq(about, 1, "%s: one line in the journal" % what)


static func _wanderer_speaks(main: Main) -> bool:
	return main.world.bubbles.bubble_of(main.world.quest_props.story.subject()) != null


## Every hero who watches the work has a place of its own in the room, clear of the prop and of
## each worker's spot.
func _clear_of_the_work(main: Main, at: Vector2i) -> void:
	var stage: QuestStage = main.world.quest_stage
	var spots: Array[float] = [main.world.quest_props.at(at.x, at.y).spot().x]
	for id: int in stage.workers():
		spots.append(stage.goal_for(id, Vector2.INF).x)
	var walls: Vector2 = QuestProps.floor_span(main.world.labyrinth_view, at.x, at.y)
	for hero: Hero in main.simulation.party.heroes:
		if stage.workers().has(hero.id):
			continue
		assert_true(stage.sits(hero.id), "hero %d has a place to watch from" % hero.id)
		var x: float = stage.goal_for(hero.id, Vector2.INF).x
		assert_between(x, walls.x, walls.y, "hero %d watches in the room" % hero.id)
		for taken: float in spots:
			assert_gte(absf(x - taken), QuestStage.WATCH_GAP - SLACK, "hero %d is clear" % hero.id)
		spots.append(x)
