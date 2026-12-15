extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 218, a hero's window with room: three quarters of the room's width in every room, centred
## at the top of the window area, its trees drawn larger with more air, whole when it is open
## alone, and laid out once for a change of room.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## The content's width in each room.
const WIDTHS: Dictionary[Vector2i, float] = {ROOM_SMALL: 720.0, ROOM_LARGE: 960.0}
## A head's frame and an augment's, and the scale each draws its picture at.
const HEAD_FRAME: Vector2 = Vector2(52, 52)
const AUGMENT_FRAME: Vector2 = Vector2(36, 36)
## UI pixels between the centres of two first augments in each room (spec 220): (180 - 52) / 2 =
## 64 at 960x540, held at 76 at 1280x720.
const APART: Dictionary[Vector2i, float] = {ROOM_SMALL: 64.0, ROOM_LARGE: 76.0}
## The gaps R3 names: under a head's frame to its name, between ranks and above the heads (spec
## 220's), and under the lowest thing on the page.
const NAME_GAP: float = 4.0
const RANK_GAP: float = 28.0
const ABOVE_HEADS: float = 16.0
const FOOT: float = 8.0
## Frames a resting window is watched for.
const QUIET_FRAMES: int = 60

# --- Helpers -------------------------------------------------------------------


## [param hero]'s window in [param main], opened on [param page] and brought up to date.
func _opened(main: Main, hero: Hero, page: HeroWindow.Page) -> HeroWindow:
	main.hud.hero_windows.open(hero.id, page)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	return main.hud.hero_windows.window_of(hero.id)


## [param hero] given every node and some paragon points, so its medallions show.
func _with_medallions(hero: Hero) -> void:
	raise(hero, TalentPoints.last_paying_level(hero.def()) + 3)
	hero.set_talents(AbilityTree.nodes(hero.def()))


## The pieces of the frame no hero window may meet, by name.
func _kept_clear(main: Main) -> Dictionary[String, Rect2]:
	var hud: Hud = main.hud
	var made: Dictionary[String, Rect2] = {
		"place plate": hud.place_panel.get_global_rect(),
		"purse": hud.purse.get_global_rect(),
		"button bar": main.ui.bar.get_global_rect(),
	}
	if hud.ticker.is_visible_in_tree():
		made["ticker"] = hud.ticker.get_global_rect()
	for frame: HeroFrameView in hud.frames:
		made[String(frame.name)] = frame.get_global_rect()
	return made


## Checks [param shown] meets none of the frame's pieces it keeps clear of, ends above the hero
## frames' line and stands in the room.
func _check_clear_of_frame(main: Main, shown: UiWindow, what: String) -> void:
	var rect: Rect2 = shown.get_global_rect()
	var room := Rect2(Vector2.ZERO, Vector2(main.ui.room()))
	assert_true(room.encloses(rect), "%s: in the room" % what)
	assert_lte(rect.end.y, HudFrame.frames_line(main.ui.room()), "%s: above the frames" % what)
	var pieces: Dictionary[String, Rect2] = _kept_clear(main)
	for piece: String in pieces:
		assert_false(
			rect.intersects(pieces[piece]),
			"%s at %s: clear of the %s at %s" % [what, rect, piece, pieces[piece]]
		)


