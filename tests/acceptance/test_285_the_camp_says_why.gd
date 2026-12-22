extends CampFixture
## Acceptance tests for specs/285-the-camp-says-why/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const BLADES: StringName = &"sharp_blades"
const FORAGERS: StringName = &"foragers"
const BANNER: StringName = &"colony_banner"


## A camp with every area open and its guardian beaten, [param gold] and 5,000 of each resource
## held.
func _funded(gold: int) -> Main:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 5_000)
	sim.party.gold = gold
	return main


func _drawn_again(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


func _upgrade(shop: ShopWindow, id: StringName) -> ShopRow:
	for row: ShopRow in shop.rows:
		if row.id == id:
			return row
	return null


## Every word a [Label] or a button under [param node] shows.
func _shown_words(node: Node) -> Array[String]:
	var said: Array[String] = []
	for part: Node in node.find_children("*", "Control", true, false):
		if not (part as Control).is_visible_in_tree():
			continue
		if part is Label:
			said.append((part as Label).text)
		elif part is Button:
			said.append((part as Button).text)
	return said


func test_r1_buildings() -> void:
	var main: Main = _funded(0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	assert_eq(shop.tab_buttons[ShopWindow.Page.COLONY].text, "Buildings")
	for word: String in _shown_words(shop):
		assert_false(word.contains("Colony"), word)
	for tip: String in CampTabs.TIPS:
		assert_false(tip.to_lower().contains("colony"), tip)
	main.simulation.upgrades.set_rank(FORAGERS, 2)
	main.simulation.upgrades.set_rank(BLADES, 2)
	assert_eq(_upgrade(shop, FORAGERS).card(main.simulation).kind, "Building, rank 2 of 10")
	assert_eq(_upgrade(shop, BLADES).card(main.simulation).kind, "Upgrade, rank 2 of 30")


func test_r2_a_row_says_what_it_does() -> void:
	var main: Main = _funded(0)
	var sim: Simulation = main.simulation
	var price: int = sim.upgrades.cost(BANNER)
	sim.party.gold = floori(price / 2.0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	var row: ShopRow = _upgrade(shop, BANNER)
	var button: PriceButton = row.buy_button
	var room: int = int(button.size.x) - 2 * PriceButton.SAVED_INSET
	assert_true(sim.upgrades.is_open(BANNER), "setup: its guardian has fallen")
	assert_true(button.disabled, "only gold is missing")
	assert_true(row.now_label.is_visible_in_tree(), "what it gives now")
	assert_true(row.next_label.is_visible_in_tree(), "and next")
	assert_false(row.needs_label.is_visible_in_tree())
	assert_almost_eq(float(button.saved), room / 2.0, 1.0, "half the gold")
	var needs: String = "Needs %s more gold." % UiFormat.group_thousands(price - sim.party.gold)
	assert_string_contains(row.card(sim).body, needs)
	sim.party.gold = price - 1
	await _drawn_again(main)
	assert_eq(button.saved, room - 1, "one short: not full")
	sim.party.gold = price
	await _drawn_again(main)
	assert_true(button.offers)
	assert_eq(button.saved, -1, "it can be paid for: no bar")
	assert_false(row.card(sim).body.contains("more gold"))
	# Short of a resource too: which, and no bar.
	sim.party.gold = price - 1
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 0)
	await _drawn_again(main)
	assert_true(row.needs_label.is_visible_in_tree())
	assert_string_starts_with(row.needs_label.text, "Needs ")
	assert_eq(button.saved, -1)
	# A workshop's next level.
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	var asked: int = Content.workshop(KILN).level_gold[1]
	sim.party.gold = floori(asked / 2.0)
	shop.show_work(KILN)
	await _drawn_again(main)
	var levels: Array[PriceButton] = shop.works.workshop_panel(KILN).level_buttons
	room = int(levels[1].size.x) - 2 * PriceButton.SAVED_INSET
	assert_almost_eq(float(levels[1].saved), room / 2.0, 1.0, "half the level's gold")
	sim.party.gold = floori(asked * 0.75)
	await _drawn_again(main)
	assert_almost_eq(float(levels[1].saved), room * 0.75, 1.0, "it fills as gold comes")
	sim.party.gold = asked
	await _drawn_again(main)
	assert_eq(levels[1].saved, -1)


func test_r3_the_tabs_account_for_the_button() -> void:
	var main: Main = _funded(1_000_000)
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	for id: StringName in Content.hero_class_ids():
		if not sim.party.heroes.any(func(h: Hero) -> bool: return h.class_id == id):
			sim.party.artifacts.append(id)
	var shop: ShopWindow = main.hud.shop
	shop.pets._unseen[Content.pet_ids()[0]] = true  # as one found is
	shop._waits_stale = true  # as an event would have it
	_frame(main, 0)
	var on_button: int = shop.badge()
	var counted: int = 0
	for page: int in ShopWindow.Page.values():
		counted += shop.waiting_on(page as ShopWindow.Page)
	assert_eq(counted, on_button, "the button's number")
	for page: ShopWindow.Page in [
		ShopWindow.Page.UPGRADES,
		ShopWindow.Page.COLONY,
		ShopWindow.Page.HEROES,
		ShopWindow.Page.PETS,
		ShopWindow.Page.WORKS
	]:
		assert_gt(shop.waiting_on(page), 0, "setup: %s" % CampTabs.NAMES[page])
	for shown: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.HEROES]:
		await _camp_on(main, shown)
		for page: int in ShopWindow.Page.values():
			var tag: UiBadge = shop.tabs.tags[page]
			var waits: int = shop.waiting_on(page as ShopWindow.Page)
			var what: String = "%s, on %s" % [CampTabs.NAMES[page], CampTabs.NAMES[shown]]
			assert_eq(tag.is_visible_in_tree(), waits > 0 and page != shown, what)
			if tag.visible:
				assert_eq(tag.count, waits, what)


func test_r4_a_workshop_says_its_queue_once() -> void:
	var main: Main = _funded(0)
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 3, 2, 1_000, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(KILN)
	await _drawn_again(main)
	var panel: WorkshopPanel = shop.works.workshop_panel(KILN)
	assert_eq(panel.level_label.text, "level 3 of 4")
	assert_string_starts_with(panel.state_label.text, "Firing a batch, done in ")
	assert_true(panel.slots.is_visible_in_tree(), "the queue, as slots")
	for word: String in _shown_words(panel):
		assert_false(word.contains("waiting") or word.contains("2 / 2"), word)
	shop.show_work(BEACON)
	await _drawn_again(main)
	var beacon: GreatWorkPanel = shop.works.great_work_panel(BEACON)
	assert_string_starts_with(beacon.line.text, "Have ")
	var tall: float = beacon.size.y
	sim.works.restore_material(&"firebrick", 1_000)
	await _drawn_again(main)
	assert_true(beacon.stage_buttons[0].offers)
	assert_eq(beacon.line.text, "", "its button says it")
	assert_eq(beacon.size.y, tall, "and nothing moves")
