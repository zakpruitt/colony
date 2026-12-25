extends CampFixture
## Acceptance tests for specs/329-said-one-way/spec.md, one per requirement (R1's in parts). R6 was
## dropped and R8 is the wiki's. The rule that no script writes a time's digits by hand is tried in
## tools/tests/test_329_a_time_in_digits.py.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const KEEN: StringName = &"keen_draught"
const CLAYPITS: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const RANGER_ID: int = 10
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const MINUTE: float = 60.0
const HOUR: float = 3600.0
## An hour, twelve minutes and half a minute: a countdown of it reads [constant LEFT_WORDS].
const LEFT: float = HOUR + 12.5 * MINUTE
const LEFT_WORDS: String = "1 h 13 min"
const LONGEST: float = 10 * HOUR + 59 * MINUTE
const LONGEST_WORDS: String = "10 h 59 min"

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room] with every area open, both workshops built at their last level,
## and the kiln, the apothecary, a keen draught, the Ranger's trip and the trader's stay each with
## [param seconds] real seconds to go. The board's last place waits too.
func _all_running(room: Vector2i, seconds: float) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	_bench_classes(sim, [&"ranger", &"bard"])
	_restore_times(sim, seconds)
	return main


func _restore_times(sim: Simulation, seconds: float) -> void:
	var ticks: int = GamePace.ticks_in(seconds)
	for id: StringName in [KILN, APOTHECARY]:
		sim.works.restore_workshop(id, Content.workshop(id).levels(), 1, ticks, 0)
	sim.draughts.restore(KEEN, ticks)
	sim.gathering.restore(RANGER_ID, CLAYPITS, TRIP, ticks, 60, false)
	var offers: Array[StringName] = [&"embers_for_tonics", &"", &""]
	sim.trader.restore(true, ticks, offers, [false, false, false] as Array[bool])
	for place: int in Requests.PLACES:
		sim.requests.restore(place, &"", &"", 0, ticks)


## Asserts that [param label] says [param text] on one line, all of it inside [param holder].
func _whole_in(label: Label, text: String, holder: Control, what: String) -> void:
	assert_true(label.is_visible_in_tree(), "%s: shows" % what)
	assert_string_contains(label.text, text)
	assert_eq(label.get_line_count(), 1, "%s: one line" % what)
	assert_false(label.text.contains("\n"), "%s: not broken" % what)
	var room: Rect2 = holder.get_global_rect()
	var ink: Rect2 = _ink_rect(label)
	assert_gte(ink.position.x, room.position.x - 0.01, "%s: from its left" % what)
	assert_lte(ink.end.x, room.end.x + 0.01, "%s: to its right" % what)


## Every tile of the frame's watch and of the Works row keeps its name and its value apart.
func _tiles_apart(tiles: Array[CampTile], what: String) -> void:
	for tile: CampTile in tiles:
		var said: String = "%s: %s '%s'" % [what, tile.title.text, tile.value.text]
		assert_gt(_ink_rect(tile.value).position.x, _ink_rect(tile.title).end.x, said + " apart")
		assert_lte(_ink_rect(tile.value).end.x, tile.get_global_rect().end.x, said + " inside")


# --- R1 ------------------------------------------------------------------------


func test_r1_the_function() -> void:
	var countdowns: Dictionary[float, String] = {
		0.0: "1 min",
		1.0: "1 min",
		59.0: "1 min",
		60.0: "1 min",
		61.0: "2 min",
		59 * MINUTE + 1.0: "1 h",
		HOUR: "1 h",
		HOUR + 1.0: "1 h 1 min",
		2 * HOUR: "2 h",
		10 * HOUR: "10 h",
		LONGEST: LONGEST_WORDS,
	}
	for seconds: float in countdowns:
		assert_eq(UiFormat.duration(seconds, true), countdowns[seconds], "%s s left" % seconds)
	var lengths: Dictionary[float, String] = {
		0.0: "under a minute",
		1.0: "under a minute",
		59.0: "under a minute",
		60.0: "1 min",
		59 * MINUTE + 1.0: "59 min",
		HOUR: "1 h",
		HOUR + 1.0: "1 h",
		HOUR + 24 * MINUTE: "1 h 24 min",
		10 * HOUR: "10 h",
	}
	for seconds: float in lengths:
		assert_eq(UiFormat.duration(seconds, false), lengths[seconds], "%s s long" % seconds)
	assert_eq(UiFormat.clock(34.0), "0:34", "a countdown of seconds keeps its digits")


