extends "res://tests/support/main_fixture.gd"
## Spec 211, the hero's window: one calm header row, health and experience as on the frame, the
## tabs the only row under it, points to spend at the font's one size, trees with room and no
## boxes, a buy felt, the Stats and Skills pages in the same voice, and nothing drawn at rest.

## How much of the portrait box's border is the class's colour, over edge.
const BOX_SHARE: float = 0.45
## UI pixels clear under the tallest column's last row, to the window's edge.
const FOOT: float = 8.0
## The words of the key hint the header used to carry.
const HINT_WORDS: Array[String] = ["Q E tabs", "Tab next hero", "Shift+Tab close"]
## Frames a resting window is watched for.
const QUIET_FRAMES: int = 60


## The knight's window of [param main], opened on [param page] and brought up to date.
func _knight_window(main: Main, page: HeroWindow.Page) -> HeroWindow:
	var knight: Hero = main.simulation.party.heroes[0]
	main.hud.hero_windows.open(knight.id, page)
	main.hud.advance(STEP)
	return main.hud.hero_windows.window_of(knight.id)


## The label under [param root] that shows exactly [param text], or null.
func _label_saying(root: Node, text: String) -> Label:
	var found: Array[Label] = []
	_labels(root, found)
	for label: Label in found:
		if label.text == text:
			return label
	return null


## What [param page] (a Talents or Skills tab) painted itself when next drawn, each stroke as
## [rect, colour].
func _page_strokes(page: Control) -> Array[Array]:
	page.queue_redraw()
	await _frames()
	var strokes: Array[Array] = []
	var got: Array = page.get(&"painted")
	strokes.assign(got)
	return strokes


## Every canvas item on [param node]'s branch, itself included.
func _items(node: Node, into: Array[CanvasItem]) -> void:
	if node is CanvasItem:
		into.append(node as CanvasItem)
	for child: Node in node.get_children():
		_items(child, into)


## A party of the classes [param ids] (up to four), played in a main laid out for [param room].
func _party_of(ids: Array[StringName], room: Vector2i) -> Main:
	var simulation := Simulation.new(1)
	for i: int in mini(ids.size(), 4):
		stand_in(simulation.party, ids[i], i)
	return _main_of(simulation, room)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_header_is_one_block() -> void:
	var main: Main = _main(ROOM_LARGE)
	var heroes: Array[Hero] = main.simulation.party.heroes
	var knight: Hero = heroes[0]
	raise(knight, 3)
	assert_gt(HeroWindow.unspent(knight), 0, "setup: a point to spend")
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.HERO)
	var tint: StringName = ClassTint.of(knight)
	var named: String = knight.def().display_name
	assert_eq(shown.title_label.text, named, "the title bar carries the class's name")
	assert_eq(shown.title_label.get_theme_font(&"font"), UiText.font(true), "in bold")
	assert_eq(_colour(shown.title_label), UiColours.colour(tint), "the class's colour in front")
	main.hud.hero_windows.open(heroes[1].id)
	main.hud.advance(STEP)
	assert_eq(_colour(shown.title_label), UiColours.colour(&"soft"), "soft behind")
	main.hud.hero_windows.open(knight.id)
	main.hud.advance(STEP)
	assert_eq(_colour(shown.title_label), UiColours.colour(tint), "in front again: its colour")
	var labels: Array[Label] = []
	_labels(shown.content, labels)
	for label: Label in labels:
		assert_ne(label.text, named, "no second label holds the name")
	# The portrait in a 28x28 box as on the frame.
	assert_eq(HeroWindow.PORTRAIT_BOX.size, Vector2(28, 28), "a 28x28 box")
	assert_eq(shown.portrait.size, Vector2(16, 16), "the portrait at its own size")
	assert_eq(
		shown.portrait.position, HeroWindow.PORTRAIT_BOX.position + Vector2(6, 6), "in its middle"
	)
	var edge: Color = UiColours.over(tint, BOX_SHARE, UiColours.EDGE)
	assert_eq(shown.readout.portrait_edge(), edge, "the border the class's at 45% over edge")
	# The role and what the hero does on one line right of it, the level at the right.
	var role: Label = shown.readout.label(&"role")
	var doing: Label = shown.readout.label(&"activity")
	var level: Label = shown.readout.label(&"level")
	assert_not_null(role, "a role")
	assert_not_null(doing, "what it does")
	assert_not_null(level, "a level")
	if role == null or doing == null or level == null:
		return
	assert_gte(role.position.x, HeroWindow.PORTRAIT_BOX.end.x, "right of the box")
	assert_eq(doing.position.y, role.position.y, "on the role's line")
	assert_gt(doing.position.x, role.position.x + WindowText.ink(role), "after the role")
	assert_eq(_colour(role), UiColours.colour(&"soft"), "the role soft")
	assert_eq(_colour(doing), UiColours.colour(&"bone"), "what it does bone")
	assert_eq(doing.get_theme_font(&"font"), UiText.font(), "plain")
	assert_eq(level.text, "Level 3", "the level")
	assert_eq(level.position.y, role.position.y, "on the same line")
	assert_eq(level.position.x + level.size.x, shown.content_width, "at the right")
	assert_eq(level.get_theme_font(&"font"), UiText.font(), "plain")
	assert_eq(_colour(level), UiColours.colour(&"bone"), "bone, never gold")


