class_name UiIcon
extends Control
## A framed slot showing one picture of a thing a player can gain: an ability, a camp upgrade, a
## paragon stat, a microskill or a pet, found by the thing's own id ([method picture]); a
## pet's is the first part of its sheet ([method PetDef.sheet]). Large, the 16x16 picture is drawn
## at twice its size (32 UI pixels) in a bevelled frame, or at three times (48, a talent tree's
## ability) in the same; small, at its own size in a thin one.
##
## The frame is [code]mid[/code] with a border, and no colour of it says a state but gold,
## for something to act on (docs/style-bible.md, "The UI in Deepglow"). Five states, told
## apart by more than colour: [b]owned[/b] (full colour, a [code]soft[/code] border, or with a
## [member tint] that colour's border and a wash of it inside), [b]ready[/b] (full colour, a
## [code]gold[/code] border that blinks), [b]locked[/b] (the picture dimmed, an
## [code]edge[/code] border), [b]closed[/b] (the picture dark and barely there on
## [code]fill[/code], a small padlock at the corner) and [b]choice[/b] (one of several to pick
## from, not the one picked: the picture a little dimmed, a [code]faint[/code] border, both
## bright under the mouse). The frame is square or has cut corners
## ([enum Shape]), can carry a short count at the bottom right in the UI font's equal-width
## digits, brightens under the mouse and emits [signal clicked] on a left click ([member
## shift_held] says, while its handlers run, whether Shift was down for it), then [signal
## double_clicked] when that click was the second of a double click. Owned and ready never share
## an edge colour, lit or not, at any point of the blink: owned keeps its edge under the mouse and
## brightens its picture instead.
##
## A ready slot blinks on the frame's clock ([method FramePiece.blink_dim]), so everything on
## screen that blinks does so together; [method advance], which its owner calls every frame,
## redraws it as the blink turns.

## A left click on the slot.
signal clicked
## The second left click of a double click, after its [signal clicked].
signal double_clicked

## How the thing stands for the player.
enum State { OWNED, READY, LOCKED, CLOSED, CHOICE }
## A square frame, or one with its corners cut (for actions and passives).
enum Shape { SQUARE, CUT }

## The sheets of pictures, one 16x16 part per thing, named for its id (assets/sprites/ui/), but
## for those of the classes ([method class_sheet]).
const SHEETS: Array[String] = [
	"res://assets/sprites/ui/pictures_upgrades.png",
	"res://assets/sprites/ui/pictures_paragon.png",
	"res://assets/sprites/ui/pictures_skills.png",
	"res://assets/sprites/ui/pictures_artifacts.png",
	"res://assets/sprites/ui/pictures_augments.png",
]
## A class's own sheet, by its id: a picture for each of its abilities.
const CLASS_SHEET: String = "res://assets/sprites/ui/pictures_%s.png"
## A picture's own size, in pixels.
const PICTURE_SIZE: Vector2 = Vector2(16, 16)
## The frame's width round the picture, large and small: an edge and a pixel of the fill, or
## the edge alone.
const LARGE_FRAME: float = 2.0
const SMALL_FRAME: float = 1.0
## Pixels cut from each corner of a [constant Shape.CUT] frame, large and small.
const LARGE_CUT: float = 4.0
const SMALL_CUT: float = 2.0
## How much of a [member tint] washes the inside of an owned slot, over [code]fill[/code].
const TINT_SHARE: float = 0.16
## The border's colour ready: whole, in the dim half of its blink, and under the mouse.
const READY: StringName = UiColours.GOLD
const READY_DIM: StringName = &"gold_dim"
const READY_LIT: StringName = &"gold_hot"
## How much of the picture's colour shows when locked, when closed, and on a choice not picked.
const LOCKED_TINT: Color = Color(0.5, 0.5, 0.5)
const CLOSED_TINT: Color = Color(0.16, 0.16, 0.18)
const CHOICE_TINT: Color = Color(0.7, 0.7, 0.7)
## The picture of a locked slot with [member closed_look]: a closed talent node's quarter.
const QUARTER_TINT: Color = Color(0.25, 0.25, 0.25)
## The picture's colour under the mouse, owned or ready: a little brighter than its own.
const LIT_TINT: Color = Color(1.3, 1.3, 1.3)
## The padlock, in 5x6 cells, drawn at the bottom right of a closed slot: [code]#[/code] its body
## and shackle, [code]k[/code] its keyhole. A cell is a pixel for every [constant LOCK_PER_CELL]
## of the frame's width, rounded: 1 in a small frame, 2 in a large one, 3 at three times, so the
## padlock keeps its share of the frame.
const LOCK_PER_CELL: float = 18.0
const LOCK: Array[String] = [".###.", "#...#", "#####", "##k##", "##k##", "#####"]

