extends CampFixture
## Acceptance tests for specs/273-the-board-on-screen/spec.md, one per requirement.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const OTHER: StringName = &"claypits"
## Requests of each kind, as data/requests has them.
const KILLS: StringName = &"cull_the_nests"  # 120, no material
const KILLS_TONIC: StringName = &"thin_the_hordes"  # 300, 3 tonics
const CHAMPIONS: StringName = &"hunt_the_marked"  # 2
const CACHES: StringName = &"count_the_hoards"  # 3
const QUESTS: StringName = &"lend_a_hand"  # 4
const GUARDIAN: StringName = &"best_it_again"  # 1, 3 tonics
## Ticks an empty place waits: 42 real minutes and a little.
const WAIT_42: int = 42 * 60 * 15 + 100
## Ticks a place waits that no test plays through.
const LONG_WAIT: int = 10_000_000

# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] whose first area's guardian is beaten and the Claypits open, its
## board holding [param places]: each [request id, area, progress, wait], id &"" for an empty
## place.
static func _board_game(places: Array) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.expedition.travel.guardians_beaten[sim.expedition.place] = true
	sim.expedition.travel.open[OTHER] = true
	for at: int in places.size():
		var place: Array = places[at]
		var id: StringName = place[0]
		var area: StringName = place[1]
		var progress: int = place[2]
		var wait: int = place[3]
		sim.requests.restore(at, id, area, progress, wait)
	return sim


## The board of the spec's playtest: a kill request 37 along, one done, and one empty place.
static func _three() -> Simulation:
	return _board_game(
		[
			[KILLS, MOSSY, 37, 0],
			[KILLS_TONIC, MOSSY, 300, 0],
			[&"", &"", 0, WAIT_42],
		]
	)


## The Camp of [param main] open on the Board tab, laid out.
func _on_board(main: Main) -> ShopWindow:
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(ShopWindow.Page.REQUESTS)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return shop


## [param main]'s simulation's event of [param kind] for [param place], as the board tells it,
## now; [param amount] for a hand-in's gold.
static func _board_event(
	main: Main, kind: SimEvent.Kind, place: int, id: StringName, amount: int = 0
) -> SimEvent:
	var index: int = Content.request_ids().find(id)
	return SimEvent.new(kind, main.simulation.tick, place, index, amount)


## The card the tip shows over [param box]: title, kind, stand, and the stand's colour.
func _card_shown(main: Main, box: Control) -> Array:
	var tip: UiTip = main.hud.shop.tip
	tip.point_at(box.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + 0.05)
	var said: Array = [
		tip.card_title.text, tip.card_kind.text, tip.card_stand.text, _colour(tip.card_stand)
	]
	tip.point_at(UiTip.NOWHERE)
	tip.advance(0.0)
	return said


