class_name PriceButton
extends UiButton
## A Camp row's buy button: its price with the gold coin before it, as the purse and the Looks
## plates ([HeroLooksMarks]) show gold, so the words carry only numbers: [code][coin] 149 + 6
## [bone][/code]. The coin and the words stand centred together in what the resource's icon at
## the right leaves; on a button that is off the coin is dim.

## UI pixels from the coin's left to the words: its drawn width and the gap after it.
const COIN_ROOM: int = 15

## Where the coin was last drawn, in the button's own pixels; no area before it is.
var coin_drawn: Rect2 = Rect2()


func _init() -> void:
	super("")


## The words' line, moved right by half the coin's room so coin and words are centred as one.
func name_rect() -> Rect2:
	var line: Rect2 = super.name_rect()
	if line.has_area():
		line.position.x += floorf(COIN_ROOM / 2.0)
	return line


func hinted_width() -> int:
	return super.hinted_width() + COIN_ROOM


func _draw() -> void:
	super._draw()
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