## The colour of a silhouette ([method silhouette]).
const SILHOUETTE: StringName = UiColours.FAINT

static var _pictures: Dictionary[StringName, Texture2D] = {}
static var _silhouettes: Dictionary[StringName, Texture2D] = {}
static var _loaded: bool = false

## The picture, inside the frame.
var picture_rect: TextureRect
## The count at the bottom right ("3", "12/20"), hidden when there is none.
var count_label: Label
## The name of a colour an owned slot takes for its border and washes its inside with (a
## hero's class's, for a thing that is that hero's); &"" for none.
var tint: StringName = &"":
	set(value):
		if tint != value:
			tint = value
			queue_redraw()
## A locked slot shown as a closed talent node is: [code]fill[/code] inside and the picture at
## a quarter. Set before it is shown.
var closed_look: bool = false
## True while the handlers of a left click made with Shift held run; false at any other time, so
## a [signal clicked] emitted otherwise reads no Shift.
var shift_held: bool = false

var _id: StringName
var _large: bool = true
var _times: float = 2.0
var _shape: Shape = Shape.SQUARE
var _state: State = State.OWNED
## Whether the last draw was in the blink's dim half.
var _dim: bool = false
var _lit: bool = false
var _over: Control
var _held: bool = false
var _offset: float = 0.0
var _lift: float = 0.0


## A slot for [param picture_id]'s picture: [param large] at twice its size in a bevelled frame
## ([param times] above 2: at that many times), or at its own size in a small one, with a square
## or cut-cornered frame ([param shape]).
func _init(
	picture_id: StringName, large: bool = true, shape: Shape = Shape.SQUARE, times: int = 2
) -> void:
	_id = picture_id
	_large = large
	_times = float(maxi(times, 2)) if large else 1.0
	_shape = shape
	name = "Icon_%s" % picture_id
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var border: float = _border()
	var shown: Vector2 = PICTURE_SIZE * _times
	size = shown + Vector2.ONE * border * 2.0
	custom_minimum_size = size
	pivot_offset = size / 2.0
	picture_rect = TextureRect.new()
	picture_rect.name = "Picture"
	picture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	picture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture_rect.position = Vector2.ONE * border
	picture_rect.size = shown
	picture_rect.texture = UiIcon.picture(picture_id)
	add_child(picture_rect)
	_over = Control.new()  # the padlock, drawn over the picture
	_over.name = "Over"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.size = size
	_over.draw.connect(_draw_over)
	add_child(_over)
	count_label = UiText.label("", UiColours.BONE, true)
	count_label.name = "Count"
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_label.add_theme_color_override(&"font_shadow_color", UiColours.colour(UiColours.FILL))
	count_label.add_theme_constant_override(&"shadow_offset_x", 1)
	count_label.add_theme_constant_override(&"shadow_offset_y", 1)
	count_label.visible = false
	add_child(count_label)
	set_process(false)
	visibility_changed.connect(_reset_motion)
	mouse_entered.connect(_set_lit.bind(true))
	mouse_exited.connect(_set_lit.bind(false))
	_apply()


## The path of class [param class_id]'s own sheet of pictures, or "" for a class that has none.
static func class_sheet(class_id: StringName) -> String:
	var path: String = CLASS_SHEET % class_id
	return path if ResourceLoader.exists(path) else ""


## The picture of the thing with id [param picture_id], or null when there is none.
static func picture(picture_id: StringName) -> Texture2D:
	_load()
	return _pictures.get(picture_id, null)


