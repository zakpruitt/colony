class_name UiBar
extends Control
## A bar on the UI layer, thin light on a track: a [code]mid[/code] track with no border, a share
## of its length filled from the left in the colour it is given and a one-pixel
## [code]white[/code] leading edge at the fill's end. It is still: it is drawn again only when
## its fraction or its colour changes, or while a glint ([method glint]) crosses it. The shop
## shows each upgrade's rank on one, the tally each hero's number and each of its abilities'. Its
## length is what its container gives it; its height [member custom_minimum_size]. [member thin]
## makes it the experience line: three pixels, the fill on the track and nothing more.
##
## The bars' clock ([method tick], moved on by [UiRoot]; [method step]) is the one everything that
## blinks shares; a bar itself does not follow it.

## The clock's round, and the steps it is counted in.
const SHIMMER_SECONDS: float = 1.6
const SHIMMER_STEPS: int = 8
## The height of a thin bar; a rectangle no taller is drawn as one by [method draw_bar].
const THIN_HEIGHT: float = 3.0
## Seconds a glint takes to cross the fill, its width in UI pixels, and how much of it is white
## over the fill.
const GLINT_SECONDS: float = 0.4
const GLINT_WIDE: float = 3.0
const GLINT_SHARE: float = 0.6

static var _clock: float = 0.0
## Given to [method _tube] when it paints on a canvas: never written, so never grown.
static var _no_rects: Array[Rect2] = []
static var _no_colours: PackedColorArray = []
## While true, every stroke painted on a canvas is also appended to [member painted] and
## [member painted_colours], so a test can read what [method draw_bar] drew. Off in play.
static var recording: bool = false
static var painted: Array[Rect2] = []
static var painted_colours: PackedColorArray = []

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
## The track's colour, a [UiColours] name: another where the bar lies on a [code]mid[/code] plate.
var track: StringName = UiColours.MID:
	set(value):
		if track != value:
			track = value
			queue_redraw()
## A second colour name a caller gives its bar; the tube draws one colour and no shade.
var shade: StringName = &""
## True for the experience line: [constant THIN_HEIGHT] tall, the fill on the track and nothing
## more.
var thin: bool = false:
	set(value):
		if thin != value:
			thin = value
			custom_minimum_size.y = THIN_HEIGHT if thin else _height
			queue_redraw()
## How many times the bar has been drawn. Tests read it.
var draws: int = 0

## The height the bar was made with, which it has again when it is no longer thin.
var _height: float = 6.0
## Seconds since a glint began; below 0 while none crosses.
var _glint_age: float = -1.0


func _init(
	fill_colour: StringName = UiColours.BONE, shade_colour: StringName = &"", height: int = 6
) -> void:
	name = "Bar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill = fill_colour
	shade = shade_colour
	_height = height
	custom_minimum_size.y = height


func _ready() -> void:
	set_process(_glint_age >= 0.0)


func _process(delta: float) -> void:
	advance(delta)


## Moves the clock on by [param delta] seconds.
static func tick(delta: float) -> void:
	_clock = fmod(_clock + delta, SHIMMER_SECONDS)


## Which step of its round the clock is on, from 0 to [constant SHIMMER_STEPS] - 1.
static func step() -> int:
	return int(_clock / SHIMMER_SECONDS * SHIMMER_STEPS) % SHIMMER_STEPS


## Sends one glint across the fill, from its left end to its leading edge over
## [constant GLINT_SECONDS]; the bar is drawn every frame while it crosses, and not after.
func glint() -> void:
	_glint_age = 0.0
	set_process(true)
	queue_redraw()


## Where the glint is along the fill, from 0 to 1; below 0 while none crosses.
func glint_place() -> float:
	return -1.0 if _glint_age < 0.0 else minf(_glint_age / GLINT_SECONDS, 1.0)


