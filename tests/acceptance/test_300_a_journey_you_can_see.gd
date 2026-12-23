extends PlayFixture
## Acceptance tests for specs/300-a-journey-you-can-see/spec.md, one per requirement: on its way
## to another area the party is seen walking a passage, out of the light of the area it leaves and
## into the light of the one it comes to. R6 is the pull request's `perf` run.

const SEED: int = 12345
const FROM: StringName = &"mossy_hollow"
const TO: StringName = &"claypits"
const TURNED_TO: StringName = &"old_crypt"
## More ticks than any wait here takes.
const LIMIT: int = 3000
## The brightness under which a place counts as black.
const BLACK: float = 0.05
## A place no torch lights is no brighter than this; one beside a torch is well over it.
const UNLIT: float = 0.4
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"


## A game of its own, told to go to the Claypits, seen from the frame it leaves.
func _set_out(pet: StringName = &"") -> void:
	var sim := Simulation.new(SEED, Labyrinth.Shape.WINDING)
	sim.set_auto_push(false)
	if pet != &"":
		sim.pets.give(pet)
		sim.pets.field(pet)
	_show(sim)
	sim.expedition.travel.open[TO] = true
	sim.expedition.travel.open[TURNED_TO] = true
	sim.set_destination(TO, 1)
	for i: int in LIMIT * FRAMES_PER_TICK:
		_play_frame()
		if _on_the_way():
			return
	fail_test("the party never left")


func _on_the_way() -> bool:
	return _sim.expedition.state == Expedition.State.JOURNEYING


## Game seconds since the party left, or since it last turned.
func _since() -> float:
	var left: int = _sim.expedition.travel.arrive_tick - _sim.tick
	return AreaTravel.JOURNEY_SECONDS - float(left) / Simulation.TICKS_PER_SECOND


func _walk_on_to(seconds: float) -> void:
	while _on_the_way() and _since() < seconds:
		_play_frame()
	assert_true(_on_the_way(), "still on its way at %.1f s" % seconds)


## The colours of the lamps lit in the passage, the party's own light left out.
func _lamp_colours() -> Dictionary[Color, bool]:
	var found: Dictionary[Color, bool] = {}
	for light: AmbienceLight in _world.journey.lights():
		if light.kind == &"torch":
			found[light.color] = true
	return found


func _tint(area: StringName) -> Color:
	return AmbienceMood.band_tint(ZoneLook.of(area, 1).band)


func _camera_view() -> Rect2:
	return Rect2(_world.camera.position - SCREEN / 2.0, SCREEN)


## How bright the brightest place in the view is that the party's own light does not reach, at the
## height of the torches: what the passage itself lights.
func _lit_by_the_passage() -> float:
	var most: float = 0.0
	var party: Vector2 = _world.ambience.party_light_position
	var y: float = (JourneyView.FLOOR_ROW - AmbienceLevel.TORCH_ROWS_ABOVE_FLOOR + 0.5) * TILE
	var view: Rect2 = _camera_view()
	for x: int in range(int(view.position.x) + 4, int(view.end.x), 8):
		if absf(x - party.x) > Ambience.PARTY_RADIUS:
			var light: Color = _world.journey.light_at(Vector2(x, y))
			most = maxf(most, AmbienceMood.brightness(light))
	return most


## The same with the dark over the screen taken off it.
func _brightness() -> float:
	return _lit_by_the_passage() * (1.0 - _world.crossing.darkness())


## The share of [param node] that shows, through everything it is drawn in.
func _share_shown(node: CanvasItem) -> float:
	if not node.is_visible_in_tree():
		return 0.0
	var share: float = node.self_modulate.a
	var at: Node = node
	while at is CanvasItem:
		share *= (at as CanvasItem).modulate.a
		at = at.get_parent()
	return share


