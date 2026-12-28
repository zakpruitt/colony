extends CastFixture
## Acceptance tests for specs/416-the-camp-with-the-whole-cast/spec.md, one per requirement or more.
##
## Where the camp's places are is told by its spots alone: the tests hold what a place owes,
## wherever it is.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const MOSSY: StringName = &"mossy_hollow"
const SHORT: StringName = &"short_trip"
## Why nobody else can be sent: with all three out, and with one of them back.
const FULL: String = "Three are out already."
const ONE_BACK: String = "Collect from one who is back first."
const ONE_MORE: String = "One more is out there. Its artifact lies in a cache down a side path."
## What the five away from the fire stand by.
const BY: Array[StringName] = [&"tent", &"trader", &"kiln", &"board", &"elder_tree"]
## Sprite pixels, the most between a place and what its hero stands by: a keeper swings its tool in
## it.
const NEAR: float = 16.0
## UI pixels, the least between two names on one line.
const NAMES_APART: float = 2.0
## Sprite pixels the longest ribbon or tail may trail behind its hero's feet.
const TRAILS: float = 39.0
## Sprite pixels the camp is looked along by between two looks at what it costs.
const PAN_STEP: float = 20.0
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
## The ways the Works tab comes up.
const WAYS: Array[String] = [
	"a goal",
	"its button",
	"Q",
	"E",
	"the Camp opening on it",
	"the Camp opening again as it closes",
	"the work's tile on the frame",
]
## The most notches of the wheel, and presses of an arrow, from one end of the camp to the other.
const NOTCHES: int = 11
const PRESSES: int = 3

# --- Helpers -------------------------------------------------------------------


## A new game with [param count] at camp and every area open.
static func _colony(count: int) -> Simulation:
	var sim := Simulation.new(1)
	_bench_classes(sim, _others().slice(0, count))
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	return sim


## Who of [param sim]'s camp has a trip, out or back, in bench order.
static func _with_a_trip(sim: Simulation) -> Array[int]:
	return _bench_ids(sim).filter(
		func(id: int) -> bool: return sim.gathering.state_of(id) != Gathering.State.NONE
	)


## The step after [param asked]: how many it sent.
static func _sent_in_a_step(sim: Simulation, asked: Array[int]) -> int:
	for id: int in asked:
		sim.gathering.send(id, MOSSY, SHORT)
	return _of_kind(run_ticks(sim, 1), SimEvent.Kind.TRIP_STARTED).size()


# --- R1 ------------------------------------------------------------------------


func test_r1_three_packs() -> void:
	assert_eq(Gathering.PACKS, 3, "three packs")
	var sim: Simulation = _colony(5)
	var ids: Array[int] = _bench_ids(sim)
	assert_eq(_sent_in_a_step(sim, ids), 3, "asked of all five: three go")
	assert_eq(_with_a_trip(sim), ids.slice(0, 3), "the first three asked")
	assert_eq(_sent_in_a_step(sim, [ids[3]]), 0, "a fourth stays")
	# Back with a haul, a hero still has its pack.
	sim.gathering.restore(ids[0], MOSSY, SHORT, 0, 60, true)
	assert_eq(_sent_in_a_step(sim, [ids[3]]), 0, "a haul not collected keeps its pack")
	# Collected, one is free: for one more, asked in the same step or later.
	sim.gathering.collect(ids[0])
	assert_eq(_sent_in_a_step(sim, [ids[3], ids[4]]), 1, "one collected: one goes")
	assert_eq(_with_a_trip(sim), ids.slice(1, 4), "the first of those asked")
	# Called home before it gathered anything, a hero's pack is free at once.
	sim.gathering.call_home(ids[3])
	assert_eq(_sent_in_a_step(sim, [ids[4]]), 1, "one called home with nothing: one goes")
	assert_eq(_with_a_trip(sim), [ids[1], ids[2], ids[4]] as Array[int], "in its place")


func test_r1_a_save_with_three_out() -> void:
	var sim: Simulation = _colony(5)
	var ids: Array[int] = _bench_ids(sim)
	_sent_in_a_step(sim, ids.slice(0, 3))
	sim.gathering.restore(ids[1], MOSSY, SHORT, 0, 60, true)
	var data: Dictionary = _through_json(sim.to_save())
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "a save the game accepts")
	var loaded: Simulation = Simulation.from_save(data)
	assert_eq(_with_a_trip(loaded), ids.slice(0, 3), "the same three have a trip")
	assert_eq(_sent_in_a_step(loaded, [ids[4]]), 0, "and a fourth stays")
	loaded.gathering.collect(ids[1])
	assert_eq(_sent_in_a_step(loaded, [ids[4]]), 1, "till one is collected")
	# Four out is no save of the game's.
	sim.gathering.restore(ids[3], MOSSY, SHORT, 100, 60, false)
	var problems: PackedStringArray = Simulation.save_problems(_through_json(sim.to_save()))
	assert_eq(problems.size(), 1, "four out: refused, once: %s" % [problems])
	assert_string_starts_with("\n".join(problems), "trips: ")


