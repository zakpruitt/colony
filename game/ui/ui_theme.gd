class_name UiTheme
extends RefCounted
## The one look of the UI layer, defined here and nowhere else: windows, title bars,
## buttons, tabs, tooltips and scroll areas, all in the UI's colours ([UiColours]) and the UI
## font ([UiText]). [UiRoot] gives the theme to its frame, so every [Control] on the layer
## inherits it.
##
## A plate (a piece of the frame of the screen, a tooltip) is dark [code]fill[/code] with a
## one-pixel [code]edge[/code] border and nothing more ([PanelBox]). A window is lifted: a
## one-pixel black line outside the border and a black shadow under that; the window in front
## has a [code]soft[/code] border all round, one not in front ([constant WINDOW_BACK]) the
## plate's [code]edge[/code]. A tooltip has the black line and no shadow. A window's title bar
## is [code]mid[/code] with an [code]edge[/code] line under it, its title bold
## [code]bone[/code]. A [UiButton] draws its own five looks; the theme's button boxes are for a
## plain [Button] (a goal's row) and give a [UiButton] its padding, [constant BUTTON_PAD_X] by
## [constant BUTTON_PAD_Y] UI pixels inside the edge, so a button is at least [constant
## BUTTON_HEIGHT] tall. A tab is drawn as a quiet button ([LineBox]); a scroll bar's grabber is
## a narrow strip ([StripBox]).

## Theme type variations for the window's panel, its title bar, its title and the tooltip.
const WINDOW: StringName = &"UiWindow"
## A window that is not in front: the same with the plate's dimmer border.
const WINDOW_BACK: StringName = &"UiWindowBack"
const TITLE_BAR: StringName = &"UiTitleBar"
const TITLE: StringName = &"UiTitle"
const TIP: StringName = &"UiTip"
## The plate every piece of the frame of the screen sits on.
const FRAME: StringName = &"UiFrame"
## The variation every [UiButton] is: the button's padding, and nothing drawn by the engine (the
## button draws its plate, border, icon and text itself).
const UI_BUTTON: StringName = &"UiButton"
## Padding between a button's edge and its text, in UI pixels (the edge itself is one more), the
## same in every state: at least 4 all round.
const BUTTON_PAD_X: int = 6
const BUTTON_PAD_Y: int = 4
## A button's least height: its text line, the padding above and below and the edge.
const BUTTON_HEIGHT: int = UiText.LINE_HEIGHT + 2 * (BUTTON_PAD_Y + 1)
## A button of the button bar: [constant BAR_PAD_X] by [constant BAR_PAD_Y] of padding,
## and [constant BAR_ICON_GAP] between its icon and its name. The colours are every button's.
const BAR_BUTTON: StringName = &"UiBarButton"
const BAR_PAD_X: int = 4
const BAR_PAD_Y: int = 3
const BAR_ICON_GAP: int = 4
## Space inside a window's edge around its content, and inside its title bar.
const WINDOW_PAD: int = 6
const TITLE_PAD: int = 4
## Space inside a tooltip's edge, and inside a tab's.
const TIP_PAD: Vector2i = Vector2i(8, 5)
const TAB_PAD: Vector2i = Vector2i(6, 3)
## The shadow under a window: its height in UI pixels, and how strong its black is.
const SHADOW_HEIGHT: int = 3
const SHADOW_SHARE: float = 0.45
## A scroll bar's grabber's width, in UI pixels.
const GRABBER_WIDE: float = 3.0
## A plain button's look in each state: the state, its fill, its edge, and its text's theme
## colour and colour (a [UiButton] draws the same table, [constant UiButton.LOOKS]).
const BUTTON_BOXES: Array[Array] = [
	[&"normal", &"fill", &"edge", &"font_color", &"bone"],
	[&"hover", &"mid", &"soft", &"font_hover_color", &"bone"],
	[&"pressed", &"mid", &"edge", &"font_pressed_color", &"bone"],
	[&"hover_pressed", &"mid", &"soft", &"font_hover_pressed_color", &"bone"],
	[&"disabled", &"fill", &"edge", &"font_disabled_color", &"faint"],
]
## The colour items of a button's text and icon: a [UiButton]'s are clear, as it draws its own.
const TEXT_ITEMS: Array[StringName] = [
	&"font_color",
	&"font_hover_color",
	&"font_pressed_color",
	&"font_hover_pressed_color",
	&"font_disabled_color",
	&"font_focus_color",
	&"icon_normal_color",
	&"icon_hover_color",
	&"icon_pressed_color",
	&"icon_hover_pressed_color",
	&"icon_disabled_color",
	&"icon_focus_color",
]

