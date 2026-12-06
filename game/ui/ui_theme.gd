class_name UiTheme
extends RefCounted
## The one look of the UI layer, defined here and nowhere else: windows, title bars,
## buttons, tabs, tooltips and scroll areas, all in the UI's colours ([UiColours]) and the UI
## font ([UiText]). [UiRoot] gives the theme to its frame, so every [Control] on the layer
## inherits it.
##
## A panel (a window, a piece of the frame of the screen, a tooltip) is dark [code]fill[/code]
## with a one-pixel [code]edge[/code] border, a [code]bone[/code] mark over the border at its
## top left corner and a [code]faint[/code] one at its bottom right ([PanelBox]); a window's
## title bar is [code]mid[/code] with an [code]edge[/code] line under it. A button shows four
## looks apart without a colour meaning a state: at rest [code]fill[/code] with an
## [code]edge[/code] border, under the mouse [code]mid[/code] with a [code]bone[/code] one, lit
## (pressed, or a toggle that is on) a [code]gold[/code] border and text, off
## [code]faint[/code] text; [UiButton] draws the lit one's band and the off one's dashes. Its
## text has [constant BUTTON_PAD_X] by [constant BUTTON_PAD_Y] UI pixels of padding inside the
## edge, so a button is at least [constant BUTTON_HEIGHT] tall.

