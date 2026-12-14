extends MainFixture
## Spec 203, the UI's pieces made calm: a plain plate and a lifted window, a button's five looks
## and its answer to the mouse, a quiet button, a still bar that glints, a tooltip that fades in,
## and tabs and scroll bars to match.

const CLEAR: Color = Color(0, 0, 0, 0)
const RICH: int = 10_000_000


func _named_colour(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## A control under the UI's theme, in the tree.
func _themed(made: Control) -> Control:
	var holder := Control.new()
	holder.theme = UiTheme.theme()
	add_child_autofree(holder)
	holder.add_child(made)
	return made


## Buttons in a column under the theme, drawn once.
func _buttons(made: Array[UiButton]) -> void:
	var holder := VBoxContainer.new()
	_themed(holder)
	for button: UiButton in made:
		holder.add_child(button)
	await _frames()


func _assert_look(button: UiButton, look: Array[Color], what: String) -> void:
	assert_eq([button.plate_drawn, button.border_drawn, button.text_drawn], look, what)


func _hover(button: UiButton, on: bool) -> void:
	button.notification(Control.NOTIFICATION_MOUSE_ENTER if on else Control.NOTIFICATION_MOUSE_EXIT)


func _left(button: UiButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	button._gui_input(event)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_plate_is_plain_and_a_window_lifted() -> void:
	var theme: Theme = UiTheme.theme()
	var rect := Rect2(10, 20, 100, 50)
	var plates: Dictionary[StringName, StringName] = {
		UiTheme.FRAME: &"panel", UiTheme.TIP: &"panel", &"TooltipPanel": &"panel"
	}
	for type: StringName in plates:
		var plate: UiTheme.PanelBox = theme.get_stylebox(&"panel", type) as UiTheme.PanelBox
		assert_not_null(plate, "%s: a panel box" % type)
		if plate == null:
			continue
		assert_eq(
			[plate.fill, plate.edge],
			[_named_colour(&"fill"), _named_colour(&"edge")],
			"%s: fill, edge" % type
		)
		assert_eq(plate.marks(rect), [] as Array[Rect2], "%s: no corner marks" % type)
		assert_eq(plate.shadow_rect(rect), Rect2(), "%s: no shadow" % type)
	assert_eq(theme.get_stylebox(&"panel", UiTheme.FRAME).get_margin(SIDE_LEFT), 1.0, "one pixel")
	assert_eq(
		(theme.get_stylebox(&"panel", UiTheme.FRAME) as UiTheme.PanelBox).outline_rect(rect),
		Rect2(),
		"a frame's plate: no outer line"
	)
	var tip: UiTheme.PanelBox = theme.get_stylebox(&"panel", UiTheme.TIP) as UiTheme.PanelBox
	assert_eq(tip.outline, Color.BLACK, "a tooltip: a black line")
	assert_eq(tip.outline_rect(rect), Rect2(9, 19, 102, 52), "one pixel outside its border")
	# The window in front: the top left mark alone, the black line and the shadow under it.
	var front: UiTheme.PanelBox = theme.get_stylebox(&"panel", UiTheme.WINDOW) as UiTheme.PanelBox
	var back: UiTheme.PanelBox = (
		theme.get_stylebox(&"panel", UiTheme.WINDOW_BACK) as UiTheme.PanelBox
	)
	assert_not_null(back, "a window not in front has its own look")
	for box: UiTheme.PanelBox in [front, back]:
		var what: String = "front" if box == front else "back"
		assert_eq(
			[box.fill, box.edge],
			[_named_colour(&"fill"), _named_colour(&"edge")],
			"%s: fill, edge" % what
		)
		assert_eq(box.outline, Color.BLACK, "%s: a black line" % what)
		assert_eq(box.outline_rect(rect), Rect2(9, 19, 102, 52), "%s: all round" % what)
		assert_eq(box.shadow, Color(0, 0, 0, 0.45), "%s: a shadow, black at 45%%" % what)
		assert_eq(box.shadow_rect(rect), Rect2(10, 71, 100, 3), "%s: under the line" % what)
		assert_eq(box.get_margin(SIDE_TOP), 1.0, "%s: nothing moves inside" % what)
	assert_eq(front.lit, _named_colour(&"bone"), "the mark is bone")
	assert_eq(
		front.marks(rect),
		[Rect2(10, 20, 4, 1), Rect2(10, 20, 1, 4)] as Array[Rect2],
		"the top left mark, 4 pixels along each side; none at the bottom right"
	)
	assert_eq(back.marks(rect), [] as Array[Rect2], "the window behind: no mark")
	# The title bar and the title.
	var window: UiWindow = UiWindow.new(&"r1", "A window", Control.new())
	_themed(window)
	assert_same(window.get_theme_stylebox(&"panel"), front, "a window wears the front look")
	var bar: StyleBoxFlat = window.title_bar.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(bar.bg_color, _named_colour(&"fill"), "the title bar is fill")
	assert_eq(bar.border_color, _named_colour(&"edge"), "with an edge line")
	assert_eq(
		[bar.border_width_bottom, bar.border_width_top, bar.border_width_left],
		[1, 0, 0],
		"under it"
	)
	assert_eq(_colour(window.title_label), _named_colour(&"bone"), "the title is bone")
	assert_eq(window.title_label.get_theme_font(&"font"), UiText.font(true), "and bold")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_button_has_five_looks() -> void:
	var rest := UiButton.new("Rest")
	var under := UiButton.new("Under")
	var chosen := UiButton.new("Chosen")
	chosen.lit = true
	var offering := UiButton.new("Buy")
	offering.offers = true
	var both := UiButton.new("Both")
	both.lit = true
	both.offers = true
	var off := UiButton.new("Off")
	off.disabled = true
	var everything: Array[UiButton] = [rest, under, chosen, offering, both, off]
	await _buttons(everything)
	_hover(under, true)
	under.advance(UiButton.EASE_SECONDS)
	_hover(offering, true)
	offering.advance(UiButton.EASE_SECONDS)
	await _frames()
	_assert_look(
		rest, [_named_colour(&"fill"), _named_colour(&"edge"), _named_colour(&"bone")], "at rest"
	)
	_assert_look(
		under,
		[_named_colour(&"mid"), _named_colour(&"soft"), _named_colour(&"bone")],
		"under the mouse"
	)
	_assert_look(
		chosen, [_named_colour(&"mid"), _named_colour(&"edge"), _named_colour(&"bone")], "chosen"
	)
	_assert_look(
		both,
		[_named_colour(&"fill"), _named_colour(&"gold"), _named_colour(&"gold")],
		"chosen and offering: offering"
	)
	_assert_look(
		off, [_named_colour(&"fill"), _named_colour(&"edge"), _named_colour(&"faint")], "off"
	)
	_assert_look(
		offering,
		[_named_colour(&"mid"), _named_colour(&"gold_hot"), _named_colour(&"gold_hot")],
		"offering, under"
	)
	_hover(offering, false)
	offering.advance(UiButton.EASE_SECONDS)
	await _frames()
	_assert_look(
		offering,
		[_named_colour(&"fill"), _named_colour(&"gold"), _named_colour(&"gold")],
		"offering"
	)
	# The chosen line: 2 bone pixels along the bottom, inside the border.
	assert_eq(
		chosen.band_drawn, Rect2(1, chosen.size.y - 3, chosen.size.x - 2, 2), "chosen: the line"
	)
	for button: UiButton in [rest, under, offering, both, off]:
		assert_false(button.band_drawn.has_area(), "%s: no line" % button.text)
	# Off: dashed 2 on 2 off.
	assert_eq(off.dashes_drawn, UiButton.gaps(off.size).size(), "off: dashed")
	assert_gt(off.dashes_drawn, 8, "all round")
	for button: UiButton in [rest, under, chosen, offering, both]:
		assert_eq(button.dashes_drawn, 0, "%s: a whole border" % button.text)
	# The plain weight, and no lit gold left in the theme.
	assert_eq(
		rest.name_rect().size.x, UiText.width("Rest") - UiText.SPACING, "a button's text is plain"
	)
	assert_false(UiButton.new().has_method(&"band_colour"), "the gold band is gone")
	# A caller's text colour (the area's name, soft) is the colour drawn.
	var tinted := UiButton.new("Area")
	await _buttons([tinted] as Array[UiButton])
	WindowText.set_colour(tinted, UiColours.SOFT)
	await _frames()
	assert_eq(tinted.text_drawn, _named_colour(&"soft"), "a caller's colour is drawn")
	assert_eq(tinted.plate_drawn.a, 1.0, "painted over the engine's own text")
	assert_false(tinted.has_theme_color_override(&"font_color"), "no override for the engine")
	var counted: int = WindowText.changes
	WindowText.set_colour(tinted, UiColours.SOFT)
	assert_eq(WindowText.changes, counted, "the same colour again is no change")
	WindowText.set_colour(tinted, &"")
	assert_eq(WindowText.changes, counted + 1, "a cleared colour is a change")
	await _frames()
	assert_eq(tinted.text_drawn, _named_colour(&"bone"), "cleared: the look's colour")
	var hushed := UiButton.new("Hush")
	hushed.quiet = true
	await _buttons([hushed] as Array[UiButton])
	WindowText.set_colour(hushed, UiColours.FAINT)
	await _frames()
	assert_false(hushed.has_theme_color_override(&"font_color"), "a quiet button: no override")
	assert_eq(hushed.text_drawn, _named_colour(&"faint"), "a quiet button draws the colour given")
	var note := DefeatNoteView.new()
	_themed(note)
	var texts: Array[String] = ["Go"]
	var lines: Array[String] = ["A line"]
	note.show_note(lines, texts, [false] as Array[bool], &"faint", 400.0, 100.0)
	note.visible = true
	await _frames()
	var going: UiButton = note.buttons[0]
	assert_eq(going.text_drawn, _named_colour(&"faint"), "a fading note's button: its fade")
	assert_eq(going.plate_drawn.a, 1.0, "painted over the engine's own text")
	assert_false(going.has_theme_color_override(&"font_color"), "no override for the engine")
	note.show_note(lines, texts, [false] as Array[bool], &"", 400.0, 100.0)
	await _frames()
	assert_eq(going.text_drawn, _named_colour(&"gold"), "the fade over: it offers")
	var main_area: Main = _main(ROOM_LARGE)
	await _frames()
	var area: UiButton = main_area.hud.place_panel.area_button
	assert_eq(area.text_drawn, _named_colour(&"soft"), "the place's area name: soft, as drawn")
	assert_eq(area.plate_drawn.a, 0.0, "a quiet button on the place plate: no plate at rest")
	main_area.free()
	# The shop's buy and the roster's recruit offer while the party can pay.
	var main: Main = _main(ROOM_LARGE)
	main.simulation.party.gold = 0
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	var shop: ShopWindow = main.ui.windows.window(ShopWindow.ID).content as ShopWindow
	await _frames()
	var row: ShopRow = shop.rows[0]
	assert_true(row.buy_button.disabled, "setup: short of gold")
	assert_false(row.buy_button.offers, "short: Buy does not offer")
	main.simulation.party.gold = RICH
	_frame(main, 0)
	await _frames()
	assert_false(row.buy_button.disabled, "setup: rich")
	assert_true(row.buy_button.offers, "rich: Buy offers")
	assert_false(row.buy_button.lit, "and is not chosen")
	assert_eq(row.buy_button.border_drawn, _named_colour(&"gold"), "drawn gold")
	var card: RosterCard = RosterCard.for_recruit(&"bard", 300.0)
	_themed(card)
	card.show_recruit(Vector2i(5, 0), false)
	assert_false(card.recruit_button.offers, "short: Recruit does not offer")
	card.show_recruit(Vector2i.ZERO, true)
	assert_true(card.recruit_button.offers, "can pay: Recruit offers")
	assert_false(card.recruit_button.lit, "and is not chosen")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_quiet_button_has_no_box() -> void:
	var rest := UiButton.new("Rest")
	var under := UiButton.new("Under")
	var chosen := UiButton.new("Chosen")
	chosen.lit = true
	var off := UiButton.new("Off")
	off.disabled = true
	var pictured := UiButton.new("Shop")
	pictured.icon = UiIcon.picture(&"artifact")
	pictured.lit = true
	var plain := UiButton.new("Shop")
	plain.icon = pictured.icon
	plain.lit = true
	var everything: Array[UiButton] = [rest, under, chosen, off, pictured, plain]
	for button: UiButton in everything:
		button.quiet = button != plain
	await _buttons(everything)
	_hover(under, true)
	under.advance(UiButton.EASE_SECONDS)
	await _frames()
	_assert_look(rest, [CLEAR, CLEAR, _named_colour(&"soft")], "at rest")
	_assert_look(under, [_named_colour(&"mid"), CLEAR, _named_colour(&"bone")], "under the mouse")
	_assert_look(chosen, [CLEAR, CLEAR, _named_colour(&"bone")], "chosen")
	_assert_look(off, [CLEAR, CLEAR, _named_colour(&"faint")], "off")
	assert_eq(off.dashes_drawn, 0, "off: no dashes")
	var text: Rect2 = chosen.name_rect()
	assert_eq(
		chosen.band_drawn,
		Rect2(text.position.x, chosen.size.y - 4, text.size.x, 2),
		"chosen: a 2-pixel line as wide as the text, 2 above the bottom"
	)
	assert_gt(text.size.x, 10.0, "setup: the text has a width")
	var beside: Rect2 = pictured.icon_rect().merge(pictured.name_rect())
	assert_true(pictured.icon_rect().has_area(), "setup: an icon beside the text")
	assert_eq(
		pictured.band_drawn,
		Rect2(beside.position.x, pictured.size.y - 4, beside.size.x, 2),
		"with an icon: under the icon and the text"
	)
	for button: UiButton in [rest, under, off]:
		assert_false(button.band_drawn.has_area(), "%s: no line" % button.text)
	# Padded and sized as an ordinary button.
	assert_eq(pictured.size, plain.size, "the same size as an ordinary button")
	assert_ne(pictured.band_drawn, plain.band_drawn, "setup: the ordinary one's line is its own")
	assert_eq(pictured.name_rect(), plain.name_rect(), "its text in the same place")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_button_answers_the_mouse() -> void:
	var button := UiButton.new("Ease", "E")
	var off := UiButton.new("Off")
	off.disabled = true
	await _buttons([button, off] as Array[UiButton])
	var rest: Array[Color] = [
		_named_colour(&"fill"), _named_colour(&"edge"), _named_colour(&"bone")
	]
	var over: Array[Color] = [_named_colour(&"mid"), _named_colour(&"soft"), _named_colour(&"bone")]
	var half: Array[Color] = []
	for i: int in 3:
		half.append(rest[i].lerp(over[i], 0.5))
	assert_false(button.is_processing(), "at rest: no work in a frame")
	_assert_look(button, rest, "0 s")
	# In.
	_hover(button, true)
	assert_true(button.is_processing(), "easing: it works in a frame")
	button.set_process(false)  # the test moves the ease itself
	await _frames()
	_assert_look(button, rest, "in, 0 s")
	button.advance(UiButton.EASE_SECONDS / 2.0)
	await _frames()
	_assert_look(button, half, "in, 0.04 s: half way")
	button.advance(UiButton.EASE_SECONDS / 2.0)
	await _frames()
	_assert_look(button, over, "in, 0.08 s")
	assert_false(button.is_processing(), "eased: no work in a frame")
	# Out.
	_hover(button, false)
	button.set_process(false)
	await _frames()
	_assert_look(button, over, "out, 0 s")
	button.advance(UiButton.EASE_SECONDS / 2.0)
	await _frames()
	_assert_look(button, half, "out, 0.04 s: half way")
	button.advance(UiButton.EASE_SECONDS / 2.0)
	await _frames()
	_assert_look(button, rest, "out, 0.08 s")
	assert_false(button.is_processing(), "back at rest: no work in a frame")
	# Held: the content sinks a pixel, and comes back on release.
	assert_eq(button.sunk_drawn, 0, "not held")
	var key_at: Rect2 = button.key_rect()
	_left(button, true)
	await _frames()
	assert_eq(button.sunk_drawn, 1, "held: a pixel lower")
	_left(button, false)
	await _frames()
	assert_eq(button.sunk_drawn, 0, "released: back")
	assert_eq(button.key_rect(), key_at, "nothing laid out moves")
	# A draw measures no text: the widths are kept until the text changes.
	var measured: int = UiButton.measures
	for i: int in 4:
		_hover(button, i % 2 == 0)
		button.advance(UiButton.EASE_SECONDS / 2.0)
		await _frames()
	assert_eq(UiButton.measures, measured, "redrawn as it eases: nothing measured")
	button.text = "Eased"
	await _frames()
	assert_eq(UiButton.measures, measured + 1, "a new text: measured once")
	_hover(button, false)
	button.advance(UiButton.EASE_SECONDS)
	await _frames()
	# Quiet frames draw nothing.
	var drawn: Array[int] = [0]
	button.draw.connect(func() -> void: drawn[0] += 1)
	for frame: int in 30:
		await get_tree().process_frame
	assert_eq(drawn[0], 0, "30 quiet frames: no draw")
	# A disabled button neither eases nor sinks.
	_hover(off, true)
	assert_false(off.is_processing(), "off: no ease")
	_left(off, true)
	await _frames()
	_assert_look(
		off,
		[_named_colour(&"fill"), _named_colour(&"edge"), _named_colour(&"faint")],
		"off, under the mouse"
	)
	assert_eq(off.sunk_drawn, 0, "off: not sunk")
	_left(off, false)


# --- R5 ------------------------------------------------------------------------


func test_r5_a_bare_key_is_faint() -> void:
	var bare := UiButton.new("Camp", "U")
	var capped := UiButton.new("Camp", "U")
	capped.key_cap = true
	await _buttons([bare, capped] as Array[UiButton])
	assert_eq(bare.key_drawn, "U", "setup: the key is drawn")
	assert_eq(bare.key_colour, _named_colour(&"faint"), "without a cap: faint")
	assert_false(bare.cap_drawn.has_area(), "and no cap")
	assert_eq(capped.key_colour, _named_colour(&"soft"), "in a cap: soft, as it was")
	assert_eq(
		[capped.cap_edge, capped.cap_fill],
		[_named_colour(&"edge"), _named_colour(&"fill")],
		"on fill, edged"
	)
	assert_eq(capped.cap_drawn.end.y - capped.cap_face.end.y, 2.0, "two pixels of it below")


# --- R6 ------------------------------------------------------------------------


func _strokes(rect: Rect2, fraction: float, colour: Color, glint_at: float = -1.0) -> Array[Array]:
	var rects: Array[Rect2] = []
	var colours: PackedColorArray = []
	UiBar.strokes(
		rect, fraction, colour, glint_at, rect.size.y <= UiBar.THIN_HEIGHT, rects, colours
	)
	var made: Array[Array] = []
	for i: int in rects.size():
		made.append([rects[i], colours[i]])
	return made


## The glint's strokes among [param strokes]: those of the colour a glint is over [param light].
func _glints(strokes: Array[Array], light: Color) -> Array[Rect2]:
	var made: Array[Rect2] = []
	for stroke: Array in strokes:
		var colour: Color = stroke[1]
		var rect: Rect2 = stroke[0]
		if colour == light.lerp(_named_colour(&"white"), 0.6):
			made.append(rect)
	return made


func test_r6_a_bar_is_still_until_it_glints() -> void:
	var rect := Rect2(0, 0, 100, 6)
	var light: Color = _named_colour(&"knight")
	var mid: Color = _named_colour(&"mid")
	var white: Color = _named_colour(&"white")
	assert_eq(
		_strokes(rect, 0.5, light),
		[[rect, mid], [Rect2(0, 0, 50, 6), light], [Rect2(49, 0, 1, 6), white]],
		"half: a mid track, no border, the fill, a white leading edge; no band"
	)
	assert_eq(
		_strokes(rect, 0.001, light),
		[[rect, mid], [Rect2(0, 0, 1, 6), light], [Rect2(0, 0, 1, 6), white]],
		"a sliver: one whole pixel"
	)
	assert_eq(_strokes(rect, 0.0, light), [[rect, mid]], "empty: the track alone")
	assert_eq(
		_strokes(rect, 1.0, light), [[rect, mid], [rect, light]], "full: no leading edge, no band"
	)
	assert_eq(
		_strokes(rect, 0.333, light)[1], [Rect2(0, 0, 33, 6), light], "whole pixels from the left"
	)
	var line := Rect2(0, 0, 100, 3)
	assert_eq(
		_strokes(line, 0.25, _named_colour(&"bone"), 0.5),
		[[line, mid], [Rect2(0, 0, 25, 3), _named_colour(&"bone")]],
		"the thin bar as it was: no edge, no glint"
	)
	var script_constants: Dictionary = (UiBar as Script).get_script_constant_map()
	for gone: String in ["BAND_WIDE", "BAND_EVERY", "BAND_SHARE"]:
		assert_false(script_constants.has(gone), "%s is gone" % gone)
	assert_false(UiBar.new().has_method(&"shimmers"), "shimmers() is gone")
	# A glint's band: 3 pixels of white at 60% over the fill, from its left to its leading edge.
	assert_eq(_glints(_strokes(rect, 0.5, light, 0.0), light), [Rect2(0, 0, 3, 6)], "at 0")
	assert_eq(_glints(_strokes(rect, 0.5, light, 0.5), light), [Rect2(24, 0, 3, 6)], "half way")
	assert_eq(_glints(_strokes(rect, 0.5, light, 1.0), light), [Rect2(47, 0, 3, 6)], "at the end")
	assert_eq(_strokes(rect, 0.5, light, 1.0)[-1], [Rect2(49, 0, 1, 6), white], "edge on top")
	# draw_bar takes where a glint is last, and paints the strokes above, the band among them.
	var canvas := Control.new()
	_themed(canvas)
	canvas.draw.connect(func() -> void: UiBar.draw_bar(canvas, rect, 0.5, light, light, light, 0.5))
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	canvas.queue_redraw()
	await _frames()
	UiBar.recording = false
	var painted: Array[Array] = []
	for i: int in UiBar.painted.size():
		painted.append([UiBar.painted[i], UiBar.painted_colours[i]])
	assert_eq(painted, _strokes(rect, 0.5, light, 0.5), "draw_bar paints the strokes, glint too")
	assert_eq(_glints(painted, light), [Rect2(24, 0, 3, 6)] as Array[Rect2], "the band painted")
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	# Still: 2 s of the clock draws a filled bar no more than once.
	var holder := VBoxContainer.new()
	holder.size = Vector2(120, 40)
	_themed(holder)
	var bar := UiBar.new(&"knight")
	bar.fraction = 0.5
	holder.add_child(bar)
	await _frames()
	assert_false(bar.is_processing(), "a still bar does no work in a frame")
	var settled: int = bar.draws
	for frame: int in 120:
		UiBar.tick(1.0 / 60.0)
		await get_tree().process_frame
	assert_lte(bar.draws - settled, 1, "2 s on screen: drawn no more than once")
	bar.fraction = 0.6
	await _frames()
	assert_eq(bar.draws, settled + 1, "its fraction changes: drawn")
	# A glint: drawn while it crosses, then gone.
	settled = bar.draws
	bar.glint()
	assert_true(bar.is_processing(), "a glint works in a frame")
	bar.set_process(false)  # the test moves it itself
	await _frames()
	assert_eq(bar.glint_place(), 0.0, "0 s: at the fill's left")
	assert_eq(bar.draws, settled + 1, "drawn as it starts")
	bar.advance(UiBar.GLINT_SECONDS / 2.0)
	await _frames()
	assert_eq(bar.glint_place(), 0.5, "0.2 s: half way")
	assert_eq(bar.draws, settled + 2, "drawn as it moves")
	bar.advance(UiBar.GLINT_SECONDS / 2.0)
	await _frames()
	assert_eq(bar.glint_place(), 1.0, "0.4 s: at the leading edge")
	bar.advance(1.0 / 60.0)
	await _frames()
	assert_lt(bar.glint_place(), 0.0, "then gone")
	assert_false(bar.is_processing(), "and no work in a frame")
	var after: int = bar.draws
	assert_eq(after, settled + 4, "one draw a step of the glint, one to take it away")
	for frame: int in 30:
		UiBar.tick(1.0 / 60.0)
		await get_tree().process_frame
	assert_eq(bar.draws, after, "still again")


# --- R7 ------------------------------------------------------------------------


func test_r7_a_tooltip_fades_in() -> void:
	assert_eq(UiTheme.TIP_PAD, Vector2i(8, 5), "more room")
	var holder := Control.new()
	holder.size = Vector2(400, 300)
	_themed(holder)
	var spot := Control.new()
	spot.position = Vector2(150, 150)
	spot.size = Vector2(20, 20)
	holder.add_child(spot)
	var tip := UiTip.new()
	holder.add_child(tip)
	tip.attach(spot, "Words.", "A title")
	assert_eq(tip.get_theme_stylebox(&"panel").get_margin(SIDE_LEFT), 9.0, "8 and the border")
	assert_eq(tip.get_theme_stylebox(&"panel").get_margin(SIDE_TOP), 6.0, "5 and the border")
	tip.set_process(false)  # the test moves it itself
	tip.point_at(spot.get_global_rect().get_center())
	tip.advance(UiTip.DELAY)
	assert_true(tip.visible, "shown after its rest")
	assert_eq(tip.modulate.a, 0.0, "0 s: clear")
	tip.advance(UiTip.FADE_SECONDS / 2.0)
	assert_almost_eq(tip.modulate.a, 0.5, 0.001, "0.04 s: half")
	tip.advance(UiTip.FADE_SECONDS / 2.0)
	assert_eq(tip.modulate.a, 1.0, "0.08 s: whole")
	assert_eq(tip.shown_title(), "A title", "setup: titled")
	assert_eq(_colour(tip.title_label), _named_colour(&"bone"), "a title with no colour is bone")
	assert_eq(tip.title_label.get_theme_font(&"font"), UiText.font(true), "bold")
	assert_eq(_colour(tip.card_kind), _named_colour(&"soft"), "a card's kind stays soft")
	tip.point_at(UiTip.NOWHERE)
	assert_false(tip.visible, "hidden at once")
	tip.point_at(spot.get_global_rect().get_center())
	tip.advance(UiTip.DELAY)
	assert_eq(tip.modulate.a, 1.0, "shown again at once: whole (spec 217 R2)")


# --- R8 ------------------------------------------------------------------------


func test_r8_tabs_and_scroll_bars_match() -> void:
	var theme: Theme = UiTheme.theme()
	var rect := Rect2(0, 0, 60, 20)
	for type: StringName in [&"TabBar", &"TabContainer"]:
		var open: UiTheme.LineBox = theme.get_stylebox(&"tab_selected", type) as UiTheme.LineBox
		var rest: UiTheme.LineBox = theme.get_stylebox(&"tab_unselected", type) as UiTheme.LineBox
		var over: UiTheme.LineBox = theme.get_stylebox(&"tab_hovered", type) as UiTheme.LineBox
		var off: UiTheme.LineBox = theme.get_stylebox(&"tab_disabled", type) as UiTheme.LineBox
		for box: UiTheme.LineBox in [open, rest, over, off]:
			assert_not_null(box, "%s: a quiet button's box" % type)
		if open == null or rest == null or over == null or off == null:
			continue
		assert_eq([rest.plate, rest.line], [CLEAR, CLEAR], "%s at rest: no box" % type)
		assert_eq([off.plate, off.line], [CLEAR, CLEAR], "%s off: no box" % type)
		assert_eq(
			[over.plate, over.line],
			[_named_colour(&"mid"), CLEAR],
			"%s under the mouse: mid" % type
		)
		assert_eq(
			[open.plate, open.line], [CLEAR, _named_colour(&"bone")], "%s open: a bone line" % type
		)
		var inset: float = open.get_margin(SIDE_LEFT)
		assert_eq(
			open.line_rect(rect),
			Rect2(inset, 16, 60 - 2.0 * inset, 2),
			"%s: 2 pixels under the text, 2 above the bottom" % type
		)
		assert_eq(open.get_margin(SIDE_LEFT), rest.get_margin(SIDE_LEFT), "padded alike")
		assert_eq(
			theme.get_color(&"font_selected_color", type), _named_colour(&"bone"), "%s: open" % type
		)
		assert_eq(
			theme.get_color(&"font_unselected_color", type),
			_named_colour(&"soft"),
			"%s: rest" % type
		)
		assert_eq(
			theme.get_color(&"font_hovered_color", type), _named_colour(&"bone"), "%s: under" % type
		)
		assert_eq(
			theme.get_color(&"font_disabled_color", type), _named_colour(&"faint"), "%s: off" % type
		)
		assert_eq(theme.get_font(&"font", type), UiText.font(), "%s: plain weight" % type)
	var grabbers: Dictionary[StringName, StringName] = {
		&"grabber": &"edge", &"grabber_highlight": &"faint", &"grabber_pressed": &"soft"
	}
	for item: StringName in grabbers:
		var grab: UiTheme.StripBox = theme.get_stylebox(item, &"VScrollBar") as UiTheme.StripBox
		assert_not_null(grab, "%s: a strip" % item)
		if grab == null:
			continue
		assert_eq(grab.colour, _named_colour(grabbers[item]), "%s: %s" % [item, grabbers[item]])
		assert_eq(grab.strip(Rect2(0, 10, 6, 40)).size, Vector2(3, 40), "%s: 3 wide" % item)
