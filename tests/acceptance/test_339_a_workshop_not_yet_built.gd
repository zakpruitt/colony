extends CampFixture
## Acceptance tests for specs/339-a-workshop-not-yet-built/spec.md, one per requirement a test can
## hold.

const WORKSHOPS: Array[StringName] = [&"kiln", &"apothecary"]
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const PLENTY: int = 100_000
## UI pixels the row may stand from where the built panel's does: what rounding leaves.
const ROW_SHIFT: float = 1.0

# --- Helpers -------------------------------------------------------------------


## The panel of [param id] at [param level], its area open, the party holding [param held] of every
## resource and gold for any level.
func _panel_at(main: Main, id: StringName, level: int, held: int) -> WorkshopPanel:
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(id).opened_by] = true
	for resource: StringName in Content.resource_ids():
		sim.party.set_resource(resource, held)
	sim.party.gold = 10_000_000
	sim.works.restore_workshop(id, level, 0, 0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop.works.workshop_panel(id)


## Each label and picture seen under [param node], in order: its words and colour, or its texture.
static func _seen_parts(node: Node) -> Array:
	var parts: Array = []
	for child: Node in node.get_children():
		var label: Label = child as Label
		var picture: TextureRect = child as TextureRect
		if label != null and label.is_visible_in_tree():
			parts.append([label.text, label.get_theme_color(&"font_color")])
		elif picture != null and picture.is_visible_in_tree():
			parts.append(picture.texture)
		parts.append_array(_seen_parts(child))
	return parts


## The words of every label seen in [param panel].
func _words_seen(panel: WorkshopPanel) -> Array[String]:
	var labels: Array[Label] = []
	_labels(panel, labels)
	var words: Array[String] = []
	for label: Label in labels:
		words.append(label.text)
	return words


## Every button seen in [param panel].
static func _buttons_seen(panel: WorkshopPanel) -> Array[BaseButton]:
	var buttons: Array[BaseButton] = []
	for node: Node in panel.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if button.is_visible_in_tree():
			buttons.append(button)
	return buttons


# --- R1 ------------------------------------------------------------------------


func test_r1_it_shows_what_it_will_make_as_a_built_one_does() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for id: StringName in WORKSHOPS:
			# With plenty of everything, and short of everything.
			for held: int in [PLENTY, 7]:
				var what: String = "%s, %s, holding %d" % [room, id, held]
				var def: WorkshopDef = Content.workshop(id)
				var panel: WorkshopPanel = await _panel_at(main, id, 0, held)
				var row: Control = panel.rows.contents[0].get_parent() as Control
				_says(panel.heading, def.display_name, UiColours.BONE, what)
				assert_true(row.is_visible_in_tree(), what + ": the row")
				var unbuilt: Array = _seen_parts(row)
				var stood: Vector2 = row.global_position + row.size / 2.0
				# "Makes", two inputs, "+", ">", the output and the time.
				assert_eq(unbuilt.size(), 10, what + ": its parts")
				assert_has(unbuilt, TradeWords.icon(def.output), what + ": what it makes")
				var column: Control = panel.get_node("Columns/Left") as Control
				assert_true(
					column.get_global_rect().grow(0.01).encloses(row.get_global_rect()),
					what + ": in its column"
				)
				panel = await _panel_at(main, id, 1, held)
				assert_eq(unbuilt, _seen_parts(row), what + ": the same built")
				var stands: Vector2 = row.global_position + row.size / 2.0
				assert_lte(stood.distance_to(stands), ROW_SHIFT, what + ": in the same place")
		main.free()


func test_r1_its_pictures_say_what_they_are() -> void:
	var main: Main = _main(ROOM_LARGE)
	for id: StringName in WORKSHOPS:
		var panel: WorkshopPanel = await _panel_at(main, id, 0, PLENTY)
		var output: MaterialDef = Content.material(Content.workshop(id).output)
		var said: PackedStringArray = _camp_tip(main, panel.rows.icons[-1])
		assert_eq(said[0], UiFormat.capital(output.plural), "%s: what it makes" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_nothing_about_what_is_not_there() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for id: StringName in WORKSHOPS:
			var what: String = "%s, %s" % [room, id]
			var def: WorkshopDef = Content.workshop(id)
			var panel: WorkshopPanel = await _panel_at(main, id, 0, PLENTY)
			# The left is its name, the row and what its product is for; the right is the levels.
			var left: Array[String] = [
				def.display_name,
				"Makes",
				UiFormat.group_thousands(def.inputs[def.inputs.keys()[0]]),
				"+",
				UiFormat.group_thousands(def.inputs[def.inputs.keys()[1]]),
				">",
				str(def.amount),
				"every %s" % WorkshopPanel.batch_time(def, 1),
				"For",
				WorkshopRows.uses(def),
			]
			var words: Array[String] = _words_seen(panel)
			assert_eq(words.slice(0, left.size()), left, what + ": the left")
			for i: int in def.levels():
				left.append(def.level_names[i])
				left.append(WorkshopPanel.gives_text(def, i + 1))
			assert_eq(words, left, what + ": and the levels")
			var buttons: Array[BaseButton] = _buttons_seen(panel)
			assert_eq(buttons, [panel.level_buttons[0]] as Array[BaseButton], what + ": one button")
			assert_false(panel.level_buttons[0].disabled, what + ": it can be pressed")
			assert_eq(panel.level_buttons[0].text, UiFormat.group_thousands(def.level_gold[0]))
			# Pressed, the workshop is built and its other rows come.
			_click_on(main, panel.level_buttons[0])
			_frame(main, 1)
			await _play_still(main)
			assert_eq(main.simulation.works.level(id), 1, what + ": built")
			for row: Control in panel.rows.contents:
				assert_true(row.is_visible_in_tree(), what + ": every row, built")
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_closed_one_is_as_it_was() -> void:
	var main: Main = _main(ROOM_SMALL)
	for id: StringName in WORKSHOPS:
		var def: WorkshopDef = Content.workshop(id)
		var panel: WorkshopPanel = await _panel_at(main, id, 0, PLENTY)
		main.simulation.expedition.travel.open.erase(def.opened_by)
		await _play_still(main)
		assert_true(panel.coming.is_visible_in_tree(), "%s: the card" % id)
		_says(panel.state_label, WorkshopPanel.opens_text(def), UiColours.SOFT, id)
		assert_false(panel.rows.is_visible_in_tree(), "%s: no recipe" % id)
		assert_eq(_buttons_seen(panel), [] as Array[BaseButton], "%s: no button" % id)
