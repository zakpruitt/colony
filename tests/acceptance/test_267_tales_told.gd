extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/267-tales-told/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, puts heroes on the bench at level 50, sets
## their trips through the simulation's gathering (a trip back with a find and a tale as a save
## restores it, or one ended by the clock), opens the Camp and plays it a frame at a time.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const KILN: StringName = &"kiln"
const LEVEL: int = 50
const HOUNDS: StringName = &"claypits_hounds"
const HOUNDS_TOLD: String = "The Bard sang the clay hounds to sleep and dug in peace."

## Each trip's chance of a find as the data has it, put back after each test.
var _chances: Dictionary[StringName, float] = {}


func before_each() -> void:
	super()
	for id: StringName in Content.trip_ids():
		_chances[id] = Content.trip(id).find_chance


func after_each() -> void:
	for id: StringName in _chances:
		Content.trip(id).find_chance = _chances[id]
	super()


# --- Helpers -------------------------------------------------------------------


## Puts a hero of each of [param defs] on [param sim]'s bench at [constant LEVEL], its artifact
## found, with ids from 10 on; the Claypits open; stepped once.
static func _bench(sim: Simulation, defs: Array[HeroClassDef]) -> void:
	for def: HeroClassDef in defs:
		var hero := Hero.new(10 + sim.party.bench.size(), def)
		hero.upgrades = sim.upgrades
		hero.level = LEVEL
		hero.xp = Hero.xp_for_level(LEVEL)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		if not sim.party.artifacts.has(def.id):
			sim.party.artifacts.append(def.id)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.step()
	sim.drain_events()


static func _classes(ids: Array[StringName]) -> Array[HeroClassDef]:
	var defs: Array[HeroClassDef] = []
	for id: StringName in ids:
		defs.append(Content.hero_class(id))
	return defs


## Hero [param id] of [param sim] back from a short trip in the Claypits with [param haul] clay,
## [param find] (worth [param amount]) and [param tale].
static func _back(
	sim: Simulation,
	id: int,
	haul: int,
	find: StringName = &"",
	amount: int = 0,
	tale: StringName = &""
) -> void:
	sim.gathering.restore(id, CLAYPITS, SHORT, 0, haul, true, find, amount, tale)


## [param main]'s Camp open on [param page], laid out and drawn.
func _open_camp(main: Main, page: ShopWindow.Page) -> ShopWindow:
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(page)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main.hud.shop


