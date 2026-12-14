extends MainFixture
## Spec 212, the Camp: an upgrade one calm row whose price is gold only when it can be paid, a
## buy that glints, a quiet Auto-buy, heroes as plain plates and recruits that offer when paid
## for, nothing cut in either room, and a still Camp that draws nothing.
##
## Each test runs the main scene with its processing off and the UI layer laid out for a chosen
## room (MainFixture), puts the party where it wants it by hand, and opens the Camp.

const BLADES: StringName = &"sharp_blades"
const ARMOR: StringName = &"stout_armor"
const MEDICINE: StringName = &"field_medicine"
const MARCH: StringName = &"quick_march"
const PURSE: StringName = &"fat_purse"
const RICH: int = 10_000_000
## The classes found on the late save, two recruited and one waiting.
const RECRUITED: Array[StringName] = [&"ranger", &"bard"]
const WAITING: StringName = &"tinker"
const LATE_LEVEL: int = 60

# --- Helpers -------------------------------------------------------------------


func _is_bold(label: Label) -> bool:
	return label.get_theme_font(&"font") == UiText.font(true)


func _row_for(shop: ShopWindow, id: StringName) -> ShopRow:
	for row: ShopRow in shop.rows:
		if row.id == id:
			return row
	return null


## The main scene in [param room] with the Camp open on [param page], drawn.
func _open_camp(room: Vector2i, page: ShopWindow.Page = ShopWindow.Page.UPGRADES) -> Main:
	var main: Main = _main(room)
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(page)
	_frame(main, 0)
	await _frames()
	return main


## A late party, as on Zak's save: the four at [constant LATE_LEVEL], the Ranger and the Bard
## recruited and at camp, the Tinker's artifact found and its request not paid: seven heroes.
func _seven(main: Main) -> void:
	var sim: Simulation = main.simulation
	for class_id: StringName in RECRUITED + [WAITING]:
		sim.party.artifacts.append(class_id)
	for class_id: StringName in RECRUITED:
		var def: HeroClassDef = Content.hero_class(class_id)
		sim.party.gold = def.recruit_gold
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.roster.recruit(class_id)
		sim.step()
	for hero: Hero in sim.party.roster():
		hero.level = LATE_LEVEL
	sim.drain_events()
	sim.party.gold = 0
	sim.upgrades.set_rank(BLADES, 5)
	sim.upgrades.set_rank(ARMOR, 12)
	sim.upgrades.set_rank(MEDICINE, 10)
	sim.upgrades.set_rank(MARCH, 10)
	sim.upgrades.set_rank(PURSE, 3)
	assert_eq(sim.party.heroes.size() + sim.party.bench.size(), 6, "setup: six in the colony")
	assert_eq(sim.roster.waiting_at_camp(), [WAITING] as Array[StringName], "setup: one waits")


## Every rank of [param id]'s next price paid for: the gold and its resource, [param more] over.
func _can_pay(sim: Simulation, id: StringName, more: int = 0) -> void:
	sim.party.gold = maxi(sim.party.gold, sim.upgrades.cost(id) + more)
	var def: UpgradeDef = Content.upgrade(id)
	var held: int = sim.party.resource(def.resource)
	sim.party.set_resource(def.resource, maxi(held, sim.upgrades.resource_cost(id) + more))


## Ticks the Camp's frames on, [param count] of them, each drawn.
func _quiet_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


func _draws(shop: ShopWindow) -> Array[int]:
	var made: Array[int] = []
	for row: ShopRow in shop.rows:
		made.append(row.draws + row.pips.draws)
	return made


