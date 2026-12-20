extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 232, a Looks page: a hero window's third page shows the hero large in what it wears, lists
## the cosmetics that fit it with their prices, tries one on under the pointer, wears and takes off
## with a click, and buys with two.

const KNIGHT: StringName = &"knight"
const VERDIGRIS: StringName = &"knight_verdigris"
## Frames a still page is watched for.
const STILL_FRAMES: int = 120

# --- Helpers -------------------------------------------------------------------


## The knight's window in a fresh game in [param main], opened on Looks with a click on its tab.
func _looks(main: Main) -> HeroWindow:
	var shown: HeroWindow = _open(main, _hero(main, KNIGHT), HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	return shown


## The cosmetics that fit class [param class_id], kind by kind as the page lists them (spec 236
## lists the skins first), each kind in content order.
static func _fitting(class_id: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for kind: CosmeticDef.Kind in HeroLooksPage.SHOWN_KINDS:
		for id: StringName in Content.cosmetic_ids():
			if Content.cosmetic(id).kind == kind and Content.cosmetic(id).fits(class_id):
				found.append(id)
	return found


## The mouse moved onto [param control] (on the UI layer), and the frame that sees it.
func _point_at(main: Main, control: Control) -> void:
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	main.hud.advance(STEP)
	await _frames()


## The mouse moved to the room's top left corner, on no window.
func _point_away(main: Main) -> void:
	mouse_move(main.ui.ui_to_world(Vector2(4, 4)))
	main.hud.advance(STEP)
	await _frames()


## The knight's sprite in the world.
func _world_sprite(main: Main) -> CharacterSprite:
	return main.world.cast.sprites.get(_hero(main, KNIGHT).id, null)


func _is(label: Label, colour: StringName) -> bool:
	return _colour(label) == UiColours.colour(colour)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_third_page() -> void:
	assert_eq(HeroWindow.Page.keys(), ["HERO", "TALENTS", "LOOKS"], "three pages, Looks last")
	assert_eq(
		HeroWindow.TAB_NAMES, ["Hero", "Talents", "Looks"] as Array[String], "named as the spec"
	)
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	_click_frame(main, knight)
	var shown: HeroWindow = _window(main, knight)
	var names: Array[String] = []
	for button: UiButton in shown.tab_buttons:
		names.append(button.text)
	assert_eq(names, ["Hero", "Talents", "Looks"] as Array[String], "three tab buttons")
	_click(main, shown.tab_buttons[HeroWindow.Page.LOOKS])
	assert_eq(shown.pages.chosen(), HeroWindow.Page.LOOKS, "the tab opens Looks")
	assert_true(
		shown.looks_page != null and shown.looks_page.is_visible_in_tree(), "showing the page"
	)
	assert_true(shown.tab_buttons[HeroWindow.Page.LOOKS].lit, "its tab lit")
	assert_false(shown.hero_page.is_visible_in_tree(), "the Hero page hidden")
	# Q and E go round all three.
	_press(main, KEY_E)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "E from Looks: round to Hero")
	_press(main, KEY_Q)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.LOOKS, "Q from Hero: Looks")
	_press(main, KEY_Q)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.TALENTS, "Q again: Talents")
	_press(main, KEY_E)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.LOOKS, "E: Looks")
	# It opens on the page it last showed.
	_click_frame(main, knight)
	assert_false(shown.is_open(), "closed")
	_click_frame(main, knight)
	assert_true(shown.is_open(), "opened again")
	assert_eq(shown.pages.chosen(), HeroWindow.Page.LOOKS, "on Looks, as it was")
	# The tab's tip says what the page is for, then the keys.
	var tip: String = main.ui.tip.text_for(shown.tab_buttons[HeroWindow.Page.LOOKS])
	var said: PackedStringArray = tip.split("\n")
	assert_eq(said.size(), 2, "a sentence, then the keys: %s" % tip)
	assert_true(said[0].ends_with(".") and said[0].count(".") == 1, "one sentence: %s" % said[0])
	assert_true(said[0].to_lower().contains("look"), "it says what the page is for: %s" % said[0])
	assert_eq(said[-1], "%s change tab" % KeyBook.label(&"tabs"), "the keys KeyBook gives")
	# Never marked, with points to spend and skills unseen.
	raise(knight, 30)
	main.hud.advance(STEP)
	assert_true(shown.page_marked(HeroWindow.Page.TALENTS), "setup: Talents is marked")
	assert_false(shown.page_marked(HeroWindow.Page.LOOKS), "Looks never is")
	var looks_tab: Rect2 = shown.tab_buttons[HeroWindow.Page.LOOKS].get_global_rect()
	for tag: UiBadge in [shown.talents_tag, shown.skills_tag]:
		var middle: Vector2 = tag.get_global_rect().get_center()
		assert_false(tag.visible and looks_tab.has_point(middle), "no badge on Looks")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_hero_large() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	_click_frame(main, knight)
	var shown: HeroWindow = _window(main, knight)
	assert_true(
		shown.looks_page == null or shown.looks_page.figure == null,
		"no figure is made before the page is first seen"
	)
	_click(main, shown.tab_buttons[HeroWindow.Page.LOOKS])
	await _frames()
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null:
		return
	var figure: CharacterSprite = page.figure
	assert_not_null(figure, "the hero's figure")
	if figure == null:
		return
	assert_eq(figure.name, "Knight", "the knight's own sheet")
	assert_true(page.is_ancestor_of(figure), "the page's own")
	assert_false(main.world.is_ancestor_of(figure), "not the world's")
	assert_false(figure in main.world.cast.sprites.values(), "the world's cast does not know it")
	assert_eq(figure.scale, Vector2(3, 3), "three UI pixels to a pixel of its sheet")
	assert_true(figure.is_visible_in_tree(), "drawn while the page shows")
	var rig: ShaderMaterial = (figure.get_node("Mirror/Rig") as CanvasItem).material
	var pixel: float = rig.get_shader_parameter(HeroMaterial.PIXEL)
	assert_eq(pixel, 3.0, "its material in its own pixels")
	var cloth: HeroCloth = null
	var sparks: HeroSparks = null
	for child: Node in figure.get_children():
		if child is HeroCloth:
			cloth = child as HeroCloth
		elif child is HeroSparks:
			sparks = child as HeroSparks
	assert_not_null(cloth, "its ribbon")
	assert_not_null(sparks, "its idle extras")
	if cloth != null:
		var cloth_look: ShaderMaterial = cloth.material as ShaderMaterial
		pixel = cloth_look.get_shader_parameter(HeroMaterial.PIXEL)
		assert_eq(pixel, 3.0, "the ribbon's too")
		assert_lt(cloth.get_index(), figure.get_node("Mirror").get_index(), "behind the figure")
		assert_true(cloth.z_as_relative and cloth.z_index == 0, "in the window's layer of drawing")
	if sparks != null:
		var spark_look: ShaderMaterial = sparks.material as ShaderMaterial
		pixel = spark_look.get_shader_parameter(HeroMaterial.PIXEL)
		assert_eq(pixel, 3.0, "the extras' too")
	assert_true(figure.z_as_relative and figure.z_index == 0, "drawn as the window is, not over it")
	assert_true(figure.can_process(), "breathing while seen")
	var head: Sprite2D = sprite_part(figure, &"head")
	var at: Array[Vector2] = []
	for i: int in 8:
		figure.advance(CharacterSprite.BREATH_PERIOD / 8.0)
		at.append(head.global_position + head.offset)
	var moved: bool = false
	for place: Vector2 in at:
		moved = moved or place != at[0]
	assert_true(moved, "it breathes: its head moves over a breath")
	# In what it wears.
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(figure.look.colourway, VERDIGRIS, "dressed in the colourway worn")
	# Costs nothing while not seen.
	_click(main, shown.tab_buttons[HeroWindow.Page.HERO])
	await _frames()
	assert_false(figure.is_visible_in_tree(), "not drawn on another page")
	assert_false(figure.can_process(), "and not moved")
	_click(main, shown.tab_buttons[HeroWindow.Page.LOOKS])
	await _frames()
	assert_true(figure.can_process(), "moved again as the page shows")
	shown.close()
	await _frames()
	assert_false(figure.can_process(), "nor with the window closed")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_cosmetics_that_fit() -> void:
	var main: Main = _main(ROOM_LARGE)
	main.simulation.party.gold = 0
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null:
		return
	var ids: Array[StringName] = []
	for row: HeroLooksPage.Row in page.rows:
		ids.append(row.id)
	assert_eq(ids, _fitting(KNIGHT), "the knight's cosmetics, kind by kind in content order")
	# Spec 233 lists the four hats after them, spec 234 the two effects after those, spec 235
	# the knight's ability skin last and spec 236 its skin first.
	assert_eq(ids.size(), 10, "setup: a skin, two colourways, four hats, two effects, a skin")
	for id: StringName in Content.cosmetic_ids():
		if not Content.cosmetic(id).fits(KNIGHT):
			assert_false(id in ids, "%s does not fit: left out" % id)
	var headings: Array[String] = []
	for heading: Label in page.headings:
		if heading.is_visible_in_tree():
			headings.append(heading.text)
	var kinds: Array[String] = ["Skins", "Colourways", "Hats", "Effects", "Abilities"]
	assert_eq(headings, kinds, "no other kind has any")
	var first: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	var price: int = Content.cosmetic(first.id).price
	assert_gt(first.get_global_rect().position.y, page.headings[1].get_global_rect().position.y)
	assert_eq(first.name_label.text, Content.cosmetic(first.id).display_name, "its name")
	var tone: DeepglowTone = Deepglow.of_colourway(first.id)
	assert_eq(first.swatch, [tone.colour, tone.hot, tone.dim] as Array[Color], "three colours")
	# Its state: the price, dim while the party cannot pay.
	assert_eq(first.state.text, UiFormat.group_thousands(price), "the price")
	assert_true(_is(first.state, UiColours.FAINT), "dim while the party cannot pay")
	main.simulation.party.gold = price
	main.hud.advance(STEP)
	assert_true(_is(first.state, UiColours.GOLD), "gold once it can")
	var tip: String = main.ui.tip.text_for(first)
	assert_true(
		tip.begins_with(Content.cosmetic(first.id).description), "its description: %s" % tip
	)
	assert_true(tip.contains("buy"), "and what a click does: %s" % tip)
	# Owned; then worn.
	main.simulation.wardrobe.restore([first.id] as Array[StringName], {})
	main.hud.advance(STEP)
	assert_eq(first.state.text, "Owned", "owned, not worn")
	assert_true(_is(first.state, UiColours.SOFT), "in soft")
	assert_true(main.ui.tip.text_for(first).contains("wear"), "a click wears it")
	main.simulation.wardrobe.restore([first.id] as Array[StringName], {KNIGHT: [first.id]})
	main.hud.advance(STEP)
	assert_eq(first.state.text, "Worn", "the one worn")
	assert_true(_is(first.state, UiColours.BONE), "in bone")
	assert_true(main.ui.tip.text_for(first).contains("take it off"), "a click takes it off")
	# Another class's window lists that class's alone.
	var mage: Hero = _hero(main, &"mage")
	_open(main, mage, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	var mage_ids: Array[StringName] = []
	for row: HeroLooksPage.Row in _window(main, mage).looks_page.rows:
		mage_ids.append(row.id)
	assert_eq(mage_ids, _fitting(&"mage"), "the mage's own")


# --- R4 ------------------------------------------------------------------------


func test_r4_trying_on() -> void:
	var main: Main = _main(ROOM_LARGE)
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null or page.figure == null or page.rows.is_empty():
		fail_test("no figure or rows")
		return
	var row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	await _point_at(main, row)
	assert_eq(page.figure.look.colourway, VERDIGRIS, "tried on, not owned")
	assert_eq(page.trying.text, "Trying on: Verdigris", "the page says so")
	assert_true(page.trying.is_visible_in_tree(), "under the figure")
	assert_gt(page.trying.get_global_rect().position.y, page.figure.global_position.y - 1.0)
	assert_eq(_world_sprite(main).look.colourway, &"", "the world's knight wears its own")
	assert_false(main.simulation.wardrobe.owns(VERDIGRIS), "nothing bought")
	assert_eq(main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), &"", "nor worn")
	_frame(main)
	assert_eq(main.simulation.wardrobe.owned(), [] as Array[StringName], "nothing asked of it")
	await _point_away(main)
	assert_eq(page.figure.look.colourway, &"", "back in what it wears as the pointer leaves")
	assert_false(
		page.trying.is_visible_in_tree() and not page.trying.text.is_empty(), "nothing said"
	)
	# Over another row, then off: what is worn comes back.
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	main.hud.advance(STEP)
	var other: HeroLooksPage.Row = page.row_of(&"knight_frostforged")
	await _point_at(main, other)
	assert_eq(page.figure.look.colourway, other.id, "the other tried on")
	assert_eq(_world_sprite(main).look.colourway, VERDIGRIS, "the world's knight as it was")
	await _point_away(main)
	assert_eq(page.figure.look.colourway, VERDIGRIS, "the one worn again")


