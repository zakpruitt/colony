extends CampFixture
## Acceptance tests for specs/371-small-truths-in-the-camp/spec.md, one per requirement.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
const YARD: StringName = &"drill_yard"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const HOUNDS: StringName = &"claypits_hounds"


## Hero [param id] of [param sim] back from the Claypits with [param tale].
static func _back_with(sim: Simulation, id: int, tale: StringName) -> void:
	sim.gathering.restore(id, CLAYPITS, SHORT, 0, 18, true, &"", 0, tale)


## A camp in [param room] whose bard is back with a tale and says it.
func _telling_camp(room: Vector2i) -> CampScene:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[CLAYPITS] = true
	var ids: Array[int] = _bench_classes(sim, [&"bard"])
	_back_with(sim, ids[0], HOUNDS)
	var scene: CampScene = await _opened_camp(main)
	assert_eq(scene.tales.speaking, ids[0], "setup: the bard speaks")
	return scene


# --- R1 ------------------------------------------------------------------------


func test_r1_the_ranks_tooltip_says_what_moves_the_bar() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		var plate: CampRankPlate = (await _opened_camp(main)).rank_plate
		var short: int = CampRank.needs(1, CampRank.most()) - CampRank.points(sim)
		assert_gt(short, 0, "setup: below the next rank")
		var said: String = _camp_tip(main, plate)[1].replace("\n", " ")
		assert_string_contains(said, "%d more for %s (2%%): " % [short, CampRank.NAMES[1]])
		assert_string_contains(said, "first, middle and last rank")
		assert_string_contains(said, "a workshop's level or new look")
		assert_string_contains(said, "great work's stage")
		assert_string_ends_with(
			said, "a hero recruited, a pet found and a guardian beaten each count."
		)
		assert_false(said.contains("Build"), "nothing reads as purchases")
		# Whole inside the window whichever rank it names, the longest name's too.
		var tip: UiTip = main.hud.shop.tip
		for rank: int in CampRank.NAMES.size() - 1:
			plate.rank = rank
			tip.point_at(plate.get_global_rect().get_center())
			tip.advance(UiTip.DELAY + 0.05)
			await _frames()
			assert_string_contains(tip.shown_text().replace("\n", " "), CampRank.NAMES[rank + 1])
			_whole(tip, Rect2(Vector2.ZERO, Vector2(room)), "%s: tip of rank %d" % [room, rank])
			tip.point_at(UiTip.NOWHERE)
			tip.advance(0.0)


