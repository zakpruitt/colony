extends CampFixture
## Acceptance tests for specs/324-a-workshop-you-can-read/spec.md, one per requirement.
##
## A time is asked of [method UiFormat.duration], never typed: how a time is worded is not this
## panel's to say.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const WORKSHOPS: Array[StringName] = [KILN, APOTHECARY]
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const PLENTY: int = 100_000
## A share of a pixel that counts as none.
const CLOSE: float = 0.01
## Frames after which the frame of the screen has nothing left to word.
const SETTLE_FRAMES: int = 90

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room] with every area open, plenty of every resource and no gold.
func _works_main(room: Vector2i) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	_hold_each(sim, PLENTY)
	sim.party.gold = 0
	return main


static func _hold_each(sim: Simulation, count: int) -> void:
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, count)


## The panel of [param id] shown at [param level], holding [param held] batches, the one in hand
## with [param left] ticks to go, [param fired] made; laid out and drawn.
func _seen_panel(
	main: Main, id: StringName, level: int, held: int = 0, left: int = 0, fired: int = 0
) -> WorkshopPanel:
	main.simulation.works.restore_workshop(id, level, held, left, fired)
	var shop: ShopWindow = main.hud.shop
	if not shop.is_open():
		await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop.works.workshop_panel(id)


static func _countdown(ticks: int) -> String:
	return UiFormat.duration(GamePace.real_of_ticks(ticks), true)


## What shows in [param row], left to right.
static func _shown_in(row: Control) -> Array[Control]:
	var shown: Array[Control] = []
	for child: Node in row.get_children():
		var part: Control = child as Control
		if part != null and part.is_visible_in_tree() and part.size.x > 0.0:
			shown.append(part)
	return shown


static func _left_of(control: Control) -> float:
	return control.get_global_rect().position.x


# --- R1 ------------------------------------------------------------------------