func test_r1_the_tab_tells_of_the_packs() -> void:
	for room: Vector2i in ROOMS:
		var benched: Array[StringName] = _others().slice(0, 5)
		var main: Main = await _heroes_on(room, benched.slice(0, 3))
		main.ui.tip.set_process(false)
		var sim: Simulation = main.simulation
		var tab: RosterTab = main.hud.shop.heroes
		var heading: Control = tab.bench_heading.get_parent() as Control
		assert_eq(_shown_labels(heading), [tab.bench_heading] as Array[Label], "three: each can go")
		_bench_classes(sim, benched.slice(3))
		await _at_rest_again(main)
		_count_said(tab, 0, room)
		give_trip(sim, benched[0], 500)
		give_trip(sim, benched[1], 500)
		await _at_rest_again(main)
		_count_said(tab, 2, room)
		_can_go(main, benched.slice(2), "%s, two out" % room)
		give_trip(sim, benched[2], 500)
		await _at_rest_again(main)
		_count_said(tab, 3, room)
		await _cannot_go(main, benched.slice(3), FULL, "%s, three out" % room)
		# One of them back with a haul still has its pack: collecting it is what frees one.
		give_trip(sim, benched[2])
		await _at_rest_again(main)
		_count_said(tab, 3, room)
		await _cannot_go(main, benched.slice(3), ONE_BACK, "%s, one of three back" % room)
		for class_id: StringName in benched.slice(0, 3):
			var hers: UiButton = _card_named(tab, class_id).trip_button
			assert_false(hers.disabled, "%s: %s's own trip can be ended" % [room, class_id])
		# Collected: the others can go again.
		_click(main, _card_named(tab, benched[2]).trip_button)
		_frame(main)
		await _at_rest_again(main)
		_count_said(tab, 2, room)
		_can_go(main, benched.slice(2), "%s, one collected" % room)
		main.free()


## Each of [param class_ids] can be sent gathering, and is not told no.
func _can_go(main: Main, class_ids: Array[StringName], what: String) -> void:
	for class_id: StringName in class_ids:
		var free: UiButton = _card_named(main.hud.shop.heroes, class_id).trip_button
		assert_false(free.disabled, "%s: %s can go" % [what, class_id])
		assert_does_not_have(
			[FULL, ONE_BACK], _camp_tip(main, free)[1], "%s: %s" % [what, class_id]
		)


## The [code]Gather[/code] of each of [param class_ids] is dull, its tip saying [param why], and
## opens nothing.
func _cannot_go(main: Main, class_ids: Array[StringName], why: String, what: String) -> void:
	var tab: RosterTab = main.hud.shop.heroes
	for class_id: StringName in class_ids:
		var dull: UiButton = _card_named(tab, class_id).trip_button
		assert_eq(dull.text, "Gather", "%s: %s" % [what, class_id])
		assert_true(dull.disabled, "%s: %s's is dull" % [what, class_id])
		assert_eq(_camp_tip(main, dull)[1], why, "%s: %s's says why" % [what, class_id])
		_click(main, dull)
		await _at_rest_again(main)
		assert_false(tab.trip_panel.visible, "%s: and opens nothing" % what)


## The panel is open for a hero as the last pack goes to another: it closes, and says why.
func test_r1_the_panel_closes_as_the_last_pack_goes() -> void:
	var benched: Array[StringName] = _others().slice(0, 4)
	var main: Main = await _heroes_on(ROOM_SMALL, benched)
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	for class_id: StringName in benched.slice(0, 2):
		give_trip(sim, class_id, 500)
	await _at_rest_again(main)
	_click(main, _card_named(tab, benched[3]).trip_button)
	await _at_rest_again(main)
	assert_true(tab.trip_panel.visible, "setup: open for the fourth")
	give_trip(sim, benched[2], 500)
	await _at_rest_again(main)
	assert_false(tab.trip_panel.visible, "no pack left: it closes")
	assert_eq(_card_named(tab, benched[3]).trip_button.text, "Gather", "and offers nothing")
	assert_true(_card_named(tab, benched[3]).trip_button.disabled)


func test_r1_send_again_sends_those_back_last() -> void:
	var benched: Array[StringName] = _others().slice(0, 6)
	var main: Main = await _heroes_on(ROOM_LARGE, benched)
	var sim: Simulation = main.simulation
	var ids: Array[int] = _bench_ids(sim)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	var button: UiButton = main.hud.shop.tabs.round_button.button
	# Three back, collected together: the same three go again, where each was.
	for class_id: StringName in benched.slice(0, 3):
		give_trip(sim, class_id)
	await _round_pressed(main, "Collect all")
	await _round_pressed(main, "Send again")
	assert_eq(_with_a_trip(sim), ids.slice(0, 3), "the three who came back")
	assert_eq(sim.gathering.area_of(ids[0]), &"claypits", "where each was")
	assert_false(button.is_visible_in_tree(), "all three out: nothing left to do")
	# Those three collected, then two others after them.
	for class_id: StringName in benched.slice(0, 3):
		give_trip(sim, class_id)
	await _round_pressed(main, "Collect all")
	for class_id: StringName in benched.slice(3, 5):
		give_trip(sim, class_id, 0, MOSSY)
	await _round_pressed(main, "Collect all")
	await _round_pressed(main, "Send again")
	var out: Array[int] = _with_a_trip(sim)
	assert_eq(out.size(), 3, "three packs, three out")
	for id: int in ids.slice(3, 5):
		assert_has(out, id, "one of the two back last")
		assert_eq(sim.gathering.area_of(id), MOSSY, "where it was")
	assert_does_not_have(out, ids[5], "one never sent stays")
	# The first three back a second time, after everyone else: it is the last time that counts.
	for id: int in out:
		give_trip(sim, sim.party.hero(id).class_id)
	await _round_pressed(main, "Collect all")
	for class_id: StringName in benched.slice(0, 3):
		give_trip(sim, class_id)
	await _round_pressed(main, "Collect all")
	await _round_pressed(main, "Send again")
	assert_eq(_with_a_trip(sim), ids.slice(0, 3), "back twice, the last of all")
	# The two collected before them stand at camp, and no pack is free for either.
	assert_false(button.is_visible_in_tree(), "three out: nobody can be sent again")