## [param seconds] of an open Camp, a frame at a time, the Camp alone moved on.
static func _camp_for(shop: ShopWindow, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		shop.advance(STEP)


## The texts of [param rows].
static func _lines_of(rows: Array[AwayStory.Row]) -> Array[String]:
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	return texts


# --- R1 ------------------------------------------------------------------------


func test_r1_the_knack() -> void:
	var plain: HeroClassDef = Content.hero_class(&"bard").duplicate() as HeroClassDef
	plain.knack = &""
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench(sim, [Content.hero_class(&"ranger"), plain])
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.HEROES)
	var tab: RosterTab = shop.heroes
	var panel: TripPanel = tab.trip_panel
	var ranger: int = sim.party.bench[0].id
	bench_card(tab, ranger).trip_button.pressed.emit()
	_frame(main, 0)
	await _frames()
	await _frames()
	assert_eq(panel.area_buttons.size(), 2, "setup: Mossy Hollow and the Claypits open")
	# The star: on Mossy Hollow's button, before its icon, and on no other.
	var mossy: UiButton = panel.area_buttons[0]
	var clay: UiButton = panel.area_buttons[1]
	assert_eq(panel.star_on, 0, "the star on the knack's button")
	assert_true(panel.star_drawn.has_area(), "a star drawn")
	assert_eq(panel.star_colour, UiColours.colour(UiColours.GOLD), "in gold")
	assert_true(Rect2(Vector2.ZERO, mossy.size).encloses(panel.star_drawn), "on its button")
	assert_lte(panel.star_drawn.end.x, mossy.icon_rect().position.x, "before its icon")
	assert_gt(mossy.icon_rect().position.x, clay.icon_rect().position.x, "its icon moved over")
	assert_gte(mossy.name_rect().position.x, mossy.icon_rect().end.x, "its words after the icon")
	assert_lte(mossy.name_rect().end.x, mossy.size.x - UiTheme.BUTTON_PAD_X, "inside the button")
	# The line, once, under the area buttons.
	var line: String = "The Ranger has a knack for Mossy Hollow: a quarter more."
	_says(panel.knack_label, line, UiColours.SOFT, "the knack")
	assert_gte(
		panel.knack_label.get_global_rect().position.y,
		mossy.get_global_rect().end.y,
		"under the area buttons"
	)
	assert_lte(
		panel.knack_label.get_global_rect().end.y,
		panel.haul_labels[0].get_global_rect().position.y,
		"over the trips"
	)
	var shown: Array[Label] = []
	_labels(panel, shown)
	var told: int = 0
	for label: Label in shown:
		told += 1 if label.text.contains("knack") else 0
	assert_eq(told, 1, "said once")
	assert_eq(panel.haul_labels[0].text, "about 18 glowcaps", "the knack counted in its haul")
	# Another area: the line the same, the haul without the knack.
	clay.pressed.emit()
	await _frames()
	assert_eq(panel.knack_label.text, line, "the line names the knack, not the choice")
	assert_true(panel.knack_label.is_visible_in_tree(), "and still shows")
	assert_eq(panel.haul_labels[0].text, "about 15 clay", "no knack in the Claypits")
	assert_eq(panel.star_on, 0, "the star stays on Mossy Hollow")
	# A class with no knack: no star, no line.
	var other: int = sim.party.bench[1].id
	bench_card(tab, other).trip_button.pressed.emit()
	_frame(main, 0)
	await _frames()
	await _frames()
	assert_true(panel.is_visible_in_tree(), "setup: the panel for the other")
	assert_eq(panel.star_on, -1, "no star")
	assert_eq(panel.star_drawn, Rect2(), "none drawn")
	assert_eq(
		panel.area_buttons[0].icon_rect().position.x,
		panel.area_buttons[1].icon_rect().position.x,
		"no room kept for a star"
	)
	assert_false(panel.knack_label.is_visible_in_tree(), "no line")
	panel.area_buttons[1].pressed.emit()
	assert_eq(panel.haul_labels[0].text, "about 15 clay", "no knack counted")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_chance() -> void:
	assert_eq(TripTale.chance_text(0.2), "finds 1 in 5", "a fifth")
	assert_eq(TripTale.chance_text(0.35), "finds 1 in 3", "the nearest 1 in n")
	assert_eq(TripTale.chance_text(0.5), "finds 1 in 2", "a half")
	assert_eq(TripTale.chance_text(0.0), "", "no chance, nothing")
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench(sim, _classes([&"ranger"]))
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.HEROES)
	var panel: TripPanel = shop.heroes.trip_panel
	shop.heroes.bench_cards[0].trip_button.pressed.emit()
	_frame(main, 0)
	await _frames()
	var expected: Dictionary[StringName, String] = {
		&"short_trip": "finds 1 in 3", &"day_trip": "finds 1 in 2", &"long_trip": "finds 1 in 2"
	}
	var trips: Array[StringName] = Content.trip_ids()
	assert_eq(panel.chance_labels.size(), trips.size(), "a chance a trip")
	for i: int in trips.size():
		var chance: Label = panel.chance_labels[i]
		_says(chance, expected[trips[i]], UiColours.FAINT, "%s's chance" % trips[i])
		assert_eq(
			chance.get_index(),
			panel.send_buttons[i].get_index() + 1,
			"%s: the row's end" % trips[i]
		)
		assert_gt(
			chance.get_global_rect().position.x,
			panel.send_buttons[i].get_global_rect().end.x,
			"%s: after its Send" % trips[i]
		)
	# A chance of 0 shows nothing.
	Content.trip(SHORT).find_chance = 0.0
	shop.heroes.drop_choice()
	shop.heroes.bench_cards[0].trip_button.pressed.emit()
	_frame(main, 0)
	await _frames()
	assert_eq(panel.chance_labels[0].text, "", "nothing for a chance of 0")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_back_with_a_tale() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench(sim, _classes([&"bard"]))
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.HEROES)
	var id: int = sim.party.bench[0].id
	var cases: Array[Array] = [
		[&"", 0, HOUNDS, "Back with 18 clay", HOUNDS_TOLD + "\n18 clay"],
		[
			&"purse",
			240,
			&"purse_under_a_stone",
			"Back with 18 clay and a lost purse",
			"The Bard found a purse under a stone, its owner long gone.\n18 clay and 240 gold",
		],
		[
			&"windfall",
			9,
			&"windfall_rich_seam",
			"Back with 27 clay, a windfall",
			"The Bard struck a rich seam and could barely carry it home.\n27 clay",
		],
		[
			&"salvage",
			4,
			&"salvage_old_cart",
			"Back with 18 clay and salvage",
			"The Bard came back with a broken cart's worth of salvage.\n18 clay and 4 firebrick",
		],
		[&"", 0, &"", "Back with 18 clay", "18 clay"],
	]
	for each: Array in cases:
		var find: StringName = each[0]
		var amount: int = each[1]
		var tale: StringName = each[2]
		var line: String = each[3]
		var tip: String = each[4]
		_back(sim, id, 18, find, amount, tale)
		_frame(main, 0)
		await _frames()
		var card: RosterCard = bench_card(shop.heroes, id)
		var what: String = "%s, %s" % [find, tale]
		assert_eq(card.trip_label.text.replace("\n", " "), line, "%s: the card" % what)
		assert_true(card.trip_label.is_visible_in_tree(), "%s: shown" % what)
		assert_eq(card.trip_button.text, RosterCard.COLLECT, "%s: Collect" % what)
		assert_eq(shop.tip.text_for(card.trip_button), tip, "%s: Collect's tip" % what)
	# Salvage gives what the first workshop built gives as it is collected: the apothecary built
	# after the hero came back, the tip says tonics.
	_back(sim, id, 18, &"salvage", 4, &"salvage_old_cart")
	_frame(main, 0)
	await _frames()
	var salvaged: RosterCard = bench_card(shop.heroes, id)
	assert_true(
		shop.tip.text_for(salvaged.trip_button).ends_with("18 clay and 4 firebrick"),
		"setup: firebrick with the kiln alone"
	)
	sim.works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	_frame(main, 0)
	await _frames()
	salvaged = bench_card(shop.heroes, id)
	assert_eq(
		shop.tip.text_for(salvaged.trip_button),
		"The Bard came back with a broken cart's worth of salvage.\n18 clay and 4 tonics",
		"what collecting gives now"
	)
	var tonics: int = sim.works.material(&"tonic")
	salvaged.trip_button.pressed.emit()
	_frame(main, 1)
	assert_eq(sim.works.material(&"tonic"), tonics + 4, "and it gives that")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_camp_says_it() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench(sim, _classes([&"bard", &"ranger"]))
	var bard: int = sim.party.bench[0].id
	var ranger: int = sim.party.bench[1].id
	_back(sim, bard, 18, &"", 0, HOUNDS)
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.UPGRADES)
	var scene: CampScene = shop.campsite
	var tales: CampTales = scene.tales
	var bubble: SpeechBubble = tales.bubble
	# On opening: the tale over the bard's head.
	assert_eq(tales.speaking, bard, "the bard speaks as the Camp opens")
	assert_true(bubble.is_visible_in_tree(), "a bubble shows")
	assert_eq(bubble.text, HOUNDS_TOLD, "its tale")
	assert_true(scene.is_ancestor_of(bubble), "in the scene, clipped with it")
	_camp_for(shop, 0.5)
	var feet: Vector2 = scene.place_of(&"seat_0")
	var box: Rect2 = scene.figure_boxes[0].get_rect()
	assert_almost_eq(bubble.tip().x, feet.x, 1.0, "over the bard's seat")
	assert_lt(bubble.tip().y, feet.y - 24.0, "over its head")
	assert_gt(bubble.tip().y, box.position.y - 12.0, "near it")
	assert_true(bubble.get_rect().end.y <= bubble.tip().y, "the panel over its tail's tip")
	assert_eq(
		shop.tip.text_for(scene.figure_boxes[0]),
		"At Camp. Back with 18 clay.\n" + HOUNDS_TOLD,
		"the figure's and the sack's tip: the tale under what it says"
	)
	# Gone after 5 s, and not said again on a refresh.
	_camp_for(shop, 4.6)
	assert_eq(tales.speaking, -1, "gone after 5 s")
	assert_false(bubble.visible, "hidden")
	_camp_for(shop, 2.0)
	assert_eq(tales.speaking, -1, "not said again")
	# One coming back while open speaks at once.
	_back(sim, ranger, 15, &"", 0, &"ranger_deer")
	shop.advance(STEP)
	assert_eq(tales.speaking, ranger, "the ranger at once")
	assert_eq(bubble.text, "The Ranger tracked a deer for an hour, then let it go.", "its tale")
	# Two back, reopened: theirs in turn, in seat order.
	shop.close()
	_frame(main, 0)
	main.ui.windows.open_window(ShopWindow.ID)
	shop.advance(STEP)
	assert_eq(tales.speaking, bard, "the bard first again, as the Camp opens")
	assert_eq(tales.waiting, [ranger] as Array[int], "the ranger waits its turn")
	# At a pan the bubble stands over the figure.
	scene.reach = CampSpots.REACH + 300.0
	scene.refresh()
	scene.pan_to(80.0)
	_camp_for(shop, 1.0)
	assert_gt(scene.pan, 0.0, "setup: panned")
	assert_almost_eq(bubble.tip().x, scene.place_of(&"seat_0").x, 1.0, "over the bard, panned")
	_camp_for(shop, 4.1)
	assert_eq(tales.speaking, ranger, "then the ranger")
	var seat: int = scene.seated.find(ranger)
	assert_almost_eq(bubble.tip().x, scene.place_of(CampScene.SEAT_SPOTS[seat]).x, 1.0, "its seat")
	_camp_for(shop, 5.1)
	assert_eq(tales.speaking, -1, "both told")
	# No tale, no bubble.
	_back(sim, bard, 18)
	_back(sim, ranger, 15)
	shop.close()
	_frame(main, 0)
	main.ui.windows.open_window(ShopWindow.ID)
	_camp_for(shop, 0.5)
	assert_eq(tales.speaking, -1, "no tale, nothing said")
	assert_false(bubble.visible, "no bubble")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_collected() -> void:
	Content.trip(SHORT).find_chance = 0.0
	var saved := Simulation.new(7)
	_bench(saved, _classes([&"bard", &"ranger"]))
	_back(saved, saved.party.bench[0].id, 18, &"purse", 240, &"purse_under_a_stone")
	var main: Main = _main_of(saved)
	var sim: Simulation = main.simulation
	var bard: int = sim.party.bench[0].id
	var ranger: int = sim.party.bench[1].id
	assert_eq(sim.gathering.find_of(bard), &"purse", "setup: loaded with its find")
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.HEROES)
	var journal: Journal = main.hud.journal
	# A tale with a find: one line, the gold glints at the purse, the card lights.
	var card: RosterCard = bench_card(shop.heroes, bard)
	card.trip_button.pressed.emit()
	_frame(main, 1)
	var line: String = "The Bard found a purse under a stone, its owner long gone. +18 clay, +240 gold"
	assert_eq(journal.sentence_of(0), line, "the tale and what was given")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "a gain")
	var lines: int = 0
	for i: int in journal.count():
		lines += 1 if journal.sentence_of(i).contains("+18 clay") else 0
	assert_eq(lines, 1, "one line")
	assert_true(main.hud.purse.is_landing(&""), "the gold glints at the purse")
	assert_true(main.ui.moment.is_bursting(bench_card(shop.heroes, bard)), "the card lit")
	# A tale without a find: a trip ended by the clock.
	sim.gathering.restore(ranger, CLAYPITS, SHORT, 1, 15, false)
	_frame(main, 1)
	assert_eq(sim.gathering.state_of(ranger), Gathering.State.BACK, "setup: back by the clock")
	var tale: String = TripTale.told(sim.gathering.tale_of(ranger), Content.hero_class(&"ranger"))
	assert_false(tale.is_empty(), "setup: a tale drawn")
	bench_card(shop.heroes, ranger).trip_button.pressed.emit()
	_frame(main, 1)
	assert_eq(journal.sentence_of(0), tale + " +15 clay", "the tale, then the clay")
	assert_false(main.ui.moment.is_bursting(bench_card(shop.heroes, ranger)), "no find, no light")
	# No tale.
	_back(sim, bard, 18)
	_frame(main, 0)
	bench_card(shop.heroes, bard).trip_button.pressed.emit()
	_frame(main, 1)
	assert_eq(journal.sentence_of(0), "The Bard is back: +18 clay", "no tale")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_the_away_report() -> void:
	Content.trip(SHORT).find_chance = 1.0
	var classes: Array[StringName] = [&"ranger", &"bard", &"tinker", &"rogue", &"mage"]
	for count: int in [1, 3, 5]:
		var sim := Simulation.new(11)
		_bench(sim, _classes(classes.slice(0, count)))
		for i: int in count:
			sim.gathering.restore(sim.party.bench[i].id, CLAYPITS, SHORT, 1 + i, 18, false)
		var replay := AwayReplay.new(sim, 60.0)
		while not replay.run(1_000_000_000):
			pass
		var told: Array[String] = []
		for i: int in count:
			var hero: Hero = sim.party.bench[i]
			var found: String = TripTale.find_name(sim.gathering.find_of(hero.id))
			told.append("The %s found %s in the Claypits." % [hero.def().display_name, found])
		assert_eq(replay.report.finds.size(), count, "%d: each find counted" % count)
		var texts: Array[String] = _lines_of(AwayStory.rows(replay.report, sim.party))
		var back: String = (
			"A hero came back from gathering."
			if count == 1
			else "%d heroes came back from gathering." % count
		)
		var at: int = texts.find(back)
		assert_gte(at, 0, "%d: the count of heroes back: %s" % [count, texts])
		if at < 0:
			continue
		var shown: int = mini(count, 3)
		assert_eq(texts.slice(at + 1, at + 1 + shown), told.slice(0, shown), "%d: after it" % count)
		var more: String = texts[at + 1 + shown] if at + 1 + shown < texts.size() else ""
		if count > 3:
			assert_eq(more, "and %d more finds." % (count - 3), "%d: the rest" % count)
		else:
			assert_false(more.contains("more find"), "%d: nothing more" % count)