func test_r1_named_rows() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_main(room)
		for id: StringName in WORKSHOPS:
			var what: String = "%s, %s" % [room, id]
			var def: WorkshopDef = Content.workshop(id)
			var panel: WorkshopPanel = await _seen_panel(main, id, 3, 1, BATCH_LONG, 60)
			var rows: WorkshopRows = panel.rows
			var called: Array[String] = ["Makes", def.working, "Queue", "In store", "Marks"]
			assert_eq(rows.names.size(), called.size(), what)
			assert_eq(rows.contents.size(), called.size(), what)
			_says(panel.heading, def.display_name, UiColours.BONE, what)
			_says(panel.level_label, "level 3 of 4", UiColours.SOFT, what)
			var under: float = panel.heading.get_global_rect().end.y
			for i: int in called.size():
				var at: String = "%s: %s" % [what, called[i]]
				_says(rows.names[i], called[i], UiColours.FAINT, at)
				var shown: Array[Control] = _shown_in(rows.contents[i])
				assert_gt(shown.size(), 1, at + " has a content")
				if shown.is_empty():
					continue
				assert_almost_eq(
					_left_of(rows.names[i]), _left_of(panel.heading), CLOSE, at + ": one left edge"
				)
				assert_almost_eq(
					_left_of(shown[0]), _left_of(rows.contents[0]), CLOSE, at + ": one second edge"
				)
				assert_gt(_left_of(shown[0]), rows.names[i].get_global_rect().end.x, at)
				for part: Control in shown + ([rows.names[i]] as Array[Control]):
					assert_gte(part.get_global_rect().position.y, under - CLOSE, at + ": under")
				for part: Control in shown:
					under = maxf(under, part.get_global_rect().end.y)
			assert_eq(panel.level_rows.size(), def.levels(), "the levels stand at the right")
			for row: Control in panel.level_rows:
				assert_true(row.is_visible_in_tree(), what + ": a level")
				assert_gt(_left_of(row), rows.get_global_rect().end.x, what + ": at the right")
			# Not built, and closed: as they were.
			panel = await _seen_panel(main, id, 0)
			assert_false(panel.rows.is_visible_in_tree(), what + ": not built, no rows")
			_says(panel.plan.state_label, "Not built", UiColours.SOFT, what)
			_says(
				panel.plan.reason_label,
				"Build the %s first" % def.display_name.to_lower(),
				UiColours.SOFT,
				what
			)
			assert_true(panel.plan.queue_button.is_visible_in_tree(), what)
			assert_true(panel.plan.queue_button.disabled, what)
			main.simulation.expedition.travel.open.erase(def.opened_by)
			await _play_still(main)
			_says(panel.plan.state_label, WorkshopPanel.opens_text(def), UiColours.SOFT, what)
			assert_true(panel.coming.is_visible_in_tree(), what + ": what it will do")
			assert_false(panel.rows.is_visible_in_tree(), what + ": closed, no rows")
			assert_false(panel.plan.queue_button.is_visible_in_tree(), what)
			main.simulation.expedition.travel.open[def.opened_by] = true
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_recipe_in_pictures() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var inputs: Array[StringName] = def.inputs.keys()
		_hold_each(sim, PLENTY)
		var panel: WorkshopPanel = await _seen_panel(main, id, 3)
		var rows: WorkshopRows = panel.rows
		var every: String = "every %s" % _countdown(def.batch_ticks(3))
		var first: String = str(def.inputs[inputs[0]])
		var second: String = str(def.inputs[inputs[1]])
		var made: String = str(def.amount)
		assert_eq(_row_words(rows.contents[0]), ["", first, "+", "", second, ">", "", made, every])
		_says(rows.recipe_labels[0], first, UiColours.BONE, "%s: held" % id)
		# Each icon is the thing's own, and says what it is and where it comes from.
		var things: Array[StringName] = [inputs[0], inputs[1], def.output]
		var from: Array[String] = [
			ResourceIcon.where_from(sim, inputs[0]),
			ResourceIcon.where_from(sim, inputs[1]),
			"Firebrick comes from the kiln." if id == KILN else "Tonics come from the apothecary.",
		]
		var plural: String = Content.material(def.output).plural
		var titles: Array[String] = [
			ResourceIcon.title(inputs[0]), ResourceIcon.title(inputs[1]), UiFormat.capital(plural)
		]
		for i: int in things.size():
			assert_same(rows.icons[i].texture, TradeWords.icon(things[i]), String(things[i]))
			assert_not_null(rows.icons[i].texture, String(things[i]))
			assert_eq(
				_camp_tip(main, rows.icons[i]), PackedStringArray([titles[i], from[i]]), titles[i]
			)
		# Short of the second alone: it is quieter, and what is held is after it.
		sim.party.set_resource(inputs[1], 7)
		await _play_still(main)
		_says(rows.recipe_labels[0], first, UiColours.BONE, "%s: held" % id)
		_says(rows.recipe_labels[2], second, UiColours.SOFT, "%s: short" % id)
		_says(rows.recipe_labels[3], "(have 7)", UiColours.FAINT, "%s: what is held" % id)
		var words: Array[String] = _row_words(rows.contents[0])
		assert_eq(words, ["", first, "+", "", second, "(have 7)", ">", "", made, every])


## The words of each part showing in [param row], left to right: "" for a picture.
static func _row_words(row: Control) -> Array[String]:
	var words: Array[String] = []
	for part: Control in _shown_in(row):
		words.append((part as Label).text if part is Label else "")
	return words


# --- R3 ------------------------------------------------------------------------


func test_r3_the_batchs_row_carries_its_own_time() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var half: int = floori(def.batch_ticks(2) / 2.0)
		var panel: WorkshopPanel = await _seen_panel(main, id, 2, 1, half)
		var rows: WorkshopRows = panel.rows
		_says(rows.doing_label, def.working, UiColours.FAINT, "a batch in hand")
		assert_same(rows.names[1], rows.doing_label, "the row's name")
		assert_almost_eq(panel.bar.fraction, 0.5, 0.01, "half made")
		assert_eq(rows.left_label.text, _countdown(half))
		var bar: Rect2 = panel.bar.get_global_rect()
		var left: Rect2 = rows.left_label.get_global_rect()
		assert_between(left.position.x - bar.end.x, 1.0, 16.0, "at the bar's right end")
		assert_between(left.get_center().y, bar.position.y, bar.end.y, "on its row")
		assert_true(rows.contents[1].is_ancestor_of(rows.left_label), "in its row")
		# Nothing in the queue, and a batch could be paid for.
		sim.works.restore_workshop(id, 2, 0, 0, 0)
		await _play_still(main)
		_says(rows.doing_label, "Idle", UiColours.FAINT, "nothing in hand")
		assert_eq(panel.bar.fraction, 0.0, "idle: empty")
		assert_true(panel.bar.is_visible_in_tree(), "idle: the bar stands")
		assert_eq(rows.left_label.text, "nothing queued")
		# Nor could one be: the first thing short, then the second.
		for resource: StringName in def.inputs:
			_hold_each(sim, PLENTY)
			sim.party.set_resource(resource, def.inputs[resource] - 5)
			await _play_still(main)
			var why: String = "needs 5 more %s" % ResourceIcon.named(resource, 5)
			assert_eq(rows.left_label.text, why)
			var said: int = 0
			for word: String in _panel_words(panel):
				said += 1 if word.to_lower().contains("needs") else 0
			assert_eq(said, 1, "said once")
		_hold_each(sim, PLENTY)


