extends CampFixture
## Acceptance tests for specs/369-the-heroes-tab-leads-to-who-can-join/spec.md, one per
## requirement. R6 is the older suites', 114, 212, 319, 338, 346 and 356 among them.

const BARD: StringName = &"bard"
const TINKER: StringName = &"tinker"
const WITCH_DOCTOR: StringName = &"witch_doctor"
## Benched beside the Mage going down, to fill the bench: no class is found of it.
const SECOND_MAGE: StringName = &"mage"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const WIKI: String = "res://docs/wiki/heroes.html"

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room] with [param benched] at Camp and [param waiting] found, the
## Camp still shut.
func _colony_in(
	room: Vector2i, benched: Array[StringName], waiting: Array[StringName] = []
) -> Main:
	var main: Main = _main(room)
	_bench_classes(main.simulation, benched)
	main.simulation.party.artifacts.append_array(benched + waiting)
	return main


## Gives [param sim]'s party what [param class_id] asks for, and nothing of another's resource.
static func _can_pay(sim: Simulation, class_id: StringName) -> void:
	var def: HeroClassDef = Content.hero_class(class_id)
	sim.party.gold = maxi(sim.party.gold, def.recruit_gold)
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)


## [param main]'s Heroes tab left for the Upgrades and shown again.
func _show_again(main: Main) -> void:
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	await _play_still(main)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	await _play_still(main)


## The classes under Found, top to bottom as they stand on the screen.
static func _found_down(tab: RosterTab) -> Array[StringName]:
	var cards: Array[RosterCard] = tab.recruit_cards.duplicate()
	cards.sort_custom(
		func(a: RosterCard, b: RosterCard) -> bool:
			return a.get_global_rect().position.y < b.get_global_rect().position.y
	)
	var ids: Array[StringName] = []
	for card: RosterCard in cards:
		ids.append(card.class_id)
	return ids


static func _found_card(tab: RosterTab, class_id: StringName) -> RosterCard:
	for card: RosterCard in tab.recruit_cards:
		if card.class_id == class_id:
			return card
	return null


## The Found card of [param class_id] is whole inside the page of [param main]'s Heroes tab.
func _in_view(main: Main, class_id: StringName, what: String) -> void:
	var shop: ShopWindow = main.hud.shop
	var card: RosterCard = _found_card(shop.heroes, class_id)
	assert_true(card.is_visible_in_tree(), "%s: shows" % what)
	assert_gt(card.size.y, 30.0, "%s: setup: laid out" % what)
	var page: Rect2 = shop.heroes_scroll.get_global_rect()
	var at: Rect2 = card.get_global_rect()
	assert_true(page.encloses(at), "%s: %s whole in %s" % [what, at, page])


## The gold tag on [param card], or null while it wears none.
static func _tag_on(card: RosterCard) -> UiBadge:
	for node: Node in card.find_children("*", "", true, false):
		var tag: UiBadge = node as UiBadge
		if tag != null and tag.is_visible_in_tree():
			return tag
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_who_can_join_comes_first() -> void:
	var main: Main = _colony_in(ROOM_LARGE, [], [WITCH_DOCTOR, BARD, TINKER])
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var tab: RosterTab = shop.heroes
	var usual: Array[StringName] = [BARD, TINKER, WITCH_DOCTOR]
	assert_eq(_found_down(tab), usual, "none can be paid for: the classes' order")
	_can_pay(sim, TINKER)
	await _show_again(main)
	assert_true(sim.roster.can_recruit(TINKER), "setup: the Tinker can")
	assert_eq(RosterTab.recruitable(sim), 1, "setup: and no other")
	var one: Array[StringName] = [TINKER, BARD, WITCH_DOCTOR]
	assert_eq(_found_down(tab), one, "the Tinker first, the rest as they were")
	_can_pay(sim, WITCH_DOCTOR)
	await _show_again(main)
	var two: Array[StringName] = [TINKER, WITCH_DOCTOR, BARD]
	assert_eq(_found_down(tab), two, "two can: each group in the classes' order")
	# The price on the first card is its own.
	_click(main, tab.recruit_cards[0].recruit_button)
	_frame(main)
	assert_eq(sim.party.bench.size(), 1, "a press recruits")
	assert_eq(sim.party.bench[0].class_id, TINKER, "the one it stands on")
	sim.party.gold = 0
	await _show_again(main)
	var left: Array[StringName] = [BARD, WITCH_DOCTOR]
	assert_eq(_found_down(tab), left, "the gold spent: the classes' order again")
	main.free()


