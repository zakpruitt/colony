class_name FxText
extends FxNode
## A word or number of an effect in the pixel font, at a whole multiple of its size, with a
## 1-pixel-per-multiple [code]fill[/code] shadow. It pops one size larger (or by its scale) as
## it appears, moves in an arc (or drifts), and blinks out at the end of its life: it never
## fades. Its position is the centre of its baseline. An effect class makes it; the [FxPool]
## advances it.

## Seconds a new text shows one size larger.
const POP_TIME: float = 0.07
## The last seconds of its life it blinks, and how long each blink is.
const BLINK_TIME: float = 0.2
const BLINK_STEP: float = 0.05
## The colour of its shadow and its outline.
const SHADE: StringName = UiColours.FILL

## How many times a text's boxes ahead were worked out ([method rects_ahead]), ever: a test sees
## them kept by this.
static var paths_made: int = 0
## How many times the box around a text's boxes ahead was worked out ([method bounds_ahead]),
## ever: a test sees it kept by this.
static var bounds_made: int = 0
## How many times a still big word's box was worked out ([method still_box]), ever.
static var stills_made: int = 0
## How many times the place a big word keeps was worked out ([method cover_at]), ever.
static var covers_made: int = 0
## The texts made, ever ([member order]).
static var _made: int = 0
## How many times words were measured in the font ([method box], or a character's width), ever: a
## test sees a join that does not happen measure nothing by this.
static var texts_measured: int = 0
## The width of each character in the font at its native size, by character code, measured once:
## a number's words are as wide as their characters added up (the font has no kerning).
static var _widths: Dictionary[int, float] = {}

## What it is: &"damage" and &"heal" are numbers; &"banner" and &"z" are words.
var kind: StringName = &""
var text: String = ""
var color: Color = Color.WHITE
## The font's size as a multiple of its native size (1, 2, 3).
var scale_factor: int = 1
## Pops one size larger when it appears.
var pops: bool = true
## A pop by its scale instead (set [member pops] false): it appears at [member grow_from] of its
## size, swells to [member grow_peak] over [member grow_rise] seconds and settles back to its size
## over [member grow_settle], about the centre of its baseline. No such pop while both times are 0.
var grow_from: float = 1.0
var grow_peak: float = 1.0
var grow_rise: float = 0.0
var grow_settle: float = 0.0
var velocity: Vector2 = Vector2.ZERO
var gravity: float = 0.0
## Pixels a drifting text sways side to side, and seconds per sway.
var sway: float = 0.0
var sway_period: float = 1.0
var life: float = 0.7
var age: float = 0.0
## A hero or monster it stays over, or -1. The world position is then relative to its feet.
var follow_id: int = -1
## Kept in the middle of the screen, offset by [member screen_offset] (CombatEffects places it).
var on_screen: bool = false
var screen_offset: Vector2 = Vector2.ZERO
## One on screen: the camera's shake, which it is drawn with so that it stands still there, apart
## from its place ([method position_at]).
var jolt: Vector2 = Vector2.ZERO
## Drawn with a [code]fill[/code] outline all round as well as its shadow (as ability names
## are), so it reads over any wall.
var outline: bool = false
## Its place in a stack of texts over one fighter, 0 lowest.
var slot: int = 0
## A number's: the fighter it is over (it does not follow it), the amount it shows, and whether it
## is a critical hit's, whatever its size.
var over_id: int = -1
var amount: int = 0
var critical: bool = false
## The age at which it last took an amount ([FightNumbers]), or -1: for
## [constant FightNumbers.POP_SECONDS] from then it is drawn a multiple larger, about its middle.
var grown_at: float = -1.0
## True once it took an amount for want of room: it may then overlap a neighbour.
var crowded: bool = false
## A word over a hero that starts clear of every other such word showing
## ([method LoopBeats.clear_of_words]).
var stacks: bool = false
## A big word ([BigWords]): numbers and names keep off the whole of [method cover_at].
var big: bool = false
## A big word's that is moved into the band as it is drawn: the band ([method WordBand.of]).
var band: Rect2
## Later for each text made: one that starts again keeps its own, so it tells which came first.
var order: int = 0
## Called with the text after each advance, to put it where it belongs now; false ends it.
var follow: Callable

