extends CampFixture
## Acceptance tests for specs/269-the-camp-talks/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, puts heroes on the bench, pets found and
## guardians beaten as the simulation keeps them, opens the Camp and plays it a frame at a time;
## the talk's long stretches are played through its own advance, a quarter second at a time.

const CLASSES: Array[StringName] = [&"knight", &"mage", &"bard"]
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const OLD_CRYPT: StringName = &"old_crypt"
const GLOOP: StringName = &"gloop"
const WICK: StringName = &"wick"
## A fresh game's state hash from seed 7, and after 600 steps, on the code before the lines.
const FRESH_HASH: int = 908131921
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const STEPPED_HASH: int = 584059314
## The talk's long stretches are played in steps of this many seconds.
const TALK_STEP: float = 0.25


## A line heard: its words, the seat it stood over and the seconds in it began.
class Said:
	var text: String
	var seat: int
	var at: float

	func _init(words: String, over: int, seconds: float) -> void:
		text = words
		seat = over
		at = seconds


# --- Helpers -------------------------------------------------------------------


## The line whose words or reply are [param text], or null.
static func _line_of(text: String) -> CampTalkDef:
	for id: StringName in Content.camp_talk_ids():
		var def: CampTalkDef = Content.camp_talk(id)
		if def.words == text or (def.reply != "" and def.reply == text):
			return def
	return null


## Each line [param talk] begins over [param seconds] of its own advance, replies too; with
## [param scene], of the whole scene's.
static func _lines_heard(talk: CampTalk, seconds: float, scene: CampScene = null) -> Array[Said]:
	var heard: Array[Said] = []
	var was: String = talk.line_showing()
	for i: int in roundi(seconds / TALK_STEP):
		if scene != null:
			scene.advance(TALK_STEP)
		else:
			talk.advance(TALK_STEP)
		var now: String = talk.line_showing()
		if now != "" and now != was:
			heard.append(Said.new(now, talk.speaker(), (i + 1) * TALK_STEP))
		was = now
	return heard


## The main scene with [constant CLASSES] on the bench and the Camp open.
func _talking_camp(classes: Array[StringName] = CLASSES) -> Main:
	var main: Main = _main(ROOM_SMALL)
	_bench_classes(main.simulation, classes)
	await _opened_camp(main)
	return main


## Where the pet at spot [param i] stands in [param scene]: its spot, in front of the heroes.
static func _pet_feet(scene: CampScene, i: int) -> Vector2:
	return scene.place_of(CampPets.SPOTS[i]) + Vector2(0.0, CampPets.FRONT * CampScene.SCALE)


# --- R1 ------------------------------------------------------------------------


func test_r1_lines_as_data() -> void:
	var ids: Array[StringName] = Content.camp_talk_ids()
	var counts: Dictionary[CampTalkDef.When, int] = {}
	var replies: int = 0
	var named: Dictionary[StringName, bool] = {}
	for id: StringName in ids:
		var def: CampTalkDef = Content.camp_talk(id)
		counts[def.when] = (counts.get(def.when, 0) as int) + 1
		if def.reply != "":
			replies += 1
		assert_eq(def.validate(), PackedStringArray(), "%s validates" % id)
		assert_between(def.words.length(), 1, CampTalkDef.MOST_CHARACTERS, "%s: its length" % id)
		assert_lte(def.reply.length(), CampTalkDef.MOST_CHARACTERS, "%s: its reply's" % id)
		if def.when == CampTalkDef.When.ANY and def.class_id != &"":
			var named_as: String = Content.hero_class(def.class_id).display_name.to_lower()
			if def.words.to_lower().contains(named_as):
				named[def.class_id] = true
	assert_gte(counts.get(CampTalkDef.When.ANY, 0) as int, 24, "at least 24 lines for any time")
	for when: int in CampTalkDef.When.values():
		if when != CampTalkDef.When.ANY:
			var called: String = CampTalkDef.When.keys()[when]
			assert_gte(counts.get(when, 0) as int, 4, "at least 4 %s lines" % called)
	assert_gte(replies, 8, "at least 8 lines with a reply")
	for class_id: StringName in Content.hero_class_ids():
		assert_true(named.has(class_id), "an any-time line names the %s" % class_id)
	# The three refusals.
	var sound: CampTalkDef = Content.camp_talk(ids[0])
	var empty: CampTalkDef = sound.duplicate() as CampTalkDef
	empty.words = ""
	var long: CampTalkDef = sound.duplicate() as CampTalkDef
	long.words = "x".repeat(CampTalkDef.MOST_CHARACTERS + 1)
	var stranger: CampTalkDef = sound.duplicate() as CampTalkDef
	stranger.class_id = &"no_such_class"
	for refused: CampTalkDef in [empty, long, stranger]:
		assert_gt(refused.validate().size(), 0, "refused: '%s'" % refused.words.left(12))
	# No rule of the simulation reads them: a fresh game is the game it was.
	var sim := Simulation.new(7)
	assert_eq(sim.state_hash(), FRESH_HASH, "a fresh game's hash is unchanged")
	for i: int in 600:
		sim.step()
	assert_eq(sim.state_hash(), STEPPED_HASH, "and so is its hash 600 steps on")


