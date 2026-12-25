extends CampFixture
## Acceptance tests for specs/355-the-camp-says-what-it-waits-for/spec.md.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"
const FIREBRICK: StringName = &"firebrick"
const TONIC: StringName = &"tonic"
const MOSSY: StringName = &"mossy_hollow"
const CRYPT: StringName = &"old_crypt"
const KILLS: StringName = &"cull_the_nests"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const PLENTY: int = 100_000
## Where each thing a workshop takes comes from, as the row says it.
const FROM: Dictionary[StringName, String] = {
	&"glowcaps": "Mossy Hollow",
	&"old_bones": "the Old Crypt",
	&"clay": "the Claypits",
	&"embers": "Ember Deep",
}
const TRADER_LINE: String = "A trader comes to the Camp once a great work is begun."
## The least UI pixels the idle row's bar keeps beside the longest words.
const BAR_LEAST: float = 40.0

# --- Helpers -------------------------------------------------------------------


## [param main]'s Camp on its Works tab, showing [param id].
func _on_work(main: Main, id: StringName) -> ShopWindow:
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop


static func _hold_all(sim: Simulation, count: int) -> void:
	for resource: StringName in Content.resource_ids():
		sim.party.set_resource(resource, count)


static func _goal_of(sim: Simulation) -> StringName:
	return CampGoal.next(sim).work


## The story of [constant KILLS] with its area named.
static func _nests_story() -> String:
	return RequestWords.line(Content.request(KILLS), MOSSY)


## The party of [param sim] at the first stage of [param area], its journey there made.
func _go_to(sim: Simulation, area: StringName) -> void:
	sim.set_destination(area, 1)
	step_until(sim, func() -> bool: return sim.expedition.place == area, 3000)


## What [param note] says under what it asks, its lines joined.
static func _note_words(note: BoardNote) -> String:
	return note.words.text.replace("\n", " ")


# --- R1 ------------------------------------------------------------------------


func test_r1_an_input_short_says_where_it_comes_from() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _both_built(0, 0, room)
		var sim: Simulation = main.simulation
		for id: StringName in Content.workshop_ids():
			var def: WorkshopDef = Content.workshop(id)
			var shop: ShopWindow = await _on_work(main, id)
			var rows: WorkshopRows = shop.works.workshop_panel(id).rows
			for resource: StringName in def.inputs:
				_hold_all(sim, PLENTY)
				# None held: the longest number asked for.
				sim.party.set_resource(resource, 0)
				await _play_still(main)
				var named: String = ResourceIcon.named(resource, def.inputs[resource])
				var says: String = (
					"needs %d more %s, from %s" % [def.inputs[resource], named, FROM[resource]]
				)
				var what: String = "%s, %s, %s" % [room, id, resource]
				_says(rows.left_label, says, UiColours.SOFT, what)
				var row: Rect2 = rows.contents[1].get_global_rect().grow(0.5)
				assert_true(row.encloses(_ink_rect(rows.left_label)), what + ": inside its row")
				assert_gte(rows.bar.size.x, BAR_LEAST, what + ": the bar has room")
				var column := rows.get_parent() as Control
				assert_eq(column.size.x, float(WorkshopPanel.COLUMN_WIDE), what + ": the column")
		main.free()


func test_r1_a_count_left_is_what_is_short() -> void:
	var main: Main = _both_built(0, 0)
	_hold_all(main.simulation, PLENTY)
	main.simulation.party.set_resource(&"glowcaps", 4)
	var shop: ShopWindow = await _on_work(main, APOTHECARY)
	assert_eq(
		shop.works.workshop_panel(APOTHECARY).rows.left_label.text,
		"needs 16 more glowcaps, from Mossy Hollow"
	)


func test_r1_an_input_a_workshop_makes_names_that_workshop() -> void:
	assert_eq(WorkshopRows.source_of(FIREBRICK), "the kiln")
	assert_eq(WorkshopRows.source_of(TONIC), "the apothecary")
	assert_eq(WorkshopRows.source_of(&"clay"), "the Claypits")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_great_work_in_reach_comes_before_a_next_level() -> void:
	var sim := Simulation.new(355)
	sim.expedition.travel.open[CRYPT] = true
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.party.gold = 149
	var goal: Goals.Goal = CampGoal.next(sim)
	assert_eq(goal.work, TREE, "0 of 12 tonics before 149 of 150,000 gold")
	assert_eq(goal.target, 1, "its first stage")
	assert_eq(goal.detail, "12 tonics")
	sim.party.gold = 149_999
	assert_eq(_goal_of(sim), TREE, "however near the level is")
	sim.party.gold = 150_000
	assert_eq(_goal_of(sim), APOTHECARY, "what can be paid for still comes first")


