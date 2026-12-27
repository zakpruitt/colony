extends MainFixture
## Spec 195: a stage's picture, its decoration and its monsters' sprites are made a part a frame
## before the stage can be seen, hidden, and swapped in at the crossing; nothing shown changes.

const TILE: int = LabyrinthView.TILE
const AREAS: Array[StringName] = [&"mossy_hollow", &"old_crypt"]
const SEEDS: Array[int] = [1, 2, 3]
## More calls than any stage takes to make.
const MANY: int = 400

## "built N" and "freed N", in the order the view said them.
var _heard: Array[String] = []


func before_each() -> void:
	_heard = []


# --- R2 --------------------------------------------------------------------------


func test_r2_a_stage_is_built_over_several_frames() -> void:
	# Not zoned: the stage next to the focus is made a budget a call, and told of once, whole.
	var labyrinth := Labyrinth.new(3)
	var plain: LabyrinthView = _plain_view(labyrinth)
	var focus := Vector2(10.0, labyrinth.level(1).floor_y)
	plain.set_focus(focus)
	assert_eq(_heard, ["built 1"], "the stage the focus is on is whole at once")
	assert_null(plain.get_node_or_null("Depth2"), "the next one is not built in that call")
	var calls: int = 0
	while not _heard.has("built 2") and calls < MANY:
		var before: int = StageBuild.worked
		plain.set_focus(focus)
		calls += 1
		assert_between(StageBuild.worked - before, 1, LabyrinthView.BUILD_STEPS, "a budget a call")
	assert_gt(calls, 5, "it took several calls (%d)" % calls)
	assert_eq(_heard, ["built 1", "built 2"], "and was told of once, when whole")
	assert_not_null(plain.get_node_or_null("Depth2"), "it is built")
	for i: int in 10:
		plain.set_focus(focus)
	assert_eq(_heard, ["built 1", "built 2"], "nothing more is built or told")

	# Zoned, as the game is: the stage ahead is made the same way, its decoration after it.
	_heard.clear()
	var maze: Labyrinth = winding_labyrinth(2)
	var view: LabyrinthView = zoned_view(maze, 1, AREAS[0])
	var ambience: Ambience = _ambience(view)
	_note_signals(view)
	view.ahead = 2
	var here := Vector2(0.0, maze.level(1).floor_y)
	view.resting = true
	var rested: int = StageBuild.worked + AmbienceLevel.worked
	for i: int in 10:
		view.set_focus(here)
		ambience.advance(0.0)
	assert_eq(StageBuild.worked + AmbienceLevel.worked, rested, "a full frame makes nothing")
	view.resting = false
	calls = 0
	while view.made_ahead() != 2 and calls < MANY:
		var before: int = StageBuild.worked
		view.set_focus(here)
		calls += 1
		assert_between(StageBuild.worked - before, 1, LabyrinthView.BUILD_STEPS, "a budget a call")
	assert_gt(calls, 20, "a winding stage takes many calls (%d)" % calls)
	assert_eq(view.made_ahead(), 2, "the stage ahead is whole")
	var frames: int = 0
	while ambience.made_ahead() != 2 and frames < MANY:
		var before: int = AmbienceLevel.worked
		ambience.advance(0.0)
		frames += 1
		assert_lte(AmbienceLevel.worked - before, Ambience.AHEAD_PARTS, "a part of it a frame")
	assert_gt(frames, 10, "its decoration takes many frames (%d)" % frames)
	assert_eq(_heard, [], "nothing is told of before it is shown")
	var rushed: int = StageBuild.rushed
	var placed: int = AmbienceLevel.worked
	view.set_focus(Vector2(0.0, maze.level(2).floor_y))
	assert_eq(_heard, ["freed 1", "built 2"], "told once, at the crossing")
	assert_eq(StageBuild.rushed, rushed, "with nothing of its picture left to make")
	assert_eq(AmbienceLevel.worked, placed, "nor of its decoration")
	assert_not_null(ambience.level(2), "which is the one placed ahead")