static var _theme: Theme


## The UI layer's theme, made once.
static func theme() -> Theme:
	if _theme == null:
		_theme = _make()
	return _theme


## A flat box in the UI colours [param fill] and [param edge] (one pixel), with
## [param pad_x] and [param pad_y] pixels between the edge and the content.
static func box(fill: StringName, edge: StringName, pad_x: int = 0, pad_y: int = 0) -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.anti_aliasing = false
	made.bg_color = UiColours.colour(fill)
	made.border_color = UiColours.colour(edge)
	made.set_border_width_all(0 if edge == fill else 1)
	var edge_width: int = 0 if edge == fill else 1
	made.content_margin_left = pad_x + edge_width
	made.content_margin_right = pad_x + edge_width
	made.content_margin_top = pad_y + edge_width
	made.content_margin_bottom = pad_y + edge_width
	return made


## A plate's box: [code]fill[/code] with an [code]edge[/code] border, [param pad_x] and
## [param pad_y] pixels between the border and the content. It holds the corner marks' colours
## ([member PanelBox.lit], [member PanelBox.quiet]) for a piece that paints marks itself, and
## draws none.
static func panel(pad_x: int = 0, pad_y: int = 0) -> PanelBox:
	var made := PanelBox.new()
	made.fill = UiColours.colour(UiColours.FILL)
	made.edge = UiColours.colour(UiColours.EDGE)
	made.lit = UiColours.colour(UiColours.BONE)
	made.quiet = UiColours.colour(UiColours.FAINT)
	made.pad(pad_x, pad_y)
	return made


## A window's box: a plate with the black line outside its border and the shadow under it, its
## border [code]soft[/code] when [param in_front]. A mark on one corner alone reads as a stray
## pixel, so the window in front is told by its whole border.
static func window_box(in_front: bool) -> PanelBox:
	var made: PanelBox = panel()
	if in_front:
		made.edge = UiColours.colour(UiColours.SOFT)
	made.outline = Color.BLACK
	made.shadow = Color(Color.BLACK, SHADOW_SHARE)
	return made


static func _make() -> Theme:
	var made := Theme.new()
	made.default_font = UiText.font()
	made.default_font_size = UiText.SIZE
	made.set_color(&"font_color", &"Label", UiColours.colour(UiColours.BONE))
	_buttons(made)
	_windows(made)
	_tooltips(made)
	_scrolling(made)
	_tabs(made)
	return made


static func _buttons(made: Theme) -> void:
	# The engine sizes a button by this font: the bold weight gives the room the layouts are
	# measured for, and a [UiButton] draws its text in the plain weight inside it.
	made.set_font(&"font", &"Button", UiText.font(true))
	made.set_font_size(&"font_size", &"Button", UiText.SIZE)
	made.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	made.set_color(&"font_focus_color", &"Button", UiColours.colour(UiColours.BONE))
	made.set_constant(&"h_separation", &"Button", 4)
	made.set_type_variation(UI_BUTTON, &"Button")
	made.set_type_variation(BAR_BUTTON, UI_BUTTON)
	for state: Array in BUTTON_BOXES:
		var look: StringName = state[0]
		var fill: StringName = state[1]
		var edge: StringName = state[2]
		var text_item: StringName = state[3]
		var text: StringName = state[4]
		made.set_stylebox(look, &"Button", box(fill, edge, BUTTON_PAD_X, BUTTON_PAD_Y))
		made.set_stylebox(look, UI_BUTTON, _room(BUTTON_PAD_X, BUTTON_PAD_Y))
		made.set_stylebox(look, BAR_BUTTON, _room(BAR_PAD_X, BAR_PAD_Y))
		made.set_color(text_item, &"Button", UiColours.colour(text))
	for item: StringName in TEXT_ITEMS:
		made.set_color(item, UI_BUTTON, Color(0, 0, 0, 0))
	made.set_constant(&"h_separation", BAR_BUTTON, BAR_ICON_GAP)
	made.set_constant(&"icon_max_width", BAR_BUTTON, 16)
	made.set_font(&"font", BAR_BUTTON, UiText.font())


