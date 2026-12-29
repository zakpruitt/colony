class_name EnforcerStamp
extends RefCounted
## A small picture that the Enforcer's looks throw about: rows of letters ([constant INKS]), any
## other a gap, kept as runs of one ink. It is drawn as a texture, made once for each set of inks
## ([method dress]). One that tumbles is a row of them, each turned a step further round
## ([method turned]).

## The letters: black, the dim, the colour as lines are painted in it, the hot and white.
const INKS: String = "#moOW"

## Every picture made, and the sets of inks they have a texture for.
static var _made: Array[EnforcerStamp] = []
static var _dressed: Dictionary[PackedColorArray, bool] = {}

## Each run as its column and row from the picture's own pixel, its length and its ink.
var _runs: Array[Vector4i] = []
## The box they fill.
var _box := Rect2i()
## That box as a texture, by the inks it is painted in.
var _textures: Dictionary[PackedColorArray, ImageTexture] = {}


## The picture of [param rows], held by its pixel [param by].
func _init(rows: PackedStringArray, by: Vector2i) -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		var x: int = 0
		while x < row.length():
			var from: int = x
			while x < row.length() and row[x] == row[from]:
				x += 1
			var ink: int = INKS.find(row[from])
			if ink >= 0:
				var run := Rect2i(from - by.x, y - by.y, x - from, 1)
				_box = run if _runs.is_empty() else _box.merge(run)
				_runs.append(Vector4i(run.position.x, run.position.y, run.size.x, ink))
	_made.append(self)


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


## Makes the texture of every picture in [param inks]. Call as a drawer is set up or its class
## changes what it wears.
static func dress(inks: PackedColorArray) -> void:
	if _dressed.has(inks):
		return
	_dressed[inks] = true
	for stamp: EnforcerStamp in _made:
		stamp._texture_in(inks)


## The inks of [param worn], black for [param dark].
static func inks_of(worn: DeepglowTone, dark: Color) -> PackedColorArray:
	var line: Color = worn.dim.lerp(worn.colour, EnforcerLook.UNDER_GLOW)
	return [dark, worn.dim, line, worn.hot, Color.WHITE]


## Paints it on [param canvas] in [param inks], its own pixel at [param at], turned round with
## [param left], as far down as the floor.
func paint(canvas: DrawerCanvas, inks: PackedColorArray, at: Vector2, left: bool = false) -> void:
	var place := Vector2i(at.round())
	var box: Rect2i = _box
	if left:
		box.position.x = 1 - _box.end.x
	box.position += place
	box.size.y = mini(box.end.y, roundi(canvas.floor_row())) - box.position.y
	if box.size.y <= 0:
		return
	if not canvas.recording:
		_lay(canvas, inks, place, box, left)
		return
	for run: Vector4i in _runs:
		var from := Vector2i(1 - run.x - run.z if left else run.x, run.y) + place
		if from.y < box.end.y:
			canvas.px_rect(Rect2i(from, Vector2i(run.z, 1)), inks[run.w])


## Lays its texture so that its own pixel is at [param place], and only [param seen] of it.
func _lay(
	canvas: DrawerCanvas, inks: PackedColorArray, place: Vector2i, seen: Rect2i, left: bool
) -> void:
	var texture: ImageTexture = _texture_in(inks)
	var whole := Rect2(Vector2.ZERO, seen.size)
	if not left:
		canvas.draw_texture_rect_region(texture, Rect2(seen), whole)
		return
	canvas.draw_set_transform(Vector2(place.x + 1, place.y), 0.0, Vector2(-1.0, 1.0))
	canvas.draw_texture_rect_region(texture, Rect2(_box.position, seen.size), whole)
	canvas.draw_set_transform(Vector2.ZERO)


func _texture_in(inks: PackedColorArray) -> ImageTexture:
	if not _textures.has(inks):
		var picture := Image.create_empty(_box.size.x, _box.size.y, false, Image.FORMAT_RGBA8)
		for run: Vector4i in _runs:
			var from := Vector2i(run.x, run.y) - _box.position
			picture.fill_rect(Rect2i(from, Vector2i(run.z, 1)), inks[run.w])
		_textures[inks] = ImageTexture.create_from_image(picture)
	return _textures[inks]