func test_r2_the_game_has_the_next_stage_ready_at_the_crossing() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	raise_party(sim, 40)
	sim.set_target_depth(2)
	var world: World = main.world
	var rushed: int = StageBuild.rushed
	var taken: int = StageCast.taken
	var most: int = 0
	var frames: int = 0
	var view: LabyrinthView = world.labyrinth_view
	var run: Expedition = sim.expedition
	# Frames in which the party was far from the way on, frames with events to show while the
	# stage was being made, and quiet ones in which some of it was made.
	var far: int = 0
	var full: int = 0
	var worked_in: int = 0
	var heard: Array[int] = [0]
	world.sim_event.connect(func(_event: SimEvent) -> void: heard[0] += 1)
	while world.shown_stage() == 1 and frames < LIMIT_TICKS_5_MIN:
		var before: int = StageBuild.worked
		var placed: int = AmbienceLevel.worked
		var sprites: int = world.cast.ahead._made.size()
		var was_begun: bool = view.ahead == 2
		heard[0] = 0
		_frame(main, 1, STEP, [&"hud"])
		world.ambience.advance(STEP)
		var done: int = StageBuild.worked - before + AmbienceLevel.worked - placed
		done += world.cast.ahead._made.size() - sprites
		if view.ahead == 2 and not was_begun:
			var left: float = ClimbProgress.seconds_to_leave(run)
			assert_lte(left, StageCast.AHEAD_SECONDS, "begun only near leaving (%.1f s)" % left)
		if view.ahead != 2:
			assert_eq(done, 0, "nothing is made before the stage is begun")
			if ClimbProgress.stage_ahead(run) == 2:
				far += 1
		elif heard[0] > 0:
			full += 1
			if done > 0:
				fail_test("frame %d shows %d events and made %d ahead" % [frames, heard[0], done])
		elif done > 0:
			worked_in += 1
		most = maxi(most, StageBuild.worked - before)
		frames += 1
	assert_eq(world.shown_stage(), 2, "the world shows the second stage")
	assert_gt(far, 100, "it was on its way, far from the way on, for a long while (%d)" % far)
	assert_gt(full, 5, "frames with events came while the stage was made (%d)" % full)
	assert_gt(worked_in, 50, "and it was made in the quiet ones (%d)" % worked_in)
	assert_eq(world.labyrinth_view.built_depths(), [2], "and it alone is built")
	assert_eq(StageBuild.rushed, rushed, "none of its picture was made in the frame it was shown")
	assert_lte(most, LabyrinthView.BUILD_STEPS, "it was made a budget a frame")
	assert_gt(StageCast.taken, taken, "and its monsters' sprites were made before")
	assert_eq(world.ambience.built_depths(), [2], "its decoration is the one shown")


func test_r2_the_stage_ahead_is_where_the_party_is_going() -> void:
	var sim: Simulation = winding_simulation(4)
	raise_party(sim, 40)
	var run: Expedition = sim.expedition
	assert_eq(ClimbProgress.stage_ahead(run), 1, "at its target, nowhere else")
	sim.set_target_depth(3)
	sim.step()
	assert_eq(ClimbProgress.stage_ahead(run), 2, "sent deeper, the next stage down")
	var climbing: Callable = func() -> bool: return run.state == Expedition.State.CLIMBING
	assert_true(step_until(sim, climbing, LIMIT_TICKS_5_MIN), "it reaches the way on")
	assert_eq(ClimbProgress.stage_ahead(run), 2, "climbing, the stage it climbs to")
	var arrived: Callable = func() -> bool: return run.depth == 2
	assert_true(step_until(sim, arrived, LIMIT_TICKS_5_MIN), "it arrives")
	assert_eq(ClimbProgress.stage_ahead(run), 3, "then the one after")
	sim.set_target_depth(1)
	sim.step()
	assert_eq(ClimbProgress.stage_ahead(run), 1, "sent back, the stage before")
	var hash_before: int = sim.state_hash()
	ClimbProgress.stage_ahead(run)
	assert_eq(sim.state_hash(), hash_before, "asking changes nothing")
	assert_eq(ClimbProgress.seconds_to_leave(run), 0.0, "climbing, it has left")
	assert_eq(sim.state_hash(), hash_before, "nor does asking how long")
	sim.set_target_depth(3)
	var fallen: Callable = func() -> bool:
		_wipe(sim)
		return run.state == Expedition.State.REVIVING
	assert_true(step_until(sim, fallen, LIMIT_TICKS_5_MIN), "the party falls")
	assert_eq(ClimbProgress.stage_ahead(run), run.last_stable_depth, "fallen: where it revives")
	assert_eq(ClimbProgress.seconds_to_leave(run), 0.0, "and it is on its way")


