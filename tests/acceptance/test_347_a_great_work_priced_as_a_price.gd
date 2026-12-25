extends CampFixture
## Acceptance tests for specs/347-a-great-work-priced-as-a-price/spec.md, one per requirement a
## test can hold.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"
const FIREBRICK: StringName = &"firebrick"
const TONIC: StringName = &"tonic"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const PLENTY: int = 100_000
## A share of a pixel that counts as none.
const CLOSE: float = 0.01

# --- Helpers -------------------------------------------------------------------


## The panel of great work [param id] with [param stage] stages built and [param held] of its
## material in store, laid out and drawn.
func _great_panel(main: Main, id: StringName, stage: int, held: int) -> GreatWorkPanel:
	var works: Works = main.simulation.works
	works.great.restore(id, stage)
	works.restore_material(Content.great_work(id).material, held)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop.works.great_work_panel(id)


## The panel of workshop [param id] at [param level], its area open and the party holding
## [param held] of every resource, laid out and drawn.
func _shop_panel(main: Main, id: StringName, level: int, held: int) -> WorkshopPanel:
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(id).opened_by] = true
	for resource: StringName in Content.resource_ids():
		sim.party.set_resource(resource, held)
	sim.works.restore_workshop(id, level, 0, 0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(id)
	await _play_still(main)
	return shop.works.workshop_panel(id)


## The part of [param panel]'s stage [param index] standing for a later stage's price.
static func _later_of(panel: GreatWorkPanel, index: int) -> Control:
	return panel.stage_rows[index].find_child("Later", true, false) as Control


## [param on] painted [param material_id]'s picture and [param words] in [param ink], whole
## inside itself.
func _priced(
	on: Control, material_id: StringName, words: String, ink: StringName, what: String
) -> void:
	assert_true(on.is_visible_in_tree(), what + ": it shows")
	var part: PricePart = on.get(&"part") as PricePart
	assert_not_null(part, what + ": it has a price's part")
	if part == null:
		return
	assert_eq(part.id, material_id, what + ": of its material")
	assert_same(part.picture, TradeWords.icon(material_id), what + ": its picture")
	assert_eq(part.words, words, what + ": its number")
	assert_eq(part.ink_drawn, UiColours.colour(ink), what + ": its tone")
	var large: Vector2 = part.picture.get_size() * WorkshopRows.ICON_SCALE
	assert_eq(part.picture_drawn.size, large, what + ": as large as a recipe's")
	var room := Rect2(Vector2.ZERO, on.size)
	assert_true(room.encloses(part.picture_drawn), what + ": inside")
	var end: float = part.picture_drawn.position.x + part.wide
	assert_lte(end, room.end.x, what + ": the number inside")


# --- R1 ------------------------------------------------------------------------


func test_r1_a_stages_price_is_drawn_as_a_draughts() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _both_built(0, 0, room)
		for id: StringName in [BEACON, TREE]:
			var def: GreatWorkDef = Content.great_work(id)
			var price: int = def.stage_prices[2]
			for held: int in [30, price]:
				var what: String = "%s, %s, %d held" % [room, id, held]
				var short: bool = held < price
				var panel: GreatWorkPanel = await _great_panel(main, id, 2, held)
				var button: UiButton = panel.stage_buttons[2]
				assert_true(button is DraughtsPanel.PourButton, what + ": the draughts' button")
				assert_eq(button.text, "", what + ": no words beside the price")
				assert_eq(button.disabled, short, what + ": off while short")
				assert_eq(button.offers, not short, what + ": gold once it can be paid")
				var words: String = "%d/%d" % [held, price] if short else str(price)
				var ink: StringName = UiColours.BONE if short else UiColours.GOLD
				_priced(button, def.material, words, ink, what)
				# The stage after has the same picture and its number, faint, and no button.
				assert_null(panel.stage_buttons[3], what + ": a later stage has no button")
				var asks := panel.stage_rows[3].find_child("Raise", true, false) as UiButton
				assert_false(asks.is_visible_in_tree(), what + ": nor shows one")
				var later: Control = _later_of(panel, 3)
				_priced(later, def.material, str(def.stage_prices[3]), UiColours.FAINT, what)
				var part: PricePart = later.get(&"part") as PricePart
				if part != null:
					assert_eq(part.tint_drawn, UiButton.ICON_OFF, what + ": its picture faint")
				for i: int in 3:
					assert_false(_later_of(panel, i).is_visible_in_tree(), what + ": no other")
		main.free()


func test_r1_a_draughts_picture_is_as_large() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _both_built(0, 5, room)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
		shop.show_work(DraughtsPanel.ID)
		await _play_still(main)
		for button: DraughtsPanel.PourButton in shop.works.draughts_panel().pour_buttons:
			_priced(button, TONIC, "5/12", UiColours.BONE, "%s, a draught" % room)
			assert_eq(button.size, Vector2(DraughtsPanel.BUTTON_WIDE, UiTheme.BUTTON_HEIGHT))
		main.free()


func test_r1_a_stages_button_names_what_it_asks() -> void:
	var main: Main = _both_built(0, 0)
	var said: Dictionary[StringName, String] = {
		BEACON: "300 firebrick, from the kiln",
		TREE: "80 tonics, from the apothecary",
	}
	for id: StringName in said:
		for held: int in [0, 300]:
			var panel: GreatWorkPanel = await _great_panel(main, id, 2, held)
			var words: String = _camp_tip(main, panel.stage_buttons[2])[1]
			assert_eq(words, said[id], "%s, %d held" % [id, held])


# --- R2 ------------------------------------------------------------------------


func test_r2_the_line_says_only_the_batches() -> void:
	var main: Main = _both_built(0, 0)
	var said: Dictionary[int, String] = {
		0: "30 more batches.",
		30: "27 more batches.",
		290: "1 more batch.",
		299: "1 more batch.",
		300: "",
		310: "",
	}
	for held: int in said:
		var panel: GreatWorkPanel = await _great_panel(main, BEACON, 2, held)
		_says(panel.line, said[held], UiColours.SOFT, "%d firebrick" % held)
	# The Elder Tree's, by the apothecary's 6 a batch.
	var tree: GreatWorkPanel = await _great_panel(main, TREE, 1, 17)
	_says(tree.line, "3 more batches.", UiColours.SOFT, "17 of 30 tonics")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_recipe_short_says_so_as_a_price_does() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for level: int in [0, 1]:
			var what: String = "%s, level %d" % [room, level]
			var panel: WorkshopPanel = await _shop_panel(main, KILN, level, PLENTY)
			var every: String = panel.rows.time_label.text
			assert_eq(_words_in(panel.rows.contents[0]), ["40", "+", "150", ">", "10", every], what)
			main.simulation.party.set_resource(&"embers", 3)
			await _play_still(main)
			assert_eq(
				_words_in(panel.rows.contents[0]), ["40", "+", "3/150", ">", "10", every], what
			)
			main.simulation.party.set_resource(&"clay", 0)
			main.simulation.party.set_resource(&"embers", 150)
			await _play_still(main)
			assert_eq(
				_words_in(panel.rows.contents[0]), ["0/40", "+", "150", ">", "10", every], what
			)
		main.free()


## The words seen in [param row], left to right.
func _words_in(row: Control) -> Array[String]:
	var labels: Array[Label] = []
	_labels(row, labels)
	var words: Array[String] = []
	for label: Label in labels:
		words.append(label.text)
	return words


# --- R4 ------------------------------------------------------------------------


func test_r4_a_workshop_not_yet_built_says_what_its_product_is_for() -> void:
	var said: Dictionary[StringName, String] = {
		KILN: "the Beacon",
		APOTHECARY: "draughts and the Elder Tree",
	}
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for id: StringName in Content.workshop_ids():
			var what: String = "%s, %s" % [room, id]
			var output: StringName = Content.workshop(id).output
			var panel: WorkshopPanel = await _shop_panel(main, id, 0, 7)
			var row: Control = panel.rows.get_node_or_null("For") as Control
			assert_not_null(row, what + ": a row called For")
			if row == null:
				continue
			assert_true(row.is_visible_in_tree(), what + ": it shows")
			var labels: Array[Label] = []
			_labels(row, labels)
			assert_eq(labels.size(), 2, what + ": its name and what it says")
			_says(labels[0], "For", UiColours.FAINT, what)
			assert_eq(labels[1].text, said[id], what)
			# Against the content: each thing that asks for the material, and nothing else.
			for work_id: StringName in Content.great_work_ids():
				var work: GreatWorkDef = Content.great_work(work_id)
				var named: String = UiFormat.lower_first(work.display_name)
				assert_eq(labels[1].text.contains(named), work.material == output, what + named)
			var poured: bool = false
			for draught: StringName in Content.draught_ids():
				poured = poured or Content.draught(draught).material == output
			assert_eq(labels[1].text.contains("draughts"), poured, what + ": draughts")
			# Next under Makes, on its edges, whole in the column.
			var makes: Control = panel.rows.contents[0]
			var at: Rect2 = row.get_global_rect()
			var over: Rect2 = (makes.get_parent() as Control).get_global_rect()
			assert_between(at.position.y - over.end.y, 0.0, 2.0, what + ": right under Makes")
			var edge: float = labels[1].get_global_rect().position.x
			assert_almost_eq(edge, makes.global_position.x, CLOSE, what + ": the shared edge")
			var column := panel.get_node("Columns/Left") as Control
			assert_true(
				column.get_global_rect().grow(CLOSE).encloses(_ink_rect(labels[1])),
				what + ": inside"
			)
			var scroll: ScrollContainer = main.hud.shop.works_scroll
			assert_false(scroll.get_v_scroll_bar().visible, what + ": nothing to scroll")
			# Built, it has none.
			panel = await _shop_panel(main, id, 1, 7)
			assert_false(row.is_visible_in_tree(), what + ": built, no For")
		main.free()
