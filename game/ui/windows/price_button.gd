class_name PriceButton
extends UiButton
## A Camp row's buy button: its price with the gold coin before it, as the purse and the Looks
## plates ([HeroLooksMarks]) show gold, so its words carry only a number, coin and number centred
## as one; on a button that is off the coin is dim.
##
## A price that asks resources too ([method show_parts]) has them under the gold, each a
## [PricePart]: its icon and its number, side by side in one line, or two and two when the four
## are too long for one. A part the party holds is in the button's own colour, its icon dim on a
## button that is off. One it lacks says what is held of what is asked, and one a swap pays for
## has a pair of arrows after its number ([constant SWAP_MARK]); both are [code]bone[/code] with
## the icon whole.
##
## While only gold is missing, a thin bar at the button's foot shows how much of it is held
## ([method show_saved]). Missing beside a resource, its amount is drawn as a lacking part's is
## ([method show_gold_lacking]).

## UI pixels from the coin's left to the words: its drawn width and the gap after it.
const COIN_ROOM: int = 15
## UI pixels from a part's icon to its number, and from that to the swap's arrows.
const ICON_GAP: int = 3
const SWAP_GAP: int = 2
## The least and the most UI pixels between two parts in a line, and what a line keeps clear of
## the button's sides.
const PART_GAP: int = 5
const PART_GAP_MOST: int = 9
const SIDE_ROOM: int = 2
## The button's height with no line of parts under the gold, with one and with two, and from one
## line's top to the next.
const TALL: Array[int] = [28, 38, 46]
const PITCH: Array[int] = [0, 12, 11]
## The arrows of a part a swap pays for, one each way: their size, and their strokes.
const SWAP_SIZE: Vector2 = Vector2(7, 7)
const SWAP_MARK: Array[Rect2] = [
	Rect2(0, 1, 7, 1),
	Rect2(5, 0, 1, 1),
	Rect2(5, 2, 1, 1),
	Rect2(0, 5, 7, 1),
	Rect2(1, 4, 1, 1),
	Rect2(1, 6, 1, 1),
]
## The bar of the gold held: UI pixels from the button's sides and foot, and its height.
const SAVED_INSET: int = 4
const SAVED_TALL: int = 2

## Where the coin was last drawn, in the button's own pixels; no area before it is.
var coin_drawn: Rect2 = Rect2()
## The resources the price asks, in the purse's order, and where each stands; empty for a price
## in gold alone.
var parts: Array[PricePart] = []
var places: Array[Rect2] = []
## What the last draw gave each of [member parts], its number's colour and its icon's tint, and
## the swap's arrows it drew. Tests read them.
var inks_drawn: PackedColorArray = []
var tints_drawn: PackedColorArray = []
var swaps_drawn: Array[Rect2] = []
## UI pixels of the gold's bar that are filled; -1 while no bar shows.
var saved: int = -1
## True while the gold's amount is drawn as lacking.
var gold_lacking: bool = false
## The colour and the coin's tint the last draw gave the gold. Tests read them.
var gold_ink_drawn: Color
var coin_tint_drawn: Color

## The lines of parts under the gold: 0 to 2.
var _below: int = 0


func _init() -> void:
	super("")


## The UI pixels a bar [param wide] less its insets fills for [param held] of [param price] gold:
## never all of them while any is missing.
static func saved_pixels(held: int, price: int, wide: float) -> int:
	var room: float = wide - 2 * SAVED_INSET
	return clampi(floori(room * held / maxi(price, 1)), 0, int(room))


## Fills [param pixels] of the gold's bar ([method saved_pixels]); -1 for no bar. Draws again only
## on a change.
func show_saved(pixels: int) -> void:
	if saved == pixels:
		return
	saved = pixels
	queue_redraw()


## Draws the gold's amount as a part that is lacking, or in the button's own colour. Draws again
## only on a change.
func show_gold_lacking(on: bool) -> void:
	if gold_lacking == on:
		return
	gold_lacking = on
	queue_redraw()


## Shows [param asked] under the gold, in a button as wide as it stands and as tall as its lines
## take ([constant TALL]).
func show_parts(asked: Array[PricePart]) -> void:
	parts = asked
	var room: float = size.x - 2 * (1 + SIDE_ROOM)
	var a_line: int = parts.size()
	if _line_width(a_line) > room:
		a_line = ceili(parts.size() / 2.0)
	_below = ceili(float(parts.size()) / a_line) if a_line > 0 else 0
	custom_minimum_size.y = TALL[_below]
	size.y = TALL[_below]
	_place_parts(a_line, room)
	queue_redraw()


## Where the bar of the gold held stands, whole.
func saved_rect() -> Rect2:
	return Rect2(
		SAVED_INSET, size.y - SAVED_INSET - SAVED_TALL, size.x - 2 * SAVED_INSET, SAVED_TALL
	)


## The gold's line: after the coin, the two centred as one; the first line of a price that asks
## resources too.
func name_rect() -> Rect2:
	var line: Rect2 = super.name_rect()
	if line.has_area():
		line.position.x = floorf((size.x - COIN_ROOM - _plain_width()) / 2.0) + COIN_ROOM
		if not parts.is_empty():
			line.position.y = _line_top(0)
	return line