func test_r6_a_stage_is_begun_only_near_the_way_on() -> void:
	var sim: Simulation = winding_simulation(4)
	sim.set_auto_push(false)
	raise_party(sim, 40)
	var run: Expedition = sim.expedition
	assert_eq(ClimbProgress.seconds_to_leave(run), INF, "at its target it leaves for nowhere")
	assert_eq(StageCast.stage_to_make(run, 0), 0, "so no stage is made")
	sim.set_target_depth(2)
	sim.step()
	var far: float = ClimbProgress.seconds_to_leave(run)
	assert_gt(far, StageCast.AHEAD_SECONDS, "sent deeper from the start, the way on is far")
	assert_eq(StageCast.stage_to_make(run, 0), 0, "far from the way on, nothing is begun")
	assert_eq(StageCast.stage_to_make(run, 2), 2, "a stage begun stays wanted")
	var near: Callable = func() -> bool:
		return ClimbProgress.seconds_to_leave(run) <= StageCast.AHEAD_SECONDS
	assert_true(step_until(sim, near, LIMIT_TICKS_5_MIN), "it nears the way on")
	assert_eq(run.depth, 1, "still on the first stage")
	assert_eq(StageCast.stage_to_make(run, 0), 2, "near it, the stage is begun")
	var left: float = ClimbProgress.seconds_to_leave(run)
	var tiles: float = absf(PartyPlaces.course(run).exit - run.x)
	assert_almost_eq(left, tiles / Expedition.PARTY_SPEED, 0.01, "the walk left, at its speed")
	sim.set_target_depth(1)
	sim.step()
	assert_eq(StageCast.stage_to_make(run, 2), 0, "sent elsewhere, it is wanted no more")

	# An idle view makes nothing: no build begun, none worked on.
	var view: LabyrinthView = zoned_view(winding_labyrinth(4), 1, AREAS[0])
	var worked: int = StageBuild.worked
	for i: int in 20:
		view.set_focus(Vector2(0.0, view.labyrinth.level(1).floor_y))
	assert_eq(StageBuild.worked, worked, "nothing ahead: nothing is worked on")
	assert_eq(view.get_child_count(), 1, "and nothing but the stage shown is in the view")


func test_r6a_monsters_made_ahead_keep_their_own_phases() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	raise_party(sim, 40)
	sim.set_target_depth(2)
	var world: World = main.world
	var taken: int = StageCast.taken
	var count: int = 0
	var frames: int = 0
	while world.shown_stage() == 1 and frames < LIMIT_TICKS_5_MIN:
		count = CharacterSprite._created
		_frame(main, 1, STEP, [&"hud"])
		world.ambience.advance(STEP)
		frames += 1
	assert_eq(world.shown_stage(), 2, "the world shows the second stage")
	var phases: PackedFloat32Array = []
	for child: Node in world.cast.get_children():
		var sprite: CharacterSprite = child as CharacterSprite
		if sprite != null and sprite.monster != null:
			phases.append(sprite._phase)
			var life: MonsterLife = sprite.monster
			var run_on: float = life.body.t - sprite._phase * MonsterLife.T_SPREAD
			assert_between(run_on, 0.0, 0.1, "its script's clock starts from its phase too")
			var blink: float = sprite._phase * MonsterLife.BLINK_EVERY
			assert_eq(life._blink_start, blink, "and its blink")
	assert_gt(phases.size(), 5, "the stage's monsters wait (%d)" % phases.size())
	assert_eq(StageCast.taken - taken, phases.size(), "every one of them was made ahead")
	# Built at once, each is made in the swap's frame, in the order it is added: the count then,
	# and one more for each.
	var at_once: PackedFloat32Array = []
	for i: int in phases.size():
		at_once.append(fposmod((count + i) * CharacterSprite.PHASE_SPREAD, 1.0))
	assert_eq(phases, at_once, "each has the phase it has when built at once")
	assert_eq(CharacterSprite._created, count + phases.size(), "and is counted as it is taken")
	var alike: Dictionary[float, bool] = {}
	for phase: float in phases:
		alike[snappedf(phase, 0.0001)] = true
	assert_eq(alike.size(), phases.size(), "no two alike")


# --- R2a -------------------------------------------------------------------------