# --- R2 ------------------------------------------------------------------------


func test_r2_health_and_experience_match_the_frame() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 3)
	knight.gain_xp((Hero.xp_for_level(4) - Hero.xp_for_level(3)) / 2)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.HERO)
	var tint: StringName = ClassTint.of(knight)
	await _frames()
	assert_eq(shown.bars_drawn.size(), 2, "health and experience drawn")
	if shown.bars_drawn.size() != 2:
		return
	var health: Rect2 = shown.bars_drawn[0]
	var xp: Rect2 = shown.bars_drawn[1]
	assert_eq(health.size.y, 6.0, "a 6-pixel health line")
	assert_eq(xp.size.y, 2.0, "a 2-pixel experience line")
	assert_eq(shown.bar_colours[0], UiColours.colour(tint), "health in the class's colour")
	assert_eq(shown.bar_colours[1], UiColours.colour(&"soft"), "experience soft")
	assert_eq(health.position.y, xp.position.y, "the two share the row")
	assert_lt(health.end.x, xp.position.x, "health the left half")
	var half: float = (HeroWindow.TEXT_X + shown.content_width) / 2.0
	assert_lte(health.end.x, half, "no further than half the row")
	assert_eq(xp.end.x, shown.content_width, "experience to the right edge")
	var strokes: Array[Array] = await PaintedStrokes.of(shown.content)
	assert_true([health, UiColours.colour(&"mid")] in strokes, "the health line on mid")
	assert_true([xp, UiColours.colour(&"mid")] in strokes, "the experience line on mid")
	# The numbers over the lines: health's now bone, the rest faint; experience soft.
	var most: int = knight.max_health()
	assert_eq(shown.readout.line(&"health"), "%d / %d" % [most, most], "the health in numbers")
	var now: Label = shown.readout.label(&"health")
	var rest: Label = shown.readout.label(&"most")
	assert_not_null(rest, "the rest of the number apart")
	if now == null or rest == null:
		return
	assert_eq(_colour(now), UiColours.colour(&"bone"), "now in bone")
	assert_eq(_colour(rest), UiColours.colour(&"faint"), "the rest in faint")
	assert_lte(now.position.y + UiText.LINE_HEIGHT, health.position.y, "over the line")
	var caption: Label = _label_saying(shown.content, "Health")
	assert_not_null(caption, "its label")
	var floor_xp: int = Hero.xp_for_level(3)
	var next_xp: int = Hero.xp_for_level(4)
	var words: String = "%d / %d to level 4" % [knight.xp - floor_xp, next_xp - floor_xp]
	assert_eq(shown.readout.line(&"xp"), words, "the experience in words")
	assert_eq(_colour(shown.readout.label(&"xp")), UiColours.colour(&"soft"), "in soft")
	var xp_caption: Label = _label_saying(shown.content, "XP")
	assert_not_null(xp_caption, "XP before it")
	if xp_caption != null:
		assert_eq(_colour(xp_caption), UiColours.colour(&"soft"), "XP soft")
	# A fall trails; a rise of a tenth glints.
	knight.health = most / 2
	for i: int in 20:
		shown.advance(STEP)
	assert_almost_eq(shown.readout.bar_fraction(&"health"), 0.5, 0.02, "the line eased down")
	assert_gt(shown.readout.trail(), 0.9, "the health lost trails behind it")
	strokes = await PaintedStrokes.of(shown.content)
	var trailed: bool = false
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		if (
			stroke[1] == UiColours.colour(StringName("%s_dim" % tint))
			and rect.position.y == health.position.y
		):
			trailed = true
	assert_true(trailed, "painted in the class's dim")
	for i: int in 40:
		shown.advance(STEP)
	assert_almost_eq(shown.readout.trail(), 0.5, 0.02, "then eases away")
	assert_lt(shown.readout.glint_place(), 0.0, "no glint on a fall")
	knight.health = most / 2 + ceili(most * 0.1)
	shown.advance(STEP)
	assert_gte(shown.readout.glint_place(), 0.0, "a rise of a tenth glints")
	for i: int in 30:
		shown.advance(STEP)
	assert_lt(shown.readout.glint_place(), 0.0, "once")
	# The numbers grouped by thousands, as the frame's are.
	raise(knight, 60)
	knight.health = knight.max_health()
	shown.advance(STEP)
	var grouped: String = UiFormat.group_thousands(knight.max_health())
	assert_true(grouped.contains(","), "setup: a health of thousands")
	assert_eq(shown.readout.line(&"health"), "%s / %s" % [grouped, grouped], "grouped")


