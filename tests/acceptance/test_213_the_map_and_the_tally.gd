extends MainFixture
## Spec 213, the map and the tally: an area a row parted by hairlines, the party's area marked by
## a line in its light and no gold, a chosen row felt and its chooser plain, the tally one row of
## choices over a hero's row of a portrait, words and a bar that eases, both windows
## whole at 1280x720, and both still while nothing changes.
##
## Each test runs the main scene with its processing off and the UI layer laid out for a chosen
## room (MainFixture), puts the party where it wants it by hand, and opens a window.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const CRYPT: StringName = &"old_crypt"
const EMBER: StringName = &"ember_deep"
const LATE_LEVEL: int = 60
## The tally window's width on dev before this spec, in UI pixels (measured on a shot of it).
const DEV_WIDTH: float = 214.0
## UI pixels from a row's left edge that its line down the left takes.
const LINE_WIDE: float = 2.0

# --- Helpers -------------------------------------------------------------------


func _ui_colour(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## A late game: the four heroes at [constant LATE_LEVEL], every area open and visited, the first
## three guardians beaten; the party stays in Mossy Hollow.
func _late(main: Main) -> void:
	var sim: Simulation = main.simulation
	set_party_level(sim, LATE_LEVEL)
	var e: Expedition = sim.expedition
	var safe: int = 3
	for id: StringName in Content.area_ids():
		e.travel.open[id] = true
		e.travel.stages[id] = Vector2i(safe, safe + 2)
		safe += 4
	for id: StringName in [MOSSY, CLAYPITS, CRYPT]:
		e.travel.guardians_beaten[id] = true
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 12_345)


## The map open in [param main], laid out and drawn.
func _open_map(main: Main) -> AreaMapWindow:
	main.ui.windows.open_window(AreaMapWindow.ID)
	_frame(main, 0)
	await _frames()
	return main.hud.area_map


## The tally open in [param main], laid out and drawn.
func _open_tally(main: Main) -> TallyWindow:
	main.ui.windows.open_window(TallyWindow.ID)
	_frame(main, 0)
	await _frames()
	return main.hud.tally


## [param amount] of damage dealt by the hero with id [param hero_id], heard by the tally.
func _deal(tally: TallyWindow, hero_id: int, amount: int) -> void:
	var hit := SimEvent.new(SimEvent.Kind.HIT, 0, hero_id, Expedition.FIRST_MONSTER_ID, amount)
	tally.tally.observe(hit)


## Counts every draw of every canvas item under [param node] into [param counts], one entry a
## node.
func _count_draws(node: Node, counts: Dictionary[String, int]) -> void:
	if node is CanvasItem:
		var key: String = str(node.get_path())
		counts[key] = 0
		(node as CanvasItem).draw.connect(func() -> void: counts[key] += 1)
	for child: Node in node.get_children():
		_count_draws(child, counts)


## The keys of [param counts] that were drawn.
static func _drawn_keys(counts: Dictionary[String, int]) -> Array[String]:
	var found: Array[String] = []
	for key: String in counts:
		if counts[key] > 0:
			found.append(key)
	return found


## [param count] quiet frames of [param main], each drawn.
func _quiet_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


## The hairline just after [param row] among the window's rows, or null.
static func _rule_after(row: Control) -> ColorRect:
	var parent: Node = row.get_parent()
	var at: int = row.get_index() + 1
	if at >= parent.get_child_count():
		return null
	return parent.get_child(at) as ColorRect


# --- R1 ------------------------------------------------------------------------


