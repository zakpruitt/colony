extends CampFixture
## Acceptance tests for specs/319-the-heroes-tab-tells-the-truth/spec.md, one per requirement but
## R3, why a swap is off, which ended with the rows of spec 390: a swap shows only where it can be.
##
## Each runs the main scene with its processing off and heroes on the bench, the Camp open on its
## Heroes tab, and plays it by hand a frame at a time, the moment with the HUD.

const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const CLASSES: Array[StringName] = [&"tinker", &"mage"]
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
## run its time.
func _check_play_whole(main: Main, cards: Array[RosterCard], what: String) -> void:
	var moment: UiMoment = main.ui.moment
	for card: RosterCard in cards:
		assert_true(moment.is_flashing(card), "%s: %s flashes" % [what, card.name])
		assert_gt(moment.swell(card), 1.0, "%s: %s swells" % [what, card.name])
	await _frames()
	moment.advance(UiMoment.BURST_SECONDS / 2.0)
	for card: RosterCard in cards:
		assert_true(moment.is_bursting(card), "%s: %s plays on" % [what, card.name])
	moment.advance(UiMoment.BURST_SECONDS)
	for card: RosterCard in cards:
		assert_false(moment.is_bursting(card), "%s: %s is over" % [what, card.name])
		assert_eq(moment.swell(card), 1.0, "%s: %s is at rest" % [what, card.name])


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
	for hero: Hero in sim.party.bench:
		sim.roster.swap(hero.id)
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
	assert_push_error_count(0)
	assert_engine_error_count(0)


## A container that sorts puts the transforms of what it holds back: the swell of each that bursts
## in it is set again, and it is left alone once none does.
func test_r1_two_in_one_container_stay_swollen_through_a_sort() -> void:
	var main: Main = await _heroes_open()
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	var column := shop.rows[0].get_parent() as Container
	var held: Array[ShopRow] = shop.rows.filter(
		func(row: ShopRow) -> bool: return row.get_parent() == column
	)
	assert_gt(held.size(), 1, "setup: two rows in one container")
	var moment: UiMoment = main.ui.moment
	moment.burst(held[0])
	moment.burst(held[1])
	moment.advance(UiMoment.POP_PEAK_SECONDS)
	var set_before: int = moment.swells_set
	column.sort_children.emit()
	assert_eq(moment.swells_set, set_before + 2, "both are set again on a sort")
	moment.advance(UiMoment.BURST_SECONDS + STEP)
	# One that began first ends first: the other is still kept swollen through a sort.
	moment.burst(held[0])
	moment.advance(UiMoment.BURST_SECONDS - STEP)
	moment.burst(held[1])
	moment.advance(2.0 * STEP)
	assert_false(moment.is_bursting(held[0]), "the first is over")
	set_before = moment.swells_set
	column.sort_children.emit()
	assert_eq(moment.swells_set, set_before + 1, "the second is set again on a sort")
	moment.advance(UiMoment.BURST_SECONDS)
	for heard: Dictionary in column.sort_children.get_connections():
		var by: Callable = heard["callable"]
		assert_ne(by.get_object(), moment, "nothing left connected")
	assert_push_error_count(0)
	assert_engine_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_scene_and_the_card_say_the_same_haul() -> void:
	var main: Main = await _heroes_open([&"mage"])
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
		var said: String = bench_card(shop.heroes, id).trip_label.text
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