## Presses the round's button, saying [param words], and plays the step that does it.
func _round_pressed(main: Main, words: String) -> void:
	await _at_rest_again(main)
	var button: UiButton = main.hud.shop.tabs.round_button.button
	assert_true(button.is_visible_in_tree(), "%s: there" % words)
	assert_eq(button.text, words)
	_click(main, button)
	_frame(main)
	await _at_rest_again(main)


# --- R2 ------------------------------------------------------------------------


func test_r2_thirteen_fit() -> void:
	var everyone: Array[StringName] = _others()
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, [], everyone)
		var sim: Simulation = main.simulation
		var tall: float = main.hud.shop.heroes.rows[0].size.y
		set_party_level(sim, Hero.LEVEL_CAP)
		sim.party.gold = 0
		await _at_rest_again(main)
		_listed(main.hud.shop.heroes, "%s, all found" % room)
		_fits(main, tall, "%s, all waiting to be recruited" % room)
		for class_id: StringName in everyone:
			_pay_for(sim, class_id)
		await _at_rest_again(main)
		_fits(main, tall, "%s, all that can be paid for" % room)
		for class_id: StringName in everyone:
			bench_hero(sim, Content.hero_class(class_id), Hero.LEVEL_CAP)
		await _at_rest_again(main)
		_listed(main.hud.shop.heroes, "%s, all at camp" % room)
		_fits(main, tall, "%s, all at camp" % room)
		await _out_and_back_fit(main, tall, "%s" % room)
		await _each_panel_fits(main, tall, "%s, all at camp" % room)
		for row: RosterRow in main.hud.shop.heroes.rows:
			sim.roster.swap(row.beside[-1].hero_id)
		await _at_rest_again(main)
		_fits(main, tall, "%s, one of each asked down" % room)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_nine_have_a_place() -> void:
	var main: Main = await _nine_at_camp()
	var scene: CampScene = main.hud.shop.campsite
	assert_eq(CampScene.SEATS, NINE, "nine places")
	assert_eq(scene.figures.size(), NINE, "nine stand")
	if scene.figures.size() != NINE:
		return
	var fire: float = scene.place_of(&"fire").x
	var reach: float = fire + scene.reach * CampScene.SCALE
	var widest: Rect2 = _widest()
	var rooms: Array[Rect2] = []
	for seat: int in NINE:
		var what: String = "seat %d" % seat
		var figure: CharacterSprite = scene.figures[seat]
		assert_not_null(figure, "%s: somebody stands there" % what)
		assert_eq(figure.position, _seat_feet(scene, seat), "%s: there" % what)
		assert_eq(figure.look.hero_class, Content.hero_class(_nine()[seat]).look(), what)
		assert_eq(scene.names[seat].text, Content.hero_class(_nine()[seat]).display_name, what)
		rooms.append(_room_of(scene, seat, widest))
		assert_gte(rooms[seat].position.x, 0.0, "%s: in the camp" % what)
		assert_lte(rooms[seat].end.x, reach, "%s: in the camp" % what)
		for other: int in seat:
			assert_false(
				rooms[seat].intersects(rooms[other]),
				"seats %d and %d apart: %s, %s" % [other, seat, rooms[other], rooms[seat]]
			)
	# The first four at the fire: two either side, facing it, nobody nearer.
	for seat: int in 4:
		var side: float = -1.0 if seat < 2 else 1.0
		var from_fire: float = (scene.figures[seat].position.x - fire) * side
		assert_gt(from_fire, 0.0, "seat %d: on its side of the fire" % seat)
		assert_eq(scene.figures[seat].seat.facing, int(-side), "seat %d: facing it" % seat)
		for other: int in range(4, NINE):
			var away: float = absf(scene.figures[other].position.x - fire)
			assert_gt(away, from_fire, "seat %d nearer than seat %d" % [seat, other])
	main.free()