func test_r3_a_firing_workshop_says_why_no_more_can_be_queued() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var tip: UiTip = main.hud.shop.tip
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		for resource: StringName in def.inputs:
			_hold_each(sim, PLENTY)
			var panel: WorkshopPanel = await _seen_panel(main, id, 2, 1, BATCH_LONG)
			var price: String = tip.text_for(panel.queue_button)
			_camp_tip(main, panel.queue_button)
			assert_eq(tip.note_label.text, "", "it can be queued: no need")
			sim.party.set_resource(resource, def.inputs[resource] - 5)
			await _play_still(main)
			var rows: WorkshopRows = panel.rows
			_says(rows.left_label, _countdown(BATCH_LONG), UiColours.BONE, "the countdown")
			var at: int = 2 * def.inputs.keys().find(resource)
			var asked: int = def.inputs[resource]
			_says(rows.recipe_labels[at], str(asked), UiColours.SOFT, "the short amount")
			_says(rows.recipe_labels[at + 1], "(have %d)" % (asked - 5), UiColours.FAINT, "held")
			assert_true(panel.queue_button.disabled, "off")
			assert_eq(_camp_tip(main, panel.queue_button)[1], price, "what a batch costs")
			var need: String = "needs 5 more %s" % ResourceIcon.named(resource, 5)
			assert_eq(tip.note_label.text, need, "and what is needed")
			assert_false(_panel_words(panel).has(need), "the rows do not say it")
			# Full: no input would let another in. Idle: the row says it.
			for held: int in [2, 0]:
				await _seen_panel(main, id, 2, held, BATCH_LONG * mini(held, 1))
				_camp_tip(main, panel.queue_button)
				assert_eq(tip.note_label.text, "", "%d held: no need" % held)


func _panel_words(panel: WorkshopPanel) -> Array[String]:
	var labels: Array[Label] = []
	_labels(panel, labels)
	var words: Array[String] = []
	for label: Label in labels:
		words.append(label.text)
	return words


# --- R4 ------------------------------------------------------------------------