# --- R2 ------------------------------------------------------------------------


func test_r2_talking() -> void:
	var main: Main = await _talking_camp()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var talk: CampTalk = scene.talk
	# Nothing for 4 seconds, then a line within 22, over a seated hero, fitting its class.
	var first: String = ""
	var at: float = 0.0
	for i: int in roundi(22.0 / STEP):
		shop.advance(STEP)
		if talk.line_showing() != "":
			first = talk.line_showing()
			at = (i + 1) * STEP
			break
	assert_ne(first, "", "a line within 22 seconds")
	assert_gt(at, 4.0, "and none for the first 4")
	var seat: int = talk.speaker()
	assert_between(seat, 0, CLASSES.size() - 1, "over a seat with a hero")
	var said: CampTalkDef = _line_of(first)
	assert_not_null(said, "a line of the data: %s" % first)
	if said != null:
		assert_true(said.fits_class(scene.hero_at(seat).class_id), "it fits the speaker's class")
	assert_true(talk.bubble.visible, "in a bubble")
	assert_true(scene.is_ancestor_of(talk.bubble), "inside the scene, which clips it")
	# The bubble moves with the pan.
	talk.say(0, "Pass the salt.")
	var tip: Vector2 = talk.bubble.tip()
	scene.reach = 520.0
	scene.refresh()
	scene.pan_to(40.0)
	for i: int in PAN_FRAMES:
		scene.advance(STEP)
	assert_almost_eq(scene.pan, 40.0, 0.01, "(panned)")
	assert_almost_eq(talk.bubble.tip().x, tip.x - 40.0 * CampScene.SCALE, 1.0, "moved with it")
	scene.pan_to(0.0)
	for i: int in PAN_FRAMES:
		scene.advance(STEP)
	# In a guardian's chamber, fighting: about two lines in three are the guardian's.
	before_guardian(sim, 5)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_90_S), "(the guardian's fight began)")
	sim.drain_events()
	sim.expedition.deepest_depth = 6
	var heard: Array[Said] = _lines_heard(talk, 2400.0)
	var lines: int = 0
	var guardians: int = 0
	var last: StringName = &""
	var replied: int = 0
	for i: int in heard.size():
		var def: CampTalkDef = _line_of(heard[i].text)
		assert_not_null(def, "a line of the data: %s" % heard[i].text)
		if def == null:
			continue
		if def.reply == heard[i].text and def.words != heard[i].text:
			# A reply: over another seat, a second after its line cleared.
			replied += 1
			assert_ne(heard[i].seat, heard[i - 1].seat, "a reply over another hero")
			var cleared: float = heard[i - 1].at + SpeechBubbles.hold_for(def.words, 0.0)
			assert_almost_eq(heard[i].at - cleared, 1.0, TALK_STEP * 2.0, "a second after")
			continue
		lines += 1
		assert_ne(def.id, last, "never the same line twice running")
		last = def.id
		if def.when == CampTalkDef.When.GUARDIAN:
			guardians += 1
		else:
			assert_eq(def.when, CampTalkDef.When.ANY, "only the guardian's or any time's lines")
	assert_gt(lines, 100, "many lines were said")
	assert_gt(replied, 0, "replies followed")
	assert_between(float(guardians) / lines, 0.55, 0.78, "about two in three the guardian's")
	# One hero at the fire says no line with a reply.
	var alone: Main = await _talking_camp([&"knight"])
	var alone_talk: CampTalk = alone.hud.shop.campsite.talk
	var said_alone: Array[Said] = _lines_heard(alone_talk, 900.0)
	assert_gt(said_alone.size(), 30, "one hero talks")
	for each: Said in said_alone:
		assert_eq(each.seat, 0, "over its seat")
		var def: CampTalkDef = _line_of(each.text)
		assert_true(def != null and def.reply == "", "no line with a reply: %s" % each.text)
	# A hero out gathering never speaks.
	var out_main: Main = _main(ROOM_SMALL)
	var out_ids: Array[int] = _bench_classes(out_main.simulation, CLASSES)
	out_main.simulation.gathering.restore(out_ids[1], MOSSY, &"short_trip", 100_000, 10, false)
	var out_scene: CampScene = await _opened_camp(out_main)
	assert_null(out_scene.figures[1], "(seat 1 is out)")
	var said_out: Array[Said] = _lines_heard(out_scene.talk, 600.0)
	assert_gt(said_out.size(), 20, "the others talk")
	for each: Said in said_out:
		assert_ne(each.seat, 1, "the hero out never speaks")
	# A speaker who leaves on a trip mid-line is hushed.
	var leaving: Main = _main(ROOM_SMALL)
	var leaving_ids: Array[int] = _bench_classes(leaving.simulation, CLASSES)
	var leaving_scene: CampScene = await _opened_camp(leaving)
	leaving_scene.talk.say(0, "I am off to the hollow.")
	leaving.hud.shop.advance(STEP)
	assert_eq(leaving_scene.talk.line_showing(), "I am off to the hollow.", "(said)")
	leaving.simulation.gathering.restore(leaving_ids[0], MOSSY, &"short_trip", 100_000, 10, false)
	leaving.hud.shop.advance(STEP)
	assert_null(leaving_scene.figures[0], "(it left)")
	assert_eq(leaving_scene.talk.line_showing(), "", "its line ends with it")
	assert_false(leaving_scene.talk.bubble.visible, "its bubble too")
	# Nothing while the Camp is closed, and nothing for 4 seconds after it opens again, even
	# with the next line due at once.
	main.ui.windows.close_window(ShopWindow.ID)
	var count: int = talk.said
	for i: int in roundi(30.0 / STEP):
		shop.advance(STEP)
	assert_eq(talk.said, count, "nothing said while closed")
	talk.next_in = 0.5
	main.ui.windows.open_window(ShopWindow.ID)
	for i: int in roundi(4.0 / STEP) - 1:
		shop.advance(STEP)
		assert_eq(talk.line_showing(), "", "nothing in the first 4 seconds open")
	for i: int in roundi(0.5 / STEP):
		shop.advance(STEP)
	assert_ne(talk.line_showing(), "", "then the line due")
	# A tale comes first: the talk waits until 6 seconds after it.
	var tale_main: Main = _main(ROOM_SMALL)
	var tale_ids: Array[int] = _bench_classes(tale_main.simulation, CLASSES)
	var tale_scene: CampScene = await _opened_camp(tale_main)
	tale_scene.talk.next_in = 100.0
	tale_main.simulation.gathering.restore(
		tale_ids[0], CLAYPITS, &"short_trip", 0, 10, true, &"", 0, &"claypits_hounds"
	)
	tale_main.hud.shop.advance(STEP)
	assert_gte(tale_scene.tales.speaking, 0, "(the tale is told)")
	tale_scene.talk.next_in = 0.0
	var said_tale: Array[Said] = _lines_heard(tale_scene.talk, 20.0, tale_scene)
	assert_gt(said_tale.size(), 0, "talk after the tale")
	if not said_tale.is_empty():
		var after: float = CampTales.SECONDS + 6.0
		assert_almost_eq(said_tale[0].at, after, 0.5, "6 seconds after it, the line due")