## The five away from the fire each stand by one of the camp's things, facing it, with nothing and
## nobody between.
func test_r3_five_stand_by_something() -> void:
	var main: Main = await _full_camp()
	var scene: CampScene = main.hud.shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	var widest: Rect2 = _widest()
	var stands: Dictionary[StringName, Array] = {
		&"tent": [_inked_rect(scene.tents[0], scene), _inked_rect(scene.tents[1], scene)],
		&"trader": [scene.trader.box.get_rect(), scene.things.rect_of(&"trade_post")],
		&"kiln": [_on_scene(scene.kiln.box, scene), _on_scene(scene.kiln.keeper_box, scene)],
		&"board": [_on_scene(scene.board.box, scene)],
		&"elder_tree": [_on_scene(scene.tree.box, scene)],
	}
	var by: Array[StringName] = []
	for seat: int in range(4, NINE):
		var place: Rect2 = _room_of(scene, seat, widest)
		var facing: int = scene.figures[seat].seat.facing
		var nearest: StringName = &""
		var gap: float = INF
		for thing: StringName in stands:
			for at: Rect2 in stands[thing]:
				var off: float = at.position.x - place.end.x if facing > 0 else 0.0
				off = off if facing > 0 else place.position.x - at.end.x
				if off >= 0.0 and off < gap:
					nearest = thing
					gap = off
		assert_lte(gap, NEAR * CampScene.SCALE, "seat %d: near what it faces" % seat)
		by.append(nearest)
	by.sort()
	var asked: Array[StringName] = BY.duplicate()
	asked.sort()
	assert_eq(by, asked, "one by each")
	main.free()


func test_r3_clear_of_everything_at_every_rank() -> void:
	var main: Main = await _full_camp()
	var scene: CampScene = main.hud.shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	var widest: Rect2 = _widest()
	var levels: int = 0
	for id: StringName in Content.workshop_ids():
		levels = maxi(levels, Content.workshop(id).levels())
	for id: StringName in Content.great_work_ids():
		levels = maxi(levels, Content.great_work(id).stages())
	var seen: Dictionary[StringName, bool] = {}
	for level: int in levels + 1:
		await _ranked(main, mini(level, 3), level)
		var things: Dictionary[String, Rect2] = _props(scene)
		for box: Control in _pressable(scene):
			seen[StringName("%s %s" % [box.get_parent().name, box.name])] = true
			things[String(box.name)] = _on_scene(box, scene)
		for thing: String in things:
			for seat: int in NINE:
				var place: Rect2 = _room_of(scene, seat, widest)
				assert_false(
					place.intersects(things[thing]),
					(
						"rank %d: seat %d clear of %s: %s, %s"
						% [level, seat, thing, place, things[thing]]
					)
				)
	# A keeper's tool swings further out than the keeper is pressed.
	for workshop: CampWorkshop in scene.workshop_list:
		var stroke: Rect2 = _stroke_of(main, workshop)
		for seat: int in NINE:
			var place: Rect2 = _room_of(scene, seat, widest)
			assert_false(
				place.intersects(stroke),
				"seat %d clear of %s at work: %s, %s" % [seat, workshop.name, place, stroke]
			)
	# The things of the upgrades, the works and their keepers, the trophies, the board, the trader
	# and the pets were all there to be met.
	var most: int = Content.upgrade_ids().size() + 2 * Content.workshop_ids().size()
	most += Content.great_work_ids().size() + Content.area_ids().size() + Content.pet_ids().size()
	assert_gte(seen.size(), most + 2, "setup: all of the camp: %s" % [seen.keys()])
	main.free()


## In the least scene the rank hangs as low as a tall hero's head: nobody's is under it.
func test_r3_the_rank_hides_nobody() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _full_camp(room)
		var scene: CampScene = main.hud.shop.campsite
		var plate: Rect2 = scene.rank_plate.get_rect()
		for seat: int in scene.figures.size():
			# A pixel more than the plate asks: a head rises that much with a breath.
			var up: float = (_seat_feet(scene, seat).y - plate.end.y) / CampScene.SCALE
			var heads: Rect2 = _room_of(scene, seat, _widest(floori(up) - 1))
			assert_false(
				plate.intersects(heads), "%s: seat %d: %s, %s" % [room, seat, plate, heads]
			)
		for box: Control in _pressable(scene):
			var at: Rect2 = _on_scene(box, scene)
			assert_false(
				plate.intersects(at), "%s: nor is %s: %s, %s" % [room, box.name, plate, at]
			)
		assert_gte(
			plate.size.x - 2.0 * CampRankPlate.PAD,
			WindowText.ink(scene.rank_plate.title) + WindowText.ink(scene.rank_plate.gives_label),
			"setup: %s's own words" % room
		)
		main.free()


func test_r3_no_two_names_meet() -> void:
	var main: Main = await _full_camp()
	var scene: CampScene = main.hud.shop.campsite
	var longest: float = _longest_words(_colony(NINE))
	assert_eq(scene.figures.size(), NINE, "nine stand")
	for seat: int in scene.seated.size():
		for other: int in seat:
			var name_of: Label = scene.names[seat]
			var beside: Label = scene.names[other]
			if absf(name_of.position.y - beside.position.y) >= UiText.LINE_HEIGHT:
				continue
			var apart: float = absf(
				scene.figures[seat].position.x - scene.figures[other].position.x
			)
			assert_gte(
				apart, longest + NAMES_APART, "the longest names at seats %d and %d" % [other, seat]
			)
	# Nor is one over the pets, or a bar at the foot of what stands beside it.
	var low: Array[Control] = []
	low.append_array(scene.pets.boxes)
	low.append_array(scene.bars.bars.values())
	low.assign(low.filter(func(at: Control) -> bool: return at.is_visible_in_tree()))
	assert_gte(low.size(), Content.pet_ids().size() + 3, "setup: pets, workshops and trader")
	for seat: int in scene.seated.size():
		var under: Rect2 = _ink_rect(scene.names[seat])
		assert_lte(under.end.y, scene.get_global_rect().end.y, "seat %d's in the scene" % seat)
		under.position.x = under.get_center().x - longest / 2.0
		under.size.x = longest
		for at: Control in low:
			assert_false(under.intersects(at.get_global_rect()), "seat %d's, %s" % [seat, at.name])
	main.free()