var _exact: Vector2
## [method still_box] as last worked out, and from what.
var _still: Rect2
var _still_at: Vector2
var _still_size: int = 0
var _still_text: String = ""
## [method box] of [member _boxed_text] by font size: shaping the text is slow, and placing a
## number asks for its box thousands of times.
var _boxes: Dictionary[int, Rect2] = {}
var _boxed_text: String = ""
## [method rects_ahead] as last worked out, how many boxes were asked for, and what it was worked
## out from: its age (not a number before the first), anchor, motion, life and words.
var _ahead: Array[Rect2] = []
var _ahead_asked: int = 0
var _ahead_age: float = NAN
var _ahead_exact: Vector2
var _ahead_velocity: Vector2
var _ahead_gravity: float = 0.0
var _ahead_sway: float = 0.0
var _ahead_sway_period: float = 0.0
var _ahead_life: float = 0.0
var _ahead_scale: int = 0
var _ahead_pops: bool = false
var _ahead_text: String = ""
var _ahead_big: bool = false
var _ahead_band: Rect2
var _ahead_grown: float = -1.0
## [method bounds_ahead] as last worked out from [member _ahead], and of how many of its boxes:
## -1 when the boxes have changed since.
var _ahead_bounds: Rect2
var _ahead_bounds_length: int = -1


func _init() -> void:
	_made += 1
	order = _made


## Places the text at [param at] before its first advance.
func start(at: Vector2) -> void:
	_exact = at
	_place()


## Where it would be with no motion of its own: the anchor it moves from.
func set_anchor(at: Vector2) -> void:
	_exact = at
	_place()


## Moves it on by [param delta] seconds. False once its life is over.
func advance(delta: float) -> bool:
	age += delta
	if age >= life:
		return false
	_place()
	var left: float = life - age
	visible = left > BLINK_TIME or int(left / BLINK_STEP) % 2 == 0
	if follow.is_valid():
		var kept: bool = follow.call(self)
		return kept
	return true


## The font size it is drawn at now.
func font_size() -> int:
	return size_at(age)


## Where it is drawn at [param at_age] seconds old, if its anchor stays where it is. Its motion is
## worked out from its age (an arc from [member velocity] under [member gravity]), so where it will
## be is known when it appears: [CombatEffects] places numbers so their paths do not cross.
func position_at(at_age: float) -> Vector2:
	return position_from(_exact, at_age)


## Where it would be drawn at [param at_age] seconds old from the anchor [param anchor]: where
## [method start] there would put it, without putting it there.
func position_from(anchor: Vector2, at_age: float) -> Vector2:
	var moved: Vector2 = moved_at(at_age)
	var swayed := Vector2(sin(at_age / sway_period * TAU) * sway if sway > 0.0 else 0.0, 0.0)
	return (anchor + moved + swayed).round()


## How far its arc has carried it from its anchor at [param at_age] seconds old, its sway apart:
## with no sway, [method position_at] is its anchor and this, rounded.
func moved_at(at_age: float) -> Vector2:
	return velocity * at_age + Vector2(0, 0.5 * gravity * at_age * at_age)


## The box it covers at [param at_age] seconds old, glyphs and shadow, in its parent's pixels.
func rect_at(at_age: float) -> Rect2:
	var shape: Rect2 = box_at(at_age)
	return Rect2(shape.position + position_at(at_age), shape.size)


## The place a big word keeps to itself at [param at_age] seconds old: its box where it is drawn,
## with its outline and its swell, and the gap kept round it.
func cover_at(at_age: float) -> Rect2:
	covers_made += 1
	var shape: Rect2 = box_at(at_age)
	if outline:
		shape = shape.grow(scale_factor)
	var swell: float = maxf(grow_at(at_age), 1.0)
	var there := Rect2(shape.position * swell + position_at(at_age), shape.size * swell)
	var shift: Vector2 = WordBand.shift(there, band)
	there.position += shift
	var with_screen: bool = on_screen or shift != Vector2.ZERO
	return there.grow(BigWords.SCREEN_GAP if with_screen else BigWords.GAP)


