class_name AutoBuySwitch
extends UiButton
## The Camp's Auto-buy switch, at the foot of its Upgrades and Buildings tabs: a quiet button whose
## words say its state ([code]Auto-buy on[/code], [code]Auto-buy off[/code]) after a small
## sliding switch that shows it, and its key in a cap. Off, the switch's knob is
## [code]soft[/code] at its left in an [code]edge[/code] track; on, it is [code]bone[/code] at its
## right in a [code]soft[/code] track on [code]mid[/code]. It is [member UiButton.lit] while on,
## but draws no line under its words: the switch says it, and a line would make it read as a tab.

## The button's height: a line of words and a pixel either side, lower than a boxed button's so
## the foot it stands in costs the window no more than a line.
const HEIGHT: int = UiText.LINE_HEIGHT + 2
## The switch's track, in UI pixels, and its knob.
const TRACK: Vector2 = Vector2(17, 9)
const KNOB: Vector2 = Vector2(5, 5)

## A clear picture the size of the track: the button lays its words out after it, and the switch
## is painted in its place.
static var _room: ImageTexture

## The knob's box in the last draw, in the button's pixels. Tests read it.
var knob_drawn: Rect2 = Rect2()


func _init(key: String = "") -> void:
	super("Auto-buy off", "")
	name = "AutoBuy"
	quiet = true
	icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _room == null:
		var blank: Image = Image.create_empty(int(TRACK.x), int(TRACK.y), false, Image.FORMAT_RGBA8)
		_room = ImageTexture.create_from_image(blank)
	icon = _room
	ButtonRoom.tighten(self, (HEIGHT - UiText.LINE_HEIGHT) / 2)
	key_cap = true
	key_hint = key


## Shows auto-buy as [param on]: the words, the switch, and lit.
func show_on(on: bool) -> void:
	var words: String = "Auto-buy on" if on else "Auto-buy off"
	if text != words:
		text = words
	lit = on


func _band() -> Rect2:
	return Rect2()


func _draw() -> void:
	super._draw()
	var track: Rect2 = icon_rect()
	if is_held():
		track.position.y += SINK
	var on: bool = lit
	draw_rect(track, UiColours.colour(UiColours.SOFT if on else UiColours.EDGE))
	draw_rect(track.grow(-1.0), UiColours.colour(UiColours.MID if on else UiColours.FILL))
	var inset: float = 2.0
	var x: float = track.end.x - inset - KNOB.x if on else track.position.x + inset
	knob_drawn = Rect2(Vector2(x, track.position.y + inset), KNOB)
	draw_rect(knob_drawn, UiColours.colour(UiColours.BONE if on else UiColours.SOFT))