# --- R3 ------------------------------------------------------------------------


func test_r3_pets_at_camp() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench_classes(sim, CLASSES)
	sim.pets.restore([GLOOP, WICK] as Array[StringName], GLOOP)
	var scene: CampScene = await _opened_camp(main)
	var pets: CampPets = scene.pets
	assert_eq(pets.figures.size(), 1, "one pet at camp: the other goes down")
	var figure: PetFigure = pets.figures[0] if not pets.figures.is_empty() else null
	assert_not_null(figure, "a figure")
	if figure == null:
		return
	assert_eq(figure.pet_id, WICK, "the pet not going down")
	assert_eq(figure.position, _pet_feet(scene, 0), "at pet_0")
	assert_eq(figure.scale, Vector2.ONE * CampScene.SCALE, "at the scene's scale")
	assert_true(scene.is_ancestor_of(figure), "in the scene")
	assert_lt(CampSpots.at(&"seat_3"), CampSpots.at(&"pet_0"), "right of the seats")
	assert_gt(CampSpots.at(&"pet_0"), CampSpots.at(&"tent_right"), "by the right tent's far side")
	# It idles at the camp's pace, with the scene.
	var habits: int = figure.habits
	for i: int in roundi(14.0 / STEP):
		main.hud.shop.advance(STEP)
	assert_gt(figure.habits, habits, "it idles")
	# The one going down changes: the figures swap on the next refresh.
	sim.pets.restore([GLOOP, WICK] as Array[StringName], WICK)
	main.hud.shop.advance(STEP)
	assert_eq(pets.figures.size(), 1, "still one")
	assert_eq(pets.figures[0].pet_id, GLOOP, "now Gloop")
	assert_eq(pets.figures[0].position, _pet_feet(scene, 0), "at pet_0")
	assert_false(is_instance_valid(figure), "the other's figure is gone")
	sim.pets.restore([GLOOP, WICK] as Array[StringName], &"")
	main.hud.shop.advance(STEP)
	assert_eq(pets.figures.size(), 2, "both at camp")
	assert_eq(pets.figures[1].pet_id, WICK, "in the pets' order")
	assert_eq(pets.figures[1].position, _pet_feet(scene, 1), "at pet_1")
	# The tip and the click.
	_frame(main, 0)
	await _frames()
	var box: Control = pets.boxes[0]
	var tip: PackedStringArray = _camp_tip(main, box)
	assert_eq(tip[0], Content.pet(GLOOP).display_name, "its tip names it")
	assert_eq(tip[1], CampScene.AT_CAMP, "and says it is at camp")
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	_frame(main, 0)
	await _frames()
	for pet_box: Control in pets.boxes:
		for seat_box: Control in scene.figure_boxes:
			if pet_box.visible and seat_box.visible:
				var meets: bool = pet_box.get_rect().intersects(seat_box.get_rect())
				assert_false(meets, "%s meets no hero's %s" % [pet_box.name, seat_box.name])
	_click(main, box)
	assert_eq(main.hud.shop.page(), ShopWindow.Page.PETS, "a click shows the Pets tab")