## Every node under [param node].
static func _count_nodes(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		count += 1 + _count_nodes(child)
	return count


# --- R1 ------------------------------------------------------------------------


func test_r1_the_board_tab() -> void:
	assert_eq(CampTabs.NAMES.size(), 6, "six tabs")
	assert_eq(CampTabs.NAMES[ShopWindow.Page.REQUESTS], "Requests", "the sixth")
	assert_eq(ShopWindow.Page.REQUESTS, ShopWindow.Page.WORKS + 1, "after Works")
	var main: Main = _main()
	var shop: ShopWindow = await _on_board(main)
	assert_eq(shop.tab_buttons.size(), 6, "six buttons")
	assert_eq(shop.tab_buttons[ShopWindow.Page.REQUESTS].text, "Requests", "its button")
	assert_true(
		shop.tab_buttons[ShopWindow.Page.REQUESTS].is_visible_in_tree(), "shown from the start"
	)
	assert_false(main.simulation.requests.is_open(), "setup: the board is shut")
	var board: BoardTab = shop.board
	_says(board.shut_label, BoardTab.SHUT_LINE, UiColours.SOFT, "shut")
	assert_eq(
		BoardTab.SHUT_LINE,
		"Beat an area's guardian and the Camp will have work for the party.",
		"the shut line"
	)
	for note: BoardNote in board.notes:
		assert_false(note.is_visible_in_tree(), "shut: no note")
	main.free()

	var open: Main = _main_of(_three())
	var opened: ShopWindow = await _on_board(open)
	board = opened.board
	assert_false(board.shut_label.is_visible_in_tree(), "open: the shut line goes")
	assert_eq(board.notes.size(), 3, "three notes")
	var last: Rect2 = Rect2()
	for at: int in board.notes.size():
		var note: BoardNote = board.notes[at]
		assert_true(note.is_visible_in_tree(), "note %d shows" % at)
		assert_eq(note.place, at, "one a place, in order")
		var rect: Rect2 = note.get_global_rect()
		if at > 0:
			assert_eq(rect.position.y, last.position.y, "side by side: one top")
			assert_gt(rect.position.x, last.end.x, "side by side: left to right")
		last = rect
	assert_lte(last.end.x, opened.requests_scroll.get_global_rect().end.x + 0.5, "inside the tab")
	open.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_note() -> void:
	var asked: Dictionary[StringName, String] = {
		KILLS: "Kill 120 in Mossy Hollow",
		CHAMPIONS: "Slay 2 champions in Mossy Hollow",
		CACHES: "Open 3 caches in Mossy Hollow",
		QUESTS: "Finish 4 quests in Mossy Hollow",
		GUARDIAN: "Beat the guardian of Mossy Hollow",
	}
	for id: StringName in asked:
		assert_eq(RequestWords.asks(Content.request(id), MOSSY), asked[id], "%s: asks" % id)
	assert_eq(
		RequestWords.asks(Content.request(CACHES), OTHER), "Open 3 caches in the Claypits", "a The"
	)
	var main: Main = _main_of(_three())
	var sim: Simulation = main.simulation
	var board: BoardTab = (await _on_board(main)).board
	assert_eq(sim.expedition.place, MOSSY, "setup: the party is in Mossy Hollow")
	# A request going, with no material.
	var going: BoardNote = board.notes[0]
	var line: String = Content.request(KILLS).line.replace("{area}", "Mossy Hollow")
	assert_eq(going.words.text.replace("\n", " "), line, "its line, the area named")
	_says(going.asks, "Kill 120 in Mossy Hollow", &"mossy_hollow_light", "what it asks")
	assert_almost_eq(going.bar.fraction, 37.0 / 120.0, 0.0001, "the bar")
	assert_true(going.bar.is_visible_in_tree(), "the bar shows")
	_says(going.count_label, "37 / 120", UiColours.BONE, "its numbers")
	var gold: int = sim.requests.gold_at(0)
	assert_gt(gold, 0, "setup: it pays")
	assert_eq(going.pays.text, "Pays %s gold" % UiFormat.group_thousands(gold), "the pay")
	assert_false(going.pay_icon.is_visible_in_tree(), "no material: no icon")
	assert_eq(going.button.text, "Skip", "its button")
	assert_eq(
		main.hud.shop.tip.text_for(going.button),
		"Nothing is paid. The place stays empty for 2 hours.",
		"the take-down's tip"
	)
	# A request done, paying a material.
	var done: BoardNote = board.notes[1]
	var paid: int = sim.requests.gold_at(1)
	var pays: String = "Pays %s gold and 3 tonics" % UiFormat.group_thousands(paid)
	assert_eq(done.pays.text, pays, "the pay with its material")
	assert_true(done.pay_icon.is_visible_in_tree(), "the material's icon")
	assert_not_null(done.pay_icon.texture, "an icon")
	assert_true(done.done, "done")
	assert_eq(done.bar.fraction, 1.0, "its bar is full")
	assert_eq(done.bar.fill, UiColours.GOLD, "and gold")
	assert_eq(done.count_label.text, "300 / 300", "its numbers")
	assert_eq(done.button.text, "Hand in", "Hand in")
	assert_eq(main.hud.shop.tip.text_for(done.button), "", "no take-down tip")
	await _frames()
	assert_eq(done.edge_drawn, UiColours.colour(UiColours.GOLD), "edged in gold")
	assert_eq(going.edge_drawn, UiColours.colour(UiColours.EDGE), "a note going is not")
	assert_eq(done.button.text_drawn, UiColours.colour(UiColours.GOLD), "the button in gold")
	# An empty place.
	var empty: BoardNote = board.notes[2]
	_says(empty.wait_label, "A new request in 0:42", UiColours.FAINT, "the empty place")
	assert_false(empty.words.is_visible_in_tree(), "no words")
	assert_false(empty.button.is_visible_in_tree(), "no button")
	assert_false(empty.bar.is_visible_in_tree(), "no bar")
	# The take-down armed, and its lapse.
	_click(main, going.button)
	assert_eq(going.button.text, "Sure?", "a first click arms it")
	assert_true(going.is_armed(), "armed")
	for i: int in 170:
		_frame(main, 0)
	assert_true(going.is_armed(), "still armed short of 3 seconds")
	for i: int in 15:
		_frame(main, 0)
	assert_false(going.is_armed(), "the arm lapses at 3 seconds")
	assert_eq(going.button.text, "Skip", "and the button is back")
	_frame(main, 1)
	assert_eq(sim.requests.request_at(0), KILLS, "a lapsed arm takes nothing down")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_clicks() -> void:
	_frame_parts = [&"hud", &"moment"]
	var main: Main = _main_of(_three())
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _on_board(main)
	var board: BoardTab = shop.board
	var done: BoardNote = board.notes[1]
	var gold: int = sim.requests.gold_at(1)
	var held: int = sim.party.gold
	_click(main, done.button)
	assert_true(done.done, "the click alone changes nothing")
	assert_false(done.empty, "still there")
	_frame(main, 1)
	assert_eq(sim.party.gold, held + gold, "handed in: paid")
	assert_true(done.empty, "on the event the note is an empty place")
	assert_true(main.ui.moment.is_bursting(done), "the note bursts")
	assert_true(done.is_rising(), "the gold rises from it")
	_says(done.rise_label, "+%s" % UiFormat.group_thousands(gold), UiColours.GOLD, "the gain")
	assert_true(main.hud.purse.is_landing(&""), "the purse glints")
	for i: int in 70:
		_frame(main, 0)
	assert_false(done.is_rising(), "the rise ends")
	# The take-down, armed.
	var going: BoardNote = board.notes[0]
	_click(main, going.button)
	_click(main, going.button)
	assert_false(going.empty, "the click alone changes nothing")
	_frame(main, 1)
	assert_eq(sim.requests.request_at(0), &"", "taken down")
	assert_true(going.empty, "on the event the note is an empty place")
	assert_false(main.ui.moment.is_bursting(going), "a take-down bursts nothing")
	main.free()

	# A stale hand-in: shown at once, nothing started.
	var late: Main = _main_of(_three())
	var stale: BoardTab = (await _on_board(late)).board
	var note: BoardNote = stale.notes[1]
	late.simulation.requests.hand_in(1)
	_frame(late, 200)
	assert_true(note.empty, "stale: the note is an empty place")
	assert_false(late.ui.moment.is_bursting(note), "stale: no burst")
	assert_false(note.is_rising(), "stale: no rise")
	assert_false(late.hud.purse.is_landing(&""), "stale: no glint")
	late.free()

	# Two hand-ins a tenth of a second apart: both notes swell, and nothing is refused.
	var twice: Main = _main_of(
		_board_game([[KILLS, MOSSY, 120, 0], [KILLS_TONIC, MOSSY, 300, 0], [&"", &"", 0, WAIT_42]])
	)
	var both: BoardTab = (await _on_board(twice)).board
	twice.simulation.requests.hand_in(1)
	_frame(twice, 1)
	for i: int in 6:
		_frame(twice, 0)
	twice.simulation.requests.hand_in(0)
	_frame(twice, 1)
	assert_true(twice.ui.moment.is_bursting(both.notes[1]), "the first still swells")
	assert_true(twice.ui.moment.is_bursting(both.notes[0]), "and the second")
	for i: int in 30:
		_frame(twice, 0)
	assert_false(twice.ui.moment.is_bursting(both.notes[0]), "both end")
	twice.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_board_in_the_camp() -> void:
	assert_eq(CampSpots.at(&"board"), 340, "the board stands at 340")
	assert_eq(CampSpots.REACH, 440, "the camp reaches 440")
	var shut: Main = _main()
	var scene: CampScene = await _opened_camp(shut)
	assert_false(scene.board.is_visible_in_tree(), "shut: no board")
	shut.free()

	var main: Main = _main_of(_three())
	var shop: ShopWindow = main.hud.shop
	scene = await _opened_camp(main)
	var board: CampBoard = scene.board
	assert_true(board.is_visible_in_tree(), "open: the board stands")
	var sheet: PixelSheet = PixelSheet.load_sheet(String(CampBoard.SHEET))
	assert_true(board.papers[0].visible, "a paper for one posted")
	assert_eq(board.papers[0].texture, sheet.part(&"paper_0"), "pale")
	assert_true(board.papers[1].visible, "a paper for one done")
	assert_eq(board.papers[1].texture, sheet.part(&"done_1"), "gold")
	assert_false(board.papers[2].visible, "none for an empty place")
	# The tip.
	scene.pan_to(CampSpots.at(&"board"))
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _frames()
	var card: Array = _card_shown(main, board.box)
	var title: String = card[0]
	var going: String = card[1]
	var done: String = card[2]
	var gold: Color = card[3]
	assert_eq(title, "The board", "its title")
	assert_eq(going, "Kill 120 in Mossy Hollow: 37", "a line a request going")
	assert_eq(done, "Kill 300 in Mossy Hollow: done", "done, under it")
	assert_eq(gold, UiColours.colour(UiColours.GOLD), "in gold")
	# Clicking it shows the Board tab.
	assert_ne(shop.page(), ShopWindow.Page.REQUESTS, "setup: another tab")
	_click(main, board.box)
	assert_eq(shop.page(), ShopWindow.Page.REQUESTS, "the click shows the Board tab")
	# A request posted with the Camp open flutters its paper.
	main.simulation.requests.restore(2, &"", &"", 0, 1)
	_frame(main, 1)
	assert_true(board.papers[2].visible, "posted: a paper")
	assert_true(board.is_fluttering(2), "it flutters")
	assert_false(board.is_fluttering(0), "the others do not")
	for i: int in 40:
		_frame(main, 0)
	assert_false(board.is_fluttering(2), "once")
	# The pan from the tab's button.
	shop.set_page(ShopWindow.Page.UPGRADES)
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	scene = await _opened_camp(main)
	assert_eq(scene.pan, 0.0, "setup: the camp opens at the fire")
	var view := Rect2(scene.get_global_rect())
	assert_false(view.encloses(board.box.get_global_rect()), "setup: the board out of view")
	await _frames()
	_click(main, shop.tab_buttons[ShopWindow.Page.REQUESTS])
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _frames()
	assert_gt(scene.pan, 0.0, "the scene pans")
	assert_true(view.encloses(board.box.get_global_rect()), "to the board, wholly in view")
	# Already in view: the tab's button pans nothing.
	shop.set_page(ShopWindow.Page.UPGRADES)
	var pan: float = scene.pan
	_click(main, shop.tab_buttons[ShopWindow.Page.REQUESTS])
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	assert_eq(scene.pan, pan, "in view: no pan")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_it_says_when_one_is_done() -> void:
	var main: Main = _main_of(_three())
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	_frame(main, 0)
	assert_eq(shop.board_waiting(), 1, "one done waits")
	var before: int = (
		shop.affordable_count()
		+ RosterTab.recruitable(sim)
		+ shop.pets.unseen()
		+ shop.heroes_waiting()
		+ shop.works_waiting()
	)
	assert_eq(shop.badge(), before + 1, "the Camp button's count gains it")
	assert_eq(main.ui.windows.window(ShopWindow.ID).badge, shop.badge(), "on the button")
	await _on_board(main)
	shop.set_page(ShopWindow.Page.UPGRADES)
	await _frames()
	var tag: UiBadge = shop.tabs.tags[ShopWindow.Page.REQUESTS]
	assert_true(tag.is_visible_in_tree(), "the Board tab's marker")
	assert_eq(tag.count, 1, "with its number")
	var tab: Rect2 = shop.tab_buttons[ShopWindow.Page.REQUESTS].get_global_rect()
	assert_true(
		tag.get_global_rect().grow(0.5).has_point(Vector2(tab.end.x, tab.position.y)),
		"on its corner"
	)
	# The journal.
	var journal: Journal = main.hud.journal
	var lines: int = journal.count()
	main.world.listeners.tell(_board_event(main, SimEvent.Kind.REQUEST_DONE, 1, KILLS_TONIC))
	assert_eq(journal.count(), lines + 1, "done: a line")
	assert_eq(journal.sentence_of(0), "The board: Kill 300 in Mossy Hollow is done", "its words")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold")
	main.world.listeners.tell(_board_event(main, SimEvent.Kind.REQUEST_PAID, 1, KILLS_TONIC, 1240))
	assert_eq(journal.sentence_of(0), "Handed in: +1,240 gold, +3 tonics", "paid: its words")
	assert_eq(journal.tone_of(0), UiColours.GOLD, "in gold")
	main.world.listeners.tell(_board_event(main, SimEvent.Kind.REQUEST_PAID, 0, KILLS, 75))
	assert_eq(journal.sentence_of(0), "Handed in: +75 gold", "no material")
	lines = journal.count()
	main.world.listeners.tell(_board_event(main, SimEvent.Kind.REQUEST_POSTED, 2, CACHES))
	assert_eq(journal.count(), lines, "a posting writes nothing")
	main.free()
	# The away report.
	var two: Simulation = _board_game(
		[[KILLS, MOSSY, 119, 0], [KILLS_TONIC, MOSSY, 299, 0], [&"", &"", 0, LONG_WAIT]]
	)
	var rows: Array[String] = _texts_of(_away_rows(two, 600.0))
	assert_has(rows, "2 requests on the board are done.", "two done")
	var one: Simulation = _board_game(
		[[KILLS, MOSSY, 119, 0], [CACHES, OTHER, 0, 0], [&"", &"", 0, LONG_WAIT]]
	)
	var replayed: Array[AwayStory.Row] = _away_rows(one, 600.0)
	var texts: Array[String] = _texts_of(replayed)
	assert_has(texts, "A request on the board is done.", "one done")
	var at: int = texts.find("A request on the board is done.")
	assert_eq(at, texts.size() - 1, "after the works' lines")
	assert_eq(replayed[at].tone, UiColours.GOLD, "in gold, as what waits")
	var none: Simulation = _board_game(
		[[CACHES, OTHER, 0, 0], [&"", &"", 0, LONG_WAIT], [&"", &"", 0, LONG_WAIT]]
	)
	for text: String in _texts_of(_away_rows(none, 60.0)):
		assert_false(text.contains("request"), "none done: no line")


# --- R6 ------------------------------------------------------------------------


func test_r6_cost() -> void:
	var main: Main = _main_of(_three())
	var shop: ShopWindow = await _on_board(main)
	var board: BoardTab = shop.board
	var worded: int = board.worded
	var reads: int = board.reads
	var nodes: int = _count_nodes(board)
	var asked: int = shop.waits.board_counted
	for i: int in 60:
		_frame(main, 0)
	assert_eq(board.worded, worded, "60 still frames word nothing")
	assert_eq(shop.waits.board_counted, asked, "and ask the board nothing of what is done")
	assert_eq(_count_nodes(board), nodes, "and build nothing")
	assert_lte(board.reads - reads, 10, "read at most ten times a second")
	assert_gt(board.reads, reads, "but read")
	# A bar's number moving words its note; the others stay.
	var requests: Requests = main.simulation.requests
	requests.restore(0, KILLS, MOSSY, 38, 0)
	for i: int in 7:
		_frame(main, 0)
	assert_eq(board.worded, worded + 1, "the moved note alone is worded")
	assert_eq(board.notes[0].count_label.text, "38 / 120", "to its number")
	# An upgrade bought or a draught poured may move what a request pays: every note is worded.
	worded = board.worded
	var bought := SimEvent.new(SimEvent.Kind.UPGRADE_BOUGHT, main.simulation.tick, -1, -1, 1)
	main.world.listeners.tell(bought)
	_frame(main, 0)
	assert_eq(board.worded, worded + 3, "an upgrade bought words the notes")
	var poured := SimEvent.new(SimEvent.Kind.DRAUGHT_POURED, main.simulation.tick, 0, 0, 10)
	main.world.listeners.tell(poured)
	_frame(main, 0)
	assert_eq(board.worded, worded + 6, "so does a draught poured")
	for i: int in 60:
		_frame(main, 0)
	assert_eq(board.worded, worded + 6, "then still frames word nothing")
	# A board's event asks again what is done, on the next frame.
	asked = shop.waits.board_counted
	main.world.listeners.tell(_board_event(main, SimEvent.Kind.REQUEST_DONE, 0, KILLS))
	_frame(main, 0)
	assert_eq(shop.waits.board_counted, asked + 1, "a board's event: asked once")
	# Another tab shown: not read.
	shop.set_page(ShopWindow.Page.UPGRADES)
	reads = board.reads
	worded = board.worded
	requests.restore(0, KILLS, MOSSY, 40, 0)
	for i: int in 30:
		_frame(main, 1)
	assert_eq(board.reads, reads, "another tab shown: never read")
	assert_eq(board.worded, worded, "nor worded")
	# Closed: nothing advances.
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	shop.set_page(ShopWindow.Page.REQUESTS)
	reads = board.reads
	worded = board.worded
	board.notes[0].arm()
	for i: int in 400:
		_frame(main, 0)
	assert_eq(board.reads, reads, "closed: never read")
	assert_eq(board.worded, worded, "closed: never worded")
	assert_true(board.notes[0].is_armed(), "closed: nothing advances")
	main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_counted_changes() -> void:
	var shown: Main = _main_of(_three())
	var closed: Main = _main_of(_three())
	assert_eq(shown.simulation.state_hash(), closed.simulation.state_hash(), "setup: twins")
	await _on_board(shown)
	var hour: int = GamePace.ticks_in(3600.0)
	var each: int = 600
	for i: int in hour / each:
		_frame(shown, each)
		_frame(closed, each)
	assert_eq(shown.simulation.tick, closed.simulation.tick, "setup: an hour each")
	assert_true(shown.ui.windows.window(ShopWindow.ID).is_open(), "setup: the tab open")
	assert_eq(
		shown.simulation.state_hash(),
		closed.simulation.state_hash(),
		"the hash with the Camp closed"
	)
	shown.free()
	closed.free()