## What is missing from the picture of the passage now, or "": rock over the whole view, and
## things and glow that show with a torch burning in the view.
func _missing() -> String:
	var view: Rect2 = _camera_view()
	var rows := Vector2(JourneyView.TOP_ROW, JourneyView.TOP_ROW + JourneyView.ROWS) * TILE
	if view.position.y < rows.x or view.end.y > rows.y:
		return "the view leaves the passage's rows"
	var passages: int = 0
	for child: Node in _world.journey.get_children():
		var passage := child as JourneyPassage
		if passage == null or not passage.visible:
			continue
		passages += 1
		var covered: Dictionary[int, bool] = {}
		for part: Node in passage.get_children():
			if part.name.begins_with("Rock") and _share_shown(part as CanvasItem) >= 1.0:
				var first: int = roundi((part as Node2D).global_position.x / TILE)
				for column: int in JourneyPassage.CHUNK:
					covered[first + column] = true
		for column: int in range(floori(view.position.x / TILE), ceili(view.end.x / TILE)):
			if not covered.has(column):
				return "%s: no rock at column %d" % [passage.area, column]
		for part: String in ["Things", "Glow"]:
			if (
				not passage.has_node(part)
				or _share_shown(passage.get_node(part) as CanvasItem) < 1.0
			):
				return "%s: no %s" % [passage.area, part]
	if passages == 0:
		return "no passage"
	for light: AmbienceLight in _world.journey.lights():
		if light.kind == &"torch" and view.has_point(light.position):
			return ""
	return "no torch burns in the view"


func test_r1_the_party_is_seen_on_its_way() -> void:
	_set_out(&"gloop")
	_walk_on_to(2.0)
	assert_true(_world.journey.is_shown(), "the passage shows")
	var facing: int = PartyPlaces.world_facing(_sim.expedition)
	var began: float = _world.journey.walked
	var gone: Dictionary[int, float] = {}
	var ridden: float = 0.0
	var wrong: Dictionary[String, bool] = {}
	while _on_the_way() and _since() < 9.0:
		var before: Dictionary[int, float] = {}
		for hero: Hero in _sim.party.heroes:
			before[hero.id] = _world.character(hero.id).position.x
		var camera: float = _world.camera.position.x
		var events: Array[SimEvent] = _play_frame()
		for id: int in before:
			var step: float = _along(_world.character(id).position.x - before[id], facing)
			gone[id] = gone.get(id, 0.0) + step
		ridden += _along(_world.camera.position.x - camera, facing)
		if _missing() != "":
			wrong[_missing()] = true
		assert_false(_has(events, SimEvent.Kind.ENCOUNTER_STARTED), "nobody fights")
		assert_false(_has(events, SimEvent.Kind.REST_STARTED), "or rests")
	assert_eq(wrong.keys(), [] as Array[String], "rock and torches fill the view all the way")
	var walked: float = _world.journey.walked - began
	assert_gt(walked, SCREEN.x / 2.0, "they walk a long way")
	assert_almost_eq(ridden, walked, 2.0, "and the camera goes that far over the floor")
	for id: int in gone:
		assert_almost_eq(gone[id], walked, 2.0, "so does hero %d, the way it faces" % id)
	var view: Rect2 = _camera_view()
	var ahead: float = INF
	for hero: Hero in _sim.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		assert_true(sprite.is_visible_in_tree(), "hero %d is drawn" % hero.id)
		assert_eq(sprite.modulate.a, 1.0, "whole")
		assert_true(view.has_point(sprite.position), "in the view")
		assert_true(sprite._walking, "walking")
		assert_false(sprite.sitting, "not at rest")
		assert_eq(sprite._facing, facing, "the way it goes")
		assert_lt(sprite.position.x * facing, ahead, "behind the one before it")
		assert_eq(sprite.position.y, _world.party_feet.middle().y, "on one floor")
		ahead = sprite.position.x * facing
	var pet: PetFigure = _world.pet.figure()
	assert_not_null(pet, "the pet comes too")
	assert_true(pet.visible and pet.modulate.a > 0.9, "and is drawn")
	assert_true(view.has_point(pet.position), "in the view")
	assert_lt(pet.position.x * facing, ahead, "behind the last hero")
	assert_true(pet._moving, "walking")