## An empty box that keeps a button's padding and the pixel its border takes.
static func _room(pad_x: int, pad_y: int) -> StyleBoxEmpty:
	var made := StyleBoxEmpty.new()
	made.content_margin_left = pad_x + 1
	made.content_margin_right = pad_x + 1
	made.content_margin_top = pad_y + 1
	made.content_margin_bottom = pad_y + 1
	return made


static func _windows(made: Theme) -> void:
	made.set_type_variation(WINDOW, &"PanelContainer")
	made.set_stylebox(&"panel", WINDOW, window_box(true))
	made.set_type_variation(WINDOW_BACK, &"PanelContainer")
	made.set_stylebox(&"panel", WINDOW_BACK, window_box(false))
	made.set_type_variation(TITLE_BAR, &"PanelContainer")
	# The line under the bar takes the bar's bottom pixel of padding, so the bar is no taller.
	var bar: StyleBoxFlat = box(UiColours.MID, UiColours.MID, TITLE_PAD, 1)
	bar.border_color = UiColours.colour(UiColours.EDGE)
	bar.border_width_bottom = 1
	made.set_stylebox(&"panel", TITLE_BAR, bar)
	made.set_type_variation(TITLE, &"Label")
	made.set_font(&"font", TITLE, UiText.font(true))
	made.set_color(&"font_color", TITLE, UiColours.colour(UiColours.BONE))
	made.set_stylebox(&"panel", &"PanelContainer", StyleBoxEmpty.new())
	made.set_type_variation(FRAME, &"Panel")
	made.set_stylebox(&"panel", FRAME, panel())


static func _tooltips(made: Theme) -> void:
	var tip: PanelBox = panel(TIP_PAD.x, TIP_PAD.y)
	tip.outline = Color.BLACK
	made.set_type_variation(TIP, &"PanelContainer")
	made.set_stylebox(&"panel", TIP, tip)
	made.set_stylebox(&"panel", &"TooltipPanel", tip)
	made.set_color(&"font_color", &"TooltipLabel", UiColours.colour(UiColours.BONE))


static func _scrolling(made: Theme) -> void:
	made.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	var track: StyleBoxFlat = box(UiColours.FILL, UiColours.FILL)
	track.content_margin_left = 3
	track.content_margin_right = 3
	made.set_stylebox(&"scroll", &"VScrollBar", track)
	made.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	made.set_stylebox(&"grabber", &"VScrollBar", StripBox.new(UiColours.EDGE))
	made.set_stylebox(&"grabber_highlight", &"VScrollBar", StripBox.new(UiColours.FAINT))
	made.set_stylebox(&"grabber_pressed", &"VScrollBar", StripBox.new(UiColours.SOFT))


static func _tabs(made: Theme) -> void:
	# A tab is a quiet button: no box; the open one a bone line under its text.
	var open := LineBox.new(TAB_PAD)
	open.line = UiColours.colour(UiColours.BONE)
	var hovered := LineBox.new(TAB_PAD)
	hovered.plate = UiColours.colour(UiColours.MID)
	var rest := LineBox.new(TAB_PAD)
	for type: StringName in [&"TabBar", &"TabContainer"]:
		made.set_font(&"font", type, UiText.font())
		made.set_stylebox(&"tab_selected", type, open)
		made.set_stylebox(&"tab_unselected", type, rest)
		made.set_stylebox(&"tab_hovered", type, hovered)
		made.set_stylebox(&"tab_disabled", type, rest)
		made.set_color(&"font_selected_color", type, UiColours.colour(UiColours.BONE))
		made.set_color(&"font_unselected_color", type, UiColours.colour(UiColours.SOFT))
		made.set_color(&"font_hovered_color", type, UiColours.colour(UiColours.BONE))
		made.set_color(&"font_disabled_color", type, UiColours.colour(UiColours.FAINT))
	made.set_stylebox(&"panel", &"TabContainer", box(UiColours.FILL, UiColours.EDGE, 6, 6))