## Checks the parts of [param shown] R1 lays out to [param width]: the header's right edge, the
## tabs' line, Reset and the fourth column.
func _check_width(shown: HeroWindow, width: float, what: String) -> void:
	assert_eq(shown.content_width, width, "%s: the content %d wide" % [what, width])
	var caption: Label = shown.readout.label(&"xp_caption")
	var half: float = HeroReadout.xp_x(width)
	assert_eq(caption.position.x if caption != null else -1.0, half, "%s: XP at the half" % what)
	var level: Label = shown.readout.label(&"level")
	assert_eq(level.position.x + level.size.x, width, "%s: the level at the right edge" % what)
	var reset: UiButton = shown.points.reset_button
	assert_eq(reset.position.x + reset.size.x, width, "%s: Reset at the right edge" % what)
	var columns: Array[Rect2] = shown.abilities.columns()
	assert_eq(columns.size(), 4, "%s: four columns" % what)
	if columns.size() == 4:
		assert_eq(columns[3].end.x, width, "%s: the fourth column ends at the edge" % what)
	assert_gte(shown.content.size.x, width, "%s: the body as wide" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_three_quarters_of_the_room() -> void:
	assert_eq(HeroWindow.width_in(Vector2(960, 540)), 720.0, "720 at 960x540")
	assert_eq(HeroWindow.width_in(Vector2(1280, 720)), 960.0, "960 at 1280x720")
	assert_eq(HeroWindow.width_in(Vector2(1002, 564)), 750.0, "751.5 down to an even 750")
	assert_false(
		(HeroWindow as Script).get_script_constant_map().has("WIDTH"), "HeroWindow.WIDTH is gone"
	)
	for pair: Array in [[ROOM_SMALL, ROOM_LARGE], [ROOM_LARGE, ROOM_SMALL]]:
		var from: Vector2i = pair[0]
		var to: Vector2i = pair[1]
		var main: Main = _main(from)
		var heroes: Array[Hero] = main.simulation.party.heroes
		var closed: HeroWindow = await _opened(main, heroes[1], HeroWindow.Page.TALENTS)
		closed.close()
		var shown: HeroWindow = await _opened(main, heroes[0], HeroWindow.Page.TALENTS)
		_check_width(shown, WIDTHS[from], "%s open" % from)
		_check_width(closed, WIDTHS[from], "%s closed" % from)
		var strokes: Array[Array] = await PaintedStrokes.of(shown.content)
		var line := Rect2(0, HeroWindow.TAB_LINE_Y, WIDTHS[from], 1)
		assert_true([line, UiColours.colour(&"edge")] in strokes, "%s: the tabs' line" % from)
		main.ui.set_room_for_test(to)
		_check_width(shown, WIDTHS[to], "%s to %s, open" % [from, to])
		_check_width(closed, WIDTHS[to], "%s to %s, closed" % [from, to])
		strokes = await PaintedStrokes.of(shown.content)
		line = Rect2(0, HeroWindow.TAB_LINE_Y, WIDTHS[to], 1)
		assert_true([line, UiColours.colour(&"edge")] in strokes, "%s: the tabs' line" % to)
		closed.pages.choose(HeroWindow.Page.HERO)
		main.hud.hero_windows.open(closed.hero_id)
		main.hud.advance(STEP)
		await _frames()
		_check_fits(main, closed, "%s, opened after the change" % to)
		main.free()
	await _check_ask_survives()
	_check_width_without_hero()


## A "Learn ...?" asked on the Talents page is still asked after the room changes.
func _check_ask_survives() -> void:
	var main: Main = _main(ROOM_SMALL)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 4)
	var shown: HeroWindow = await _opened(main, knight, HeroWindow.Page.TALENTS)
	var open: Array[StringName] = AbilityTree.open(knight.def(), knight.talents())
	assert_false(open.is_empty(), "setup: a node to learn")
	shown.abilities.press_node(open[0])
	assert_eq(shown.abilities.asking(), TalentPoints.Ask.LEARN, "setup: asked")
	main.ui.set_room_for_test(ROOM_LARGE)
	main.hud.advance(STEP)
	await _frames()
	assert_eq(shown.content_width, WIDTHS[ROOM_LARGE], "setup: laid out again")
	assert_eq(shown.abilities.asking(), TalentPoints.Ask.LEARN, "still asked after the change")
	assert_eq(shown.points.asked_node, open[0], "the same node asked")
	assert_true(shown.points.ask_label.visible, "the question shows")
	var node: AbilityNode = shown.abilities.node(open[0])
	assert_eq(node.frame_colour(), AbilityNode.HOT, "its ring still gold_hot")
	main.free()