func test_r1_an_area_is_a_row() -> void:
	var main: Main = _main(ROOM_LARGE)
	_late(main)
	main.simulation.expedition.travel.open.erase(EMBER)
	var map: AreaMapWindow = await _open_map(main)
	assert_eq(map.rows.size(), Content.area_ids().size(), "a row an area")
	for i: int in map.rows.size():
		var row: AreaMapRow = map.rows[i]
		var what: String = String(row.area_id)
		var whole: Rect2 = row.get_global_rect()
		assert_eq(row.stage_track.is_visible_in_tree(), row.is_open, "only open areas show stages")
		if row.is_open:
			assert_eq(row._limit, 15, "shared scale rounds stage 13 up to the next five")
			assert_eq(row._progress, main.simulation.expedition.travel.progress_of(row.area_id))
		var scene: Rect2 = row._scene.get_global_rect()
		assert_true(whole.encloses(scene), "%s: landscape inside the row" % what)
		assert_true(scene.encloses(row.guardian_thumb.get_global_rect()), "guardian in the scene")
		# No box: the row's panel draws nothing, and nothing it paints is a frame round it.
		assert_true(
			row.get_theme_stylebox(&"panel") is StyleBoxEmpty, "%s: no box round the area" % what
		)
		for drawn: Rect2 in row.drawn_rects:
			assert_false(
				drawn.size.x >= whole.size.x - 1.0 and drawn.size.y <= 1.0,
				"%s: no border along its top or bottom" % what
			)
		var sprites: Control = row.guardian_thumb.get_parent() as Control
		assert_false(sprites is PanelContainer, "%s: no box round its thumbs" % what)
		for thumb: MonsterThumb in row.thumbs + [row.guardian_thumb]:
			assert_false(thumb.get_parent() is PanelContainer, "%s: a thumb unboxed" % what)
		# The guardian last, after a 1-pixel edge tick.
		var before: Node = sprites.get_child(row.guardian_thumb.get_index() - 1)
		assert_true(before is ColorRect, "%s: a tick before the guardian" % what)
		if before is ColorRect:
			assert_eq(
				(before as ColorRect).color, _ui_colour(&"edge"), "%s: the tick is edge" % what
			)
			assert_eq((before as ColorRect).size.x, 1.0, "%s: one pixel" % what)
		assert_eq(sprites.get_child(sprites.get_child_count() - 1), row.guardian_thumb, "last")
		# The thumbs on the right, the words on the left, the resource under the name block.
		assert_gt(
			row.thumbs[0].get_global_rect().position.x,
			row.stages_label.get_global_rect().position.x + 40.0,
			"%s: the thumbs at the right" % what
		)
		assert_gt(
			row.resource_label.get_global_rect().position.y,
			row.stages_label.get_global_rect().position.y,
			"%s: its resource under the name block" % what
		)
		# A hairline (edge) between this row and the next.
		if i + 1 < map.rows.size():
			var rule: ColorRect = _rule_after(row)
			assert_not_null(rule, "%s: a hairline after it" % what)
			if rule != null:
				assert_eq(rule.color, _ui_colour(&"edge"), "%s: an edge hairline" % what)
				assert_eq(rule.size.y, 1.0, "%s: a pixel tall" % what)
				assert_eq(rule.size.x, whole.size.x, "%s: across the row" % what)
	# The colours named, in an open area.
	var clay: AreaMapRow = map.row(CLAYPITS)
	assert_eq(_colour(clay.name_label), UiColours.of_area(CLAYPITS).colour, "the name its light")
	assert_eq(clay.name_label.get_theme_font(&"font"), UiText.font(true), "the name bold")
	assert_eq(clay.level_label.text, "Monsters from level 6", "its first stage's level")
	assert_eq(_colour(clay.level_label), _ui_colour(&"bone"), "the level plain bone")
	assert_ne(clay.level_label.get_theme_font(&"font"), UiText.font(true), "plain")
	assert_eq(clay.stages_label.text, "Safe 7, furthest 9", "safe and furthest")
	assert_eq(_colour(clay.stages_label), _ui_colour(&"soft"), "in soft")
	assert_eq(clay.resource_label.text, "12,345 clay", "its resource and count")
	assert_eq(_colour(clay.resource_label), _ui_colour(&"bone"), "in plain bone")
	assert_ne(clay.resource_label.get_theme_font(&"font"), UiText.font(true), "plain")
	assert_true(clay.resource_icon.is_visible_in_tree(), "with its icon")
	assert_true(clay.guardian_thumb.beaten, "a beaten guardian ticked")
	assert_false(map.row(EMBER).guardian_thumb.beaten, "one not beaten is not")


