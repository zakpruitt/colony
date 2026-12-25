extends CampFixture
## Acceptance tests for specs/356-the-heroes-tab-in-plain-words/spec.md, one per requirement. R6 is
## the older suites', 254, 267, 284, 319, 338 and 346 among them.

const BENCH: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
const RANGER: StringName = &"ranger"
const TINKER: StringName = &"tinker"
const CLAYPITS: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]

# --- Helpers -------------------------------------------------------------------


## The Heroes tab in [param room] with [param benched] at Camp and [param waiting] found.
func _heroes_on(
	room: Vector2i, benched: Array[StringName], waiting: Array[StringName] = []
) -> Main:
	var main: Main = _main(room)
	_bench_classes(main.simulation, benched)
	main.simulation.party.artifacts.append_array(benched + waiting)
	await _camp_on(main, ShopWindow.Page.HEROES)
	return main


static func _named_on_its_card(hero: Hero) -> String:
	return Content.hero_class(hero.class_id).display_name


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


# --- R2 ------------------------------------------------------------------------


func test_r2_a_waiting_swap_names_who_and_when() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, BENCH)
		var sim: Simulation = main.simulation
		var tab: RosterTab = main.hud.shop.heroes
		var tall: float = tab.field_cards[0].size.y
		var wide: float = tab.field_cards[0].size.x
		# Each of the four at Camp for one going down: every class is named on a card.
		var others: Dictionary[int, String] = {}
		for i: int in BENCH.size():
			var coming: Hero = sim.party.bench[i]
			var leaving: Hero = sim.party.heroes[i]
			sim.roster.swap(coming.id, leaving.id)
			others[coming.id] = _named_on_its_card(leaving)
			others[leaving.id] = _named_on_its_card(coming)
		assert_eq(others.size(), Content.hero_class_ids().size(), "setup: every class")
		await _play_still(main)
		for card: RosterCard in tab.field_cards + tab.bench_cards:
			var what: String = "%s, %s" % [room, card.class_id]
			var says: String = "Swaps with the %s after the next fight" % others[card.hero_id]
			var mark: Label = card.mark_label
			assert_true(mark.is_visible_in_tree(), "%s: marked" % what)
			assert_eq(mark.text, says, what)
			assert_gte(mark.size.x, float(UiText.width(says)), "%s: whole" % what)
			var inside: Rect2 = card.get_global_rect()
			assert_true(inside.encloses(mark.get_global_rect()), "%s: on its card" % what)
			assert_eq(card.size, Vector2(wide, tall), "%s: the card as large" % what)
		main.free()


func test_r2_only_the_two_who_swap_are_marked() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, BENCH)
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	# The second of the bench for the third of the four, from the cards themselves.
	_click(main, tab.bench_cards[1].swap_button)
	_click(main, tab.field_cards[2].swap_button)
	await _play_still(main)
	assert_eq(sim.roster.waiting().size(), 1, "setup: one swap waits")
	for card: RosterCard in tab.field_cards + tab.bench_cards:
		var says: String = ""
		if card == tab.bench_cards[1]:
			says = (
				"Swaps with the %s after the next fight" % _named_on_its_card(sim.party.heroes[2])
			)
		elif card == tab.field_cards[2]:
			says = "Swaps with the Bard after the next fight"
		assert_eq(card.mark_label.text, says, "%s" % card.class_id)
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_heading_promises_only_what_is_there() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, [], [RANGER, TINKER])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	var def: HeroClassDef = Content.hero_class(RANGER)
	assert_true(tab.waiting_heading.is_visible_in_tree(), "two are found")
	assert_eq(tab.waiting_heading.text, "Found", "and that is all it says")
	assert_true(tab.empty_line.is_visible_in_tree(), "setup: no one at Camp")
	assert_eq(tab.empty_line.text, "No one at Camp.", "neither can be paid for")
	sim.party.gold = def.recruit_gold
	await _play_still(main)
	assert_eq(tab.empty_line.text, "No one at Camp.", "nor with the gold alone")
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	await _play_still(main)
	assert_eq(tab.empty_line.text, "No one at Camp. Recruit above.", "one can")
	sim.party.gold -= 1
	await _play_still(main)
	assert_eq(tab.empty_line.text, "No one at Camp.", "the gold spent: not now")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_no_button_that_does_nothing() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, BENCH)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var button: UiButton = shop.tabs.round_button.button
		sim.requests.open_board()
		sim.expedition.travel.open[CLAYPITS] = true
		await _play_still(main)
		assert_false(button.is_visible_in_tree(), "%s: nothing to collect, no one to send" % room)
		var places: Array[Rect2] = _tab_places(shop)
		sim.gathering.restore(10, CLAYPITS, TRIP, 0, 60, true)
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
		assert_eq(sim.gathering.state_of(10), Gathering.State.OUT, "setup: sent")
		assert_false(button.is_visible_in_tree(), "%s: nothing left to do" % room)
		assert_eq(_tab_places(shop), places, "%s: the tabs stay as it goes" % room)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_missing_gold_is_bright() -> void:
	var bone: Color = UiColours.colour(UiColours.BONE)
	var faint: Color = UiColours.colour(UiColours.FAINT)
	var main: Main = await _heroes_on(ROOM_SMALL, [], [RANGER])
	var sim: Simulation = main.simulation
	var def: HeroClassDef = Content.hero_class(RANGER)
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
