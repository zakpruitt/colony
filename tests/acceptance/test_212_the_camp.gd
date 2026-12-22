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
## The classes found on the late save, two recruited and two waiting.
const RECRUITED: Array[StringName] = [&"ranger", &"bard"]
const WAITING: StringName = &"tinker"
const WAITING_TOO: StringName = &"witch_doctor"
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
## recruited and at camp, the Tinker's and the Witch Doctor's artifacts found and their requests
## not paid: eight heroes.
func _eight(main: Main) -> void:
	var sim: Simulation = main.simulation
	for class_id: StringName in RECRUITED + [WAITING, WAITING_TOO]:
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
	assert_eq(sim.roster.waiting_at_camp().size(), 2, "setup: two wait")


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
	for row: ShopRow in Shelves.camp_rows(shop):
		var what: String = String(row.id)
		assert_eq(row.size.y, 48.0, "%s: 48 tall" % what)
		for drawn: Rect2 in row.drawn_rects:
			assert_false(
				drawn.size.x >= row.size.x - 1.0 or drawn.size.y >= row.size.y - 1.0,
				"%s: no box round the row (%s)" % [what, drawn]
			)
		# The icon's box: 28x28, mid inside an edge border.
		assert_eq(row.drawn_rects[0].size, Vector2(38, 38), "%s: a 38x38 box" % what)
		assert_eq(row.drawn_colours[0], UiColours.colour(&"edge"), "%s: its border edge" % what)
		assert_eq(row.drawn_colours[1], UiColours.colour(&"mid"), "%s: mid inside" % what)
		# The key in a cap before the name, lit only while it would buy; the rank said once.
		var cap: Control = row.key_label.get_parent()
		assert_eq(cap.name, &"KeyCap", "%s: the key in its cap" % what)
		assert_lt(
			cap.get_global_rect().end.x,
			row.name_label.get_global_rect().position.x,
			"%s: the cap before the name" % what
		)
		var key_ink: StringName = &"soft" if row.affordable() else &"faint"
		assert_eq(_colour(row.key_label), UiColours.colour(key_ink), "%s: the key's ink" % what)
		assert_eq(row.rolled, PackedStringArray(), "%s: no number but rank / most" % what)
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
		assert_eq(row.pips.size, Vector2(column.size.x, 4), "%s: the pips a 4-pixel line" % what)
		assert_eq(row.pips.position.x, column.position.x, "%s: across the column" % what)
		assert_gt(row.pips.position.y, row.name_label.position.y, "%s: under the first line" % what)
	# An edge hairline between each two rows of a column, as wide as the rows (spec 251: two
	# columns, the right one's first row the first after the left's).
	var rows: Array[ShopRow] = Shelves.camp_rows(shop)
	for i: int in range(1, rows.size()):
		if rows[i].get_index() == 0:
			continue
		var between: Node = rows[i].get_parent().get_child(rows[i].get_index() - 1)
		var rule: ColorRect = between as ColorRect
		assert_not_null(rule, "a hairline before %s" % rows[i].id)
		if rule == null:
			continue
		var at: Rect2 = rule.get_global_rect()
		assert_eq(rule.color, UiColours.colour(&"edge"), "%s: the hairline edge" % rows[i].id)
		assert_eq(at.size.y, 1.0, "%s: a pixel tall" % rows[i].id)
		assert_gte(at.size.x, rows[i].size.x, "%s: across the row" % rows[i].id)
		assert_gte(at.position.y, rows[i - 1].get_global_rect().end.y, "under the row above")
		assert_lte(at.end.y, rows[i].get_global_rect().position.y, "over the row below")
	# The second line of one that can be bought: what it gives now bone, > faint, the next gold.
	assert_true(blades.now_label.is_visible_in_tree(), "the buyable row's numbers show")
	assert_eq(_colour(blades.gives_label), UiColours.colour(&"bone"), "what it gives bone")
	assert_eq(_colour(blades.now_label), UiColours.colour(&"bone"), "now bone")
	assert_false(_is_bold(blades.now_label), "plain")
	assert_eq(_colour(blades.arrow_label), UiColours.colour(&"faint"), "> faint")
	assert_eq(_colour(blades.next_label), UiColours.colour(&"gold"), "the next rank gold")
	assert_eq(_colour(armor.next_label), UiColours.colour(&"soft"), "soft when it cannot be bought")
	# The pips of Sharp Blades: 5 of 30 held, soft on mid, a fill notch at each fifth.
	var pips: ShopPips = blades.pips
	var wide: float = pips.size.x
	var held_end: float = roundf(wide * 5.0 / 30.0)
	assert_eq(pips.drawn_boxes[0], Rect2(0, 0, wide, 4), "the track")
	assert_eq(pips.drawn_colours[0], UiColours.colour(&"mid"), "mid for the rest")
	assert_eq(pips.drawn_boxes[1], Rect2(0, 0, held_end, 4), "the ranks held")
	assert_eq(pips.drawn_colours[1], UiColours.colour(&"soft"), "soft for the ranks held")
	var notches: Array[float] = []
	for i: int in range(2, pips.drawn_boxes.size()):
		assert_eq(pips.drawn_boxes[i].size, Vector2(3, 4), "a three-pixel milestone gap")
		assert_eq(pips.drawn_colours[i], UiColours.colour(&"fill"), "a notch fill")
		notches.append(pips.drawn_boxes[i].position.x)
	assert_eq(
		notches,
		(
			[
				roundf(wide * 5 / 30.0),
				roundf(wide * 10 / 30.0),
				roundf(wide * 15 / 30.0),
				roundf(wide * 20 / 30.0),
				roundf(wide * 25 / 30.0),
			]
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
	# With the price in hand: it offers, as wide as every price, at the right.
	assert_true(blades.buy_button.offers and not blades.buy_button.disabled, "with gold: offers")
	assert_eq(blades.buy_button.look(), &"offers", "drawn offering")
	var wide: float = ShopRow.BUTTON_WIDE
	assert_eq(blades.buy_button.size.x, wide, "as wide as every price")
	assert_almost_eq(blades.buy_button.position.x + wide, blades.size.x, 0.5, "at the right")
	assert_string_contains(
		blades.buy_button.text, UiFormat.group_thousands(sim.upgrades.cost(BLADES)), "its gold"
	)
	assert_eq(blades.buy_button.icon, ResourceIcon.texture(&"old_bones"), "and what else it needs")
	# Gold is the coin before the numbers, as in the purse: the words carry only numbers.
	assert_false(blades.buy_button.text.contains("gold"), "no word for the gold")
	var coin: Rect2 = blades.buy_button.coin_drawn
	assert_true(coin.has_area(), "the coin is drawn")
	assert_lt(coin.end.x, blades.buy_button.name_rect().position.x, "before the numbers")
	assert_gte(coin.position.x, 1.0, "inside the button")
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
	# Short of gold alone: the line stays and the button shows the gold held.
	sim.party.gold = 0
	_frame(main, 0)
	await _frames()
	assert_true(purse.buy_button.disabled, "short of gold: off")
	assert_true(purse.now_label.is_visible_in_tree(), "what it gives stays")
	assert_eq(purse.buy_button.saved, 0, "none of its gold held")
	assert_true(blades.buy_button.disabled, "the one that could be bought now cannot")
	assert_eq(blades.buy_button.saved, 0, "and its bar says so")
	# Mastered: the word, soft, and no button.
	assert_false(medicine.buy_button.visible, "mastered: no button")
	assert_true(medicine.mastered_label.is_visible_in_tree(), "Mastered shows")
	assert_eq(medicine.mastered_label.text, "Mastered", "the word")
	assert_eq(_colour(medicine.mastered_label), UiColours.colour(&"soft"), "soft")
	assert_false(medicine.needs_label.is_visible_in_tree(), "it needs nothing")
	# A finished row reads quieter than one to buy: its words soft, its rank no longer written.
	assert_eq(_colour(medicine.name_label), UiColours.colour(&"soft"), "a mastered name soft")
	assert_eq(_colour(medicine.now_label), UiColours.colour(&"soft"), "and what it gives")
	assert_false(medicine.rank_label.is_visible_in_tree(), "Mastered says the rank")
	assert_eq(_colour(medicine.key_label), UiColours.colour(&"faint"), "its key buys nothing")
	assert_true(medicine.mastered_check.is_visible_in_tree(), "a tick before the word")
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
	assert_eq(blades.rank_label.text, "6 / 30", "rank / most shows it")
	assert_eq(blades.rank_label.visible_characters, -1, "in its own words again")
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
	for tab: UiButton in shop.tab_buttons:
		assert_true(tab.quiet, "an unboxed tab")
		assert_ne(tab.get_parent(), shop.auto_buy_button.get_parent(), "the switch is no tab")
	assert_eq(shop.tab_buttons[0].band_drawn.size.y, 2.0, "the active tab is underlined")
	var switch: AutoBuySwitch = shop.auto_buy_button
	assert_true(switch.quiet, "a quiet button")
	assert_eq(switch.text, "Auto-buy off", "off")
	assert_false(switch.lit, "not chosen")
	assert_eq(switch.key_hint, "B", "its key")
	assert_true(switch.key_cap, "in a cap")
	await _frames()
	var track: Rect2 = switch.icon_rect()
	assert_lt(switch.knob_drawn.get_center().x, track.get_center().x, "the knob at the left: off")
	# At the foot, under the rows, with the sentence that says what it does beside it.
	var rows: Array[ShopRow] = Shelves.camp_rows(shop)
	var foot_top: float = switch.get_global_rect().position.y
	assert_gt(foot_top, rows[-1].get_global_rect().end.y, "under the last row")
	var caption: Label = shop.auto_buy_caption
	assert_eq(caption.get_parent(), switch.get_parent(), "its sentence on its line")
	assert_gt(caption.get_global_rect().position.x, switch.get_global_rect().end.x, "after it")
	assert_eq(_colour(caption), UiColours.colour(&"soft"), "the sentence soft")
	shop.toggle_auto_buy()
	await _frames()
	assert_eq(switch.text, "Auto-buy on", "on")
	assert_true(switch.lit, "chosen")
	assert_gt(switch.knob_drawn.get_center().x, track.get_center().x, "the knob at the right: on")
	assert_eq(switch.band_drawn, Rect2(), "no line under it, as a tab has")
	assert_true(caption.is_visible_in_tree(), "still there")
	# The same foot under the Colony's shelf; none on the Heroes and Pets tabs.
	shop.set_page(ShopWindow.Page.COLONY)
	await _frames()
	assert_true(switch.is_visible_in_tree(), "under the Colony's shelf too")
	shop.set_page(ShopWindow.Page.HEROES)
	await _frames()
	assert_false(switch.is_visible_in_tree(), "not with the heroes")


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
		assert_eq(plate.border_width_left, 0, "%s: no frame around the card" % what)
		assert_eq(
			card.picture_box.size, Vector2(46, 36), "%s: the portrait in a 46x36 scene" % what
		)
		assert_eq(
			card.picture.size, Vector2(32, 32), "%s: the portrait at twice native size" % what
		)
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
		assert_false(card.swap_button.quiet, "%s: the swap a boxed button" % what)
		var words: String = RosterCard.SWAP_IN if card.benched else RosterCard.SWAP_OUT
		assert_eq(card.swap_button.text, words, "%s: what it swaps" % what)
		assert_eq(card.swap_button.size.x, RosterCard.swap_wide(), "%s: one width" % what)
		assert_almost_eq(
			card.swap_button.get_global_rect().end.x,
			card.get_global_rect().end.x - RosterCard.PAD,
			0.5,
			"%s: Swap at the right" % what
		)
		assert_eq(card.band_drawn, Rect2(), "%s: not lit" % what)
	for heading: Label in [tab.going_heading, tab.bench_heading]:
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
	assert_eq(lit_plate.border_width_left, 0, "still unframed when chosen")
	# Its button cancels; the other group's choose; its own group's are off.
	assert_eq(chosen.swap_button.text, RosterCard.CANCEL, "the chosen card's button cancels")
	assert_false(chosen.swap_button.disabled, "and can be pressed")
	for card: RosterCard in tab.field_cards:
		assert_eq(card.swap_button.text, RosterCard.CHOOSE, "%s: choose" % card.class_id)
		assert_false(card.swap_button.disabled, "%s: on" % card.class_id)
	for card: RosterCard in tab.bench_cards:
		if card != chosen:
			assert_true(card.swap_button.disabled, "%s: off in its group" % card.class_id)
	assert_eq(chosen.swap_button.size.x, RosterCard.swap_wide(), "still one width")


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
	assert_eq(card.picture_box.size, Vector2(46, 36), "its portrait in a box")
	assert_eq(
		_colour(card.title_label), UiColours.colour(ClassTint.of_look(def.look())), "its colour"
	)
	assert_eq(card.trade_label.text, "Lockpicker", "its trade")
	assert_eq(
		card.arrival_label.text, "Joins at level %d" % sim.roster.recruit_level(), "arrival level"
	)
	assert_eq(_colour(card.trade_label), UiColours.colour(&"soft"), "soft")
	# Without the price: off, and each part says what the party holds of it.
	assert_true(card.recruit_button.disabled and not card.recruit_button.offers, "off without")
	assert_eq(card.recruit_button.look(), &"off", "drawn off")
	assert_eq(card.request_label.text, "Costs 800 gold", "what it costs")
	assert_eq(card.request_more.text, "and 30 old bones", "and the rest")
	assert_eq(_colour(card.request_label), UiColours.colour(&"soft"), "the missing gold soft")
	assert_eq(_colour(card.request_more), UiColours.colour(&"soft"), "the missing bones soft")
	assert_true(card.gold_held.is_visible_in_tree(), "the gold held shows")
	assert_eq(card.gold_held.text, "(have 0)", "none of it")
	assert_eq(card.more_held.text, "(have 0)", "nor of the bones")
	assert_false(card.gold_check.is_visible_in_tree(), "no tick on what is short")
	sim.party.gold = def.recruit_gold
	sim.party.set_resource(def.recruit_resource, 12)
	_frame(main, 0)
	await _frames()
	assert_eq(_colour(card.request_label), UiColours.colour(&"bone"), "the gold in hand bone")
	assert_true(card.gold_check.is_visible_in_tree(), "and ticked")
	assert_false(card.gold_held.is_visible_in_tree(), "with nothing more said")
	assert_eq(_colour(card.request_more), UiColours.colour(&"soft"), "the bones still missing soft")
	assert_eq(card.more_held.text, "(have 12)", "what is held of them")
	assert_true(card.recruit_button.disabled, "still off")
	# With the price in hand: it offers.
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	_frame(main, 0)
	await _frames()
	assert_true(card.recruit_button.offers and not card.recruit_button.disabled, "offers")
	assert_eq(card.recruit_button.look(), &"offers", "drawn offering")
	assert_eq(_colour(card.request_more), UiColours.colour(&"bone"), "all of it bone")
	assert_true(card.more_check.is_visible_in_tree(), "all of it ticked")
	assert_false(card.more_held.is_visible_in_tree(), "nothing short said")


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_is_cut() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _main(room)
		_eight(main)
		main.ui.windows.open_window(ShopWindow.ID)
		var shop: ShopWindow = main.hud.shop
		var window: UiWindow = main.ui.windows.window(ShopWindow.ID)
		for page: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.HEROES]:
			shop.set_page(page)
			_frame(main, 0)
			await _frames()
			await _frames()
			var what: String = "%s, %s" % [room, CampTabs.NAMES[page]]
			var inside: Rect2 = window.get_global_rect()
			if page == ShopWindow.Page.UPGRADES:
				for row: ShopRow in Shelves.camp_rows(shop):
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
			assert_eq(cards.size(), 8, "%s: eight heroes" % what)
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
				assert_false(bar_shows, "%s: room enough, no scroll bar" % what)
				assert_false(cut, "%s: every card whole" % what)
			# The sections follow each other with one gap.
			var going_gap: float = (
				tab.bench_heading.get_global_rect().position.y
				- tab.field_cards[-1].get_global_rect().end.y
			)
			var bench_gap: float = (
				tab.waiting_heading.get_global_rect().position.y
				- tab.bench_cards[-1].get_global_rect().end.y
			)
			assert_eq(bench_gap, going_gap, "%s: no blank band before Ready to join" % what)
		# The window grows down to the bar's gap, never past it, on either tab.
		var bar_top: float = main.ui.bar.rect_in(main.ui.room()).position.y
		for page: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.HEROES]:
			shop.set_page(page)
			_frame(main, 0)
			await _frames()
			await _frames()
			var what: String = "%s, %s" % [room, CampTabs.NAMES[page]]
			assert_lte(
				window.get_global_rect().end.y,
				bar_top - HudFrame.FRAME_GAP + 0.5,
				"%s: the window ends above the bar" % what
			)
			if room == ROOM_LARGE:
				assert_false(
					shop.heroes_scroll.get_v_scroll_bar().visible, "%s: no scroll bar" % what
				)
		# A swap chosen adds a line: the window keeps its height (spec 251: every tab takes the
		# room down to the bar and scrolls past it).
		var tall: float = window.size.y
		shop.heroes.bench_cards[0].swap_button.pressed.emit()
		_frame(main, 0)
		await _frames()
		await _frames()
		assert_true(shop.heroes.choosing_line.is_visible_in_tree(), "%s: setup: choosing" % room)
		assert_eq(window.size.y, tall, "%s: the window keeps its height" % room)
		assert_lte(
			window.get_global_rect().end.y,
			bar_top - HudFrame.FRAME_GAP + 0.5,
			"%s: still above the bar" % room
		)


