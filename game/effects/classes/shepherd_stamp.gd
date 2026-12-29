class_name ShepherdStamp
extends RefCounted
## One small picture of the Shepherd's looks: a sheep, a bottle, a ball of wool. It is kept as a
## white picture for each colour it has, and drawn tinted in the colours its look wears
## ([member ShepherdLook.paints]), mirrored, squeezed or turned about one of its pixels: a draw a
## colour, however many pixels it is.

## What a character of a picture's rows stands for, by its place among the colours it is drawn in:
## black, the tone's dim, its colour as lines are painted in it, its hot, and white. Any other
## leaves the pixel out.
const PAINTS: String = "#moOW"
## From a pixel's corner to its middle, about which a picture is mirrored and turned.
const HALF: Vector2 = Vector2(0.5, 0.5)

## How many there are: all are made as the game begins, and none in a fight.
static var made: int = 0

var _origin: Vector2
## How big it is, and its pixels as [method _init] takes them.
var _size: Vector2i
var _cells: PackedByteArray
## Per colour it has: that colour's place in [constant PAINTS], and its pixels as a white picture.
var _tints := PackedInt32Array()
var _masks: Array[Texture2D] = []


## The picture written in [param rows], drawn by its pixel [param origin].
static func of(rows: Array[String], origin: Vector2i) -> ShepherdStamp:
	var width: int = 0
	for row: String in rows:
		width = maxi(width, row.length())
	var cells := PackedByteArray()
	cells.resize(width * rows.size())
	for y: int in rows.size():
		for x: int in rows[y].length():
			cells[y * width + x] = PAINTS.find(rows[y][x]) + 1
	return ShepherdStamp.new(width, cells, origin)


## One [param width] pixels wide whose [param cells], row by row, are each a place in
## [constant PAINTS] and one, or 0 for a pixel left out.
func _init(width: int, cells: PackedByteArray, origin: Vector2i) -> void:
	made += 1
	_origin = Vector2(origin)
	_size = Vector2i(width, cells.size() / width)
	_cells = cells
	for tint: int in PAINTS.length():
		if not cells.has(tint + 1):
			continue
		var light := PackedByteArray()
		light.resize(cells.size() * 2)
		for i: int in cells.size():
			if cells[i] == tint + 1:
				light[i * 2] = 255
				light[i * 2 + 1] = 255
		var image: Image = Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_LA8, light)
		_tints.append(tint)
		_masks.append(ImageTexture.create_from_image(image))


## Draws it on [param canvas], its origin on the pixel at [param at], in [param worn]. It looks left
## for a [param looks] below 0, is [param shape] of its width and of its height, and is turned over
## the way it looks by [param turned] radians.
func draw(
	canvas: DrawerCanvas,
	at: Vector2,
	worn: PackedColorArray,
	looks: float = 1.0,
	shape: Vector2 = Vector2.ONE,
	turned: float = 0.0
) -> void:
	var way: float = -1.0 if looks < 0.0 else 1.0
	var size := Vector2(way * shape.x, shape.y)
	var placed := Transform2D(turned * way, size, 0.0, at.round() + HALF)
	canvas.draw_set_transform_matrix(placed)
	for i: int in _masks.size():
		canvas.draw_texture(_masks[i], -_origin - HALF, worn[_tints[i]])
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if canvas.recording:
		_note(canvas, placed, worn)


## Notes on [param canvas], which is read, the pixels it has just painted there.
func _note(canvas: DrawerCanvas, placed: Transform2D, worn: PackedColorArray) -> void:
	var back: Transform2D = placed.affine_inverse()
	var box: Rect2 = placed * Rect2(-_origin - HALF, _size)
	for y: int in range(floori(box.position.y), ceili(box.end.y)):
		for x: int in range(floori(box.position.x), ceili(box.end.x)):
			var cell := Vector2i((back * (Vector2(x, y) + HALF) + _origin + HALF).floor())
			if not Rect2i(Vector2i.ZERO, _size).has_point(cell):
				continue
			var paint: int = _cells[cell.y * _size.x + cell.x] - 1
			if paint >= 0:
				canvas.recorded[Vector2i(x, y)] = worn[paint]