## Whether it is a big word that stands where it is put, so one box ([method still_box]) is its
## whole path.
func is_still() -> bool:
	return (
		big
		and velocity == Vector2.ZERO
		and gravity == 0.0
		and sway == 0.0
		and grow_rise + grow_settle == 0.0
	)


## The place a still big word keeps ([method cover_at]), worked out again only when it is put
## elsewhere or its pop ends.
func still_box() -> Rect2:
	if _still_at != _exact or _still_size != font_size() or _still_text != text:
		_still_at = _exact
		_still_size = font_size()
		_still_text = text
		_still = cover_at(age)
		stills_made += 1
	return _still


## The box its words cover at [param at_age] seconds old, around the centre of its baseline:
## [method rect_at] before it is put where the text is.
func box_at(at_age: float) -> Rect2:
	var shape: Rect2 = _box(size_at(at_age))
	if _grown(at_age):
		var settled: Rect2 = _box(PixelText.SIZE * scale_factor)
		shape.position += (settled.get_center() - shape.get_center()).round()
	return shape


## The boxes it will cover ([method rect_at], a big word's [method cover_at]) at each of the
## first [param count] of [param offsets] (seconds from now, ascending), or as many of them as
## come before the end of its life. Kept until it moves on, is put elsewhere or is changed, so a
## second ask in a frame works nothing out; the answer may be longer than asked for, and is not
## the caller's to change.
## The kept answer is told from a new ask by [param count] alone, never by what [param offsets]
## holds: every asker passes the one table of moments, which only grows at its end
## ([NumberPlace]'s). An asker with moments of its own would be handed boxes at those.
func rects_ahead(offsets: PackedFloat64Array, count: int) -> Array[Rect2]:
	if _ahead_holds() and (_ahead_asked >= count or _ahead.size() < _ahead_asked):
		return _ahead
	_ahead = []
	_ahead_asked = count
	_ahead_age = age
	_ahead_exact = _exact
	_ahead_velocity = velocity
	_ahead_gravity = gravity
	_ahead_sway = sway
	_ahead_sway_period = sway_period
	_ahead_life = life
	_ahead_scale = scale_factor
	_ahead_pops = pops
	_ahead_text = text
	_ahead_big = big
	_ahead_band = band
	_ahead_grown = grown_at
	_ahead_bounds_length = -1
	paths_made += 1
	for index: int in count:
		var at_age: float = age + offsets[index]
		if at_age >= life:
			break
		_ahead.append(cover_at(at_age) if big else rect_at(at_age))
	return _ahead


## The smallest box holding the first [param length] (at least one) of the boxes
## [method rects_ahead] last answered, kept with them: every number a frame places looks at the
## paths of those showing, which stay the same until they move on.
func bounds_ahead(length: int) -> Rect2:
	if _ahead_bounds_length != length:
		_ahead_bounds_length = length
		_ahead_bounds = _ahead[0]
		for index: int in range(1, length):
			_ahead_bounds = _ahead_bounds.merge(_ahead[index])
		bounds_made += 1
	return _ahead_bounds


## The boxes it would cover at each of the first [param count] of [param offsets] (as
## [method rects_ahead]) if it showed [param words] from now and popped for them, as a number that
## takes an amount does. Its words' boxes come from their characters' widths ([method width_of]),
## so no words are measured, and nothing it keeps changes: a join is tried on this.
func rects_grown(words: String, offsets: PackedFloat64Array, count: int) -> Array[Rect2]:
	var settled: Rect2 = _box_of(words, scale_factor)
	var popped: Rect2 = _box_of(words, scale_factor + 1)
	var grown: Rect2 = popped
	grown.position += (settled.get_center() - popped.get_center()).round()
	var found: Array[Rect2] = []
	for index: int in count:
		var at_age: float = age + offsets[index]
		if at_age >= life:
			break
		var shape: Rect2 = settled
		if offsets[index] < FightNumbers.POP_SECONDS:
			shape = grown
		elif pops and at_age < POP_TIME:
			shape = popped
		found.append(Rect2(shape.position + position_at(at_age), shape.size))
	return found