# --- R4 ------------------------------------------------------------------------


func test_r4_trophies() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var scene: CampScene = await _opened_camp(main)
	var trophies: CampTrophies = scene.trophies
	assert_eq(trophies.standing(), [] as Array[StringName], "none beaten: none")
	assert_eq(CampSpots.REACH, 440, "the camp's reach stays")
	assert_gt(CampSpots.at(&"trophy_0"), CampSpots.at(&"thing_trade_post"), "right of the post")
	assert_lt(CampSpots.at(&"trophy_3"), CampSpots.REACH, "inside the reach")
	main.ui.windows.close_window(ShopWindow.ID)
	main.hud.shop.advance(STEP)
	sim.expedition.travel.guardians_beaten[MOSSY] = true
	sim.expedition.travel.guardians_beaten[CLAYPITS] = true
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	assert_eq(trophies.standing(), [MOSSY, CLAYPITS] as Array[StringName], "two beaten: two")
	for i: int in 2:
		var area: StringName = trophies.standing()[i]
		var spot: StringName = StringName("trophy_%d" % i)
		assert_eq(trophies.holders[i].position, scene.place_of(spot), "%s at %s" % [area, spot])
		assert_eq(trophies.swell_of(i), 1.0, "%s stands still: it was beaten while closed" % area)
	scene.pan_to(CampSpots.at(&"trophy_1"))
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _frames()
	var tip: PackedStringArray = _camp_tip(main, trophies.boxes[0])
	var king: String = Content.monster(Content.area(MOSSY).guardian).display_name
	assert_eq(tip[0], "The %s, beaten" % king, "the tip names the guardian")
	assert_eq(tip[0], "The Slime King, beaten", "(as the spec words it)")
	assert_eq(tip[1], Content.area(MOSSY).display_name, "and its area under it")
	# A guardian beaten while the Camp is open: its trophy swells.
	sim.expedition.travel.guardians_beaten[OLD_CRYPT] = true
	main.hud.shop.advance(STEP)
	assert_eq(trophies.standing().size(), 3, "a third stands")
	main.hud.shop.advance(STEP)
	assert_gt(trophies.swell_of(2), 1.0, "and swells")
	assert_eq(trophies.swell_of(0), 1.0, "the others do not")
	for i: int in roundi(CampThings.SWELL_SECONDS / STEP) + 2:
		main.hud.shop.advance(STEP)
	assert_eq(trophies.swell_of(2), 1.0, "then rests")


