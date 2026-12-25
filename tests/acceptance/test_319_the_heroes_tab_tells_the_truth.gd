extends CampFixture
## Acceptance tests for specs/319-the-heroes-tab-tells-the-truth/spec.md, one per requirement.
##
## Each runs the main scene with its processing off and heroes on the bench, the Camp open on its
## Heroes tab, and plays it by hand a frame at a time, the moment with the HUD.

const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const CLASSES: Array[StringName] = [&"ranger", &"bard"]
const HAUL: int = 18


func before_each() -> void:
	super()
	_frame_parts = [&"hud", &"moment"]


## The main scene, a hero of each of [param classes] on its bench, the Heroes tab open and drawn.
func _heroes_open(classes: Array[StringName] = CLASSES) -> Main:
	var main: Main = _main(ROOM_LARGE)
	main.ui.set_process(false)
	main.ui.tip.set_process(false)
	main.simulation.party.artifacts.append_array(classes)
	main.simulation.expedition.travel.open[CLAYPITS] = true
	_bench_classes(main.simulation, classes)
	await _camp_on(main, ShopWindow.Page.HEROES)
	return main


## Hero [param id] of [param sim] back from the Claypits with [constant HAUL] clay and
## [param find], worth [param amount].
static func _bring_back(sim: Simulation, id: int, find: StringName = &"", amount: int = 0) -> void:
	sim.gathering.restore(id, CLAYPITS, SHORT, 0, HAUL, true, find, amount)