## True when [param inner] lies wholly inside [param outer].
static func _inside(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(0.5).encloses(inner)


# --- R1 ------------------------------------------------------------------------


func test_r1_an_upgrades_row() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(BLADES, 5)
	sim.upgrades.set_rank(ARMOR, 12)
	_can_pay(sim, BLADES)
	sim.party.set_resource(&"clay", 0)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var blades: ShopRow = _row_for(shop, BLADES)
	var armor: ShopRow = _row_for(shop, ARMOR)
	assert_true(blades.affordable() and not armor.affordable(), "setup: one to buy, one not")
	for row: ShopRow in shop.rows:
		var what: String = String(row.id)
		assert_eq(row.size.y, 44.0, "%s: 44 tall" % what)
		for drawn: Rect2 in row.drawn_rects:
			assert_false(
				drawn.size.x >= row.size.x - 1.0 or drawn.size.y >= row.size.y - 1.0,
				"%s: no box round the row (%s)" % [what, drawn]
			)
		# The icon's box: 28x28, mid inside an edge border.
		assert_eq(row.drawn_rects[0].size, Vector2(28, 28), "%s: a 28x28 box" % what)
		assert_eq(row.drawn_colours[0], UiColours.colour(&"edge"), "%s: its border edge" % what)
		assert_eq(row.drawn_colours[1], UiColours.colour(&"mid"), "%s: mid inside" % what)
		assert_eq(row.rank_drawn, str(sim.upgrades.rank(row.id)), "%s: its rank on the box" % what)
		assert_eq(row.rank_colour, UiColours.colour(&"soft"), "%s: the rank soft" % what)
		assert_true(
			row.drawn_rects[0].has_point(row.rank_at), "%s: the rank in the box's corner" % what
		)
		assert_eq(_colour(row.key_label), UiColours.colour(&"faint"), "%s: the key faint" % what)
		assert_eq(_colour(row.name_label), UiColours.colour(&"bone"), "%s: the name bone" % what)
		assert_true(_is_bold(row.name_label), "%s: the name bold" % what)
		assert_eq(_colour(row.rank_label), UiColours.colour(&"soft"), "%s: rank / most soft" % what)
		assert_eq(
			row.rank_label.text,
			"%d / %d" % [sim.upgrades.rank(row.id), Content.upgrade(row.id).max_rank],
			"%s: rank / most" % what
		)
		var column: Rect2 = ShopRow.text_column()
		var rank_right: float = (
			row.rank_label.get_global_rect().end.x - row.get_global_rect().position.x
		)
		assert_almost_eq(
			rank_right, column.end.x, 1.0, "%s: rank / most at the column's right" % what
		)
		# The pips: a 2-pixel line under the first line, the column's width.
		assert_eq(row.pips.size, Vector2(column.size.x, 2), "%s: the pips a 2-pixel line" % what)
		assert_eq(row.pips.position.x, column.position.x, "%s: across the column" % what)
		assert_gt(row.pips.position.y, row.name_label.position.y, "%s: under the first line" % what)
	# The second line of one that can be bought: what it gives now bone, > faint, the next gold.
	assert_true(blades.now_label.is_visible_in_tree(), "the buyable row's numbers show")
	assert_eq(_colour(blades.gives_label), UiColours.colour(&"bone"), "what it gives bone")
	assert_eq(_colour(blades.now_label), UiColours.colour(&"bone"), "now bone")
	assert_false(_is_bold(blades.now_label), "plain")
	assert_eq(_colour(blades.arrow_label), UiColours.colour(&"faint"), "> faint")
	assert_eq(_colour(blades.next_label), UiColours.colour(&"gold"), "the next rank gold")
	assert_eq(_colour(armor.next_label), UiColours.colour(&"soft"), "soft when it cannot be bought")
	# The pips of Sharp Blades: 5 of 20 held, soft on mid, a fill notch at each fifth.
	var pips: ShopPips = blades.pips
	var wide: float = pips.size.x
	var held_end: float = roundf(wide * 5.0 / 20.0)
	assert_eq(pips.drawn_boxes[0], Rect2(0, 0, wide, 2), "the track")
	assert_eq(pips.drawn_colours[0], UiColours.colour(&"mid"), "mid for the rest")
	assert_eq(pips.drawn_boxes[1], Rect2(0, 0, held_end, 2), "the ranks held")
	assert_eq(pips.drawn_colours[1], UiColours.colour(&"soft"), "soft for the ranks held")
	var notches: Array[float] = []
	for i: int in range(2, pips.drawn_boxes.size()):
		assert_eq(pips.drawn_boxes[i].size, Vector2(1, 2), "a notch a pixel wide")
		assert_eq(pips.drawn_colours[i], UiColours.colour(&"fill"), "a notch fill")
		notches.append(pips.drawn_boxes[i].position.x)
	assert_eq(
		notches,
		(
			[roundf(wide * 5 / 20.0), roundf(wide * 10 / 20.0), roundf(wide * 15 / 20.0)]
			as Array[float]
		),
		"a notch at every fifth rank"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_price_says_whether_it_can_be_paid() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(BLADES, 5)
	sim.upgrades.set_rank(ARMOR, 12)
	sim.upgrades.set_rank(MEDICINE, 10)
	_can_pay(sim, BLADES)
	sim.party.gold = sim.upgrades.cost(BLADES)
	sim.party.set_resource(&"clay", 0)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var blades: ShopRow = _row_for(shop, BLADES)
	var armor: ShopRow = _row_for(shop, ARMOR)
	var medicine: ShopRow = _row_for(shop, MEDICINE)
	var purse: ShopRow = _row_for(shop, PURSE)
	# With the price in hand: it offers, 96 wide, at the right.
	assert_true(blades.buy_button.offers and not blades.buy_button.disabled, "with gold: offers")
	assert_eq(blades.buy_button.look(), &"offers", "drawn offering")
	assert_eq(blades.buy_button.size.x, 96.0, "96 wide")
	assert_almost_eq(blades.buy_button.position.x + 96.0, blades.size.x, 0.5, "at the right")
	assert_string_contains(
		blades.buy_button.text, UiFormat.group_thousands(sim.upgrades.cost(BLADES)), "its gold"
	)
	assert_eq(blades.buy_button.icon, ResourceIcon.texture(&"old_bones"), "and what else it needs")
	assert_false(blades.needs_label.is_visible_in_tree(), "no Needs line")
	# Short of the resource: off, and the second line says what it needs and where from.
	assert_true(armor.buy_button.disabled and not armor.buy_button.offers, "without: off")
	assert_eq(armor.buy_button.look(), &"off", "drawn off: dashed edge, faint")
	assert_true(armor.needs_label.is_visible_in_tree(), "the Needs line")
	assert_false(armor.now_label.is_visible_in_tree(), "in place of the numbers")
	assert_eq(
		armor.needs_label.get_global_rect().position.y,
		armor.now_label.get_global_rect().position.y,
		"on the second line"
	)
	var clay: int = sim.upgrades.resource_cost(ARMOR)
	assert_eq(
		armor.needs_label.text, "Needs %d more clay, from The Claypits" % clay, "what and where"
	)
	assert_eq(_colour(armor.needs_label), UiColours.colour(&"soft"), "soft")
	# Short of gold alone: the gold it needs.
	sim.party.gold = 0
	_frame(main, 0)
	await _frames()
	assert_true(purse.buy_button.disabled, "short of gold: off")
	assert_eq(
		purse.needs_label.text,
		"Needs %s more gold" % UiFormat.group_thousands(sim.upgrades.cost(PURSE)),
		"the gold it needs"
	)
	assert_true(blades.buy_button.disabled, "the one that could be bought now cannot")
	assert_true(blades.needs_label.is_visible_in_tree(), "and says so")
	# Mastered: the word, soft, and no button.
	assert_false(medicine.buy_button.visible, "mastered: no button")
	assert_true(medicine.mastered_label.is_visible_in_tree(), "Mastered shows")
	assert_eq(medicine.mastered_label.text, "Mastered", "the word")
	assert_eq(_colour(medicine.mastered_label), UiColours.colour(&"soft"), "soft")
	assert_false(medicine.needs_label.is_visible_in_tree(), "it needs nothing")
	assert_false(blades.mastered_label.is_visible_in_tree(), "not on a row still to buy")


# --- R3 ------------------------------------------------------------------------


func test_r3_buying_is_felt() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(BLADES, 5)
	sim.upgrades.set_rank(MEDICINE, 10)
	sim.upgrades.set_rank(MARCH, 10)
	sim.party.gold = RICH
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, RICH)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var blades: ShopRow = _row_for(shop, BLADES)
	await _quiet_frames(main, 3)
	var before: Array[int] = _draws(shop)
	shop.buy_row(shop.rows.find(blades))
	var glints: Array[float] = []
	var ranks: Array[float] = []
	var started: int = 0
	for i: int in 45:
		_frame(main, 1 if i == 0 else 0)
		await get_tree().process_frame
		var place: float = blades.pips.glint_place()
		if place >= 0.0 and (glints.is_empty() or glints[-1] < 0.0):
			started += 1
		glints.append(place)
		ranks.append(blades.rank_shown())
	assert_eq(sim.upgrades.rank(BLADES), 6, "bought")
	assert_eq(started, 1, "the pips glint once")
	assert_eq(glints[-1], -1.0, "and the glint is gone")
	var middle: bool = false
	for shown: float in ranks:
		middle = middle or (shown > 5.0 and shown < 6.0)
	assert_true(middle, "the rank rolls through a middle value: %s" % [ranks])
	assert_eq(ranks[-1], 6.0, "and rests on the new rank")
	assert_eq(blades.rank_drawn, "6", "the box shows it")
	var after: Array[int] = _draws(shop)
	for i: int in shop.rows.size():
		if shop.rows[i] == blades:
			assert_gt(after[i], before[i], "the bought row is drawn")
		else:
			assert_eq(after[i], before[i], "%s records no draw" % shop.rows[i].id)


# --- R4 ------------------------------------------------------------------------


func test_r4_auto_buy_is_a_quiet_switch() -> void:
	var main: Main = await _open_camp(ROOM_LARGE)
	var shop: ShopWindow = main.hud.shop
	var switch: UiButton = shop.auto_buy_button
	assert_true(switch.quiet, "a quiet button")
	assert_eq(switch.text, "Auto-buy off", "off")
	assert_false(switch.lit, "not chosen")
	assert_eq(switch.key_hint, "B", "its key")
	assert_false(switch.key_cap, "bare")
	await _frames()
	assert_eq(switch.key_colour, UiColours.colour(&"faint"), "in faint")
	var tabs: Control = switch.get_parent()
	assert_almost_eq(
		switch.get_global_rect().end.x, tabs.get_global_rect().end.x, 0.5, "at the top right"
	)
	shop.toggle_auto_buy()
	await _frames()
	assert_eq(switch.text, "Auto-buy on", "on")
	assert_true(switch.lit, "chosen")
	assert_eq(switch.look(), &"quiet_chosen", "drawn chosen")
	assert_eq(switch.band_drawn.size.y, 2.0, "a line under it")
	assert_eq(
		_colour(shop.auto_buy_caption), UiColours.colour(&"soft"), "the line at the foot, soft"
	)
	assert_true(shop.auto_buy_caption.is_visible_in_tree(), "still there")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_card_is_a_plain_plate() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for class_id: StringName in Content.hero_class_ids():
		if not Party.STARTING_CLASSES.has(class_id):
			sim.party.artifacts.append(class_id)
	for class_id: StringName in sim.party.artifacts:
		sim.party.gold = RICH
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, RICH)
		sim.roster.recruit(class_id)
		sim.step()
	sim.drain_events()  # recruited before the test looks: no bursts
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	var tab: RosterTab = main.hud.shop.heroes
	var cards: Array[RosterCard] = tab.field_cards + tab.bench_cards
	assert_eq(cards.size(), Content.hero_class_ids().size(), "setup: a card for every class")
	for card: RosterCard in cards:
		var hero: Hero = sim.party.hero(card.hero_id)
		var what: String = String(card.class_id)
		var plate: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat
		assert_eq(plate.bg_color, UiColours.colour(&"fill"), "%s: a fill plate" % what)
		assert_eq(plate.border_color, UiColours.colour(&"edge"), "%s: an edge border" % what)
		assert_eq(card.picture_box.size, Vector2(28, 28), "%s: the portrait in a 28x28 box" % what)
		assert_eq(card.picture.size, Vector2(16, 16), "%s: the portrait 16x16" % what)
		assert_eq(
			card.picture.get_global_rect().get_center(),
			card.picture_box.get_global_rect().get_center(),
			"%s: in its middle" % what
		)
		assert_eq(
			_colour(card.title_label), UiColours.colour(ClassTint.of(hero)), "%s: its colour" % what
		)
		assert_true(_is_bold(card.title_label), "%s: the name bold" % what)
		assert_eq(_colour(card.level_label), UiColours.colour(&"soft"), "%s: the level soft" % what)
		assert_eq(card.level_label.text, "Level %d" % hero.level, "%s: Level N" % what)
		assert_eq(
			_colour(card.camp_label), UiColours.colour(&"soft"), "%s: where it is soft" % what
		)
		assert_true(card.swap_button.quiet, "%s: Swap quiet" % what)
		assert_almost_eq(
			card.swap_button.get_global_rect().end.x,
			card.get_global_rect().end.x - RosterCard.PAD,
			0.5,
			"%s: Swap at the right" % what
		)
		assert_eq(card.band_drawn, Rect2(), "%s: not lit" % what)
	for heading: Label in [tab.going_heading, tab.bench_heading, tab.waiting_heading]:
		assert_eq(_colour(heading), UiColours.colour(&"soft"), "%s: soft" % heading.text)
		assert_true(_is_bold(heading), "%s: bold" % heading.text)
		var rule: ColorRect = tab.rule_after(heading)
		assert_not_null(rule, "%s: a hairline after it" % heading.text)
		if rule != null:
			assert_eq(rule.color, UiColours.colour(&"edge"), "%s: edge" % heading.text)
			assert_eq(rule.size.y, 1.0, "%s: a hairline" % heading.text)
			assert_gt(rule.position.x, heading.position.x, "%s: after the words" % heading.text)
	# Chosen for a swap: lit, a 2-pixel bone line under it, the border still edge.
	var chosen: RosterCard = tab.bench_cards[0]
	chosen.swap_button.pressed.emit()
	await _frames()
	assert_true(chosen.lit, "lit")
	assert_eq(chosen.band_drawn.size.y, 2.0, "a 2-pixel line")
	assert_almost_eq(chosen.band_drawn.end.y, chosen.size.y - 1.0, 0.5, "under it")
	assert_eq(chosen.band_colour, UiColours.colour(&"bone"), "bone")
	var lit_plate: StyleBoxFlat = chosen.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(lit_plate.border_color, UiColours.colour(&"edge"), "its border still edge")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_recruit_offers_when_paid_for() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.party.artifacts.append(WAITING)
	var def: HeroClassDef = Content.hero_class(WAITING)
	sim.party.gold = 0
	sim.party.set_resource(def.recruit_resource, 0)
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	var tab: RosterTab = main.hud.shop.heroes
	assert_eq(tab.recruit_cards.size(), 1, "setup: one waits")
	var card: RosterCard = tab.recruit_cards[0]
	assert_eq(card.picture_box.size, Vector2(28, 28), "its portrait in a box")
	assert_eq(
		_colour(card.title_label), UiColours.colour(ClassTint.of_look(def.look())), "its colour"
	)
	assert_eq(card.trade_label.text, "Lockpicker", "its trade")
	assert_eq(_colour(card.trade_label), UiColours.colour(&"soft"), "soft")
	# Without the price: off, what it asks bone with the missing part soft.
	assert_true(card.recruit_button.disabled and not card.recruit_button.offers, "off without")
	assert_eq(card.recruit_button.look(), &"off", "drawn off")
	assert_eq(card.request_label.text, "Bring 800 gold", "what it asks")
	assert_eq(card.request_more.text, "and 30 Old bones", "and the rest")
	assert_eq(_colour(card.request_label), UiColours.colour(&"soft"), "the missing gold soft")
	assert_eq(_colour(card.request_more), UiColours.colour(&"soft"), "the missing bones soft")
	sim.party.gold = def.recruit_gold
	_frame(main, 0)
	await _frames()
	assert_eq(_colour(card.request_label), UiColours.colour(&"bone"), "the gold in hand bone")
	assert_eq(_colour(card.request_more), UiColours.colour(&"soft"), "the bones still missing soft")
	assert_true(card.recruit_button.disabled, "still off")
	# With the price in hand: it offers.
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	_frame(main, 0)
	await _frames()
	assert_true(card.recruit_button.offers and not card.recruit_button.disabled, "offers")
	assert_eq(card.recruit_button.look(), &"offers", "drawn offering")
	assert_eq(_colour(card.request_more), UiColours.colour(&"bone"), "all of it bone")


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_is_cut() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _main(room)
		_seven(main)
		main.ui.windows.open_window(ShopWindow.ID)
		var shop: ShopWindow = main.hud.shop
		var window: UiWindow = main.ui.windows.window(ShopWindow.ID)
		for page: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.HEROES]:
			shop.set_page(page)
			_frame(main, 0)
			await _frames()
			await _frames()
			var what: String = "%s, %s" % [room, ShopWindow.TAB_NAMES[page]]
			var inside: Rect2 = window.get_global_rect()
			if page == ShopWindow.Page.UPGRADES:
				for row: ShopRow in shop.rows:
					assert_true(
						_inside(row.get_global_rect(), inside),
						"%s: %s whole in the window" % [what, row.id]
					)
					_check_row_text(row, what)
				continue
			var scroll: ScrollContainer = shop.heroes_scroll
			var bar_shows: bool = scroll.get_v_scroll_bar().visible
			var seen: Rect2 = scroll.get_global_rect()
			var tab: RosterTab = shop.heroes
			var cards: Array[RosterCard] = tab.field_cards + tab.bench_cards + tab.recruit_cards
			assert_eq(cards.size(), 7, "%s: seven heroes" % what)
			var cut: bool = false
			for card: RosterCard in cards:
				cut = cut or not _inside(card.get_global_rect(), seen)
				for label: Label in _words_in(card):
					assert_true(
						_inside(_ink_rect(label), card.get_global_rect()),
						"%s: %s's %s whole on its card" % [what, card.class_id, label.name]
					)
			assert_true(not cut or bar_shows, "%s: every card whole, or a scroll bar" % what)
			if room == ROOM_LARGE:
				var passes: bool = tab.get_combined_minimum_size().y > seen.size.y
				assert_eq(bar_shows, passes, "%s: scrolls only when the cards pass it" % what)


