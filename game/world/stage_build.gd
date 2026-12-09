class_name StageBuild
extends RefCounted
## One stage's picture for a [LabyrinthView], made a part at a time: the simulation's level, the
## shapes its rooms are cut to, the map of its open tiles, the node and its four layers, a row of
## tiles at a time, the ladders, each layer put under the node, and the doorways. [method work]
## does a budget of it and [method finish] the rest; made either way, or in any mix of the two,
## the node is the same, cell for cell.
##
## The node is in the tree from the part that makes it, but on no visibility layer
## ([constant HIDDEN]): no viewport draws it. A layer's tiles are set while it is in no tree,
## where setting one is only a note of it: in the tree the engine lays a whole block of rows out
## again in each frame one of them changes. Each layer then goes under the node in a part of its
## own, and is laid out once, in that frame, unseen. A layer hidden by [code]visible[/code] would
## lay nothing out until the frame it is shown. [method show] puts the node on the layer the
## world is drawn on.

enum Part { LEVEL, SHAPES, OPEN, NODE, SURROUND, TILES, LADDERS, ATTACH, DOORWAYS, DONE }

## The visibility layers of a stage not yet shown: none.
const HIDDEN: int = 0
const SHOWN: int = 1
## What one part costs, in the units a budget is counted in: a row of tiles is 1, and the parts
## that cannot be cut (the level, its shapes, its open tiles, a layer going under the node) are
## a call's whole budget each ([constant LabyrinthView.BUILD_STEPS]).
const ROW: int = 1
const WHOLE_CALL: int = 2

const _W: int = Labyrinth.LEVEL_WIDTH
const _LAYERS: Array[String] = ["Ground", "Edges", "Corners", "Ladder"]

## Units of work done by every build, for tests: a call of [method work] adds no more than its
## budget.
static var worked: int = 0
## Parts made at once by [method finish], for tests: none when a stage was whole before it was
## wanted.
static var rushed: int = 0

## The stage made, and its node: a child of the view from the first part that needs one.
var depth: int
var node: Node2D

var _view: LabyrinthView
var _part: Part = Part.LEVEL
var _layers: Dictionary[String, TileMapLayer] = {}
var _open: PackedByteArray = []
var _sheet: StringName
var _sheet_id: int
## The band's first row and how many it has, and the rows of earth round it still to lay, then
## the band's next row.
var _top: int
var _rows: int
var _surround: Array[int] = []
var _earth_laid: int = 0
var _row: int
## Layers under the node so far.
var _attached: int = 0


func _init(view: LabyrinthView, stage: int) -> void:
	_view = view
	depth = stage
	_rows = view.labyrinth.band_height()
	_top = (depth - 1) * _rows
	_row = _top


## True once every part is made.
func is_whole() -> bool:
	return _part == Part.DONE


## Makes parts worth up to [param budget] units; returns the units done.
func work(budget: int) -> int:
	var done: int = 0
	while _part != Part.DONE:
		var cost: int = WHOLE_CALL if _part <= Part.OPEN or _part == Part.ATTACH else ROW
		if done + cost > budget:
			break
		_make_next()
		done += cost
	worked += done
	return done


## Makes everything not yet made, at once.
func finish() -> void:
	while _part != Part.DONE:
		_make_next()
		rushed += 1


## Puts the stage, whole, where the world is drawn, under the name a built stage has.
func show() -> void:
	finish()
	node.name = "Depth%d" % depth
	node.visibility_layer = SHOWN
	for child: Node in node.get_children():
		if child is Sprite2D:
			# Each its own name: a second "Doorway" would be renamed.
			child.name = String(child.name).replace("Way", "Doorway")


## Gives up a stage that is not to be shown: its node, or null if it has none yet, is the
## caller's to free.
func drop() -> Node2D:
	var made: Node2D = node
	node = null
	_part = Part.DONE
	_free_loose(_layers)
	return made


func _notification(what: int) -> void:
	# No method of its own can be called on an object as it is deleted: a static can.
	if what == NOTIFICATION_PREDELETE:
		_free_loose(_layers)


## Frees the layers of [param layers] not yet under a node, which nothing else holds.
static func _free_loose(layers: Dictionary[String, TileMapLayer]) -> void:
	for layer_name: String in layers:
		var layer: TileMapLayer = layers[layer_name]
		if is_instance_valid(layer) and layer.get_parent() == null:
			layer.free()


