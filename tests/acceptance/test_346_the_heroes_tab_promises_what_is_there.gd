extends CampFixture
## Acceptance tests for specs/346-the-heroes-tab-promises-what-is-there/spec.md, one per
## requirement. R5 is the older suites', 212, 254, 267, 319 and 338 among them.

const BENCH: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
const RANGER: StringName = &"ranger"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## Words the price no longer takes on a waiting class's card.
const REMOVED: Array[String] = ["Costs", "and ", "(have", "Recruit"]
## Real seconds left whose words are the widest a trip has: 10 h 59 min.
const LONGEST: float = 39540.0

# --- Helpers -------------------------------------------------------------------


## The Heroes tab in [param room] with [param benched] at Camp and [param waiting] to join.
func _heroes_on(
	room: Vector2i, benched: Array[StringName], waiting: Array[StringName] = []
) -> Main:
	var main: Main = _main(room)
	_bench_classes(main.simulation, benched)
	main.simulation.party.artifacts.append_array(benched + waiting)
	await _camp_on(main, ShopWindow.Page.HEROES)
	return main


## Every word that shows under [param node], a line each.
func _words_shown_under(node: Control) -> String:
	var labels: Array[Label] = []
	_labels(node, labels)
	var lines := PackedStringArray()
	for label: Label in labels:
		if label.is_visible_in_tree():
			lines.append(label.text)
	return "\n".join(lines)


