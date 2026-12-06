extends MainFixture
## Spec 177, the UI's theme in Deepglow: one list of colours, the theme every control inherits,
## and the shared pieces (panel, button, key cap, marker, bar, tooltip, tab, scroll bar).

## The list of R1, each name and its hex.
const LIST: Dictionary[StringName, String] = {
	&"fill": "#0b0a14",
	&"mid": "#1a1a2e",
	&"edge": "#2f3354",
	&"bone": "#e6efff",
	&"soft": "#8d96b8",
	&"faint": "#535a7c",
	&"gold": "#ffc94a",
	&"white": "#ffffff",
}
## The shared pieces: the scripts no old palette name may be passed in.
const SHARED: Array[String] = [
	"res://game/ui/ui_colours.gd",
	"res://game/ui/ui_theme.gd",
	"res://game/ui/ui_button.gd",
	"res://game/ui/ui_bar.gd",
	"res://game/ui/ui_badge.gd",
	"res://game/ui/ui_tip.gd",
	"res://game/ui/ui_window.gd",
	"res://game/ui/ui_windows.gd",
	"res://game/ui/ui_root.gd",
	"res://game/ui/ui_text.gd",
	"res://game/ui/windows/window_text.gd",
	"res://game/ui/ui_button_bar.gd",
]
## The button bar's size in each room, as it was before the theme changed.
const BAR_SIZES: Dictionary[Vector2i, Vector2] = {
	Vector2i(960, 540): Vector2(297, 38),
	Vector2i(1280, 720): Vector2(513, 28),
}