## [param moved] pixels as pixels gone [param facing], a party put back by a whole stretch of the
## passage (the picture is the same there) counted as walking on.
func _along(moved: float, facing: int) -> float:
	var step: float = moved * facing
	return step + JourneyView.STRETCH if step < -JourneyView.STRETCH / 2.0 else step


## An order given while the party lies wiped sets it off as it is revived, before it has stood up:
## it walks the passage upright, in view, and is in view where it arrives.
func test_r1_a_journey_straight_out_of_a_wipe() -> void:
	_set_out()
	while _on_the_way():
		_play_frame()
	for i: int in 60:
		_play_frame()
	for hero: Hero in _sim.party.heroes:
		hero.health = 0
	var run: Expedition = _sim.expedition
	var wiped: bool = false
	for i: int in LIMIT:
		_play_frame()
		wiped = wiped or run.state == Expedition.State.REVIVING
		if wiped:
			break
	assert_true(wiped, "(the party is wiped)")
	assert_true(_world.fallen_party.is_telling(), "(and the wipe is told)")
	_sim.set_destination(FROM, 1)
	for i: int in LIMIT:
		_play_frame()
		if _on_the_way():
			break
	_walk_on_to(4.0)
	assert_true(_world.journey.is_shown(), "the passage shows")
	assert_false(_world.fallen_party.is_telling(), "the wipe's story is over")
	for hero: Hero in _sim.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		assert_eq(sprite.rotation, 0.0, "hero %d is upright" % hero.id)
		assert_false(sprite.is_dead(), "hero %d is on its feet" % hero.id)
		assert_true(sprite._walking, "hero %d walks" % hero.id)
	_assert_in_view("on the way")
	for i: int in LIMIT:
		_play_frame()
		if not _on_the_way():
			break
	for i: int in 30:
		_play_frame()
	assert_eq(run.place, FROM, "(it has arrived)")
	_assert_in_view("where it arrives")


func _assert_in_view(when: String) -> void:
	var size: Vector2 = _world.get_viewport_rect().size / _world.camera.zoom
	var view := Rect2(_world.camera.position - size / 2.0, size)
	for hero: Hero in _sim.party.heroes:
		var at: Vector2 = _world.character(hero.id).position
		assert_true(view.has_point(at - Vector2(0, 4)), "hero %d is in view %s" % [hero.id, when])


func test_r1_no_line_of_a_fight_is_left() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	main.driver.set_process(false)
	main.world.set_process(false)
	_sim = main.simulation
	_world = main.world
	_sim.expedition.travel.open[TO] = true
	_sim.set_destination(TO, 1)
	var said: bool = false
	for i: int in LIMIT:
		_sim.step()
		_world.sync(STEP)
		if _on_the_way() and not said:
			_world.say(_sim.party.heroes[0].id, "Take that!", 60.0)
			said = true
			assert_gt(_world.bubbles.shown_count(), 0, "(a line is showing)")
		if _world.journey.is_shown():
			break
	assert_true(_world.journey.is_shown(), "the passage shows")
	assert_eq(_world.bubbles.shown_count(), 0, "and nothing said before it")


func test_r2_the_light_changes_on_the_way() -> void:
	_set_out()
	_walk_on_to(2.5)
	assert_eq(_lamp_colours().keys(), [_tint(FROM)], "a quarter of the way: the area it leaves")
	_walk_on_to(5.0)
	assert_between(_world.journey.swept(), 0.2, 0.8, "half way, one gives way to the other")
	assert_eq(_lamp_colours().size(), 2, "with lamps of both")
	_walk_on_to(7.5)
	assert_eq(_lamp_colours().keys(), [_tint(TO)], "three quarters: the area it comes to")
	_walk_on_to(9.9)
	assert_eq(_lamp_colours().keys(), [_tint(TO)], "to the end")