## Nothing to scroll on [param shop]'s Heroes tab, and every button on show whole in its page.
func _fits(shop: ShopWindow, what: String) -> void:
	var bar: VScrollBar = shop.heroes_scroll.get_v_scroll_bar()
	assert_lte(bar.max_value, bar.page, "%s: nothing to scroll" % what)
	assert_false(bar.visible, "%s: no scroll bar" % what)
	var page: Rect2 = shop.heroes_scroll.get_global_rect()
	var buttons: int = 0
	for card: RosterCard in shop.heroes.field_cards + shop.heroes.bench_cards:
		assert_true(page.grow(0.01).encloses(card.get_global_rect()), "%s: %s" % [what, card.name])
		for button: UiButton in [card.swap_button, card.trip_button]:
			if button.is_visible_in_tree():
				buttons += 1
				var at: Rect2 = button.get_global_rect()
				assert_true(page.encloses(at), "%s: %s of %s" % [what, button.name, card.name])
	assert_gte(buttons, 8, "%s: setup: a button a card" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_recruits_price_is_its_button() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, [], [RANGER])
		var sim: Simulation = main.simulation
		var def: HeroClassDef = Content.hero_class(RANGER)
		var card: RosterCard = main.hud.shop.heroes.recruit_cards[0]
		sim.party.gold = def.recruit_gold
		sim.party.set_resource(def.recruit_resource, 12)
		await _play_still(main)
		var price: PriceButton = card.find_children("*", "UiButton", true, false)[0] as PriceButton
		assert_not_null(price, "%s: a price button" % room)
		if price == null:
			return
		assert_eq(price, card.recruit_button, "the card's one button")
		assert_eq(card.find_children("*", "UiButton", true, false).size(), 1, "and no other")
		assert_eq(price.text, "300", "the gold's number")
		assert_true(price.coin_drawn.has_area(), "after its coin")
		assert_eq(price.parts.size(), 1, "the resource")
		assert_eq(price.parts[0].id, def.recruit_resource, "its own")
		assert_eq(price.parts[0].words, "12/40", "held of asked")
		assert_eq(price.parts[0].state, PricePart.State.LACKING, "short of it")
		assert_eq(price.parts[0].picture, ResourceIcon.texture(def.recruit_resource), "its picture")
		assert_true(price.parts[0].picture_drawn.has_area(), "drawn")
		assert_true(price.disabled and not price.offers, "off while short")
		assert_eq(
			_camp_tip(main, price)[1], "Recruit the Ranger. Needs 28 more Glowcaps.", "why, its tip"
		)
		var ends: float = card.get_global_rect().end.x - price.get_global_rect().end.x
		assert_between(ends, 0.0, 8.0, "%s: the card ends in it" % room)
		assert_true(card.get_global_rect().encloses(price.get_global_rect()), "whole on the card")
		# What is held moves: so does the button.
		sim.party.set_resource(def.recruit_resource, 13)
		await _play_still(main)
		assert_eq(price.parts[0].words, "13/40", "one more found")
		var said: String = _words_shown_under(card)
		for word: String in REMOVED:
			assert_false(said.contains(word), "no '%s' on the card: %s" % [word, said])
		assert_eq(card.find_children("*", "CheckMark", true, false).size(), 0, "no tick")
		for word: String in ["Ranger", card.trade_label.text, "Joins at level "]:
			assert_string_contains(said, word)
		_click(main, price)
		_frame(main)
		assert_true(sim.party.bench.is_empty(), "short: a press recruits no one")
		# Short of gold alone: how much of it is held is the bar at the button's foot.
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.party.gold = 150
		await _play_still(main)
		assert_true(price.disabled, "short of gold: off")
		assert_eq(price.saved, PriceButton.saved_pixels(150, 300, price.size.x), "half the bar")
		assert_true(price.gold_lacking, "and its number says so")
		sim.party.gold = 225
		await _play_still(main)
		assert_eq(price.saved, PriceButton.saved_pixels(225, 300, price.size.x), "and more")
		sim.party.set_resource(def.recruit_resource, 0)
		await _play_still(main)
		assert_true(price.gold_lacking, "short of both: the gold's number says so")
		assert_eq(price.saved, -1, "with no bar")
		# All of it in hand.
		sim.party.gold = def.recruit_gold
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		await _play_still(main)
		assert_false(price.disabled, "on")
		assert_true(price.offers, "offering")
		assert_eq(price.saved, -1, "no bar")
		assert_eq(price.parts[0].words, "40", "all of it held")
		assert_string_starts_with(_camp_tip(main, price)[1], "Recruit the Ranger")
		_click(main, price)
		_frame(main)
		assert_eq(sim.party.bench.size(), 1, "a press recruits")
		assert_eq(sim.party.bench[0].class_id, RANGER, "the Ranger")
		assert_eq(sim.party.gold, 0, "the gold paid")
		assert_eq(sim.party.resource(def.recruit_resource), 0, "and the resource")
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_instruction_stands_where_the_choice_is() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, BENCH)
		var shop: ShopWindow = main.hud.shop
		var tab: RosterTab = shop.heroes
		var tall: float = tab.get_combined_minimum_size().y
		var knight: String = "Choose who replaces the Knight"
		var ranger: String = "Choose who the Ranger replaces"
		var ways: Dictionary[String, Label] = {knight: tab.bench_heading, ranger: tab.going_heading}
		for words: String in ways:
			var what: String = "%s, %s" % [room, words]
			var heading: Label = ways[words]
			var from: Array[RosterCard] = tab.bench_cards
			if words == knight:
				from = tab.field_cards
			var place: int = from.find_custom(
				func(card: RosterCard) -> bool: return card.class_id in [&"knight", RANGER]
			)
			from[place].swap_button.pressed.emit()
			await _play_still(main)
			assert_eq(shop.heroes_scroll.scroll_vertical, 0, "%s: nothing scrolled" % what)
			var line: Label = tab.choosing_line
			assert_eq(line.text, words, what)
			assert_true(line.is_visible_in_tree(), "%s: shows" % what)
			var at: Rect2 = line.get_global_rect()
			var beside: Rect2 = heading.get_global_rect()
			var page: Rect2 = shop.heroes_scroll.get_global_rect()
			assert_true(page.encloses(at), "%s: inside the tab's room" % what)
			assert_eq(at.get_center().y, beside.get_center().y, "%s: in the heading's row" % what)
			assert_gt(at.position.x, beside.end.x, "%s: right of it" % what)
			assert_gte(at.size.x, float(UiText.width(words)), "%s: whole" % what)
			var rule: ColorRect = tab.rule_after(heading)
			assert_gt(rule.get_global_rect().position.x, at.end.x, "%s: then the hairline" % what)
			assert_eq(tab.get_combined_minimum_size().y, tall, "%s: no row of its own" % what)
			tab.drop_choice()
			await _play_still(main)
			assert_false(line.is_visible_in_tree(), "%s: gone with the choice" % what)
		main.free()


