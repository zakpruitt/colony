extends CampFixture
## Acceptance tests for specs/370-works-and-requests-show-what-is-there/spec.md, one per
## requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const REQUESTS: ShopWindow.Page = ShopWindow.Page.REQUESTS
const PLENTY: int = 100_000
## A share of a pixel that counts as none.
const CLOSE: float = 0.01
const HERE: StringName = &"mossy_hollow"
const ELSEWHERE: StringName = &"claypits"

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room] with every area open, both workshops at [param level] and
## idle, a batch's worth of every resource in the purse and no gold.
func _works_main(room: Vector2i, level: int = 1) -> Main:
	var main: Main = _both_built(0, 0, room)
	var sim: Simulation = main.simulation
	for id: StringName in [KILN, APOTHECARY]:
		sim.works.restore_workshop(id, level, 0, 0, 0)
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, PLENTY)
	sim.party.gold = 0
	return main


func _panel_of(main: Main, id: StringName) -> WorkshopPanel:
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop.works.workshop_panel(id)


## Every stage of great work [param id] built, or none.
static func _raise_all(sim: Simulation, id: StringName, built: bool = true) -> void:
	sim.works.great.restore(id, Content.great_work(id).stages() if built else 0)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_workshops_levels_read_as_levels() -> void:
	for room: Vector2i in ROOMS:
		for level: int in [1, 3]:
			var main: Main = _works_main(room, level)
			for id: StringName in [KILN, APOTHECARY]:
				var what: String = "%s, %s at %d" % [room, id, level]
				var panel: WorkshopPanel = await _panel_of(main, id)
				var stands: Rect2 = panel.level_label.get_global_rect()
				_says(panel.level_label, "level %d of 4" % level, UiColours.SOFT, what)
				var first: Rect2 = panel.level_rows[0].get_global_rect()
				assert_almost_eq(stands.position.x, first.position.x, CLOSE, what + ": its column")
				assert_lte(stands.end.y, first.position.y + CLOSE, what + ": over the levels")
				var beside: float = panel.heading.get_global_rect().get_center().y
				assert_almost_eq(stands.get_center().y, beside, 1.0, what + ": by the heading")
				for i: int in panel.level_rows.size():
					var at: String = "%s, level %d" % [what, i + 1]
					var row: Control = panel.level_rows[i]
					var later: bool = i > level
					var called: Label = row.find_child("Name", true, false) as Label
					var gives: Label = row.find_child("Gives", true, false) as Label
					assert_eq(
						[_colour(called), _colour(gives)],
						[
							UiColours.colour(UiColours.FAINT if later else UiColours.BONE),
							UiColours.colour(UiColours.FAINT if later else UiColours.SOFT)
						],
						at
					)
					var tick: CheckMark = row.find_child("Check", true, false) as CheckMark
					assert_eq(tick.is_visible_in_tree(), i < level, at + ": a tick once built")
					assert_eq(panel.level_buttons[i] != null, i == level, at + ": the next's price")
				var scroll: ScrollContainer = main.hud.shop.works_scroll
				assert_false(scroll.get_v_scroll_bar().visible, what + ": nothing to scroll")
				assert_true(
					scroll.get_global_rect().grow(CLOSE).encloses(panel.get_global_rect()),
					what + ": seen whole"
				)
			main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_bar_toward_a_new_look_says_so() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_main(room, 2)
		for id: StringName in [KILN, APOTHECARY]:
			var looks: Array[int] = Content.workshop(id).finish_at
			var said: Dictionary[int, String] = {
				0: "%d more batches change how it looks" % looks[0],
				looks[0] - 1: "1 more batch changes how it looks",
				looks[1]: "%d more batches change how it looks" % (looks[2] - looks[1]),
				looks[2]: "",
			}
			var tips: Dictionary[int, String] = {
				0: "%d more batches until it looks different in the Camp." % looks[0],
				looks[0] - 1: "1 more batch until it looks different in the Camp.",
				looks[1]:
				"%d more batches until it looks different in the Camp." % (looks[2] - looks[1]),
				looks[2]: "It has every look it can earn.",
			}
			for fired: int in said:
				var what: String = "%s, %s, %d made" % [room, id, fired]
				main.simulation.works.restore_workshop(id, 2, 0, 0, fired)
				var panel: WorkshopPanel = await _panel_of(main, id)
				var rows: WorkshopRows = panel.rows
				_says(rows.names[4], "Looks", UiColours.FAINT, what)
				var tip: String = main.hud.shop.tip.text_for(rows.contents[4])
				assert_eq(tip, tips[fired], what + ": its tip")
				var shown: Array[Label] = []
				_labels(rows.contents[4], shown)
				var earned: bool = said[fired].is_empty()
				assert_eq(rows.all_marks.is_visible_in_tree(), earned, what + ": its tick")
				assert_eq(rows.mark_bar.is_visible_in_tree(), not earned, what + ": its bar")
				if earned:
					assert_eq(shown.size(), 0, what + ": the tick alone")
					continue
				assert_eq(shown.size(), 1, what)
				_says(shown[0], said[fired], UiColours.SOFT, what)
				var bar: Rect2 = rows.mark_bar.get_global_rect()
				var words: Rect2 = shown[0].get_global_rect()
				var row: Rect2 = rows.contents[4].get_global_rect().grow(CLOSE)
				assert_gte(bar.size.x, 24.0, what + ": a bar to read")
				assert_gt(words.position.x, bar.end.x, what + ": beside it")
				assert_true(row.encloses(words), what + ": the words fit")
				var column: Control = panel.get_node("Columns/Left") as Control
				assert_almost_eq(column.size.x, float(WorkshopPanel.COLUMN_WIDE), CLOSE, what)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_trader_takes_no_room_before_he_can_come() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		sim.requests.open_board()
		var shop: ShopWindow = await _camp_on(main, REQUESTS)
		var trader: TraderTab = shop.trader
		var what: String = "%s" % room
		assert_true(shop.board.is_visible_in_tree(), what + ": the board")
		for part: Control in [trader, trader.coming, trader.line, trader.heading]:
			assert_false(part.is_visible_in_tree(), "%s: no %s yet" % [what, part.name])
		# An open area is not enough: the workshop that makes for a great work is.
		sim.expedition.travel.open[Content.workshop(APOTHECARY).opened_by] = true
		await _camp_on(main, REQUESTS)
		assert_false(trader.is_visible_in_tree(), what + ": nothing built")
		sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()
		assert_true(GreatWorkPanel.seen(Content.great_work(TREE), sim.works), "(the tree is seen)")
		assert_true(trader.coming.is_visible_in_tree(), what + ": who will come")
		_says(trader.line, TraderTab.UNKNOWN, UiColours.SOFT, what)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_request_cards_line_up() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		main.simulation.requests.open_board()
		var shop: ShopWindow = await _camp_on(main, REQUESTS)
		var notes: Array[BoardNote] = shop.board.notes
		var long: RequestDef = Content.request(&"empty_the_caches")
		# The middle card is for another area: its words take one line. The last is done.
		notes[0].show_request(long, HERE, 3, false, 1234, HERE)
		notes[1].show_request(long, ELSEWHERE, 3, false, 1234, HERE)
		notes[2].show_request(long, HERE, long.count, true, 1234, HERE)
		await _frames()
		await _frames()
		var lines: Array[int] = []
		for note: BoardNote in notes:
			lines.append(note.words.text.count("\n") + 1)
		assert_eq(lines, [2, 1, 2] as Array[int], "%s: (two lines, one and two)" % room)
		for note: BoardNote in notes:
			var what: String = "%s, card %d" % [room, note.place]
			assert_eq(note.size.y, notes[0].size.y, what + ": one height")
			for part: String in ["bar", "count_label", "pays", "pay_gold", "button"]:
				var at: Rect2 = (note.get(part) as Control).get_global_rect()
				var first: Rect2 = (notes[0].get(part) as Control).get_global_rect()
				assert_almost_eq(at.position.y, first.position.y, CLOSE, "%s: %s" % [what, part])
			assert_gte(
				note.bar.get_global_rect().position.y,
				note.words.get_global_rect().end.y - CLOSE,
				what + ": under its words"
			)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_workshop_nothing_wants_is_not_waiting() -> void:
	var main: Main = _works_main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var watched: CampTile = main.hud.camp_watch.tile_of(KILN)
	var tag: UiBadge = shop.tabs.tags[ShopWindow.Page.WORKS]
	var last: int = Content.great_work(BEACON).stages()
	# A stage short of done, then done.
	for stage: int in [last - 1, last]:
		var wanted: bool = stage < last
		var what: String = "stage %d" % stage
		var reads: String = "Idle" if wanted else "Done"
		var waiting: Array[StringName] = [APOTHECARY]
		if wanted:
			waiting.push_front(KILN)
		main.ui.windows.close_window(ShopWindow.ID)
		sim.works.great.restore(BEACON, stage)
		_frame(main, 1, CampWatch.LOOK_EVERY)
		assert_eq(shop.waits.works, waiting, what + ": what the Camp's number counts")
		assert_eq(shop.waiting_on(ShopWindow.Page.WORKS), waiting.size(), what)
		assert_eq(watched.waits, wanted, what + ": on the frame")
		assert_eq(watched.visible, wanted, what + ": on the frame, a tile while it waits")
		await _camp_on(main, ShopWindow.Page.UPGRADES)
		assert_eq(tag.count, waiting.size(), what + ": the tab's tag")
		var panel: WorkshopPanel = await _panel_of(main, KILN)
		var tile: CampTile = shop.strip.tile_of(KILN)
		_says(tile.value, reads, UiColours.GOLD if wanted else UiColours.SOFT, what + ": its tile")
		_says(panel.rows.doing_label, reads, UiColours.FAINT, what + ": its row")
		var why: String = "nothing queued" if wanted else "nothing takes firebrick now"
		_says(panel.rows.left_label, why, UiColours.SOFT, what + ": why")
		assert_eq(_state_tip(shop, KILN), reads, what + ": the camp picture's tip")
		# The tonics are poured whatever is raised.
		assert_eq(shop.strip.tile_of(APOTHECARY).value.text, "Idle", what + ": the other")
	# Opened, and a batch still queued: it is firing as ever, then done again.
	var kiln: WorkshopPanel = shop.works.workshop_panel(KILN)
	assert_false(kiln.queue_button.disabled, "a batch can still be queued")
	_click(main, kiln.queue_button)
	_frame(main, 1)
	assert_eq(sim.works.held(KILN), 1, "and is")
	assert_eq(kiln.rows.doing_label.text, "Firing")
	assert_string_starts_with(_state_tip(shop, KILN), "Firing a batch, done in ")
	# Short of an input it still says nothing takes it, not what it needs.
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.party.set_resource(&"clay", 0)
	_frame(main, 0)
	assert_eq(kiln.rows.left_label.text, "nothing takes firebrick now", "short, and done")
	# Never built, it keeps its price and still waits for it.
	sim.works._shops.erase(KILN)
	sim.party.gold = PLENTY
	_frame(main, 1)
	assert_eq(shop.strip.tile_of(KILN).value.text, "Build", "never built")
	assert_true(shop.waits.works.has(KILN), "never built: it waits for its price")