## The box every plate and window shares: a fill and a one-pixel border; when [member marked],
## a mark over the border at the top left corner in [member lit], [constant MARK] pixels along
## both sides; when [member outline] is not clear, a one-pixel line of it outside the border;
## and when [member shadow] is not clear, a band of it [constant UiTheme.SHADOW_HEIGHT] pixels
## tall under that line, the box's width.
class PanelBox:
	extends StyleBox
	## How far a corner mark runs along each side, in UI pixels.
	const MARK: float = 4.0
	## How many strokes a piece that paints its own marks paints ([method mark]): two at the
	## top left, two at the bottom right.
	const MARKS: int = 4

	var fill: Color
	var edge: Color
	var lit: Color
	var quiet: Color
	var marked: bool = false
	var outline: Color = Color(0, 0, 0, 0)
	var shadow: Color = Color(0, 0, 0, 0)

	## Leaves [param pad_x] and [param pad_y] pixels between the border and the content.
	func pad(pad_x: int, pad_y: int) -> void:
		content_margin_left = pad_x + 1
		content_margin_right = pad_x + 1
		content_margin_top = pad_y + 1
		content_margin_bottom = pad_y + 1

	## The strokes of the mark a box at [param rect] draws, as [method _draw] paints them: along
	## the top and down the left from the top left corner; none when not [member marked].
	func marks(rect: Rect2) -> Array[Rect2]:
		var made: Array[Rect2] = []
		if marked and rect.size.x >= 2.0 * MARK and rect.size.y >= 2.0 * MARK:
			made.append(mark(rect, 0))
			made.append(mark(rect, 1))
		return made

	## Stroke [param index] of the corner marks on a piece at [param rect]: 0 and 1 are the top
	## left's, 2 and 3 the bottom right's.
	func mark(rect: Rect2, index: int) -> Rect2:
		var far: Vector2 = rect.end
		match index:
			0:
				return Rect2(rect.position, Vector2(MARK, 1))
			1:
				return Rect2(rect.position, Vector2(1, MARK))
			2:
				return Rect2(far.x - MARK, far.y - 1, MARK, 1)
		return Rect2(far.x - 1, far.y - MARK, 1, MARK)

	## The line outside the border of a box at [param rect]: no area when it has none.
	func outline_rect(rect: Rect2) -> Rect2:
		return rect.grow(1.0) if outline.a > 0.0 else Rect2()

	## The shadow under a box at [param rect]: no area when it has none.
	func shadow_rect(rect: Rect2) -> Rect2:
		if shadow.a <= 0.0:
			return Rect2()
		var below: float = rect.end.y + (1.0 if outline.a > 0.0 else 0.0)
		return Rect2(rect.position.x, below, rect.size.x, UiTheme.SHADOW_HEIGHT)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if shadow.a > 0.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, shadow_rect(rect), shadow)
		if outline.a > 0.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, outline_rect(rect), outline)
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect, edge)
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect.grow(-1.0), fill)
		if marked and rect.size.x >= 2.0 * MARK and rect.size.y >= 2.0 * MARK:
			RenderingServer.canvas_item_add_rect(to_canvas_item, mark(rect, 0), lit)
			RenderingServer.canvas_item_add_rect(to_canvas_item, mark(rect, 1), lit)


## A tab's box, a quiet button's look: a [member plate] over the whole tab when it is not clear,
## and a [member line] [constant LINE] pixels tall under the text (inside the padding at the
## sides, [constant LINE] pixels above the bottom) when it is not clear.
class LineBox:
	extends StyleBox
	const LINE: float = 2.0

	var plate: Color = Color(0, 0, 0, 0)
	var line: Color = Color(0, 0, 0, 0)

	func _init(padding: Vector2i = Vector2i.ZERO) -> void:
		content_margin_left = padding.x + 1
		content_margin_right = padding.x + 1
		content_margin_top = padding.y + 1
		content_margin_bottom = padding.y + 1

	## Where the line is drawn on a tab at [param rect]: no area when it has none.
	func line_rect(rect: Rect2) -> Rect2:
		if line.a <= 0.0:
			return Rect2()
		var left: float = rect.position.x + content_margin_left
		var wide: float = rect.size.x - content_margin_left - content_margin_right
		return Rect2(left, rect.end.y - 2.0 * LINE, wide, LINE)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if plate.a > 0.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, rect, plate)
		if line.a > 0.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, line_rect(rect), line)


## A scroll bar's grabber: a strip of [member colour] [constant UiTheme.GRABBER_WIDE] pixels
## wide down the middle of the bar.
class StripBox:
	extends StyleBox

	var colour: Color

	func _init(colour_name: StringName = UiColours.EDGE) -> void:
		colour = UiColours.colour(colour_name)

	## Where the strip is drawn in a grabber at [param rect].
	func strip(rect: Rect2) -> Rect2:
		var left: float = rect.position.x + floorf((rect.size.x - UiTheme.GRABBER_WIDE) / 2.0)
		return Rect2(left, rect.position.y, minf(UiTheme.GRABBER_WIDE, rect.size.x), rect.size.y)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(to_canvas_item, strip(rect), colour)
