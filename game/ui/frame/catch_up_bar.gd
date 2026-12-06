class_name CatchUpBar
extends Control
## What the screen shows while the time away is replayed, on the sharp layer: the whole room in
## [code]fill[/code], and in its middle a panel saying
## [code]Catching up...[/code] in the UI font over a gold bar that fills as the replay goes.

## The panel's size and the bar's, in UI pixels; the bar's top-left corner inside the panel.
const PANEL_SIZE: Vector2 = Vector2(220, 52)
const BAR_SIZE: Vector2 = Vector2(196, 10)
const BAR_AT: Vector2 = Vector2(12, 30)
## The caption's top inside the panel.
const CAPTION_Y: float = 9.0

## A panel's box, for its colours and corner marks.
static var _box: UiTheme.PanelBox

## How full the bar is, from 0 to 1.
var fraction: float = 0.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()

var _label: Label


func _init() -> void:
	name = "CatchUpBar"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = UiText.label("Catching up...", UiColours.BONE, true)
	_label.name = "Caption"
	add_child(_label)
	fit(Vector2(UiRoot.MIN_ROOM))


## The caption.
func text() -> String:
	return _label.text


## Covers a room of [param room] UI pixels, the panel in its middle.
func fit(room: Vector2) -> void:
	position = Vector2.ZERO
	size = room
	var width: float = UiText.width(_label.text, true) - UiText.SPACING
	_label.position = (
		panel_rect().position + Vector2(floorf((PANEL_SIZE.x - width) / 2.0), CAPTION_Y)
	)
	queue_redraw()


## The panel, in the bar's own UI pixels.
func panel_rect() -> Rect2:
	return Rect2(((size - PANEL_SIZE) / 2.0).floor(), PANEL_SIZE)


## The bar inside the panel, in the bar's own UI pixels.
func bar_rect() -> Rect2:
	return Rect2(panel_rect().position + BAR_AT, BAR_SIZE)


## The bar's fill: gold.
func bar_colour() -> Color:
	return UiColours.colour(UiColours.GOLD)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.FILL))
	var panel: Rect2 = panel_rect()
	if _box == null:
		_box = UiTheme.panel()
	draw_rect(panel, _box.edge)
	draw_rect(panel.grow(-1.0), _box.fill)
	for index: int in UiTheme.PanelBox.MARKS:
		draw_rect(_box.mark(panel, index), _box.lit if index < 2 else _box.quiet)
	var fill: Color = bar_colour()
	UiBar.draw_bar(self, bar_rect(), fraction, fill, fill, fill)