## Moves a crossing glint on by [param delta] seconds. Called every frame while one crosses;
## tests call it.
func advance(delta: float) -> void:
	if _glint_age < 0.0:
		set_process(false)
		return
	_glint_age += delta
	if _glint_age > GLINT_SECONDS + 0.0001:
		_glint_age = -1.0
		set_process(false)
	queue_redraw()


## What a bar at [param rect] paints, in order, appended to [param rects] and [param colours]:
## the track, the fill to [param fraction_in] in [param colour] (a whole number of pixels, at
## least one for any fraction above 0), a glint at [param glint_at] along the fill (0 to 1;
## below 0 for none) and the leading edge (none when empty or full). With [param thin_line], the
## track and the fill alone.
static func strokes(
	rect: Rect2,
	fraction_in: float,
	colour: Color,
	glint_at: float,
	thin_line: bool,
	rects: Array[Rect2],
	colours: PackedColorArray
) -> void:
	_tube(null, rects, colours, rect, fraction_in, colour, glint_at, thin_line)


## The one working out of a bar's strokes: each is painted on [param canvas] as it is found, or,
## with no canvas, appended to [param rects] and [param colours]. Painting keeps nothing, so a
## bar drawn every frame builds no array.
static func _tube(
	canvas: CanvasItem,
	rects: Array[Rect2],
	colours: PackedColorArray,
	rect: Rect2,
	fraction_in: float,
	colour: Color,
	glint_at: float,
	thin_line: bool,
	track_name: StringName = UiColours.MID
) -> void:
	_put(canvas, rects, colours, rect, UiColours.colour(track_name))
	var filled: float = roundf(rect.size.x * clampf(fraction_in, 0.0, 1.0))
	if fraction_in > 0.0:
		filled = maxf(filled, 1.0)
	if filled <= 0.0:
		return
	_put(canvas, rects, colours, Rect2(rect.position, Vector2(filled, rect.size.y)), colour)
	if thin_line:
		return
	var white: Color = UiColours.colour(UiColours.WHITE)
	if glint_at >= 0.0:
		var wide: float = minf(GLINT_WIDE, filled)
		var x: float = roundf(clampf(glint_at, 0.0, 1.0) * (filled - wide))
		var band := Rect2(rect.position.x + x, rect.position.y, wide, rect.size.y)
		_put(canvas, rects, colours, band, colour.lerp(white, GLINT_SHARE))
	if filled < rect.size.x:
		var lead := Rect2(rect.position.x + filled - 1.0, rect.position.y, 1.0, rect.size.y)
		_put(canvas, rects, colours, lead, white)


static func _put(
	canvas: CanvasItem, rects: Array[Rect2], colours: PackedColorArray, rect: Rect2, colour: Color
) -> void:
	if canvas != null:
		canvas.draw_rect(rect, colour)
		if recording:
			painted.append(rect)
			painted_colours.append(colour)
		return
	rects.append(rect)
	colours.append(colour)


## Draws a bar on [param canvas], as the frame's pieces draw theirs: the same tube at
## [param rect], filled from the left to [param fraction_in] in [param color], with a glint at
## [param glint_at] along the fill (0 to 1; below 0, the default, for none). A rectangle no
## taller than [constant THIN_HEIGHT] is drawn as a thin bar. The tube has one track and no
## shade, so the two colours before the glint are not drawn.
static func draw_bar(
	canvas: CanvasItem,
	rect: Rect2,
	fraction_in: float,
	color: Color,
	_shade_color: Color,
	_empty: Color,
	glint_at: float = -1.0
) -> void:
	var thin_line: bool = rect.size.y <= THIN_HEIGHT
	_tube(canvas, _no_rects, _no_colours, rect, fraction_in, color, glint_at, thin_line)


func _draw() -> void:
	draws += 1
	var whole := Rect2(Vector2.ZERO, size.floor())
	var ink: Color = UiColours.colour(fill)
	_tube(self, _no_rects, _no_colours, whole, fraction, ink, glint_place(), thin, track)