func test_r2a_the_stage_ahead_is_hidden() -> void:
	var maze: Labyrinth = winding_labyrinth(5)
	var view: LabyrinthView = zoned_view(maze, 1, AREAS[0])
	var ambience: Ambience = _ambience(view)
	_note_signals(view)
	var here := Vector2(0.0, maze.level(1).floor_y)
	var alone: Array = _answers(view, ambience)
	var children: int = ambience.get_child_count()

	view.ahead = 2
	for i: int in 6:
		view.set_focus(here)
		ambience.advance(0.0)
	var ahead: Node2D = view.get_node_or_null("Ahead2")
	assert_not_null(ahead, "the stage ahead is being made")
	assert_eq(view.made_ahead(), 0, "and is not whole yet")
	assert_eq(_answers(view, ambience), alone, "part-built: every answer is the shown stage's")
	assert_eq(ahead.visibility_layer, StageBuild.HIDDEN, "part-built: no viewport draws it")
	assert_eq(_heard, [], "part-built: nothing was told")

	_make_ahead(view, ambience, here)
	assert_eq(view.made_ahead(), 2, "the stage ahead is whole")
	assert_eq(ambience.made_ahead(), 2, "and so is its decoration")
	assert_eq(_answers(view, ambience), alone, "built: every answer is the shown stage's")
	assert_eq(ahead.visibility_layer, StageBuild.HIDDEN, "built: no viewport draws it")
	assert_null(view.get_node_or_null("Depth2"), "built: it has no built stage's name")
	assert_eq(ambience.get_child_count(), children, "its decoration is in no tree")
	assert_null(ambience.level(2), "and is no level of the ambience's")
	assert_eq(_heard, [], "built: nothing was told")

	# The crossing: the signals come as they always did, and the stage ahead is the one shown.
	var order: Array[String] = []
	view.level_freed.connect(
		func(depth: int) -> void: order.append("freed %d: built %s" % [depth, view.built_depths()])
	)
	view.level_built.connect(
		func(depth: int) -> void: order.append("built %d: built %s" % [depth, view.built_depths()])
	)
	var there := Vector2(0.0, maze.level(2).floor_y)
	view.set_focus(there)
	assert_eq(_heard, ["freed 1", "built 2"], "the stage left is freed, then the new one built")
	assert_eq(order, ["freed 1: built []", "built 2: built [2]"], "each told as the view has it")
	assert_eq(view.get_node_or_null("Depth2"), ahead, "the stage made ahead is the one shown")
	assert_eq(ahead.visibility_layer, StageBuild.SHOWN, "and is drawn")
	assert_eq(view.made_ahead(), 0, "nothing is ahead now")
	assert_eq(ambience.built_depths(), [2], "the ambience decorates the stage shown")
	assert_true(ambience.level(2).is_inside_tree(), "with the decoration placed ahead")

	# A wipe mid-build: the party will not come to the stage being made.
	_heard.clear()
	view.ahead = 3
	var third: Node2D = _begun(view, there, 3)
	assert_not_null(third, "the third stage is being made")
	view.ahead = 1
	view.set_focus(there)
	assert_null(view.get_node_or_null("Ahead3"), "turned away, it is no stage ahead")
	assert_eq(third.visibility_layer, StageBuild.HIDDEN, "and stays undrawn until it is freed")
	for i: int in 12:
		view.set_focus(there)
		ambience.advance(0.0)
	assert_false(is_instance_valid(third), "it is freed")
	assert_eq(_heard, [], "and nothing was told of it")
	assert_eq(view.built_depths(), [2], "the stage shown is as it was")

	# Another area mid-build: the stage ahead goes with the labyrinth, untold.
	view.show_labyrinth(winding_labyrinth(6))
	assert_eq(_heard, ["freed 2"], "only the stage shown is told of")
	assert_eq(view.made_ahead(), 0, "nothing is ahead")
	assert_null(view.get_node_or_null("Ahead1"), "nor being made")


# --- R3 --------------------------------------------------------------------------