## A window whose hero is missing still takes the width, so the next hero it shows is built at
## it.
func _check_width_without_hero() -> void:
	var simulation := Simulation.new(1)
	var hero: Hero = simulation.party.heroes[0]
	var shown := HeroWindow.new(simulation, hero, 0, null, 720.0)
	shown.hero_id = -1
	shown.set_width(960.0)
	assert_eq(shown.content_width, 960.0, "the width taken with no hero")
	shown.show_hero(hero)
	var columns: Array[Rect2] = shown.abilities.columns()
	assert_eq(columns[3].end.x if columns.size() == 4 else 0.0, 960.0, "built at it")
	shown.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_where_it_stands() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var heroes: Array[Hero] = main.simulation.party.heroes
		assert_eq(heroes.size(), 4, "setup: four heroes")
		var area: Rect2 = main.ui.window_area()
		var first: HeroWindow = await _opened(main, heroes[0], HeroWindow.Page.TALENTS)
		var rect: Rect2 = first.get_global_rect()
		assert_eq(rect.position.y, area.position.y, "%s: its top at the area's top" % room)
		assert_almost_eq(rect.get_center().x, room.x / 2.0, 1.0, "%s: centred" % room)
		_check_clear_of_frame(main, first, "%s, alone" % room)
		var opened: Array[UiWindow] = [first]
		for i: int in range(1, heroes.size()):
			main.hud.hero_windows.open(heroes[i].id)
			opened.append(main.hud.hero_windows.window_of(heroes[i].id))
		main.hud.advance(STEP)
		await _frames()
		_assert_titles_shown(main.ui, opened, "%s, four open" % room)
		var last: Rect2 = opened[-1].get_global_rect()
		assert_lte(last.end.x, room.x, "%s: the last ends inside the room" % room)
		for i: int in opened.size():
			var shown: UiWindow = opened[i]
			_check_clear_of_frame(main, shown, "%s, four open: %s" % [room, shown.window_id])
			if i > 0:
				var step: Vector2 = shown.position - opened[i - 1].position
				assert_eq(step.y, HeroWindows.CASCADE.y, "%s: set down by the cascade" % room)
				assert_gt(step.x, 0.0, "%s: and right" % room)
		# Closing one in the middle of the cascade leaves every other in the room.
		if room == ROOM_LARGE:
			for gone: int in [0, 1]:
				await _close_in_cascade(main, 4, gone)
		# A moved window stays where it was put while another opens and closes.
		_drag(main.ui, first, Vector2(-40, 30))
		main.hud.advance(STEP)
		var put: Vector2 = first.position
		assert_true(first.placed, "%s: setup: the knight's window moved" % room)
		opened[-1].close()
		main.hud.advance(STEP)
		main.hud.hero_windows.open(heroes[3].id)
		main.hud.advance(STEP)
		assert_eq(first.position, put, "%s: a moved window stays" % room)
		# The Camp opened after a hero window keeps off it where there is room for that.
		for id: StringName in main.ui.windows.ids():
			main.ui.windows.close_window(id)
		main.ui.windows.reset_places()
		var hero: HeroWindow = await _opened(main, heroes[0], HeroWindow.Page.TALENTS)
		main.ui.windows.open_window(ShopWindow.ID)
		await _frames()
		var camp: UiWindow = main.ui.windows.window(ShopWindow.ID)
		var title: Rect2 = hero.title_bar.get_global_rect()
		var free: Vector2 = main.ui.first_place(camp, [hero])
		var clear: bool = not Rect2(free, camp.size).intersects(hero.get_rect())
		if clear:
			assert_false(camp.get_rect().intersects(hero.get_rect()), "%s: the Camp clear" % room)
		else:
			assert_false(camp.get_rect().intersects(title), "%s: the title shows" % room)
		main.free()