func test_r2_no_frame_is_black_or_glaring() -> void:
	_set_out()
	_walk_on_to(ZoneCrossing.FADE_SECONDS + 0.1)
	var black: PackedStringArray = []
	var strongest: float = 0.0
	var wrong: Dictionary[String, bool] = {}
	while true:
		if _missing() != "":
			wrong[_missing()] = true
		if _lit_by_the_passage() < UNLIT:
			black.append("%.2f s, unlit: %.3f" % [_since(), _lit_by_the_passage()])
		if _brightness() < BLACK:
			black.append("%.2f s: %.3f" % [_since(), _brightness()])
		for light: AmbienceLight in _world.journey.lights():
			if light.kind == &"torch":
				strongest = maxf(strongest, light.energy)
		_play_frame()
		if not _on_the_way():
			break
	assert_eq(black, PackedStringArray(), "no frame is black once the dimming is over")
	assert_eq(wrong.keys(), [] as Array[String], "and in every one the passage is there")
	assert_gt(strongest, 0.0, "lamps burn")
	var most: float = AmbienceLevel.TORCH_ENERGY * (1.0 + AmbienceLevel.TORCH_FLICKER)
	assert_lte(strongest, most, "no lamp is stronger than a room's")


func test_r3_the_words_stay() -> void:
	_set_out()
	var veil := CrossingVeil.new()
	add_child_autofree(veil)
	veil.setup(_world)
	var blank: int = 0
	var wrong: PackedStringArray = []
	_walk_on_to(ZoneCrossing.FADE_SECONDS)
	while _on_the_way():
		veil.refresh()
		var first: bool = _since() < AreaTravel.JOURNEY_SECONDS / 2.0
		var due: String = "Leaving Mossy Hollow" if first else "The Claypits 1"
		if veil.title_label.text != due:
			wrong.append("%.2f s: '%s'" % [_since(), veil.title_label.text])
		if not veil.is_visible_in_tree():
			blank += 1
		var middle: Vector2 = (
			Rect2(veil.title_label.position, veil.title_label.size * veil.title_label.scale)
			. get_center()
		)
		assert_eq(veil.title_label.scale.x, float(CrossingVeil.JOURNEY_SCALE), "drawn smaller")
		assert_almost_eq(middle.x, SCREEN.x / 2.0, 2.0, "in the middle, where it was")
		assert_almost_eq(middle.y, SCREEN.y / 2.0 - CrossingVeil.TITLE_RAISE, 4.0, "as high")
		_play_frame()
	assert_eq(wrong, PackedStringArray(), "the two names at their halves")
	assert_eq(blank, 0, "always shown")
	_play_until(SimEvent.Kind.DEPTH_CHANGED, 1)
	assert_lt(CrossingVeil.JOURNEY_SCALE, CrossingVeil.TITLE_SCALE, "smaller than a stage's name")


func test_r4_it_begins_and_ends_as_today() -> void:
	_set_out()
	while _since() < ZoneCrossing.FADE_SECONDS:
		var due: float = _since() / ZoneCrossing.FADE_SECONDS
		assert_almost_eq(_world.crossing.darkness(), due, 0.001, "it dims as it did")
		_play_frame()
	assert_eq(_world.crossing.darkness(), 1.0, "to black")
	_walk_on_to(5.0)
	assert_eq(_world.crossing.darkness(), 0.0, "off the passage")
	while _on_the_way():
		_play_frame()
	var arrived: int = _sim.tick
	assert_eq(_world.crossing.darkness(), 1.0, "it arrives in the dark")
	assert_false(_world.journey.is_shown(), "the passage is gone")
	assert_eq(_world.journey.get_child_count(), 0, "all of it")
	assert_true(_world.ambience.visible, "the area's own light is back")
	assert_eq(_world.labyrinth_view.area, TO, "on the new area")
	while _world.crossing.darkness() > 0.0:
		var since: float = float(_sim.tick - arrived) / Simulation.TICKS_PER_SECOND
		var due: float = 1.0 - since / ZoneCrossing.OPEN_SECONDS
		assert_almost_eq(_world.crossing.darkness(), due, 0.001, "it opens as it did")
		assert_eq(_world.crossing.title(), "", "with no title")
		_play_frame()
	for hero: Hero in _sim.party.heroes:
		var gap: float = _world.character(hero.id).position.distance_to(_feet(hero.id))
		assert_lt(gap, TILE, "hero %d stands on the new stage" % hero.id)
	assert_ne(_world.camera.rows, Vector2.ZERO, "the camera keeps to the stage again")