# --- R2 ------------------------------------------------------------------------


func test_r2_here_open_and_shut() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[CLAYPITS] = true
	var map: AreaMapWindow = await _open_map(main)
	var here: AreaMapRow = map.row(MOSSY)
	var light: Color = UiColours.of_area(MOSSY).colour
	assert_eq(here.tag_label.text, AreaMapRow.HERE, "setup: the party is in Mossy Hollow")
	# The party's area: a 2-pixel line in its light down its left, its tag in bone, no gold;
	# another open area's tag, Travel, in soft.
	assert_eq(here.line_drawn, Rect2(0, 0, LINE_WIDE, here.size.y), "a line down its left")
	assert_eq(here.line_colour, light, "in the area's light")
	assert_eq(_colour(here.tag_label), _ui_colour(&"bone"), "Here in bone")
	assert_eq(map.row(CLAYPITS).tag_label.text, AreaMapRow.TRAVEL, "elsewhere: Travel")
	assert_eq(_colour(map.row(CLAYPITS).tag_label), _ui_colour(&"soft"), "in soft")
	assert_ne(here.tag_label.get_theme_font(&"font"), UiText.font(true), "plain")
	var tag: Rect2 = here.tag_label.get_global_rect()
	var name_at: Rect2 = here.name_label.get_global_rect()
	assert_almost_eq(tag.position.y, name_at.position.y, 0.5, "on its name's line")
	assert_gt(tag.position.x, name_at.position.x + 60.0, "at its right")
	for row: AreaMapRow in map.rows:
		for colour: Color in row.drawn_colours:
			assert_ne(colour, _ui_colour(&"gold"), "%s: no gold drawn" % row.area_id)
	var clay: AreaMapRow = map.row(CLAYPITS)
	assert_eq(clay.line_drawn.get_area(), 0.0, "no line where the party is not")
	# An open area lights under the mouse as a button does, all of it.
	mouse_move(main.ui.ui_to_world(clay.get_global_rect().get_center()))
	_frame(main, 0)
	await _frames()
	assert_true(clay.is_highlighted(), "lit under the mouse")
	assert_true(Rect2(Vector2.ZERO, clay.size) in clay.drawn_rects, "the whole row lit")
	var lit: int = clay.drawn_rects.find(Rect2(Vector2.ZERO, clay.size))
	if lit >= 0:
		assert_eq(clay.drawn_colours[lit], _ui_colour(&"mid"), "in mid")
	# Clicked whole: a point on no word chooses it.
	var blank := Vector2(
		clay.get_global_rect().position.x + 4.0, clay.get_global_rect().end.y - 2.0
	)
	_click_ui(main.ui, blank)
	main.hud.advance(STEP)
	assert_eq(map.chosen(), CLAYPITS, "a click anywhere on the row chooses it")
	mouse_move(main.ui.ui_to_world(Vector2(4, 4)))
	_frame(main, 0)
	await _frames()
	assert_false(clay.is_highlighted(), "and rests when the mouse leaves")
	# A shut area: faint throughout, what opens it a goal in bone, its thumbs dimmed.
	var crypt: AreaMapRow = map.row(CRYPT)
	assert_false(crypt.is_open, "setup: the Old Crypt is shut")
	for label: Label in [crypt.name_label, crypt.stages_label, crypt.resource_label]:
		assert_eq(_colour(label), _ui_colour(&"faint"), "a shut area's %s is faint" % label.name)
	assert_eq(crypt.level_label.text, "Beat the Clay Colossus in The Claypits", "what opens it")
	assert_eq(_colour(crypt.level_label), _ui_colour(&"bone"), "in bone")
	for thumb: MonsterThumb in crypt.thumbs + [crypt.guardian_thumb]:
		assert_true(thumb.dim, "%s dimmed" % thumb.monster_id)
	mouse_move(main.ui.ui_to_world(crypt.get_global_rect().get_center()))
	_frame(main, 0)
	await _frames()
	assert_false(crypt.is_highlighted(), "a shut row does not light")
	assert_false(Rect2(Vector2.ZERO, crypt.size) in crypt.drawn_rects, "nor paints its plate")


