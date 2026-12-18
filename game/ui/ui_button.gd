class_name UiButton
extends Button
## A button on the UI layer, never smaller than [constant UiTheme.BUTTON_HEIGHT] UI pixels tall,
## that draws itself: its plate, its border, its icon, its text in the plain weight and its key,
## in five looks ([method look_names]): at rest, under the mouse, chosen ([member lit], a toggle
## that is on: a [code]bone[/code] line along its bottom), offering ([member offers], something
## to take: gold) and off (a dashed border, [code]faint[/code] text). A [member quiet] button
## shares a plate with its neighbours and draws no box of its own. From at rest to under the
## mouse and back the colours ease over [constant EASE_SECONDS]; while the left button is held on
## it its content sinks a pixel. Only an easing button does work in a frame.
##
## A button that has a key shows it after its text in [code]faint[/code] ([code]Shop  U[/code]),
## or set apart in a small key cap when [member key_cap] is set, which [member key_corner] makes
## smaller and puts at the button's top right corner. [member key_corner] without a cap puts the
## bare letter there, [constant CORNER_INSET] pixels in from the top and the right (as the button
## bar's stacked buttons show theirs).

## The gap between the text and the key hint, in UI pixels.
const HINT_GAP: int = 8
## Space inside a key cap's edge, either side of its letter, in UI pixels.
const CAP_PAD: int = 2
## The gap between the text and a key cap.
const CAP_GAP: int = 5
## Space inside the edge of a key cap at the button's corner ([member key_corner]), either side of
## its letter and above it; its height, the edge two pixels thick below; and the least gap between
## it and the icon beside it.
const CORNER_PAD: int = 1
const CORNER_HEIGHT: int = UiText.CAP_HEIGHT + 2 * CORNER_PAD + 3
const CORNER_GAP: int = 1
## How far a bare letter at the corner stands in from the button's top and right edges, and the
## least gap between it and the icon beside it.
const CORNER_INSET: int = 2
const BARE_GAP: int = 3
## The line under a chosen button, in UI pixels tall: along its bottom inside the border, or,
## on a quiet button, under its text this far above its bottom.
const LIT_BAND: float = 2.0
const QUIET_LIFT: float = 2.0
## How long each dash of an off button's border is, and each gap between two.
const DASH: float = 2.0
## Seconds a button takes to ease from at rest to under the mouse, and back.
const EASE_SECONDS: float = 0.08
## How far a held button's content sinks, in UI pixels.
const SINK: int = 1
## An icon's tint on a button that is off.
const ICON_OFF: Color = Color(1, 1, 1, 0.4)
## Each look's plate, border and text, by name, at rest and under the mouse; &"" for a part
## not drawn. A quiet button has no box: its plate shows only under the mouse.
## Indexed as [constant LOOK_NAMES], so a draw reads it without building anything.
const LOOKS: Array[Array] = [
	[[&"fill", &"edge", &"bone"], [&"mid", &"soft", &"bone"]],
	[[&"mid", &"edge", &"bone"], [&"mid", &"soft", &"bone"]],
	[[&"fill", &"gold", &"gold"], [&"mid", &"gold_hot", &"gold_hot"]],
	[[&"fill", &"edge", &"faint"], [&"fill", &"edge", &"faint"]],
	[[&"", &"", &"soft"], [&"mid", &"", &"bone"]],
	[[&"", &"", &"bone"], [&"mid", &"", &"bone"]],
	[[&"", &"", &"faint"], [&"", &"", &"faint"]],
]
## Each look's name, in the order of [constant LOOKS].
const LOOK_NAMES: Array[StringName] = [
	&"rest", &"chosen", &"offers", &"off", &"quiet_rest", &"quiet_chosen", &"quiet_off"
]

## How many times a button has measured its text or key, every button together. A draw measures
## nothing: the widths are kept until the text or the key changes. Tests read it.
static var measures: int = 0

## The key that does what the button does, shown after its text; "" for none.
var key_hint: String = "":
	set(value):
		key_hint = value
		_fit()
## True to set the key apart in a small key cap, a dark box with an edge round the letter,
## two pixels of it below.
var key_cap: bool = false:
	set(value):
		key_cap = value
		_fit()
## True to put the key at the button's top right corner, for a button that is its icon over its
## name: a small cap over the button's own edge with [member key_cap], else the bare letter. The
## button is made wide enough that the icon in its middle stays clear of it.
var key_corner: bool = false:
	set(value):
		key_corner = value
		_fit()
