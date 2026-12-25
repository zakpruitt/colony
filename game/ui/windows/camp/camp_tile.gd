class_name CampTile
extends Control
## One tile of the Works tab's row ([CampStrip]) or of the frame's [CampWatch]: a picture where it
## is given one, a name after it, one short value at its right and a bar under both. While it waits
## for the player ([member waits]) its border and value are [code]gold[/code]; while the tab shows
## what it stands for ([member lit]) it stands on [code]mid[/code], in a [code]bone[/code] border
## when it does not wait; what cannot be used yet is all [code]faint[/code], its picture dim, with
## no bar. A click anywhere on it says [signal pressed].

signal pressed

const TALL: float = 24.0
## UI pixels inside the border, across, and from the tile's top to its words and to its bar.
const PAD: float = 6.0
const WORDS_TOP: float = 3.0
const BAR_TOP: float = 18.0
const BAR_TALL: int = 3
## The least UI pixels between the name and the value.
const WORDS_GAP: float = 6.0
## UI pixels from the tile's left to its picture, and from the picture to the words.
const PICTURE_IN: float = 5.0
const PICTURE_GAP: float = 5.0

var id: StringName
var title: Label
var value: Label
var bar: UiBar
## Its picture; null for a tile with none.
var picture: TextureRect
## True while there is something for the player to do.
var waits: bool = false
## True while what it stands for cannot be used yet.
var locked: bool = true
## True while what it stands for is what the Camp shows.
var lit: bool = false:
	set(value):
		if lit != value:
			lit = value
			queue_redraw()
## What the value and the bar were last made from.
var seen := ShownValues.new()

var _under_mouse: bool = false
## Where the name and the bar start.
var _left: float = PAD
## See [method needed_width].
var _needed: float = 0.0
## How wide the value inks, as last worded.
var _value_ink: float = 0.0


func _init(tile_id: StringName, called: String, look: Texture2D = null) -> void:
	id = tile_id
	name = "%sTile" % String(tile_id).to_pascal_case()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size.y = TALL
	if look != null:
		picture = TextureRect.new()
		picture.name = "Picture"
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = look
		picture.position = Vector2(PICTURE_IN, floorf((TALL - CampIcons.SIZE) / 2.0))
		add_child(picture)
		_left = PICTURE_IN + CampIcons.SIZE + PICTURE_GAP
	title = WindowText.label("Title", called, UiColours.BONE)
	title.position = Vector2(_left, WORDS_TOP)
	add_child(title)
	value = WindowText.label("Value", "", UiColours.SOFT)
	add_child(value)
	bar = UiBar.new(UiColours.SOFT, &"", BAR_TALL)
	add_child(bar)
	resized.connect(_place)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))


## Shows [param words] as the value: gold with [param waiting], and with [param shut] the whole
## tile faint.
func word(words: String, waiting: bool = false, shut: bool = false) -> void:
	locked = shut
	WindowText.set_text(value, words)
	WindowText.set_colour(title, UiColours.FAINT if shut else UiColours.BONE)
	var rest: StringName = UiColours.FAINT if shut else UiColours.SOFT
	WindowText.set_colour(value, UiColours.GOLD if waiting else rest)
	if picture != null:
		picture.self_modulate = UiButton.ICON_OFF if shut else Color.WHITE
	if waits != waiting:
		waits = waiting
		queue_redraw()
	# Worded on kills (a request's count): kept widths, and the value's asked for once.
	_value_ink = FrameInk.of(words)
	_needed = _left + FrameInk.of(title.text) + WORDS_GAP + _value_ink + PAD
	_place()


## The width its words need to stand apart, as last worded, in UI pixels.
func needed_width() -> float:
	return _needed


## Fills the bar to [param share] in [param colour]; hides it for [constant CampProgress.NONE].
func fill(share: float, colour: StringName) -> void:
	var shown: bool = share >= 0.0
	if bar.visible != shown:
		bar.visible = shown
	if shown:
		bar.fill = colour
		bar.fraction = CampProgress.in_pixels(share, bar.size.x)


func _place() -> void:
	value.position = Vector2(size.x - PAD - _value_ink, WORDS_TOP)
	bar.position = Vector2(_left, BAR_TOP)
	bar.size = Vector2(maxf(size.x - _left - PAD, 0.0), BAR_TALL)


func _point(on: bool) -> void:
	_under_mouse = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	accept_event()
	pressed.emit()


func _draw() -> void:
	var edge: StringName = UiColours.SOFT if _under_mouse else UiColours.EDGE
	if lit:
		edge = UiColours.BONE
	if waits:
		edge = UiColours.GOLD
	draw_rect(Rect2(Vector2.ZERO, size), UiColours.colour(edge))
	draw_rect(
		Rect2(Vector2.ONE, size - Vector2(2, 2)),
		UiColours.colour(UiColours.MID if lit else UiColours.FILL)
	)