func test_r4_slots_you_can_count() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var tip: UiTip = main.hud.shop.tip
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var panel: WorkshopPanel = await _seen_panel(main, id, 1, 0)
		var rows: WorkshopRows = panel.rows
		assert_eq(rows.held_label.text, "0 of 1")
		assert_eq(panel.slots.boxes.size(), 4, "a box a slot")
		if panel.slots.boxes.size() != 4:
			return
		# Each locked slot names the level that opens it.
		for i: int in range(1, 4):
			var level: int = 2 if i == 1 else 4
			assert_eq(panel.slots.look_of(i), QueueSlots.Look.LATER)
			var opens: String = "Opens at level %d, %s." % [level, def.level_names[level - 1]]
			assert_eq(tip.text_for(panel.slots.boxes[i]), opens)
			assert_eq(_camp_tip(main, panel.slots.boxes[i])[1], opens, "pointed at")
		panel = await _seen_panel(main, id, 4, 1, BATCH_LONG)
		assert_eq(rows.held_label.text, "1 of 4")
		assert_eq(tip.text_for(panel.slots.boxes[3]), "1 of 4 batches held.", "open: the queue")
		assert_eq(panel.fill_button.text, "Queue 3")
		var parts: Array[Control] = [
			panel.slots, rows.held_label, panel.queue_button, panel.fill_button
		]
		for i: int in parts.size():
			assert_true(parts[i].is_visible_in_tree())
			assert_true(rows.contents[2].is_ancestor_of(parts[i]), "in the row")
			if i > 0:
				assert_gt(_left_of(parts[i]), parts[i - 1].get_global_rect().end.x, "in order")
		assert_almost_eq(
			panel.fill_button.get_global_rect().end.x,
			rows.get_global_rect().end.x,
			CLOSE,
			"the end"
		)
		# Full: the count says so, the button is off and holds its place, and no sentence does.
		var stood: Vector2 = panel.queue_button.global_position
		panel = await _seen_panel(main, id, 4, 4, BATCH_LONG)
		assert_eq(rows.held_label.text, "4 of 4")
		assert_true(panel.queue_button.disabled)
		assert_false(panel.fill_button.is_visible_in_tree())
		assert_eq(panel.queue_button.global_position, stood, "it does not move")
		var labels: Array[Label] = []
		_labels(rows.contents[2], labels)
		assert_eq(labels, [rows.held_label] as Array[Label], "the row's only words")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_thing_itself() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		sim.works.restore_material(def.output, 30)
		var panel: WorkshopPanel = await _seen_panel(main, id, 2)
		var rows: WorkshopRows = panel.rows
		assert_same(rows.store_icon.texture, TradeWords.icon(def.output))
		assert_eq(_shown_in(rows.contents[3])[0], rows.store_icon, "the icon first")
		var plural: String = Content.material(def.output).plural
		_says(rows.store_label, "30 %s" % plural, UiColours.BONE, "the store")
		# A batch made flashes it.
		sim.works.restore_workshop(id, 2, 1, 1, 0)
		_frame(main, 1)
		assert_eq(sim.works.fired(id), 1, "(a batch is made)")
		assert_true(panel.flashing())
		_says(rows.store_label, "%d %s" % [30 + def.amount, plural], UiColours.WHITE, "bright")
		for i: int in 60:
			_frame(main, 0)
		assert_false(panel.flashing())
		_says(rows.store_label, "%d %s" % [30 + def.amount, plural], UiColours.BONE, "at rest")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_bar_that_says_what_it_counts() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var tip: UiTip = main.hud.shop.tip
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var next: int = def.finish_at[1]
		var panel: WorkshopPanel = await _seen_panel(main, id, 2, 0, 0, 60)
		var rows: WorkshopRows = panel.rows
		assert_true(panel.mark_bar.thin)
		assert_almost_eq(panel.mark_bar.fraction, 60.0 / next, 0.001, "as its words say")
		assert_eq(_shown_in(rows.contents[4]), [panel.mark_bar, rows.made_label] as Array[Control])
		assert_eq(rows.made_label.text, "60 of %d batches" % next)
		assert_eq(
			tip.text_for(rows.contents[4]),
			"%d more batches until its next mark of use shows in the scene." % (next - 60)
		)
		assert_eq(_camp_tip(main, panel.mark_bar)[1], tip.text_for(rows.contents[4]), "pointed at")
		panel = await _seen_panel(main, id, 2, 0, 0, 1234)
		assert_eq(_shown_in(rows.contents[4]), [rows.all_marks, rows.made_label] as Array[Control])
		assert_eq(rows.made_label.text, "1,234 batches")
		assert_eq(
			_camp_tip(main, rows.all_marks)[1],
			"Every mark of use is earned: they show on the workshop in the scene."
		)


# --- R7 ------------------------------------------------------------------------


func test_r7_it_fits() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_main(room)
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		for id: StringName in WORKSHOPS:
			var def: WorkshopDef = Content.workshop(id)
			sim.works.restore_material(def.output, 123_456)
			for level: int in range(1, def.levels() + 1):
				for short: bool in [false, true]:
					for held: int in [0, 1]:
						_hold_each(sim, PLENTY)
						if short:
							for resource: StringName in def.inputs:
								sim.party.set_resource(resource, def.inputs[resource] - 11)
						var left: int = def.batch_ticks(1) if held > 0 else 0
						var panel: WorkshopPanel = await _seen_panel(
							main, id, level, held, left, 99
						)
						_panel_seen_whole(
							panel, shop, "%s, %s %d, short %s, %d" % [room, id, level, short, held]
						)
		main.free()