func _check_row_text(row: ShopRow, what: String) -> void:
	var column: Rect2 = ShopRow.text_column()
	var left: float = row.get_global_rect().position.x
	for label: Label in [row.name_label, row.rank_label, row.now_label, row.next_label]:
		if not label.is_visible_in_tree():
			continue
		var right: float = _ink_rect(label).end.x - left
		assert_true(
			right <= column.end.x + 0.5, "%s: %s's %s in its column" % [what, row.id, label.name]
		)
	if row.needs_label.is_visible_in_tree():
		var end: float = _ink_rect(row.needs_label).end.x - left
		assert_true(end <= column.end.x + 0.5, "%s: %s's Needs line in its column" % [what, row.id])


## Where [param label]'s text inks, in global pixels.
static func _ink_rect(label: Label) -> Rect2:
	var at: Rect2 = label.get_global_rect()
	var wide: float = WindowText.ink(label)
	var left: float = at.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		left = at.end.x - wide
	return Rect2(left, at.position.y, wide, UiText.LINE_HEIGHT)


static func _words_in(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	for child: Node in node.find_children("*", "Label", true, false):
		var label: Label = child as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			found.append(label)
	return found


# --- R8 ------------------------------------------------------------------------


func test_r8_a_still_camp_draws_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(ARMOR, 2)
	sim.upgrades.set_rank(MEDICINE, 10)
	sim.upgrades.set_rank(MARCH, 10)
	sim.upgrades.set_rank(PURSE, 3)
	# Sharp Blades can be paid for; Stout Armor wants its gold alone; the purse wants embers.
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, RICH)
	sim.party.set_resource(&"embers", 0)
	var armor_price: int = sim.upgrades.cost(ARMOR)
	var blades_price: int = sim.upgrades.cost(BLADES)
	assert_gt(armor_price, blades_price, "setup: the armor dearer")
	sim.party.gold = armor_price - 1
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var armor: ShopRow = _row_for(shop, ARMOR)
	assert_true(_row_for(shop, BLADES).affordable(), "setup: the blades can be paid for")
	assert_false(armor.affordable(), "setup: the armor cannot")
	await _quiet_frames(main, 5)
	var before: Array[int] = _draws(shop)
	await _quiet_frames(main, 60)
	assert_eq(_draws(shop), before, "60 quiet frames draw nothing")
	# Gold arrives and the armor can be paid for: that row alone is drawn again.
	sim.party.gold += 1
	await _quiet_frames(main, 3)
	assert_true(armor.affordable(), "the armor can be paid for now")
	var after: Array[int] = _draws(shop)
	for i: int in shop.rows.size():
		if shop.rows[i] == armor:
			assert_gt(after[i], before[i], "the row that flipped is drawn")
		else:
			assert_eq(after[i], before[i], "%s is not" % shop.rows[i].id)
