extends "res://tests/acceptance/talent_tree_test_base.gd"
## Spec 220, talents that scroll: more room between a tree's ranks, a page that scrolls where the
## window is shorter, the paragon medallions a centred band at the page's foot, ten paragon points
## with Shift, and a double click that learns.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## The content's width in each room, and first augments' centres apart in it.
const WIDTHS: Dictionary[Vector2i, float] = {ROOM_SMALL: 720.0, ROOM_LARGE: 960.0}
const APARTS: Dictionary[Vector2i, float] = {ROOM_SMALL: 64.0, ROOM_LARGE: 76.0}
## R1's gaps: above the heads, and between the ranks.
const ABOVE_HEADS: float = 16.0
const RANK_GAP: float = 28.0
## R3's band: lowest node to the rule, the rule to the line, the line to the medallions, between
## cells, and under them to the window's edge.
const TO_RULE: float = 12.0
const TO_LINE: float = 10.0
const TO_CELLS: float = 6.0
const CELL_GAP: float = 16.0
const UNDER: float = 8.0
## Paragon points a Shift puts in at once.
const AT_ONCE: int = 10
## Frames a resting page is watched for.
const QUIET_FRAMES: int = 60

# --- Helpers -------------------------------------------------------------------


## [param hero]'s window in [param main], opened on its Talents page and brought up to date.
func _talents_of(main: Main, hero: Hero) -> HeroWindow:
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	return main.hud.hero_windows.window_of(hero.id)


## [param hero] with every node and [param paragon] paragon points, so its medallions show.
func _all_learned(hero: Hero, paragon: int = 3) -> void:
	raise(hero, AbilityTree.last_paying_level() + paragon)
	hero.set_talents(AbilityTree.nodes(hero.def()))


## A left press and release at [param control]'s middle, as the window sends it: with Shift held
## if [param shift]; with [param double] a double click (a second press marked as one).
func _press_on(main: Main, control: Control, shift: bool = false, twice: bool = false) -> void:
	var at: Vector2 = main.ui.ui_to_world(control.get_global_rect().get_center())
	mouse_move(at)
	for second: bool in [false, true] if twice else [false]:
		for pressed: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			event.double_click = second and pressed
			event.shift_pressed = shift
			event.position = at
			event.global_position = at
			if pressed:
				event.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(event, true)
	main.hud.advance(STEP)


## Turns the wheel down once over [param control].
func _wheel_over(main: Main, control: Control) -> void:
	var at: Vector2 = main.ui.ui_to_world(control.get_global_rect().get_center())
	mouse_move(at)
	mouse_button(at, true, MOUSE_BUTTON_WHEEL_DOWN)
	mouse_button(at, false, MOUSE_BUTTON_WHEEL_DOWN)
	main.hud.advance(STEP)
	await _frames()


## [param rect], in [param tab]'s own pixels, of [param control] on the tab.
static func _in_tab(tab: Control, control: Control) -> Rect2:
	var from: Vector2 = tab.get_global_transform().affine_inverse() * control.global_position
	return Rect2(from, control.size)


## The foot of the lowest node of [param tab], in its pixels.
static func _lowest_node(tab: HeroAbilitiesTab, hero: Hero) -> float:
	var lowest: float = 0.0
	for ability_id: StringName in hero.def().abilities:
		lowest = maxf(lowest, _in_tab(tab, tab.node(ability_id)).end.y)
		for row: AbilityNode in tab.rows(ability_id):
			lowest = maxf(lowest, _in_tab(tab, row).end.y)
	return lowest


## How many times every canvas item on [param node]'s branch draws over [constant QUIET_FRAMES]
## frames of [param main], and their names.
func _quiet_draws(main: Main, node: Node) -> Array[String]:
	var items: Array[CanvasItem] = []
	_items(node, items)
	var names: Array[String] = []
	var hooks: Array[Callable] = []
	for item: CanvasItem in items:
		var hook: Callable = func() -> void: names.append(String(item.name))
		hooks.append(hook)
		item.draw.connect(hook)
	for i: int in QUIET_FRAMES:
		main.hud.advance(STEP)
		await get_tree().process_frame
	for i: int in items.size():
		items[i].draw.disconnect(hooks[i])
	return names


# --- R1 ------------------------------------------------------------------------