func test_an_empty_experience_line_reads_as_a_line() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 3)
	knight.xp = Hero.xp_for_level(knight.level)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.HERO)
	await _frames()
	assert_eq(
		shown.readout.line(&"xp"),
		"0 / %d to level 4" % (Hero.xp_for_level(4) - Hero.xp_for_level(3)),
		"each number said once"
	)
	if shown.bars_drawn.size() != 2:
		fail_test("no experience line")
		return
	var xp: Rect2 = shown.bars_drawn[1]
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var strokes: Array[Array] = await PaintedStrokes.of(shown.content)
	assert_true([xp, edge] in strokes, "nothing earned: the whole line in edge")
	knight.xp += (Hero.xp_for_level(4) - Hero.xp_for_level(3)) / 2
	for i: int in 60:
		shown.advance(STEP)
	strokes = await PaintedStrokes.of(shown.content)
	var earned: float = roundf(xp.size.x * shown.readout.bar_fraction(&"xp"))
	var rest := Rect2(xp.position.x + earned, xp.position.y, xp.size.x - earned, xp.size.y)
	assert_true([rest, edge] in strokes, "half earned: the rest of the line in edge")


# --- R3 ------------------------------------------------------------------------


func test_r3_no_hint_line() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 3)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.HERO)
	var labels: Array[Label] = []
	_labels(shown, labels)
	for label: Label in labels:
		for words: String in HINT_WORDS:
			assert_false(label.text.contains(words), "no label says '%s'" % words)
	assert_false(
		(HeroWindow as Script).get_script_constant_map().has("KEYS_HINT"), "no keys hint kept"
	)
	var tabs: String = "%s change tab" % KeyBook.label(&"tabs")
	for tab: UiButton in shown.tab_buttons:
		var tip: String = main.ui.tip.text_for(tab)
		assert_true(tip.contains(tabs), "%s's tooltip names the keys: %s" % [tab.text, tip])
	var close: String = main.ui.tip.text_for(shown.close_button)
	var next: String = "%s next hero" % KeyBook.label(&"next_hero")
	assert_true(close.contains(next), "the close button's tooltip adds the next hero: %s" % close)
	var tag: Variant = shown.talents_tag
	assert_true(tag is UiBadge, "the Talents tab's count is a badge")
	var badge: UiBadge = tag as UiBadge
	if badge == null:
		return
	assert_true(badge.is_visible_in_tree(), "showing the points to spend")
	assert_eq(badge.count, HeroWindow.unspent(knight), "counting them")
	assert_eq(badge.tag_colour(), UiColours.colour(&"gold"), "in gold")