func test_r4_a_change_of_stage_is_as_it_was() -> void:
	var sim := Simulation.new(SEED, Labyrinth.Shape.WINDING)
	_show(sim)
	var crossing := ZoneCrossing.new()
	autofree(crossing)
	before_guardian(sim, 1, 2.0, true, true)
	var climbed: int = 0
	for i: int in LIMIT * FRAMES_PER_TICK:
		_play_frame()
		if sim.expedition.state != Expedition.State.CLIMBING:
			if climbed > 0:
				break
			continue
		climbed += 1
		var share: float = ClimbProgress.share(sim.expedition)
		var due: float = clampf(minf(share, 1.0 - share) / ZoneCrossing.FADE_SHARE, 0.0, 1.0)
		assert_almost_eq(_world.crossing.darkness(), due, 0.001, "a climb dims as it did")
		assert_false(_world.journey.is_shown(), "with no passage")
	assert_gt(climbed, 10, "the party changed stage")


## A revival on another stage: the camera holds, the screen dims, names the stage, and opens.
func test_r4_a_revival_is_as_it_was() -> void:
	var sim := Simulation.new(SEED, Labyrinth.Shape.WINDING)
	before_guardian(sim, 2, 4.0, true, true)
	_show(sim)
	for i: int in 30:
		_play_frame()
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	var run: Expedition = sim.expedition
	var down: int = 0
	var named: int = 0
	var revived_at: int = -1
	for i: int in LIMIT * FRAMES_PER_TICK:
		var events: Array[SimEvent] = _play_frame()
		var dark: float = _world.crossing.darkness()
		assert_false(_world.journey.is_shown(), "with no passage")
		if run.state == Expedition.State.REVIVING:
			down += 1
			var left: float = float(run.revive_tick - sim.tick) / Simulation.TICKS_PER_SECOND
			var since: float = Expedition.REVIVE_SECONDS - left - FallenParty.HOLD_SECONDS
			var due: float = clampf(since / ZoneCrossing.FADE_SECONDS, 0.0, 1.0)
			assert_almost_eq(dark, due, 0.001, "it dims as it did")
			var title: String = "Mossy Hollow 1" if due >= ZoneCrossing.TITLE_FROM else ""
			assert_eq(_world.crossing.title(), title, "and names the stage as it did")
			named += 1 if title != "" else 0
		elif down > 0:
			if _has(events, SimEvent.Kind.PARTY_REVIVED):
				revived_at = sim.tick
			var open: float = float(sim.tick - revived_at) / Simulation.TICKS_PER_SECOND
			var due: float = clampf(1.0 - open / ZoneCrossing.OPEN_SECONDS, 0.0, 1.0)
			assert_almost_eq(dark, due, 0.001, "it opens as it did")
			assert_eq(_world.crossing.title(), "", "with no title")
			if due <= 0.0:
				break
	assert_gt(named, 10, "the party was down, and the stage named")
	assert_gt(revived_at, 0, "and revived")