func test_r1_more_room() -> void:
	var ids: Array[StringName] = tree_class_ids()
	assert_gte(ids.size(), 8, "setup: eight classes")
	for room: Vector2i in ROOMS:
		for group: Array in [ids.slice(0, 4), ids.slice(4, 8)]:
			var classes: Array[StringName] = []
			classes.assign(group)
			var main: Main = _party_of(classes, room)
			for hero: Hero in main.simulation.party.heroes:
				var shown: HeroWindow = await _talents_of(main, hero)
				_check_room(shown, hero, APARTS[room], "%s %s" % [room, hero.class_id])
				shown.close()
				main.hud.advance(STEP)
			main.free()


## Checks the gaps of [param hero]'s tree in [param shown], [param apart] between first augments,
## and that nothing on it overlaps another or crosses a hairline.
func _check_room(shown: HeroWindow, hero: Hero, apart: float, what: String) -> void:
	var tab: HeroAbilitiesTab = shown.abilities
	assert_eq(tab.apart, apart, "%s: %d apart" % [what, apart])
	var top_row: Rect2 = shown.points.top_row.get_global_rect()
	var placed: Array[Rect2] = []
	var told: Array[String] = []
	var nodes: Array[AbilityNode] = []
	for ability_id: StringName in hero.def().abilities:
		var head: AbilityNode = tab.node(ability_id)
		var frame: Rect2 = head.get_global_rect()
		assert_eq(frame.position.y - top_row.end.y, ABOVE_HEADS, "%s: 16 above the heads" % what)
		placed.append(_text_rect(head.name_label))
		told.append("%s's name" % ability_id)
		nodes.append(head)
		var centres: Array[float] = []
		for row: AbilityNode in tab.rows(ability_id):
			nodes.append(row)
			var room: Rect2 = row.get_global_rect()
			var augment: AugmentDef = AbilityTree.augment_of(row.node_id)
			if augment.needs == &"":
				centres.append(room.get_center().x)
				continue
			var need: AbilityNode = tab.node(AbilityTree.node_of(ability_id, augment.needs))
			assert_eq(
				room.position.y - need.get_global_rect().end.y, RANK_GAP, "%s: 28 a rank" % row.name
			)
		centres.sort()
		for i: int in range(1, centres.size()):
			assert_eq(centres[i] - centres[i - 1], apart, "%s %s: apart" % [what, ability_id])
	for each: AbilityNode in nodes:
		placed.append(each.get_global_rect())
		told.append(String(each.node_id))
	for a: int in placed.size():
		for b: int in range(a + 1, placed.size()):
			assert_false(
				placed[a].intersects(placed[b]), "%s: %s clear of %s" % [what, told[a], told[b]]
			)
	var hairlines: Array[Rect2] = []
	for line: Rect2 in tab.hairlines():
		hairlines.append(_on_layer(tab, line))
	for a: int in placed.size():
		for line: Rect2 in hairlines:
			assert_false(line.intersects(placed[a]), "%s: %s clear of a hairline" % [what, told[a]])
	# A line touches nothing but the two nodes it joins, and crosses no hairline.
	for join: Array in tab.joins():
		var needed: AbilityNode = join[0]
		var dependant: AbilityNode = join[1]
		var ends: Array[String] = [String(needed.node_id), String(dependant.node_id)]
		for part: Rect2 in join[2]:
			var stroke: Rect2 = _on_layer(tab, part)
			for line: Rect2 in hairlines:
				assert_false(line.intersects(stroke), "%s: a line clear of a hairline" % what)
			for a: int in placed.size():
				if told[a] in ends:
					continue
				assert_false(
					stroke.intersects(placed[a]),
					"%s: %s's line clear of %s" % [what, ends, told[a]]
				)


# --- R2 ------------------------------------------------------------------------


