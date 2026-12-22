class_name PriceButton
extends UiButton
## A Camp row's buy button: its price with the gold coin before it, as the purse and the Looks
## plates ([HeroLooksMarks]) show gold, so the words carry only numbers, and the resource's icon
## after them: [code][coin] 149 + 6 [bone][/code]. Coin, words and icon stand centred together
## as one, [constant ICON_GAP] pixels between the words and the icon; on a button that is off
## the coin and the icon are dim.
##
## A price of some of every resource ([method show_each]) names them by their pictures: every
## resource's icon side by side where the one icon stands on any other price, in the purse's
## order: [code][coin] 4,000 + 1 [cap][clay][bone][ember][/code] is 4,000 gold and one of each
## of the four. Each resource the party is short of is marked with a [constant MARK_WIDE]-pixel
## [code]bone[/code] line under its icon, drawn whole while the icons of those it holds are dim
## on a button that is off, so the missing ones stand out.
##
## While only gold is missing, a thin bar at the button's foot shows how much of it is held
## ([method show_saved]).

## UI pixels from the coin's left to the words: its drawn width and the gap after it.
const COIN_ROOM: int = 15
## UI pixels from the words to the icon, or to the first of a price of every resource's.
const ICON_GAP: int = 4
## UI pixels between two icons of a price of every resource, and from an icon's bottom to the
## line marking it short; the line's width and height.
const EACH_GAP: int = 2
const MARK_GAP: int = 2
const MARK_WIDE: int = 6
const MARK_TALL: int = 1
## The bar of the gold held: UI pixels from the button's sides and foot, and its height.
const SAVED_INSET: int = 4
const SAVED_TALL: int = 2

## Where the coin was last drawn, in the button's own pixels; no area before it is.
var coin_drawn: Rect2 = Rect2()
## The resources a price of every resource shows, in order, and which of them the party is short
## of; empty on any other price.
var each: Array[StringName] = []
var lacking: Array[bool] = []
## Where the last draw put each of [member each]'s icons, the tint it gave each, and the lines it
## drew under those short. Tests read them.
var each_drawn: Array[Rect2] = []
var each_tints: PackedColorArray = []
var marks_drawn: Array[Rect2] = []
## UI pixels of the gold's bar that are filled; -1 while no bar shows.
var saved: int = -1


func _init() -> void:
	super("")


## The UI pixels [param count] icons of a price of every resource take side by side.
static func strip_width(count: int) -> int:
	if count <= 0:
		return 0
	return count * int(ResourceIcon.SIZE.x) + (count - 1) * EACH_GAP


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


## Shows the price as one of every resource in [param ids], with those [param short] marked;
## empty [param ids] for a price of one resource or none. Draws again only on a change.
func show_each(ids: Array[StringName], short: Array[bool]) -> void:
	if ids == each and short == lacking:
		return
	each = ids.duplicate()
	lacking = short.duplicate()
	queue_redraw()


## The words' line: after the coin, the coin, words and any icon centred as one.
func name_rect() -> Rect2:
	var line: Rect2 = super.name_rect()
	if line.has_area():
		line.position.x = _group_left() + COIN_ROOM
	return line


## The icon, or the icons of a price of every resource as one, [constant ICON_GAP] after the
## words.
func icon_rect() -> Rect2:
	var wide: int = _picture_width()
	if wide == 0 or text.is_empty():
		return super.icon_rect()
	var tall: float = ResourceIcon.SIZE.y if icon == null else icon.get_size().y
	var left: float = _group_left() + COIN_ROOM + _plain_width() + ICON_GAP
	return Rect2(left, floorf((size.y - tall) / 2.0), wide, tall)


func hinted_width() -> int:
	var strip: int = strip_width(each.size())
	if strip > 0:
		strip += ICON_GAP
	return super.hinted_width() + COIN_ROOM + strip


## The width of what follows the words: the icon, or a price of every resource's icons; 0 for
## none.
func _picture_width() -> int:
	if not each.is_empty():
		return strip_width(each.size())
	return int(icon.get_size().x) if icon != null else 0


## Where the coin, words and icon begin, in the button's own pixels, standing centred as one.
func _group_left() -> float:
	var wide: float = COIN_ROOM + _plain_width()
	var pictured: int = _picture_width()
	if pictured > 0:
		wide += ICON_GAP + pictured
	return floorf((size.x - wide) / 2.0)


func _draw() -> void:
	super._draw()
	_draw_saved()
	_draw_each()
	coin_drawn = Rect2()
	var coin: Texture2D = HeroLooksMarks.coin_picture()
	var line: Rect2 = name_rect()
	if coin == null or not line.has_area():
		return
	var at := Vector2(
		line.position.x - COIN_ROOM - HeroLooksMarks.COIN_INSET.x,
		floorf(size.y / 2.0) - 8.0 + sunk_drawn
	)
	draw_texture(coin, at, HeroLooksMarks.DIM_COIN if disabled else Color.WHITE)
	coin_drawn = Rect2(at + HeroLooksMarks.COIN_INSET, Vector2(11, 11))


func _draw_saved() -> void:
	if saved < 0:
		return
	var at := Vector2(SAVED_INSET, size.y - SAVED_INSET - SAVED_TALL)
	var room := Vector2(size.x - 2 * SAVED_INSET, SAVED_TALL)
	draw_rect(Rect2(at, room), UiColours.colour(UiColours.MID))
	draw_rect(Rect2(at, Vector2(saved, SAVED_TALL)), UiColours.colour(UiColours.SOFT))


## Draws the icons of a price of every resource and marks those the party is short of.
func _draw_each() -> void:
	each_drawn.clear()
	each_tints.clear()
	marks_drawn.clear()
	if each.is_empty():
		return
	var strip: Rect2 = icon_rect()
	var bone: Color = UiColours.colour(UiColours.BONE)
	for i: int in each.size():
		var at := Vector2(strip.position.x + i * (ResourceIcon.SIZE.x + EACH_GAP), strip.position.y)
		at.y += sunk_drawn
		var short: bool = i < lacking.size() and lacking[i]
		var tint: Color = ICON_OFF if disabled and not short else Color.WHITE
		var picture: Texture2D = ResourceIcon.texture(each[i])
		if picture != null:
			draw_texture_rect(picture, Rect2(at, ResourceIcon.SIZE), false, tint)
		each_drawn.append(Rect2(at, ResourceIcon.SIZE))
		each_tints.append(tint)
		if short:
			var inset: float = floorf((ResourceIcon.SIZE.x - MARK_WIDE) / 2.0)
			var mark := Rect2(
				at.x + inset, at.y + ResourceIcon.SIZE.y + MARK_GAP, MARK_WIDE, MARK_TALL
			)
			draw_rect(mark, bone)
			marks_drawn.append(mark)