func test_r2_a_scrolled_tab_brings_the_instruction_into_view() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, [RANGER, &"bard"], [&"tinker", &"witch_doctor"])
	var shop: ShopWindow = main.hud.shop
	var tab: RosterTab = shop.heroes
	var scroll: ScrollContainer = shop.heroes_scroll
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var foot: int = int(bar.max_value - bar.page)
	assert_gt(foot, 20, "setup: more than the page holds")
	# From a bench card with the tab at its foot, then from one going down: its row is in view.
	var from: Dictionary[RosterCard, Label] = {
		tab.bench_cards[0]: tab.going_heading, tab.field_cards[0]: tab.bench_heading
	}
	for card: RosterCard in from:
		scroll.scroll_vertical = foot
		await _play_still(main)
		assert_eq(scroll.scroll_vertical, foot, "setup: at its foot")
		var page: Rect2 = scroll.get_global_rect()
		var seen: bool = page.encloses(from[card].get_global_rect())
		assert_eq(seen, card.benched == false, "setup: whether the row is in view")
		card.swap_button.pressed.emit()
		await _play_still(main)
		var what: String = tab.choosing_line.text
		assert_true(tab.choosing_line.is_visible_in_tree(), "%s: shows" % what)
		assert_true(page.encloses(tab.choosing_line.get_global_rect()), "%s: in view" % what)
		if seen:
			assert_eq(scroll.scroll_vertical, foot, "%s: nothing scrolled" % what)
		tab.drop_choice()
		await _play_still(main)
	# The window moved low on the screen: its tab too short to show a card and At Camp at once.
	var holder: UiWindow = main.ui.windows.window(ShopWindow.ID)
	holder.place_at(holder.position + Vector2(0, 100), Vector2(ROOM_SMALL))
	holder.moved.emit(holder)
	await _play_still(main)
	scroll.scroll_vertical = 0
	await _play_still(main)
	var short_page: Rect2 = scroll.get_global_rect()
	assert_false(short_page.encloses(tab.bench_heading.get_global_rect()), "setup: out of view")
	tab.field_cards[0].swap_button.pressed.emit()
	await _play_still(main)
	short_page = scroll.get_global_rect()
	assert_true(short_page.encloses(tab.choosing_line.get_global_rect()), "At Camp: in view")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_nothing_promised_that_is_not_there() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, [])
		var tab: RosterTab = main.hud.shop.heroes
		var hidden: int = main.simulation.roster.still_hidden()
		assert_eq(hidden, 4, "setup: a new game")
		assert_true(tab.empty_line.is_visible_in_tree(), "the empty line")
		assert_eq(tab.empty_line.text, "No one at Camp.", "says only that")
		assert_true(tab.hidden_line.is_visible_in_tree(), "who is still out there")
		assert_eq(tab.hidden_line.text.replace("\n", " "), RosterTab.hidden_text(hidden))
		var gap: float = (
			tab.hidden_line.get_global_rect().position.y - tab.empty_line.get_global_rect().end.y
		)
		assert_between(gap, 0.0, 4.0, "%s: right under it" % room)
		assert_false(tab.waiting_heading.is_visible_in_tree(), "no heading")
		assert_false(_words_shown_under(tab).contains(RosterTab.WAITING_WORDS), "nor its words")
		assert_false(_words_shown_under(tab).contains("Recruit"), "nor a word of recruiting")
		# A class waits and can be paid for: both are true now.
		var def: HeroClassDef = Content.hero_class(RANGER)
		main.simulation.party.artifacts.append(RANGER)
		main.simulation.party.gold = def.recruit_gold
		main.simulation.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		await _play_still(main)
		assert_eq(tab.empty_line.text, "No one at Camp. Recruit above.", "someone to recruit")
		assert_true(tab.waiting_heading.is_visible_in_tree(), "under its heading")
		assert_eq(tab.recruit_cards.size(), 1, "the one who waits")
		main.free()
		# Someone at Camp and none waiting: no heading either.
		main = await _heroes_on(room, [RANGER])
		tab = main.hud.shop.heroes
		assert_false(tab.waiting_heading.is_visible_in_tree(), "none waiting: no heading")
		assert_true(tab.hidden_line.is_visible_in_tree(), "but who is still out there")
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_four_at_camp_fit() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, BENCH)
		var shop: ShopWindow = main.hud.shop
		assert_eq(shop.heroes.recruit_cards.size(), 0, "setup: none waiting")
		_fits(shop, "%s, at rest" % room)
		shop.heroes.field_cards[0].swap_button.pressed.emit()
		await _play_still(main)
		_fits(shop, "%s, choosing" % room)
		shop.heroes.drop_choice()
		for card: RosterCard in shop.heroes.field_cards + shop.heroes.bench_cards:
			assert_eq(card.picture_box.size, RosterCard.BOX, "a portrait as large as it was")
			assert_gte(card.size.y, 36.0, "a card as tall")
			assert_eq(card.swap_button.size.y, 17.0, "a button as tall")
		# Heroes out, their lines at their longest: one row of cards grows a line, then both do.
		for place: int in [0, 2]:
			var class_id: StringName = main.simulation.party.bench[place].class_id
			var ticks: int = GamePace.ticks_in(LONGEST)
			var id: int = give_trip(main.simulation, class_id, ticks, &"old_crypt")
			await _play_still(main)
			var out: RosterCard = bench_card(shop.heroes, id)
			assert_eq(out.trip_label.get_line_count(), 2, "setup: its line folds")
			_fits(shop, "%s, the %s sent too" % [room, class_id])
			assert_gte(out.size.y, 45.0, "a card with its line as tall")
		# In the large window there is room, so the gaps stay as they were.
		var cards: Array[RosterCard] = shop.heroes.field_cards
		var gap: float = cards[2].get_rect().position.y - cards[0].get_rect().end.y
		assert_eq(gap, 4.0 if room == ROOM_LARGE else 2.0, "%s: the gap of two cards" % room)
		main.free()
