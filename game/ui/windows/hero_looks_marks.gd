class_name HeroLooksMarks
extends RefCounted
## What a Looks page row ([HeroLooksPage]) draws round its state at its right, so how it stands
## reads without a tooltip and in the shop's own terms ([ShopRow]): a price on a plate with the
## gold coin before it, its border [code]gold[/code] while the party can pay (a click buys) and
## dashed [code]faint[/code] with the coin dim while it cannot; a buy asking for its second click
## on a lit plate ([code]mid[/code], a [code]gold_hot[/code] border); a tick in the class's colour
## before [code]Worn[/code]. [code]Owned[/code] and what is missing stand bare. Every plate is at
## least [constant PLATE_LEAST] wide, so a column of prices lines up: the coin at the plate's
## left, the number at its right.

## UI pixels between a plate's border and its words, the room the coin takes before a price, and
## the plate's distance from the row's top and foot.
const PAD: float = 5.0
const COIN_ROOM: float = 14.0
const PLATE_INSET: float = 2.0
## The least width of a plate: room for the coin and the longest price.
const PLATE_LEAST: float = 92.0
## How long a dash of an off plate's border is, and the step from one dash to the next.
const DASH: float = 2.0
const DASH_STEP: float = 4.0
## How strongly a coin shows on a plate the party cannot pay for.
const DIM_COIN: Color = Color(1, 1, 1, 0.4)
## The coin's place in its 16x16 part: its drawn pixels start this far in.
const COIN_INSET: Vector2 = Vector2(3, 2)
## The size of its drawn pixels.
const COIN_SIZE: Vector2 = Vector2(11, 11)

static var _coin: Texture2D
static var _coin_read: bool = false


## True when a row in [param standing] carries a plate: a price, or a buy asked about.
static func plated(standing: HeroLooksWords.State) -> bool:
	return standing == HeroLooksWords.State.PRICE or standing == HeroLooksWords.State.ARMED


## UI pixels a row's state stands left of its right edge: room for a plate's border, kept by
## every state so all of them end on one line.
static func right_room() -> float:
	return PAD


## Draws on [param row] the marks round its state [param label]: in [param standing], with the
## party able to pay its price when [param can_pay], a worn tick in [param tint].
static func paint(
	row: Control, label: Label, standing: HeroLooksWords.State, can_pay: bool, tint: StringName
) -> void:
	var x: float = label.position.x
	var middle: float = floorf(row.size.y / 2.0)
	if standing == HeroLooksWords.State.WORN:
		_tick(row, Vector2(x - 15.0, middle - 4.0), UiColours.colour(tint))
		return
	if not plated(standing):
		return
	var asking: bool = standing == HeroLooksWords.State.ARMED
	var left: float = minf(x - PAD - (0.0 if asking else COIN_ROOM), row.size.x - PLATE_LEAST)
	var plate := Rect2(left, PLATE_INSET, row.size.x - left, row.size.y - 2.0 * PLATE_INSET)
	if asking:
		row.draw_rect(plate, UiColours.colour(UiColours.MID))
		_border(row, plate, UiColours.colour(&"gold_hot"), false)
		return
	_border(
		row, plate, UiColours.colour(UiColours.GOLD if can_pay else UiColours.FAINT), not can_pay
	)
	var coin: Texture2D = coin_picture()
	if coin != null:
		var at := Vector2(left + PAD - COIN_INSET.x, middle - 8.0)
		row.draw_texture(coin, at, Color.WHITE if can_pay else DIM_COIN)


## The gold coin of the HUD's icons, read once; null when the sheet has none.
static func coin_picture() -> Texture2D:
	if not _coin_read:
		_coin_read = true
		var sheet: PixelSheet = PixelSheet.load_sheet(HudFrame.ICONS_PATH)
		if sheet != null and sheet.has_part(&"coin"):
			_coin = sheet.part(&"coin")
	return _coin


## A one-pixel border round [param rect] in [param colour], in dashes when [param dashed].
static func _border(row: Control, rect: Rect2, colour: Color, dashed: bool) -> void:
	var r: Rect2 = Rect2(rect.position.floor(), rect.size.floor())
	if not dashed:
		row.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), colour)
		row.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), colour)
		row.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), colour)
		row.draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), colour)
		return
	var x: float = r.position.x
	while x < r.end.x:
		var wide: float = minf(DASH, r.end.x - x)
		row.draw_rect(Rect2(x, r.position.y, wide, 1), colour)
		row.draw_rect(Rect2(x, r.end.y - 1, wide, 1), colour)
		x += DASH_STEP
	var y: float = r.position.y
	while y < r.end.y:
		var tall: float = minf(DASH, r.end.y - y)
		row.draw_rect(Rect2(r.position.x, y, 1, tall), colour)
		row.draw_rect(Rect2(r.end.x - 1, y, 1, tall), colour)
		y += DASH_STEP


## A tick at [param at] (its top left) in [param colour], as the shop's [code]Mastered[/code] has.
static func _tick(row: Control, at: Vector2, colour: Color) -> void:
	for j: int in 4:
		row.draw_rect(Rect2(at.x + j, at.y + 3 + j, 2, 2), colour)
	for j: int in 7:
		row.draw_rect(Rect2(at.x + 3 + j, at.y + 6 - j, 2, 2), colour)