# --- R5 ------------------------------------------------------------------------


func test_r5_wearing_and_taking_off() -> void:
	var main: Main = _main(ROOM_LARGE)
	main.simulation.wardrobe.restore([VERDIGRIS] as Array[StringName], {})
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null or page.row_of(VERDIGRIS) == null:
		fail_test("no row")
		return
	var gold: int = main.simulation.party.gold
	_click(main, page.row_of(VERDIGRIS))
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), VERDIGRIS, "worn")
	assert_eq(main.simulation.party.gold, gold, "for nothing: it was owned")
	assert_eq(_world_sprite(main).look.colourway, VERDIGRIS, "the world's knight wears it")
	assert_eq(page.row_of(VERDIGRIS).state.text, "Worn", "the row says so")
	_click(main, page.row_of(VERDIGRIS))
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), &"", "taken off")
	assert_true(main.simulation.wardrobe.owns(VERDIGRIS), "still owned")
	assert_eq(_world_sprite(main).look.colourway, &"", "the world's knight in its own colours")
	assert_eq(page.row_of(VERDIGRIS).state.text, "Owned", "owned again")


# --- R6 ------------------------------------------------------------------------


func test_r6_buying_takes_two_steps() -> void:
	var main: Main = _main(ROOM_LARGE)
	var price: int = Content.cosmetic(VERDIGRIS).price
	main.simulation.party.gold = price - 120_000
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null or page.row_of(VERDIGRIS) == null:
		fail_test("no row")
		return
	var row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	var asked: String = "Buy for %s?" % UiFormat.group_thousands(price)
	# A row the party cannot pay for says what is missing, and does nothing more.
	_click(main, row)
	assert_eq(row.state.text, "Needs 120,000 more gold", "what is missing")
	assert_true(_is(row.state, UiColours.SOFT), "in soft")
	_click(main, row)
	assert_eq(row.state.text, "Needs 120,000 more gold", "a second click arms nothing")
	_frame(main)
	assert_false(main.simulation.wardrobe.owns(VERDIGRIS), "nothing bought")
	assert_eq(main.simulation.party.gold, price - 120_000, "nothing paid")
	main.simulation.party.gold = price * 6  # the second colourway too
	main.hud.advance(STEP)
	assert_eq(row.state.text, UiFormat.group_thousands(price), "the price, once it can pay")
	# The first click arms it, and buys nothing.
	_click(main, row)
	assert_eq(row.state.text, asked, "armed")
	assert_true(_is(row.state, UiColours.GOLD), "in gold")
	_frame(main)
	main.hud.advance(STEP)
	assert_false(main.simulation.wardrobe.owns(VERDIGRIS), "nothing bought on one click")
	# A turn of the wheel is not a click.
	var middle: Vector2 = main.ui.ui_to_world(shown.class_label.get_global_rect().get_center())
	mouse_button(middle, true, MOUSE_BUTTON_WHEEL_DOWN)
	mouse_button(middle, false, MOUSE_BUTTON_WHEEL_DOWN)
	main.hud.advance(STEP)
	assert_eq(row.state.text, asked, "the wheel leaves it armed")
	# The time runs out: armed until three seconds have passed since the click, then not.
	page.disarm()
	_click(main, row)
	assert_eq(row.state.text, asked, "setup: armed afresh, a frame of the HUD since")
	main.hud.advance(HeroLooksPage.ARM_SECONDS - STEP - 0.05)
	assert_eq(row.state.text, asked, "still armed just before three seconds")
	main.hud.advance(0.1)
	assert_eq(row.state.text, UiFormat.group_thousands(price), "disarmed just after")
	# A click elsewhere.
	_click(main, row)
	assert_eq(row.state.text, asked, "armed again")
	_click_ui(main.ui, shown.class_label.get_global_rect().get_center())
	main.hud.advance(STEP)
	assert_eq(row.state.text, UiFormat.group_thousands(price), "a click elsewhere disarms it")
	# Another row.
	var other: HeroLooksPage.Row = page.row_of(&"knight_frostforged")
	_click(main, row)
	_click(main, other)
	assert_eq(row.state.text, UiFormat.group_thousands(price), "another row disarms it")
	var other_price: int = Content.cosmetic(other.id).price
	assert_eq(other.state.text, "Buy for %s?" % UiFormat.group_thousands(other_price), "it arms")
	# The page closing.
	_click(main, row)
	_press(main, KEY_E)
	_press(main, KEY_Q)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.LOOKS, "setup: back on Looks")
	assert_eq(row.state.text, UiFormat.group_thousands(price), "another page disarms it")
	# The window closing.
	_click(main, row)
	shown.close()
	main.hud.advance(STEP)
	main.hud.hero_windows.open(shown.hero_id)
	main.hud.advance(STEP)
	assert_eq(row.state.text, UiFormat.group_thousands(price), "closing the window disarms it")
	_frame(main)
	assert_false(main.simulation.wardrobe.owns(VERDIGRIS), "nothing bought by any of that")
	# A buy the step refuses (the gold gone before it) leaves the row for sale again.
	_click(main, row)
	_click(main, row)
	main.simulation.party.gold = 0
	_frame(main)
	main.hud.advance(STEP)
	assert_false(main.simulation.wardrobe.owns(VERDIGRIS), "setup: the step bought nothing")
	assert_eq(row.state.text, UiFormat.group_thousands(price), "the price again, once stepped")
	main.simulation.party.gold = price * 6  # the second colourway too
	main.hud.advance(STEP)
	# Two clicks buy it and wear it.
	var before: int = main.simulation.party.gold
	_click(main, row)
	_click(main, row)
	assert_eq(page.armed(), &"", "the buying click disarms")
	assert_eq(row.state.text, asked, "the row stays as asked until the step")
	_click(main, row)
	assert_eq(page.armed(), &"", "a third click before the step arms nothing")
	assert_eq(row.state.text, asked, "nor rewords it")
	_frame(main)
	main.hud.advance(STEP)
	assert_true(main.simulation.wardrobe.owns(VERDIGRIS), "bought")
	assert_eq(main.simulation.party.gold, before - price, "the price paid")
	assert_eq(
		main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), VERDIGRIS, "and worn"
	)
	assert_eq(row.state.text, "Worn", "the row says so")
	assert_true(main.ui.moment.is_bursting(row), "felt as a gain, on the row")
	# A buy this window did not make is not felt here.
	var sold: HeroLooksPage.Row = other
	main.simulation.party.gold = price * 6  # the second colourway too
	main.simulation.wardrobe.buy(sold.id)
	_frame(main)
	main.hud.advance(STEP)
	assert_true(main.simulation.wardrobe.owns(sold.id), "setup: bought elsewhere")
	assert_false(main.ui.moment.is_bursting(sold), "no burst for a buy not asked here")