func test_r1_the_camp() -> void:
	var main: Main = _all_running(ROOM_LARGE, LEFT)
	var sim: Simulation = main.simulation
	_frame(main, 0)
	main.hud.camp_watch.refresh()
	for id: StringName in [KILN, APOTHECARY, CampReadings.GATHERING, CampReadings.TRADER]:
		assert_eq(main.hud.camp_watch.tile_of(id).value.text, LEFT_WORDS, "the watch: %s" % id)
	assert_eq(main.hud.draught_mark.time_label.text, LEFT_WORDS, "the place plate")
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	for id: StringName in [KILN, APOTHECARY, CampStrip.DRAUGHT]:
		assert_eq(shop.strip.tile_of(id).value.text, LEFT_WORDS, "the row: %s" % id)
	shop.show_work(KILN)
	await _play_still(main)
	var panel: WorkshopPanel = shop.works.workshop_panel(KILN)
	assert_eq(panel.rows.left_label.text, LEFT_WORDS, "the panel's batch")
	var def: WorkshopDef = Content.workshop(KILN)
	assert_eq(WorkshopPanel.batch_time(def, 1), "2 h", "a batch's length")
	assert_eq(WorkshopPanel.gives_text(def, 3), "A batch takes 1 h 30 min", "a level's words")
	assert_eq(
		WorkshopPanel.state_text(def, 1, GamePace.ticks_in(LEFT)),
		"Firing a batch, done in " + LEFT_WORDS,
		"the scene's tip of the kiln"
	)
	var keen: DraughtDef = Content.draught(KEEN)
	assert_eq(DraughtWords.span(keen), "2 h 40 min", "a draught's length")
	var hour := keen.duplicate() as DraughtDef
	for minutes: int in [180, 90]:
		hour.game_minutes = minutes
		assert_eq(DraughtWords.span(hour), "2 h" if minutes == 180 else "1 h")
	hour.game_minutes = 60
	assert_eq(DraughtWords.span(hour), "40 min")
	assert_eq(TripPanel.length_text(Content.trip(TRIP)), "2 h", "a trip's length")
	shop = await _camp_on(main, ShopWindow.Page.HEROES)
	var card: RosterCard = bench_card(shop.heroes, RANGER_ID)
	assert_string_ends_with(card.trip_label.text.replace("\n", " "), "back in " + LEFT_WORDS)
	var pennant: Control = shop.campsite.figure_boxes[0]
	assert_eq(_camp_tip(main, pennant)[1], "Gathering in the Claypits. Back in %s." % LEFT_WORDS)
	shop = await _camp_on(main, ShopWindow.Page.REQUESTS)
	assert_eq(shop.trader.time_label.text, "Leaves in " + LEFT_WORDS, "the trader")
	assert_eq(_camp_tip(main, shop.campsite.trader.box)[1], "Leaves in " + LEFT_WORDS)
	assert_eq(shop.board.notes[0].wait_label.text, "A new request in " + LEFT_WORDS)
	# The last minute, everywhere the last thing said.
	_restore_times(sim, 20.0)
	shop = await _camp_on(main, ShopWindow.Page.REQUESTS)
	assert_eq(shop.trader.time_label.text, "Leaves in 1 min")
	assert_eq(shop.board.notes[0].wait_label.text, "A new request in 1 min")
	shop = await _camp_on(main, ShopWindow.Page.WORKS)
	assert_eq(shop.strip.tile_of(KILN).value.text, "1 min")
	main.free()