func test_r5_turned_or_caught_up() -> void:
	_set_out()
	_walk_on_to(8.0)
	assert_eq(_lamp_colours().keys(), [_tint(TO)], "in the light of the Claypits")
	_sim.set_destination(TURNED_TO, 1)
	var black: int = 0
	var jumps: int = 0
	var places: Dictionary[int, float] = {}
	var seconds: float = 0.0
	while _on_the_way():
		for hero: Hero in _sim.party.heroes:
			var x: float = _world.character(hero.id).position.x
			if places.has(hero.id) and absf(x - places[hero.id]) > World.MOVING_GAP:
				jumps += 1
			places[hero.id] = x
		black += 1 if _brightness() < BLACK else 0
		if _sim.expedition.area == TURNED_TO and absf(_since() - 7.5) < 0.01:
			assert_eq(_lamp_colours().keys(), [_tint(TURNED_TO)], "the new one's light")
			seconds = _since()
		_play_frame()
	assert_gt(seconds, 0.0, "it was seen on the new way")
	assert_eq(black, 0, "no black frame")
	assert_eq(jumps, 0, "and nobody jumps")


func test_r5_turned_as_the_light_changes() -> void:
	_set_out()
	_walk_on_to(5.0)
	assert_between(_world.journey.swept(), 0.2, 0.8, "(a change is under way)")
	_sim.set_destination(TURNED_TO, 1)
	var dark: PackedStringArray = []
	var last: float = _world.journey.swept()
	var fastest: float = 0.0
	var finished: bool = false
	# The turn is taken a tick on, and starts the journey's clock again.
	var turned: bool = false
	while _on_the_way() and (not turned or _since() < 7.5):
		_play_frame()
		turned = turned or _since() < 1.0
		var now: float = _world.journey.swept()
		fastest = maxf(fastest, now - last)
		last = now
		if _brightness() < UNLIT or _missing() != "":
			dark.append("%.2f s: %.3f %s" % [_since(), _brightness(), _missing()])
		if not finished and now <= 0.0:
			finished = true
			assert_eq(_lamp_colours().keys(), [_tint(TO)], "the change under way is finished")
	assert_true(finished, "(it was)")
	assert_eq(_lamp_colours().keys(), [_tint(TURNED_TO)], "then the new one comes")
	assert_eq(dark, PackedStringArray(), "lit all the while")
	var share: float = STEP * GamePace.RATE / AreaTravel.JOURNEY_SECONDS
	var pace: float = share / (JourneyView.TURN_TO - JourneyView.TURN_FROM)
	assert_lt(fastest, pace * 2.0, "the light never snaps over")


func test_r5_nothing_is_built_while_catching_up() -> void:
	var sim := Simulation.new(SEED, Labyrinth.Shape.WINDING)
	sim.set_auto_push(false)
	_show(sim)
	sim.expedition.travel.open[TO] = true
	sim.set_destination(TO, 1)
	var built: int = JourneyView.built
	for i: int in LIMIT:
		sim.step()
		if sim.expedition.state == Expedition.State.JOURNEYING:
			break
	for part: int in 5:
		for i: int in World.STALL_TICKS + 5:
			sim.step()
		_world.sync(STEP)
		assert_true(_world.catching_up(), "(caught up on a stall)")
		assert_true(_on_the_way(), "(on the way)")
		assert_eq(_world.journey.get_child_count(), 0, "nothing of the passage is there")
	assert_eq(JourneyView.built, built, "nor was any of it made")
	for i: int in LIMIT:
		sim.step()
		if sim.expedition.state != Expedition.State.JOURNEYING:
			break
	_world.sync(STEP)
	assert_eq(JourneyView.built, built, "nor for the arrival")
	assert_eq(_world.labyrinth_view.area, TO, "which shows")


func test_r5_a_stall_on_the_way() -> void:
	_set_out()
	_walk_on_to(3.0)
	assert_true(_world.journey.is_shown(), "(the passage shows)")
	for i: int in World.STALL_TICKS + 5:
		_sim.step()
	_world.sync(STEP)
	assert_false(_world.journey.is_shown(), "a stall lets it go")
	assert_eq(_world.crossing.darkness(), 1.0, "in the dark")
	assert_true(_world.ambience.visible, "with the stage as it was")
	var stage: bool = false
	for i: int in 30:
		_play_frame()
		stage = stage or (not _world.journey.is_shown() and _world.crossing.darkness() < 1.0)
	assert_false(stage, "the stage it left is never lit again")
	assert_true(_world.journey.is_shown(), "the passage comes back")


