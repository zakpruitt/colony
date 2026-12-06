extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/171-review-follow-ups/spec.md, one per requirement it tests here:
## where a gate's opener stands, the wanderer's sparkles, the glints' tones kept and the camp
## fire's colour. R5's tests are in test_168.

## A level at which every hero can do every quest and open every gate of its class.
const ABLE: int = 12
## Stages looked over for a gate of each kind, and seeds.
const STAGES: int = 5
const SEEDS: int = 40
## Frames played once a gate's work has started, for its opener to reach its place.
const SETTLE_FRAMES: int = 90

# --- Helpers -------------------------------------------------------------------


## The first side path closed by [param gate] over the seeds and stages, as
## Vector3i(seed, stage, place).
func _first_of_gate(gate: StringName) -> Vector3i:
	for seed_value: int in range(1, SEEDS):
		var maze: Labyrinth = winding_labyrinth(seed_value)
		for stage: int in range(1, STAGES + 1):
			var paths: Array[SidePath] = maze.level(stage).side_paths
			for index: int in paths.size():
				if paths[index].gate == gate:
					return Vector3i(seed_value, stage, index)
	fail_test("no %s in %d seeds" % [gate, SEEDS])
	return Vector3i(1, 1, 0)


## Every tone kept by the glints under [param shower] (a [QuestProps] or a [SideProps]).
static func _tones_of(shower: Node) -> Array[Vector2i]:
	return (shower.get_node("Glints") as PropGlints).toned()


# --- R1 ------------------------------------------------------------------------


