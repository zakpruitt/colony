extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/254-gathering-on-screen/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, puts heroes on the bench at a known level,
## sets their trips through the simulation's gathering (sent through it, or as a save restores
## them), opens the Camp and plays it a frame at a time (helpers in MainFixture).

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const LEVEL: int = 50
## Real seconds left that read "1 h 13 min", with 45 s to spare before "1 h 12 min".
const LEFT_SECONDS: float = 4365.0

# --- Helpers -------------------------------------------------------------------


## Puts a hero of each of [param classes] on [param sim]'s bench at [constant LEVEL], its artifact
## found, with ids from 10 on; stepped once.
static func _benched(sim: Simulation, classes: Array[StringName]) -> void:
	for i: int in classes.size():
		var hero := Hero.new(10 + i, Content.hero_class(classes[i]))
		hero.upgrades = sim.upgrades
		hero.level = LEVEL
		hero.xp = Hero.xp_for_level(LEVEL)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		sim.party.artifacts.append(classes[i])
	sim.expedition.travel.open[CLAYPITS] = true
	sim.step()
	sim.drain_events()


## The main scene in the small room with [param classes] on its bench, the Camp open on
## [param page] and drawn.
func _camp_on(classes: Array[StringName], page: ShopWindow.Page) -> Main:
	var main: Main = _main(ROOM_SMALL)
	_benched(main.simulation, classes)
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(page)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main


## Hero [param id] of [param sim] out in the Claypits on a short trip, [param left] real seconds
## from back, its whole haul [param haul]; or back with [param haul] when [param back].
static func _trip(sim: Simulation, id: int, left: float, haul: int, back: bool = false) -> void:
	sim.gathering.restore(id, CLAYPITS, SHORT, GamePace.ticks_in(left), haul, back)


## The bench card of hero [param id].
static func _card(tab: RosterTab, id: int) -> RosterCard:
	for card: RosterCard in tab.bench_cards:
		if card.hero_id == id:
			return card
	return null


## The texts of the labels on show under [param node].
func _shown_words(node: Node) -> Array[String]:
	var labels: Array[Label] = []
	_labels(node, labels)
	var texts: Array[String] = []
	for label: Label in labels:
		texts.append(label.text)
	return texts


## The tip's title and text while pointing at [param control].
static func _seat_tip(shop: ShopWindow, control: Control) -> Array[String]:
	shop.tip.point_at(control.get_global_rect().get_center())
	shop.tip.advance(UiTip.DELAY + 0.05)
	var shown: Array[String] = [shop.tip.shown_title(), shop.tip.shown_text()]
	shop.tip.point_at(UiTip.NOWHERE)
	return shown


## [param seconds] real seconds of [param main]'s simulation, a second a frame, each frame the
## Camp moved on alone: no other part of the screen words anything.
static func _run_seconds(main: Main, seconds: int) -> void:
	for i: int in seconds:
		for t: int in GamePace.ticks_in(1.0):
			main.simulation.step()
		main.hud.shop.advance(1.0)


## The trip of hero [param id] of [param main] run on [param seconds] real seconds from
## [param left] left, a second a frame, each frame the Camp moved on: nothing else in the game
## moves, so any word that changes is the trip's.
static func _trip_on(main: Main, id: int, left: float, seconds: int) -> void:
	for i: int in seconds:
		_trip(main.simulation, id, left - (i + 1), 60)
		main.hud.shop.advance(1.0)


## How many commands [param sim]'s gathering holds, asked and not yet applied.
static func _asked(sim: Simulation) -> int:
	return sim.gathering._asked.size()


# --- R1 ------------------------------------------------------------------------


