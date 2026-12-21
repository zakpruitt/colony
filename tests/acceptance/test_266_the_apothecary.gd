extends MainFixture
## Acceptance tests for specs/266-the-apothecary/spec.md, one per requirement.
##
## Each workshop is given the state a test needs through [method Works.restore_workshop], as a
## save would give it, its area opened by hand; the Camp is opened and played a frame at a time.

const APOTHECARY: StringName = &"apothecary"
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const OLD_CRYPT: StringName = &"old_crypt"
const EMBER_DEEP: StringName = &"ember_deep"
const GLOWCAPS: StringName = &"glowcaps"
const OLD_BONES: StringName = &"old_bones"
const CLAY: StringName = &"clay"
const EMBERS: StringName = &"embers"
const TONIC: StringName = &"tonic"
const FIREBRICK: StringName = &"firebrick"
const LEVELS: Array[String] = ["Apothecary", "Drying rack", "Herbalist", "Cellar"]
const GIVES: Array[String] = [
	"Brews one batch at a time", "Holds 2 batches", "A batch takes 1:30", "Holds 4 batches"
]
const PRICES: Array[String] = ["3,000", "40,000", "250,000", "900,000"]
## Game minutes of a batch at the apothecary's first level, in ticks.
const BATCH_TICKS: int = 180 * 60 * Simulation.TICKS_PER_SECOND
## Ticks of a batch with 48 real minutes and 40 seconds left: "0:48".
const LEFT_048: int = roundi((48 * 60 + 40) * GamePace.TICKS_A_SECOND)

## The workshops as content holds them, put back after a test that quickened them.
var _workshops: Array[WorkshopDef] = [Content.workshop(APOTHECARY), Content.workshop(KILN)]


func after_each() -> void:
	_put_content(Content.Kind.WORKSHOPS, APOTHECARY, _workshops[0])
	_put_content(Content.Kind.WORKSHOPS, KILN, _workshops[1])
	super()


# --- Helpers -------------------------------------------------------------------


## A main scene in [param room], played on far enough that an event can be too old to animate,
## caught up, the party holding no gold and none of the four resources the workshops take; the
## areas in [param open] opened.
func _works_game(room: Vector2i, open: Array[StringName]) -> Main:
	var main: Main = _main(room)
	for i: int in World.ANIMATE_TICKS * 3:
		main.simulation.step()
	_frame(main, 1)
	_frame(main, 1)
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	for id: StringName in [GLOWCAPS, OLD_BONES, CLAY, EMBERS]:
		sim.party.set_resource(id, 0)
	for area: StringName in open:
		sim.expedition.travel.open[area] = true
	return main


## The Camp of [param main] open on its Works tab, laid out.
func _open_tab(main: Main) -> WorksTab:
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main.hud.shop.works


## The texts of [param tab]'s row, as its buttons stand.
static func _row_texts(tab: WorksTab) -> Array[String]:
	var texts: Array[String] = []
	for button: UiButton in tab.work_buttons:
		if button.is_visible_in_tree():
			texts.append(button.text)
	return texts


## The button of [param work] in [param tab]'s row; null when it is not offered.
static func _button_of(tab: WorksTab, work: StringName) -> UiButton:
	var at: int = tab.works_offered().find(work)
	return tab.work_buttons[at] if at >= 0 else null


static func _away_texts(rows: Array[AwayStory.Row]) -> Array[String]:
	var texts: Array[String] = []
	for row: AwayStory.Row in rows:
		texts.append(row.text())
	return texts


# --- R1 ------------------------------------------------------------------------