## Opens the first [param count] heroes' windows of [param main], closes the [param gone]th and
## checks every one still open stands in the room.
func _close_in_cascade(main: Main, count: int, gone: int) -> void:
	for id: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(id)
	main.ui.windows.reset_places()
	var heroes: Array[Hero] = main.simulation.party.heroes
	for i: int in count:
		main.hud.hero_windows.open(heroes[i].id)
	main.hud.advance(STEP)
	main.hud.hero_windows.window_of(heroes[gone].id).close()
	main.hud.advance(STEP)
	await _frames()
	var room := Rect2(Vector2.ZERO, Vector2(main.ui.room()))
	var opened: Array[UiWindow] = []
	for i: int in count:
		var shown: HeroWindow = main.hud.hero_windows.window_of(heroes[i].id)
		if i == gone:
			assert_false(shown.is_open(), "setup: %d closed" % gone)
			continue
		opened.append(shown)
		var what: String = "%s, %d open, %d closed: %s" % [room.size, count, gone, shown.window_id]
		assert_true(room.encloses(shown.get_global_rect()), "%s in the room" % what)
		_check_clear_of_frame(main, shown, what)
	_assert_titles_shown(main.ui, opened, "%s, %d closed" % [room.size, gone])


## Small rooms: three open with no paragon points, one of the first two closed.
func test_r2_a_closed_window_leaves_the_cascade_in_the_room() -> void:
	var main: Main = _main(ROOM_SMALL)
	for gone: int in [0, 1]:
		await _close_in_cascade(main, 3, gone)
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_trees_breathe() -> void:
	for room: Vector2i in ROOMS:
		for medallions: bool in [false, true]:
			var main: Main = _main(room)
			var knight: Hero = main.simulation.party.heroes[0]
			if medallions:
				_with_medallions(knight)
			var shown: HeroWindow = await _opened(main, knight, HeroWindow.Page.TALENTS)
			var what: String = "%s%s" % [room, " with medallions" if medallions else ""]
			await _check_tree(shown, knight, APART[room], what)
			main.free()
	# apart from the column's width: (column - 52) / 2 between 52 and 76 (spec 220), held at each
	# end.
	var simulation := Simulation.new(1)
	var hero: Hero = simulation.party.heroes[0]
	for pair: Array in [[608.0, 52.0], [480.0, 52.0], [1000.0, 76.0], [680.0, 59.0]]:
		var width: float = pair[0]
		var expected: float = pair[1]
		var tab := HeroAbilitiesTab.new(simulation, hero.id, width, null)
		assert_eq(tab.apart, expected, "%d wide: %d apart" % [width, expected])
		var centres: Array[float] = []
		for row: AbilityNode in tab.rows(hero.def().abilities[0]):
			if AbilityTree.augment_of(row.node_id).needs == &"":
				centres.append(row.position.x + row.size.x / 2.0)
		assert_eq(centres.size(), 3, "%d wide: three first augments" % width)
		if centres.size() == 3:
			assert_eq(centres[1] - centres[0], expected, "%d wide: placed so" % width)
		tab.free()