func test_r7_the_needs_line_stays_in_its_column() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var def: UpgradeDef = Content.upgrade(BLADES)
	sim.upgrades.set_rank(BLADES, def.max_rank - 1)
	sim.party.gold = RICH
	sim.party.set_resource(def.resource, 0)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var row: ShopRow = _row_for(main.hud.shop, BLADES)
	var short: int = sim.upgrades.resource_cost(BLADES)
	assert_gt(short, 0, "setup: short of old bones")
	var said: String = "Needs %s more old bones" % UiFormat.group_thousands(short)
	assert_string_starts_with(row.needs_label.text, said, "the count and the thing kept")
	var column: Rect2 = ShopRow.text_column()
	assert_lte(
		float(UiText.width(row.needs_label.text) - UiText.SPACING),
		column.size.x,
		"'%s' within the column" % row.needs_label.text
	)
	assert_lte(row.needs_label.size.x, column.size.x, "the label no wider than the column")
	# Cut at a width that will not hold it: the place goes first, then the words end in "...".
	assert_eq(
		ShopRow.fit_needs(said + ", from The Old Crypt", 1000.0), said + ", from The Old Crypt"
	)
	assert_eq(ShopRow.fit_needs(said + ", from The Old Crypt", UiText.width(said) + 2.0), said)
	var cut: String = ShopRow.fit_needs(said + ", from The Old Crypt", 60.0)
	assert_string_ends_with(cut, "...", "cut with ... when even that will not fit")
	assert_lte(float(UiText.width(cut) - UiText.SPACING), 60.0, "within the width")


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
	assert_gt(armor_price, blades_price + 2, "setup: the armor dearer")
	sim.party.gold = armor_price - 2
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var shop: ShopWindow = main.hud.shop
	var armor: ShopRow = _row_for(shop, ARMOR)
	assert_true(_row_for(shop, BLADES).affordable(), "setup: the blades can be paid for")
	assert_false(armor.affordable(), "setup: the armor cannot")
	await _quiet_frames(main, 5)
	var before: Array[int] = _draws(shop)
	var draws: Array[int] = []
	shop.campsite.draw.connect(func() -> void: draws.append(1))
	await _quiet_frames(main, 60)
	assert_true(draws.is_empty(), "no scenery redrawn at rest")
	assert_eq(_draws(shop), before, "60 quiet frames draw nothing")
	# A gold short of the armor's price: no row is drawn, and its bar is not full.
	sim.party.gold += 1
	await _quiet_frames(main, 3)
	assert_false(armor.affordable(), "the armor still cannot be paid for")
	var full: float = armor.buy_button.size.x - 2 * PriceButton.SAVED_INSET
	assert_between(armor.buy_button.saved, 0, int(full) - 1, "its bar short of full")
	assert_eq(_draws(shop), before, "a gold that leaves the armor short draws no row")
	# Gold enough: the armor's button offers, and still no row is drawn.
	var look: StringName = armor.buy_button.look()
	sim.party.gold += 1
	await _quiet_frames(main, 3)
	assert_true(armor.affordable(), "the armor can be paid for now")
	assert_ne(armor.buy_button.look(), look, "its button's look changes")
	assert_eq(armor.buy_button.look(), &"offers", "to offering")
	assert_eq(_draws(shop), before, "a gold that flips a row draws no row")