func test_r1_a_goal_hours_away() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	set_party_level(sim, 8)
	before_guardian(sim, 5, 0.0, true)
	var wary: GuardianWariness = sim.expedition.wariness
	wary.begin(sim.expedition, 5)
	var says: Dictionary[float, String] = {400.0: "6:40", HOUR - 1.0: "59:59", LEFT: LEFT_WORDS}
	for seconds: float in says:
		# The loss is put later than now, so more is left of the wariness than it ever begins with.
		var more: float = seconds - GamePace.real(Expedition.WARY_SECONDS)
		wary._since = sim.tick + GamePace.ticks_in(more)
		_frame(main, 0)
		var lines: String = "\n".join(main.hud.goals.lines())
		assert_string_contains(lines, "Trying again in %s, or" % says[seconds])
	main.free()


func test_r1_the_journals_stamp_keeps_its_digits() -> void:
	assert_eq(UiFormat.stamp(75.9), "1:15")
	assert_eq(UiFormat.stamp(HOUR + 2 * MINUTE + 3.0), "1:02:03")
	assert_eq(Journal.clock(GamePace.ticks_in(HOUR + 63.0)), "1:01:03")


# --- R2 ------------------------------------------------------------------------


func test_r2_it_still_fits() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _all_running(room, LONGEST)
		var at: String = "%s" % room
		var watch: CampWatch = main.hud.camp_watch
		for seconds: float in [LONGEST, 2 * HOUR - MINUTE, 2 * HOUR, 20.0]:
			_restore_times(main.simulation, seconds)
			for wide: float in [watch.size.x, GoalsView.MIN_WIDTH]:
				watch.match_width(wide)
				watch.refresh()
				_watch_fits(watch, "%s, %s wide, %s s left" % [at, wide, seconds])
		_restore_times(main.simulation, LONGEST)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
		_tiles_apart(shop.strip.tiles, at)
		for id: StringName in [KILN, APOTHECARY]:
			shop.show_work(id)
			await _play_still(main)
			var panel: WorkshopPanel = shop.works.workshop_panel(id)
			var rows: WorkshopRows = panel.rows
			_whole_in(rows.left_label, LONGEST_WORDS, rows, at + ": the batch")
			assert_gt(rows.bar.size.x, 40.0, at + ": the batch's bar has room")
			var levels: float = panel.level_rows[0].get_global_rect().position.x
			assert_lte(rows.get_global_rect().end.x, levels, at + ": the columns apart")
			for part: Node in rows.contents[0].get_children():
				var end: float = (part as Control).get_global_rect().end.x
				assert_lte(end, rows.get_global_rect().end.x + 0.01, at + ": the recipe")
			for level: Control in panel.level_rows:
				var gives: Label = level.get_node("Gives")
				var right: Control = level.get_node("Right")
				assert_lte(
					_ink_rect(gives).end.x, right.get_global_rect().position.x, at + ": a level"
				)
		shop.show_work(CampStrip.DRAUGHT)
		await _play_still(main)
		var draughts: DraughtsPanel = shop.works.draughts_panel()
		_whole_in(draughts.running_label, LONGEST_WORDS, draughts, at + ": the draught")
		shop = await _camp_on(main, ShopWindow.Page.HEROES)
		var card: RosterCard = bench_card(shop.heroes, RANGER_ID)
		var alone: bool = false
		for area: StringName in Content.area_ids():
			for seconds: float in [LONGEST, MINUTE]:
				main.simulation.gathering.restore(
					RANGER_ID, area, TRIP, GamePace.ticks_in(seconds), 60, false
				)
				await _play_still(main)
				var one: bool = _trip_line_folds_once(card, "%s: %s, %s s" % [at, area, seconds])
				alone = alone or one
		assert_true(alone, at + ": a trip's line that fits stands on one line")
		assert_eq(card.size.x, card.custom_minimum_size.x, at + ": the card no wider")
		shop = await _camp_on(main, ShopWindow.Page.REQUESTS)
		_whole_in(shop.trader.time_label, LONGEST_WORDS, shop.trader, at + ": the trader")
		for note: BoardNote in shop.board.notes:
			_whole_in(note.wait_label, LONGEST_WORDS, note, at + ": an empty place")
		main.free()


