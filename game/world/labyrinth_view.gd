class_name LabyrinthView
extends Node2D
## Draws the labyrinth as a cross-section of earth: solid ground with the levels' chambers,
## tunnels and shafts cut out of it, a ladder in every shaft, and the surface above depth 1.
##
## Only the levels near the focus exist as nodes (see [method set_focus]). Each built level is a
## Node2D holding four TileMapLayers, in world tile coordinates: Ground (earth or back wall),
## Edges (floor tops, ceilings, wall faces, and shade on the back wall), Corners (inner corners)
## and Ladder (shown in the area's colours, by [AmbienceSwap]). The art is in [LabyrinthTiles].
##
## A level is made by a [StageBuild]. The one the focus is on is made at once; any other is made
## a part each [method set_focus], on no visibility layer until it is whole, and is not built,
## for any answer here or any listener, until it is shown.
##
## Zoned (as the game's world is), each stage is shown as its own place instead: only the
## focus stage is built, with earth all round it, no shafts and no ladders, and a doorway in the
## far wall where each shaft left or arrived. Its earth is its area's look ([ZoneLook]).
##
## Zoned, a winding labyrinth's stage ([constant Labyrinth.Shape.WINDING]) is cut out whole, as
## tall as [method Labyrinth.band_height]: its rooms on their floors, its tunnels, a ladder in
## each of [member LabyrinthLevel.ladders], and a doorway at its course's exit and entry. Its
## rooms are cut to shapes ([RoomShape], in the manner of the area's look): some tiles of a room's
## rectangle are earth and some above it are open, and every answer here about a tile is about
## the tile as drawn.

## Emitted after the level at [param depth] has been built and shown, so others can decorate it.
signal level_built(depth: int)
## Emitted after the level at [param depth] has been freed.
signal level_freed(depth: int)

const TILE: int = 16
## Levels this far from the focus level are built.
const BUILD_RADIUS: int = 1
## Levels further than this from the focus level are freed. More than [constant BUILD_RADIUS],
## so walking back and forth across a level boundary does not rebuild every time.
const KEEP_RADIUS: int = 2
## Rows of sky drawn above the ground line, enough to fill the screen above depth 1.
const SKY_ROWS: int = 24
## Zoned: rows of earth drawn above and below the stage, enough to fill the screen round it.
const SURROUND_ROWS: int = 8
const DOORWAY: String = "res://assets/sprites/props/doorway.png"
## The units of a [StageBuild]'s work one [method set_focus] does for the stages not yet shown:
## about a millisecond, so a stage is whole a third of a second after it is first wanted.
const BUILD_STEPS: int = StageBuild.WHOLE_CALL

const _W: int = Labyrinth.LEVEL_WIDTH

## Set before entering the tree.
var labyrinth: Labyrinth
## Set before entering the tree: true to show each stage as its own place.
var zoned: bool = false
## Zoned: the area [member labyrinth] belongs to, which gives the stages their look.
var area: StringName = &"":
	set(value):
		if value != area:
			cuts += 1
			_drop_making()  # made in the look of the area it was
		area = value
## Zoned: the stage to make ready beside the one shown, hidden, a part each [method set_focus]
## (the one the party is heading for), or 0 for none. Not the stage the focus is on.
var ahead: int = 0
## True in a frame that has enough to do (the world sets it where it has events to show): no
## stage is worked on or freed in it, here or by whoever decorates the stage ahead. The stage
## the focus is on is still made whole.
var resting: bool = false
## How many times the stages built or the way their rooms are cut have changed: an answer of
## [method ceiling_over] kept from before another count is stale.
var cuts: int = 0

var _levels: Dictionary[int, Node2D] = {}
## The stages being made, or made and waiting hidden to be shown, by depth.
var _making: Dictionary[int, StageBuild] = {}
## True while a stage is being made: what its build asks here finishes no stage.
var _busy: bool = false
## The nodes of stages that have left the screen, not yet freed.
var _leaving: Array[Node2D] = []
var _surface: TileMapLayer
## Zoned and winding: the shapes of the stages asked about, by depth, and the area they were cut
## for.
var _shapes: Dictionary[int, StageShapes] = {}
var _shaped_for: StringName = &""


func _ready() -> void:
	if not zoned:
		_build_surface()


