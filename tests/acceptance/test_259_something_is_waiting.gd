extends MainFixture
## Acceptance tests for specs/259-something-is-waiting/spec.md, one per requirement.
##
## A game is given what waits (a hero back, the kiln idle, firebrick for a stage) as a save holds
## it and loaded, or has it come about through the simulation's own steps, so the Camp hears the
## events; the report's lines come from a replay of the real simulation.

const SEED: int = 7
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const CLAY: StringName = &"clay"
const EMBERS: StringName = &"embers"
const FIREBRICK: StringName = &"firebrick"
const CLAYPITS: StringName = &"claypits"
const EMBER_DEEP: StringName = &"ember_deep"
const SHORT: StringName = &"short_trip"
## Ticks in a real hour at the game's pace.
const AN_HOUR: int = 3600 * 15
## The kiln in a case of R1: not built, built and idle, built and firing.
const NONE: int = 0
const IDLE: int = 1
const FIRING: int = 2
## The state hash of a new game of [constant SEED] with two heroes benched, one sent gathering,
## and the kiln firing, after [constant AN_HOUR] ticks: recorded on dev before this spec.
## Re-recorded by spec 298, whose guardians have a move of their own and lighter strikes.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
const HOUR_HASH: int = 2804428970


## A [Works] that counts the questions the Camp's count asks of it: other views of the works may
## ask theirs on an open frame.
class CountedWorks:
	extends Works

	var asked: int = 0

	func can_queue(workshop_id: StringName) -> bool:
		asked += 1
		return super(workshop_id)

	func idle(workshop_id: StringName) -> bool:
		asked += 1
		return super(workshop_id)

	func can_raise(great_work_id: StringName) -> bool:
		asked += 1
		return super(great_work_id)


## The kiln as content holds, put back after a test that quickened it.
var _kiln_def: WorkshopDef = Content.workshop(KILN)


func after_each() -> void:
	_put_content(Content.Kind.WORKSHOPS, KILN, _kiln_def)
	super()


# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] with a ranger and a bard on the bench at level 50, the Claypits
## and Ember Deep open, holding no gold, clay or embers; stepped once.
static func _game() -> Simulation:
	var sim := Simulation.new(SEED)
	for class_id: StringName in [&"ranger", &"bard"]:
		var hero := Hero.new(10 + sim.party.bench.size(), Content.hero_class(class_id))
		hero.upgrades = sim.upgrades
		hero.level = 50
		hero.xp = Hero.xp_for_level(50)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		sim.party.artifacts.append(class_id)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.expedition.travel.open[EMBER_DEEP] = true
	sim.step()
	sim.drain_events()
	sim.party.gold = 0
	_clay(sim, false)
	return sim


## [param sim]'s party holding one batch's clay and embers, or none.
static func _clay(sim: Simulation, one_batch: bool) -> void:
	sim.party.set_resource(CLAY, 400 if one_batch else 0)
	sim.party.set_resource(EMBERS, 150 if one_batch else 0)


## Bench hero [param index] of [param sim] back from the Claypits with a haul of 60, or out
## [param left] ticks from back.
static func _trip(sim: Simulation, index: int, left: int = 0) -> void:
	var id: int = sim.party.bench[index].id
	sim.gathering.restore(id, CLAYPITS, SHORT, left, 60, left == 0)


## What the Camp's tag counted before this spec: the upgrades it can pay for, the classes it can
## recruit and the pets new.
static func _counted_before(shop: ShopWindow, sim: Simulation) -> int:
	return shop.affordable_count() + RosterTab.recruitable(sim) + shop.pets.unseen()


## The Camp of [param main] open on [param page], laid out.
func _open_on(main: Main, page: ShopWindow.Page) -> ShopWindow:
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(page)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return shop