# --- R3 ------------------------------------------------------------------------


func test_r3_choosing_is_felt() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	set_party_level(sim, LATE_LEVEL)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.expedition.travel.stages[CLAYPITS] = Vector2i(2, 4)
	var map: AreaMapWindow = await _open_map(main)
	var clay: AreaMapRow = map.row(CLAYPITS)
	var middle: Vector2 = main.ui.ui_to_world(clay.get_global_rect().get_center())
	var name_top: float = clay.name_label.get_global_rect().position.y
	# Pressed: the row sinks a pixel while the button is held.
	mouse_move(middle)
	mouse_button(middle, true)
	_frame(main, 0)
	await _frames()
	assert_true(clay.is_held(), "held")
	assert_eq(clay.name_label.get_global_rect().position.y, name_top + 1.0, "sunk a pixel")
	mouse_button(middle, false)
	_frame(main, 0)
	await _frames()
	assert_false(clay.is_held(), "let go")
	assert_eq(clay.name_label.get_global_rect().position.y, name_top, "back in its place")
	assert_eq(map.chosen(), CLAYPITS, "chosen")
	# Chosen: mid, with a 2-pixel bone line down its left; under the mouse still.
	assert_true(clay.is_highlighted(), "the row stays lit where it was clicked")
	assert_true(Rect2(Vector2.ZERO, clay.size) in clay.drawn_rects, "its plate painted")
	var plate: int = clay.drawn_rects.find(Rect2(Vector2.ZERO, clay.size))
	if plate >= 0:
		assert_eq(clay.drawn_colours[plate], _ui_colour(&"mid"), "in mid")
	assert_eq(clay.line_drawn, Rect2(0, 0, LINE_WIDE, clay.size.y), "a line down its left")
	assert_eq(clay.line_colour, _ui_colour(&"bone"), "in bone")
	mouse_move(main.ui.ui_to_world(Vector2(4, 4)))
	_frame(main, 0)
	await _frames()
	assert_true(Rect2(Vector2.ZERO, clay.size) in clay.drawn_rects, "mid while chosen, unlit")
	# The chooser at the foot, after a hairline: quiet - and +, the risk word, Go offering.
	var rule: ColorRect = map.foot_rule
	assert_eq(rule.color, _ui_colour(&"edge"), "a hairline before the chooser")
	assert_eq(rule.size.y, 1.0, "a pixel tall")
	assert_true(map.minus_button.quiet, "- is quiet")
	assert_true(map.plus_button.quiet, "+ is quiet")
	assert_eq(map.risk_label.text, "Easy", "the risk word as now")
	assert_true(map.go_button.offers, "Go offers")
	assert_eq(map.go_button.look(), &"offers", "and looks it")
	assert_almost_eq(
		map.go_button.get_global_rect().end.x, map.get_global_rect().end.x, 0.5, "Go at the right"
	)
	assert_eq(map.go_button.text, "Travel to The Claypits 2", "what it does, as now")
	# Go sends the party, and the window eases closed.
	UiWindow.eases = true
	var window: UiWindow = main.ui.windows.window(AreaMapWindow.ID)
	_click_on(main, map.go_button)
	assert_true(window.is_closing(), "the window is closing")
	assert_false(map.is_open(), "closed for clicks and keys at once")
	_frame(main)
	assert_eq(sim.expedition.state, Expedition.State.JOURNEYING, "the party is on its way")
	assert_eq(sim.expedition.area, CLAYPITS, "to the Claypits")


# --- R4 ------------------------------------------------------------------------


