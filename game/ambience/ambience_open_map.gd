class_name AmbienceOpenMap
extends RefCounted
## Which tiles of one level's band are open, as the view draws them, and from that how much
## lamplight reaches each tile. The band is as tall as the labyrinth's stages are.

## How much light reaches each tile of the band (one pixel per tile, red channel): all of it in
## open space, less in the earth (see [constant AmbienceMood.EDGE_EXPOSURE]).
var exposure: Image

## Open tiles of the band and a one-tile border round it: 1 open, 0 earth.
var _open: PackedByteArray = []
var _top: int
var _rows: int
## Rows of [member exposure] worked out so far.
var _lit_rows: int = 0


## Marks the open tiles of the band of [param depth] as [param view] draws them (chambers as
## they are cut, tunnels and shafts, including the shaft from the level above and those of the
## levels either side reaching in; a stage shown as its own place has no shafts, only the
## ladders inside it), and from them how much light reaches each tile: at once, or with
## [param at_once] false a few rows each [method work].
## With no [param view] it is empty: see [method of_columns].
func _init(view: LabyrinthView, depth: int, at_once: bool = true) -> void:
	if view == null:
		return
	_rows = view.labyrinth.band_height()
	_top = (depth - 1) * _rows
	var width: int = Labyrinth.LEVEL_WIDTH + 2
	_open.resize(width * (_rows + 2))
	var band := Rect2i(-1, _top - 1, width, _rows + 2)
	# Rooms cut to shapes hold earth inside their rectangles: there each tile is asked.
	var shapes: StageShapes = view.shapes(depth)
	for rect: Rect2i in view.open_rects_near(depth):
		var overlap: Rect2i = rect.intersection(band)
		for y: int in range(overlap.position.y, overlap.end.y):
			for x: int in range(overlap.position.x, overlap.end.x):
				if shapes == null or shapes.is_open(Vector2i(x, y)):
					_open[(y - _top + 1) * width + x + 1] = 1
	# Never open, whatever reaches there: the columns outside the band, and the sky.
	for row: int in _rows + 2:
		_open[row * width] = 0
		_open[row * width + width - 1] = 0
	if _top == 0:
		for x: int in width:
			_open[x] = 0
	exposure = Image.create_empty(Labyrinth.LEVEL_WIDTH, _rows, false, Image.FORMAT_R8)
	if at_once:
		work(_rows)


## The map of a place no view draws, as wide as a band: [param many] rows from world row
## [param first] (above the ground too), each column open from its row of [param ceilings] down to
## [param floor_row]. How much light reaches each tile is worked out by [method work].
static func of_columns(
	first: int, many: int, ceilings: PackedInt32Array, floor_row: int
) -> AmbienceOpenMap:
	var map := AmbienceOpenMap.new(null, 0)
	var width: int = Labyrinth.LEVEL_WIDTH + 2
	map._top = first
	map._rows = many
	map._open.resize(width * (many + 2))
	for column: int in Labyrinth.LEVEL_WIDTH:
		for y: int in range(ceilings[column], floor_row + 1):
			map._open[(y - first + 1) * width + column + 1] = 1
	map.exposure = Image.create_empty(Labyrinth.LEVEL_WIDTH, many, false, Image.FORMAT_R8)
	return map


## True once the lamplight of every row is worked out.
func is_whole() -> bool:
	return _lit_rows >= _rows


## Works out the lamplight of up to [param more] more rows; true once every row is done.
func work(more: int) -> bool:
	var last: int = mini(_lit_rows + more, _rows)
	var width: int = Labyrinth.LEVEL_WIDTH + 2
	var earth := Color(AmbienceMood.EARTH_EXPOSURE, 0.0, 0.0)
	var edge := Color(AmbienceMood.EDGE_EXPOSURE, 0.0, 0.0)
	var open := Color(1.0, 0.0, 0.0)
	for y: int in range(_lit_rows, last):
		# The tile's own place in the bordered map, and its eight neighbours' round it.
		var at: int = (y + 1) * width + 1
		for x: int in Labyrinth.LEVEL_WIDTH:
			var cell: int = at + x
			if _open[cell] == 1:
				exposure.set_pixel(x, y, open)
			elif (
				(
					_open[cell - 1]
					+ _open[cell + 1]
					+ _open[cell - width]
					+ _open[cell + width]
					+ _open[cell - width - 1]
					+ _open[cell - width + 1]
					+ _open[cell + width - 1]
					+ _open[cell + width + 1]
				)
				> 0
			):
				exposure.set_pixel(x, y, edge)
			else:
				exposure.set_pixel(x, y, earth)
	_lit_rows = last
	return is_whole()


## The band's first world row, and how many rows it has.
func top() -> int:
	return _top


func rows() -> int:
	return _rows


## How much light reaches a world tile of this band: 1 in open space, less in the earth.
func exposure_at(tile: Vector2i) -> float:
	var local := Vector2i(tile.x, tile.y - _top)
	if local.x < 0 or local.y < 0 or local.x >= exposure.get_width():
		return AmbienceMood.EARTH_EXPOSURE
	if local.y >= exposure.get_height():
		return AmbienceMood.EARTH_EXPOSURE
	return exposure.get_pixelv(local).r


func is_open(tile: Vector2i) -> bool:
	# Columns outside the band are earth, as is the sky.
	if tile.x < 0 or tile.x >= Labyrinth.LEVEL_WIDTH or tile.y < mini(_top, 0):
		return false
	var row: int = tile.y - _top + 1
	if row < 0 or row >= _rows + 2:
		return false
	return _open[row * (Labyrinth.LEVEL_WIDTH + 2) + tile.x + 1] == 1


## Earth all round: not open, and no open neighbour, diagonals included.
func is_buried(tile: Vector2i) -> bool:
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			if is_open(tile + Vector2i(dx, dy)):
				return false
	return true