## What the last draw put on the button for its key: the cap's box (no area with no cap), the
## face inside its edge, their colours, and the letter and its colour. Tests read them; a button
## that draws no key has neither.
var cap_drawn: Rect2 = Rect2()
var cap_face: Rect2 = Rect2()
var cap_edge: Color
var cap_fill: Color
var key_drawn: String = ""
var key_colour: Color
## What the last draw painted, for tests: the plate's and the border's colours (clear when not
## drawn), the text's colour, how far the content was sunk (0 or 1), a chosen button's line (no
## area unless chosen) and how many gaps were painted over the border of one that is off.
var plate_drawn: Color
var border_drawn: Color
var text_drawn: Color
var sunk_drawn: int = 0
var band_drawn: Rect2 = Rect2()
var dashes_drawn: int = 0
## True for a toggle that is on: it is drawn chosen until switched off.
var lit: bool = false:
	set(value):
		if lit != value:
			lit = value
			set_pressed_no_signal(value)
			queue_redraw()
## True for a button that gives the player something when pressed (buy, recruit, learn): drawn
## in gold, over [member lit].
var offers: bool = false:
	set(value):
		if offers != value:
			offers = value
			queue_redraw()
## True for a button that shares a plate with its neighbours (a tab, a button of the bar): no
## plate or border of its own.
var quiet: bool = false:
	set(value):
		if quiet != value:
			quiet = value
			queue_redraw()

## How far the look has eased from at rest (0) to under the mouse (1).
var _under: float = 0.0
## True while the mouse is over the button, and while the left button is held on it.
var _hovering: bool = false
var _held: bool = false
## True from the mouse's arrival or leaving until the look has eased to match.
var _easing: bool = false
## The UI colour a caller named for the text ([method set_text_colour]), empty for the look's.
var _ink: StringName = &""
## The text and key last measured, and their widths ([method _plain_width], [method _key_width]).
var _measured_text: String = ""
var _measured_width: float = 0.0
var _measured_key: String = ""
var _measured_key_width: float = 0.0


func _init(label_text: String = "", key: String = "") -> void:
	text = label_text
	theme_type_variation = UiTheme.UI_BUTTON
	# A toggle, so a lit button can be drawn pressed; a click never changes that by itself.
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size.y = UiTheme.BUTTON_HEIGHT
	key_hint = key


func _ready() -> void:
	toggled.connect(func(_on: bool) -> void: set_pressed_no_signal(lit))
	set_process(false)
	_fit()


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAW:
			_paint_box()
		NOTIFICATION_MOUSE_ENTER:
			_hovering = true
			_ease()
		NOTIFICATION_MOUSE_EXIT:
			_hovering = false
			_ease()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_hovering = false
				_held = false
				_under = 0.0
				_easing = false
				set_process(false)


func _gui_input(event: InputEvent) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	var held: bool = press.pressed and not disabled
	if held != _held:
		_held = held
		queue_redraw()


## Draws the text in the UI colour [param colour] while the button is on; an empty name gives the
## text back to the look. Returns whether the name changed. [method WindowText.set_colour] calls it.
func set_text_colour(colour: StringName) -> bool:
	if colour == _ink:
		return false
	_ink = colour
	queue_redraw()
	return true


## Moves the ease on by [param delta] seconds toward the look the mouse asks for, redrawing as it
## goes; when it arrives the button stops working in a frame. Called every frame while easing;
## tests call it.
func advance(delta: float) -> void:
	var goal: float = _goal()
	var step: float = delta / EASE_SECONDS
	_under = minf(_under + step, goal) if goal > _under else maxf(_under - step, goal)
	queue_redraw()
	if is_equal_approx(_under, goal):
		_under = goal
		_easing = false
		set_process(false)


## True while the left mouse button is held on the button (its content is drawn sunk).
func is_held() -> bool:
	return _held and not disabled


## The names of the look's plate, border and text colours, at rest or [param under] the mouse;
## [code]&""[/code] for a plate or border not drawn.
func look_names(under: bool) -> Array[StringName]:
	var made: Array[StringName] = []
	for part: int in 3:
		made.append(_part(_look_index(), under, part))
	return made


## Which of [constant LOOKS] the button wears, by name: off, offering (over chosen), chosen or at
## rest, each quiet or not.
func look() -> StringName:
	return LOOK_NAMES[_look_index()]