## Tells the view where the action is, in world tiles; it builds and frees levels to suit. Zoned,
## only the level the focus is on is kept. The level the focus is on is whole when this returns;
## the others wanted (those within [constant BUILD_RADIUS], or zoned the one [member ahead]) get
## [constant BUILD_STEPS] of work between them, and one no longer wanted is freed unseen. A call
## that frees part of a stage that has left does none of that work.
func set_focus(world_tiles: Vector2) -> void:
	var depth: int = maxi(1, floori(world_tiles.y / _rows()) + 1)
	if zoned and _making.is_empty() and _leaving.is_empty() and (ahead < 1 or ahead == depth):
		if _levels.size() == 1 and _levels.has(depth):
			return  # most frames: one stage, shown, and nothing to make or free
	var budget: int = 0 if resting or _free_some_left() else BUILD_STEPS
	_leave_far(depth, 0 if zoned else KEEP_RADIUS)
	if not _levels.has(depth):
		_show(depth)
	if zoned:
		_work_ahead(ahead if ahead != depth else 0, budget)
	else:
		_work_near(depth, budget)


## Frees every built level further than [param keep] from [param depth]. A call with none to
## free makes no list.
func _leave_far(depth: int, keep: int) -> void:
	var far: bool = false
	for built: int in _levels:
		far = far or absi(built - depth) > keep
	if not far:
		return
	for built: int in _levels.keys():
		if absi(built - depth) > keep:
			_leave(_levels[built])
			_levels.erase(built)
			cuts += 1
			level_freed.emit(built)


## Zoned: gives [param budget] to the build of stage [param wanted] (0 or less: none), and drops
## any other in the making.
func _work_ahead(wanted: int, budget: int) -> void:
	if _making.is_empty() and wanted < 1:
		return
	for making: int in _making:
		if making != wanted:
			_drop_making()
			break
	if wanted < 1:
		return
	if not _making.has(wanted):
		_making[wanted] = StageBuild.new(self, wanted)
	_busy = true
	_making[wanted].work(budget)
	_busy = false


## Not zoned: shares [param budget] among the levels within [constant BUILD_RADIUS] of
## [param depth] that are not built, shows each one whole, and drops any other in the making.
func _work_near(depth: int, budget: int) -> void:
	var first: int = maxi(1, depth - BUILD_RADIUS)
	var last: int = depth + BUILD_RADIUS
	for making: int in _making:
		if making < first or making > last:
			_drop_far(first, last)
			break
	_busy = true
	for near: int in range(first, last + 1):
		if _levels.has(near):
			continue
		if not _making.has(near):
			_making[near] = StageBuild.new(self, near)
		budget -= _making[near].work(budget)
	_busy = false
	for near: int in range(first, last + 1):
		if _making.has(near) and _making[near].is_whole():
			_show(near)


func _drop_far(first: int, last: int) -> void:
	for making: int in _making.keys():
		if making < first or making > last:
			_leave(_making[making].drop())
			_making.erase(making)


## Zoned: the stage made ahead that is whole and waits, hidden, to be shown, or 0 while there is
## none. Whoever decorates a stage can make its own part for this one ready, hidden too.
func made_ahead() -> int:
	for depth: int in _making:
		if zoned and _making[depth].is_whole():
			return depth
	return 0


## Zoned: the look of the stage shown (the one built), or of stage 1 before any is. Null when not
## zoned.
func zone_look() -> ZoneLook:
	if not zoned:
		return null
	var stage: int = 1
	for built: int in _levels:
		stage = built
	return ZoneLook.of(area, stage)


## The look's index in [constant LabyrinthTiles.STRATA] that [param depth] is drawn with: its
## area's when zoned, by depth otherwise.
func band_of(depth: int) -> int:
	if zoned:
		return ZoneLook.of(area, depth).band
	return AmbienceMood.band(depth)


## The rooms of stage [param depth] as drawn, or null where rooms are drawn as their rectangles
## (a flat labyrinth, a view that is not zoned).
func shapes(depth: int) -> StageShapes:
	_whole_at(depth)
	if not zoned or not _winding():
		return null
	if _shaped_for != area or _shapes.size() > KEEP_RADIUS * 2:
		_shapes.clear()
		_shaped_for = area
	if not _shapes.has(depth):
		_shapes[depth] = StageShapes.of(labyrinth, depth, ZoneLook.of(area, depth))
	return _shapes[depth]