func test_r1_the_order_holds_while_the_tab_shows() -> void:
	var main: Main = _colony_in(ROOM_LARGE, [], [BARD, TINKER])
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	_can_pay(sim, TINKER)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var tab: RosterTab = shop.heroes
	var held: Array[StringName] = [TINKER, BARD]
	assert_eq(_found_down(tab), held, "setup: the Tinker leads")
	var price: PriceButton = _found_card(tab, TINKER).recruit_button
	var at: Rect2 = price.get_global_rect()
	_can_pay(sim, BARD)
	await _play_still(main)
	assert_true(_found_card(tab, BARD).recruit_button.offers, "the Bard's own button follows")
	assert_eq(_found_down(tab), held, "and no card moves")
	assert_eq(price.get_global_rect(), at, "the Tinker's price stays under the pointer")
	# One found while the tab shows comes last, though it can join and the Bard no longer can.
	sim.party.artifacts.append(WITCH_DOCTOR)
	_can_pay(sim, WITCH_DOCTOR)
	sim.party.set_resource(Content.hero_class(BARD).recruit_resource, 0)
	await _play_still(main)
	var grown: Array[StringName] = [TINKER, BARD, WITCH_DOCTOR]
	assert_eq(_found_down(tab), grown, "one more found: under the rest")
	# The Camp shut and opened again on the tab takes the order anew.
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0, 1.0)
	await _play_still(main)
	assert_false(tab.is_visible_in_tree(), "setup: out of sight")
	main.ui.windows.open_window(ShopWindow.ID)
	await _play_still(main)
	var next: Array[StringName] = [TINKER, WITCH_DOCTOR, BARD]
	assert_eq(_found_down(tab), next, "shown again: all who can join lead")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_with_nobody_at_camp_found_stands_above() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _colony_in(room, [], [TINKER, BARD])
		_can_pay(main.simulation, BARD)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
		var tab: RosterTab = shop.heroes
		_in_view(main, BARD, "%s, nobody at Camp" % room)
		assert_eq(shop.heroes_scroll.scroll_vertical, 0, "%s: nothing scrolled" % room)
		var found: Rect2 = tab.waiting_heading.get_global_rect()
		var camp: Rect2 = tab.bench_heading.get_global_rect()
		var last: Rect2 = tab.recruit_cards[-1].get_global_rect()
		assert_gt(found.position.y, tab.field_cards[-1].get_global_rect().end.y, "under the four")
		assert_gt(camp.position.y, last.end.y, "%s: At Camp under Found" % room)
		assert_eq(tab.empty_line.text, "No one at Camp. Recruit above.", "and says where")
		# One joins: the sections keep their places until the tab is next shown.
		_click(main, _found_card(tab, BARD).recruit_button)
		_frame(main)
		await _play_still(main)
		assert_eq(tab.bench_cards.size(), 1, "setup: the Bard joined")
		assert_eq(tab.waiting_heading.get_global_rect(), found, "%s: Found stays" % room)
		var under: float = tab.bench_heading.get_global_rect().position.y
		assert_gt(under, found.position.y, "%s: At Camp still under it" % room)
		await _show_again(main)
		found = tab.waiting_heading.get_global_rect()
		assert_gt(found.position.y, tab.bench_cards[0].get_global_rect().end.y, "At Camp first")
		main.free()