## A ribbon or a tail reaches further than its hero's room: it passes behind whoever stands there,
## with everybody home and whoever came home last. Its hero shows until none of it is left to see.
func test_r3_what_trails_passes_behind_the_next() -> void:
	var main: Main = await _nine_at_camp()
	var sim: Simulation = main.simulation
	var scene: CampScene = main.hud.shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	for home: int in range(-1, 4):
		if home >= 0:
			var class_id: StringName = sim.party.bench[home].class_id
			give_trip(sim, class_id, 100_000)
			await _play_still(main)
			assert_null(scene.figures[home], "setup: seat %d is out" % home)
			give_trip(sim, class_id)
			await _play_still(main)
		var met: int = 0
		for seat: int in NINE:
			var hero: CharacterSprite = scene.figures[seat]
			for other: int in NINE:
				var next: CharacterSprite = scene.figures[other]
				var behind: float = (hero.position.x - next.position.x) * hero.seat.facing
				if behind <= 0.0 or behind > TRAILS * CampScene.SCALE:
					continue
				met += 1
				assert_gt(
					next.get_index(),
					hero.get_index(),
					"%d home: %d before %d" % [home, other, seat]
				)
		assert_gte(met, 2, "setup: either side of the fire one stands behind another")
	var by_the_trader: int = CampSpots.at(CampScene.SEAT_SPOTS[5])
	assert_eq(scene.figures[5].seat.facing, -1, "setup: what it trails is on its right")
	scene.pan_to(by_the_trader + scene.size.x / 2.0 / CampScene.SCALE + TRAILS - 1.0)
	_eased(main)
	assert_lt(scene.figures[5].position.x, 0.0, "setup: it stands out of view")
	assert_true(scene.figures[5].visible, "the end of what it trails is not")
	main.free()


## The last of the nine places is a place as those at the fire are.
func test_r3_the_ninth_lives_there() -> void:
	var main: Main = await _nine_at_camp()
	main.ui.tip.set_process(false)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	var hero: Hero = sim.party.bench[NINTH]
	var called: String = hero.def().display_name
	await _look_at(main, NINTH)
	assert_true(_in_view(scene, NINTH), "setup: looked at")
	# It breathes, and its tip and its box answer.
	var figure: CharacterSprite = scene.figures[NINTH]
	assert_true(figure.is_visible_in_tree(), "it shows")
	var breath: float = figure._time
	for i: int in 30:
		_frame(main, 0)
	assert_gt(figure._time, breath, "it breathes")
	var box: Control = scene.figure_boxes[NINTH]
	assert_eq(
		_camp_tip(main, box), PackedStringArray(["%s, level %d" % [called, hero.level], "At Camp"])
	)
	var picked: Array[int] = []
	scene.hero_picked.connect(func(id: int) -> void: picked.append(id))
	assert_eq(shop.page(), ShopWindow.Page.UPGRADES, "setup: on another tab")
	_click(main, box)
	assert_eq(picked, [hero.id] as Array[int], "a press picks it")
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "and shows the Heroes tab")
	# Out: a pennant with its bar, its tip saying where. Back: a sack at its feet, toward what it
	# faces, and what it brought under it.
	var feet: Vector2 = _seat_feet(scene, NINTH)
	var facing: int = figure.seat.facing
	give_trip(sim, hero.class_id, 100_000)
	await _play_still(main)
	assert_null(scene.figures[NINTH], "out: nobody stands there")
	assert_not_null(scene.pennants[NINTH], "a pennant does")
	assert_true(scene.bars.seats[NINTH].is_visible_in_tree(), "with its trip's bar")
	assert_almost_eq(scene.bars.seats[NINTH].get_rect().get_center().x, feet.x, 1.0, "at its foot")
	assert_string_starts_with(_camp_tip(main, box)[1], "Gathering in the Claypits.")
	give_trip(sim, hero.class_id)
	await _play_still(main)
	assert_not_null(scene.figures[NINTH], "back: it stands there again")
	var sack: Control = scene.sacks[NINTH]
	assert_not_null(sack, "with a sack")
	assert_gt((sack.get_rect().get_center().x - feet.x) * facing, 0.0, "before it")
	assert_eq(scene.names[NINTH].text, "60 clay", "what it brought under it")
	var under: float = scene.get_global_rect().position.x + feet.x
	assert_almost_eq(_ink_rect(scene.names[NINTH]).get_center().x, under, 1.5)
	main.free()