# --- R4 ------------------------------------------------------------------------


func test_r4_points_at_the_normal_size() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 3)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.TALENTS)
	var points: TalentPoints = shown.points
	var line: Label = points.points_label
	assert_false(
		(TalentPoints as Script).get_script_constant_map().has("POINTS_SCALE"), "no scale kept"
	)
	assert_eq(line.text, "2 points to spend", "the points to spend")
	assert_eq(line.get_theme_font_size(&"font_size"), UiText.SIZE, "at the font's one size")
	assert_eq(line.get_theme_font(&"font"), UiText.font(true), "bold")
	assert_eq(_colour(line), UiColours.colour(&"gold"), "gold with points")
	assert_eq(TalentPoints.ROW_HEIGHT, float(UiTheme.BUTTON_HEIGHT), "a button's height")
	assert_eq(points.top_row.size.y, float(UiTheme.BUTTON_HEIGHT), "the row a button tall")
	assert_false(points.reset_button.lit, "Reset not lit")
	assert_false(points.reset_button.offers, "nor offered: a reset is no gain")
	assert_eq(
		points.reset_button.position.x + points.reset_button.size.x,
		shown.content_width,
		"Reset at the right"
	)
	_spend_talents(knight)
	main.hud.advance(STEP)
	for i: int in 30:
		shown.advance(STEP)
	assert_eq(knight.talent_points(), 0, "setup: every point spent")
	assert_eq(_colour(line), UiColours.colour(&"soft"), "soft without")
	assert_eq(line.get_theme_font_size(&"font_size"), UiText.SIZE, "the same size")
	assert_false(points.reset_button.lit or points.reset_button.offers, "Reset still plain")


# --- R5 ------------------------------------------------------------------------


func test_r5_trees_have_room() -> void:
	var ids: Array[StringName] = tree_class_ids()
	assert_gte(ids.size(), 8, "setup: eight classes with trees")
	var groups: Array[Array] = [ids.slice(0, 4), ids.slice(4, 8)]
	for group: Array in groups:
		var classes: Array[StringName] = []
		classes.assign(group)
		var main: Main = _party_of(classes, ROOM_LARGE)
		var least: float = INF
		for hero: Hero in main.simulation.party.heroes:
			main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)
			main.hud.advance(STEP)
			await _frames()
			var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
			var what: String = String(hero.class_id)
			assert_false(shown.scrolls(), "%s: the tree whole" % what)
			assert_false(shown.scroll.get_v_scroll_bar().visible, "%s: no scroll bar" % what)
			var lowest: float = 0.0
			for ability_id: StringName in hero.def().abilities:
				for row: AbilityNode in shown.abilities.rows(ability_id):
					lowest = maxf(lowest, row.get_global_rect().end.y)
			var under: float = shown.get_global_rect().end.y - lowest
			assert_gte(under, FOOT, "%s: 8 pixels under the last row" % what)
			least = minf(least, under)
			await _check_tree(shown, hero, what)
			main.hud.hero_windows.window_of(hero.id).close()
		assert_eq(least, FOOT, "%s: the tallest tree ends 8 pixels from the edge" % [group])
	_check_row_colours()
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		await _check_medallions(room)


