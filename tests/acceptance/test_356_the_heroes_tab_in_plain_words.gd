extends CampFixture
## Acceptance tests for specs/356-the-heroes-tab-in-plain-words/spec.md, one per requirement. R2 and
## R3, whom a swap is with and what the headings promise, ended with the rows of spec 390; R6 is the
## older suites', 254, 267, 284, 319, 338 and 346 among them.

const BENCH: Array[StringName] = [&"tinker", &"mage", &"witch_doctor"]
const TINKER: StringName = &"tinker"
const CLAYPITS: StringName = &"claypits"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]

# --- Helpers -------------------------------------------------------------------


## Where each of [param shop]'s tabs stands.
static func _tab_places(shop: ShopWindow) -> Array[Rect2]:
	var places: Array[Rect2] = []
	for tab: UiButton in shop.tab_buttons:
		places.append(tab.get_global_rect())
	return places


# --- R1 ------------------------------------------------------------------------


func test_r1_the_card_says_gather() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, BENCH)
	var tab: RosterTab = main.hud.shop.heroes
	for card: RosterCard in tab.bench_cards:
		assert_true(card.trip_button.is_visible_in_tree(), "%s: its button" % card.class_id)
		assert_eq(card.trip_button.text, "Gather", "%s: what it does" % card.class_id)
	_click(main, tab.bench_cards[0].trip_button)
	await _play_still(main)
	assert_true(tab.trip_panel.is_visible_in_tree(), "it opens the trips")
	assert_eq(tab.bench_cards[0].trip_button.text, "Cancel", "and then closes them")
	assert_gt(tab.trip_panel.send_buttons.size(), 0, "setup: the panel's rows")
	for button: UiButton in tab.trip_panel.send_buttons:
		assert_eq(button.text, "Send", "a row sends")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_no_button_that_does_nothing() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, BENCH)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var button: UiButton = shop.tabs.round_button.button
		open_board(sim)
		sim.expedition.travel.open[CLAYPITS] = true
		await _play_still(main)
		assert_false(button.is_visible_in_tree(), "%s: nothing to collect, no one to send" % room)
		var places: Array[Rect2] = _tab_places(shop)
		var hero: int = give_trip(sim, BENCH[0])
		await _play_still(main)
		assert_true(button.is_visible_in_tree(), "%s: a haul waits" % room)
		assert_eq(button.text, "Collect all")
		assert_false(button.disabled, "it can be pressed")
		assert_eq(_tab_places(shop), places, "%s: the tabs stay as it comes" % room)
		_click(main, button)
		_frame(main, 1)
		await _play_still(main)
		assert_true(button.is_visible_in_tree(), "%s: the hero can go again" % room)
		assert_eq(button.text, "Send again")
		assert_false(button.disabled, "it can be pressed")
		_click(main, button)
		_frame(main, 1)
		await _play_still(main)
		assert_eq(sim.gathering.state_of(hero), Gathering.State.OUT, "setup: sent")
		assert_false(button.is_visible_in_tree(), "%s: nothing left to do" % room)
		assert_eq(_tab_places(shop), places, "%s: the tabs stay as it goes" % room)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_missing_gold_is_bright() -> void:
	var bone: Color = UiColours.colour(UiColours.BONE)
	var faint: Color = UiColours.colour(UiColours.FAINT)
	var main: Main = await _heroes_on(ROOM_SMALL, [], [TINKER])
	var sim: Simulation = main.simulation
	var def: HeroClassDef = Content.hero_class(TINKER)
	var price: PriceButton = main.hud.shop.heroes.recruit_cards[0].recruit_button
	sim.party.gold = floori(def.recruit_gold / 2.0)
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	await _play_still(main)
	assert_eq(price.gold_ink_drawn, bone, "gold alone short: bright")
	assert_eq(price.coin_tint_drawn, Color.WHITE, "its coin whole")
	assert_gt(price.saved, 0, "the bar of what is saved stays")
	assert_eq(price.inks_drawn[0], faint, "the resource held is quiet")
	sim.party.set_resource(def.recruit_resource, 0)
	await _play_still(main)
	assert_eq(price.gold_ink_drawn, bone, "both short: bright")
	assert_eq(price.inks_drawn[0], bone, "both")
	assert_eq(price.saved, -1, "and no bar")
	sim.party.gold = def.recruit_gold
	await _play_still(main)
	assert_eq(price.gold_ink_drawn, faint, "the gold held on a button that is off: quiet")
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	await _play_still(main)
	assert_true(price.offers, "setup: it can be paid")
	assert_false(price.gold_lacking, "nothing lacks")
	assert_eq(price.gold_ink_drawn, price.text_drawn, "the button's own colour")
	assert_eq(price.saved, -1, "and no bar")
	main.free()