## [param tag] shows [param count] at its tab's top right corner, or does not show at 0.
func _marker(tag: UiBadge, tab: UiButton, count: int, what: String) -> void:
	assert_not_null(tag, "%s: a marker" % what)
	if tag == null:
		return
	assert_eq(tag.is_visible_in_tree(), count > 0, "%s: shows while above 0" % what)
	if count == 0:
		return
	assert_eq(tag.count, count, "%s: its number" % what)
	var on: Rect2 = tag.get_global_rect()
	var corner: Vector2 = Vector2(tab.get_global_rect().end.x, tab.get_global_rect().position.y)
	assert_true(Rect2(on.position, on.size).grow(0.5).has_point(corner), "%s: on its corner" % what)


## The kiln's batches made a minute long at every level, so a replay of minutes fires several.
static func _quick_kiln() -> void:
	var quick: WorkshopDef = Content.workshop(KILN).duplicate()
	var minutes: Array[int] = []
	minutes.resize(quick.levels())
	minutes.fill(1)
	quick.level_minutes = minutes
	_put_content(Content.Kind.WORKSHOPS, KILN, quick)


## The report's rows of a replay of [param seconds] of [param sim], run to its end.
static func _replayed(sim: Simulation, seconds: float) -> Array[AwayStory.Row]:
	var replay := AwayReplay.new(sim, seconds)
	while not replay.run(1_000_000_000):
		pass
	return AwayStory.rows(replay.report, sim.party)


static func _row_texts(rows: Array[AwayStory.Row]) -> Array[String]:
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	return texts


# --- R1 ------------------------------------------------------------------------