## A tile layer as every stage's are.
static func new_layer(layer_name: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = LabyrinthTiles.tile_set()
	layer.collision_enabled = false
	layer.navigation_enabled = false
	return layer


func _make_next() -> void:
	match _part:
		Part.LEVEL:
			_view.labyrinth.level(depth)  # made by the labyrinth the first time it is asked for
			_part = Part.SHAPES
		Part.SHAPES:
			_view.shapes(depth)  # cut once and kept by the view
			_part = Part.OPEN
		Part.OPEN:
			_open = _open_grid()
			_part = Part.NODE
		Part.NODE:
			_make_node()
			_part = Part.SURROUND if not _surround.is_empty() else Part.TILES
		Part.SURROUND:
			_lay_earth(_surround[_earth_laid])
			_earth_laid += 1
			if _earth_laid >= _surround.size():
				_part = Part.TILES
		Part.TILES:
			_lay_row(_row)
			_row += 1
			if _row >= _top + _rows:
				_part = Part.LADDERS
		Part.LADDERS:
			_place_all_ladders()
			_part = Part.ATTACH
		Part.ATTACH:
			node.add_child(_layers[_LAYERS[_attached]])
			_attached += 1
			if _attached >= _LAYERS.size():
				_part = Part.DOORWAYS
		Part.DOORWAYS:
			if _view.zoned:
				_place_doorways()
			_part = Part.DONE


func _make_node() -> void:
	node = Node2D.new()
	node.name = "Ahead%d" % depth
	node.visibility_layer = HIDDEN
	for layer_name: String in _LAYERS:
		_layers[layer_name] = new_layer(layer_name)
	# The ladder's sheet is drawn in one area's names; the earth's is in its own.
	var band: int = _view.band_of(depth)
	_layers["Ladder"].material = AmbienceSwap.material(AmbienceSwap.area_of(band))
	_view.add_child(node)
	_sheet = LabyrinthTiles.STRATA[band]
	_sheet_id = LabyrinthTiles.source(_sheet)
	if _view.zoned:
		# Earth in the rows above and below the stage, so it stands alone in solid ground.
		_surround.assign(range(_top - LabyrinthView.SURROUND_ROWS, _top))
		_surround.append_array(range(_top + _rows, _top + _rows + LabyrinthView.SURROUND_ROWS))


func _lay_earth(y: int) -> void:
	var ground: TileMapLayer = _layers["Ground"]
	for x: int in _W:
		var tile := Vector2i(x, y)
		ground.set_cell(
			tile, _sheet_id, LabyrinthTiles.coords(_sheet, LabyrinthTiles.buried_part(tile))
		)


func _lay_row(y: int) -> void:
	var ground: TileMapLayer = _layers["Ground"]
	var edges: TileMapLayer = _layers["Edges"]
	for x: int in _W:
		var tile := Vector2i(x, y)
		var sides: int = _open_sides(x, y)
		if _is_open(x, y):
			ground.set_cell(
				tile, _sheet_id, LabyrinthTiles.coords(_sheet, LabyrinthTiles.back_part(tile))
			)
			# Shade falls from the ceiling and the walls; the floor casts none.
			var shade: int = (LabyrinthTiles.N | LabyrinthTiles.E | LabyrinthTiles.W) & ~sides
			if shade != 0:
				edges.set_cell(tile, _sheet_id, LabyrinthTiles.coords(_sheet, "shade_%d" % shade))
			continue
		ground.set_cell(
			tile, _sheet_id, LabyrinthTiles.coords(_sheet, LabyrinthTiles.buried_part(tile))
		)
		if sides != 0:
			edges.set_cell(
				tile,
				_sheet_id,
				LabyrinthTiles.coords(_sheet, LabyrinthTiles.edge_part(tile, sides))
			)
		var corners: int = _open_corners(x, y, sides)
		if corners != 0:
			_layers["Corners"].set_cell(
				tile, _sheet_id, LabyrinthTiles.coords(_sheet, "corner_%d" % corners)
			)


## Zoned: a doorway sprite at each of the view's doorways, behind everything on the stage, in the
## area's light.
func _place_doorways() -> void:
	var texture: AtlasTexture = PixelSheet.load_sheet(LabyrinthView.DOORWAY).part(&"doorway")
	var rects: Array[Rect2] = _view.doorways(depth)
	for n: int in rects.size():
		var door := Sprite2D.new()
		door.name = "Way%d" % n  # a doorway's name once its stage is shown
		door.texture = texture
		door.centered = false
		door.position = rects[n].position
		door.material = PropLight.material(_view.area)
		node.add_child(door)


func _place_all_ladders() -> void:
	var level: LabyrinthLevel = _view.labyrinth.level(depth)
	if _view.zoned:
		_place_ladders(level.ladders)
		_place_ladders(level.side_ladders())
		return
	var shafts: Array[Rect2i] = [level.shaft_down]
	if depth > 1:
		shafts.append(_view.labyrinth.level(depth - 1).shaft_down)
	_place_ladders(shafts)


## A ladder down each of [param shafts] in the band's rows, and its top piece standing on the
## floor it goes down from, the row above the shaft.
func _place_ladders(shafts: Array[Rect2i]) -> void:
	var layer: TileMapLayer = _layers["Ladder"]
	var ladder_id: int = LabyrinthTiles.source(LabyrinthTiles.LADDER)
	for shaft: Rect2i in shafts:
		for y: int in range(maxi(shaft.position.y - 1, _top), mini(shaft.end.y, _top + _rows)):
			var prefix: String = "top_" if y < shaft.position.y else ""
			for x: int in range(shaft.position.x, shaft.end.x):
				var side: String = "left" if x == shaft.position.x else "right"
				layer.set_cell(
					Vector2i(x, y),
					ladder_id,
					LabyrinthTiles.coords(LabyrinthTiles.LADDER, prefix + side)
				)


## Which tiles are open in the band, with a one-tile border all round so neighbours can be read
## at the edges: 1 for open, 0 for earth.
func _open_grid() -> PackedByteArray:
	var grid: PackedByteArray = []
	grid.resize((_W + 2) * (_rows + 2))
	var cut: StageShapes = _view.shapes(depth)
	if cut != null:
		# The stage alone: its own rooms, tunnels and ladders, whatever its neighbours hold.
		for y: int in range(_top, _top + _rows):
			for x: int in _W:
				if cut.is_open(Vector2i(x, y)):
					grid[(y - _top + 1) * (_W + 2) + x + 1] = 1
		return grid
	for y: int in range(_top - 1, _top + _rows + 1):
		for x: int in range(-1, _W + 1):
			if _view.is_open(Vector2i(x, y)):
				grid[(y - _top + 1) * (_W + 2) + x + 1] = 1
	return grid


func _is_open(x: int, y: int) -> bool:
	return _open[(y - _top + 1) * (_W + 2) + x + 1] == 1


## The sides of a tile (N, E, S, W bits) whose neighbour is open.
func _open_sides(x: int, y: int) -> int:
	var sides: int = 0
	if _is_open(x, y - 1):
		sides |= LabyrinthTiles.N
	if _is_open(x + 1, y):
		sides |= LabyrinthTiles.E
	if _is_open(x, y + 1):
		sides |= LabyrinthTiles.S
	if _is_open(x - 1, y):
		sides |= LabyrinthTiles.W
	return sides


## The diagonals of an earth tile that are open while both sides next to them are earth:
## the inner corners where a floor meets a wall or a wall meets a ceiling.
func _open_corners(x: int, y: int, sides: int) -> int:
	var corners: int = 0
	var n: bool = sides & LabyrinthTiles.N != 0
	var e: bool = sides & LabyrinthTiles.E != 0
	var s: bool = sides & LabyrinthTiles.S != 0
	var w: bool = sides & LabyrinthTiles.W != 0
	if not n and not e and _is_open(x + 1, y - 1):
		corners |= LabyrinthTiles.NE
	if not s and not e and _is_open(x + 1, y + 1):
		corners |= LabyrinthTiles.SE
	if not s and not w and _is_open(x - 1, y + 1):
		corners |= LabyrinthTiles.SW
	if not n and not w and _is_open(x - 1, y - 1):
		corners |= LabyrinthTiles.NW
	return corners