## The doorways shown on [param depth] (zoned only), in world pixels: one where the shaft from it
## left (the way on) and one where the shaft from the stage before it arrived (the way back).
## Each stands on the floor, two tiles wide, centred on the shaft's middle. On a winding stage
## they are where its course leaves and, from stage 2 on, where it arrives, each on the floor of
## the room that point is in.
func doorways(depth: int) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	_whole_at(depth)
	if not zoned:
		return rects
	var level: LabyrinthLevel = labyrinth.level(depth)
	var size: Vector2 = Vector2(PixelSheet.load_sheet(DOORWAY).size)
	if _winding():
		var marks: Array[float] = [level.course.exit]
		if depth > 1:
			marks.append(level.course.entry)
		for mark: float in marks:
			var feet: Vector2 = level.course.point_at(mark)
			rects.append(
				Rect2(feet.x * TILE - size.x / 2.0, (feet.y + 1.0) * TILE - size.y, size.x, size.y)
			)
		return rects
	var floor_px: float = (level.floor_y + 1) * TILE
	var columns: Array[int] = [labyrinth.shaft_column(depth)]
	if depth > 1:
		columns.append(labyrinth.shaft_column(depth - 1))
	for column: int in columns:
		var middle: float = (column + Labyrinth.SHAFT_WIDTH / 2.0) * TILE
		rects.append(Rect2(middle - size.x / 2.0, floor_px - size.y, size.x, size.y))
	return rects


## The open rectangles that reach into the band of [param depth], as drawn: zoned, its chambers,
## tunnels and the ladders inside it, and its side paths' rooms, tunnels and ladders; otherwise
## those of the levels either side too, shafts included. A room cut to a shape answers with its
## [method RoomShape.bounds], which holds earth too: [method is_open] is the truth of a tile.
func open_rects_near(depth: int) -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	_whole_at(depth)
	var cut: StageShapes = shapes(depth)
	if cut != null:
		return cut.open_rects()
	if zoned:
		var level: LabyrinthLevel = labyrinth.level(depth)
		for chamber: LabyrinthChamber in level.chambers:
			rects.append(chamber.rect)
		rects.append_array(level.tunnels)
		rects.append_array(level.ladders)
		rects.append_array(level.side_rects())
		return rects
	for near: int in range(maxi(1, depth - 1), depth + 2):
		rects.append_array(labyrinth.level(near).open_rects())
	return rects


## Shows [param other] instead, when the party arrives in another area: every built level is
## freed, one being made too, and the next [method set_focus] builds the new labyrinth's.
func show_labyrinth(other: Labyrinth) -> void:
	_drop_making()
	for built: int in _levels.keys():
		_levels[built].free()
		_levels.erase(built)
		level_freed.emit(built)
	labyrinth = other
	_shapes.clear()
	cuts += 1


## Depths currently built, ascending. Not zoned, a stage being made is made whole first; zoned,
## the stage made ahead is not among them until it is shown.
func built_depths() -> Array[int]:
	var depths: Array[int] = []
	if not zoned:
		for making: int in _making.keys():
			_show(making)
	for depth: int in _levels:
		depths.append(depth)
	depths.sort()
	return depths


## The world pixel row the ceiling over [param point] (in world pixels) starts at, as the room it
## is in is drawn: its [RoomShape]'s ceiling over that column on a winding stage, its rectangle's
## top otherwise; -INF where no room of a built stage holds it.
func ceiling_over(point: Vector2) -> float:
	var tile := Vector2i((point / TILE).floor())
	_whole_at(floori(float(tile.y) / _rows()) + 1)
	for depth: int in _levels:
		var level: LabyrinthLevel = labyrinth.level(depth)
		if not level.band.has_point(tile):
			continue
		for room: LabyrinthChamber in level.chambers:
			if room.rect.has_point(tile):
				return _ceiling_of(depth, room, tile.x)
		for path: SidePath in level.side_paths:
			if path.room.rect.has_point(tile):
				return _ceiling_of(depth, path.room, tile.x)
	return -INF


## True if this world tile is open space (walkable or climbable air): inside a chamber, a
## tunnel or a shaft. The surface sky and everything outside the band's columns are not. Zoned,
## a shaft is earth; and a winding stage that is built stands alone, the rows of earth drawn
## round it being earth whatever the stages above and below hold there.
func is_open(tile: Vector2i) -> bool:
	if tile.y < 0 or tile.x < 0 or tile.x >= _W:
		return false
	if zoned and _winding():
		return shapes(_stage_drawn_at(tile.y)).is_open(tile)
	var depth: int = tile.y / _rows() + 1
	_whole_at(depth)
	var level: LabyrinthLevel = labyrinth.level(depth)
	for rect: Rect2i in level.open_rects():
		if rect.has_point(tile):
			return not zoned or rect != level.shaft_down
	return not zoned and depth > 1 and labyrinth.level(depth - 1).shaft_down.has_point(tile)