func test_r4_choices_without_the_hint() -> void:
	var main: Main = _main(ROOM_LARGE)
	var tally: TallyWindow = await _open_tally(main)
	var window: UiWindow = main.ui.windows.window(TallyWindow.ID)
	_deal(tally, main.simulation.party.heroes[0].id, 100)
	main.hud.advance(STEP)
	await _frames()
	# Two short rows: the tabs, then the switch; the caption on a line of its own under them.
	var tab_top: float = tally.tab_buttons[0].get_global_rect().position.y
	var span_top: float = tally.span_buttons[0].get_global_rect().position.y
	for button: UiButton in tally.tab_buttons:
		assert_eq(button.get_global_rect().position.y, tab_top, "%s on the tabs' row" % button.text)
		assert_true(button.quiet, "%s is an underlined tab" % button.text)
	assert_gt(span_top, tab_top, "the switch under the tabs")
	for button: UiButton in tally.span_buttons:
		assert_eq(button.get_global_rect().position.y, span_top, "%s on its row" % button.text)
		assert_true(button.quiet, "%s is quiet" % button.text)
	assert_true(tally.span_buttons[0].lit, "the chosen span lit")
	assert_false(tally.span_buttons[1].lit, "the other not")
	_click_on(main, tally.span_buttons[1])
	main.hud.advance(STEP)
	await _frames()
	assert_true(tally.span_buttons[1].lit, "a click chooses the span")
	assert_false(tally.span_buttons[0].lit, "and only it")
	# The caption: soft, a status on a line of its own under the switch, never read as a third
	# choice; as wide as the window, whole or cut with "...".
	var caption: Label = tally.caption_label
	assert_true(caption.is_visible_in_tree(), "setup: the caption shows")
	assert_eq(_colour(caption), _ui_colour(&"soft"), "the caption soft")
	var at: Rect2 = caption.get_global_rect()
	assert_ne(caption.get_parent(), tally.span_buttons[0].get_parent(), "not on the switch's row")
	assert_gte(at.position.y, tally.span_buttons[0].get_global_rect().end.y - 0.5, "under it")
	assert_lte(at.end.y, tally.hero_lines[0].get_global_rect().position.y + 0.5, "over the rows")
	assert_almost_eq(at.position.x, tally.get_global_rect().position.x, 0.5, "from the left")
	assert_almost_eq(at.end.x, tally.get_global_rect().end.x, 0.5, "to the window's edge")
	assert_true(tally.text.caption.begins_with("Session"), "the span's whole line")
	var session: String = tally.text.caption.trim_prefix("Session: ")
	assert_false(caption.text.contains("Session"), "the span's name is not repeated")
	assert_true(session.begins_with(caption.text.trim_suffix("...")), "what follows it")
	assert_eq(tally.tip.text_for(caption), tally.text.caption, "whole in its tooltip")
	# On a last fight, at the window's width: what the lit button does not say, cut after that.
	tally.spans.choose(Tally.Span.LAST_FIGHT)
	var world: World = main.world
	world.sim_event.emit(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, 0, -1, -1, 0))
	world.sim_event.emit(
		SimEvent.new(
			SimEvent.Kind.HIT, 0, main.simulation.party.heroes[0].id, Expedition.FIRST_MONSTER_ID, 9
		)
	)
	world.sim_event.emit(SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, 30, -1, -1, 0))
	main.hud.advance(STEP)
	await _frames()
	var whole: String = tally.text.caption
	var after: String = whole.trim_prefix("Last fight: ")
	var shown: String = caption.text
	assert_true(whole.begins_with("Last fight: "), "setup: a last fight: '%s'" % whole)
	assert_false(shown.contains("fight"), "the span's name is not repeated: '%s'" % shown)
	assert_ne(shown, "", "something of the fight shows")
	assert_true(
		shown == after or after.begins_with(shown.trim_suffix("...")),
		"the fight's words, whole or cut: '%s' of '%s'" % [shown, after]
	)
	assert_lte(float(UiText.width(shown) - UiText.SPACING), caption.size.x, "within its room")
	assert_eq(tally.tip.text_for(caption), whole, "the whole line in its tooltip")
	assert_eq(tally.text.rows()[0], whole, "and in the rows")
	assert_eq(TallyText.cut("Session", 1000.0), "Session", "whole when it fits")
	var cut: String = TallyText.cut("2 ghouls, Old Crypt 1, 2 s", 60.0)
	assert_string_ends_with(cut, "...", "cut with ...")
	assert_lte(float(UiText.width(cut) - UiText.SPACING), 60.0, "within the room")
	assert_eq(TallyText.cut("Mossy Hollow 4", 20.0), "", "nothing when the first word will not fit")
	var at_comma: String = TallyText.cut(
		"2 ghouls, Old Crypt 1, 2 s", float(UiText.width("2 ghouls,..."))
	)
	assert_eq(at_comma, "2 ghouls...", "no comma before the dots")
	# The hint is in no label, and lives in the tabs' tooltips.
	var labels: Array[Label] = _labels_in(tally)
	for label: Label in labels:
		assert_false(label.text.contains("Q E"), "no label holds the hint: '%s'" % label.text)
	var keys: String = "%s change tab." % KeyBook.label(&"tabs")
	for button: UiButton in tally.tab_buttons:
		var said: String = tally.tip.text_for(button)
		assert_string_ends_with(said, keys, "%s's tooltip names the keys" % button.text)
	# No wider than it was.
	assert_eq(window.size.x, DEV_WIDTH, "the window as wide as on dev")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_heros_row() -> void:
	var main: Main = _main(ROOM_LARGE)
	var heroes: Array[Hero] = main.simulation.party.heroes
	var tally: TallyWindow = await _open_tally(main)
	# Before any fight the counts stay at zero behind the waiting picture.
	assert_true(tally._empty.is_visible_in_tree(), "the waiting picture")
	assert_eq(tally._empty.label.text, TallyText.NO_FIGHT, "before the first fight")
	for line: Control in tally.hero_lines:
		assert_false(line.is_visible_in_tree(), "one empty state: no rows of names beside it")
	assert_false(tally.caption_label.is_visible_in_tree(), "nor a caption saying it again")
	tally.spans.choose(Tally.Span.SESSION)
	tally.advance(0.0)
	assert_eq(tally._empty.label.text, "No damage yet", "the session: the tab's own words")
	tally.spans.choose(Tally.Span.LAST_FIGHT)
	tally.advance(0.0)
	for i: int in heroes.size():
		var what: String = String(heroes[i].class_id)
		assert_false(tally.value_labels[i].is_visible_in_tree(), "no table of zeros")
		assert_false(tally.share_labels[i].is_visible_in_tree(), "no empty shares")
		assert_eq(tally.value_labels[i].text, "0", "%s: 0" % what)
		assert_eq(_colour(tally.value_labels[i]), _ui_colour(&"faint"), "%s: a faint 0" % what)
		assert_false(tally.bars[i].is_visible_in_tree(), "%s: no line" % what)
	# After a fight: the number rolls and the line eases through middle values.
	_deal(tally, heroes[0].id, 1000)
	_deal(tally, heroes[1].id, 200)
	tally.advance(0.0)
	tally.advance(1.0)
	await _frames()
	assert_false(tally._empty.visible, "the picture gives way to the counts")
	assert_true(tally._leaders[0], "crown for the largest amount")
	assert_false(tally._leaders[1], "no crown for a smaller amount")
	# The row's parts.
	for i: int in heroes.size():
		var what: String = String(heroes[i].class_id)
		var tint: StringName = ClassTint.of(heroes[i])
		assert_eq(tally.portraits[i].size, Vector2(16, 16), "%s: a 16x16 portrait" % what)
		var hero_name: Label = tally.name_labels[i]
		assert_eq(hero_name.get_theme_font(&"font"), UiText.font(true), "%s: its name bold" % what)
		assert_eq(_colour(hero_name), UiColours.colour(tint), "%s: in its class's colour" % what)
		assert_ne(
			tally.value_labels[i].get_theme_font(&"font"),
			UiText.font(true),
			"%s: the number plain" % what
		)
		assert_true(tally.share_labels[i].is_visible_in_tree(), "shares beside live counts")
		assert_eq(tally.value_labels[i].horizontal_alignment, HORIZONTAL_ALIGNMENT_RIGHT)
		assert_eq(_colour(tally.share_labels[i]), _ui_colour(&"soft"), "%s: the share soft" % what)
		assert_gt(
			tally.share_labels[i].get_global_rect().position.x,
			tally.value_labels[i].get_global_rect().end.x - 0.5,
			"%s: the share in the next column" % what
		)
		assert_eq(tally.bars[i].fill, tint, "%s: the line in its class's colour" % what)
		assert_eq(tally.bars[i].custom_minimum_size.y, 5.0, "%s: 5 pixels tall" % what)
		assert_false(tally.bars[i].thin, "%s: a bar with a bright leading edge" % what)

	# A row opened says what its hero did it with, in lines of that hero's colour.
	tally.open_hero(heroes[1].id)
	tally.advance(0.0)
	assert_false(tally.ability_lines.is_empty(), "what the second hero hit with")
	for line: Control in tally.ability_lines:
		for bar: UiBar in line.find_children("*", "UiBar", true, false):
			assert_eq(bar.fill, ClassTint.of(heroes[1]), "its line in its class's colour")
	tally.open_hero(-1)

	assert_eq(tally.value_labels[1].text, "200", "setup: 200")
	assert_eq(_colour(tally.value_labels[1]), _ui_colour(&"bone"), "a number not 0 is bone")
	assert_true(tally.bars[1].is_visible_in_tree(), "with its line")
	assert_almost_eq(tally.bar_fraction(heroes[1].id), 0.2, 0.001, "a fifth of the largest")
	_deal(tally, heroes[1].id, 600)
	var numbers: Array[int] = []
	var lines: Array[float] = []
	for frame: int in 30:
		tally.advance(STEP)
		numbers.append(tally.value_labels[1].text.replace(",", "").to_int())
		lines.append(tally.bar_fraction(heroes[1].id))
	var middle_number: bool = false
	for number: int in numbers:
		middle_number = middle_number or (number > 300 and number < 700)
	assert_true(middle_number, "the number passes middle values: %s" % [numbers])
	var middle_line: bool = false
	for line: float in lines:
		middle_line = middle_line or (line > 0.3 and line < 0.7)
	assert_true(middle_line, "the line passes middle values")
	assert_almost_eq(lines[17], 0.8, 0.001, "the line arrives by 0.3 s")
	assert_lt(numbers[17], 800, "the number still rolls at 0.3 s")
	assert_eq(numbers[-1], 800, "and arrives by 0.5 s")
	assert_eq(tally.value_labels[1].text, "800", "800 shown")
	# A new fight: the number rolls down to 0 and the line eases out, shown until it is empty.
	var started := SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, 0, -1, -1, 0)
	tally.tally.observe(started)
	tally.advance(STEP)
	await _frames()
	assert_gt(tally.bar_fraction(heroes[1].id), 0.0, "setup: the line eases down")
	assert_true(tally.bars[1].is_visible_in_tree(), "the line stays while it eases out")
	for frame: int in 30:
		tally.advance(STEP)
	await _frames()
	assert_eq(tally.bar_fraction(heroes[1].id), 0.0, "setup: the line is empty")
	assert_false(tally.bars[1].is_visible_in_tree(), "then it is gone")
	assert_eq(tally.value_labels[1].text, "0", "the number at 0")
	assert_true(tally._empty.visible, "the picture returns once the bars drain")
	assert_false(tally._leaders.has(true), "no crown for zero")
	_deal(tally, heroes[1].id, 200)
	_deal(tally, heroes[2].id, 200)
	tally.advance(1.0)
	assert_eq(tally._leaders, [false, true, true, false] as Array[bool], "joint leaders")