## A line is said by somebody the player sees, wherever the camp is looked along to; and a tale
## waits for the player to look at who tells it.
func test_r3_the_ninth_says_its_lines() -> void:
	var main: Main = await _nine_at_camp()
	var sim: Simulation = main.simulation
	var scene: CampScene = main.hud.shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	var spoke: Dictionary[int, bool] = {}
	for seat: int in [0, NINTH]:
		await _look_at(main, seat)
		for i: int in 2400:
			var was: String = scene.talk.line_showing()
			scene.talk.advance(0.5)
			if scene.talk.line_showing() != "" and scene.talk.line_showing() != was:
				spoke[scene.talk.speaker()] = true
				assert_true(_in_view(scene, scene.talk.speaker()), "said where it is seen")
				assert_true(scene.talk.bubble.visible, "in a bubble that shows")
	for seat: int in NINE:
		assert_true(spoke.has(seat) or not _seen_from(scene, seat), "seat %d talks" % seat)
	assert_true(spoke.has(NINTH), "the ninth too")
	# A tale: told as the player looks, not to nobody.
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	var id: int = sim.party.bench[NINTH].id
	sim.gathering.restore(id, &"claypits", SHORT, 0, 10, true, &"", 0, &"claypits_hounds")
	main.ui.windows.open_window(ShopWindow.ID)
	for i: int in roundi((CampTales.SECONDS + 1.0) / STEP):
		_frame(main, 0)
	assert_false(_in_view(scene, NINTH), "setup: the Camp opens at the fire")
	assert_eq(scene.tales.speaking, -1, "nobody there to hear it")
	await _look_at(main, NINTH)
	assert_eq(scene.tales.speaking, id, "looked at, it tells its tale")
	assert_true(scene.tales.bubble.is_visible_in_tree(), "in a bubble that shows")
	assert_almost_eq(scene.tales.bubble.tip().x, _seat_feet(scene, NINTH).x, 1.0, "over its head")
	main.free()


## Whether [param seat] is in view with the camp looked along to its first place or to its last.
static func _seen_from(scene: CampScene, seat: int) -> bool:
	var half: float = scene.size.x / CampScene.SCALE / 2.0
	for looked_at: int in [0, NINTH]:
		var spot: int = CampSpots.at(CampScene.SEAT_SPOTS[looked_at])
		var pan: float = clampf(spot, 0.0, scene.pan_room())
		if absf(CampSpots.at(CampScene.SEAT_SPOTS[seat]) - pan) <= half:
			return true
	return false


# --- R4 ------------------------------------------------------------------------


## A frame costs what it moves and draws, and only what shows is drawn: so nothing of a hero out of
## view is moved either, whatever hangs on it or lives beside it, and nine at camp are never more
## than twice three to move, wherever it is looked along to. Closed, the Camp moves and draws
## nothing at all.
func test_r4_what_it_costs() -> void:
	var main: Main = await _nine_at_camp()
	var scene: CampScene = main.hud.shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	var most: int = 0
	var hidden: int = 0
	var companions: int = 0
	var pan: float = 0.0
	while pan <= scene.pan_room():
		scene.pan_to(pan)
		_eased(main)
		var before: Array[Array] = []
		for figure: CharacterSprite in scene.figures:
			before.append(_clocks_of(figure))
		_eased(main)  # what hangs on a hero lets most frames pass
		var showing: int = 0
		for seat: int in NINE:
			var figure: CharacterSprite = scene.figures[seat]
			var clocks: Array[float] = before[seat]
			assert_gte(clocks.size(), 2, "setup: seat %d's own clock and its blinks'" % seat)
			assert_eq(
				_moved_on(figure, clocks),
				clocks.size() if figure.visible else 0,
				"pan %d: all of seat %d moves as it shows, or nothing" % [pan, seat]
			)
			showing += 1 if figure.visible else 0
			companions += 1 if figure.companion != null and not figure.visible else 0
		most = maxi(most, showing)
		hidden += NINE - showing
		pan += PAN_STEP
	assert_gt(hidden, 0, "setup: some were out of view")
	assert_gt(companions, 0, "setup: and what lives beside some of them")
	assert_lte(most, 2 * 3, "moved and drawn in a frame, against three")
	# Every item of the camp is heard as it draws.
	var drawn: Array[int] = draws_of(scene)
	for item: Node in scene.find_children("*", "CanvasItem", true, false):
		draws_of(item as CanvasItem, drawn)
	_frame(main, 0)
	await _frames()
	assert_gt(drawn[0], 0, "setup: open, it draws")
	main.ui.windows.close_window(ShopWindow.ID)
	for i: int in 3:
		_frame(main, 0)
		await _frames()
	assert_false(scene.is_visible_in_tree(), "setup: closed")
	var drew: int = drawn[0]
	var stood: Array[float] = _clocks_of(scene)
	for i: int in 5:
		_frame(main, 0)
		await _frames()
	assert_eq(_moved_on(scene, stood), 0, "closed, nothing of the camp moves")
	assert_eq(drawn[0], drew, "closed, nothing is drawn")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_hidden_are_counted() -> void:
	keep_classes(SEVEN)
	_three_beside_each()
	var lines: Array[String] = [
		"3 more are out there. Their artifacts lie in caches down side paths.",
		"2 more are out there. Their artifacts lie in caches down side paths.",
		ONE_MORE,
		"",
	]
	for room: Vector2i in ROOMS:
		for found_as: String in ["found", "at camp"]:
			var main: Main = await _heroes_on(room, [])
			var sim: Simulation = main.simulation
			var tab: RosterTab = main.hud.shop.heroes
			var tall: float = tab.rows[0].size.y
			for beside: int in lines.size():
				var what: String = "%s, %d %s" % [room, beside, found_as]
				for row: RosterRow in tab.rows:
					assert_eq(row.beside.size(), beside, "%s: beside the going down" % what)
					var told: String = row.hidden_label.text.replace("\n", " ")
					var shows: bool = row.hidden_label.is_visible_in_tree()
					assert_eq(told if shows else "", lines[beside], what)
				_fits(main, tall, what)
				for class_id: StringName in _next_of_each(sim):
					if found_as == "found":
						ArtifactFinds._find(sim.expedition, class_id, 1)
					else:
						bench_hero(sim, Content.hero_class(class_id), 20)
				await _at_rest_again(main)
			main.free()