## Where the button's look is in [constant LOOKS]: off, offering (over chosen), chosen or at
## rest; a quiet button's three after the four ordinary ones, with no offering.
func _look_index() -> int:
	if disabled:
		return 6 if quiet else 3
	if quiet:
		return 5 if lit else 4
	if offers:
		return 2
	return 1 if lit else 0


## The name of [param part] (0 plate, 1 border, 2 text) of the look at [param index], at rest or
## [param under] the mouse.
func _part(index: int, under: bool, part: int) -> StringName:
	var pair: Array = LOOKS[index]
	var names: Array = pair[1 if under and not disabled else 0]
	return names[part]


## The look the mouse asks for: 1 under it, else 0; 0 for a button that is off.
func _goal() -> float:
	return 1.0 if _hovering and not disabled else 0.0


## Starts easing toward the look the mouse asks for, or, for a button that is off, takes it at
## once.
func _ease() -> void:
	if disabled:
		_under = 0.0
		queue_redraw()
		return
	if not is_equal_approx(_under, _goal()):
		_easing = true
		set_process(true)


## The colour of one part between at rest ([param from]) and under the mouse ([param to]) at
## [param share]: a part not drawn at one end is the other's colour, clear.
static func _between(from: StringName, to: StringName, share: float) -> Color:
	if from.is_empty() and to.is_empty():
		return Color(0, 0, 0, 0)
	var start: Color = (
		Color(UiColours.colour(to), 0.0) if from.is_empty() else UiColours.colour(from)
	)
	var end: Color = Color(UiColours.colour(from), 0.0) if to.is_empty() else UiColours.colour(to)
	if share <= 0.0:
		return start
	if share >= 1.0:
		return end
	return start.lerp(end, share)


## Paints the plate and the border (dashed when off). Called as the draw begins, before the
## [signal CanvasItem.draw] signal, so what a caller paints on the button from that signal (the
## shop's lines under a price) stays over the plate; [method _draw] then paints the rest.
func _paint_box() -> void:
	dashes_drawn = 0
	if disabled:
		_under = 0.0
		_held = false
	elif not _easing:
		# Turned on under the mouse: it takes the look at once.
		_under = _goal()
	var index: int = _look_index()
	var plate: Color = _between(_part(index, false, 0), _part(index, true, 0), _under)
	var border: Color = _between(_part(index, false, 1), _part(index, true, 1), _under)
	text_drawn = _between(_part(index, false, 2), _part(index, true, 2), _under)
	if _ink != &"" and not disabled:
		text_drawn = UiColours.colour(_ink)
	var whole := Rect2(Vector2.ZERO, size)
	border_drawn = border if border.a > 0.0 else Color(0, 0, 0, 0)
	plate_drawn = plate if plate.a > 0.0 else Color(0, 0, 0, 0)
	if border.a > 0.0:
		draw_rect(whole, border)
		if plate.a > 0.0:
			draw_rect(whole.grow(-1.0), plate)
	elif plate.a > 0.0:
		draw_rect(whole, plate)
	if not disabled and plate.a > 0.0 and size.x > 6:
		var rim: Color = UiColours.colour(UiColours.BONE)
		rim.a = plate.a * (0.05 + 0.10 * _under)
		draw_rect(Rect2(3, size.y - 2 if is_held() else 1.0, size.x - 6, 1), rim)
	if disabled and not quiet:
		for dash: Rect2 in gaps(size):
			draw_rect(dash, plate)
			dashes_drawn += 1


func _draw() -> void:
	cap_drawn = Rect2()
	cap_face = Rect2()
	key_drawn = ""
	band_drawn = Rect2()
	if lit and not disabled and (quiet or not offers):
		band_drawn = _band()
		draw_rect(band_drawn, UiColours.colour(UiColours.BONE))
	sunk_drawn = SINK if is_held() else 0
	var sunk := Vector2(0, sunk_drawn)
	if icon != null:
		var pictured: Rect2 = icon_rect()
		pictured.position += sunk
		draw_texture_rect(icon, pictured, false, ICON_OFF if disabled else Color.WHITE)
	if not text.is_empty():
		var line: Rect2 = name_rect()
		var baseline := Vector2(line.position.x, line.position.y + UiText.ASCENT) + sunk
		draw_string(
			UiText.font(), baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, text_drawn
		)
	_draw_key(sunk)