func test_r1_the_apothecary() -> void:
	var def: WorkshopDef = Content.workshop(APOTHECARY)
	assert_not_null(def, "the apothecary is content")
	if def == null:
		return
	assert_eq(def.validate(), PackedStringArray(), "it validates")
	var tonic: MaterialDef = Content.material(TONIC)
	assert_not_null(tonic, "tonics are content")
	if tonic != null:
		assert_eq([tonic.display_name, tonic.plural], ["Tonic", "tonics"], "its names")
		assert_eq(tonic.validate(), PackedStringArray(), "and it validates")
	assert_eq(def.display_name, "Apothecary", "its name")
	assert_eq(def.opened_by, OLD_CRYPT, "opened by the Old Crypt")
	assert_eq(def.inputs, {GLOWCAPS: 40, OLD_BONES: 40} as Dictionary[StringName, int], "a batch")
	assert_eq([def.output, def.amount], [TONIC, 6], "makes 6 tonics")
	assert_eq(def.level_names, LEVELS, "its levels")
	assert_eq(def.level_gold, [3000, 40000, 250000, 900000] as Array[int], "their gold")
	assert_eq(def.level_holds, [1, 2, 2, 4] as Array[int], "the batches held")
	assert_eq(def.level_minutes, [180, 180, 135, 135] as Array[int], "game minutes a batch")
	assert_eq(def.finish_at, [25, 100, 400] as Array[int], "its finish")
	assert_eq(Content.workshop_ids(), [APOTHECARY, KILN] as Array[StringName], "two workshops")
	# Before the Old Crypt opens it cannot be built, whatever the gold.
	var sim := Simulation.new(7)
	sim.party.gold = 10_000
	assert_false(sim.works.can_build(APOTHECARY), "closed: cannot be built")
	sim.works.build(APOTHECARY)
	sim.step()
	assert_eq(sim.works.level(APOTHECARY), 0, "closed: a build asks nothing")
	# Opened: built, queued and stepped a batch's length.
	sim.expedition.travel.open[OLD_CRYPT] = true
	sim.works.build(APOTHECARY)
	sim.step()
	assert_eq(sim.works.level(APOTHECARY), 1, "open: built")
	assert_eq(sim.party.gold, 7_000, "for 3,000 gold")
	sim.party.set_resource(GLOWCAPS, 100)
	sim.party.set_resource(OLD_BONES, 100)
	sim.works.queue(APOTHECARY)
	sim.step()
	assert_eq(sim.works.held(APOTHECARY), 1, "a batch brewing")
	assert_eq(sim.party.resource(GLOWCAPS), 60, "40 fewer glowcaps")
	assert_eq(sim.party.resource(OLD_BONES), 60, "40 fewer old bones")
	for i: int in BATCH_TICKS:
		sim.works.apply(sim.tick)
	assert_eq(sim.works.material(TONIC), 6, "180 game minutes on: 6 tonics")
	assert_eq(sim.works.fired(APOTHECARY), 1, "one batch brewed")
	assert_eq(sim.works.material(FIREBRICK), 0, "the kiln made nothing")


# --- R2 ------------------------------------------------------------------------