## [param panel] is seen whole under the row of tiles, nothing to scroll, no part of a row over
## another.
func _panel_seen_whole(panel: WorkshopPanel, shop: ShopWindow, what: String) -> void:
	assert_false(shop.works_scroll.get_v_scroll_bar().visible, what + ": nothing to scroll")
	var page: Rect2 = shop.works_scroll.get_global_rect().grow(CLOSE)
	assert_true(page.encloses(panel.get_global_rect()), what + ": whole")
	var strip: Rect2 = shop.strip.get_global_rect()
	assert_gte(panel.get_global_rect().position.y, strip.end.y - CLOSE, what + ": under the tiles")
	var column: Rect2 = (panel.get_node("Columns/Left") as Control).get_global_rect()
	assert_almost_eq(column.size.x, float(WorkshopPanel.COLUMN_WIDE), CLOSE, what + ": no wider")
	assert_true(column.grow(CLOSE).encloses(panel.rows.get_global_rect()), what + ": in its column")
	for button: UiButton in [panel.queue_button, panel.fill_button]:
		var in_column: bool = column.grow(CLOSE).encloses(button.get_global_rect())
		assert_true(in_column or not button.visible, "%s: %s inside" % [what, button.name])
	assert_gte(panel.bar.size.x, 60.0, what + ": a bar to read")
	for i: int in panel.rows.contents.size():
		var end: float = panel.rows.names[i].get_global_rect().end.x
		for part: Control in _shown_in(panel.rows.contents[i]):
			var at: Rect2 = part.get_global_rect()
			assert_gte(at.position.x, end, "%s: row %d, clear" % [what, i])
			assert_true(column.grow(CLOSE).encloses(at), "%s: row %d, inside" % [what, i])
			end = at.end.x


func test_r7_a_still_frame_costs_nothing() -> void:
	var main: Main = _works_main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var works: WorksTab = main.hud.shop.works
	for id: StringName in WORKSHOPS:
		for held: int in [0, 1]:
			var panel: WorkshopPanel = await _seen_panel(main, id, 2, held, BATCH_LONG * held)
			assert_true(panel.rows.is_visible_in_tree(), "the rows show")
			# What else the screen was still wording as the game began is done with.
			for i: int in SETTLE_FRAMES:
				_frame(main, 0)
			await _play_still(main)
			var sorts: Array[int] = [0]
			var count: Callable = func() -> void: sorts[0] += 1
			var boxes: Array[Control] = []
			_controls(panel, boxes)
			for box: Control in boxes:
				if box is Container:
					(box as Container).sort_children.connect(count)
			var worded: int = works.worded
			var changes: int = WindowText.changes
			var draws: int = panel.bar.draws + panel.mark_bar.draws + panel.slots.draws
			for i: int in 30:
				_frame(main, 0)
			await _play_still(main)
			assert_eq(works.worded, worded, "nothing worded")
			assert_eq(WindowText.changes, changes, "no label set")
			assert_eq(sorts[0], 0, "nothing laid out")
			assert_eq(panel.bar.draws + panel.mark_bar.draws + panel.slots.draws, draws)
			# The counts do count.
			sim.works.restore_workshop(id, 4, 1 - held, BATCH_LONG * (1 - held), 30)
			await _play_still(main)
			assert_eq(works.worded, worded + 1, "(a change is worded once)")
			assert_gt(WindowText.changes, changes, "(and set)")
			assert_gt(sorts[0], 0, "(and laid out)")
			for box: Control in boxes:
				if box is Container:
					(box as Container).sort_children.disconnect(count)


# --- R8 ------------------------------------------------------------------------


func test_r8_a_time_is_worded_as_the_tiles_word_theirs() -> void:
	var main: Main = _works_main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var panel: WorkshopPanel = await _seen_panel(main, id, 1, 1, 1)
		var tile: CampTile = main.hud.shop.strip.tile_of(id)
		# A whole batch down to its last tick, minutes that are not whole among them.
		var whole: int = def.batch_ticks(1)
		for left: int in [whole, whole - 1, floori(whole / 3.0), floori(whole / 7.0), 100, 1]:
			sim.works.restore_workshop(id, 1, 1, left, 0)
			_frame(main, 0)
			assert_eq(panel.rows.left_label.text, _countdown(left), "%s: %d left" % [id, left])
			assert_eq(panel.rows.left_label.text, tile.value.text, "%s: as its tile" % id)
		for level: int in range(1, def.levels() + 1):
			sim.works.restore_workshop(id, level, 0, 0, 0)
			_frame(main, 0)
			var length: String = _countdown(def.batch_ticks(level))
			assert_eq(panel.rows.time_label.text, "every %s" % length, "level %d" % level)