## The line under a chosen button: along its bottom inside the border, or on a quiet one under
## its text (and its icon beside the text).
func _band() -> Rect2:
	if not quiet:
		return Rect2(1.0, size.y - 1.0 - LIT_BAND, size.x - 2.0, LIT_BAND)
	var under: Rect2 = name_rect()
	var pictured: Rect2 = icon_rect()
	if pictured.has_area() and vertical_icon_alignment != VERTICAL_ALIGNMENT_TOP:
		under = pictured if not under.has_area() else under.merge(pictured)
	elif not under.has_area():
		under = pictured
	return Rect2(under.position.x, size.y - QUIET_LIFT - LIT_BAND, under.size.x, LIT_BAND)


func _draw_key(sunk: Vector2) -> void:
	if key_hint.is_empty():
		return
	var at: Rect2 = key_rect()
	key_drawn = key_hint
	if key_cap:
		key_colour = UiColours.colour(UiColours.FAINT if disabled else UiColours.SOFT)
		cap_edge = UiColours.colour(UiColours.EDGE)
		cap_fill = UiColours.colour(UiColours.FILL)
		at.position += sunk
		var pad: int = CORNER_PAD if key_corner else CAP_PAD
		cap_face = paint_cap(self, at, pad, key_hint, [cap_edge, cap_fill, key_colour])
		cap_drawn = at
		return
	key_colour = UiColours.colour(UiColours.FAINT)
	var letter := Vector2(at.position.x, at.position.y + UiText.ASCENT) + sunk
	draw_string(
		UiText.font(), letter, key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, key_colour
	)


## Paints [param key] in a key cap filling [param at] on [param on], [param pad] pixels either
## side of its letter, in [param colours] (its edge, its face, its letter): the edge all round, two
## pixels of it below, as a key stands off its board. Returns the face. Every key cap on the UI
## layer is painted here (a button's, a window's beside its title).
static func paint_cap(
	on: CanvasItem, at: Rect2, pad: int, key: String, colours: PackedColorArray
) -> Rect2:
	var face := Rect2(at.position + Vector2.ONE, at.size - Vector2(2, 3))
	on.draw_rect(at, colours[0])
	on.draw_rect(face, colours[1])
	var letter: Vector2 = at.position + Vector2(pad + 1, at.size.y - 3)
	on.draw_string(
		UiText.font(), letter, key, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, colours[2]
	)
	return face


## The gaps painted over the border of a button of [param button_size] that is off, so it reads
## dashed: [constant DASH] pixels on and as many off along each side, from its top left corner.
static func gaps(button_size: Vector2) -> Array[Rect2]:
	var made: Array[Rect2] = []
	var x: float = DASH
	while x + DASH <= button_size.x - 1.0:
		made.append(Rect2(x, 0.0, DASH, 1.0))
		made.append(Rect2(x, button_size.y - 1.0, DASH, 1.0))
		x += 2.0 * DASH
	var y: float = DASH
	while y + DASH <= button_size.y - 1.0:
		made.append(Rect2(0.0, y, 1.0, DASH))
		made.append(Rect2(button_size.x - 1.0, y, 1.0, DASH))
		y += 2.0 * DASH
	return made


## Where the key is drawn, in the button's own pixels: its cap when [member key_cap] is set (at
## the top right corner when [member key_corner] is), else the letter's line: at the corner, its
## capital [constant CORNER_INSET] pixels in from the top and the right. No area with no key.
func key_rect() -> Rect2:
	if key_hint.is_empty():
		return Rect2()
	var letter: float = _key_width()
	var top: float = floorf((size.y - UiText.LINE_HEIGHT) / 2.0)
	var right: float = size.x - get_theme_stylebox(&"normal").get_margin(SIDE_RIGHT)
	if not key_cap and key_corner:
		var inset: float = CORNER_INSET
		var over_capital: float = UiText.ASCENT - UiText.CAP_HEIGHT
		return Rect2(size.x - inset - letter, inset - over_capital, letter, UiText.LINE_HEIGHT)
	if not key_cap:
		return Rect2(right - letter, top, letter, UiText.LINE_HEIGHT)
	if key_corner:
		var small: float = letter + 2.0 * (CORNER_PAD + 1)
		return Rect2(size.x - small, 0.0, small, CORNER_HEIGHT)
	var wide: float = letter + 2.0 * (CAP_PAD + 1)
	return Rect2(right - wide, top - 2.0, wide, UiText.LINE_HEIGHT + 2.0)


