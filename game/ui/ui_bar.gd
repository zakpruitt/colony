class_name UiBar
extends Control
## A bar on the UI layer, light in a tube: a [code]mid[/code] track with a one-pixel
## [code]edge[/code] border, a share of its length filled in the colour it is given, a
## one-pixel [code]white[/code] leading edge at the fill's end, and a shimmer of slanted paler
## bands that slide along the fill a step at a time. The shop shows each upgrade's rank on one,
## the tally each hero's number and each of its abilities'. Its length is what its container
## gives it; its height [member custom_minimum_size]. [member thin] makes it the experience
## line: three pixels, no border, no leading edge, no shimmer.
##
## The shimmer's clock is one for every bar ([method tick], moved on by [UiRoot]), so bars
## shimmer together and a bar redraws only when a step, its fraction or its colour changes.

## A shimmer band's width, and the distance from one band to the next, in UI pixels.
const BAND_WIDE: float = 2.0
const BAND_EVERY: float = 16.0
## How much of a band is white, over the fill.
const BAND_SHARE: float = 0.34
## Seconds a band takes to slide one spacing, and the steps it does so in.
const SHIMMER_SECONDS: float = 1.6
const SHIMMER_STEPS: int = 8
## The height of a thin bar; a rectangle no taller is drawn as one by [method draw_bar].
const THIN_HEIGHT: float = 3.0

static var _clock: float = 0.0
## The bars in the tree: each is asked to redraw when the shimmer steps.
static var _live: Array[UiBar] = []
## What [method draw_bar] paints, kept between calls.
static var _rects: Array[Rect2] = []
static var _colours: PackedColorArray = []

## How much of the bar is filled, from 0 to 1.
var fraction: float = 0.0:
	set(value):
		var clamped: float = clampf(value, 0.0, 1.0)
		if fraction != clamped:
			fraction = clamped
			queue_redraw()
## The fill's colour, a [UiColours] name.
var fill: StringName = UiColours.BONE:
	set(value):
		if fill != value:
			fill = value
			queue_redraw()
## A second colour name a caller gives its bar; the tube draws one colour and no shade.
var shade: StringName = &""
## True for the experience line: [constant THIN_HEIGHT] tall, the fill on the track and nothing
## more.
var thin: bool = false:
	set(value):
		if thin != value:
			thin = value
			if thin:
				custom_minimum_size.y = THIN_HEIGHT
			queue_redraw()
## How many times the bar has been drawn. Tests read it.
var draws: int = 0

var _own_rects: Array[Rect2] = []
var _own_colours: PackedColorArray = []


func _init(
	fill_colour: StringName = UiColours.BONE, shade_colour: StringName = &"", height: int = 6
) -> void:
	name = "Bar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill = fill_colour
	shade = shade_colour
	custom_minimum_size.y = height


## Moves the shimmer's clock on by [param delta] seconds; on a step, every bar that shimmers
## and shows is asked to redraw.
static func tick(delta: float) -> void:
	var before: int = step()
	_clock = fmod(_clock + delta, SHIMMER_SECONDS)
	if step() == before:
		return
	for bar: UiBar in _live:
		if bar.shimmers():
			bar.queue_redraw()


## Which step of its slide the shimmer is on, from 0 to [constant SHIMMER_STEPS] - 1.
static func step() -> int:
	return int(_clock / SHIMMER_SECONDS * SHIMMER_STEPS) % SHIMMER_STEPS


## What a bar at [param rect] paints, in order, appended to [param rects] and [param colours]:
## the border, the track, the fill to [param fraction_in] in [param colour] (a whole number of
## pixels, at least one for any fraction above 0), the shimmer's bands at [param step_in] and
## the leading edge (none when empty or full). With [param thin_line], the track and the fill
## alone.
static func strokes(
	rect: Rect2,
	fraction_in: float,
	colour: Color,
	step_in: int,
	thin_line: bool,
	rects: Array[Rect2],
	colours: PackedColorArray
) -> void:
	var inner: Rect2 = rect
	if not thin_line:
		rects.append(rect)
		colours.append(UiColours.colour(UiColours.EDGE))
		inner = rect.grow(-1.0)
	rects.append(inner)
	colours.append(UiColours.colour(UiColours.MID))
	var filled: float = roundf(inner.size.x * clampf(fraction_in, 0.0, 1.0))
	if fraction_in > 0.0:
		filled = maxf(filled, 1.0)
	if filled <= 0.0:
		return
	rects.append(Rect2(inner.position, Vector2(filled, inner.size.y)))
	colours.append(colour)
	if thin_line:
		return
	var white: Color = UiColours.colour(UiColours.WHITE)
	var band: Color = colour.lerp(white, BAND_SHARE)
	var slide: float = BAND_EVERY * float(posmod(step_in, SHIMMER_STEPS)) / SHIMMER_STEPS
	var rows: int = int(inner.size.y)
	for row: int in rows:
		# A band leans right as it rises: a pixel over for each row up from the bottom.
		var lean: float = float(rows - 1 - row)
		var x: float = fposmod(slide + lean, BAND_EVERY) - BAND_EVERY
		while x < filled:
			var from: float = maxf(x, 0.0)
			var to: float = minf(x + BAND_WIDE, filled)
			if to > from:
				rects.append(Rect2(inner.position.x + from, inner.position.y + row, to - from, 1.0))
				colours.append(band)
			x += BAND_EVERY
	if filled < inner.size.x:
		rects.append(Rect2(inner.position.x + filled - 1.0, inner.position.y, 1.0, inner.size.y))
		colours.append(white)


## Draws a bar on [param canvas], as the frame's pieces draw theirs: the same tube at
## [param rect], filled from the left to [param fraction_in] in [param color], at the shimmer's
## step now. A rectangle no taller than [constant THIN_HEIGHT] is drawn as a thin bar. The tube
## has one track and no shade, so the last two colours are not drawn.
static func draw_bar(
	canvas: CanvasItem,
	rect: Rect2,
	fraction_in: float,
	color: Color,
	_shade_color: Color,
	_empty: Color
) -> void:
	_rects.clear()
	_colours.clear()
	strokes(rect, fraction_in, color, step(), rect.size.y <= THIN_HEIGHT, _rects, _colours)
	for i: int in _rects.size():
		canvas.draw_rect(_rects[i], _colours[i])


## True while the bar's look changes with the shimmer's step: shown, filled and not thin.
func shimmers() -> bool:
	return fraction > 0.0 and not thin and is_visible_in_tree()


func _enter_tree() -> void:
	_live.append(self)


func _exit_tree() -> void:
	_live.erase(self)


func _draw() -> void:
	draws += 1
	_own_rects.clear()
	_own_colours.clear()
	var track := Rect2(Vector2.ZERO, size.floor())
	strokes(track, fraction, UiColours.colour(fill), step(), thin, _own_rects, _own_colours)
	for i: int in _own_rects.size():
		draw_rect(_own_rects[i], _own_colours[i])