func hinted_width() -> int:
	return super.hinted_width() + COIN_ROOM


static func _part_width(part: PricePart) -> float:
	var wide: float = ResourceIcon.SIZE.x + ICON_GAP + part.words_wide
	if part.state == PricePart.State.COVERED:
		wide += SWAP_GAP + SWAP_SIZE.x
	return wide


## The widest of [member parts].
func _widest() -> float:
	var most: float = 0.0
	for part: PricePart in parts:
		most = maxf(most, _part_width(part))
	return most


## The least UI pixels the first [param count] of [member parts] take side by side.
func _line_width(count: int) -> float:
	var wide: float = maxi(count - 1, 0) * PART_GAP
	for i: int in count:
		wide += _part_width(parts[i])
	return wide


## Lays [member parts] out [param a_line] to a line, in [param room] UI pixels, each line centred.
## In two lines every part takes the widest one's room, so they stand in columns.
func _place_parts(a_line: int, room: float) -> void:
	places.clear()
	if parts.is_empty():
		return
	var folded: bool = a_line < parts.size()
	var widest: float = _widest()
	var wide: float = widest * a_line if folded else _line_width(a_line) - (a_line - 1) * PART_GAP
	var gap: float = 0.0
	if a_line > 1:
		gap = minf(floorf((room - wide) / (a_line - 1)), PART_GAP_MOST)
	var left: float = floorf((size.x - wide - gap * (a_line - 1)) / 2.0)
	var x: float = left
	for i: int in parts.size():
		if i % a_line == 0:
			x = left
		var top: float = _line_top(1 + i / a_line)
		places.append(Rect2(x, top, _part_width(parts[i]), UiText.LINE_HEIGHT))
		x += (widest if folded else _part_width(parts[i])) + gap


## The top of line [param index] (0 the gold's) of a price that asks resources, the lines centred
## together.
func _line_top(index: int) -> float:
	var pitch: int = PITCH[_below]
	return floorf((size.y - pitch * _below - UiText.LINE_HEIGHT) / 2.0) + index * pitch


func _draw() -> void:
	var own_ink: Color = text_drawn
	if gold_lacking:
		text_drawn = UiColours.colour(UiColours.BONE)
	gold_ink_drawn = text_drawn
	super._draw()
	text_drawn = own_ink
	_draw_saved()
	_draw_parts()
	coin_drawn = Rect2()
	var coin: Texture2D = HeroLooksMarks.coin_picture()
	var line: Rect2 = name_rect()
	if coin == null or not line.has_area():
		return
	var middle: float = size.y / 2.0 if parts.is_empty() else line.get_center().y + 0.5
	var at := Vector2(
		line.position.x - COIN_ROOM - HeroLooksMarks.COIN_INSET.x, floorf(middle) - 8.0 + sunk_drawn
	)
	coin_tint_drawn = HeroLooksMarks.DIM_COIN if disabled and not gold_lacking else Color.WHITE
	draw_texture(coin, at, coin_tint_drawn)
	coin_drawn = Rect2(at + HeroLooksMarks.COIN_INSET, Vector2(11, 11))


func _draw_saved() -> void:
	if saved < 0:
		return
	var bar: Rect2 = saved_rect()
	draw_rect(bar, UiColours.colour(UiColours.MID))
	bar.size.x = saved
	draw_rect(bar, UiColours.colour(UiColours.SOFT))


func _draw_parts() -> void:
	inks_drawn.clear()
	tints_drawn.clear()
	swaps_drawn.clear()
	for i: int in parts.size():
		var part: PricePart = parts[i]
		var held: bool = part.state == PricePart.State.HELD
		var ink: Color = text_drawn if held else UiColours.colour(UiColours.BONE)
		var tint: Color = ICON_OFF if held and disabled else Color.WHITE
		# An icon stands on the numbers' baseline.
		var base: Vector2 = places[i].position + Vector2(0, UiText.ASCENT + sunk_drawn)
		var picture: Texture2D = ResourceIcon.texture(part.id)
		if picture != null:
			var icon_at: Vector2 = base - Vector2(0, ResourceIcon.SIZE.y)
			draw_texture_rect(picture, Rect2(icon_at, ResourceIcon.SIZE), false, tint)
		base.x += ResourceIcon.SIZE.x + ICON_GAP
		draw_string(
			UiText.font(), base, part.words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, ink
		)
		inks_drawn.append(ink)
		tints_drawn.append(tint)
		if part.state == PricePart.State.COVERED:
			_draw_swap(base + Vector2(part.words_wide + SWAP_GAP, -SWAP_SIZE.y - 1), ink)


func _draw_swap(at: Vector2, ink: Color) -> void:
	for stroke: Rect2 in SWAP_MARK:
		draw_rect(Rect2(at + stroke.position, stroke.size), ink)
	swaps_drawn.append(Rect2(at, SWAP_SIZE))