func _c(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## A control under the UI's theme, in the tree.
func _themed(made: Control) -> Control:
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	holder.add_child(made)
	return made


func _flat(type: StringName, item: StringName) -> StyleBoxFlat:
	var box: StyleBoxFlat = UiTheme.theme().get_stylebox(item, type) as StyleBoxFlat
	assert_not_null(box, "%s %s: a flat box" % [type, item])
	return box if box != null else StyleBoxFlat.new()


# --- R1, R8 --------------------------------------------------------------------


func test_r1_the_uis_colours_are_one_list() -> void:
	assert_eq(UiColours.NAMES.size(), LIST.size(), "eight names")
	for colour_name: StringName in LIST:
		assert_true(UiColours.NAMES.has(colour_name), "%s is on the list" % colour_name)
		assert_eq(_c(colour_name), Color(LIST[colour_name]), "%s" % colour_name)
		assert_eq(
			Deepglow.colour(colour_name), Color(LIST[colour_name]), "%s: in the file" % colour_name
		)
	assert_eq(_c(&"knight"), Color("#ff7a2c"), "a class's colour")
	assert_eq(_c(&"knight_hot"), Color("#ffdac4"), "its hot")
	assert_eq(_c(&"knight_dim"), Color("#6b3312"), "its dim")
	assert_eq(_c(&"ember_deep_light"), Color("#aef2ff"), "an area's light")
	assert_eq(UiColours.of_class(&"mage").colour, Color("#4aa8ff"), "a class's tone")
	assert_eq(UiColours.of_class(&"mage").hot, Color("#cce7ff"))
	assert_eq(UiColours.of_area(&"claypits").colour, Color("#ffd2a6"), "an area's tone")
	assert_eq(UiColours.of_area(&"claypits").dim, Color("#665442"))
	assert_eq(UiColours.over(&"gold", 0.3), _c(&"fill").lerp(_c(&"gold"), 0.3), "gold at 30%")
	# R8: plain text is bone, by default and in the theme.
	var plain: Label = UiText.label("plain")
	autofree(plain)
	assert_eq(_colour(plain), _c(&"bone"), "a label's default colour")
	assert_eq(UiTheme.theme().get_color(&"font_color", &"Label"), _c(&"bone"), "the theme's")
	# An unknown name is loud.
	assert_eq(_c(&"no_such_ui_colour"), Color.MAGENTA, "an unknown name is magenta")
	assert_push_error("no_such_ui_colour")


# --- R2 ------------------------------------------------------------------------


func test_r2_old_names_resolve_in_one_place() -> void:
	var old: Dictionary[StringName, bool] = {}
	for raw: String in FileAccess.get_file_as_string(Palette.PATH).split("\n", false):
		var fields: PackedStringArray = raw.strip_edges().split(" ", false)
		if fields.size() == 3 and fields[2] != "magenta":
			old[StringName(fields[2])] = true
	assert_gt(old.size(), 25, "the old palette's names are read")
	var scripts: Dictionary[String, String] = {}
	scripts_in("res://game", scripts)
	assert_gt(scripts.size(), 100, "the game's scripts are read")
	var quoted: RegEx = RegEx.create_from_string('&"([a-z_]+)"')
	var passed: Dictionary[StringName, String] = {}
	for path: String in scripts:
		for found: RegExMatch in quoted.search_all(scripts[path]):
			var named: StringName = StringName(found.get_string(1))
			if old.has(named):
				passed[named] = path
	assert_gt(passed.size(), 15, "old names are passed under game/")
	for named: StringName in passed:
		var what: String = "%s (in %s)" % [named, passed[named]]
		assert_true(UiColours.OLD.has(named), "%s is in OLD" % what)
		var meant: StringName = UiColours.OLD.get(named, &"")
		assert_true(UiColours.NAMES.has(meant), "%s means a UI colour, not '%s'" % [what, meant])
		assert_eq(_c(named), _c(meant), "%s resolves to it" % what)
	# What the spec fixes.
	var fixed: Dictionary[StringName, StringName] = {
		&"silver": &"bone",
		&"slate": &"faint",
		&"steel": &"soft",
		&"night": &"fill",
		&"ink": &"fill",
		&"dusk": &"mid",
		&"yellow": &"gold",
		&"sand": &"gold",
		&"white": &"white",
	}
	for named: StringName in fixed:
		var meant: StringName = UiColours.OLD.get(named, &"")
		assert_eq(meant, fixed[named], "%s" % named)
	for named: StringName in [&"green", &"red", &"orange", &"cyan"]:
		var meant: StringName = UiColours.OLD.get(named, &"")
		assert_true([&"bone", &"soft", &"gold"].has(meant), "%s: a state" % named)
	# No shared piece passes an old name, nor asks the old palette.
	for path: String in SHARED:
		assert_true(scripts.has(path), "%s is read" % path)
		var text: String = scripts.get(path, "")
		if path.ends_with("ui_colours.gd"):
			text = text.substr(text.find("static var"))
		for found: RegExMatch in quoted.search_all(text):
			var named: StringName = StringName(found.get_string(1))
			assert_false(
				old.has(named) and not UiColours.NAMES.has(named),
				"%s passes the old name '%s'" % [path, named]
			)
		assert_false(text.contains("Palette."), "%s asks the old palette" % path)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_panel_is_dark_with_a_lit_corner() -> void:
	var window: UiWindow = UiWindow.new(&"r3", "A window", Control.new())
	_themed(window)
	var frame := Panel.new()
	frame.theme_type_variation = UiTheme.FRAME
	_themed(frame)
	var tip: UiTip = UiTip.new()
	_themed(tip)
	var pieces: Dictionary[String, Control] = {"window": window, "frame": frame, "tooltip": tip}
	for what: String in pieces:
		var box: UiTheme.PanelBox = pieces[what].get_theme_stylebox(&"panel") as UiTheme.PanelBox
		assert_not_null(box, "%s: the shared panel box" % what)
		if box == null:
			continue
		assert_eq(box.fill, _c(&"fill"), "%s: fill" % what)
		assert_eq(box.edge, _c(&"edge"), "%s: a border" % what)
		assert_true(box.marked, "%s: its corners are marked" % what)
		assert_eq(box.lit, _c(&"bone"), "%s: the top left mark" % what)
		assert_eq(box.quiet, _c(&"faint"), "%s: the bottom right mark" % what)
		var marks: Array[Rect2] = box.marks(Rect2(10, 20, 100, 50))
		assert_eq(
			marks,
			(
				[
					Rect2(10, 20, 4, 1),
					Rect2(10, 20, 1, 4),
					Rect2(106, 69, 4, 1),
					Rect2(109, 66, 1, 4),
				]
				as Array[Rect2]
			),
			"%s: 4 pixels along each side, over the border" % what
		)
	# One box for each look, shared: not a copy a panel.
	var theme: Theme = UiTheme.theme()
	assert_same(window.get_theme_stylebox(&"panel"), theme.get_stylebox(&"panel", UiTheme.WINDOW))
	assert_same(frame.get_theme_stylebox(&"panel"), theme.get_stylebox(&"panel", UiTheme.FRAME))
	assert_same(tip.get_theme_stylebox(&"panel"), theme.get_stylebox(&"panel", UiTheme.TIP))
	assert_true(
		theme.get_stylebox(&"panel", &"TooltipPanel") is UiTheme.PanelBox, "the engine's tip"
	)
	# The edge is one pixel: the content starts one pixel in.
	assert_eq(window.get_theme_stylebox(&"panel").get_margin(SIDE_LEFT), 1.0, "a one-pixel border")
	assert_eq(window.get_theme_stylebox(&"panel").get_margin(SIDE_BOTTOM), 1.0)
	assert_eq(tip.get_theme_stylebox(&"panel").get_margin(SIDE_LEFT), 6.0, "the tooltip's padding")
	assert_eq(tip.get_theme_stylebox(&"panel").get_margin(SIDE_TOP), 4.0)
	# The title bar and the title.
	var bar: StyleBoxFlat = window.title_bar.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_not_null(bar, "the title bar's box")
	assert_eq(bar.bg_color, _c(&"mid"), "the title bar is mid")
	assert_eq(bar.border_color, _c(&"edge"), "with an edge line")
	assert_eq(
		[bar.border_width_bottom, bar.border_width_top, bar.border_width_left],
		[1, 0, 0],
		"under it only"
	)
	assert_eq(_colour(window.title_label), _c(&"gold"), "the title in gold")
	assert_eq(window.title_label.get_theme_font(&"font"), UiText.font(true), "bold")
	# R8: a tooltip's words are bone.
	assert_eq(_colour(tip.label), _c(&"bone"), "a tooltip's text")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_button_has_four_looks() -> void:
	var theme: Theme = UiTheme.theme()
	# state, fill, border, the text's theme colour and its name
	var looks: Array[Array] = [
		[&"normal", &"fill", &"edge", &"font_color", &"bone"],
		[&"hover", &"mid", &"bone", &"font_hover_color", &"bone"],
		[&"pressed", &"fill", &"gold", &"font_pressed_color", &"gold"],
		[&"hover_pressed", &"fill", &"gold", &"font_hover_pressed_color", &"gold_hot"],
		[&"disabled", &"fill", &"edge", &"font_disabled_color", &"faint"],
	]
	for type: StringName in [&"Button", UiTheme.BAR_BUTTON]:
		for look: Array in looks:
			var state: StringName = look[0]
			var fill: StringName = look[1]
			var border: StringName = look[2]
			var text_item: StringName = look[3]
			var text: StringName = look[4]
			var what: String = "%s %s" % [type, state]
			var box: StyleBoxFlat = _flat(type, state)
			assert_eq(box.bg_color, _c(fill), "%s: fill" % what)
			assert_eq(box.border_color, _c(border), "%s: border" % what)
			assert_eq(box.border_width_top, 1, "%s: one pixel" % what)
			assert_eq(theme.get_color(text_item, &"Button"), _c(text), "%s: text" % what)
	# The lit band and the dashed border are drawn on the button.
	var holder := VBoxContainer.new()
	_themed(holder)
	var rest := UiButton.new("Rest")
	var lit := UiButton.new("Lit")
	lit.lit = true
	var off := UiButton.new("Off")
	off.disabled = true
	for button: UiButton in [rest, lit, off]:
		holder.add_child(button)
	await _frames()
	assert_false(rest.band_drawn.has_area(), "at rest: no band")
	assert_eq(rest.dashes_drawn, 0, "at rest: a whole border")
	assert_eq(
		lit.band_drawn,
		Rect2(1, lit.size.y - 3, lit.size.x - 2, 2),
		"lit: a 2-pixel band along the bottom, inside the border"
	)
	assert_eq(UiButton.band_colour(), _c(&"fill").lerp(_c(&"gold"), 0.3), "gold at 30% over fill")
	assert_eq(lit.dashes_drawn, 0, "lit: a whole border")
	assert_false(off.band_drawn.has_area(), "off: no band")
	var gaps: Array[Rect2] = UiButton.gaps(off.size)
	assert_gt(gaps.size(), 8, "off: gaps in its border")
	assert_eq(off.dashes_drawn, gaps.size(), "off: each gap painted")
	var whole := Rect2(Vector2.ZERO, off.size)
	var inside: Rect2 = whole.grow(-1.0)
	for gap: Rect2 in gaps:
		assert_true(whole.encloses(gap), "a gap %s is on the button" % gap)
		assert_false(inside.intersects(gap), "a gap %s is on the border only" % gap)
		assert_eq(maxf(gap.size.x, gap.size.y), 2.0, "a gap %s is 2 long" % gap)
		assert_eq(minf(gap.size.x, gap.size.y), 1.0, "and the border wide")
	assert_true(gaps.has(Rect2(2, 0, 2, 1)), "2 on, 2 off along the top")
	assert_true(gaps.has(Rect2(6, 0, 2, 1)), "and on")
	assert_true(gaps.has(Rect2(0, 2, 1, 2)), "down the left")
	# No layout moves.
	assert_eq(UiTheme.BUTTON_HEIGHT, 23, "a button's height")
	assert_eq([UiTheme.BUTTON_PAD_X, UiTheme.BUTTON_PAD_Y], [6, 4], "its padding")
	assert_eq([UiTheme.BAR_PAD_X, UiTheme.BAR_PAD_Y], [4, 3], "a bar button's")
	assert_eq(rest.size.y, 23.0, "a button made is that tall")
	for room: Vector2i in BAR_SIZES:
		var main: Main = _main(room)
		await _frames()
		await _frames()
		assert_eq(main.ui.bar.size, BAR_SIZES[room], "%s: the button bar's size" % room)
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_key_cap_and_a_marker() -> void:
	var holder := VBoxContainer.new()
	_themed(holder)
	var capped := UiButton.new("Camp", "U")
	capped.key_cap = true
	var cornered := UiButton.new("Map", "W")
	cornered.key_cap = true
	cornered.key_corner = true
	for button: UiButton in [capped, cornered]:
		holder.add_child(button)
	await _frames()
	for button: UiButton in [capped, cornered]:
		var what: String = button.text
		assert_true(button.cap_drawn.has_area(), "%s: a cap is drawn" % what)
		assert_eq(button.cap_drawn, button.key_rect(), "%s: where it was" % what)
		assert_eq(button.key_colour, _c(&"soft"), "%s: soft text" % what)
		assert_eq(button.cap_edge, _c(&"edge"), "%s: an edge border" % what)
		assert_eq(button.cap_fill, _c(&"fill"), "%s: on fill" % what)
		var face: Rect2 = button.cap_face
		var cap: Rect2 = button.cap_drawn
		assert_eq(
			face.position, cap.position + Vector2.ONE, "%s: one pixel at the top and left" % what
		)
		assert_eq(cap.end.x - face.end.x, 1.0, "%s: and the right" % what)
		assert_eq(cap.end.y - face.end.y, 2.0, "%s: two at the bottom" % what)
	# The marker: fill text on a gold tag, pulsing between full and 35% in two steps.
	var marker := UiBadge.new()
	autofree(marker)
	assert_eq(marker.text_colour(), _c(&"fill"), "the marker's text")
	assert_eq(marker.tag_colour(), _c(&"gold"), "a gold tag")
	var seen: Dictionary[Color, bool] = {}
	for i: int in 40:
		marker.advance(UiBadge.PULSE_SECONDS / 20.0)
		seen[marker.tag_colour()] = true
	assert_eq(seen.size(), 2, "two steps")
	assert_true(seen.has(_c(&"gold")), "full")
	assert_true(seen.has(_c(&"fill").lerp(_c(&"gold"), 0.35)), "and 35%")


# --- R6 ------------------------------------------------------------------------


## What a bar of [param rect] paints at [param fraction] and [param step]: each rectangle and
## its colour, in order.
func _strokes(
	rect: Rect2, fraction: float, colour: Color, step: int, thin: bool = false
) -> Array[Array]:
	var rects: Array[Rect2] = []
	var colours: PackedColorArray = []
	UiBar.strokes(rect, fraction, colour, step, thin, rects, colours)
	var made: Array[Array] = []
	for i: int in rects.size():
		made.append([rects[i], colours[i]])
	return made


func _bands(strokes: Array[Array], band: Color) -> Array[Rect2]:
	var made: Array[Rect2] = []
	for stroke: Array in strokes:
		var colour: Color = stroke[1]
		var rect: Rect2 = stroke[0]
		if colour == band:
			made.append(rect)
	return made


## Where the whole bands among [param bands] start on the row [param y], left to right.
func _band_starts(bands: Array[Rect2], y: float) -> Array[float]:
	var made: Array[float] = []
	for piece: Rect2 in bands:
		if piece.position.y == y and piece.size.x == 2.0:
			made.append(piece.position.x)
	made.sort()
	return made


func test_r6_a_bar_is_light_in_a_tube() -> void:
	var rect := Rect2(0, 0, 102, 8)
	var inner: Rect2 = rect.grow(-1.0)
	var light: Color = _c(&"knight")
	var band: Color = light.lerp(_c(&"white"), 0.34)
	var half: Array[Array] = _strokes(rect, 0.5, light, 0)
	assert_eq(half[0], [rect, _c(&"edge")], "an edge border")
	assert_eq(half[1], [inner, _c(&"mid")], "a mid track")
	assert_eq(half[2], [Rect2(1, 1, 50, 6), light], "the fill in its colour")
	assert_eq(half[-1], [Rect2(50, 1, 1, 6), _c(&"white")], "a white leading edge at its end")
	# The shimmer: slanted bands 2 wide every 16, inside the fill.
	var bands: Array[Rect2] = _bands(half, band)
	assert_gt(bands.size(), 6, "bands of white at 34% over the fill")
	var fill_rect := Rect2(1, 1, 50, 6)
	var rows: Dictionary[float, bool] = {}
	for piece: Rect2 in bands:
		assert_true(fill_rect.encloses(piece), "a band %s stays in the fill" % piece)
		assert_eq(piece.size.y, 1.0, "a row at a time")
		assert_lte(piece.size.x, 2.0, "2 wide")
		rows[piece.position.y] = true
	assert_eq(rows.size(), 6, "on every row of the fill")
	var bottom: Array[float] = _band_starts(bands, 6.0)
	var above: Array[float] = _band_starts(bands, 5.0)
	assert_eq(bottom[2] - bottom[1], 16.0, "every 16")
	assert_eq(above[1] - bottom[1], 1.0, "slanted: a pixel over, a row up")
	# A step slides them 2 pixels; 8 steps bring them round.
	var next: Array[Rect2] = _bands(_strokes(rect, 0.5, light, 1), band)
	assert_true(_band_starts(next, 6.0).has(bottom[1] + 2.0), "a step slides a band 2 pixels")
	assert_eq(_strokes(rect, 0.5, light, 8), half, "8 steps are one spacing")
	assert_ne(_strokes(rect, 0.5, light, 4), half)
	# No leading edge at 0 or when full; nothing but the tube at 0.
	assert_eq(_strokes(rect, 0.0, light, 0), [[rect, _c(&"edge")], [inner, _c(&"mid")]], "at 0")
	var full: Array[Array] = _strokes(rect, 1.0, light, 0)
	assert_eq(full[2], [inner, light] as Array, "full")
	assert_eq(_bands(full, _c(&"white")), [] as Array[Rect2], "full: no leading edge")
	assert_gt(_bands(full, band).size(), 6, "full: it shimmers")
	# The thin bar: the experience line.
	var line := Rect2(0, 0, 100, 3)
	assert_eq(
		_strokes(line, 0.25, _c(&"bone"), 3, true),
		[[line, _c(&"mid")], [Rect2(0, 0, 25, 3), _c(&"bone")]],
		"thin: bone on mid, no border, no edge, no shimmer"
	)
	var thin := UiBar.new()
	thin.thin = true
	autofree(thin)
	assert_eq(thin.custom_minimum_size.y, 3.0, "thin: 3 pixels")
	thin.thin = false
	assert_eq(thin.custom_minimum_size.y, 6.0, "no longer thin: the height it was made with")
	thin.thin = true
	assert_eq(thin.fill, &"bone", "a bar given no colour is bone")
	# The clock: a step each 0.2 s, and a bar redraws only on a step, its fraction or its colour.
	var before: int = UiBar.step()
	for i: int in 400:
		if UiBar.step() != before:
			break
		UiBar.tick(0.001)
	before = UiBar.step()
	UiBar.tick(0.19)
	assert_eq(UiBar.step(), before, "a step lasts 0.2 s")
	UiBar.tick(0.02)
	assert_eq(UiBar.step(), (before + 1) % 8, "then the next")
	# The game moves the clock: a frame of the UI layer is a tick.
	var main: Main = _main(ROOM_SMALL)
	UiBar.tick(0.05)
	before = UiBar.step()
	main.ui.advance(0.2)
	assert_eq(UiBar.step(), (before + 1) % 8, "UiRoot.advance moves the shimmer on")
	main.free()
	var holder := VBoxContainer.new()
	holder.size = Vector2(120, 80)
	_themed(holder)
	var shown := UiBar.new(&"knight")
	shown.fraction = 0.5
	var empty := UiBar.new(&"knight")
	var hidden := UiBar.new(&"knight")
	hidden.fraction = 0.5
	hidden.visible = false
	var slim := UiBar.new()
	slim.thin = true
	slim.fraction = 0.5
	for bar: UiBar in [shown, empty, hidden, slim]:
		holder.add_child(bar)
	await _frames()
	var drawn: Dictionary[UiBar, int] = {}
	for bar: UiBar in [shown, empty, hidden, slim]:
		drawn[bar] = bar.draws
	assert_gt(shown.draws, 0, "a bar is drawn")
	var steps: int = 0
	var last: int = UiBar.step()
	for frame: int in 120:
		UiBar.tick(1.0 / 60.0)
		if UiBar.step() != last:
			last = UiBar.step()
			steps += 1
		await get_tree().process_frame
	await _frames()
	assert_between(steps, 9, 10, "2 seconds are 10 steps")
	assert_eq(shown.draws - drawn[shown], steps, "5 redraws a second")
	assert_eq(empty.draws - drawn[empty], 0, "none when empty")
	assert_eq(hidden.draws - drawn[hidden], 0, "none when hidden")
	assert_eq(slim.draws - drawn[slim], 0, "none for the thin bar")
	var settled: int = shown.draws
	shown.fraction = 0.5
	shown.fill = &"knight"
	await _frames()
	assert_eq(shown.draws, settled, "nothing changed: no redraw")
	shown.fraction = 0.6
	await _frames()
	assert_eq(shown.draws, settled + 1, "its fraction")
	shown.fill = &"mage"
	await _frames()
	assert_eq(shown.draws, settled + 2, "its colour")


# --- R7 ------------------------------------------------------------------------


func test_r7_tips_tabs_and_scroll_bars() -> void:
	var theme: Theme = UiTheme.theme()
	assert_eq(theme.get_color(&"font_color", &"TooltipLabel"), _c(&"bone"), "a tooltip's text")
	for type: StringName in [&"TabBar", &"TabContainer"]:
		var rest: StyleBoxFlat = _flat(type, &"tab_unselected")
		assert_eq(
			[rest.bg_color, rest.border_color], [_c(&"fill"), _c(&"edge")], "%s at rest" % type
		)
		assert_eq(
			theme.get_color(&"font_unselected_color", type), _c(&"soft"), "%s: soft text" % type
		)
		var over: StyleBoxFlat = _flat(type, &"tab_hovered")
		assert_eq(over.bg_color, _c(&"mid"), "%s under the mouse" % type)
		assert_eq(theme.get_color(&"font_hovered_color", type), _c(&"bone"), "%s: bone text" % type)
		var open: UiTheme.PanelBox = theme.get_stylebox(&"tab_selected", type) as UiTheme.PanelBox
		assert_not_null(open, "%s: the open tab's box" % type)
		if open != null:
			assert_eq(open.fill, _c(&"fill"), "%s: the open one is fill" % type)
			assert_eq(open.top, _c(&"gold"), "%s: a gold line along its top" % type)
			assert_false(open.marked, "%s: no corner marks" % type)
			assert_eq(
				open.get_margin(SIDE_LEFT),
				rest.get_margin(SIDE_LEFT),
				"%s: padded as the others" % type
			)
			assert_eq(open.get_margin(SIDE_TOP), rest.get_margin(SIDE_TOP))
		assert_eq(
			theme.get_color(&"font_selected_color", type), _c(&"gold"), "%s: gold text" % type
		)
		assert_eq(theme.get_color(&"font_disabled_color", type), _c(&"faint"), "%s: off" % type)
	assert_eq(_flat(&"VScrollBar", &"scroll").bg_color, _c(&"fill"), "a scroll bar's track")
	assert_eq(_flat(&"VScrollBar", &"grabber").bg_color, _c(&"faint"), "its grabber")
	assert_eq(_flat(&"VScrollBar", &"grabber_highlight").bg_color, _c(&"soft"), "under the mouse")
	assert_eq(_flat(&"VScrollBar", &"grabber_pressed").bg_color, _c(&"bone"), "held")