# --- R7 ------------------------------------------------------------------------


func test_r7_cost() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_bench(sim, _classes([&"bard", &"ranger"]))
	_back(sim, sim.party.bench[0].id, 18, &"purse", 240, &"purse_under_a_stone")
	var shop: ShopWindow = await _open_camp(main, ShopWindow.Page.HEROES)
	var scene: CampScene = shop.campsite
	assert_eq(scene.tales.speaking, sim.party.bench[0].id, "setup: the bubble shows")
	_camp_for(shop, 5.5)
	await _frames()
	assert_eq(scene.tales.speaking, -1, "setup: the bubble gone")
	var words: int = WindowText.changes
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var measures: int = SpeechBubble.measures
	var redraws: int = scene.tales.bubble.redraws
	var wordings: int = scene.wordings
	var placings: int = scene.placings
	var backdrops: int = scene.backdrops
	for i: int in 60:
		shop.advance(STEP)
	assert_eq(WindowText.changes, words, "nothing worded")
	assert_eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "no node made")
	assert_eq(SpeechBubble.measures, measures, "nothing measured")
	assert_eq(scene.tales.bubble.redraws, redraws, "the bubble not drawn")
	assert_eq(scene.wordings, wordings, "no seat worded")
	assert_eq(scene.placings, placings, "nothing placed")
	assert_eq(scene.backdrops, backdrops, "the backdrop not painted")
	main.free()