func test_r1_at_the_top_it_names_no_next_rank() -> void:
	var main: Main = _main(ROOM_SMALL)
	var plate: CampRankPlate = (await _opened_camp(main)).rank_plate
	plate.rank = CampRank.NAMES.size() - 1
	assert_eq(
		_camp_tip(main, plate)[1].replace("\n", " "), "Rank 8 of 8. Every hero earns 14% more XP."
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_drill_yards_sentence_is_whole() -> void:
	var def: UpgradeDef = Content.upgrade(YARD)
	assert_eq(ShopRow.sentence(def), "Each rank gives benched heroes +9% of the party's XP.")
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	sim.expedition.travel.guardians_beaten[def.opened_by] = true
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	var row: ShopRow = Shelves.row_of(shop, YARD)
	assert_eq(row.card(sim).stand, "Each rank gives benched heroes +9% of the party's XP.")
	assert_eq(row.gives_label.text, "Benched heroes' XP", "the row's own words")
	assert_eq(ShopRow.milestone_line(def, 5), "+45% XP on the bench", "the banner's")


# --- R4 ------------------------------------------------------------------------


## [param scene] looked along until nobody at the fire is in view.
static func _look_away(scene: CampScene) -> void:
	scene.reach = CampSpots.REACH + 600.0
	scene.refresh()
	scene.pan = CampSpots.at(&"seat_3") + scene.size.x / CampScene.SCALE


## [param bubble] says all of [param line] on two lines at most, in a box its words fit, inside
## [param scene].
func _said_on_two_lines(bubble: SpeechBubble, line: String, scene: CampScene) -> void:
	var lines: PackedStringArray = bubble.lines()
	assert_lte(lines.size(), 2, line)
	assert_eq(" ".join(lines), line, "every word of it")
	var inner: float = bubble.size.x - 2 * SpeechBubble.PAD_X - 2
	for each: String in lines:
		assert_lte(float(UiText.width(each)), inner, "'%s' in its box" % each)
	assert_eq(bubble.size.y, float(lines.size() * UiText.LINE_HEIGHT + 4), "as tall as its lines")
	assert_lte(bubble.size.x, scene.size.x, "in the scene")


func test_r4_a_tale_shows_only_with_its_speaker_in_view() -> void:
	for room: Vector2i in ROOMS:
		var scene: CampScene = await _telling_camp(room)
		var bubble: SpeechBubble = scene.tales.bubble
		scene.tales.advance(0.5)
		assert_true(bubble.visible, "%s: in view, it shows" % room)
		_look_away(scene)
		scene.tales.advance(STEP)
		assert_lt(scene.place_of(&"seat_0").x, 0.0, "setup: panned away")
		assert_false(bubble.visible, "%s: nobody under it, no bubble" % room)
		scene.pan = 0.0
		scene.tales.advance(STEP)
		assert_true(bubble.visible, "%s: back in view, it goes on" % room)
		assert_almost_eq(bubble.tip().x, scene.place_of(&"seat_0").x, 1.0, "over the bard")


func test_r4_small_talk_shows_only_with_its_speaker_in_view() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		_bench_classes(main.simulation, [&"bard"])
		var scene: CampScene = await _opened_camp(main)
		var bubble: SpeechBubble = scene.talk.bubble
		scene.talk.say(0, "Is it soup again?")
		scene.talk.advance(0.5)
		assert_true(bubble.visible, "%s: in view, it shows" % room)
		_look_away(scene)
		scene.talk.advance(STEP)
		assert_lt(scene.place_of(&"seat_0").x, 0.0, "setup: panned away")
		assert_false(bubble.visible, "%s: nobody under it, no bubble" % room)
		assert_eq(scene.talk.speaker(), 0, "the line's time runs on")
		scene.pan = 0.0
		scene.talk.advance(STEP)
		assert_true(bubble.visible, "%s: back in view, it goes on" % room)
		assert_almost_eq(bubble.tip().x, scene.place_of(&"seat_0").x, 1.0, "over the bard")
		# Begun out of view, it does not show for even a frame.
		_look_away(scene)
		scene.talk.say(0, "It is always soup.")
		assert_false(bubble.visible, "%s: begun out of view" % room)


func test_r4_no_tale_is_over_two_lines() -> void:
	var scene: CampScene = await _telling_camp(ROOM_SMALL)
	var wrapped: int = 0
	for class_id: StringName in Content.hero_class_ids():
		for tale: StringName in Content.tale_ids():
			var line: String = TripTale.told(tale, Content.hero_class(class_id))
			scene.tales.bubble.start(0, line, CampTales.SECONDS)
			_said_on_two_lines(scene.tales.bubble, line, scene)
			if SpeechBubble.wrap_line(line).size() > 2:
				wrapped += 1
	assert_gt(wrapped, 0, "setup: some took three")


func test_r4_no_small_talk_is_over_two_lines() -> void:
	var main: Main = _main(ROOM_SMALL)
	_bench_classes(main.simulation, [&"bard"])
	var scene: CampScene = await _opened_camp(main)
	var wrapped: int = 0
	for id: StringName in Content.camp_talk_ids():
		for line: String in [Content.camp_talk(id).words, Content.camp_talk(id).reply]:
			if line.is_empty():
				continue
			scene.talk.say(0, line)
			_said_on_two_lines(scene.talk.bubble, line, scene)
			if SpeechBubble.wrap_line(line).size() > 2:
				wrapped += 1
	assert_gt(wrapped, 0, "setup: some took three")


func test_r4_a_bubble_elsewhere_wraps_as_it_did() -> void:
	var line: String = TripTale.told(&"ember_flooded_tunnel", Content.hero_class(&"witch_doctor"))
	var bubbles: SpeechBubbles = add_child_autofree(SpeechBubbles.new())
	var over: Callable = func() -> Vector2: return Vector2(300, 200)
	bubbles.show_line(over, line)
	var bubble: SpeechBubble = bubbles.bubble_of(over)
	assert_eq(bubble.lines(), SpeechBubble.wrap_line(line), "as wrapped at its usual width")
	assert_eq(bubble.lines().size(), 3, "on three lines")
	assert_lte(bubble.size.x, float(SpeechBubble.WIDTH + 2 * SpeechBubble.PAD_X + 2), "no wider")