## Whoever stands at camp without being in play has its place too, and one still hidden is told of
## beside two of them.
func test_r5_the_hidden_beside_two_not_in_play() -> void:
	keep_classes(SEVEN)
	_three_beside_each()
	var benched: Array[StringName] = []
	for role: int in HeroClassDef.Role.values():
		var made: Array[StringName] = _made_classes.filter(
			func(id: StringName) -> bool: return Content.hero_class(id).role == role
		)
		for class_id: StringName in made.slice(-2):
			Content.hero_class(class_id).artifact_chance = 0.0
			assert_false(Content.hero_class(class_id).in_play(), "setup: %s" % class_id)
			benched.append(class_id)
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, benched)
		var tab: RosterTab = main.hud.shop.heroes
		for row: RosterRow in tab.rows:
			var what: String = "%s, %s" % [room, ROLE_WORDS[row.role]]
			assert_eq(row.beside.size(), 2, "%s: two beside" % what)
			assert_true(row.hidden_label.is_visible_in_tree(), "%s: one is told of" % what)
			assert_eq(row.hidden_label.text.replace("\n", " "), ONE_MORE, what)
		_fits(main, tab.rows[0].size.y, "%s, two not in play" % room)
		main.free()


# --- R6 ------------------------------------------------------------------------


## What a tab builds is in view when it is built, whichever way that tab came up.
func test_r6_what_is_built_is_seen() -> void:
	for room: Vector2i in ROOMS:
		for work: StringName in [KILN, BEACON]:
			var main: Main = _main(room)
			var shop: ShopWindow = main.hud.shop
			var scene: CampScene = shop.campsite
			await _opened_camp(main)
			shop.set_page(ShopWindow.Page.WORKS)
			_eased(main)
			assert_eq(scene.pan, 0.0, "%s: nothing to build yet, nowhere to look" % room)
			for way: String in WAYS:
				var what: String = "%s, %s by %s" % [room, work, way]
				shop.close()
				shop.set_page(ShopWindow.Page.UPGRADES)
				_only_to_build(main, work)
				await _opened_camp(main)
				assert_eq(scene.pan, 0.0, "%s: setup: at the fire" % what)
				_come_to_works(main, way, work)
				_eased(main)
				await _frames()
				assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: the tab" % what)
				assert_eq(shop.works.chosen(), work, "%s: its panel" % what)
				_built_in_view(main, work, what)
			# What the upgrades stand as is about the fire: their tabs look back to it.
			for page: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.COLONY]:
				shop.show_work(work)
				_eased(main)
				assert_gt(scene.pan, 0.0, "%s: setup: at the %s" % [room, work])
				_click(main, shop.tab_buttons[page])
				_eased(main)
				assert_eq(shop.page(), page, "setup: the tab")
				assert_eq(scene.pan, 0.0, "%s: from the %s to tab %d" % [room, work, page])
			main.free()


## Of the works at [param main]'s camp the first part of [param work] alone can be paid for.
func _only_to_build(main: Main, work: StringName) -> void:
	var sim: Simulation = main.simulation
	var beacon: bool = work == BEACON
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	sim.works.restore_workshop(KILN, 1 if beacon else 0, 0, 0, 0)
	sim.works.great.restore(BEACON, 0)
	sim.works.restore_material(Content.great_work(BEACON).material, 1000 if beacon else 0)
	sim.party.gold = 0 if beacon else 1_000_000
	_frame(main, 1)


## Brings the Works tab of [param main]'s open Camp up by [param way], with [param work] waiting.
func _come_to_works(main: Main, way: String, work: StringName) -> void:
	var shop: ShopWindow = main.hud.shop
	match way:
		"its button":
			_click(main, shop.tab_buttons[ShopWindow.Page.WORKS])
		"Q":
			shop.set_page(ShopWindow.Page.REQUESTS)
			_press(main, KEY_Q)
		"E":
			shop.set_page(ShopWindow.Page.PETS)
			_press(main, KEY_E)
		"a goal":
			shop.close()
			_frame(main, 1)
			var goals: Goals = main.hud.goals
			for at: int in goals.count():
				if goals.goal_at(at).work == work:
					goals.press(at)
			assert_true(shop.is_open(), "setup: a goal to build the %s" % work)
		"the Camp opening on it":
			shop.set_page(ShopWindow.Page.WORKS)
			shop.close()
			_frame(main, 0)
			shop.open()
		"the Camp opening again as it closes":
			shop.set_page(ShopWindow.Page.WORKS)
			UiWindow.eases = true
			shop.close()
			_frame(main, 0)
			assert_true(shop.window().is_closing(), "setup: its close eases out")
			shop.open()
			UiWindow.eases = false
		"the work's tile on the frame":
			shop.close()
			_frame(main, 0)
			main.hud.camp_watch.picked.emit(work)


