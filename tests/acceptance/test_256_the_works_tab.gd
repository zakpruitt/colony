extends MainFixture
## Acceptance tests for specs/256-the-works-tab/spec.md, one per requirement.
##
## The kiln is given the state each test needs through [method Works.restore_workshop], as a save
## would give it, or built and queued through the tab's own buttons; an event too old to animate
## is put among the simulation's events by hand, as a stall would leave it.

const KILN: StringName = &"kiln"
const EMBER_DEEP: StringName = &"ember_deep"
const CLAY: StringName = &"clay"
const EMBERS: StringName = &"embers"
const FIREBRICK: StringName = &"firebrick"
const TIP: String = "Workshops that turn what the areas give into something new."
const NAMES: Array[String] = ["Upgrades", "Colony", "Heroes", "Pets", "Works"]
const GIVES: Array[String] = [
	"Fires one batch at a time", "Holds 2 batches", "A batch takes 1:30", "Holds 4 batches"
]
const LEVELS: Array[String] = ["Kiln", "Woodpile", "Potter", "Clay store"]
const PRICES: Array[String] = ["20,000", "40,000", "60,000", "120,000"]
## Ticks of a batch with 48 real minutes and 40 seconds left: "0:48", and still so 30 real
## seconds on.
const LEFT_048: int = roundi((48 * 60 + 40) * GamePace.TICKS_A_SECOND)

# --- Helpers -------------------------------------------------------------------