## After a stall, and in a world made part way, the passage is made as at a journey's start: a few
## parts a frame, in the dark until it is whole.
func test_r6_the_passage_is_never_made_at_once() -> void:
	for at: float in [3.0, 4.6, 5.5]:
		_set_out()
		_walk_on_to(at)
		for i: int in World.STALL_TICKS + 5:
			_sim.step()
		_world.sync(STEP)
		_assert_made_in_the_dark("stalled at %.1f s" % at)
		var sim: Simulation = _sim
		_show(sim)
		_assert_made_in_the_dark("a world made after %.1f s" % at)
	assert_eq(_lamp_colours().keys(), [_tint(TO)], "late on the way, in the new area's light")


func _assert_made_in_the_dark(when: String) -> void:
	assert_false(_world.journey.is_shown(), when + ": (nothing is shown yet)")
	var most: int = 0
	var lit: int = 0
	var frames: int = 0
	var built: int = JourneyView.built
	for i: int in 40:
		_play_frame()
		most = maxi(most, JourneyView.built - built)
		built = JourneyView.built
		if not _world.journey.is_shown():
			frames += 1
			lit += 1 if _world.crossing.darkness() < 1.0 else 0
	assert_true(_on_the_way(), when + ": (still on the way)")
	assert_true(_world.journey.is_shown(), when + ": the passage comes")
	assert_between(most, 1, JourneyView.PARTS, when + ": a few parts a frame")
	assert_gt(frames, 3, when + ": over several frames")
	assert_eq(lit, 0, when + ": dark until it is whole")
	assert_eq(_missing(), "", when + ": and then it is all there")


## Where no lamp reaches, the light is on its way from the one area's dimness to the other's.
func test_r2_the_dimness_changes_with_the_light() -> void:
	_set_out()
	_walk_on_to(5.0)
	var journey: JourneyView = _world.journey
	journey._arriving.look = ZoneLook.new(1, 100)  # an area's furthest, dimmest stage
	var share: float = journey.swept()
	assert_between(share, 0.2, 0.8, "(a change is under way)")
	var rock := Vector2(_world.camera.position.x, (JourneyView.TOP_ROW + 2) * TILE)
	var full: float = AmbienceMood.brightness(AmbienceMood.AMBIENT)
	var due: float = full * lerpf(1.0, 1.0 - ZoneLook.MOST_DIM, share)
	var lit: float = AmbienceMood.brightness(journey.light_at(rock))
	assert_almost_eq(lit, due, 0.001, "between the two")


## A hero that comes into the picture on the way has the rim of the light the party is in.
func test_r2_a_hero_come_late_is_in_the_same_light() -> void:
	_set_out()
	_walk_on_to(7.5)
	var id: int = _sim.party.heroes[1].id
	assert_eq(_world.character(id).area, TO, "(those there have the new area's)")
	_world.cast.remove(id)
	assert_null(_world.character(id), "(gone)")
	_world.cast.scan_due = true
	_play_frame()
	assert_not_null(_world.character(id), "it is there")
	assert_eq(_world.character(id).area, TO, "in the new area's light")


func test_r7_the_showcase_shows_it() -> void:
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	showcase.skip_to(&"journey")
	var seen: int = 0
	var clear: int = 0
	while showcase.moment() == &"journey" and showcase.elapsed < Showcase.GIVE_UP_SECONDS:
		showcase.advance(1.0 / 30.0)
		if showcase.main.world.journey.is_shown():
			seen += 1
			clear += 0 if showcase.main.hud.area_map.is_open() else 1
	assert_true(showcase.evidence.has(&"journey"), "the party arrives in the Claypits")
	assert_gt(seen, 20, "the passage is seen on the way")
	assert_gt(clear, 20, "with no window over it")