## The picture of the thing with id [param picture_id] as a plain silhouette: every pixel it
## draws in [constant SILHOUETTE], its shape and nothing else; null when it has no picture.
static func silhouette(picture_id: StringName) -> Texture2D:
	if _silhouettes.has(picture_id):
		return _silhouettes[picture_id]
	var seen: Texture2D = picture(picture_id)
	if seen == null:
		return null
	var image: Image = seen.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var plain: Color = UiColours.colour(SILHOUETTE)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				image.set_pixel(x, y, plain)
	var made: Texture2D = ImageTexture.create_from_image(image)
	_silhouettes[picture_id] = made
	return made


## True when the thing with id [param picture_id] has a picture.
static func has_picture(picture_id: StringName) -> bool:
	_load()
	return _pictures.has(picture_id)


## Shows the slot in [param shown] state.
func show_state(shown: State) -> void:
	if shown == _state:
		return
	_state = shown
	_apply()


## The state the slot shows.
func state() -> State:
	return _state


## Shows [param text] ("3", "12/20") at the bottom right; "" for none.
func set_count(text: String) -> void:
	count_label.visible = not text.is_empty()
	WindowText.set_text(count_label, text)
	count_label.position = (size - count_label.size - Vector2(1, 0)).floor()


## Redraws a ready slot when the blink has turned.
func advance(_delta: float) -> void:
	if _state != State.READY or _dim == FramePiece.blink_dim():
		return
	_dim = not _dim
	queue_redraw()


## The points of the frame's outer edge, clockwise from the top left: four for a square frame,
## eight for one with cut corners.
func outline() -> PackedVector2Array:
	var w: float = size.x
	var h: float = size.y
	if _shape == Shape.SQUARE:
		return PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	var c: float = _cut()
	return PackedVector2Array(
		[
			Vector2(c, 0),
			Vector2(w - c, 0),
			Vector2(w, c),
			Vector2(w, h - c),
			Vector2(w - c, h),
			Vector2(c, h),
			Vector2(0, h - c),
			Vector2(0, c),
		]
	)


## The name of the colour of the frame's edge now: the [member tint] or [code]soft[/code] when
## owned (under the mouse too: its picture brightens instead), [code]gold[/code] when ready (its
## dim on the blink's second half, its hot under the mouse), [code]edge[/code] when locked or
## closed, [code]faint[/code] under the mouse; [code]faint[/code] on a choice, [code]bone[/code]
## under the mouse.
func frame_colour() -> StringName:
	match _state:
		State.OWNED:
			return UiColours.SOFT if tint == &"" else tint
		State.READY:
			if _lit:
				return READY_LIT
			return READY_DIM if FramePiece.blink_dim() else READY
		State.CHOICE:
			return UiColours.BONE if _lit else UiColours.FAINT
	return UiColours.FAINT if _lit else UiColours.EDGE


## The colour inside the frame, behind the picture: [code]mid[/code], a wash of the
## [member tint] when owned with one, [code]fill[/code] when closed or locked with
## [member closed_look].
func fill_colour() -> Color:
	if _state == State.CLOSED or (_state == State.LOCKED and closed_look):
		return UiColours.colour(UiColours.FILL)
	if _state == State.OWNED and tint != &"":
		return UiColours.over(tint, TINT_SHARE)
	return UiColours.colour(UiColours.MID)


## True when the padlock shows (the slot is closed).
func has_lock() -> bool:
	return _state == State.CLOSED


## True while the mouse is on the slot.
func is_lit() -> bool:
	return _lit


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_held = button.pressed
		set_process(true)
		if not _held:
			return
		accept_event()
		shift_held = button.shift_pressed
		clicked.emit()
		if button.double_click:
			double_clicked.emit()
		shift_held = false


func _draw() -> void:
	_fill(outline(), UiColours.colour(frame_colour()))
	_fill(_inset(SMALL_FRAME), fill_colour())