## The line of a hero out on a trip stands on one line of the card where its words fit before the
## button, else on two, broken after its comma and nowhere else. True for one line.
func _trip_line_folds_once(card: RosterCard, what: String) -> bool:
	var label: Label = card.trip_label
	var room: float = card.trip_button.get_global_rect().position.x - _ink_rect(label).position.x
	var lines: PackedStringArray = label.text.split("\n")
	assert_eq(label.get_line_count(), lines.size(), what + ": wraps nowhere by itself")
	assert_lte(lines.size(), 2, what + ": two lines at most")
	for line: String in lines:
		assert_lte(UiText.width(line), room, "%s: '%s' fits" % [what, line])
	if lines.size() == 1:
		return true
	assert_string_ends_with(lines[0], ",", what + ": broken after its comma")
	var whole: String = " ".join(lines)
	assert_gt(UiText.width(whole), room - 2 * RosterCard.LINE_GAP, what + ": only as it must")
	return false


## The watch's tiles keep their words apart, stand inside it and lie over no other, and one whose
## words fit in half a line shares it.
func _watch_fits(watch: CampWatch, what: String) -> void:
	var seen: Array[CampTile] = []
	for tile: CampTile in watch.tiles:
		if tile.visible:
			seen.append(tile)
	assert_eq(seen.size(), 4, what + ": two workshops, the trip and the trader")
	_tiles_apart(seen, what)
	var half: float = floorf((watch.size.x - CampWatch.GAP) / 2.0)
	for tile: CampTile in seen:
		var wide: bool = tile.size.x > half
		if wide:
			assert_eq(tile.size.x, watch.size.x, what + ": the whole line")
			assert_gt(tile.needed_width(), half, what + ": only as it must")
		assert_true(watch.get_global_rect().encloses(tile.get_global_rect()), what + ": on it")
		for other: CampTile in seen:
			if other != tile:
				var over: Rect2 = tile.get_global_rect().intersection(other.get_global_rect())
				assert_false(over.has_area(), what + ": none over another")


func test_r2_the_draughts_mark_has_its_room() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _all_running(room, HOUR)
		main.simulation.draughts.restore(&"", 0)
		_frame(main, 0)
		var place: PlacePanel = main.hud.place_panel
		var without: float = place.needed_width()
		var mark: DraughtMark = main.hud.draught_mark
		for id: StringName in Content.draught_ids():
			var whole: int = Content.draught(id).ticks()
			for ticks: int in [whole, whole - GamePace.ticks_in(11 * MINUTE), 1]:
				main.simulation.draughts.restore(id, ticks)
				_frame(main, 0)
				await _frames()
				var what: String = "%s: '%s'" % [room, mark.time_label.text]
				var ink: Rect2 = _ink_rect(mark.time_label)
				assert_lte(ink.end.x, place.get_global_rect().end.x - PlacePanel.PAD, what)
				assert_true(mark.get_global_rect().encloses(ink), what + " in its room")
				var road: Rect2 = main.hud.countdown.get_global_rect()
				assert_gte(mark.get_global_rect().position.x, road.end.x, what + " past the note")
		# The second row is the wider one now: its words, the note's room and the mark's.
		var status: Label = place.status_label
		assert_false(status.text.ends_with(PlacePanel.CUT), "setup: the status is whole")
		var row: float = status.position.x + FrameInk.of(status.text) + PlacePanel.PAD
		row += PlacePanel.GAP + Countdown.room()
		assert_gt(mark.room(), DraughtMark.width(), "setup: the mark asks for room")
		assert_eq(place.needed_width(), ceilf(row + mark.room()), "grown by the mark's room")
		assert_gt(place.needed_width(), without, "wider than with no draught")
		main.free()


# --- R3 to R5, R7 --------------------------------------------------------------