## A knight with paragon medallions under its tree, in [param room]: they are counted in the
## window's height, 8 pixels under them; in 1280x720 nothing scrolls, and where the tab must
## scroll, scrolled to its foot the 8 pixels are there.
func _check_medallions(room: Vector2i) -> void:
	var main: Main = _main(room)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, TalentPoints.last_paying_level(knight.def()) + 3)
	knight.set_talents(AbilityTree.nodes(knight.def()))
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.TALENTS)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	var what: String = "%dx%d" % [room.x, room.y]
	var cells: Array[ParagonCell] = shown.abilities.paragon_cells
	assert_true(cells[0].is_visible_in_tree(), "%s: setup: the medallions show" % what)
	if room == ROOM_LARGE:
		assert_false(shown.scrolls(), "%s: the tree and its medallions whole" % what)
		assert_false(shown.scroll.get_v_scroll_bar().visible, "%s: no scroll bar" % what)
	elif shown.scrolls():
		shown.scroll.scroll_vertical = int(shown.scroll.get_v_scroll_bar().max_value)
		await _frames()
	var lowest: float = 0.0
	for cell: ParagonCell in cells:
		lowest = maxf(lowest, cell.get_global_rect().end.y)
	var under: float = shown.get_global_rect().end.y - lowest
	assert_eq(under, FOOT, "%s: 8 pixels under the medallions" % what)


## [param shown]'s tree for [param hero]: no plate round a column, an edge hairline between two,
## heads and rows sized as the spec says.
func _check_tree(shown: HeroWindow, hero: Hero, what: String) -> void:
	var tab: HeroAbilitiesTab = shown.abilities
	var strokes: Array[Array] = await _page_strokes(tab)
	var hairlines: int = 0
	for stroke: Array in strokes:
		var rect: Rect2 = stroke[0]
		assert_true(
			rect.size.x == 1.0 or rect.size.y == 1.0, "%s: only hairlines: %s" % [what, rect]
		)
		var colour: Color = stroke[1]
		var lit: Color = UiColours.colour(ClassTint.of(hero))
		assert_true(colour in [UiColours.colour(&"edge"), lit], "%s: in edge or lit" % what)
		if rect.size.x == 1.0 and rect.size.y > 100.0:
			hairlines += 1
	assert_eq(hairlines, 3, "%s: a hairline between each two columns" % what)
	assert_eq(tab.hairlines().size(), 3, "%s: three hairlines told" % what)
	var tint: StringName = ClassTint.of(hero)
	for head: AbilityNode in tab.heads():
		assert_eq(head.mark_rect().size, Vector2(52, 52), "%s: the icon in a 52x52 frame" % what)
		assert_eq(head.name_label.get_theme_font(&"font"), UiText.font(true), "%s: bold" % what)
		var named: StringName = tint if head == tab.heads()[0] else &"soft"
		assert_eq(_colour(head.name_label), UiColours.colour(named), "%s: its colour" % what)
		for row: AbilityNode in tab.rows(head.node_id):
			assert_eq(row.size.y, 36.0, "%s: a node's height" % what)


## A buyable, a known and a locked row of a knight's tree, in their colours.
func _check_row_colours() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 3)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	var first: Array[AbilityNode] = tab.rows(knight.def().abilities[0])
	var taken: AbilityNode = first[0]
	tab.press_node(taken.node_id)
	tab.confirm()
	main.simulation.step()  # a talent is taken at the next step
	for i: int in 30:
		shown.advance(STEP)
	var buyable: AbilityNode = null
	for row: AbilityNode in first:
		if row.state() == AbilityNode.State.OPEN:
			buyable = row
	var locked: AbilityNode = tab.rows(knight.def().abilities[1])[0]
	assert_not_null(buyable, "setup: a row to buy")
	if buyable == null:
		return
	var tint: StringName = ClassTint.of(knight)
	to_blink_whole()
	shown.advance(STEP)
	assert_eq(buyable.frame_colour(), UiColours.GOLD, "a buyable node framed in gold")
	to_blink_dim()
	shown.advance(STEP)
	assert_eq(buyable.frame_colour(), UiIcon.READY_DIM, "that blinks")
	assert_eq(taken.state(), AbilityNode.State.TAKEN, "setup: a known node")
	assert_eq(taken.frame_colour(), tint, "a known node framed in the class's colour")
	assert_false(taken.has_lock(), "no lock")
	assert_eq(locked.state(), AbilityNode.State.CLOSED, "setup: a locked node")
	assert_true(locked.has_lock(), "a locked node padlocked")
	assert_ne(locked.frame_colour(), UiColours.GOLD, "not gold")
	for join: Array in tab.joins():
		for part: Rect2 in join[2]:
			assert_true(part.size.x == 1.0 or part.size.y == 1.0, "an elbow a hairline")