func test_r2_its_own_words() -> void:
	var kiln: WorkshopDef = Content.workshop(KILN)
	var apothecary: WorkshopDef = Content.workshop(APOTHECARY)
	assert_eq([kiln.working, kiln.worked, kiln.works], ["Firing", "fired", "Fires"], "the kiln's")
	assert_eq(
		[apothecary.working, apothecary.worked, apothecary.works],
		["Brewing", "brewed", "Brews"],
		"the apothecary's"
	)
	assert_eq(
		WorkshopPanel.state_text(apothecary, 1, LEFT_048),
		"Brewing a batch, done in 0:48",
		"the apothecary's state"
	)
	assert_eq(
		WorkshopPanel.state_text(kiln, 2, LEFT_048),
		"Firing a batch, done in 0:48, 1 more waiting",
		"the kiln's, as today"
	)
	assert_eq(WorkshopPanel.state_text(apothecary, 0, 0), "Idle", "idle")
	assert_eq(WorkshopPanel.gives_text(apothecary, 1), "Brews one batch at a time", "level 1")
	assert_eq(WorkshopPanel.gives_text(kiln, 1), "Fires one batch at a time", "the kiln's level 1")
	assert_eq(WorkshopPanel.made_text(apothecary, 12), "Batches brewed: 12", "the count")
	assert_eq(WorkshopPanel.made_text(kiln, 1234), "Batches fired: 1,234", "the kiln's count")
	assert_eq(
		AwayStory.made_line(apothecary, 3, 18),
		"The apothecary brewed 3 batches: 18 tonics.",
		"the away line"
	)
	assert_eq(
		AwayStory.made_line(kiln, 1, 10), "The kiln fired a batch: 10 firebrick.", "the kiln's"
	)
	# On the tab: the state and the count in the apothecary's words.
	var main: Main = _works_game(ROOM_LARGE, [OLD_CRYPT])
	main.simulation.works.restore_workshop(APOTHECARY, 1, 1, LEFT_048, 12)
	var tab: WorksTab = await _open_tab(main)
	tab.choose(APOTHECARY)
	_frame(main, 0)
	var panel: WorkshopPanel = tab.workshop_panel(APOTHECARY)
	assert_eq(panel.state_label.text, "Brewing a batch, done in 0:48", "the state shown")
	assert_eq(panel.made_label.text, "Batches brewed: 12", "the count shown")
	# An empty word does not validate.
	for word: String in ["working", "worked", "works"]:
		var bare: WorkshopDef = kiln.duplicate()
		bare.set(word, "")
		var problems: PackedStringArray = bare.validate()
		assert_eq(problems.size(), 1, "an empty %s: one problem" % word)
		assert_true(problems.size() > 0 and problems[0].begins_with(word), "it names %s" % word)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_row_to_choose() -> void:
	var main: Main = _works_game(ROOM_LARGE, [EMBER_DEEP])
	var sim: Simulation = main.simulation
	var tab: WorksTab = await _open_tab(main)
	var shop: ShopWindow = main.hud.shop
	# The Beacon is not offered before the kiln is built.
	assert_eq(tab.works_offered(), [APOTHECARY, KILN] as Array[StringName], "two works")
	assert_eq(_row_texts(tab), ["Apothecary", "Kiln"] as Array[String], "two buttons")
	tab.choose(BEACON)
	assert_ne(tab.chosen(), BEACON, "the Beacon cannot be chosen unseen")
	sim.works.restore_workshop(KILN, 1, 1, 1000, 0)
	_frame(main, 0)
	await _frames()
	assert_eq(tab.works_offered(), [APOTHECARY, KILN, BEACON] as Array[StringName], "three")
	assert_eq(_row_texts(tab), ["Apothecary", "Kiln", "The Beacon"] as Array[String], "in order")
	assert_eq(tab.work_buttons.size(), 3, "a button a work")
	# The underline moves with a click.
	var row: Control = tab.work_buttons[0].get_parent() as Control
	for work: StringName in [APOTHECARY, BEACON, KILN]:
		_click(main, _button_of(tab, work))
		_frame(main, 0)
		assert_eq(tab.chosen(), work, "%s: chosen by a click" % work)
		for i: int in tab.work_buttons.size():
			var lit: bool = tab.works_offered()[i] == work
			assert_eq(tab.work_buttons[i].lit, lit, "%s: only its button underlined" % work)
			assert_true(tab.work_buttons[i].quiet, "a quiet button")
	assert_lt(
		row.get_global_rect().position.y, tab.workshop_panel(KILN).get_global_rect().position.y
	)
	# A closed area's workshop is faint, and still chosen by a click.
	var apothecary: UiButton = _button_of(tab, APOTHECARY)
	await _frames()
	assert_eq(apothecary.text_drawn, UiColours.colour(UiColours.FAINT), "the Old Crypt closed")
	assert_ne(_button_of(tab, KILN).text_drawn, UiColours.colour(UiColours.FAINT), "the kiln")
	_click(main, apothecary)
	assert_eq(tab.chosen(), APOTHECARY, "faint, still chosen")
	# A tag on a work that waits, with 1; none on one that does not.
	sim.works.restore_workshop(KILN, 1, 1, 1, 0)
	sim.party.set_resource(CLAY, 1000)
	sim.party.set_resource(EMBERS, 1000)
	_frame(main, 1)
	assert_true(sim.works.idle(KILN), "(the kiln's batch done, it stands idle)")
	await _frames()
	_frame(main, 0)
	var kiln_tag: UiBadge = tab.tag_of(KILN)
	assert_true(kiln_tag.is_visible_in_tree(), "the idle kiln is tagged")
	assert_eq(kiln_tag.count, 1, "with 1")
	var corner := Vector2(
		_button_of(tab, KILN).get_global_rect().end.x,
		_button_of(tab, KILN).get_global_rect().position.y
	)
	assert_true(kiln_tag.get_global_rect().grow(0.5).has_point(corner), "at its corner")
	assert_false(tab.tag_of(APOTHECARY).is_visible_in_tree(), "the apothecary is not")
	assert_false(tab.tag_of(BEACON).is_visible_in_tree(), "nor the Beacon")
	# Which work the tab opens on: the first that waits ...
	shop.set_page(ShopWindow.Page.UPGRADES)
	_frame(main, 0)
	shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	assert_eq(tab.chosen(), KILN, "the first work that waits")
	# ... else the work it last showed ...
	tab.choose(APOTHECARY)
	shop.set_page(ShopWindow.Page.UPGRADES)
	sim.works.queue(KILN)
	_frame(main, 1)
	assert_false(sim.works.idle(KILN), "(the kiln no longer waits)")
	shop.set_page(ShopWindow.Page.WORKS)
	_frame(main, 0)
	assert_eq(tab.chosen(), APOTHECARY, "the work it last showed")
	main.free()
	# ... else the first workshop whose area is open ...
	main = _works_game(ROOM_LARGE, [EMBER_DEEP])
	tab = await _open_tab(main)
	assert_eq(tab.chosen(), KILN, "the first workshop open")
	main.free()
	# ... else the first.
	main = _works_game(ROOM_LARGE, [])
	tab = await _open_tab(main)
	assert_eq(tab.chosen(), APOTHECARY, "the first")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_workshops_panel() -> void:
	var main: Main = _works_game(ROOM_LARGE, [])
	var sim: Simulation = main.simulation
	var tab: WorksTab = await _open_tab(main)
	tab.choose(APOTHECARY)
	_frame(main, 0)
	var panel: WorkshopPanel = tab.workshop_panel(APOTHECARY)
	assert_true(panel.is_visible_in_tree(), "its panel shows")
	assert_false(tab.workshop_panel(KILN).is_visible_in_tree(), "the kiln's does not")
	# Closed.
	_says(panel.heading, "Apothecary", UiColours.FAINT, "closed: its name")
	_says(panel.state_label, "Opens with the Old Crypt", UiColours.SOFT, "closed: the line")
	assert_false(panel.queue_button.is_visible_in_tree(), "closed: no button")
	# Open, not built.
	sim.expedition.travel.open[OLD_CRYPT] = true
	sim.party.set_resource(GLOWCAPS, 12)
	_frame(main, 0)
	var recipe: Array[Label] = panel.recipe_labels
	assert_eq(recipe.size(), 5, "glowcaps and their have, old bones and theirs, the tonics")
	_says(panel.heading, "Apothecary", UiColours.BONE, "open: the heading")
	_says(recipe[0], "40 glowcaps", UiColours.SOFT, "short: the glowcaps")
	_says(recipe[1], "(have 12)", UiColours.FAINT, "short: the glowcaps held")
	_says(recipe[2], "40 old bones", UiColours.SOFT, "short: the old bones")
	_says(recipe[3], "(have 0)", UiColours.FAINT, "short: the old bones held")
	_says(recipe[4], "6 tonics", UiColours.BONE, "what a batch makes")
	_says(panel.time_label, "2:00", UiColours.SOFT, "a batch's time")
	_says(panel.state_label, "Not built", UiColours.SOFT, "not built")
	assert_eq(panel.queue_button.text, WorkshopPanel.QUEUE, "the button")
	assert_true(panel.queue_button.disabled, "off")
	_says(panel.reason_label, "Build the apothecary first", UiColours.SOFT, "why: not built")
	for i: int in LEVELS.size():
		var level_row: Control = panel.level_rows[i]
		_says(level_row.find_child("Name", true, false) as Label, LEVELS[i], UiColours.BONE, "name")
		_says(
			level_row.find_child("Gives", true, false) as Label, GIVES[i], UiColours.SOFT, "gives"
		)
	assert_eq(panel.level_buttons[0].text, PRICES[0], "the first level's price")
	_says(panel.store_label, "In store: 0 tonics", UiColours.BONE, "the store")
	_says(panel.made_label, "Batches brewed: 0", UiColours.SOFT, "the batches made")
	# Built, short, full.
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.party.set_resource(GLOWCAPS, 12)
	sim.party.set_resource(OLD_BONES, 100)
	_frame(main, 0)
	_says(panel.level_label, "Apothecary", UiColours.SOFT, "built: its level")
	_says(panel.reason_label, "Needs 28 more glowcaps", UiColours.SOFT, "why: short")
	sim.works.restore_workshop(APOTHECARY, 1, 1, LEFT_048, 0)
	_frame(main, 0)
	_says(panel.reason_label, "The apothecary is full", UiColours.SOFT, "why: full")
	_says(panel.state_label, "Brewing a batch, done in 0:48", UiColours.BONE, "brewing")
	for level: int in range(1, 5):
		sim.works.restore_workshop(APOTHECARY, level, 0, 0, 12)
		sim.works.restore_material(TONIC, 18)
		sim.party.gold = 1_000_000
		_frame(main, 0)
		_says(panel.level_label, LEVELS[level - 1], UiColours.SOFT, "level %d" % level)
		for i: int in LEVELS.size():
			var tick: CheckMark = panel.level_rows[i].find_child("Check", true, false) as CheckMark
			assert_eq(tick.is_visible_in_tree(), i < level, "level %d: ticks" % level)
			if i == level:
				assert_eq(panel.level_buttons[i].text, PRICES[i], "level %d: next price" % level)
				assert_true(panel.level_buttons[i].offers, "level %d: offers" % level)
	_says(panel.store_label, "In store: 18 tonics", UiColours.BONE, "the store")
	_says(panel.made_label, "Batches brewed: 12", UiColours.SOFT, "the batches made")
	# A queue by click steps the apothecary and leaves the kiln as it was.
	sim.expedition.travel.open[EMBER_DEEP] = true
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.party.set_resource(GLOWCAPS, 100)
	sim.party.set_resource(OLD_BONES, 100)
	sim.party.set_resource(CLAY, 1000)
	sim.party.set_resource(EMBERS, 1000)
	_frame(main, 0)
	await _frames()
	_click_on(main, panel.queue_button)
	_frame(main, 1)
	assert_eq(sim.works.held(APOTHECARY), 1, "the apothecary brews")
	assert_eq(sim.works.held(KILN), 0, "the kiln as it was")
	assert_eq(sim.party.resource(CLAY), 1000, "its clay untouched")
	# A kiln batch done while the apothecary shows flashes nothing.
	sim.works.restore_workshop(KILN, 1, 1, 1, 0)
	_frame(main, 1)
	assert_eq(sim.works.material(FIREBRICK), 10, "(the kiln's batch done)")
	assert_false(panel.flashing(), "the apothecary's store does not flash")
	assert_false(tab.workshop_panel(KILN).flashing(), "nor the kiln's, unseen")
	# One of its own does.
	sim.works.restore_workshop(APOTHECARY, 1, 1, 1, 0)
	_frame(main, 1)
	assert_true(panel.flashing(), "its own batch flashes its store")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_great_works_panel() -> void:
	var main: Main = _works_game(ROOM_SMALL, [EMBER_DEEP])
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.great.restore(BEACON, 1)
	sim.works.restore_material(FIREBRICK, 30)
	var tab: WorksTab = await _open_tab(main)
	tab.choose(BEACON)
	_frame(main, 0)
	await _frames()
	var panel: GreatWorkPanel = tab.great_work_panel(BEACON)
	assert_true(panel.is_visible_in_tree(), "the Beacon's panel shows")
	for id: StringName in [APOTHECARY, KILN]:
		assert_false(tab.workshop_panel(id).is_visible_in_tree(), "%s's does not" % id)
	_says(panel.heading, "The Beacon", UiColours.BONE, "its heading")
	_says(panel.stage_label, "stage 1 of 4", UiColours.SOFT, "the stages built")
	assert_eq(panel.stage_rows.size(), 4, "a row a stage")
	assert_eq(panel.stage_buttons[1].text, "120 firebrick", "the Tower's price")
	# Its line counts the kiln's batches.
	_says(panel.line, "Have 30 of 120 firebrick. 9 more batches.", UiColours.SOFT, "the line")
	sim.works.restore_material(FIREBRICK, 120)
	_frame(main, 0)
	await _frames()
	assert_eq(panel.line.text, "Ready to build.", "ready")
	_click_on(main, panel.stage_buttons[1])
	_frame(main, 1)
	assert_eq(sim.works.stage(BEACON), 2, "its button raises a stage")
	# Alone, no taller than the small room's tab.
	var shop: ShopWindow = main.hud.shop
	_frame(main, 0)
	await _frames()
	assert_lte(
		tab.get_combined_minimum_size().y,
		shop.works_scroll.custom_minimum_size.y,
		"nothing scrolls in the small room"
	)
	assert_false(shop.works_scroll.get_v_scroll_bar().visible, "no scroll bar")