func test_r2_it_scrolls() -> void:
	var main: Main = _main(ROOM_SMALL)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, PARAGON_LEVEL)  # medallions, and nodes still to learn
	var shown: HeroWindow = await _talents_of(main, knight)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_true(tab.points.paragon_cells[0].visible, "setup: medallions")
	var rect: Rect2 = shown.get_global_rect()
	assert_lte(rect.end.y, HudFrame.frames_line(main.ui.room()), "above the hero frames")
	assert_false(rect.intersects(main.ui.bar.get_global_rect()), "clear of the button bar")
	assert_true(shown.scrolls(), "960x540 with medallions: it scrolls")
	assert_true(shown.scroll.get_v_scroll_bar().visible, "a scroll bar shows")
	# The wheel over a node moves the trees, not the points row.
	var head: AbilityNode = tab.heads()[0]
	var was_head: Rect2 = head.get_global_rect()
	var was_row: Rect2 = shown.points.top_row.get_global_rect()
	var was_reset: Rect2 = shown.points.reset_button.get_global_rect()
	await _wheel_over(main, head)
	assert_gt(shown.scroll.scroll_vertical, 0, "the wheel scrolled")
	assert_lt(head.get_global_rect().position.y, was_head.position.y, "the trees moved up")
	assert_eq(shown.points.top_row.get_global_rect(), was_row, "the points row stays")
	assert_eq(shown.points.reset_button.get_global_rect(), was_reset, "Reset stays")
	# Learning a node and spending a point leave the scroll where it was.
	var open: Array[StringName] = AbilityTree.open(knight.def(), knight.talents())
	var at: int = shown.scroll.scroll_vertical
	tab.press_node(open[0])
	tab.confirm()
	_frame(main)
	await _frames()
	assert_true(knight.talents().has(open[0]), "setup: learned")
	assert_eq(shown.scroll.scroll_vertical, at, "learning leaves the scroll")
	# At the foot, a question shows in the row, and a point spent leaves the scroll.
	var power: ParagonCell = tab.points.paragon_cells[0]
	await _into_view(main, shown, power.medallion)
	at = shown.scroll.scroll_vertical
	assert_gt(at, 0, "setup: scrolled to the medallions")
	var points: int = knight.paragon.points()
	_click(main, power.medallion)
	_frame(main)
	await _frames()
	assert_eq(knight.paragon.points(), points - 1, "setup: a point spent")
	assert_eq(shown.scroll.scroll_vertical, at, "spending leaves the scroll")
	open = AbilityTree.open(knight.def(), knight.talents())
	tab.press_node(open[0])
	main.hud.advance(STEP)
	assert_true(shown.points.ask_label.is_visible_in_tree(), "the question shows")
	var asked: Rect2 = shown.points.ask_label.get_global_rect()
	assert_true(rect.encloses(asked), "inside the window")
	assert_lte(
		asked.end.y, shown.scroll.get_global_rect().position.y, "in the row, above the trees"
	)
	# A change of tab puts the scroll at the top.
	shown.pages.choose(HeroWindow.Page.HERO)
	shown.pages.choose(HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	assert_eq(shown.scroll.scroll_vertical, 0, "a change of tab: at the top")
	main.free()
	# At 1280x720 with no paragon points, no class scrolls.
	var ids: Array[StringName] = tree_class_ids()
	for group: Array in [ids.slice(0, 4), ids.slice(4, 8)]:
		var classes: Array[StringName] = []
		classes.assign(group)
		var large: Main = _party_of(classes, ROOM_LARGE)
		for hero: Hero in large.simulation.party.heroes:
			_all_learned(hero, 0)
			var each: HeroWindow = await _talents_of(large, hero)
			assert_false(each.points.paragon_cells[0].visible, "%s: setup" % hero.class_id)
			assert_false(each.scrolls(), "%s: whole at 1280x720" % hero.class_id)
			assert_false(each.scroll.get_v_scroll_bar().visible, "%s: no bar" % hero.class_id)
			each.close()
			large.hud.advance(STEP)
		large.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_paragon_centred_at_the_foot() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var knight: Hero = main.simulation.party.heroes[0]
		_all_learned(knight, 7)
		var shown: HeroWindow = await _talents_of(main, knight)
		var tab: HeroAbilitiesTab = shown.abilities
		var points: TalentPoints = tab.points
		var width: float = WIDTHS[room]
		var what: String = "%s" % room
		assert_eq(points.paragon_label.text, "7 paragon points", "%s: the line" % what)
		assert_true(points.paragon_label.is_visible_in_tree(), "%s: shown" % what)
		var line: Rect2 = _in_tab(tab, points.paragon_label)
		assert_almost_eq(line.get_center().x, width / 2.0, 1.0, "%s: the line centred" % what)
		var cells: Array[Rect2] = []
		for cell: ParagonCell in points.paragon_cells:
			assert_true(cell.is_visible_in_tree(), "%s: %s shown" % [what, cell.id])
			cells.append(_in_tab(tab, cell))
		var group: Rect2 = cells[0].merge(cells[-1])
		assert_almost_eq(group.get_center().x, width / 2.0, 1.0, "%s: the cells centred" % what)
		for i: int in range(1, cells.size()):
			assert_eq(cells[i].position.x - cells[i - 1].end.x, CELL_GAP, "%s: 16 between" % what)
			assert_eq(cells[i].position.y, cells[0].position.y, "%s: one row" % what)
		var lowest: float = _lowest_node(tab, knight)
		var rule: Rect2 = points.rule()
		assert_eq(rule, Rect2(0, lowest + TO_RULE, width, 1), "%s: the rule 12 under" % what)
		assert_true([rule, UiColours.colour(&"edge")] in tab.painted, "%s: rule painted" % what)
		assert_eq(line.position.y - rule.end.y, TO_LINE, "%s: 10 to the line" % what)
		assert_eq(group.position.y - line.end.y, TO_CELLS, "%s: 6 to the cells" % what)
		assert_gt(line.position.y, lowest, "%s: the line under every node" % what)
		shown.scroll.scroll_vertical = 100000
		await _frames()
		var under: float = (
			shown.get_global_rect().end.y - points.paragon_cells[0].get_global_rect().end.y
		)
		assert_eq(under, UNDER, "%s: 8 under the cells" % what)
		# No points and no ranks: hidden, and the page as tall as its trees.
		main.free()
		main = _main(room)
		knight = main.simulation.party.heroes[0]
		_all_learned(knight, 0)
		shown = await _talents_of(main, knight)
		tab = shown.abilities
		assert_false(tab.points.paragon_label.visible, "%s: no line with none" % what)
		assert_false(tab.points.paragon_cells[0].visible, "%s: no medallions" % what)
		assert_eq(tab.size.y, tab.base_height(), "%s: the page the trees' height" % what)
		assert_eq(tab.base_height(), _lowest_node(tab, knight), "%s: down to the lowest" % what)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_ten_at_once() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	_all_learned(knight, 25)
	var shown: HeroWindow = await _talents_of(main, knight)
	var points: TalentPoints = shown.points
	assert_eq(knight.paragon.points(), 25, "setup: 25 points")
	var heard: Array[SimEvent] = []
	var hear: Callable = func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.PARAGON_SPENT:
			heard.append(event)
	main.world.sim_event.connect(hear)
	var power: ParagonCell = points.paragon_cells[0]
	await _into_view(main, shown, power.medallion)
	# The tip says it while there is more than one point.
	_point(main, power.medallion)
	assert_true(main.ui.tip.note_label.is_visible_in_tree(), "the tip's line shows")
	assert_eq(main.ui.tip.note_label.text, "Shift: ten at once", "its words")
	assert_eq(_colour(main.ui.tip.note_label), UiColours.colour(&"soft"), "soft")
	_point_away(main)
	_press_on(main, power.medallion, true)
	_frame(main)
	assert_eq(knight.paragon.points(), 15, "Shift+click: ten went in")
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 10, "the rank ten higher")
	assert_eq(heard.size(), 1, "one event")
	assert_gt(power.flash(), 0.0, "the cell flashes")
	# A click not from the mouse after a Shift click reads no Shift: one point.
	assert_false(power.medallion.shift_held, "the Shift forgotten after its click")
	power.medallion.clicked.emit()
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 11, "a plain emit after it: one")
	knight.paragon.set_rank(TrainingDef.Stat.POWER, 10)
	main.hud.advance(STEP)
	# With fewer than ten: all of them, by Shift+2.
	knight.paragon.set_rank(TrainingDef.Stat.QUICKNESS, 11)
	main.hud.advance(STEP)
	assert_eq(knight.paragon.points(), 4, "setup: 4 left")
	heard.clear()
	_press(main, KEY_2, true)
	_frame(main)
	assert_eq(knight.paragon.points(), 0, "Shift+2: all four went in")
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 4, "four higher")
	assert_eq(heard.size(), 1, "one event")
	# A plain click and a plain key: one each.
	raise(knight, AbilityTree.last_paying_level() + 29)
	main.hud.advance(STEP)
	assert_eq(knight.paragon.points(), 4, "setup: 4 more")
	_press_on(main, power.medallion)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 11, "a plain click: one")
	_press(main, KEY_2)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 5, "a plain key: one")
	# With one point the tip has no such line.
	knight.paragon.set_rank(TrainingDef.Stat.QUICKNESS, 12)
	main.hud.advance(STEP)
	assert_eq(knight.paragon.points(), 1, "setup: one left")
	_point(main, power.medallion)
	assert_true(main.ui.tip.visible, "setup: the tip shows")
	assert_false(main.ui.tip.note_label.is_visible_in_tree(), "one point: no line")
	assert_true(main.ui.tip.shown_text().begins_with("Put a paragon point"), "the tip itself")
	main.world.sim_event.disconnect(hear)
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_double_click_learns() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 4)
	var shown: HeroWindow = await _talents_of(main, knight)
	var tab: HeroAbilitiesTab = shown.abilities
	var tip: UiTip = main.ui.tip
	var open: Array[StringName] = AbilityTree.open(knight.def(), knight.talents())
	assert_false(open.is_empty(), "setup: a node to learn")
	var node: AbilityNode = tab.node(open[0])
	assert_eq(tip.card_for(node).note, "Double-click to learn at once", "the card's line")
	_point(main, node)
	assert_true(tip.card_note.is_visible_in_tree(), "it shows")
	assert_eq(_colour(tip.card_note), UiColours.colour(&"soft"), "soft")
	_point_away(main)
	# A single click asks and learns nothing.
	_press_on(main, node)
	_frame(main)
	assert_eq(tab.asking(), TalentPoints.Ask.LEARN, "a click asks")
	assert_false(knight.talents().has(open[0]), "a click learns nothing")
	tab.cancel()
	# A double click learns at once.
	var talents: int = knight.talents().size()
	_press_on(main, node, false, true)
	_frame(main)
	assert_true(knight.talents().has(open[0]), "learned after one step")
	assert_eq(knight.talents().size(), talents + 1, "that node only")
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "no question left")
	assert_false(shown.points.ask_label.is_visible_in_tree(), "none showing")
	node.queue_redraw()
	await _frames()
	assert_ne(node.ring_painted, Color(0, 0, 0, 0), "it flashes as a learned one does")
	assert_eq(tip.card_for(node).note, "", "taken: no line")
	# On a taken node and on a locked one, nothing is sent.
	var locked: AbilityNode = null
	for row: AbilityNode in tab.rows(knight.def().abilities[0]):
		if row.state() == AbilityNode.State.CLOSED:
			locked = row
			break
	assert_not_null(locked, "setup: a locked node")
	assert_eq(tip.card_for(locked).note, "", "locked: no line")
	talents = knight.talents().size()
	for each: AbilityNode in [node, locked]:
		_press_on(main, each, false, true)
		_frame(main)
		assert_eq(knight.talents().size(), talents, "%s: nothing sent" % each.node_id)
		assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "%s: nothing asked" % each.node_id)
	# With no point left, an open node's card has no line either.
	while knight.talent_points() > 0:
		knight.take_talent(AbilityTree.open(knight.def(), knight.talents())[0])
	main.hud.advance(STEP)
	open = AbilityTree.open(knight.def(), knight.talents())
	assert_eq(tip.card_for(tab.node(open[0])).note, "", "no point: no line")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_still_quiet() -> void:
	var main: Main = _main(ROOM_SMALL)
	var knight: Hero = main.simulation.party.heroes[0]
	_all_learned(knight, 6)
	knight.paragon.set_rank(TrainingDef.Stat.POWER, 6)  # ranks, no point: nothing blinks
	var shown: HeroWindow = await _talents_of(main, knight)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_true(shown.scrolls(), "setup: it scrolls")
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	var drawn: Array[String] = await _quiet_draws(main, tab)
	assert_eq(drawn.size(), 0, "at rest: nothing drawn: %s" % [drawn])
	var worded: int = tab.worded
	var layouts: int = shown.layouts
	await _wheel_over(main, tab.heads()[0])
	assert_gt(shown.scroll.scroll_vertical, 0, "setup: scrolled part way")
	assert_lt(shown.scroll.scroll_vertical, shown.scroll.get_v_scroll_bar().max_value, "part way")
	assert_eq(tab.worded, worded, "a scroll words nothing")
	assert_eq(shown.layouts, layouts, "a scroll lays nothing out")
	for i: int in 10:
		main.hud.advance(STEP)
		await get_tree().process_frame
	drawn = await _quiet_draws(main, tab)
	assert_eq(drawn.size(), 0, "scrolled part way: nothing drawn: %s" % [drawn])
	main.free()