## Checks the measures of [param hero]'s tree in [param shown] as R3 gives them, first augments
## [param apart] apart.
func _check_tree(shown: HeroWindow, hero: Hero, apart: float, what: String) -> void:
	var tab: HeroAbilitiesTab = shown.abilities
	var top_row: Rect2 = shown.points.top_row.get_global_rect()
	var lowest: float = 0.0
	for ability_id: StringName in hero.def().abilities:
		var head: AbilityNode = tab.node(ability_id)
		var says: String = "%s %s" % [what, ability_id]
		var frame: Rect2 = head.get_global_rect()
		assert_eq(frame.size, HEAD_FRAME, "%s: a 52x52 frame" % says)
		assert_eq(head.icon.outline().size(), 4, "%s: square" % says)
		assert_eq(
			head.icon.picture_rect.size, UiIcon.PICTURE_SIZE * 3.0, "%s: at three times" % says
		)
		assert_eq(frame.position.y - top_row.end.y, ABOVE_HEADS, "%s: 12 above the heads" % says)
		var named: Rect2 = head.name_label.get_global_rect()
		assert_eq(named.position.y - frame.end.y, NAME_GAP, "%s: 4 to its name" % says)
		assert_eq(head.name_label.get_theme_font(&"font"), UiText.font(true), "%s: bold" % says)
		var centres: Array[float] = []
		for row: AbilityNode in tab.rows(ability_id):
			var room: Rect2 = row.get_global_rect()
			lowest = maxf(lowest, room.end.y)
			assert_eq(room.size, AUGMENT_FRAME, "%s: a 36x36 frame" % row.node_id)
			assert_eq(row.icon.outline().size(), 8, "%s: cut corners" % row.node_id)
			assert_eq(
				row.icon.picture_rect.size, UiIcon.PICTURE_SIZE * 2.0, "%s: at twice" % row.node_id
			)
			var augment: AugmentDef = AbilityTree.augment_of(row.node_id)
			if augment.needs == &"":
				centres.append(room.get_center().x)
			else:
				var need: Rect2 = (
					tab.node(AbilityTree.node_of(ability_id, augment.needs)).get_global_rect()
				)
				assert_eq(room.position.y - need.end.y, RANK_GAP, "%s: 16 a rank" % row.node_id)
		assert_eq(centres.size(), 3, "%s: three first augments" % says)
		for i: int in range(1, centres.size()):
			assert_eq(centres[i] - centres[i - 1], apart, "%s: %d apart" % [says, apart])
	# A page taller than its window scrolls (spec 220): the 8 pixels are read at its foot.
	if shown.scrolls():
		var was: float = top_row.end.y + ABOVE_HEADS
		shown.scroll.scroll_vertical = int(shown.scroll.get_v_scroll_bar().max_value)
		await _frames()
		lowest -= was - tab.heads()[0].get_global_rect().position.y
	for cell: ParagonCell in shown.points.paragon_cells:
		if cell.is_visible_in_tree():
			lowest = maxf(lowest, cell.get_global_rect().end.y)
	assert_eq(shown.get_global_rect().end.y - lowest, FOOT, "%s: 8 under the lowest" % what)


# --- R4 ------------------------------------------------------------------------


func test_r4_it_fits_both_rooms() -> void:
	var ids: Array[StringName] = tree_class_ids()
	assert_gte(ids.size(), 8, "setup: eight classes")
	for room: Vector2i in ROOMS:
		for medallions: bool in [false, true]:
			for group: Array in [ids.slice(0, 4), ids.slice(4, 8)]:
				var classes: Array[StringName] = []
				classes.assign(group)
				var main: Main = _party_of(classes, room)
				for hero: Hero in main.simulation.party.heroes:
					if medallions:
						_with_medallions(hero)
					var what: String = (
						"%s %s%s" % [room, hero.class_id, " with medallions" if medallions else ""]
					)
					await _check_fits_alone(main, hero, medallions, what)
				main.free()
	# A second window opened shortens both to one height.
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var heroes: Array[Hero] = main.simulation.party.heroes
		_with_medallions(heroes[0])
		var alone: HeroWindow = await _opened(main, heroes[0], HeroWindow.Page.TALENTS)
		var tall: float = alone.size.y
		var second: HeroWindow = await _opened(main, heroes[1], HeroWindow.Page.TALENTS)
		assert_eq(second.size.y, alone.size.y, "%s: two open, one height" % room)
		var room_for: float = main.ui.window_area().size.y - HeroWindows.CASCADE.y
		assert_lte(alone.size.y, room_for, "%s: two open, both clear of the foot" % room)
		if room == ROOM_SMALL:
			assert_lt(alone.size.y, tall, "%s: shortened by a second" % room)
		second.close()
		main.hud.advance(STEP)
		await _frames()
		assert_eq(alone.size.y, tall, "%s: alone again, whole again" % room)
		main.free()