func test_r2_a_full_bench_scrolls_to_who_can_join() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _colony_in(room, [BARD, SECOND_MAGE, WITCH_DOCTOR], [TINKER])
		var sim: Simulation = main.simulation
		sim.party.gold = 0
		# None can join: the tab opens at its top.
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
		var scroll: ScrollContainer = shop.heroes_scroll
		assert_eq(scroll.scroll_vertical, 0, "%s: nobody to lead to" % room)
		shop.set_page(ShopWindow.Page.UPGRADES)
		await _play_still(main)
		_can_pay(sim, TINKER)
		shop.set_page(ShopWindow.Page.HEROES)
		await _play_still(main)
		_in_view(main, TINKER, "%s, its tab chosen" % room)
		# Scrolled away by hand it stays there; opened again it leads there again.
		scroll.scroll_vertical = 0
		await _play_still(main)
		assert_eq(scroll.scroll_vertical, 0, "%s: the hand's scroll is kept" % room)
		shop.set_page(ShopWindow.Page.UPGRADES)
		await _play_still(main)
		shop.set_page(ShopWindow.Page.HEROES)
		await _play_still(main)
		_in_view(main, TINKER, "%s, chosen again" % room)
		main.free()


func test_r2_two_who_can_join_are_both_in_view() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [SECOND_MAGE], [WITCH_DOCTOR, BARD, TINKER])
	main.simulation.party.gold = 0
	await _camp_on(main, ShopWindow.Page.HEROES)
	var usual: Array[StringName] = [BARD, TINKER, WITCH_DOCTOR]
	assert_eq(_found_down(main.hud.shop.heroes), usual, "setup: laid out in the classes' order")
	_can_pay(main.simulation, TINKER)
	_can_pay(main.simulation, WITCH_DOCTOR)
	await _show_again(main)
	_in_view(main, TINKER, "the first of two")
	_in_view(main, WITCH_DOCTOR, "the second")
	main.free()


func test_r2_the_camp_opened_on_the_tab_leads_there_too() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [SECOND_MAGE, WITCH_DOCTOR], [TINKER, BARD])
	_can_pay(main.simulation, BARD)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	main.ui.windows.open_window(ShopWindow.ID)
	await _play_still(main)
	assert_true(main.hud.shop.is_open(), "setup: open")
	assert_gt(main.hud.shop.heroes_scroll.scroll_vertical, 0, "scrolled")
	_in_view(main, BARD, "opened on Heroes")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_benched_heros_points_show_on_its_card() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _colony_in(room, [BARD, TINKER])
		var sim: Simulation = main.simulation
		var tinker: Hero = sim.party.bench[1]
		tinker.level = 1
		tinker.xp = 0
		assert_eq(HeroWindow.unspent(tinker), 0, "setup: the Tinker has none")
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
		var tab: RosterTab = shop.heroes
		var bard: Hero = sim.party.bench[0]
		var points: int = bard.talent_points()
		assert_gt(points, 1, "setup: the Bard has points")
		var card: RosterCard = tab.bench_cards[0]
		var tag: UiBadge = _tag_on(card)
		assert_not_null(tag, "%s: the Bard's tag" % room)
		if tag == null:
			main.free()
			return
		assert_eq(tag.count, HeroWindow.unspent(bard), "%s: its count" % room)
		assert_true(card.get_global_rect().encloses(tag.get_global_rect()), "on its card")
		var name_end: float = (
			card.title_label.get_global_rect().position.x
			+ UiText.width(card.title_label.text, true)
		)
		assert_gte(tag.get_global_rect().position.x, name_end, "clear of its name")
		for button: UiButton in [card.trip_button, card.swap_button]:
			var at: Rect2 = button.get_global_rect()
			assert_false(at.intersects(tag.get_global_rect()), "clear of %s" % button.name)
		var plain: RosterCard = tab.bench_cards[1]
		assert_null(_tag_on(plain), "%s: none to spend, no tag" % room)
		assert_eq(card.size.y, plain.size.y, "the tag makes no card taller")
		for down: RosterCard in tab.field_cards:
			assert_null(_tag_on(down), "one going down wears it on its frame")
		# The tooltips.
		var told: String = "Level 20. %d talent points unspent." % points
		assert_eq(_camp_tip(main, card.title_label)[1], told, "the Bard's tooltip")
		assert_eq(_camp_tip(main, plain.title_label)[1], "Level 1.", "the Tinker's: no points")
		# Past the last talent, paragon points count too, on the tag and in words.
		raise(bard, 80)
		await _play_still(main)
		assert_gt(bard.paragon.points(), 1, "setup: paragon points")
		assert_eq(_tag_on(card).count, HeroWindow.unspent(bard), "both kinds")
		told = (
			"Level 80. %d talent points and %d paragon points unspent."
			% [bard.talent_points(), bard.paragon.points()]
		)
		assert_eq(_camp_tip(main, card.title_label)[1], told, "both kinds told")
		main.free()