func test_r1_the_camp_button_counts_what_waits() -> void:
	# Each case: [what, a hero back, the kiln (none, idle or firing), its batch's clay, firebrick in
	# store, the count added]. Firebrick is kept only once something is built, as the kiln makes it.
	var cases: Array[Array] = [
		["nothing", false, NONE, false, 0, 0],
		["a hero back", true, NONE, false, 0, 1],
		["an idle kiln short of clay", false, IDLE, false, 0, 0],
		["an idle kiln with its clay", false, IDLE, true, 0, 1],
		["a stage that can be paid, the kiln firing with its clay", false, FIRING, true, 20, 1],
		["all three", true, IDLE, true, 20, 3],
	]
	for case: Array in cases:
		var what: String = case[0]
		var saved: Simulation = _game()
		var back: bool = case[1]
		var kiln: int = case[2]
		var clay: bool = case[3]
		var firebrick: int = case[4]
		if back:
			_trip(saved, 0)
		if kiln != NONE:
			var held: int = 1 if kiln == FIRING else 0
			saved.works.restore_workshop(KILN, 1, held, 1000, 0)
		_clay(saved, clay)
		saved.works.restore_material(FIREBRICK, firebrick)
		var main: Main = _main_of(saved)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var added: int = case[5]
		assert_eq(shop.heroes_waiting() + shop.works_waiting(), added, "%s: waits" % what)
		assert_eq(shop.badge(), _counted_before(shop, sim) + added, "%s: the count" % what)
		assert_eq(
			main.ui.windows.window(ShopWindow.ID).badge, shop.badge(), "%s: on the button" % what
		)
		if what == "all three":
			await _open_on(main, ShopWindow.Page.UPGRADES)
			assert_eq(shop.badge(), 0, "open: no count")
			assert_eq(main.ui.windows.window(ShopWindow.ID).badge, 0, "open: none on the button")
			main.ui.windows.close_window(ShopWindow.ID)
			_frame(main, 0)
			assert_eq(shop.badge(), _counted_before(shop, sim) + added, "closed again: counted")
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_tab_is_marked() -> void:
	var saved: Simulation = _game()
	_trip(saved, 0, 1)
	_trip(saved, 1, 2)
	saved.works.restore_workshop(KILN, 1, 1, 1, 0)
	saved.works.restore_material(FIREBRICK, 10)
	var main: Main = _main_of(saved)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _open_on(main, ShopWindow.Page.UPGRADES)
	var heroes_tab: UiButton = shop.tab_buttons[ShopWindow.Page.HEROES]
	var works_tab: UiButton = shop.tab_buttons[ShopWindow.Page.WORKS]
	_marker(shop.tabs.tags[ShopWindow.Page.HEROES], heroes_tab, 0, "Heroes, both out")
	_marker(shop.tabs.tags[ShopWindow.Page.WORKS], works_tab, 0, "Works, the kiln firing")
	# One back, then the other, by the simulation's clock; the batch fires with clay for the next,
	# and its firebrick, with the 10 held, pays for the Footing.
	_clay(sim, true)
	_frame(main, 1)
	await _frames()
	assert_eq(sim.gathering.waiting(), 1, "(one back)")
	assert_true(sim.works.idle(KILN), "(the kiln idle)")
	_marker(shop.tabs.tags[ShopWindow.Page.HEROES], heroes_tab, 1, "Heroes, one back")
	_marker(
		shop.tabs.tags[ShopWindow.Page.WORKS], works_tab, 2, "Works, the kiln idle and the Footing"
	)
	_frame(main, 1)
	await _frames()
	_marker(shop.tabs.tags[ShopWindow.Page.HEROES], heroes_tab, 2, "Heroes, two back")
	# None on the tab shown: what waits is lit on it.
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	_marker(shop.tabs.tags[ShopWindow.Page.HEROES], heroes_tab, 0, "Heroes, shown")
	shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	await _frames()
	_marker(shop.tabs.tags[ShopWindow.Page.WORKS], works_tab, 0, "Works, shown")
	shop.set_page(ShopWindow.Page.UPGRADES)
	# The stage raised: one; a batch queued: none.
	sim.works.raise(BEACON)
	_frame(main, 1)
	await _frames()
	assert_eq(sim.works.stage(BEACON), 1, "(the Footing built)")
	_marker(shop.tabs.tags[ShopWindow.Page.WORKS], works_tab, 1, "Works, the kiln idle")
	sim.works.queue(KILN)
	_frame(main, 1)
	await _frames()
	assert_false(sim.works.idle(KILN), "(a batch firing)")
	_marker(shop.tabs.tags[ShopWindow.Page.WORKS], works_tab, 0, "Works, nothing waits")
	# Collected: gone.
	for hero: Hero in sim.party.bench:
		sim.gathering.collect(hero.id)
	_frame(main, 1)
	await _frames()
	_marker(shop.tabs.tags[ShopWindow.Page.HEROES], heroes_tab, 0, "Heroes, collected")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_away_report_tells_the_works() -> void:
	var gold: StringName = UiColours.GOLD
	# Minutes, the kiln quickened: two heroes back, two batches fired, the kiln idle with clay to
	# spare and the Tower (120) paid for by the 100 held and the twenty made.
	_quick_kiln()
	var sim: Simulation = _game()
	_trip(sim, 0, 100)
	_trip(sim, 1, 200)
	sim.works.restore_workshop(KILN, 2, 2, 100, 0)
	sim.works.great.restore(BEACON, 1)
	sim.works.restore_material(FIREBRICK, 100)
	sim.party.set_resource(CLAY, 100_000)
	sim.party.set_resource(EMBERS, 100_000)
	var rows: Array[AwayStory.Row] = _replayed(sim, 120.0)
	var texts: Array[String] = _row_texts(rows)
	assert_true(texts.has("2 heroes came back from gathering."), "the trips: %s" % [texts])
	assert_true(texts.has("The kiln fired 2 batches: 20 firebrick."), "the batches: %s" % [texts])
	assert_eq(
		texts.slice(-2),
		["The kiln stands idle.", "The Beacon's Tower can be built."],
		"what waits, last"
	)
	assert_eq(rows[-2].tone, gold, "the kiln in gold")
	assert_eq(rows[-1].tone, gold, "the stage in gold")
	# One of each: the singular.
	var one: Simulation = _game()
	_trip(one, 0, 100)
	one.works.restore_workshop(KILN, 1, 1, 100, 0)
	one.works.restore_material(FIREBRICK, 10)
	texts = _row_texts(_replayed(one, 60.0))
	assert_true(texts.has("A hero came back from gathering."), "one trip: %s" % [texts])
	assert_true(texts.has("The kiln fired a batch: 10 firebrick."), "one batch: %s" % [texts])
	assert_true(texts.has("The Beacon's Footing can be built."), "the Footing: %s" % [texts])
	assert_false(texts.has("The kiln stands idle."), "no clay: the kiln does not wait")
	# Neither: no line, and none in gold but the talents a hero may have earned meanwhile.
	var none: Simulation = _game()
	rows = _replayed(none, 60.0)
	for row: AwayStory.Row in rows:
		for word: String in ["gathering", "kiln", "Beacon"]:
			assert_false(row.text().contains(word), "nothing to say: %s" % row.text())
		if not row.text().contains("talent point"):
			assert_ne(row.tone, gold, "no gold row: %s" % row.text())