## Every one of [param cards] is swollen now, and at rest with its burst over once the moment has
## run its time; no container is left listened to.
func _check_play_whole(main: Main, cards: Array[RosterCard], what: String) -> void:
	var moment: UiMoment = main.ui.moment
	for card: RosterCard in cards:
		assert_true(moment.is_flashing(card), "%s: %s flashes" % [what, card.name])
		assert_gt(moment.swell(card), 1.0, "%s: %s swells" % [what, card.name])
	# A container that sorts puts the transforms back: every card's swell is set again.
	await _frames()
	for card: RosterCard in cards:
		var set_before: int = moment.swells_set
		(card.get_parent() as Container).sort_children.emit()
		var beside: int = 0
		for other: RosterCard in cards:
			beside += 1 if other.get_parent() == card.get_parent() else 0
		assert_eq(moment.swells_set - set_before, beside, "%s: set again on a sort" % what)
	moment.advance(UiMoment.BURST_SECONDS / 2.0)
	for card: RosterCard in cards:
		assert_true(moment.is_bursting(card), "%s: %s plays on" % [what, card.name])
	moment.advance(UiMoment.BURST_SECONDS)
	for card: RosterCard in cards:
		assert_false(moment.is_bursting(card), "%s: %s is over" % [what, card.name])
		assert_eq(moment.swell(card), 1.0, "%s: %s is at rest" % [what, card.name])
		for heard: Dictionary in (card.get_parent() as Container).sort_children.get_connections():
			var by: Callable = heard["callable"]
			assert_ne(by.get_object(), moment, "%s: nothing left connected" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_two_cards_can_swell_at_once() -> void:
	var main: Main = await _heroes_open()
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	for hero: Hero in sim.party.bench:
		_bring_back(sim, hero.id, &"purse", 240)
	_frame(main, 0)
	assert_true(tab.trips.go(), "setup: Collect all asks")
	_frame(main)
	assert_eq(tab.bench_cards.size(), 2, "setup: two at camp")
	await _check_play_whole(main, tab.bench_cards, "two finds")
	# Two swaps made at one rest.
	sim.roster.swap(sim.party.bench[0].id, sim.party.heroes[0].id)
	sim.roster.swap(sim.party.bench[1].id, sim.party.heroes[1].id)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	_frame(main)
	assert_eq(sim.roster.waiting().size(), 0, "setup: both swaps made")
	var swapped: Array[RosterCard] = tab.bench_cards.duplicate()
	for card: RosterCard in tab.field_cards:
		if CLASSES.has(card.class_id):
			swapped.append(card)
	assert_eq(swapped.size(), 4, "setup: two cards came and two went")
	await _check_play_whole(main, swapped, "two swaps")
	# One that began first ends first: the other is still kept swollen through a sort.
	var moment: UiMoment = main.ui.moment
	moment.burst(tab.bench_cards[0])
	moment.advance(UiMoment.BURST_SECONDS - STEP)
	moment.burst(tab.bench_cards[1])
	moment.advance(2.0 * STEP)
	assert_false(moment.is_bursting(tab.bench_cards[0]), "the first is over")
	var set_before: int = moment.swells_set
	(tab.bench_cards[1].get_parent() as Container).sort_children.emit()
	assert_eq(moment.swells_set, set_before + 1, "the second is set again on a sort")
	assert_push_error_count(0)
	assert_engine_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_scene_and_the_card_say_the_same_haul() -> void:
	var main: Main = await _heroes_open([&"bard"])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var id: int = sim.party.bench[0].id
	var clay: StringName = Content.area(CLAYPITS).resource
	var finds: Dictionary[StringName, int] = {&"": 0, &"windfall": 9}
	for find: StringName in finds:
		var what: String = "with a windfall" if find == &"windfall" else "with no find"
		_bring_back(sim, id, find, finds[find])
		for i: int in 2:
			_frame(main, 0)
			await _frames()
		var haul: String = "%d clay" % (HAUL + finds[find])
		var said: String = bench_card(shop.heroes, id).trip_label.text.replace("\n", " ")
		assert_true(said.begins_with("Back with %s" % haul), "%s, the card: %s" % [what, said])
		assert_eq(shop.campsite.names[0].text, haul, "%s: under the hero" % what)
		assert_string_contains(
			shop.tip.text_for(shop.campsite.figure_boxes[0]), said, "%s: the hero's tip" % what
		)
		var held: int = sim.party.resource(clay)
		sim.gathering.collect(id)
		_frame(main)
		var paid: int = sim.party.resource(clay) - held
		assert_eq("%d clay" % paid, haul, "%s: what collecting pays" % what)


# --- R3 ------------------------------------------------------------------------


## The swap button of each of [param cards] is off, and pointing at it says [param why].
func _check_off(main: Main, cards: Array[RosterCard], why: String, what: String) -> void:
	for card: RosterCard in cards:
		if not card.swap_button.is_visible_in_tree():
			continue
		assert_true(card.swap_button.disabled, "%s: %s is off" % [what, card.name])
		assert_eq(_camp_tip(main, card.swap_button)[1], why, "%s: its tip" % what)


func test_r3_a_swap_is_offered_only_where_it_can_happen() -> void:
	var main: Main = await _heroes_open([&"ranger"])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	var ranger: int = sim.party.bench[0].id
	var first: RosterCard = tab.field_cards[0]
	assert_false(first.swap_button.disabled, "one free at camp: Swap out is on")
	assert_eq(
		_camp_tip(main, first.swap_button)[1],
		RosterCard.tip_text(sim.party.hero(first.hero_id)),
		"on, its tip is the card's"
	)
	first.swap_button.pressed.emit()
	assert_eq(tab.bench_cards[0].swap_button.text, RosterCard.CHOOSE, "and leaves one to choose")
	assert_false(tab.bench_cards[0].swap_button.disabled, "that can be pressed")
	_check_off(main, tab.field_cards.slice(1), RosterTab.CHOOSING_FIRST, "choosing")
	# The hero sent away from elsewhere while it was the only one to choose: the choice goes.
	sim.gathering.send(ranger, CLAYPITS, SHORT)
	_frame(main)
	assert_eq(tab.chosen(), -1, "no one left to choose: the choice is dropped")
	_check_off(main, tab.field_cards, RosterTab.BENCH_BUSY, "on a trip")
	_bring_back(sim, ranger)
	_frame(main, 0)
	_check_off(main, tab.field_cards, RosterTab.BENCH_BACK, "back with a haul")
	sim.gathering.collect(ranger)
	_frame(main)
	assert_false(first.swap_button.disabled, "collected: on again")
	# The one at camp already waits to swap.
	sim.roster.swap(ranger, first.hero_id)
	_frame(main, 0)
	assert_false(first.swap_button.is_visible_in_tree(), "setup: the swap waits")
	_check_off(main, tab.field_cards, RosterTab.BENCH_BUSY, "the one at camp waiting")
	var lit: int = 0
	for card: RosterCard in tab.field_cards:
		lit += 1 if card.swap_button.is_visible_in_tree() else 0
	assert_eq(lit, 3, "the other three still show their button")
	main.free()
	await _check_all_going_down_wait()
	var alone: Main = await _heroes_open([])
	_check_off(alone, alone.hud.shop.heroes.field_cards, RosterTab.BENCH_EMPTY, "no one at camp")


## All four going down wait to swap: a fifth hero at camp has no one to replace.
func _check_all_going_down_wait() -> void:
	var five: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor", &"knight"]
	var main: Main = await _heroes_open(five)
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	for i: int in 3:
		sim.roster.swap(sim.party.bench[i].id, sim.party.heroes[i].id)
	_frame(main, 0)
	var free: RosterCard = tab.bench_cards[4]
	assert_false(free.swap_button.disabled, "one going down is free: Swap in is on")
	free.swap_button.pressed.emit()
	assert_false(tab.field_cards[3].swap_button.disabled, "and leaves one to choose")
	assert_eq(tab.field_cards[3].swap_button.text, RosterCard.CHOOSE, "that says so")
	tab.drop_choice()
	sim.roster.swap(sim.party.bench[3].id, sim.party.heroes[3].id)
	_frame(main, 0)
	assert_true(free.swap_button.is_visible_in_tree(), "setup: the fifth still shows its button")
	_check_off(main, [free], RosterTab.FIELD_WAITS, "all four waiting")
	main.free()