## Theme type variations for the window's panel, its title bar, its title and the tooltip.
const WINDOW: StringName = &"UiWindow"
const TITLE_BAR: StringName = &"UiTitleBar"
const TITLE: StringName = &"UiTitle"
const TIP: StringName = &"UiTip"
## The panel every piece of the frame of the screen sits on: a window's panel.
const FRAME: StringName = &"UiFrame"
## Padding between a button's edge and its text, in UI pixels (the edge itself is one more), the
## same in every state: at least 4 all round.
const BUTTON_PAD_X: int = 6
const BUTTON_PAD_Y: int = 4
## A button's least height: its text line, the padding above and below and the edge.
const BUTTON_HEIGHT: int = UiText.LINE_HEIGHT + 2 * (BUTTON_PAD_Y + 1)
## A button of the button bar: [constant BAR_PAD_X] by [constant BAR_PAD_Y] of padding
## and its name in the plain weight, so six names and their keys fit the row, and [constant
## BAR_ICON_GAP] between its icon and its name. The colours are every button's.
const BAR_BUTTON: StringName = &"UiBarButton"
const BAR_PAD_X: int = 4
const BAR_PAD_Y: int = 3
const BAR_ICON_GAP: int = 4
## Space inside a window's edge around its content, and inside its title bar.
const WINDOW_PAD: int = 6
const TITLE_PAD: int = 4
## Space inside a tooltip's edge, and inside a tab's.
const TIP_PAD: Vector2i = Vector2i(5, 3)
const TAB_PAD: Vector2i = Vector2i(6, 3)
## A button's look in each state: the state, its fill, its edge, and its text's theme colour
## and colour.
const BUTTON_BOXES: Array[Array] = [
	[&"normal", &"fill", &"edge", &"font_color", &"bone"],
	[&"hover", &"mid", &"bone", &"font_hover_color", &"bone"],
	[&"pressed", &"fill", &"gold", &"font_pressed_color", &"gold"],
	[&"hover_pressed", &"fill", &"gold", &"font_hover_pressed_color", &"gold_hot"],
	[&"disabled", &"fill", &"edge", &"font_disabled_color", &"faint"],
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


## A panel's box: [code]fill[/code] with an [code]edge[/code] border and the two corner marks,
## [param pad_x] and [param pad_y] pixels between the border and the content.
static func panel(pad_x: int = 0, pad_y: int = 0) -> PanelBox:
	var made := PanelBox.new()
	made.fill = UiColours.colour(UiColours.FILL)
	made.edge = UiColours.colour(UiColours.EDGE)
	made.lit = UiColours.colour(UiColours.BONE)
	made.quiet = UiColours.colour(UiColours.FAINT)
	made.marked = true
	made.pad(pad_x, pad_y)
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
	made.set_font(&"font", &"Button", UiText.font(true))
	made.set_font_size(&"font_size", &"Button", UiText.SIZE)
	made.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	made.set_color(&"font_focus_color", &"Button", UiColours.colour(UiColours.BONE))
	made.set_constant(&"h_separation", &"Button", 4)
	made.set_type_variation(BAR_BUTTON, &"Button")
	for state: Array in BUTTON_BOXES:
		var look: StringName = state[0]
		var fill: StringName = state[1]
		var edge: StringName = state[2]
		var text_item: StringName = state[3]
		var text: StringName = state[4]
		made.set_stylebox(look, &"Button", box(fill, edge, BUTTON_PAD_X, BUTTON_PAD_Y))
		made.set_stylebox(look, BAR_BUTTON, box(fill, edge, BAR_PAD_X, BAR_PAD_Y))
		made.set_color(text_item, &"Button", UiColours.colour(text))
	made.set_constant(&"h_separation", BAR_BUTTON, BAR_ICON_GAP)
	made.set_constant(&"icon_max_width", BAR_BUTTON, 16)
	made.set_font(&"font", BAR_BUTTON, UiText.font())


static func _windows(made: Theme) -> void:
	made.set_type_variation(WINDOW, &"PanelContainer")
	made.set_stylebox(&"panel", WINDOW, panel())
	made.set_type_variation(TITLE_BAR, &"PanelContainer")
	# The line under the bar takes the bar's bottom pixel of padding, so the bar is no taller.
	var bar: StyleBoxFlat = box(UiColours.MID, UiColours.MID, TITLE_PAD, 1)
	bar.border_color = UiColours.colour(UiColours.EDGE)
	bar.border_width_bottom = 1
	made.set_stylebox(&"panel", TITLE_BAR, bar)
	made.set_type_variation(TITLE, &"Label")
	made.set_font(&"font", TITLE, UiText.font(true))
	made.set_color(&"font_color", TITLE, UiColours.colour(UiColours.GOLD))
	made.set_stylebox(&"panel", &"PanelContainer", StyleBoxEmpty.new())
	made.set_type_variation(FRAME, &"Panel")
	made.set_stylebox(&"panel", FRAME, panel())


static func _tooltips(made: Theme) -> void:
	made.set_type_variation(TIP, &"PanelContainer")
	made.set_stylebox(&"panel", TIP, panel(TIP_PAD.x, TIP_PAD.y))
	made.set_stylebox(&"panel", &"TooltipPanel", panel(TIP_PAD.x, TIP_PAD.y))
	made.set_color(&"font_color", &"TooltipLabel", UiColours.colour(UiColours.BONE))


static func _scrolling(made: Theme) -> void:
	made.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	var track: StyleBoxFlat = box(UiColours.FILL, UiColours.FILL)
	track.content_margin_left = 3
	track.content_margin_right = 3
	made.set_stylebox(&"scroll", &"VScrollBar", track)
	made.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	made.set_stylebox(&"grabber", &"VScrollBar", box(UiColours.FAINT, UiColours.FAINT))
	made.set_stylebox(&"grabber_highlight", &"VScrollBar", box(UiColours.SOFT, UiColours.SOFT))
	made.set_stylebox(&"grabber_pressed", &"VScrollBar", box(UiColours.BONE, UiColours.BONE))


static func _tabs(made: Theme) -> void:
	# The open tab: a panel's box without the marks, a gold line along its top.
	var open := PanelBox.new()
	open.fill = UiColours.colour(UiColours.FILL)
	open.edge = UiColours.colour(UiColours.EDGE)
	open.top = UiColours.colour(UiColours.GOLD)
	open.pad(TAB_PAD.x, TAB_PAD.y)
	var rest: StyleBoxFlat = box(UiColours.FILL, UiColours.EDGE, TAB_PAD.x, TAB_PAD.y)
	var hovered: StyleBoxFlat = box(UiColours.MID, UiColours.EDGE, TAB_PAD.x, TAB_PAD.y)
	for type: StringName in [&"TabBar", &"TabContainer"]:
		made.set_font(&"font", type, UiText.font(true))
		made.set_stylebox(&"tab_selected", type, open)
		made.set_stylebox(&"tab_unselected", type, rest)
		made.set_stylebox(&"tab_hovered", type, hovered)
		made.set_stylebox(&"tab_disabled", type, rest)
		made.set_color(&"font_selected_color", type, UiColours.colour(UiColours.GOLD))
		made.set_color(&"font_unselected_color", type, UiColours.colour(UiColours.SOFT))
		made.set_color(&"font_hovered_color", type, UiColours.colour(UiColours.BONE))
		made.set_color(&"font_disabled_color", type, UiColours.colour(UiColours.FAINT))
	made.set_stylebox(&"panel", &"TabContainer", box(UiColours.FILL, UiColours.EDGE, 6, 6))


## The box every panel shares: a fill, a one-pixel border, and, when [member marked], a mark
## over the border at the top left corner in [member lit] and one at the bottom right in
## [member quiet], each [constant MARK] pixels along both sides. [member top], when it is not
## clear, draws the top side of the border in its own colour (an open tab's line).
class PanelBox:
	extends StyleBox
	## How far a corner mark runs along each side, in UI pixels.
	const MARK: float = 4.0
	## How many strokes the two marks are.
	const MARKS: int = 4

	var fill: Color
	var edge: Color
	var lit: Color
	var quiet: Color
	var top: Color = Color(0, 0, 0, 0)
	var marked: bool = false

	## Leaves [param pad_x] and [param pad_y] pixels between the border and the content.
	func pad(pad_x: int, pad_y: int) -> void:
		content_margin_left = pad_x + 1
		content_margin_right = pad_x + 1
		content_margin_top = pad_y + 1
		content_margin_bottom = pad_y + 1

	## The four strokes of the two marks on a panel at [param rect], as [method _draw] paints
	## them: the top left's along the top and down the left, the bottom right's along the bottom
	## and up the right.
	func marks(rect: Rect2) -> Array[Rect2]:
		var made: Array[Rect2] = []
		for index: int in MARKS:
			made.append(mark(rect, index))
		return made

	## Stroke [param index] of the marks on a panel at [param rect]: 0 and 1 are the top left's,
	## 2 and 3 the bottom right's.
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

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect, edge)
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect.grow(-1.0), fill)
		if top.a > 0.0:
			var line := Rect2(rect.position, Vector2(rect.size.x, 1))
			RenderingServer.canvas_item_add_rect(to_canvas_item, line, top)
		if not marked or rect.size.x < 2.0 * MARK or rect.size.y < 2.0 * MARK:
			return
		for index: int in MARKS:
			var colour: Color = lit if index < 2 else quiet
			RenderingServer.canvas_item_add_rect(to_canvas_item, mark(rect, index), colour)