## What is drawn at a world tile, bottom layer first, as "<sheet>/<part>" (for example
## "loam/buried_2", "loam/edge_1", "ladder/left"). Empty where nothing is built.
func visuals_at(tile: Vector2i) -> PackedStringArray:
	var layers: Array[TileMapLayer] = []
	var depth: int = _stage_drawn_at(tile.y)
	_whole_at(depth)
	if tile.y < 0 and not _levels.has(depth):
		if _surface != null:
			layers.append(_surface)
	elif _levels.has(depth):
		for child: Node in _levels[depth].get_children():
			if child is TileMapLayer:
				layers.append(child as TileMapLayer)
	var visuals: PackedStringArray = []
	for layer: TileMapLayer in layers:
		var source_id: int = layer.get_cell_source_id(tile)
		if source_id >= 0:
			visuals.append(LabyrinthTiles.describe(source_id, layer.get_cell_atlas_coords(tile)))
	return visuals


## World pixel position of a world tile position (for placing things on the floor).
static func to_pixels(world_tiles: Vector2) -> Vector2:
	return world_tiles * TILE


func _ceiling_of(depth: int, room: LabyrinthChamber, column: int) -> float:
	var cut: StageShapes = shapes(depth)
	var shape: RoomShape = cut.shape_of(room) if cut != null else null
	var row: int = shape.ceiling_row(column) if shape != null else room.rect.position.y
	return row * TILE


## Rows of world each stage takes.
func _rows() -> int:
	return labyrinth.band_height()


func _winding() -> bool:
	return labyrinth.shape == Labyrinth.Shape.WINDING


## The stage whose drawing holds world row [param row]: the one whose band it is in, or, for a
## winding stage that is built, also the rows of earth drawn above and below it. Less than 1
## above the ground.
func _stage_drawn_at(row: int) -> int:
	if zoned and _winding():
		for built: int in _levels:
			var top: int = (built - 1) * _rows()
			if row >= top - SURROUND_ROWS and row < top + _rows() + SURROUND_ROWS:
				return built
	return floori(float(row) / _rows()) + 1


## Shows stage [param depth], whole: the one being made, the rest of it made at once, or a new
## one made at once.
func _show(depth: int) -> void:
	var build: StageBuild = _making.get(depth, null)
	if build == null:
		build = StageBuild.new(self, depth)
	_making.erase(depth)
	var was_busy: bool = _busy
	_busy = true
	build.show()
	_busy = was_busy
	_levels[depth] = build.node
	cuts += 1
	level_built.emit(depth)


## Not zoned: a stage being made that is asked about is made whole and shown first, so no answer
## is of half a stage. Zoned, the stage being made is hidden, and no answer is of it.
func _whole_at(depth: int) -> void:
	if not zoned and not _busy and _making.has(depth):
		_show(depth)


## Frees every stage being made, unseen and untold.
func _drop_making() -> void:
	for making: int in _making.keys():
		_leave(_making[making].drop())
	_making.clear()


## Takes [param node], a stage's, off the screen at once; it is freed over the next calls of
## [method set_focus], a layer each, as freeing all its tiles in one frame is a frame's work.
func _leave(node: Node2D) -> void:
	if node != null:
		node.visibility_layer = StageBuild.HIDDEN
		node.name = "Left"
		for child: Node in node.get_children():
			if not child is TileMapLayer:
				child.free()  # its doorways: a search of the view finds only the shown stage's
		_leaving.append(node)


## Frees one tile layer of a stage that has left, or the stage's node once it has none; false if
## no stage is leaving.
func _free_some_left() -> bool:
	if _leaving.is_empty():
		return false
	for child: Node in _leaving[0].get_children():
		if child is TileMapLayer:
			child.free()
			return true
	_leaving[0].free()
	_leaving.remove_at(0)
	return true


func _build_surface() -> void:
	var surface := Node2D.new()
	surface.name = "Surface"
	add_child(surface)
	_surface = StageBuild.new_layer("Sky")
	surface.add_child(_surface)
	var surface_id: int = LabyrinthTiles.source(LabyrinthTiles.SURFACE)
	var sky: Vector2i = LabyrinthTiles.coords(LabyrinthTiles.SURFACE, "sky")
	var ground: Vector2i = LabyrinthTiles.coords(LabyrinthTiles.SURFACE, "ground")
	for y: int in range(-SKY_ROWS, 0):
		for x: int in _W:
			_surface.set_cell(Vector2i(x, y), surface_id, ground if y == -1 else sky)