## The words of the tip over workshop [param id] in the camp's picture.
static func _state_tip(shop: ShopWindow, id: StringName) -> String:
	return shop.tip.text_for(shop.campsite.workshops[id].box)


func test_r5_a_draught_is_a_use_and_a_finished_tree_is_not_the_last() -> void:
	var main: Main = _works_main(ROOM_SMALL)
	_raise_all(main.simulation, TREE)
	_frame(main, 1)
	assert_true(main.hud.shop.waits.works.has(APOTHECARY), "tonics are still poured")
	assert_true(main.simulation.trader.has_use(&"tonic"))
	_raise_all(main.simulation, BEACON)
	assert_false(main.simulation.trader.has_use(&"firebrick"))


func test_r5_the_away_report_leaves_it_out() -> void:
	for built: bool in [false, true]:
		var main: Main = _works_main(ROOM_SMALL)
		_raise_all(main.simulation, BEACON, built)
		var texts: Array[String] = _texts_of(_away_rows(main.simulation, 2.0))
		assert_eq(texts.has("The kiln stands idle."), not built, "Beacon finished: %s" % built)
		assert_true(texts.has("The apothecary stands idle."), "Beacon finished: %s" % built)
		main.free()


## One idle workshop done costs a still frame nothing.
func test_r5_a_still_frame_words_nothing() -> void:
	var main: Main = _works_main(ROOM_SMALL)
	_raise_all(main.simulation, BEACON)
	var panel: WorkshopPanel = await _panel_of(main, KILN)
	assert_eq(panel.rows.doing_label.text, "Done")
	var shop: ShopWindow = main.hud.shop
	var worded: int = shop.works.worded + shop.strip.worded
	for i: int in 20:
		_frame(main, 0)
	assert_eq(shop.works.worded + shop.strip.worded, worded)