# --- R6 ------------------------------------------------------------------------


func test_r6_buying_is_felt() -> void:
	assert_eq(AbilityNode.BOUGHT_SECONDS, 0.4, "a buy is felt over 0.4 s")
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 4)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_eq(knight.talent_points(), 3, "setup: three points")
	var row: AbilityNode = tab.rows(knight.def().abilities[0])[0]
	var other: AbilityNode = tab.rows(knight.def().abilities[0])[1]
	_buy(main, tab, row.node_id)
	shown.advance(0.0)
	assert_eq(row.state(), AbilityNode.State.TAKEN, "bought")
	var hot: Color = UiColours.colour(&"gold_hot")
	var rest: Color = UiColours.colour(ClassTint.of(knight))
	await _frames()
	assert_eq(row.ring_painted, hot, "its frame flashes gold_hot")
	assert_eq(shown.points.shown_points(), 3.0, "the points line starts from three")
	var worded: int = shown.points.points_worded
	for i: int in 10:
		shown.advance(0.02)
	await _frames()
	var half: Color = rest.lerp(hot, 0.5)
	var name_now: Color = row.ring_painted
	var apart: float = Vector3(name_now.r, name_now.g, name_now.b).distance_to(
		Vector3(half.r, half.g, half.b)
	)
	assert_lt(apart, 0.02, "half way: half gold_hot, half its rest (%s)" % name_now)
	var middle: float = shown.points.shown_points()
	assert_true(middle > 2.0 and middle < 3.0, "the points roll through %s" % middle)
	shown.advance(0.2)
	await _frames()
	assert_eq(row.ring_painted.a, 0.0, "after 0.4 s no flash")
	assert_eq(UiColours.colour(row.frame_colour()), rest, "at its resting colour")
	assert_eq(shown.points.shown_points(), 2.0, "the points at their new number")
	assert_eq(shown.points.points_label.text, "2 points to spend", "and said")
	assert_eq(shown.points.points_worded - worded, 1, "worded once, as the whole number changed")
	assert_eq(other.ring_painted.a, 0.0, "no other node flashes")
	# A node taken by no click of the tab (auto-buy, a catch-up): shown at once.
	main.simulation.training.take_talent(knight.id, other.node_id)
	main.simulation.step()
	shown.advance(0.0)
	await _frames()
	assert_eq(other.state(), AbilityNode.State.TAKEN, "setup: taken by a command")
	assert_eq(other.ring_painted.a, 0.0, "no flash for a buy the tab did not ask")
	assert_eq(UiColours.colour(other.frame_colour()), rest, "at rest at once")
	assert_eq(shown.points.shown_points(), 1.0, "the points at once")
	# A buy the tab asked, and the tab hidden mid-flash: both at rest when it shows again.
	var third: AbilityNode = tab.rows(knight.def().abilities[0])[2]
	_buy(main, tab, third.node_id)
	shown.advance(0.1)
	assert_eq(third.state(), AbilityNode.State.TAKEN, "setup: bought")
	shown.pages.choose(HeroWindow.Page.HERO)
	shown.advance(0.0)
	shown.pages.choose(HeroWindow.Page.TALENTS)
	shown.advance(0.0)
	await _frames()
	assert_eq(third.ring_painted.a, 0.0, "hidden mid-flash: at rest")
	assert_eq(UiColours.colour(third.frame_colour()), rest, "its resting colour")
	assert_eq(shown.points.shown_points(), 0.0, "the points at their number")


## Buys node [param id] through the tab's own question, and steps the simulation that takes it.
func _buy(main: Main, tab: HeroAbilitiesTab, id: StringName) -> void:
	tab.press_node(id)
	tab.confirm()
	main.simulation.step()  # a talent is taken at the next step


# --- R7 ------------------------------------------------------------------------