func test_r3_a_question_finishes_the_stage() -> void:
	var labyrinth := Labyrinth.new(7)
	var whole: LabyrinthView = _plain_view(labyrinth, false)
	var focus := Vector2(10.0, labyrinth.level(1).floor_y)
	whole.set_focus(focus)
	whole.built_depths()
	var room: LabyrinthChamber = labyrinth.level(2).chambers[1]
	var tile: Vector2i = room.rect.position + Vector2i(1, 1)
	var point: Vector2 = Vector2(tile * TILE) + Vector2(3, 3)
	var questions: Dictionary[String, Callable] = {
		"shapes": func(view: LabyrinthView) -> Variant: return view.shapes(2) == null,
		"doorways": func(view: LabyrinthView) -> Variant: return view.doorways(2),
		"is_open": func(view: LabyrinthView) -> Variant: return view.is_open(tile),
		"ceiling_over": func(view: LabyrinthView) -> Variant: return view.ceiling_over(point),
		"visuals_at": func(view: LabyrinthView) -> Variant: return view.visuals_at(tile),
		"open_rects_near": func(view: LabyrinthView) -> Variant: return view.open_rects_near(2),
		"built_depths": func(view: LabyrinthView) -> Variant: return view.built_depths(),
	}
	for question: String in questions:
		_heard.clear()
		var view: LabyrinthView = _plain_view(labyrinth)
		assert_not_null(_begun(view, focus, 2), "%s: the second stage is in the making" % question)
		assert_eq(_heard, ["built 1"], "%s: and is part-built" % question)
		var ask: Callable = questions[question]
		var answer: Variant = ask.call(view)
		var expected: Variant = ask.call(whole)
		var same: bool = answer == expected
		assert_true(same, "%s: answers as a whole stage does" % question)
		assert_eq(_heard, ["built 1", "built 2"], "%s: the stage was finished to answer" % question)
		assert_eq(_cells(view, 2), _cells(whole, 2), "%s: tile for tile" % question)
		view.free()

	# Another labyrinth, and a far jump of the focus, leave nothing part-built.
	_heard.clear()
	var jumper: LabyrinthView = _plain_view(labyrinth)
	assert_not_null(_begun(jumper, focus, 2), "the second stage is in the making")
	jumper.set_focus(Vector2(10.0, labyrinth.level(7).floor_y))
	assert_null(jumper.get_node_or_null("Ahead2"), "a far jump: it is no longer")
	assert_false(_heard.has("built 2"), "and was never told of")
	assert_true(_heard.has("built 7"), "the stage jumped to is whole")
	assert_eq(_cells(jumper, 7), _cells_at_once(labyrinth, 7), "tile for tile")
	jumper.show_labyrinth(Labyrinth.new(8))
	for child: Node in jumper.get_children():
		assert_false(
			String(child.name).begins_with("Ahead"), "another labyrinth: none is in the making"
		)
	assert_eq(jumper.built_depths(), [] as Array[int], "and none is built")

	# Zoned: the party arrives before the stage ahead is whole.
	_heard.clear()
	var maze: Labyrinth = winding_labyrinth(7)
	var zoned: LabyrinthView = zoned_view(maze, 1, AREAS[1])
	_note_signals(zoned)
	zoned.ahead = 2
	for i: int in 5:
		zoned.set_focus(Vector2(0.0, maze.level(1).floor_y))
	assert_eq(zoned.made_ahead(), 0, "the stage ahead is part-built")
	zoned.set_focus(Vector2(0.0, maze.level(2).floor_y))
	assert_eq(_heard, ["freed 1", "built 2"], "arrived at: it is finished and shown")
	var at_once: LabyrinthView = zoned_view(maze, 2, AREAS[1])
	assert_eq(_stage_print(zoned, 2), _stage_print(at_once, 2), "whole, as one built at once")

	# Zoned: the party arrives with the picture whole and the decoration part-placed.
	var dressed_once: Ambience = _ambience(at_once)
	for parts: int in [1, 9, 40]:
		var part: LabyrinthView = zoned_view(maze, 1, AREAS[1])
		var dressed: Ambience = _ambience(part)
		part.ahead = 2
		for i: int in MANY:
			if part.made_ahead() != 2:
				part.set_focus(Vector2(0.0, maze.level(1).floor_y))
		assert_eq(part.made_ahead(), 2, "the picture ahead is whole")
		var placed: int = AmbienceLevel.worked
		for i: int in parts:
			dressed.advance(0.0)
		assert_eq(AmbienceLevel.worked - placed, parts, "%d parts of its decoration" % parts)
		assert_eq(dressed.made_ahead(), 0, "%d parts: the decoration is part-placed" % parts)
		part.set_focus(Vector2(0.0, maze.level(2).floor_y))
		var finished: Array = _decoration_print(dressed.level(2))
		var expected: Array = _decoration_print(dressed_once.level(2))
		var as_once: bool = finished == expected
		assert_true(as_once, "%d parts: finished at the swap, as one placed at once" % parts)

	# Zoned: the party arrives with the decoration whole and the dark's places part-listed.
	var level: LabyrinthLevel = maze.level(2)
	dressed_once.seen.follow(level, at_once.shapes(2), dressed_once.rooms, true)
	var places: Array = _seen_print(dressed_once.seen)
	assert_gt(places.size(), 8, "the stage has places to list")
	for listed: int in [0, 1, 3]:
		var part: LabyrinthView = zoned_view(maze, 1, AREAS[1])
		var dressed: Ambience = _ambience(part)
		part.ahead = 2
		for i: int in MANY:
			if dressed._ahead == null or not dressed._ahead.is_built():
				part.set_focus(Vector2(0.0, maze.level(1).floor_y))
				dressed.advance(0.0)
		assert_true(dressed._ahead.is_built(), "the decoration ahead is whole")
		for i: int in listed:
			dressed.advance(0.0)
		assert_eq(dressed.made_ahead(), 0, "%d frames: its places are part-listed" % listed)
		part.set_focus(Vector2(0.0, level.floor_y))
		dressed.seen.follow(level, part.shapes(2), dressed.rooms, true)
		var same_places: bool = _seen_print(dressed.seen) == places
		assert_true(same_places, "%d frames: listed whole at the swap, as at once" % listed)