## Checks [param hero]'s Talents page, its window open alone in [param main], fits as R4 says.
func _check_fits_alone(main: Main, hero: Hero, medallions: bool, what: String) -> void:
	var shown: HeroWindow = await _opened(main, hero, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	if medallions:
		assert_true(tab.points.paragon_cells[0].is_visible_in_tree(), "%s: setup" % what)
	# At 960x540 the medallions make the page taller than the window: it scrolls (spec 220), and
	# is read at its foot.
	var scrolling: bool = medallions and main.ui.room() == ROOM_SMALL
	assert_eq(shown.scrolls(), scrolling, "%s: whole, or scrolling" % what)
	assert_eq(shown.scroll.get_v_scroll_bar().visible, scrolling, "%s: a bar or none" % what)
	if scrolling:
		shown.scroll.scroll_vertical = int(shown.scroll.get_v_scroll_bar().max_value)
		await _frames()
	_check_clear_of_frame(main, shown, what)
	var placed: Array[Rect2] = []
	var told: Array[String] = []
	var columns: Array[Rect2] = tab.columns()
	for i: int in hero.def().abilities.size():
		var ability_id: StringName = hero.def().abilities[i]
		var column: Rect2 = _on_layer(tab, columns[i])
		var head: AbilityNode = tab.node(ability_id)
		var ink: Rect2 = _text_rect(head.name_label)
		assert_true(column.encloses(ink), "%s: %s's name in its column" % [what, ability_id])
		placed.append(ink)
		told.append("%s's name" % ability_id)
		var nodes: Array[AbilityNode] = [head]
		nodes.append_array(tab.rows(ability_id))
		for each: AbilityNode in nodes:
			var room: Rect2 = each.get_global_rect()
			assert_true(column.encloses(room), "%s: %s in its column" % [what, each.node_id])
			placed.append(room)
			told.append(String(each.node_id))
	for cell: ParagonCell in tab.points.paragon_cells:
		if cell.is_visible_in_tree():
			placed.append(cell.get_global_rect())
			told.append(String(cell.id))
			assert_true(
				shown.get_global_rect().encloses(cell.get_global_rect()), "%s: inside" % cell.id
			)
	for a: int in placed.size():
		for b: int in range(a + 1, placed.size()):
			assert_false(
				placed[a].intersects(placed[b]), "%s: %s clear of %s" % [what, told[a], told[b]]
			)
	for line: Rect2 in tab.hairlines():
		var hairline: Rect2 = _on_layer(tab, line)
		for a: int in placed.size():
			assert_false(
				hairline.intersects(placed[a]), "%s: %s clear of a hairline" % [what, told[a]]
			)
	shown.close()
	main.hud.advance(STEP)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_other_pieces_follow() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var knight: Hero = main.simulation.party.heroes[0]
		_with_medallions(knight)
		var width: float = WIDTHS[room]
		var shown: HeroWindow = await _opened(main, knight, HeroWindow.Page.TALENTS)
		assert_eq(shown.bars_drawn.size(), 2, "%s: health and experience drawn" % room)
		if shown.bars_drawn.size() == 2:
			var health: Rect2 = shown.bars_drawn[0]
			var xp: Rect2 = shown.bars_drawn[1]
			var half: float = HeroReadout.xp_x(width)
			assert_eq(health.position.x, HeroWindow.TEXT_X, "%s: health from the words" % room)
			assert_eq(health.end.x, half - HeroWindow.GAP, "%s: health to the half" % room)
			assert_eq(xp.position.x, half, "%s: experience from the half" % room)
			assert_eq(xp.end.x, width, "%s: experience to the right edge" % room)
			assert_almost_eq(half, (HeroWindow.TEXT_X + width) / 2.0, HeroWindow.GAP, "halves")
		var reset: UiButton = shown.points.reset_button
		assert_eq(reset.position.x + reset.size.x, width, "%s: Reset at the right" % room)
		var hairlines: Array[Rect2] = shown.abilities.hairlines()
		assert_eq(hairlines.size(), 3, "%s: three hairlines" % room)
		for i: int in hairlines.size():
			assert_eq(hairlines[i].position.x, width * (i + 1) / 4.0, "%s: at a quarter" % room)
		shown.abilities.queue_redraw()
		await _frames()
		var rule: Rect2 = shown.points.rule()
		assert_eq(rule.size, Vector2(width, 1), "%s: the rule over the medallions as wide" % room)
		var edge: Color = UiColours.colour(&"edge")
		assert_true([rule, edge] in shown.abilities.painted, "%s: the rule painted" % room)
		var tab_room: Rect2 = Rect2(0, 0, width, 1000)
		for cell: ParagonCell in shown.points.paragon_cells:
			assert_true(cell.is_visible_in_tree(), "%s: setup: medallions" % room)
			var at: Rect2 = Rect2(cell.position, cell.size)
			assert_true(tab_room.encloses(at), "%s: %s inside the width" % [room, cell.id])
		for page_box: Control in [shown.hero_page]:
			assert_eq(page_box.position.x, 0.0, "%s: %s at the left" % [room, page_box.name])
			assert_eq(page_box.size.x, width, "%s: %s as wide" % [room, page_box.name])
		for page: HeroWindow.Page in [HeroWindow.Page.HERO]:
			shown.pages.choose(page)
			main.hud.advance(STEP)
			await _frames()
			_check_fits(main, shown, "%s page %d" % [room, page])
		main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_one_layout_for_a_change_of_room() -> void:
	var main: Main = _main(ROOM_SMALL)
	var heroes: Array[Hero] = main.simulation.party.heroes
	var shown: HeroWindow = await _opened(main, heroes[0], HeroWindow.Page.TALENTS)
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	var items: Array[CanvasItem] = []
	_items(shown, items)
	var draws: Array[int] = [0]
	var names: Array[String] = []
	var hooks: Array[Callable] = []
	for item: CanvasItem in items:
		var hook: Callable = func() -> void:
			draws[0] += 1
			names.append(String(item.name))
		hooks.append(hook)
		item.draw.connect(hook)
	for i: int in QUIET_FRAMES:
		main.hud.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "nothing drawn at rest: %s" % [names])
	for i: int in items.size():
		items[i].draw.disconnect(hooks[i])
	var before: Array[int] = []
	for hero: Hero in heroes:
		before.append(main.hud.hero_windows.window_of(hero.id).layouts)
	main.ui.set_room_for_test(ROOM_LARGE)
	for i: int in QUIET_FRAMES:
		main.hud.advance(STEP)
		main.ui.advance(STEP)
		await get_tree().process_frame
	for i: int in heroes.size():
		var each: HeroWindow = main.hud.hero_windows.window_of(heroes[i].id)
		assert_eq(each.layouts - before[i], 1, "%s: laid out once" % each.window_id)
	main.ui.set_room_for_test(ROOM_LARGE)
	for i: int in heroes.size():
		var each: HeroWindow = main.hud.hero_windows.window_of(heroes[i].id)
		assert_eq(
			each.layouts - before[i], 1, "%s: the same room again, no layout" % each.window_id
		)
	# Quiet again once laid out: 60 frames draw nothing.
	var after: Array[CanvasItem] = []
	_items(shown, after)
	draws[0] = 0
	names.clear()
	hooks.clear()
	for item: CanvasItem in after:
		var hook: Callable = func() -> void:
			draws[0] += 1
			names.append(String(item.name))
		hooks.append(hook)
		item.draw.connect(hook)
	for i: int in QUIET_FRAMES:
		main.hud.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "nothing drawn at rest after the change: %s" % [names])
	for i: int in after.size():
		after[i].draw.disconnect(hooks[i])
	main.free()