func test_r3_xp_is_xp() -> void:
	var lore: UpgradeDef = Content.upgrade(&"deep_lore")
	var yard: UpgradeDef = Content.upgrade(&"drill_yard")
	assert_eq(lore.gives, "XP")
	assert_eq(yard.gives, "XP on the bench")
	assert_string_ends_with(ShopRow.milestone_line(lore, 5), "% XP")
	assert_string_ends_with(ShopRow.milestone_line(yard, 5), "% XP on the bench")
	var blades: UpgradeDef = Content.upgrade(&"sharp_blades")
	assert_string_ends_with(ShopRow.milestone_line(blades, 5), "% damage and healing")
	var wise: DraughtDef = Content.draught(&"wise_draught")
	assert_eq(DraughtWords.gives(wise), "XP +15%")
	assert_eq(DraughtWords.poured_line(wise), "A wise draught is poured: XP +15% for 2 h 40 min.")
	var main: Main = _main(ROOM_SMALL)
	main.simulation.draughts.restore(wise.id, wise.ticks())
	_frame(main, 0)
	assert_string_contains(main.hud.draught_mark.tip_text(), ": XP +15% for the whole party")
	main.free()
	assert_eq(UiFormat.lower_first("Opens locks"), "opens locks")
	assert_eq(UiFormat.lower_first("A batch"), "a batch", "one letter is no word in capitals")
	assert_eq(UiFormat.lower_first(""), "")


func test_r4_maximum_health_is_one_stat() -> void:
	var said: String = DraughtWords.STATS[UpgradeDef.Stat.HEALTH]
	assert_eq(said, "Maximum health")
	for id: StringName in [&"colony_rampart", &"stout_armor"]:
		assert_eq(Content.upgrade(id).gives, said, id)
	# Its row holds the longer words beside its numbers at the last rank but one.
	for room: Vector2i in ROOMS:
		var main: Main = _all_running(room, HOUR)
		var ranks: int = Content.upgrade(&"colony_rampart").max_rank
		var opened_by: StringName = Content.upgrade(&"colony_rampart").opened_by
		main.simulation.expedition.travel.guardians_beaten[opened_by] = true
		main.simulation.upgrades.set_rank(&"colony_rampart", ranks - 1)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
		var row: ShopRow = null
		for one: ShopRow in shop.rows:
			if one.id == &"colony_rampart":
				row = one
		assert_true(row.next_label.is_visible_in_tree(), "setup: the row says what is next")
		assert_eq(row.gives_label.text, said)
		var end: float = _ink_rect(row.next_label).end.x
		assert_lte(end, row.buy_button.get_global_rect().position.x, "%s: clear" % room)
		main.free()


func test_r5_requests_hang_on_the_notice_board() -> void:
	var main: Main = _all_running(ROOM_LARGE, HOUR)
	var tile: CampTile = main.hud.camp_watch.tile_of(CampReadings.BOARD)
	assert_eq(tile.title.text, "Requests")
	assert_has(CampTabs.NAMES, tile.title.text, "as the tab")
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.REQUESTS)
	var asked: StringName = Content.request_ids()[0]
	main.simulation.requests.restore(0, asked, CLAYPITS, 1, 0)
	var board: CampBoard = shop.campsite.board
	shop.campsite.pan_to(CampSpots.at(CampBoard.SPOT))
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _frames()
	shop.tip.point_at(board.box.get_global_rect().get_center())
	shop.tip.advance(UiTip.DELAY + 0.05)
	assert_eq(shop.tip.card_title.text, "The notice board")
	main.free()


func test_r7_an_unlock_is_told_one_way() -> void:
	var main: Main = _main(ROOM_SMALL)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	var says: Dictionary[StringName, String] = {
		KILN: "Opens when the Bone Lord falls",
		APOTHECARY: "Opens when the Clay Colossus falls",
	}
	for id: StringName in says:
		shop.show_work(id)
		await _play_still(main)
		var line: Label = shop.works.workshop_panel(id).state_label
		_says(line, says[id], UiColours.SOFT, id)
	main.free()