# --- R4 --------------------------------------------------------------------------


func test_r4_built_in_steps_is_built_whole() -> void:
	for seed_value: int in SEEDS:
		for area: StringName in AREAS:
			for shape: Labyrinth.Shape in [Labyrinth.Shape.FLAT, Labyrinth.Shape.WINDING]:
				var what: String = "seed %d %s shape %d" % [seed_value, area, shape]
				var maze := Labyrinth.new(seed_value, AreaTravel.label(area), shape)
				var once: LabyrinthView = zoned_view(maze, 2, area)
				var once_dressed: Ambience = _ambience(once)
				var stepped: LabyrinthView = zoned_view(maze, 1, area)
				var dressed: Ambience = _ambience(stepped)
				stepped.ahead = 2
				_make_ahead(stepped, dressed, Vector2(0.0, maze.level(1).floor_y))
				assert_eq(dressed.made_ahead(), 2, "%s: made ahead" % what)
				var rushed: int = StageBuild.rushed
				stepped.set_focus(Vector2(0.0, maze.level(2).floor_y))
				assert_eq(StageBuild.rushed, rushed, "%s: nothing was left to make" % what)
				var picture: Array = _stage_print(stepped, 2)
				assert_gt(picture.size(), 4, "%s: there is a picture to compare" % what)
				assert_eq(picture, _stage_print(once, 2), "%s: the picture, node for node" % what)
				var decoration: Array = _decoration_print(dressed.level(2))
				var expected: Array = _decoration_print(once_dressed.level(2))
				assert_eq(decoration.size(), expected.size(), "%s: as much decoration" % what)
				for i: int in mini(decoration.size(), expected.size()):
					var piece: Variant = decoration[i]
					var wanted: Variant = expected[i]
					if piece != wanted:
						fail_test("%s: decoration %d is %s, not %s" % [what, i, piece, wanted])
						break
				for view: LabyrinthView in [once, stepped]:
					view.get_parent().remove_child(view)
					view.queue_free()

	# Not zoned: a neighbour made in steps is the neighbour made at once.
	for seed_value: int in SEEDS:
		var labyrinth := Labyrinth.new(seed_value)
		var focus := Vector2(10.0, labyrinth.level(2).floor_y)
		var stepped: LabyrinthView = _plain_view(labyrinth, false)
		stepped.set_focus(focus)
		var calls: int = 0
		while stepped.get_node_or_null("Depth3") == null and calls < MANY:
			stepped.set_focus(focus)
			calls += 1
		assert_gt(calls, 5, "seed %d: the neighbours took several calls" % seed_value)
		for depth: int in [1, 3]:
			var expected: Array = _cells_at_once(labyrinth, depth)
			assert_eq(_cells(stepped, depth), expected, "seed %d stage %d" % [seed_value, depth])


# --- R5 --------------------------------------------------------------------------


func test_r5_a_stage_left_is_not_kept_half_made() -> void:
	# Not zoned: the focus goes on a stage and comes back before the one beyond is whole.
	var labyrinth := Labyrinth.new(9)
	var view: LabyrinthView = _plain_view(labyrinth)
	view.set_focus(Vector2(10.0, labyrinth.level(3).floor_y))
	view.built_depths()
	assert_eq(_heard, ["built 3", "built 2", "built 4"], "stages 2 to 4 are built")
	var fifth: Node2D = _begun(view, Vector2(10.0, labyrinth.level(4).floor_y), 5)
	assert_not_null(fifth, "the fifth stage is in the making")
	view.set_focus(Vector2(10.0, labyrinth.level(3).floor_y))
	assert_null(view.get_node_or_null("Ahead5"), "turned back: it is no longer")
	for i: int in 12:
		view.set_focus(Vector2(10.0, labyrinth.level(3).floor_y))
	assert_false(is_instance_valid(fifth), "it is freed")
	assert_false(_heard.has("built 5"), "it was never told of as built")
	assert_false(_heard.has("freed 5"), "nor as freed")

	# A walk up and down, turning at every sort of moment: a stage is whole or gone, and freed
	# only if it was built.
	var walk: Array[int] = [3, 4, 4, 5, 5, 5, 6, 2, 2, 3, 3, 3, 3, 7, 7, 1, 1, 1, 2, 9, 9, 4, 4]
	for depth: int in walk:
		for i: int in 1 + depth % 4:
			view.set_focus(Vector2(10.0, labyrinth.level(depth).floor_y))
		_check_pairs(view)
	view.built_depths()
	_check_pairs(view)
	for child: Node in view.get_children():
		assert_false(String(child.name).begins_with("Ahead"), "none is left in the making")

	# Zoned: the party turns back mid-build, then arrives after all.
	_heard.clear()
	var maze: Labyrinth = winding_labyrinth(9)
	var zoned: LabyrinthView = zoned_view(maze, 1, AREAS[0])
	var ambience: Ambience = _ambience(zoned)
	_note_signals(zoned)
	var here := Vector2(0.0, maze.level(1).floor_y)
	zoned.ahead = 2
	for i: int in 8:
		zoned.set_focus(here)
		ambience.advance(0.0)
	zoned.ahead = 0
	zoned.set_focus(here)
	assert_null(zoned.get_node_or_null("Ahead2"), "turned back: the stage ahead is gone")
	assert_eq(_heard, [], "untold")
	zoned.ahead = 2
	_make_ahead(zoned, ambience, here)
	zoned.ahead = 0
	zoned.set_focus(here)
	ambience.advance(0.0)
	assert_eq(zoned.made_ahead(), 0, "made whole and then not wanted: gone too")
	assert_eq(ambience.made_ahead(), 0, "with its decoration")
	assert_eq(_heard, [], "untold")
	zoned.set_focus(Vector2(0.0, maze.level(2).floor_y))
	assert_eq(_heard, ["freed 1", "built 2"], "arrived at after all: built at once")
	assert_eq(_stage_print(zoned, 2), _stage_print(zoned_view(maze, 2, AREAS[0]), 2), "and whole")