## A main scene in [param room], played on far enough that an event can be too old to animate,
## caught up, the party holding no gold, clay or embers.
func _far_in(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	for i: int in World.ANIMATE_TICKS * 3:
		main.simulation.step()
	_frame(main, 1)
	_frame(main, 1)
	assert_false(main.world.catching_up(), "(the world is caught up)")
	_give_party(main.simulation, 0, 0, 0)
	return main


## [param sim]'s party holding [param gold], [param clay] and [param embers].
static func _give_party(sim: Simulation, gold: int, clay: int, embers: int) -> void:
	sim.party.gold = gold
	sim.party.set_resource(CLAY, clay)
	sim.party.set_resource(EMBERS, embers)


## Ember Deep opened in [param sim].
static func _open_area(sim: Simulation) -> void:
	sim.expedition.travel.open[EMBER_DEEP] = true


## The kiln of [param sim] at [param level], holding [param held] batches, the one firing
## [param left] ticks from done, [param fired] fired; its area open.
static func _kiln(
	sim: Simulation, level: int, held: int = 0, left: int = 0, fired: int = 0
) -> void:
	_open_area(sim)
	sim.works.restore_workshop(KILN, level, held, left, fired)


## The Camp of [param main] open on its Works tab, a frame on, drawn.
func _open_works(main: Main) -> WorksTab:
	main.ui.windows.open_window(ShopWindow.ID)
	var shop: ShopWindow = main.hud.shop
	shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	await _frames()
	return shop.works


## A frame of the HUD with no tick: the tab words what changed.
func _settle_tab(main: Main) -> void:
	_frame(main, 0)


## [param label] shows [param text] in [param colour], and is seen.
func _says(label: Label, text: String, colour: StringName, what: String) -> void:
	assert_true(label.is_visible_in_tree(), "%s: shows" % what)
	assert_eq(label.text, text, "%s: its words" % what)
	assert_eq(_colour(label), UiColours.colour(colour), "%s: in %s" % [what, colour])


## Level row [param index]'s part [param part] ("Name", "Gives", "Check").
static func _row_part(tab: WorksTab, index: int, part: String) -> Node:
	return tab.level_rows[index].find_child(part, true, false)


## Each level row's tick shows for the levels built, the next one's price button offers or not as
## [param offers] says, and none after it has either.
func _check_levels(tab: WorksTab, built: int, offers: bool, what: String) -> void:
	for i: int in LEVELS.size():
		var at: String = "%s, %s" % [what, LEVELS[i]]
		_says(_row_part(tab, i, "Name") as Label, LEVELS[i], UiColours.BONE, at + "'s name")
		_says(_row_part(tab, i, "Gives") as Label, GIVES[i], UiColours.SOFT, at + " gives")
		var tick: CheckMark = _row_part(tab, i, "Check") as CheckMark
		assert_eq(tick.is_visible_in_tree(), i < built, "%s: a tick while built" % at)
		var button: PriceButton = tab.level_buttons[i]
		if i != built:
			assert_null(button, "%s: no price button" % at)
			continue
		assert_not_null(button, "%s: the next level's price" % at)
		if button == null:
			continue
		assert_true(button.is_visible_in_tree(), "%s: its price shows" % at)
		assert_eq(button.text, PRICES[i], "%s: the gold" % at)
		assert_eq(button.offers, offers, "%s: offering while it can be paid" % at)
		assert_eq(button.disabled, not offers, "%s: off while it cannot" % at)


static func _encloses(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(0.5).encloses(inner)


static func _labels_under(node: Node, into: Array[Label]) -> void:
	if node is Label and (node as Label).is_visible_in_tree():
		into.append(node as Label)
	for child: Node in node.get_children():
		_labels_under(child, into)


## A kiln's event reported [param ago] ticks back and heard in a frame of the world and the HUD.
func _heard(main: Main, kind: SimEvent.Kind, amount: int, ago: int) -> void:
	var sim: Simulation = main.simulation
	var event := SimEvent.new(kind, sim.tick - ago, Content.workshop_ids().find(KILN), -1, amount)
	sim._events.append(event)
	_frame(main, 0)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_fifth_tab_works() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _far_in(room)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var window: UiWindow = main.ui.windows.window(ShopWindow.ID)
		var what: String = "%s" % room
		assert_eq(ShopWindow.TAB_NAMES, NAMES, "five tabs, in order")
		var texts: Array[String] = []
		for tab: UiButton in shop.tab_buttons:
			texts.append(tab.text)
		assert_eq(texts, NAMES, "%s: five buttons" % what)
		assert_eq(ShopWindow.Page.WORKS as int, 4, "Works is the fifth page")
		assert_eq(shop.tip.text_for(shop.tab_buttons[4]), TIP, "its tip")
		_press(main, KEY_U)
		assert_true(shop.is_open(), "%s: the Camp opens" % what)
		var seen: Array[int] = [shop.page()]
		for i: int in NAMES.size():
			_press(main, KEY_E)
			seen.append(shop.page())
		assert_eq(seen, [0, 1, 2, 3, 4, 0], "%s: E goes round all five" % what)
		seen = [shop.page()]
		for i: int in NAMES.size():
			_press(main, KEY_Q)
			seen.append(shop.page())
		assert_eq(seen, [0, 4, 3, 2, 1, 0], "%s: Q goes round all five back" % what)
		await _frames()  # the tab row is laid out again after a change of tab
		_click(main, shop.tab_buttons[ShopWindow.Page.WORKS])
		assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: a click shows it" % what)
		# The longest words: a kiln firing with one waiting, short of clay, at level 2.
		_kiln(sim, 2, 2, LEFT_048, 1234)
		_give_party(sim, 0, 120, 500)
		sim.works.restore_material(FIREBRICK, 12340)
		_frame(main, 0)
		await _frames()
		await _frames()
		assert_true(shop.works.is_visible_in_tree(), "%s: the tab shows" % what)
		for other: ScrollContainer in [
			shop.upgrades_scroll, shop.colony_scroll, shop.heroes_scroll, shop.pets_scroll
		]:
			assert_false(other.visible, "%s: %s hidden" % [what, other.name])
		var bar_top: float = main.ui.bar.rect_in(main.ui.room()).position.y
		var inside: Rect2 = window.get_global_rect()
		assert_almost_eq(inside.end.y, bar_top - HudFrame.FRAME_GAP, 1.0, "%s: to the bar" % what)
		var scroll: ScrollContainer = shop.works_scroll
		# The Beacon's rows stand under the kiln's columns: in the small room the tab may scroll to
		# them, its bar beside the tab as a scrolling shelf's is.
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		var wide: float = ShopWindow.WIDE + (bar.size.x if bar.visible else 0.0)
		assert_eq(scroll.size.x, wide, "%s: as wide as the others" % what)
		assert_eq(shop.works.size.x, ShopWindow.WIDE, "%s: across" % what)
		var pets_tall: float = shop.pets_scroll.custom_minimum_size.y
		assert_eq(scroll.custom_minimum_size.y, pets_tall, "%s: the room the others take" % what)
		var shown: Rect2 = scroll.get_global_rect().intersection(shop.works.get_global_rect())
		var columns: Rect2 = (shop.works.get_node("Columns") as Control).get_global_rect()
		assert_true(_encloses(columns, shown), "%s: the kiln's columns seen whole" % what)
		# Two columns as the upgrade rows lie, side by side, not overlapping.
		var left: Rect2 = (shop.works.get_node("Columns/Left") as Control).get_global_rect()
		var right: Rect2 = (shop.works.get_node("Columns/Right") as Control).get_global_rect()
		assert_eq(left.size.x, float(ShopRow.WIDTH), "%s: the left column's width" % what)
		assert_eq(right.size.x, float(ShopRow.WIDTH), "%s: the right column's width" % what)
		assert_eq(right.position.x - left.end.x, 12.0, "%s: 12 between them" % what)
		assert_eq(right.position.y, left.position.y, "%s: side by side" % what)
		var labels: Array[Label] = []
		_labels_under(shop.works.get_node("Columns"), labels)
		assert_gt(labels.size(), 20, "%s: (the tab's words)" % what)
		for label: Label in labels:
			var ink := Rect2(
				label.get_global_rect().position, Vector2(WindowText.ink(label), UiText.LINE_HEIGHT)
			)
			var said: String = "%s: '%s' whole" % [what, label.text]
			assert_true(_encloses(ink, shown), said + " in the tab, seen")
			var column: Rect2 = left if left.grow(0.5).encloses(ink) else right
			assert_true(_encloses(ink, column), said + " in its column")
		var buttons: Array[Control] = [shop.works.queue_button]
		for button: PriceButton in shop.works.level_buttons:
			if button != null:
				buttons.append(button)
		assert_eq(buttons.size(), 2, "%s: (the queue button and a price)" % what)
		for button: Control in buttons:
			var at: Rect2 = button.get_global_rect()
			assert_true(_encloses(at, shown), "%s: %s in the tab, seen" % [what, button.name])
		assert_true(_encloses(shop.works.queue_button.get_global_rect(), left), "queue at the left")
		assert_true(
			_encloses(shop.works.level_buttons[2].get_global_rect(), right), "price at right"
		)


# --- R2 ------------------------------------------------------------------------


func test_r2_before_the_kiln_can_be_built() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	assert_false(sim.expedition.travel.is_open(EMBER_DEEP), "(Ember Deep is closed)")
	var tab: WorksTab = await _open_works(main)
	_says(tab.heading, "Kiln", UiColours.FAINT, "the kiln's name")
	_says(tab.state_label, "Opens with Ember Deep", UiColours.SOFT, "the one line")
	for hidden: Control in [
		tab.level_label,
		tab.time_label,
		tab.held_label,
		tab.queue_button,
		tab.reason_label,
		tab.store_label,
		tab.fired_label
	]:
		assert_false(hidden.is_visible_in_tree(), "%s does not show" % hidden.name)
	for label: Label in tab.recipe_labels:
		assert_false(label.is_visible_in_tree(), "no recipe")
	for row: Control in tab.level_rows:
		assert_false(row.is_visible_in_tree(), "no levels")
	# Once it opens, the panel.
	_open_area(sim)
	_settle_tab(main)
	_says(tab.heading, "Kiln", UiColours.BONE, "the heading, once it opens")
	_says(tab.state_label, "Not built", UiColours.SOFT, "the state, once it opens")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_kilns_panel() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	_open_area(sim)
	var tab: WorksTab = await _open_works(main)
	var recipe: Array[Label] = tab.recipe_labels
	assert_eq(recipe.size(), 5, "clay and its have, embers and its have, the firebrick")
	# Not built, holding nothing.
	_says(tab.heading, "Kiln", UiColours.BONE, "not built: the heading")
	assert_false(tab.level_label.is_visible_in_tree(), "not built: no level's name")
	_says(recipe[0], "400 clay", UiColours.SOFT, "short: the clay")
	_says(recipe[1], "(have 0)", UiColours.FAINT, "short: the clay held")
	_says(recipe[2], "150 embers", UiColours.SOFT, "short: the embers")
	_says(recipe[3], "(have 0)", UiColours.FAINT, "short: the embers held")
	_says(recipe[4], "10 firebrick", UiColours.BONE, "what a batch makes")
	_says(tab.time_label, "2:00", UiColours.SOFT, "not built: the first level's time")
	_says(tab.state_label, "Not built", UiColours.SOFT, "not built: the state")
	assert_false(tab.held_label.is_visible_in_tree(), "not built: nothing held")
	assert_true(tab.queue_button.is_visible_in_tree(), "not built: the button")
	assert_eq(tab.queue_button.text, WorksTab.QUEUE, "its words")
	assert_true(tab.queue_button.disabled, "not built: off")
	assert_false(tab.queue_button.offers, "not built: not offering")
	_says(tab.reason_label, "Build the kiln first", UiColours.SOFT, "not built: why")
	_check_levels(tab, 0, false, "not built, no gold")
	_says(tab.store_label, "In store: 0 firebrick", UiColours.BONE, "the store")
	_says(tab.fired_label, "Batches fired: 0", UiColours.SOFT, "batches fired")
	sim.party.gold = 20_000
	_settle_tab(main)
	_check_levels(tab, 0, true, "not built, the gold")
	# Built, idle, holding both.
	_kiln(sim, 1)
	_give_party(sim, 0, 500, 500)
	_settle_tab(main)
	_says(tab.level_label, "Kiln", UiColours.SOFT, "idle: the level's name")
	_says(recipe[0], "400 clay", UiColours.BONE, "held: the clay")
	assert_false(recipe[1].is_visible_in_tree(), "held: no have")
	_says(recipe[2], "150 embers", UiColours.BONE, "held: the embers")
	assert_false(recipe[3].is_visible_in_tree(), "held: no have")
	_says(tab.state_label, "Idle", UiColours.GOLD, "idle: the state")
	_says(tab.held_label, "0 / 1", UiColours.SOFT, "idle: held")
	assert_false(tab.queue_button.disabled, "idle: on")
	assert_true(tab.queue_button.offers, "idle: offering")
	assert_false(tab.reason_label.is_visible_in_tree(), "idle: no reason")
	_check_levels(tab, 1, false, "level 1")
	# Firing.
	_kiln(sim, 1, 1, LEFT_048)
	_settle_tab(main)
	_says(tab.state_label, "Firing a batch, done in 0:48", UiColours.BONE, "firing")
	_says(tab.held_label, "1 / 1", UiColours.SOFT, "firing: held")
	assert_true(tab.queue_button.disabled, "full: off")
	_says(tab.reason_label, "The kiln is full", UiColours.SOFT, "full: why")
	# Firing with one waiting.
	_kiln(sim, 2, 2, LEFT_048)
	_settle_tab(main)
	var waiting: String = "Firing a batch, done in 0:48, 1 more waiting"
	_says(tab.state_label, waiting, UiColours.BONE, "one waiting")
	_says(tab.held_label, "2 / 2", UiColours.SOFT, "one waiting: held")
	_says(tab.reason_label, "The kiln is full", UiColours.SOFT, "one waiting: full")
	# Short of each resource.
	_kiln(sim, 2, 1, LEFT_048)
	_give_party(sim, 0, 120, 500)
	_settle_tab(main)
	_says(tab.reason_label, "Needs 280 more clay", UiColours.SOFT, "short of clay")
	assert_true(tab.queue_button.disabled, "short of clay: off")
	_says(recipe[0], "400 clay", UiColours.SOFT, "short of clay: the clay")
	_says(recipe[1], "(have 120)", UiColours.FAINT, "short of clay: the clay held")
	_says(recipe[2], "150 embers", UiColours.BONE, "short of clay: the embers")
	assert_false(recipe[3].is_visible_in_tree(), "short of clay: no embers' have")
	_give_party(sim, 0, 500, 120)
	_settle_tab(main)
	_says(tab.reason_label, "Needs 30 more embers", UiColours.SOFT, "short of embers")
	_says(recipe[0], "400 clay", UiColours.BONE, "short of embers: the clay")
	_says(recipe[3], "(have 120)", UiColours.FAINT, "short of embers: the embers held")
	# Each level built.
	var times: Array[String] = ["2:00", "2:00", "1:30", "1:30"]
	for level: int in range(1, 5):
		_kiln(sim, level)
		_give_party(sim, 200_000, 0, 0)
		_settle_tab(main)
		var what: String = "level %d" % level
		_says(tab.level_label, LEVELS[level - 1], UiColours.SOFT, what + ": its name")
		_says(tab.time_label, times[level - 1], UiColours.SOFT, what + ": a batch's time")
		_check_levels(tab, level, true, what)
	# The foot.
	_kiln(sim, 4, 0, 0, 12)
	sim.works.restore_material(FIREBRICK, 30)
	_settle_tab(main)
	_says(tab.store_label, "In store: 30 firebrick", UiColours.BONE, "the store")
	_says(tab.fired_label, "Batches fired: 12", UiColours.SOFT, "batches fired")


# --- R4 ------------------------------------------------------------------------


func test_r4_asking() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	_kiln(sim, 1)
	_give_party(sim, 40_000, 2_000, 2_000)
	var tab: WorksTab = await _open_works(main)
	# A build, asked once however often it is pressed in a tick.
	var price: PriceButton = tab.level_buttons[1]
	_click_on(main, price)
	_click_on(main, price)
	assert_eq(sim.works._asked.size(), 1, "one build asked")
	_frame(main, 1)
	assert_eq(sim.works.level(KILN), 2, "the Woodpile is built")
	assert_eq(sim.party.gold, 0, "paid once")
	# An off price asks nothing.
	price = tab.level_buttons[2]
	assert_true(price.disabled, "(no gold for the Potter)")
	_click_on(main, price)
	price.pressed.emit()
	assert_true(sim.works._asked.is_empty(), "an off price asks nothing")
	# A batch, asked once however often it is pressed in a tick.
	_click_on(main, tab.queue_button)
	_click_on(main, tab.queue_button)
	assert_eq(sim.works._asked.size(), 1, "one batch asked")
	_frame(main, 1)
	assert_eq(sim.works.held(KILN), 1, "a batch is queued")
	assert_eq(sim.party.resource(CLAY), 1_600, "paid once")
	_settle_tab(main)
	_click_on(main, tab.queue_button)
	_frame(main, 1)
	assert_eq(sim.works.held(KILN), 2, "a second, a tick on")
	# An off button asks nothing.
	_settle_tab(main)
	assert_true(tab.queue_button.disabled, "(the kiln is full)")
	_click_on(main, tab.queue_button)
	tab.queue_button.pressed.emit()
	assert_true(sim.works._asked.is_empty(), "an off button asks nothing")


# --- R5 ------------------------------------------------------------------------


func test_r5_heard() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	_kiln(sim, 1, 1, 1)
	var tab: WorksTab = await _open_works(main)
	var bone: Color = UiColours.colour(UiColours.BONE)
	assert_eq(_colour(tab.store_label), bone, "(the store at rest)")
	# A batch fired, heard fresh.
	_frame(main, 1)
	assert_eq(sim.works.material(FIREBRICK), 10, "(the batch fired)")
	assert_true(tab.flashing(), "the store flashes")
	assert_eq(_colour(tab.store_label), UiColours.colour(UiColours.WHITE), "bright")
	assert_eq(tab.store_label.text, "In store: 10 firebrick", "its new number")
	for i: int in 60:
		_frame(main, 0)
	assert_false(tab.flashing(), "the flash ends")
	assert_eq(_colour(tab.store_label), bone, "at rest again")
	# Stale: the number, no flash.
	sim.works.restore_material(FIREBRICK, 20)
	_heard(main, SimEvent.Kind.BATCH_FIRED, 10, World.ANIMATE_TICKS + 1)
	assert_false(tab.flashing(), "a stale batch flashes nothing")
	assert_eq(_colour(tab.store_label), bone, "a stale batch: at rest")
	assert_eq(tab.store_label.text, "In store: 20 firebrick", "a stale batch: its number")
	# A level built, heard fresh: the name rolls.
	sim.party.gold = 40_000
	sim.works.build(KILN)
	_frame(main, 1)
	assert_eq(sim.works.level(KILN), 2, "(the Woodpile is built)")
	assert_true(tab.rolling(), "the level's name rolls")
	assert_eq(tab.rolled_from(), "Kiln", "from the name before the build")
	assert_eq(tab.level_label.text, "Woodpile", "to the new name")
	assert_eq(tab.level_label.visible_characters, 0, "the rolling names stand in its place")
	for i: int in 60:
		_frame(main, 0)
	assert_false(tab.rolling(), "the roll ends")
	assert_eq(tab.rolled_from(), "", "rolling from nothing")
	assert_eq(tab.level_label.text, "Woodpile", "on the new name")
	assert_eq(tab.level_label.visible_characters, -1, "its own words again")
	# Another workshop's events, fresh: neither.
	for kind: SimEvent.Kind in [SimEvent.Kind.BATCH_FIRED, SimEvent.Kind.WORKSHOP_BUILT]:
		var other := SimEvent.new(kind, sim.tick, Content.workshop_ids().size(), -1, 3)
		sim._events.append(other)
		_frame(main, 0)
		assert_false(tab.flashing(), "another workshop's event flashes nothing")
		assert_false(tab.rolling(), "nor rolls")
	# Stale: the name, no roll.
	_kiln(sim, 3)
	_heard(main, SimEvent.Kind.WORKSHOP_BUILT, 3, World.ANIMATE_TICKS + 1)
	assert_false(tab.rolling(), "a stale build rolls nothing")
	assert_eq(tab.level_label.text, "Potter", "a stale build: the new name")
	assert_false(tab.flashing(), "nor flashes")


# --- R6 ------------------------------------------------------------------------


func test_r6_cheap() -> void:
	var main: Main = _far_in()
	var sim: Simulation = main.simulation
	_kiln(sim, 1, 1, LEFT_048)
	var tab: WorksTab = await _open_works(main)
	_settle_tab(main)
	assert_eq(tab.state_label.text, "Firing a batch, done in 0:48", "(firing)")
	var worded: int = tab.worded
	for i: int in 30:
		_frame(main, GamePace.ticks_in(1.0), 1.0)
	assert_eq(sim.works.held(KILN), 1, "(still firing)")
	assert_eq(tab.worded, worded, "30 real seconds reword nothing")
	assert_eq(tab.state_label.text, "Firing a batch, done in 0:48", "the same countdown")
	for i: int in 20:
		_frame(main, GamePace.ticks_in(1.0), 1.0)
	assert_eq(tab.worded, worded + 1, "a real minute rewords it once")
	assert_eq(tab.state_label.text, "Firing a batch, done in 0:47", "a minute less")
	# Another tab: nothing worded, though the batch fires.
	main.hud.shop.set_page(ShopWindow.Page.PETS)
	_kiln(sim, 1, 1, 2)
	sim.party.set_resource(CLAY, 1_000)
	worded = tab.worded
	for i: int in 5:
		_frame(main, 1)
	assert_eq(sim.works.held(KILN), 0, "(the batch fired)")
	assert_eq(tab.worded, worded, "nothing worded on another tab")
	main.hud.shop.set_page(ShopWindow.Page.WORKS)
	_settle_tab(main)
	assert_eq(tab.state_label.text, "Idle", "brought up to date as it shows")
	# Closed: nothing worded.
	main.ui.windows.close_window(ShopWindow.ID)
	_kiln(sim, 1, 1, 2)
	worded = tab.worded
	for i: int in 5:
		_frame(main, 1)
	assert_eq(tab.worded, worded, "nothing worded while the Camp is closed")
	main.ui.windows.open_window(ShopWindow.ID)
	_settle_tab(main)
	assert_eq(tab.state_label.text, "Idle", "brought up to date as it opens")