# --- R5 ------------------------------------------------------------------------


func test_r5_cost() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench_classes(sim, CLASSES)
	sim.pets.restore([GLOOP, WICK] as Array[StringName], &"")
	sim.expedition.travel.guardians_beaten[MOSSY] = true
	var scene: CampScene = await _opened_camp(main)
	var shop: ShopWindow = main.hud.shop
	for i: int in 10:
		shop.advance(STEP)
	assert_eq(scene.talk.line_showing(), "", "(between lines)")
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var measures: int = SpeechBubble.measures
	var worded: int = WindowText.changes
	var placed: int = scene.placings
	var pet_moves: int = scene.pets.advances
	var talk_moves: int = scene.talk.advances
	var pets_made: int = scene.pets.made
	assert_eq(scene.pets.figures.size(), 2, "(two pets at camp)")
	assert_eq(scene.trophies.standing().size(), 1, "(a trophy stands)")
	for i: int in 120:
		shop.advance(STEP)
	assert_eq(scene.pets.advances - pet_moves, 120, "open, the pets idle every frame")
	assert_eq(scene.talk.advances - talk_moves, 120, "and the talk counts down")
	assert_eq(scene.pets.made, pets_made, "the pets at camp are not listed again")
	assert_eq(scene.talk.line_showing(), "", "(still between lines)")
	assert_eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "no node made")
	assert_eq(SpeechBubble.measures, measures, "no words measured")
	assert_eq(WindowText.changes, worded, "nothing worded")
	assert_eq(scene.placings, placed, "nothing placed again")
	# A closed Camp costs nothing: none of the three is moved on.
	main.ui.windows.close_window(ShopWindow.ID)
	shop.advance(STEP)
	var moved: Array[int] = [scene.talk.advances, scene.pets.advances, scene.trophies.advances]
	for i: int in 120:
		shop.advance(STEP)
	assert_eq(
		[scene.talk.advances, scene.pets.advances, scene.trophies.advances] as Array[int],
		moved,
		"closed, nothing moves"
	)