## Where the icon is drawn, in the button's own pixels: at the left, in the middle or at the
## right, at the top or half way down, as its alignments say; no area with no icon.
func icon_rect() -> Rect2:
	if icon == null:
		return Rect2()
	var box: StyleBox = get_theme_stylebox(&"normal")
	var drawn: Vector2 = icon.get_size()
	var at := Vector2(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP))
	if icon_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		at.x = floorf((size.x - drawn.x) / 2.0)
	elif icon_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x = size.x - box.get_margin(SIDE_RIGHT) - drawn.x
	if vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
		at.y = floorf((size.y - drawn.y) / 2.0)
	return Rect2(at, drawn)


## Where the text's line is drawn, in the button's own pixels: under an icon at the top, else
## beside the icon (centred in what the icon leaves when the text is); no area with no text.
func name_rect() -> Rect2:
	if text.is_empty():
		return Rect2()
	var box: StyleBox = get_theme_stylebox(&"normal")
	var wide: float = _plain_width()
	var left: float = box.get_margin(SIDE_LEFT)
	var top: float = box.get_margin(SIDE_TOP)
	var room := Vector2(size.x - box.get_margin(SIDE_RIGHT), size.y - box.get_margin(SIDE_BOTTOM))
	var pictured: Rect2 = icon_rect()
	if pictured.has_area() and vertical_icon_alignment == VERTICAL_ALIGNMENT_TOP:
		top = pictured.end.y + get_theme_constant(&"h_separation")
	elif pictured.has_area() and icon_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		left = pictured.end.x + get_theme_constant(&"h_separation")
	elif pictured.has_area() and icon_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		room.x = pictured.position.x - get_theme_constant(&"h_separation")
	var at := Vector2(left, top + floorf((room.y - top - UiText.LINE_HEIGHT) / 2.0))
	if pictured.has_area() and vertical_icon_alignment == VERTICAL_ALIGNMENT_TOP:
		# Under an icon at the top the line starts a pixel under the icon, near where the
		# engine laid it.
		at.y = pictured.end.y + 1.0
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		at.x = left + floorf((room.x - left - wide) / 2.0)
	return Rect2(at, Vector2(wide, UiText.LINE_HEIGHT))


## The icon's, the text's and the hint's widths plus the padding: the least width that shows all.
## With the key at the corner ([member key_corner]) the icon stands over the text, so it is the
## wider of the text and the icon with the key's width clear at both its sides.
func hinted_width() -> int:
	var box: StyleBox = get_theme_stylebox(&"normal")
	var sides: int = int(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT))
	var inner: int = int(_text_width())
	if _cornered():
		var cap: int = UiText.width(key_hint) - UiText.SPACING
		cap += 2 * (CORNER_PAD + 1) + CORNER_GAP if key_cap else CORNER_INSET + BARE_GAP
		var pictured: int = icon.get_width() if icon != null else 0
		return maxi(inner + sides, pictured + 2 * cap)
	if icon != null:
		inner += (
			icon.get_width() + (get_theme_constant(&"h_separation") if not text.is_empty() else 0)
		)
	if not key_hint.is_empty():
		inner += UiText.width(key_hint) - UiText.SPACING
		inner += CAP_GAP + 2 * (CAP_PAD + 1) if key_cap else HINT_GAP
	return inner + sides


## True when the key is shown at the corner, in a cap or bare.
func _cornered() -> bool:
	return key_corner and not key_hint.is_empty()


## The text's width in the plain weight it is drawn in, without the space after its last
## letter, measured once for each text.
func _plain_width() -> float:
	if text != _measured_text:
		_measured_text = text
		_measured_width = UiText.width(text) - UiText.SPACING
		measures += 1
	return _measured_width


## The key's width, without the space after its letter, measured once for each key.
func _key_width() -> float:
	if key_hint != _measured_key:
		_measured_key = key_hint
		_measured_key_width = UiText.width(key_hint) - UiText.SPACING
		measures += 1
	return _measured_key_width


## The room the text takes, in the button's theme font (bold for an ordinary button, which keeps
## buttons in the layout they are measured for), without the space after its last letter; the text
## is drawn plain in it.
func _text_width() -> float:
	if text.is_empty():
		return 0.0
	return UiText.width(text, get_theme_font(&"font") == UiText.font(true)) - UiText.SPACING


func _fit() -> void:
	var beside: bool = not key_hint.is_empty() and not _cornered()
	alignment = HORIZONTAL_ALIGNMENT_LEFT if beside else HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size.x = hinted_width() if not key_hint.is_empty() else 0
	queue_redraw()
