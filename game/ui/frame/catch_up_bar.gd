class_name CatchUpBar
extends Control
## What the screen shows while the time away is replayed, on the sharp layer: the whole room in
## [code]fill[/code], and in its middle a plain plate saying [code]Catching up...[/code] in plain
## bone over a thin gold bar on [code]mid[/code] that fills as the replay goes.

## The plate's size in UI pixels, and the space inside its edge either side of the bar.
const PANEL_SIZE: Vector2 = Vector2(220, 40)
const PAD: float = 12.0
## The caption's top and the bar's, inside the plate, and the bar's height.
const CAPTION_Y: float = 7.0
const BAR_Y: float = 25.0
const BAR_HEIGHT: float = 6.0

## How full the bar is, from 0 to 1.
var fraction: float = 0.0:
	set(value):
		var clamped: float = clampf(value, 0.0, 1.0)
		if fraction != clamped:
			fraction = clamped
			queue_redraw()

## How many drawing calls its draws have made, a bar's tube as one. Tests read it beside the
## strokes [UiBar] records: nothing else is painted.
var draw_calls: int = 0

var _label: Label


func _init() -> void:
	name = "CatchUpBar"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = UiText.label("Catching up...", UiColours.BONE)
	_label.name = "Caption"
	add_child(_label)
	fit(Vector2(UiRoot.MIN_ROOM))


## The caption.
func text() -> String:
	return _label.text


## Covers a room of [param room] UI pixels, the plate in its middle.
func fit(room: Vector2) -> void:
	if position == Vector2.ZERO and size == room:
		return
	position = Vector2.ZERO
	size = room
	var width: float = FrameInk.of(_label.text)
	_label.position = (
		panel_rect().position + Vector2(floorf((PANEL_SIZE.x - width) / 2.0), CAPTION_Y)
	)
	queue_redraw()


## The plate, in the bar's own UI pixels.
func panel_rect() -> Rect2:
	return Rect2(((size - PANEL_SIZE) / 2.0).floor(), PANEL_SIZE)


## The bar inside the plate, its inner width, in the bar's own UI pixels.
func bar_rect() -> Rect2:
	var at: Vector2 = panel_rect().position + Vector2(PAD, BAR_Y)
	return Rect2(at, Vector2(PANEL_SIZE.x - PAD * 2.0, BAR_HEIGHT))


## The bar's fill: gold.
func bar_colour() -> Color:
	return UiColours.colour(UiColours.GOLD)


func _draw() -> void:
	_paint(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.FILL))
	var panel: Rect2 = panel_rect()
	_paint(panel, UiColours.colour(UiColours.EDGE))
	_paint(panel.grow(-1.0), UiColours.colour(UiColours.FILL))
	var fill: Color = bar_colour()
	UiBar.draw_bar(self, bar_rect(), fraction, fill, fill, fill)
	draw_calls += 1


## Paints [param rect] in [param colour], noted with the bar's strokes while [UiBar] records, so
## a test reads every stroke of the plate.
func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	draw_calls += 1
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)