# --- R4 ------------------------------------------------------------------------


func test_r4_it_follows_the_simulation_and_is_cheap() -> void:
	# A save loaded with a hero back: counted on the first frame.
	var saved: Simulation = _game()
	_trip(saved, 0)
	var main: Main = _main_of(saved)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	assert_eq(shop.heroes_waiting(), 1, "the hero back, as it loads")
	assert_eq(shop.badge(), _counted_before(shop, sim) + 1, "on the button")
	assert_eq(main.ui.windows.window(ShopWindow.ID).badge, shop.badge(), "shown")
	# The count asks the works nothing on still frames, closed or open. Open, other views of the
	# works may ask their own: there the times it was worked out are what count.
	var spy := CountedWorks.new(sim.party, sim.expedition)
	spy.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works = spy
	var counted: int = shop.waits.counted
	for i: int in 60:
		_frame(main, 0)
	assert_eq(spy.asked, 0, "60 still frames, closed: the works asked nothing")
	assert_eq(shop.waits.counted, counted, "60 still frames, closed: nothing worked out")
	await _open_on(main, ShopWindow.Page.HEROES)
	counted = shop.waits.counted
	for i: int in 60:
		_frame(main, 0)
	assert_eq(shop.waits.counted, counted, "60 still frames, open: nothing worked out")
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	spy.asked = 0
	# An event that can move a count: asked, and counted.
	_clay(sim, true)
	var event := SimEvent.new(SimEvent.Kind.BATCH_FIRED, sim.tick, 0, -1, 10)
	sim._events.append(event)
	_frame(main, 0)
	assert_gt(spy.asked, 0, "a batch fired: the works asked")
	assert_gt(shop.waits.counted, counted, "and what waits worked out")
	assert_eq(shop.works_waiting(), 1, "the idle kiln counted")
	assert_eq(shop.badge(), _counted_before(shop, sim) + 2, "on the button")
	# A clay gained is heard too.
	_clay(sim, false)
	sim._events.append(SimEvent.new(SimEvent.Kind.BATCH_QUEUED, sim.tick, 0, -1, 0))
	_frame(main, 0)
	assert_eq(shop.works_waiting(), 0, "(short of clay)")
	_clay(sim, true)
	var clay: int = Content.resource_ids().find(CLAY)
	sim._events.append(SimEvent.new(SimEvent.Kind.RESOURCE_GAINED, sim.tick, -1, clay, 400))
	_frame(main, 0)
	assert_eq(shop.works_waiting(), 1, "clay gained: counted")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_counted_changes() -> void:
	var sim: Simulation = _game()
	_trip(sim, 0, 1000)
	sim.works.restore_workshop(KILN, 1, 1, 1000, 0)
	_clay(sim, true)
	for i: int in AN_HOUR:
		sim.step()
	# The trip's find and tale, which a trip back holds now, set aside.
	var id: int = sim.party.bench[0].id
	sim.gathering.restore(id, CLAYPITS, SHORT, 0, sim.gathering.haul_of(id), true)
	assert_eq(sim.state_hash(), HOUR_HASH, "an hour's state hash is today's")
