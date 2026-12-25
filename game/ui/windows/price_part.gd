class_name PricePart
extends RefCounted
## One resource or material of a price as a button shows it ([PriceButton], a draught's
## [DraughtsPanel.PourButton]): which, whether enough of it is held, and the number beside its
## picture. Held, it says the amount that will be paid ([code]8[/code]); lacking, what
## is held of what is asked ([code]3/8[/code]). Every button draws one through [method paint].

## HELD: the party has enough. LACKING: it has not.
enum State { HELD, LACKING }

## From this many on an amount is told in whole thousands ("42k"); from [constant TENTHS_FROM] in
## thousands and tenths ("1.2k").
const THOUSANDS_FROM: int = 10_000
const TENTHS_FROM: int = 1000
## UI pixels from the picture to the number.
const ICON_GAP: int = 3

var id: StringName
var state: State
var words: String
## The UI pixels [member words] ink.
var words_wide: float
## Its picture, null for none, and the times its own size it is drawn.
var picture: Texture2D
var times: float
## The UI pixels the picture and the number take, side by side.
var wide: float
## What the last [method paint] gave it: its number's colour, and its picture's tint and place.
## Tests read them.
var ink_drawn: Color
var tint_drawn: Color
var picture_drawn: Rect2 = Rect2()


func _init(resource: StringName, stands: State, held: int, asked: int, scaled: float = 1.0) -> void:
	id = resource
	times = scaled
	state = stands
	words = short(asked, true)
	if state == State.LACKING:
		words = "%s/%s" % [short(held, false), words]
	words_wide = UiText.width(words) - UiText.SPACING
	picture = TradeWords.icon(id)
	wide = (picture.get_width() * times if picture != null else 0.0) + ICON_GAP + words_wide


## Draws the picture and then the number on [param on], the number's baseline at
## [param base]'s and the picture standing on it, or, drawn larger than its own size, in the
## middle of the number's line. Held, it is in [param own], the button's own
## colour, its picture dim when the button is [param off]; lacking, [code]bone[/code] with the
## picture whole.
func paint(on: CanvasItem, base: Vector2, own: Color, off: bool) -> void:
	var held: bool = state == State.HELD
	ink_drawn = own if held else UiColours.colour(UiColours.BONE)
	tint_drawn = UiButton.ICON_OFF if held and off else Color.WHITE
	picture_drawn = Rect2()
	if picture != null:
		var drawn: Vector2 = picture.get_size() * times
		var up: float = drawn.y
		if times > 1.0:
			up = UiText.ASCENT - floorf((UiText.LINE_HEIGHT - drawn.y) / 2.0)
		picture_drawn = Rect2(base - Vector2(0, up), drawn)
		on.draw_texture_rect(picture, picture_drawn, false, tint_drawn)
	var at := Vector2(base.x + wide - words_wide, base.y)
	on.draw_string(UiText.font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, ink_drawn)


## The resources of a price of [param needed] of [param def]'s own resource, or of every one, in
## the purse's order; empty for a price in gold alone.
static func of_price(def: UpgradeDef, needed: int, party: Party) -> Array[PricePart]:
	var parts: Array[PricePart] = []
	if needed <= 0:
		return parts
	for resource: StringName in Content.resource_ids():
		if asks(def, resource):
			var held: int = party.resource(resource)
			parts.append(PricePart.new(resource, state_of(held, needed), held, needed))
	return parts


## The resources of [param paid] ([method Upgrades.payment]), each held, in the purse's order.
static func of_payment(paid: Dictionary[StringName, int]) -> Array[PricePart]:
	var parts: Array[PricePart] = []
	for resource: StringName in Content.resource_ids():
		var count: int = paid.get(resource, 0)
		if count > 0:
			parts.append(PricePart.new(resource, State.HELD, count, count))
	return parts


## True when a price of [param def] asks resource [param resource].
static func asks(def: UpgradeDef, resource: StringName) -> bool:
	return def.every_resource or def.resource == resource


static func state_of(held: int, asked: int) -> State:
	return State.HELD if held >= asked else State.LACKING


## [param count] as a part tells it: whole below [constant TENTHS_FROM], then to a tenth of a
## thousand, and from [constant THOUSANDS_FROM] to a whole one, up or down. What is asked goes up
## and what is held down, so a part that is short never reads as enough.
static func rounded(count: int, up: bool) -> int:
	var unit: int = 1
	if count >= THOUSANDS_FROM:
		unit = 1000
	elif count >= TENTHS_FROM:
		unit = 100
	return (count + unit - 1 if up else count) / unit * unit


## [param count] [method rounded], in words: [code]950[/code], [code]1.2k[/code],
## [code]42k[/code].
static func short(count: int, up: bool) -> String:
	var told: int = rounded(count, up)
	if told < THOUSANDS_FROM:
		return UiFormat.short_count(told, up, TENTHS_FROM)
	return "%dk" % (told / 1000)