# --- Helpers ---------------------------------------------------------------------


func _note_signals(view: LabyrinthView) -> void:
	view.level_built.connect(func(depth: int) -> void: _heard.append("built %d" % depth))
	view.level_freed.connect(func(depth: int) -> void: _heard.append("freed %d" % depth))


## A view that is not zoned, in the tree, listened to unless [param heard] is false.
func _plain_view(labyrinth: Labyrinth, heard: bool = true) -> LabyrinthView:
	var view := LabyrinthView.new()
	view.labyrinth = labyrinth
	add_child_autofree(view)
	if heard:
		_note_signals(view)
	return view


## An ambience over [param view], moved on only by the test.
func _ambience(view: LabyrinthView) -> Ambience:
	var ambience := Ambience.new()
	view.add_child(ambience)
	ambience.set_process(false)
	ambience.setup(view)
	return ambience


## Calls of [param view] at [param here] until stage [param depth] has a node in the making,
## which it returns: null if it never has, or is built first.
func _begun(view: LabyrinthView, here: Vector2, depth: int) -> Node2D:
	for i: int in 30:
		view.set_focus(here)
		var node: Node2D = view.get_node_or_null("Ahead%d" % depth)
		if node != null:
			return node
	return null


## Frames played at [param here] until the stage ahead and its decoration are whole.
func _make_ahead(view: LabyrinthView, ambience: Ambience, here: Vector2) -> void:
	for i: int in MANY:
		if view.made_ahead() == view.ahead and ambience.made_ahead() == view.ahead:
			return
		view.set_focus(here)
		ambience.advance(0.0)


## Everything [param view] and [param ambience] answer about the stage shown and the band under
## it, where a stage ahead would be.
func _answers(view: LabyrinthView, ambience: Ambience) -> Array:
	var rows: int = view.labyrinth.band_height()
	var look: ZoneLook = view.zone_look()
	var answers: Array = [look.band, look.stage, view.built_depths(), view.cuts]
	answers.append([view.shapes(1), view.doorways(1), view.open_rects_near(1)])
	var open: PackedByteArray = []
	var visuals: Array[PackedStringArray] = []
	var ceilings: PackedFloat32Array = []
	for y: int in range(-2, rows * 2 + LabyrinthView.SURROUND_ROWS):
		for x: int in range(0, Labyrinth.LEVEL_WIDTH, 3):
			var tile := Vector2i(x, y)
			open.append(1 if view.is_open(tile) else 0)
			visuals.append(view.visuals_at(tile))
			ceilings.append(view.ceiling_over(Vector2(tile * TILE) + Vector2(4, 4)))
	answers.append_array([open, visuals, ceilings])
	answers.append_array([ambience.built_depths(), ambience.light_count()])
	var shown: int = 0
	for child: Node in view.get_children():
		var item: CanvasItem = child as CanvasItem
		if item != null and item != ambience and item.visibility_layer != StageBuild.HIDDEN:
			shown += 1
	answers.append(shown)
	return answers


