class_name EnforcerStamp
extends RefCounted
## A small picture that the Enforcer's looks throw about: rows of letters ([constant INKS]), any
## other a gap, kept as boxes of one ink. All of them are drawn from one sheet, made once for each
## set of inks ([method dress]). One that tumbles is a row of them, each turned a step further round
## ([method turned], [method quarters]).

## The letters: black, the dim, the colour as lines are painted in it, the hot, white, and the dim
## half as bright, for what is not to shine at all.
const INKS: String = "#moOWn"
const HALF: float = 0.55
## How wide a sheet is, and how far apart the pictures on it are.
const SHEET: int = 256
const GAP: int = 1

## Every picture made, the sheet they are all on by the inks it is in, and how many of them have
## their place on it.
static var _made: Array[EnforcerStamp] = []
static var _sheets: Dictionary[PackedColorArray, ImageTexture] = {}
static var _placed: int = 0

## Its boxes, about its own pixel, and the ink of each.
var _boxes: Array[Rect2i] = []
var _inked := PackedInt32Array()
## The box they fill, and where that is on the sheet.
var _whole := Rect2i()
var _place := Vector2i.ZERO
## The inks it is painted in whatever its hero wears; none for one in its hero's.
var _own := PackedColorArray()


## The picture of [param rows], held by its pixel [param by], in inks [param own] of its own if
## there are any.
func _init(
	rows: PackedStringArray, by: Vector2i, own: PackedColorArray = PackedColorArray()
) -> void:
	_own = own
	for y: int in rows.size():
		var row: String = rows[y]
		var x: int = 0
		while x < row.length():
			var from: int = x
			while x < row.length() and row[x] == row[from]:
				x += 1
			var ink: int = INKS.find(row[from])
			if ink >= 0:
				_add(Rect2i(from - by.x, y - by.y, x - from, 1), ink)
	_made.append(self)


func _add(box: Rect2i, ink: int) -> void:
	_whole = box if _boxes.is_empty() else _whole.merge(box)
	_boxes.append(box)
	_inked.append(ink)


## The picture of [param rows] at each of [param steps] equal steps of a whole turn clockwise about
## its pixel [param by].
static func turned(rows: PackedStringArray, by: Vector2i, steps: int) -> Array[EnforcerStamp]:
	var all: Array[EnforcerStamp] = []
	var reach: int = maxi(rows.size(), rows[0].length())
	for step: int in steps:
		var back := Transform2D(-TAU * step / steps, Vector2.ZERO)
		var round_rows := PackedStringArray()
		for y: int in range(-reach, reach + 1):
			var row: String = ""
			for x: int in range(-reach, reach + 1):
				var from := Vector2i((back * Vector2(x, y)).round()) + by
				var held: bool = from.y >= 0 and from.y < rows.size()
				held = held and from.x >= 0 and from.x < rows[0].length()
				row += rows[from.y][from.x] if held else "."
			round_rows.append(row)
		all.append(EnforcerStamp.new(round_rows, Vector2i(reach, reach)))
	return all


## The picture of [param rows] in inks [param own], and each quarter of a turn clockwise about its
## middle: pixel for pixel, as a quarter turn has it.
static func quarters(rows: PackedStringArray, own: PackedColorArray) -> Array[EnforcerStamp]:
	var middle := Vector2i(rows[0].length() / 2, rows.size() / 2)
	var all: Array[EnforcerStamp] = [EnforcerStamp.new(rows, middle, own)]
	for i: int in 3:
		var before: EnforcerStamp = all[-1]
		var next := EnforcerStamp.new(PackedStringArray(), Vector2i.ZERO, own)
		for each: int in before._boxes.size():
			var box: Rect2i = before._boxes[each]
			var size := Vector2i(box.size.y, box.size.x)
			next._add(Rect2i(Vector2i(1 - box.end.y, box.position.x), size), before._inked[each])
		all.append(next)
	return all


## Makes the sheet of every picture in [param inks]. Call as a drawer is set up or its class
## changes what it wears.
static func dress(inks: PackedColorArray) -> void:
	if _placed != _made.size():
		_sheets.clear()
		_placed = _made.size()
		var next := Vector2i.ZERO
		var tall: int = 0
		for stamp: EnforcerStamp in _made:
			if next.x + stamp._whole.size.x > SHEET:
				next = Vector2i(0, next.y + tall + GAP)
				tall = 0
			stamp._place = next
			next.x += stamp._whole.size.x + GAP
			tall = maxi(tall, stamp._whole.size.y)
	if _sheets.has(inks):
		return
	var size := Vector2i(SHEET, _made[-1]._place.y + SHEET / 4)
	var sheet := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for stamp: EnforcerStamp in _made:
		var worn: PackedColorArray = inks if stamp._own.is_empty() else stamp._own
		for i: int in stamp._boxes.size():
			var box: Rect2i = stamp._boxes[i]
			box.position += stamp._place - stamp._whole.position
			sheet.fill_rect(box, worn[stamp._inked[i]])
	_sheets[inks] = ImageTexture.create_from_image(sheet)


## The inks of [param worn], black for [param dark].
static func inks_of(worn: DeepglowTone, dark: Color) -> PackedColorArray:
	var line: Color = worn.dim.lerp(worn.colour, EnforcerLook.UNDER_GLOW)
	return [dark, worn.dim, line, worn.hot, Color.WHITE, Color(worn.dim * HALF, 1.0)]


## Where its own pixel is as it stands on [param foot], the middle of its lowest row there.
func on_foot(foot: Vector2) -> Vector2:
	return foot - Vector2(_whole.position.x + (_whole.size.x - 1) / 2, _whole.end.y - 1)


## Paints it on [param canvas] in [param inks], or its own if it has any, its own pixel at
## [param at], turned round with [param left], as far down as the floor.
func paint(canvas: DrawerCanvas, inks: PackedColorArray, at: Vector2, left: bool = false) -> void:
	var place := Vector2i(at.round())
	var box: Rect2i = _whole
	if left:
		box.position.x = 1 - _whole.end.x
	box.position += place
	box.size.y = mini(box.end.y, roundi(canvas.floor_row())) - box.position.y
	if box.size.y <= 0:
		return
	if not canvas.recording:
		_lay(canvas, inks, place, box, left)
		return
	var worn: PackedColorArray = inks if _own.is_empty() else _own
	for i: int in _boxes.size():
		var each: Rect2i = _boxes[i]
		if left:
			each.position.x = 1 - each.end.x
		each.position += place
		each = each.intersection(box)
		if each.has_area():
			canvas.px_rect(each, worn[_inked[i]])


## Lays it from the sheet of [param inks], its own pixel at [param place], and only [param seen]
## of it.
func _lay(
	canvas: DrawerCanvas, inks: PackedColorArray, place: Vector2i, seen: Rect2i, left: bool
) -> void:
	if not _sheets.has(inks):
		dress(inks)
	var from := Rect2(_place, seen.size)
	if not left:
		canvas.draw_texture_rect_region(_sheets[inks], Rect2(seen), from)
		return
	canvas.draw_set_transform(Vector2(place.x + 1, place.y), 0.0, Vector2(-1.0, 1.0))
	canvas.draw_texture_rect_region(_sheets[inks], Rect2(_whole.position, seen.size), from)
	canvas.draw_set_transform(Vector2.ZERO)
