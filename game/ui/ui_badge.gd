class_name UiBadge
extends Control
## The marker on a button of the bar: a number in [code]fill[/code] on a small
## [code]gold[/code] tag that pulses between full and dim in two steps, lifting a pixel on the
## beat. [UiButtonBar] shows it at its
## button's top-right corner while its window's [member UiWindow.badge] is above 0, on a layer of
## its own over the bar's buttons and under the windows.

## Seconds of one pulse, bright half then dim half.
const PULSE_SECONDS: float = 0.8
## The tag's height, and the space either side of its number, in UI pixels.
const HEIGHT: float = 13.0
const PAD: float = 3.0
## How much of the tag is gold in the dim half of its pulse: enough to read its number by.
const DIM_SHARE: float = 0.65

## The number the tag shows.
var count: int = 0:
	set(value):
		if count != value:
			count = value
			_fit()
			queue_redraw()

var _time: float = 0.0


func _init() -> void:
	name = "Badge"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_fit()


func _draw() -> void:
	var bright: bool = pulse() < 0.5
	var rect := Rect2(Vector2(0, 0.0 if bright else 1.0), Vector2(size.x, HEIGHT))
	draw_rect(rect, text_colour())
	draw_rect(rect.grow(-1.0), tag_colour())
	draw_string(
		UiText.font(true),
		Vector2(PAD + 1.0, rect.position.y + 11.0),
		text(),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		UiText.SIZE,
		text_colour()
	)


## The tag's colour now: [code]gold[/code] in the bright half of the pulse, gold at
## [constant DIM_SHARE] in the dim half.
func tag_colour() -> Color:
	if pulse() < 0.5:
		return UiColours.colour(UiColours.GOLD)
	return UiColours.over(UiColours.GOLD, DIM_SHARE)


## The colour of the number, and of the line round the tag.
func text_colour() -> Color:
	return UiColours.colour(UiColours.FILL)


## Runs the pulse on by [param delta] seconds.
func advance(delta: float) -> void:
	var was_bright: bool = pulse() < 0.5
	_time = fmod(_time + delta, PULSE_SECONDS)
	if was_bright != (pulse() < 0.5):
		queue_redraw()


## Where the pulse is, from 0 to 1: bright for the first half, dim for the second.
func pulse() -> float:
	return _time / PULSE_SECONDS


## The number the tag shows, as text.
func text() -> String:
	return str(count)


func _fit() -> void:
	size = Vector2(UiText.width(text(), true) - UiText.SPACING + 2.0 * (PAD + 1.0), HEIGHT + 1.0)