func test_r2_every_other_order_is_as_it_was() -> void:
	var sim := Simulation.new(355)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.works.restore_material(TONIC, 11)
	assert_eq(_goal_of(sim), KILN, "a workshop not yet built before it")
	sim.works.restore_material(TONIC, 12)
	assert_eq(_goal_of(sim), TREE, "one that can be paid for before that")
	# Two not begun: the larger share, then the content's order.
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.restore_material(TONIC, 3)
	sim.works.restore_material(FIREBRICK, 4)
	assert_eq(_goal_of(sim), TREE, "3 of 12 before 4 of 20")
	sim.works.restore_material(FIREBRICK, 6)
	assert_eq(_goal_of(sim), BEACON, "6 of 20 before 3 of 12")
	sim.works.restore_material(TONIC, 0)
	sim.works.restore_material(FIREBRICK, 0)
	assert_eq(_goal_of(sim), Content.great_work_ids()[0], "equal: in order")
	# Begun, a great work is one among the rest: the largest share.
	for id: StringName in Content.great_work_ids():
		sim.works.great.restore(id, 1)
	sim.party.gold = 15_000
	sim.works.restore_material(TONIC, 2)
	assert_eq(_goal_of(sim), Content.workshop_ids()[0], "a tenth before a fifteenth")
	sim.works.restore_material(TONIC, 6)
	assert_eq(_goal_of(sim), TREE, "a fifth before a tenth")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_request_for_another_area_says_where_the_party_is() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		set_party_level(sim, 60)
		sim.expedition.travel.open[CRYPT] = true
		sim.requests.restore(0, KILLS, MOSSY, 37, 0)
		sim.requests.restore(1, KILLS, CRYPT, 37, 0)
		var board: BoardTab = (await _camp_on(main, ShopWindow.Page.REQUESTS)).board
		var mossy: BoardNote = board.notes[0]
		var crypt: BoardNote = board.notes[1]
		assert_eq(sim.expedition.place, MOSSY, "setup: the party is in Mossy Hollow")
		assert_eq(_note_words(mossy), _nests_story(), "in its area: its story")
		assert_eq(_note_words(crypt), "The party is in Mossy Hollow.", "another's")
		assert_true(crypt.words.is_visible_in_tree())
		# The Camp stays open as the party moves.
		_go_to(sim, CRYPT)
		for i: int in 2:
			_frame(main, 0, BoardTab.READ_EVERY)
			await _frames()
		assert_eq(_note_words(mossy), "The party is in the Old Crypt.", "it left: worded again")
		assert_true(
			mossy.get_global_rect().encloses(_ink_rect(mossy.words)), "%s: on the note" % room
		)
		assert_eq(_note_words(crypt), RequestWords.line(Content.request(KILLS), CRYPT), "its story")
		_go_to(sim, MOSSY)
		for i: int in 2:
			_frame(main, 0, BoardTab.READ_EVERY)
			await _frames()
		assert_eq(_note_words(mossy), _nests_story(), "back: the story returns")
		main.free()


func test_r3_a_note_that_names_no_area_keeps_its_story() -> void:
	var request: RequestDef = Content.request(KILLS).duplicate() as RequestDef
	request.line = "The colony wants a hand."
	assert_eq(RequestWords.line(request, &"", CRYPT), "The colony wants a hand.")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_great_works_panel_says_beginning_one_brings_the_trader() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _both_built(0, 0, room)
		var works: Works = main.simulation.works
		for id: StringName in Content.great_work_ids():
			works.restore_material(FIREBRICK, 0)
			works.restore_material(TONIC, 0)
			var what: String = "%s, %s" % [room, id]
			var shop: ShopWindow = await _on_work(main, id)
			var panel: GreatWorkPanel = shop.works.great_work_panel(id)
			var tall: float = panel.size.y
			_says(panel.line, "2 more batches. " + TRADER_LINE, UiColours.SOFT, what)
			var shown: Rect2 = shop.works_scroll.get_global_rect().grow(0.5)
			assert_true(shown.encloses(_ink_rect(panel.line)), what + ": all of it seen")
			assert_lte(WindowText.ink(panel.line), panel.size.x, what + ": on one line")
			works.restore_material(Content.great_work(id).material, 1_000)
			await _play_still(main)
			_says(panel.line, TRADER_LINE, UiColours.SOFT, what + ": it can be paid")
			assert_eq(panel.size.y, tall, what + ": nothing moves")
		# One begun: neither says it, though the other is not.
		works.restore_material(FIREBRICK, 0)
		works.great.restore(TREE, 1)
		var beacon: GreatWorkPanel = (await _on_work(main, BEACON)).works.great_work_panel(BEACON)
		assert_eq(beacon.line.text, "2 more batches.", "the other begun")
		works.restore_material(TONIC, 1_000)
		var tree: GreatWorkPanel = (await _on_work(main, TREE)).works.great_work_panel(TREE)
		assert_eq(tree.line.text, "", "begun")
		main.free()


func test_r4_it_goes_as_the_first_is_begun() -> void:
	var main: Main = _both_built(20, 0)
	var sim: Simulation = main.simulation
	var panel: GreatWorkPanel = (await _on_work(main, TREE)).works.great_work_panel(TREE)
	assert_string_ends_with(panel.line.text, TRADER_LINE)
	# The Beacon begun moves nothing else the Elder Tree's panel shows.
	sim.works.raise(BEACON)
	_frame(main, 1)
	assert_eq(sim.works.stage(BEACON), 1, "setup: begun")
	assert_eq(panel.line.text, "2 more batches.")


# --- R5 ------------------------------------------------------------------------


func test_r5_missing_gold_is_bright_on_a_levels_price() -> void:
	var main: Main = _both_built(0, 0)
	var sim: Simulation = main.simulation
	for id: StringName in Content.workshop_ids():
		var asked: int = Content.workshop(id).level_gold[1]
		sim.party.gold = floori(asked / 2.0)
		var panel: WorkshopPanel = (await _on_work(main, id)).works.workshop_panel(id)
		var price: PriceButton = panel.level_buttons[1]
		assert_true(price.disabled, "%s: off for want of gold" % id)
		assert_eq(price.gold_ink_drawn, UiColours.colour(UiColours.BONE), "%s: bright" % id)
		assert_eq(price.coin_tint_drawn, Color.WHITE, "%s: its coin whole" % id)
		assert_gt(price.saved, 0, "%s: its bar stays" % id)
		sim.party.gold = asked
		await _play_still(main)
		assert_true(price.offers, "%s: it can be paid" % id)
		assert_false(price.gold_lacking, "%s: nothing lacks" % id)
		assert_eq(price.gold_ink_drawn, UiColours.colour(UiColours.GOLD), "%s: its own" % id)