## Draws the padlock over a closed slot's picture.
func _draw_over() -> void:
	if _state != State.CLOSED:
		return
	var cell: float = maxf(roundf(size.x / LOCK_PER_CELL), 1.0)
	var at: Vector2 = size - Vector2(5, 6) * cell - Vector2.ONE * (cell + 1.0)
	_over.draw_rect(
		Rect2(at - Vector2.ONE, Vector2(5, 6) * cell + Vector2(2, 2)),
		UiColours.colour(UiColours.FILL)
	)
	for y: int in LOCK.size():
		for x: int in LOCK[y].length():
			var symbol: String = LOCK[y][x]
			if symbol == ".":
				continue
			var colour: StringName = UiColours.FILL if symbol == "k" else UiColours.FAINT
			_over.draw_rect(
				Rect2(at + Vector2(x, y) * cell, Vector2.ONE * cell), UiColours.colour(colour)
			)


## The frame's outline moved [param by] pixels in.
func _inset(by: float) -> PackedVector2Array:
	var cut: float = _cut() if _shape == Shape.CUT else 0.0
	var c: float = maxf(cut - by * 0.4, 0.0) if cut > 0.0 else 0.0
	var lo: float = by
	var hi_x: float = size.x - by
	var hi_y: float = size.y - by
	if c <= 0.0:
		return PackedVector2Array(
			[Vector2(lo, lo), Vector2(hi_x, lo), Vector2(hi_x, hi_y), Vector2(lo, hi_y)]
		)
	return PackedVector2Array(
		[
			Vector2(lo + c, lo),
			Vector2(hi_x - c, lo),
			Vector2(hi_x, lo + c),
			Vector2(hi_x, hi_y - c),
			Vector2(hi_x - c, hi_y),
			Vector2(lo + c, hi_y),
			Vector2(lo, hi_y - c),
			Vector2(lo, lo + c),
		]
	)


func _fill(points: PackedVector2Array, colour: Color) -> void:
	draw_colored_polygon(points, colour)


## The frame's width round the picture.
func _border() -> float:
	return LARGE_FRAME if _large else SMALL_FRAME


## The pixels cut from each corner of a [constant Shape.CUT] frame.
func _cut() -> float:
	return LARGE_CUT if _large else SMALL_CUT


func _set_lit(lit: bool) -> void:
	if lit == _lit:
		return
	_lit = lit
	if not lit:
		_held = false
	set_process(true)
	_apply()


## Move the picture alone. Its frame, padlock and hit area stay still.
func _process(delta: float) -> void:
	var to: float = 1.0 if _held else (-1.0 if _lit else 0.0)
	_lift = move_toward(_lift, to, delta * (45.0 if _held else 16.0))
	_shift(roundf(_lift))
	if _lift == to:
		set_process(false)


func _shift(offset: float) -> void:
	if offset != _offset:
		picture_rect.position.y += offset - _offset
		_offset = offset


func _reset_motion() -> void:
	if is_visible_in_tree():
		return
	_set_lit(false)
	_held = false
	_lift = 0.0
	_shift(0.0)
	set_process(false)


## Shows the state: the picture's colour, the padlock and the frame.
func _apply() -> void:
	match _state:
		State.LOCKED:
			picture_rect.modulate = QUARTER_TINT if closed_look else LOCKED_TINT
		State.CLOSED:
			picture_rect.modulate = CLOSED_TINT
		State.CHOICE:
			picture_rect.modulate = Color.WHITE if _lit else CHOICE_TINT
		_:
			picture_rect.modulate = LIT_TINT if _lit else Color.WHITE
	queue_redraw()
	_over.queue_redraw()


## Reads every sheet once, the classes' first: each part is the picture of the thing it is named
## for, and each pet's first part its picture.
static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var paths: Array[String] = []
	for class_id: StringName in Content.hero_class_ids():
		var own: String = class_sheet(class_id)
		if own != "":
			paths.append(own)
	for path: String in paths + SHEETS:
		var sheet: PixelSheet = PixelSheet.load_sheet(path)
		if sheet == null:
			push_error("UiIcon: no sheet at %s" % path)
			continue
		for part: String in sheet.part_names:
			_pictures[StringName(part)] = sheet.part(StringName(part))
	for id: StringName in Content.pet_ids():
		var pet: PixelSheet = PixelSheet.load_sheet(Content.pet(id).sheet())
		if pet == null or pet.part_names.is_empty():
			push_error("UiIcon: no sheet for pet %s" % id)
			continue
		_pictures[id] = pet.part(StringName(pet.part_names[0]))