# --- R7 ------------------------------------------------------------------------


func test_r7_still_when_still() -> void:
	var main: Main = _main(ROOM_LARGE)
	main.simulation.party.gold = 0
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a page")
	if page == null:
		return
	await _point_away(main)
	for i: int in 3:
		_frame(main)
	var worded: int = page.worded
	assert_gt(worded, 0, "setup: worded as it opened")
	for i: int in STILL_FRAMES:
		_frame(main)
	assert_eq(page.worded, worded, "no wording over still frames")
	# A change is worded: the gold crossing a price.
	main.simulation.party.gold = Content.cosmetic(VERDIGRIS).price
	_frame(main)
	assert_gt(page.worded, worded, "the gold crossing a price words it")
	# On another page, or closed, it does nothing.
	_click(main, shown.tab_buttons[HeroWindow.Page.HERO])
	var refreshed: int = page.refreshed
	worded = page.worded
	main.simulation.party.gold = 0
	for i: int in STILL_FRAMES:
		_frame(main)
	assert_eq(page.refreshed, refreshed, "nothing in advance on another page")
	assert_eq(page.worded, worded, "nor worded")
	_click(main, shown.tab_buttons[HeroWindow.Page.LOOKS])
	assert_gt(page.refreshed, refreshed, "setup: refreshed when seen")
	shown.close()
	refreshed = page.refreshed
	for i: int in STILL_FRAMES:
		_frame(main)
	assert_eq(page.refreshed, refreshed, "nothing in advance with the window closed")