# --- R6 ------------------------------------------------------------------------


func test_r6_what_waits() -> void:
	var saved := Simulation.new(7)
	for area: StringName in [OLD_CRYPT, EMBER_DEEP]:
		saved.expedition.travel.open[area] = true
	saved.step()
	saved.drain_events()
	saved.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	saved.works.restore_workshop(KILN, 1, 0, 0, 0)
	saved.works.restore_material(FIREBRICK, 20)
	for id: StringName in [GLOWCAPS, OLD_BONES, CLAY, EMBERS]:
		saved.party.set_resource(id, 1000)
	var main: Main = _main_of(saved)
	var shop: ShopWindow = main.hud.shop
	assert_eq(shop.works_waiting(), 3, "two idle workshops and a stage")
	var idle: Array[StringName] = []
	var payable: Array[StringName] = []
	WorksTab.waiting(main.simulation.works, idle, payable)
	assert_eq(idle, [APOTHECARY, KILN] as Array[StringName], "both idle, in content order")
	assert_eq(payable, [BEACON] as Array[StringName], "the Footing payable")
	await _open_tab(main)
	assert_eq(shop.works_tag.count, 3, "3 on the Works tab")
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	var count: int = (
		shop.affordable_count() + RosterTab.recruitable(main.simulation) + shop.pets.unseen() + 3
	)
	assert_eq(main.ui.windows.window(ShopWindow.ID).badge, count, "3 on the Camp button")
	main.free()
	# The away report: each workshop in its own words, then what waits in gold.
	var sim := Simulation.new(7)
	for area: StringName in [OLD_CRYPT, EMBER_DEEP]:
		sim.expedition.travel.open[area] = true
	sim.step()
	sim.drain_events()
	sim.works.restore_workshop(APOTHECARY, 4, 3, 10, 0)
	sim.works.restore_workshop(KILN, 4, 2, 10, 0)
	for id: StringName in [GLOWCAPS, OLD_BONES, CLAY, EMBERS]:
		sim.party.set_resource(id, 1000)
	for id: StringName in [APOTHECARY, KILN]:
		var def: WorkshopDef = Content.workshop(id).duplicate()
		var minutes: Array[int] = [1, 1, 1, 1]
		def.level_minutes = minutes
		_put_content(Content.Kind.WORKSHOPS, id, def)
	var replay := AwayReplay.new(sim, 600.0)
	while not replay.run(1_000_000_000):
		pass
	var rows: Array[AwayStory.Row] = AwayStory.rows(replay.report, sim.party)
	var texts: Array[String] = _away_texts(rows)
	var brewed: int = texts.find("The apothecary brewed 3 batches: 18 tonics.")
	var fired: int = texts.find("The kiln fired 2 batches: 20 firebrick.")
	assert_gt(brewed, -1, "the apothecary's line: %s" % [texts])
	assert_eq(fired, brewed + 1, "then the kiln's")
	var apothecary_idle: int = texts.find("The apothecary stands idle.")
	assert_gt(apothecary_idle, fired, "then the apothecary idle")
	assert_eq(texts[apothecary_idle + 1], "The kiln stands idle.", "then the kiln")
	assert_eq(rows[apothecary_idle].tone, UiColours.GOLD, "in gold")
	assert_eq(rows[apothecary_idle + 1].tone, UiColours.GOLD, "both in gold")
	assert_eq(rows[brewed].tone, &"", "what was made, not in gold")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_scenes_clicks() -> void:
	var main: Main = _works_game(ROOM_LARGE, [EMBER_DEEP, OLD_CRYPT])
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 1, 1, 1000, 0)
	sim.works.restore_workshop(APOTHECARY, 1, 1, 1000, 0)
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	shop.works.choose(APOTHECARY)
	var kiln: CampWorkshop = shop.campsite.kiln
	var beacon: CampBeacon = shop.campsite.beacon
	for case: Array in [[kiln.box, KILN], [beacon.box, BEACON], [kiln.box, KILN]]:
		var box: Control = case[0]
		var work: StringName = case[1]
		shop.set_page(ShopWindow.Page.UPGRADES)
		_frame(main, 0)
		await _frames()
		assert_true(box.is_visible_in_tree(), "(%s answers)" % box.name)
		_click(main, box)
		assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: the Works tab" % work)
		assert_eq(shop.works.chosen(), work, "%s: chosen" % work)