func test_r1_send() -> void:
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.HEROES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var tab: RosterTab = shop.heroes
	var panel: TripPanel = tab.trip_panel
	for card: RosterCard in tab.field_cards:
		assert_false(
			card.trip_button.is_visible_in_tree(), "%s: no Gather going down" % card.class_id
		)
	for card: RosterCard in tab.bench_cards:
		assert_true(card.trip_button.is_visible_in_tree(), "%s: a Gather at camp" % card.class_id)
		assert_eq(card.trip_button.text, RosterCard.GATHER, "%s: it says Gather" % card.class_id)
		assert_lte(
			card.trip_button.get_global_rect().end.x,
			card.swap_button.get_global_rect().position.x,
			"%s: left of the swap" % card.class_id
		)
	assert_false(panel.visible, "no panel at first")
	var ranger: RosterCard = tab.bench_cards[0]
	var bard: RosterCard = tab.bench_cards[1]
	ranger.trip_button.pressed.emit()
	_frame(main, 0)
	await _frames()
	assert_true(panel.is_visible_in_tree(), "Send shows the panel")
	assert_true(ranger.lit, "and lights the card")
	assert_eq(ranger.trip_button.text, RosterCard.CANCEL, "its button cancels")
	assert_gte(
		panel.get_global_rect().position.y,
		tab.bench_cards[-1].get_global_rect().end.y,
		"the panel under the bench's cards"
	)
	assert_has(_shown_words(panel), "Send the Ranger to gather", "its heading")
	# The open areas only, in area order, each with its resource's icon and its name.
	var open: Array[StringName] = []
	for id: StringName in Content.area_ids():
		if sim.expedition.travel.is_open(id):
			open.append(id)
	assert_eq(open, [MOSSY, CLAYPITS] as Array[StringName], "setup: two areas open")
	assert_eq(panel.area_buttons.size(), open.size(), "a button an open area")
	for i: int in open.size():
		var button: UiButton = panel.area_buttons[i]
		assert_eq(button.text, PlaceText.area_name(open[i]), "%s: its name" % open[i])
		assert_eq(
			button.icon, ResourceIcon.texture(Content.area(open[i]).resource), "%s: icon" % open[i]
		)
		assert_eq(button.lit, i == 0, "%s: the first chosen" % open[i])
		assert_gt(button.icon_rect().size.x, 0.0, "%s: setup: the icon drawn" % open[i])
		assert_gte(
			button.name_rect().position.x,
			button.icon_rect().end.x,
			"%s: its words start right of its icon" % open[i]
		)
		assert_lte(
			button.name_rect().end.x,
			button.size.x - UiTheme.BUTTON_PAD_X,
			"%s: and end inside the button" % open[i]
		)
		assert_gte(
			button.custom_minimum_size.x,
			UiText.width(button.text, true) + TripPanel.ICON_ROOM,
			"%s: room kept for its icon once ready" % open[i]
		)
	# A row a trip: its name, its length in real time and its haul.
	var trips: Array[StringName] = Content.trip_ids()
	assert_eq(panel.send_buttons.size(), trips.size(), "a Send a trip")
	assert_eq(panel.haul_labels.size(), trips.size(), "a haul a trip")
	var texts: Array[String] = _shown_words(panel)
	for i: int in trips.size():
		var def: TripDef = Content.trip(trips[i])
		assert_has(texts, def.display_name, "%s: its name" % trips[i])
		var hours: int = roundi(GamePace.real(def.game_minutes * 60.0) / 3600.0)
		assert_has(texts, "%d h" % hours, "%s: its length" % trips[i])
		var haul: int = sim.gathering.haul_for(ranger.hero_id, trips[i], &"mossy_hollow")
		assert_eq(
			panel.haul_labels[i].text,
			"about %d %s" % [haul, ResourceIcon.named(&"glowcaps", haul)],
			"%s: its haul of the first area's resource" % trips[i]
		)
	assert_eq(
		panel.haul_labels[0].text, "about 18 glowcaps", "a level 50's short trip, with its knack"
	)
	# Another area: the hauls name its resource.
	panel.area_buttons[1].pressed.emit()
	assert_true(panel.area_buttons[1].lit, "the Claypits chosen")
	assert_false(panel.area_buttons[0].lit, "Mossy Hollow not")
	assert_eq(panel.haul_labels[0].text, "about 15 clay", "the hauls in clay")
	# A row's Send starts that trip.
	panel.send_buttons[0].pressed.emit()
	assert_false(panel.visible, "sending closes the panel")
	_frame(main, 1)
	var g: Gathering = sim.gathering
	assert_eq(g.state_of(ranger.hero_id), Gathering.State.OUT, "the ranger is out")
	assert_eq(g.area_of(ranger.hero_id), CLAYPITS, "in the Claypits")
	assert_eq(g.trip_of(ranger.hero_id), SHORT, "on a short trip")
	# Esc, Cancel and a tab change close it asking nothing.
	bard = _card(tab, bard.hero_id)
	bard.trip_button.pressed.emit()
	assert_true(panel.visible, "setup: open for the bard")
	assert_true(_card(tab, ranger.hero_id) == null or not _card(tab, ranger.hero_id).lit, "one lit")
	_press(main, KEY_ESCAPE)
	assert_false(panel.visible, "Esc closes it")
	assert_true(shop.is_open(), "and leaves the Camp open")
	assert_false(bard.lit, "the card unlit")
	bard.trip_button.pressed.emit()
	assert_true(panel.visible, "setup: open again")
	bard.trip_button.pressed.emit()
	assert_false(panel.visible, "Cancel closes it")
	assert_eq(bard.trip_button.text, RosterCard.GATHER, "and says Gather again")
	bard.trip_button.pressed.emit()
	shop.tab_buttons[ShopWindow.Page.UPGRADES].pressed.emit()
	assert_false(panel.visible, "a tab change closes it")
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	assert_false(panel.visible, "and it stays closed")
	assert_eq(_asked(sim), 0, "nothing asked")
	_frame(main, 2)
	assert_eq(g.state_of(bard.hero_id), Gathering.State.NONE, "the bard stays")
	# No panel while a swap is chosen.
	bard.swap_button.pressed.emit()
	assert_eq(tab.chosen(), bard.hero_id, "setup: a swap chosen")
	assert_true(bard.trip_button.disabled, "Send off while a swap is chosen")
	bard.trip_button.pressed.emit()
	assert_false(panel.visible, "no panel while a swap is chosen")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_hero_out() -> void:
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.HEROES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var ranger: int = sim.party.bench[0].id
	_trip(sim, ranger, LEFT_SECONDS, 60)
	_frame(main, 0)
	await _frames()
	var card: RosterCard = _card(shop.heroes, ranger)
	assert_false(card.level_label.is_visible_in_tree(), "no Level N")
	var line: Array[String] = _shown_words(card)
	assert_has(line, "Gathering clay in the Claypits,\nback in 1 h 13 min", "where and how long")
	var words: Label = null
	for label: Label in card.find_children("*", "Label", true, false):
		if label.text.begins_with("Gathering"):
			words = label
	assert_not_null(words, "the line is a label")
	if words != null:
		assert_eq(words.get_theme_color(&"font_color"), UiColours.colour(UiColours.SOFT), "in soft")
	assert_false(card.swap_button.is_visible_in_tree(), "no swap")
	assert_true(card.trip_button.is_visible_in_tree(), "one button")
	assert_eq(card.trip_button.text, RosterCard.CALL_HOME, "Call home")
	var length: int = Content.trip(SHORT).ticks()
	var gone: int = length - GamePace.ticks_in(LEFT_SECONDS)
	var cut: int = 60 * gone / length
	assert_eq(cut, 23, "setup: 23 clay for the time out")
	assert_eq(sim.gathering.called_haul(ranger), cut, "setup: as the simulation says")
	assert_eq(shop.tip.text_for(card.trip_button), "Comes home now with 23 clay", "its tip's haul")
	card.trip_button.pressed.emit()
	_frame(main, 1)
	assert_eq(sim.gathering.state_of(ranger), Gathering.State.BACK, "called home")
	assert_eq(sim.gathering.haul_of(ranger), 23, "with that haul")
	# The longest words fit on the card beside its button.
	sim.gathering.restore(ranger, &"old_crypt", SHORT, GamePace.ticks_in(39540.0), 60, false)
	_frame(main, 0)
	await _frames()
	card = _card(shop.heroes, ranger)
	var longest: String = "Gathering old bones in the Old Crypt, back in 10 h 59 min"
	assert_eq(card.trip_label.text.replace("\n", " "), longest, "the longest words")
	var whole: Rect2 = card.get_global_rect()
	assert_eq(whole.size.x, card.custom_minimum_size.x, "the card no wider")
	var inked: float = 0.0
	for part: String in card.trip_label.text.split("\n"):
		inked = maxf(inked, UiText.width(part) - UiText.SPACING)
	assert_lte(
		card.trip_label.get_global_rect().position.x + inked,
		card.trip_button.get_global_rect().position.x,
		"the words clear of the button"
	)
	assert_true(whole.encloses(card.trip_button.get_global_rect()), "the button on the card")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_hero_back() -> void:
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.HEROES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var hero: Hero = sim.party.bench[0]
	_trip(sim, hero.id, 0.0, 60, true)
	_frame(main, 0)
	await _frames()
	var card: RosterCard = _card(shop.heroes, hero.id)
	var back: Label = null
	for label: Label in card.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == "Back with 60 clay":
			back = label
	assert_not_null(back, "Back with 60 clay")
	if back != null:
		assert_eq(
			back.get_theme_color(&"font_color"),
			UiColours.colour(ClassTint.of(hero)),
			"in the class's colour"
		)
	assert_false(card.level_label.is_visible_in_tree(), "no Level N")
	assert_false(card.swap_button.is_visible_in_tree(), "no swap")
	assert_eq(card.trip_button.text, RosterCard.COLLECT, "Collect")
	assert_true(card.trip_button.offers, "offering")
	var clay: int = sim.party.resource(&"clay")
	card.trip_button.pressed.emit()
	_frame(main, 1)
	assert_eq(sim.party.resource(&"clay"), clay + 60, "the clay the party's")
	_frame(main, 0)
	await _frames()
	card = _card(shop.heroes, hero.id)
	assert_true(card.level_label.is_visible_in_tree(), "Level N again")
	assert_eq(card.level_label.text, "Level %d" % LEVEL, "its level")
	assert_true(card.swap_button.is_visible_in_tree(), "a swap again")
	assert_eq(card.trip_button.text, RosterCard.GATHER, "and Gather")
	assert_false(card.trip_button.offers, "not offering")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_pennant() -> void:
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.UPGRADES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var hero: Hero = sim.party.bench[0]
	assert_not_null(scene.figures[0], "setup: the ranger at its seat")
	var bard: CharacterSprite = scene.figures[1]
	_trip(sim, hero.id, LEFT_SECONDS, 60)
	_frame(main, 0)
	await _frames()
	await _frames()
	assert_eq(scene.seated[0], hero.id, "the seat still the ranger's")
	assert_null(scene.figures[0], "no figure at the seat")
	assert_not_null(scene.figures[1], "the bard still there")
	assert_true(is_same(scene.figures[1], bard), "the bard's figure kept, not made again")
	assert_eq(scene.pennants.size(), CampScene.SEATS, "a place a seat")
	assert_null(scene.pennants[1], "no pennant at the bard's")
	var pennant: CampMark = scene.pennants[0] as CampMark
	assert_not_null(pennant, "a pennant at the ranger's seat")
	if pennant == null:
		main.free()
		return
	assert_true(pennant.is_visible_in_tree(), "it shows")
	var feet: Vector2 = scene.place_of(&"seat_0")
	assert_eq(pennant.position.x + pennant.size.x / 2.0, feet.x, "standing at the seat")
	assert_eq(pennant.position.y + pennant.size.y, feet.y, "on the ground")
	assert_eq(fmod(pennant.position.x, CampScene.SCALE), 0.0, "on the grid")
	assert_gt(pennant.drawn.size(), 1, "a pole and a flag drawn")
	assert_has(pennant.drawn_colours, UiColours.colour(ClassTint.of(hero)), "the class's colour")
	for rect: Rect2 in pennant.drawn:
		assert_eq(fmod(rect.size.x, CampScene.SCALE), 0.0, "%s on the grid" % rect)
	assert_null(scene.sacks[0], "no sack while out")
	assert_eq(scene.names[0].text, "", "no time under it")
	var tip: Array[String] = _seat_tip(shop, scene.figure_boxes[0])
	assert_eq(tip[0], "Ranger, level %d" % LEVEL, "the tip's class and level")
	assert_eq(tip[1], "Gathering in the Claypits. Back in 1 h 13 min.", "where and how long")
	_click(main, scene.figure_boxes[0])
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "a click shows the Heroes tab")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_sack() -> void:
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.UPGRADES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var hero: Hero = sim.party.bench[0]
	_trip(sim, hero.id, 0.0, 60, true)
	_frame(main, 0)
	await _frames()
	await _frames()
	assert_not_null(scene.figures[0], "the figure back at its seat")
	if scene.figures[0] != null:
		assert_eq(scene.figures[0].position, scene.place_of(&"seat_0"), "at the seat")
	assert_null(scene.pennants[0], "no pennant")
	var sack: CampMark = scene.sacks[0] as CampMark
	assert_not_null(sack, "a sack at its feet")
	assert_null(scene.sacks[1], "none at the bard's")
	if sack != null:
		assert_true(sack.is_visible_in_tree(), "it shows")
		assert_gt(sack.drawn.size(), 0, "drawn")
		var feet: Vector2 = scene.place_of(&"seat_0")
		assert_eq(sack.position.y + sack.size.y, feet.y, "on the ground")
		assert_lt(absf(sack.position.x + sack.size.x / 2.0 - feet.x), 24.0, "at its feet")
	assert_eq(scene.names[0].text, "60 clay", "the haul under it")
	assert_eq(
		scene.names[0].get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD), "in gold"
	)
	var tip: Array[String] = _seat_tip(shop, scene.figure_boxes[0])
	assert_eq(tip[0], "Ranger, level %d" % LEVEL, "the tip's class and level")
	assert_true(tip[1].ends_with("Back with 60 clay."), "the tip ends with the haul: %s" % tip[1])
	_click(main, scene.figure_boxes[0])
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "a click shows the Heroes tab")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_time_reads() -> void:
	assert_eq(UiFormat.duration(4320.0, true), "1 h 12 min", "an hour and twelve minutes")
	assert_eq(UiFormat.duration(300.0, true), "5 min", "five minutes")
	assert_eq(UiFormat.duration(59.0, true), "1 min", "under one")
	var main: Main = await _camp_on([&"ranger", &"bard"], ShopWindow.Page.HEROES)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var ranger: int = sim.party.bench[0].id
	# 45 s from the next whole minute: 30 s reword nothing.
	_trip(sim, ranger, LEFT_SECONDS, 60)
	_frame(main, 0)
	var box: Control = shop.campsite.figure_boxes[0]
	var tip: String = "Gathering in the Claypits. Back in %s."
	assert_eq(shop.tip.text_for(box), tip % "1 h 13 min", "setup: the pennant's tip")
	var before: int = WindowText.changes
	_trip_on(main, ranger, LEFT_SECONDS, 30)
	assert_eq(WindowText.changes, before, "30 real seconds of a trip reword no label")
	assert_eq(shop.tip.text_for(box), tip % "1 h 13 min", "still 1 h 13 min")
	# Past the minute, the card and the pennant's tip reword.
	_trip_on(main, ranger, LEFT_SECONDS - 30, 30)
	assert_gt(WindowText.changes, before, "the minute's change reworded")
	assert_eq(shop.tip.text_for(box), tip % "1 h 12 min", "the pennant a minute on")
	assert_has(
		_shown_words(_card(shop.heroes, ranger)),
		"Gathering clay in the Claypits,\nback in 1 h 12 min",
		"the card a minute on"
	)
	# Closed: nothing worded, though the trip runs on.
	shop.close()
	_frame(main, 0)
	before = WindowText.changes
	_run_seconds(main, 90)
	assert_eq(WindowText.changes, before, "nothing worded with the Camp closed")
	main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_it_follows() -> void:
	var saved := Simulation.new(7)
	_benched(saved, [&"ranger", &"bard", &"tinker"])
	var out: int = saved.party.bench[0].id
	var back: int = saved.party.bench[1].id
	_trip(saved, out, LEFT_SECONDS, 60)
	_trip(saved, back, 0.0, 60, true)
	var main: Main = _main_of(saved)
	var sim: Simulation = main.simulation
	# A save gives the bench ids after the four going down: each trip follows its hero.
	out = sim.party.bench[0].id
	back = sim.party.bench[1].id
	assert_eq(sim.gathering.state_of(out), Gathering.State.OUT, "setup: loaded out")
	assert_eq(sim.gathering.state_of(back), Gathering.State.BACK, "setup: loaded back")
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	assert_eq(_card(shop.heroes, out).trip_button.text, RosterCard.CALL_HOME, "the out card")
	assert_eq(_card(shop.heroes, back).trip_button.text, RosterCard.COLLECT, "the back card")
	assert_not_null(scene.pennants[0], "a pennant for the one out")
	assert_not_null(scene.sacks[1], "a sack for the one back")
	assert_eq(scene.names[1].text, "60 clay", "its haul")
	# A trip ended by the simulation shows at once, on both.
	sim.gathering.restore(out, CLAYPITS, SHORT, 1, 60, false)
	_frame(main, 1)
	assert_eq(sim.gathering.state_of(out), Gathering.State.BACK, "setup: back by the clock")
	assert_eq(_card(shop.heroes, out).trip_button.text, RosterCard.COLLECT, "its card")
	assert_null(scene.pennants[0], "its pennant gone")
	assert_not_null(scene.sacks[0], "a sack")
	# A button pressed twice in a tick asks once.
	var card: RosterCard = _card(shop.heroes, back)
	card.trip_button.pressed.emit()
	card.trip_button.pressed.emit()
	assert_eq(_asked(sim), 1, "Collect twice asks once")
	_frame(main, 1)
	assert_eq(sim.gathering.state_of(back), Gathering.State.NONE, "collected")
	sim.gathering.restore(back, CLAYPITS, SHORT, GamePace.ticks_in(LEFT_SECONDS), 60, false)
	_frame(main, 0)
	card = _card(shop.heroes, back)
	card.trip_button.pressed.emit()
	card.trip_button.pressed.emit()
	assert_eq(_asked(sim), 1, "Call home twice asks once")
	_frame(main, 1)
	# Collected by other means: both show an ordinary benched hero.
	sim.gathering.collect(out)
	_frame(main, 1)
	assert_eq(_card(shop.heroes, out).trip_button.text, RosterCard.GATHER, "an ordinary card")
	assert_not_null(scene.figures[0], "a figure again")
	assert_null(scene.sacks[0], "no sack")
	assert_eq(scene.names[0].text, "Ranger", "its name again")
	main.free()