## The cells of every layer of stage [param depth] as built in [param view], sorted.
func _cells(view: LabyrinthView, depth: int) -> Array:
	return _stage_print(view, depth)


## The same for a view that builds the stage at once.
func _cells_at_once(labyrinth: Labyrinth, depth: int) -> Array:
	var view: LabyrinthView = _plain_view(labyrinth, false)
	view.set_focus(Vector2(10.0, labyrinth.level(depth).floor_y))
	var cells: Array = _stage_print(view, depth)
	view.free()
	return cells


## Stage [param depth] as built in [param view], node for node and tile for tile: its node, each
## child's name, class and place, each layer's cells with their tiles, each doorway's picture.
func _stage_print(view: LabyrinthView, depth: int) -> Array:
	var stage: Node2D = view.get_node_or_null("Depth%d" % depth)
	if stage == null:
		return []
	var made: Array = [stage.name, stage.visible, stage.visibility_layer, stage.position]
	made.append(view.doorways(depth))
	for child: Node in stage.get_children():
		var item: CanvasItem = child as CanvasItem
		made.append([child.name, child.get_class(), item.visible, item.z_index, item.material])
		var layer: TileMapLayer = child as TileMapLayer
		if layer != null:
			var cells: Array[Vector2i] = layer.get_used_cells()
			cells.sort()
			var tiles: Array = []
			for cell: Vector2i in cells:
				tiles.append(
					[cell, layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell)]
				)
			made.append([layer.tile_set, layer.collision_enabled, tiles])
		var door: Sprite2D = child as Sprite2D
		if door != null:
			made.append([door.position, door.texture, door.centered])
	return made


## A level's decoration, piece for piece: its props and torches, its lights, its buried things,
## its motes, its lamplight map, its layers and where its random stream stands.
func _decoration_print(level: AmbienceLevel) -> Array:
	var made: Array = [level.name, level.depth, level.get_child_count()]
	for child: Node in level.get_children():
		var item: CanvasItem = child as CanvasItem
		made.append([child.name, item.z_index, item.z_as_relative, item.material])
	for list: Array[AmbienceProp] in [
		level.torches, level.props, level.cache_torches, level.cache_props, level.motion.emitters
	]:
		made.append(list.size())
		for prop: AmbienceProp in list:
			(
				made
				. append(
					[
						prop.name,
						prop.chamber,
						prop.anchor,
						prop.rect,
						prop.drawn_at,
						prop.decor,
						prop.texture,
						prop.frames,
						prop.frame_rate,
						prop.phase,
						prop.flip,
						prop.flame,
						prop.lit,
						prop.light != null,
					]
				)
			)
	made.append(level.lights.size())
	for light: AmbienceLight in level.lights:
		made.append([light.kind, light.position, light.radius, light.energy, light.color])
	made.append(level.details)
	made.append(level.motion.motes.size())
	for mote: AmbienceMote in level.motion.motes:
		made.append([mote.kind, mote.position, mote.velocity, mote.life, mote.age, mote.phase])
	made.append(level.motion.drip_points())
	made.append(level.exposure.get_data())
	made.append(
		[
			level._rng.state,
			level.motion._ember_timers,
			level.motion._drip_timers,
			level.motion._spans
		]
	)
	made.append(
		[
			level.motion._critter_timer,
			level.motion._glint_timer,
			level.motion._gleam_timer,
			level.motion._strays
		]
	)
	return made


## The dark's places as [param seen] has them listed: the map's place and size, and each place's
## rooms, tiles and nearness.
func _seen_print(seen: AmbienceSeen) -> Array:
	var made: Array = [seen.origin, seen._size, seen._rooms.size(), seen._links.size()]
	for place: AmbienceSeen.Place in seen._rooms + seen._links:
		made.append([place.rooms, place.inside, place.around, place.nearness])
	return made


## Every stage told of as freed was told of as built before, and what is told of as built and
## not freed is what the view has built.
func _check_pairs(view: LabyrinthView) -> void:
	var built: Dictionary[String, bool] = {}
	for line: String in _heard:
		var stage: String = line.get_slice(" ", 1)
		if line.begins_with("built"):
			assert_false(built.has(stage), "stage %s is built once at a time" % stage)
			built[stage] = true
		else:
			assert_true(built.has(stage), "stage %s was built before it was freed" % stage)
			built.erase(stage)
	var names: Array[String] = []
	for child: Node in view.get_children():
		if String(child.name).begins_with("Depth"):
			names.append(String(child.name).trim_prefix("Depth"))
	names.sort()
	var told: Array[String] = []
	told.assign(built.keys())
	told.sort()
	assert_eq(told, names, "what is told of as built is what is shown")