func test_r7_stats_and_skills_match() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 30)
	var shown: HeroWindow = _knight_window(main, HeroWindow.Page.HERO)
	var stats: HeroStatsTab = shown.stats
	var last_y: float = -1.0
	for key: StringName in HeroStatsTab.KEYS:
		var named: Label = stats.name_labels[key]
		if not named.visible:
			continue
		var value: Label = stats.value_labels[key]
		assert_eq(_colour(named), UiColours.colour(&"soft"), "%s: its label soft" % key)
		assert_eq(_colour(value), UiColours.colour(&"bone"), "%s: its value bone" % key)
		assert_eq(value.get_theme_font(&"font"), UiText.font(), "%s: plain" % key)
		if last_y >= 0.0:
			assert_eq(named.position.y - last_y, UiText.LINE_HEIGHT + 4.0, "%s: apart" % key)
		last_y = named.position.y
	for child: Node in stats.get_children():
		assert_true(child is Label, "the Stats page holds words, no boxes: %s" % child.name)
	var rogue: Hero = main.simulation.party.heroes[1]
	raise(rogue, 30)
	main.hud.hero_windows.open(rogue.id, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	shown = main.hud.hero_windows.window_of(rogue.id)
	var skills: HeroSkillsTab = shown.skills
	assert_gt(skills.cards.size(), 1, "setup: skills")
	for card: HeroSkillsTab.Card in skills.cards:
		var what: String = String(card.skill.id)
		assert_true(card.learned, "setup: %s learned" % what)
		assert_eq(card.slot.size, Vector2(28, 28), "%s: its icon in a 28x28 box" % what)
		assert_eq(card.name_label.get_theme_font(&"font"), UiText.font(true), "%s: bold" % what)
		assert_eq(_colour(card.name_label), UiColours.colour(&"bone"), "%s: bone" % what)
		assert_eq(card.text_label.get_theme_font(&"font"), UiText.font(), "%s: plain" % what)
		assert_eq(_colour(card.text_label), UiColours.colour(&"bone"), "%s: bone" % what)
		assert_eq(_colour(card.answers_label), UiColours.colour(&"soft"), "%s: soft" % what)
	var rules: Array[Rect2] = skills.rules()
	assert_eq(rules.size(), skills.cards.size() - 1, "a hairline between two rows")
	for i: int in rules.size():
		var above: HeroSkillsTab.Card = skills.cards[i]
		var below: HeroSkillsTab.Card = skills.cards[i + 1]
		assert_eq(rules[i].size.y, 1.0, "a hairline")
		assert_gt(rules[i].position.y, above.position.y + above.size.y - 0.5, "under a row")
		assert_lt(rules[i].position.y, below.position.y, "over the next")
	var strokes: Array[Array] = await _page_strokes(skills)
	assert_eq(strokes.size(), rules.size(), "the hairlines painted, nothing else")
	for stroke: Array in strokes:
		var colour: Color = stroke[1]
		assert_eq(colour, UiColours.colour(&"edge"), "in edge")


# --- R8 ------------------------------------------------------------------------


func test_r8_a_resting_window_draws_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	assert_eq(HeroWindow.unspent(knight), 0, "setup: nothing to spend")
	for page: int in HeroWindow.Page.values():
		var shown: HeroWindow = _knight_window(main, page as HeroWindow.Page)
		for i: int in 30:
			main.hud.advance(STEP)
			await get_tree().process_frame
		var items: Array[CanvasItem] = []
		_items(shown, items)
		var draws: Array[int] = [0]
		var names: Array[String] = []
		# The Looks page's figure breathes (spec 232), and the Hero page's (spec 306): all else of
		# the window stays still.
		var living: Array[CanvasItem] = []
		for figure: CharacterSprite in [
			shown.looks_page.figure, shown.hero_page.landscape.figure.sprite
		]:
			if figure != null:
				_items(figure, living)
		for item: CanvasItem in items:
			if living.has(item):
				continue
			item.draw.connect(
				func() -> void:
					draws[0] += 1
					names.append(String(item.name))
			)
		for i: int in QUIET_FRAMES:
			main.hud.advance(STEP)
			await get_tree().process_frame
		assert_eq(draws[0], 0, "page %d: nothing drawn at rest: %s" % [page, names])