func test_r3_the_tag_goes_with_the_last_point() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [BARD])
	var bard: Hero = main.simulation.party.bench[0]
	bard.level = 80
	bard.xp = Hero.xp_for_level(80)
	bard.set_talents(AbilityTree.nodes(bard.def()))
	assert_eq(bard.talent_points(), 0, "setup: every talent taken")
	var stat: TrainingDef.Stat = TrainingDef.Stat.POWER
	bard.paragon.spend(stat, bard.paragon.points() - 1)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var card: RosterCard = shop.heroes.bench_cards[0]
	assert_eq(_tag_on(card).count, 1, "one paragon point left")
	bard.paragon.spend(stat)
	await _play_still(main)
	assert_null(_tag_on(card), "the last one spent with the tab open: no tag")
	assert_eq(_camp_tip(main, card.title_label)[1], "Level 80.", "nor a word of points")
	main.free()


func test_r3_the_tag_pulses_as_a_frames_does() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [BARD])
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var tag: UiBadge = _tag_on(shop.heroes.bench_cards[0])
	assert_not_null(tag, "setup: a tag")
	if tag != null:
		var before: float = tag.pulse()
		await _frames()
		assert_ne(tag.pulse(), before, "its pulse runs while it shows")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_swap_says_when_it_is_made() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _colony_in(room, [WITCH_DOCTOR])
		var sim: Simulation = main.simulation
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
		var tab: RosterTab = shop.heroes
		var knight: RosterCard = tab.field_cards[0]
		assert_eq(knight.class_id, &"knight", "setup: the Knight")
		_click(main, tab.bench_cards[0].swap_button)
		_click(main, knight.swap_button)
		await _play_still(main)
		assert_eq(sim.roster.waiting().size(), 1, "setup: a swap waits")
		var says: Dictionary[RosterCard, String] = {
			tab.bench_cards[0]: "Swaps with the Knight after the next fight",
			knight: "Swaps with the Witch Doctor after the next fight",
		}
		for card: RosterCard in says:
			assert_true(card.mark_label.is_visible_in_tree(), "%s: marked" % room)
			assert_eq(card.mark_label.text, says[card], "%s: when" % room)
			var ends: float = (
				card.mark_label.get_global_rect().position.x + UiText.width(says[card])
			)
			assert_lte(ends, card.get_global_rect().end.x, "%s: whole on its card" % room)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_the_wiki_agrees() -> void:
	var wiki: String = FileAccess.get_file_as_string(WIKI)
	for phrase: String in [
		"Swaps with the Knight after the next fight",
		"Recruit above.",
		"gold tag beside its name",
	]:
		assert_true(wiki.contains(phrase), "the wiki says: %s" % phrase)
	for phrase: String in ["at the next rest", "Recruit below."]:
		assert_false(wiki.contains(phrase), "and no longer: %s" % phrase)