# --- R8 ------------------------------------------------------------------------


func test_r8_cost() -> void:
	var main: Main = _works_game(ROOM_LARGE, [EMBER_DEEP, OLD_CRYPT])
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 2, 1, 100_000, 0)
	sim.works.restore_workshop(APOTHECARY, 1, 1, 100_000, 0)
	sim.party.set_resource(CLAY, 1000)
	sim.party.set_resource(EMBERS, 1000)
	var tab: WorksTab = await _open_tab(main)
	tab.choose(APOTHECARY)
	_frame(main, 0)
	await _frames()
	var worded: int = tab.worded
	var changes: int = WindowText.changes
	for i: int in 60:
		_frame(main, 0)
	assert_eq(tab.worded, worded, "60 still frames word nothing")
	assert_eq(WindowText.changes, changes, "and change no label")
	# A batch queued at the kiln, not showing: nothing worded.
	sim.works.queue(KILN)
	_frame(main, 1)
	assert_eq(sim.works.held(KILN), 2, "(a second kiln batch)")
	for i: int in 5:
		_frame(main, 0)
	assert_eq(tab.worded, worded, "the work not showing is not worded")
	# Shown, it is.
	tab.choose(KILN)
	_frame(main, 0)
	assert_gt(tab.worded, worded, "shown, it words")
	assert_eq(tab.workshop_panel(KILN).held_label.text, "2 / 2", "up to date")