# --- R6 ------------------------------------------------------------------------


func test_r6_both_rooms() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _main(room)
		_late(main)
		var map: AreaMapWindow = await _open_map(main)
		map.choose(CRYPT)
		var tally: TallyWindow = main.hud.tally
		for hero: Hero in main.simulation.party.heroes:
			_deal(tally, hero.id, 1_234_567)
		tally.spans.choose(Tally.Span.SESSION)
		main.ui.windows.open_window(TallyWindow.ID)
		tally.open_hero(main.simulation.party.heroes[0].id)
		for i: int in 3:
			_frame(main, 0)
			await _frames()
		var bar_top: float = main.ui.bar.rect_in(main.ui.room()).position.y
		for id: StringName in [AreaMapWindow.ID, TallyWindow.ID]:
			var window: UiWindow = main.ui.windows.window(id)
			var what: String = "%s, %s" % [room, id]
			assert_true(window.is_open(), "%s: open" % what)
			var whole: Rect2 = window.get_global_rect()
			assert_lte(whole.end.y, bar_top - HudFrame.FRAME_GAP + 0.5, "%s: above the bar" % what)
			var scrolls: Array[Node] = window.find_children("*", "ScrollContainer", true, false)
			var scrolling: bool = false
			for found: Node in scrolls:
				scrolling = scrolling or (found as ScrollContainer).get_v_scroll_bar().visible
			if room == ROOM_LARGE or id == TallyWindow.ID:
				assert_false(scrolling, "%s: no scroll bar" % what)
			var seen: Rect2 = whole
			if scrolling:
				seen = (scrolls[0] as Control).get_global_rect()
			var labels: Array[Label] = _shown_labels(window.content)
			for label: Label in labels:
				if label.text.is_empty():
					continue
				var inside: bool = whole.grow(0.5).encloses(label.get_global_rect())
				if not scrolling:
					assert_true(inside, "%s: '%s' whole" % [what, label.text])
				elif seen.grow(0.5).encloses(label.get_global_rect()):
					assert_true(inside, "%s: '%s' whole" % [what, label.text])
		var go: Rect2 = map.go_button.get_global_rect()
		var map_rect: Rect2 = main.ui.windows.window(AreaMapWindow.ID).get_global_rect()
		assert_true(map_rect.encloses(go), "%s: Go is on the map" % room)
		main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_still_windows_draw_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	_late(main)
	var heroes: Array[Hero] = main.simulation.party.heroes
	var map: AreaMapWindow = await _open_map(main)
	map.choose(CLAYPITS)
	var tally: TallyWindow = await _open_tally(main)
	_deal(tally, heroes[0].id, 1000)
	_deal(tally, heroes[1].id, 400)
	await _quiet_frames(main, 40)
	var counts: Dictionary[String, int] = {}
	_count_draws(main.ui.windows.window(AreaMapWindow.ID), counts)
	_count_draws(main.ui.windows.window(TallyWindow.ID), counts)
	var changes: int = WindowText.changes
	var worded := Vector2i(map.worded, tally.text.worded)
	await _quiet_frames(main, 60)
	assert_eq(_drawn_keys(counts), [] as Array[String], "60 quiet frames draw nothing")
	assert_eq(WindowText.changes, changes, "60 quiet frames change no label")
	assert_eq(map.worded, worded.x, "60 quiet frames: the map words nothing")
	assert_eq(tally.text.worded, worded.y, "60 quiet frames: the tally words nothing")
	# A number changes: only the rows it changes draw; a hero whose row stays 0 draws nothing.
	_deal(tally, heroes[1].id, 100)
	await _quiet_frames(main, 40)
	var drawn: Array[String] = _drawn_keys(counts)
	assert_false(drawn.is_empty(), "the changed row draws")
	for i: int in [2, 3]:
		var row: String = str(tally.hero_lines[i].get_path())
		for key: String in drawn:
			assert_false(
				key.begins_with(row), "%s's row, still 0, draws nothing" % heroes[i].class_id
			)
	for key: String in drawn:
		assert_false(key.contains("AreaMap"), "the map draws nothing: %s" % key)
	# What changes is still worded: a heal of nothing adds its line to an open hero's abilities,
	# though no hero's number moves.
	tally.measures.choose(Tally.Measure.HEALING)
	tally.open_hero(heroes[0].id)
	await _quiet_frames(main, 2)
	var before: Array[String] = tally.text.breakdown()
	var nothing := SimEvent.new(SimEvent.Kind.HEALED, 0, heroes[0].id, heroes[1].id, 0)
	main.world.sim_event.emit(nothing)
	await _quiet_frames(main, 2)
	var after: Array[String] = tally.text.breakdown()
	assert_ne(after, before, "a heal of 0 is shown: %s" % [after])