## How wide [param words] are at font size [param font_px], from the widths of their characters.
static func width_of(words: String, font_px: int) -> float:
	var native: float = 0.0
	for index: int in words.length():
		var code: int = words.unicode_at(index)
		if not _widths.has(code):
			_widths[code] = PixelText.font().get_char_size(code, PixelText.SIZE).x
			texts_measured += 1
		native += _widths[code]
	return native * font_px / PixelText.SIZE


## [method box] of [param words] at [param factor] times the font's size, from the widths of their
## characters.
static func _box_of(words: String, factor: int) -> Rect2:
	var font: Font = PixelText.font()
	var font_px: int = PixelText.SIZE * factor
	var width: float = width_of(words, font_px)
	var top: float = font.get_ascent(font_px)
	var bottom: float = font.get_descent(font_px)
	return Rect2(-floori(width / 2.0), -top, width + factor, top + bottom + factor)


## True while nothing [method rects_ahead] was worked out from has changed.
func _ahead_holds() -> bool:
	return (
		_ahead_age == age
		and _ahead_exact == _exact
		and _ahead_velocity == velocity
		and _ahead_gravity == gravity
		and _ahead_sway == sway
		and _ahead_sway_period == sway_period
		and _ahead_life == life
		and _ahead_scale == scale_factor
		and _ahead_pops == pops
		and _ahead_text == text
		and _ahead_big == big
		and _ahead_band == band
		and _ahead_grown == grown_at
	)


## The box it covers now, where it is drawn (its outline too).
func rect() -> Rect2:
	var shape: Rect2 = box_at(age)
	if outline:
		var factor: float = float(font_size()) / PixelText.SIZE
		shape = shape.grow(factor)
	return Rect2(shape.position + position, shape.size)


## The box [param words] cover at font size [param font_px], around the centre of its baseline.
static func box(words: String, font_px: int) -> Rect2:
	texts_measured += 1
	var font: Font = PixelText.font()
	var factor: int = font_px / PixelText.SIZE
	var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
	var top: float = font.get_ascent(font_px)
	var bottom: float = font.get_descent(font_px)
	return Rect2(-floori(width / 2.0), -top, width + factor, top + bottom + factor)


## [method box] of [member text] at [param font_px], shaped once per text and size.
func _box(font_px: int) -> Rect2:
	if text != _boxed_text:
		_boxes.clear()
		_boxed_text = text
	if not _boxes.has(font_px):
		_boxes[font_px] = box(text, font_px)
	return _boxes[font_px]


## The font size it is drawn at [param at_age] seconds old: its box changes only with this.
func size_at(at_age: float) -> int:
	var popped: bool = (pops and at_age < POP_TIME) or _grown(at_age)
	return PixelText.SIZE * (scale_factor + (1 if popped else 0))


## True while it pops at [param at_age] seconds old for an amount it took.
func _grown(at_age: float) -> bool:
	return grown_at >= 0.0 and at_age >= grown_at and at_age < grown_at + FightNumbers.POP_SECONDS


## Its scale at [param at_age] seconds old: 1 once its pop by scale is over.
func grow_at(at_age: float) -> float:
	if at_age < grow_rise:
		return lerpf(grow_from, grow_peak, ease(at_age / grow_rise, 0.5))
	if at_age < grow_rise + grow_settle:
		return lerpf(grow_peak, 1.0, (at_age - grow_rise) / grow_settle)
	return 1.0


func _place() -> void:
	position = position_at(age) + jolt
	if grow_rise + grow_settle > 0.0 and (age <= grow_rise + grow_settle or scale != Vector2.ONE):
		scale = Vector2.ONE * grow_at(age)
	queue_redraw()


func _draw() -> void:
	var font: Font = PixelText.font()
	var font_px: int = font_size()
	var factor: int = font_px / PixelText.SIZE
	var shape: Rect2 = box_at(age)
	var left := Vector2(shape.position.x, shape.position.y - _box(font_px).position.y)
	var shadow := Vector2(factor, factor)
	var ink: Color = UiColours.colour(SHADE)
	if outline:
		for x: int in [-1, 0, 1]:
			for y: int in [-1, 0, 1]:
				var at: Vector2 = left + Vector2(x, y) * factor
				draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)
	draw_string(font, left + shadow, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)
	draw_string(font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, color)