## The first part of [param work] bought on its panel: it stands wholly in view while it swells.
func _built_in_view(main: Main, work: StringName, what: String) -> void:
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var body: Sprite2D = scene.kiln.body
	var button: Control = shop.works.workshop_panel(KILN).level_buttons[0]
	if work == BEACON:
		body = scene.beacon.body
		button = shop.works.great_work_panel(BEACON).stage_buttons[0]
	_click(main, button)
	_frame(main, 1)
	var swelled: int = 0
	for i: int in 20:
		if (body.get_parent() as Node2D).scale.x > CampScene.SCALE:
			swelled += 1
			var at: Rect2 = _inked_rect(body, scene)
			assert_gte(at.position.x, 0.0, "%s: seen as it is built" % what)
			assert_lte(at.end.x, scene.size.x, "%s: seen as it is built" % what)
		_frame(main, 0)
	assert_gt(swelled, 0, "%s: setup: built, it swells" % what)


## Nobody begins a tale while the camp glides past or is dragged along: it would be told to nobody.
func test_r6_a_tale_waits_for_the_camp_to_stand_still() -> void:
	var main: Main = await _nine_at_camp()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	if scene.figures.size() != NINE:
		fail_test("nine stand")
		return
	# Between the fire and the board, on the way from one to the other.
	var between: int = _back_with_a_tale(main, 5)
	_eased(main)
	assert_eq(scene.tales.speaking, -1, "setup: out of view it waits")
	_click(main, shop.tab_buttons[ShopWindow.Page.REQUESTS])
	assert_gt(_passed_untold(main, 5), 0, "setup: the camp glides past")
	assert_false(_in_view(scene, 5), "setup: and on")
	await _look_at(main, 5)
	assert_eq(scene.tales.speaking, between, "looked at, it is told")
	sim.gathering.collect(between)
	# At the fire, as the Camp opens at something further along.
	shop.close()
	_frame(main, 1)
	var at_the_fire: int = _back_with_a_tale(main, 0)
	main.hud.camp_watch.picked.emit(KILN)
	assert_gt(_passed_untold(main, 0), 0, "setup: in view as the camp sets off")
	assert_false(_in_view(scene, 0), "setup: and left behind")
	await _look_at(main, 0)
	assert_eq(scene.tales.speaking, at_the_fire, "it is there to be told still")
	sim.gathering.collect(at_the_fire)
	_frame(main, 1)
	# Dragged to, and held there.
	var dragged_to: int = _back_with_a_tale(main, 6)
	var from: Vector2 = scene.get_global_rect().position + Vector2(700, 20)
	var to: Vector2 = from - Vector2(400, 0)
	mouse_move(main.ui.ui_to_world(from))
	mouse_button(main.ui.ui_to_world(from), true)
	mouse_move(main.ui.ui_to_world(to), true)
	assert_eq(_passed_untold(main, 6), PAN_FRAMES, "setup: in view while it is held")
	mouse_button(main.ui.ui_to_world(to), false)
	_frame(main, 0)
	assert_eq(scene.tales.speaking, dragged_to, "let go, it is told")


## Plays [param main] until its camp stands still without [param seat] in view, or through as many
## frames as an ease takes, nobody beginning a tale; returns for how many of them it was in view.
func _passed_untold(main: Main, seat: int) -> int:
	var scene: CampScene = main.hud.shop.campsite
	var seen: int = 0
	for i: int in PAN_FRAMES:
		_frame(main, 0)
		var here: bool = _in_view(scene, seat)
		if scene.pan == scene.looking.goal() and not here:
			break
		assert_eq(scene.tales.speaking, -1, "frame %d, at %d: nobody tells" % [i, scene.pan])
		seen += 1 if here else 0
	return seen


## From one end of the camp to the other and back, by the wheel and by the arrows.
func test_r6_from_end_to_end() -> void:
	var main: Main = _main(ROOM_SMALL)
	var scene: CampScene = await _opened_camp(main)
	var over: Vector2 = main.ui.ui_to_world(scene.get_global_rect().position + Vector2(500, 20))
	var most: float = scene.pan_room()
	assert_gt(most, 0.0, "setup: a camp to look along")
	for down: bool in [true, false]:
		var wheel: MouseButton = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		var arrow: UiButton = scene.pan_arrows[1 if down else 0]
		var far: float = most if down else 0.0
		for i: int in NOTCHES:
			mouse_move(over)
			mouse_button(over, true, wheel)
			mouse_button(over, false, wheel)
			_eased(main)
		assert_eq(scene.pan, far, "%d notches" % NOTCHES)
		scene.pan_to(most - far)
		_eased(main)
		for i: int in PRESSES:
			_click(main, arrow)
			_eased(main)
		assert_eq(scene.pan, far, "%d presses" % PRESSES)