func test_r1_the_opener_stands_clear_of_the_gate() -> void:
	var unclamped: Array[StringName] = []
	for kind: StringName in Content.gate_ids():
		var found: Vector3i = _first_of_gate(kind)
		_sim = winding_simulation(found.x)
		_sim.set_auto_push(false)
		set_party_level(_sim, ABLE)
		var path: SidePath = _stand_before(_sim, found.y, found.z, 1)
		_show(_sim, 1, true)
		_world.side_props.follows_mouse = false
		assert_true(_play_until(SimEvent.Kind.GATE_STARTED, 300), "%s: the work starts" % kind)
		for i: int in SETTLE_FRAMES:
			_play_frame()
		var run: Expedition = _sim.expedition
		assert_eq(run.state, Expedition.State.WORKING, "%s: still working" % kind)
		var level: LabyrinthLevel = _sim.labyrinth.level(found.y)
		var gate: Vector2 = _world.side_props.gate_spot(found.y, found.z)
		var from: float = level.course.point_at(path.at - 2.0).x * TILE
		if _is_tunnel(path):
			from = path.course.point_at(0.0).x * TILE
		var side: float = signf(from - gate.x)
		var sheet: PixelSheet = SideProps.sheet_of(kind)
		var reach: float = sheet.size.x / 2.0 + QuestProps.GATE_CLEAR
		var span: Vector2 = QuestProps.floor_span(
			_world.labyrinth_view, found.y, _room_of(level, path)
		)
		var place: float = clampf(gate.x + side * reach, span.x, span.y)
		var opener: CharacterSprite = _world.character(run.worker_id())
		var what: String = "%s (%dpx wide)" % [kind, sheet.size.x]
		assert_almost_eq(opener.position.x, place, 0.6, "%s: clear of the gate" % what)
		assert_eq(signf(opener.position.x - gate.x), side, "%s: on the side it came from" % what)
		assert_almost_eq(opener.position.y, gate.y, 0.6, "%s: on the gate's floor" % what)
		assert_between(opener.position.x, span.x, span.y, "%s: on the room's floor" % what)
		if place == gate.x + side * reach:
			unclamped.append(kind)
			assert_almost_eq(
				absf(opener.position.x - gate.x), reach, 0.6, "%s: half its width and more" % what
			)
		_world.free()
		_fx.free()
	assert_true(unclamped.has(&"locked_gate"), "the locked gate's floor reaches past its opener")
	assert_gt(unclamped.size(), 0, "a gate whose opener stands half its width and more from it")
	# A quest's lead keeps WORK_GAP.
	var sim: Simulation = _party_short_of(&"locked_chest")
	_show(sim, 1, true)
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, 300), "the chest is found")
	for i: int in SETTLE_FRAMES:
		_play_frame()
	var key: Vector2i = _world.quest_props.party_chamber()
	var prop: Vector2 = _world.quest_props.spot(key.x, key.y)
	var lead: CharacterSprite = _world.character(_world.quest_stage.workers()[0])
	assert_almost_eq(
		absf(lead.position.x - prop.x), QuestProps.WORK_GAP, 0.6, "a quest's lead: WORK_GAP"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_wanderers_sparkles_are_deepglow() -> void:
	var sim: Simulation = _party_short_of(&"hurt_wanderer")
	_show(sim, 1, true)
	var ranger: DeepglowTone = Deepglow.of_class(&"ranger")
	var allowed: Dictionary[String, String] = {
		ranger.colour.to_html(false): "ranger",
		ranger.hot.to_html(false): "ranger_hot",
		Deepglow.colour(&"white").to_html(false): "white",
	}
	var seen: Dictionary[int, Color] = {}
	var done: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		done = _has(_play_frame(), SimEvent.Kind.QUEST_DONE)
		for node: Node2D in _world.fx.nodes(&"quest"):
			var bit := node as FxParticle
			if bit != null and bit.kind == &"heal_sparkle":
				seen[bit.get_instance_id()] = bit.color
		if done:
			break
	assert_true(done, "the wanderer is mended")
	assert_gt(seen.size(), 3, "sparkles rise over it")
	var names: Dictionary[String, bool] = {}
	for id: int in seen:
		var key: String = seen[id].to_html(false)
		assert_true(allowed.has(key), "a sparkle in %s: the Ranger's or white" % key)
		names[allowed.get(key, key)] = true
	assert_true(names.has("white"), "white kept")
	assert_true(names.has("ranger") or names.has("ranger_hot"), "the Ranger's green")


# --- R3 ------------------------------------------------------------------------


func test_r3_glint_tones_do_not_pile_up() -> void:
	_sim = winding_simulation(1)
	_sim.set_auto_push(false)
	var run: Expedition = _sim.expedition
	Arrival.from_save(run, _sim.tick, 1, 1, 1, false)
	_show(_sim)
	_world.side_props.follows_mouse = false
	for i: int in 6:
		_play_frame(false)
	var quests: QuestProps = _world.quest_props
	var sides: SideProps = _world.side_props
	var first: Dictionary[StringName, int] = {&"quest": 0, &"side": 0}
	for key: Vector2i in _tones_of(quests):
		first[&"quest"] += 1 if key.x == 1 else 0
	for key: Vector2i in _tones_of(sides):
		first[&"side"] += 1 if key.x == 1 else 0
	assert_gt(first[&"quest"], 0, "stage 1's quest props have their tones")
	assert_gt(first[&"side"], 0, "and its caches theirs")
	Arrival.from_save(run, _sim.tick, 6, 6, 6, false)
	run._place(_sim.labyrinth.level(6).course.start)
	for i: int in 6:
		_play_frame(false)
	assert_eq(_world.shown_stage(), 6, "the world shows stage 6")
	var kept: int = 0
	for key: Vector2i in _tones_of(quests):
		kept += 1
		assert_ne(key.x, 1, "no tone kept for stage 1's quest props")
		var stands: bool = quests.prop(key.x, key.y) != null or quests.is_done(key.x, key.y)
		assert_true(stands, "a quest's tone is of a prop that stands: %s" % key)
	for key: Vector2i in _tones_of(sides):
		kept += 1
		assert_ne(key.x, 1, "nor for stage 1's caches")
		assert_not_null(sides.cache(key.x, key.y), "a cache's tone is of one that stands: %s" % key)
	assert_gt(kept, 0, "stage 6's props keep theirs")
	var quest_tones: Array[Vector2i] = _tones_of(quests)
	var side_tones: Array[Vector2i] = _tones_of(sides)
	var standing: int = 0
	for stage: int in _world.labyrinth_view.built_depths():
		for chamber: int in _sim.labyrinth.level(stage).chambers.size():
			if quests.prop(stage, chamber) != null:
				standing += 1
				var key := Vector2i(stage, chamber)
				assert_has(quest_tones, key, "a waiting quest prop keeps its tone: %s" % key)
		for index: int in _sim.labyrinth.level(stage).side_paths.size():
			if sides.cache(stage, index) != null:
				standing += 1
				var key := Vector2i(stage, index)
				assert_has(side_tones, key, "a cache that stands keeps its tone: %s" % key)
	assert_gt(standing, 0, "props stand on the stages built")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_rest_builds_no_colour_each_frame() -> void:
	_show(Simulation.new(1))
	_play_frame(false)
	var ambience: Ambience = _world.ambience
	var at := Vector2(200, 100)
	ambience.set_camp_light(at, false)
	var made: int = ambience.camp_colours_made
	for i: int in 600:
		ambience.set_camp_light(at, true)
	assert_eq(ambience.camp_colours_made - made, 1, "600 calls in one rest: the colour made once")
	var lit: Color = _camp_colour(ambience)
	var look: ZoneLook = _world.labyrinth_view.zone_look()
	var band: int = look.band if look != null else 0
	var expected: Color = AmbienceMood.band_tint(band).lerp(
		Deepglow.colour(&"ember"), Ambience.CAMP_EMBER
	)
	assert_eq(lit, expected, "the fire's colour as before")
	_world.labyrinth_view.area = &"claypits"
	for i: int in 600:
		ambience.set_camp_light(at, true)
	assert_eq(ambience.camp_colours_made - made, 2, "made again when the band changes")
	assert_ne(_camp_colour(ambience), lit, "in the new band's colour")
	ambience.set_camp_light(at, false)
	ambience.set_camp_light(at, true)
	assert_eq(ambience.camp_colours_made - made, 3, "and when it is lit again")


## The camp fire's light's colour, or transparent when it is not lit.
static func _camp_colour(ambience: Ambience) -> Color:
	for light: AmbienceLight in ambience.lights():
		if light.kind == &"campfire":
			return light.color
	return Color.TRANSPARENT