# --- How a row stands ----------------------------------------------------------


func test_a_row_says_how_it_stands_and_what_a_click_does() -> void:
	var main: Main = _main(ROOM_LARGE)
	var price: int = Content.cosmetic(VERDIGRIS).price
	main.simulation.party.gold = price - 120_000
	var shown: HeroWindow = _looks(main)
	var page: HeroLooksPage = shown.looks_page
	if page == null or page.row_of(VERDIGRIS) == null:
		fail_test("no row")
		return
	var row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	var state: HeroLooksWords.State = HeroLooksWords.State.PRICE
	assert_eq(page.hint.text, "Point at a look to try it on", "nothing pointed at: how to begin")
	assert_true(page.hint.is_visible_in_tree(), "and it shows")
	# Out of reach: a price on a plate the party cannot pay, and under the figure what is missing.
	assert_eq(row.standing, state, "a price")
	assert_false(row.can_pay, "out of reach")
	page.try_on(VERDIGRIS)
	assert_eq(page.hint.text, "Needs 120,000 more gold", "what is missing")
	assert_gt(page.hint.position.y, page.trying.position.y, "under the name tried on")
	# In reach: the plate offers it, and the words say what a click does.
	main.simulation.party.gold = price
	main.hud.advance(STEP)
	assert_true(row.can_pay, "in reach")
	var buy: String = "Click to buy it for %s gold" % UiFormat.group_thousands(price)
	assert_eq(page.hint.text, buy, "a click buys it")
	page.press(VERDIGRIS)
	assert_eq(row.standing, HeroLooksWords.State.ARMED, "asking for the second click")
	assert_eq(page.hint.text, "Click again to buy and wear it", "and saying so")
	assert_true(_is(page.hint, UiColours.GOLD), "in gold")
	page.disarm()
	# Owned, then worn: the worn row marked, and a click's words follow.
	main.simulation.wardrobe.restore([VERDIGRIS] as Array[StringName], {})
	main.hud.advance(STEP)
	assert_eq(row.standing, HeroLooksWords.State.OWNED, "owned")
	assert_eq(page.hint.text, "Click to wear it", "a click wears it")
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(row.standing, HeroLooksWords.State.WORN, "worn")
	assert_eq(page.hint.text, "Click to take it off", "a click takes it off")
	assert_eq(row.tint, ClassTint.of(_hero(main, KNIGHT)), "marked in the class's colour")
	# Every row's words end on one line, plate or none.
	var ends: Dictionary[float, bool] = {}
	for each: HeroLooksPage.Row in page.rows:
		ends[each.state.position.x + each.state.size.x] = true
	assert_eq(ends.size(), 1, "the states in one column: %s" % [ends.keys()])
	page.try_on(&"")
	assert_eq(page.hint.text, "Point at a look to try it on", "pointing away: back to the start")
