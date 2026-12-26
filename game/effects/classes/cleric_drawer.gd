class_name ClericDrawer
extends ClassDrawer
## The looks of the Cleric's abilities: gilt and clean rings, columns and rays. Each ability's look
## is a [ClericLook] of its own ([ClericJudgment], [ClericMend], [ClericConsecrate],
## [ClericSunburst]), which this hands the ability's events and acts to; here is what the four
## share: where the staff stands, and the room as it is drawn round the fight.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached (and where each stood, so a look can draw over one the
## landing killed) and the Cleric's own shots due, bolts and heals, and hands each on as the sync
## settles ([method advance]) or the fight ends ([method fight_over]), whichever is first. A
## fight's end ends what waits on it, but what is under way plays out (a column, a ring passing
## down, rays).

## Where the staff's foot stands from the Cleric's feet, toward its facing.
const STAFF: float = 5.0
## Tiles a ray or a column is followed through the room, at most.
const MOST_TILES: int = 40


func _init() -> void:
	_book_asks_middles = true
	add_look(ClericJudgment.ID, ClericJudgment.new(self))
	add_look(ClericMend.ID, ClericMend.new(self))
	add_look(ClericConsecrate.ID, ClericConsecrate.new(self))
	add_look(ClericSunburst.ID, ClericSunburst.new(self))


func _draw_act(act: Act) -> void:
	super(act)
	ClericLook.Pulse.show(self, act)


func class_id() -> StringName:
	return &"cleric"


# --- For the looks ------------------------------------------------------------


## The newest act of [param look] begun by fighter [param source] on fighter [param target] (any,
## when below -1), the one standing nearest [param x], within a tile, when that is given; or
## null.
func find_on(look: StringName, source: int, target: int, x: float = NAN) -> Act:
	var found: Act = null
	var nearest: float = World.TILE
	for act: Act in _acts:
		if act.look != look or act.source != source or (target >= -1 and act.target != target):
			continue
		if is_nan(x):
			found = act
		elif absf(act.at.x - x) <= nearest:
			nearest = absf(act.at.x - x)
			found = act
	return found


## Where the planted staff's foot of a Cleric standing at [param feet], facing [param facing], is.
static func staff_foot(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(STAFF * facing, 0.0)


## The room [param stage]'s fight is in, as drawn: (its rectangle in tiles, the shape it is cut
## to or null), asked once as a look begins.
static func room_of(stage: World) -> Array:
	var run: Expedition = stage.simulation.expedition
	var chamber: LabyrinthChamber = run.chamber()
	if chamber == null:
		return [Rect2i(), null]
	var shapes: StageShapes = stage.labyrinth_view.shapes(run.depth)
	var shape: RoomShape = shapes.shape_of(chamber) if shapes != null else null
	return [chamber.rect, shape]


## True if world tile [param tile] is open in [param where] (a [method room_of]).
static func open_in(where: Array, tile: Vector2i) -> bool:
	var rect: Rect2i = where[0]
	var shape: RoomShape = where[1]
	if shape != null:
		return shape.is_open(tile)
	return rect.has_point(tile)


## Where a ray from [param from] going [param way] (one pixel long) first leaves [param where]
## (a [method room_of]): the edge of the last open tile it crosses, followed tile by tile.
static func ray_end(where: Array, from: Vector2, way: Vector2) -> Vector2:
	var tile := Vector2i((from / World.TILE).floor())
	if not open_in(where, tile):
		return from
	var step := Vector2i(int(signf(way.x)), int(signf(way.y)))
	var next := Vector2(
		(tile.x + (1 if step.x > 0 else 0)) * World.TILE,
		(tile.y + (1 if step.y > 0 else 0)) * World.TILE
	)
	var t_x: float = (next.x - from.x) / way.x if step.x != 0 else INF
	var t_y: float = (next.y - from.y) / way.y if step.y != 0 else INF
	var d_x: float = World.TILE / absf(way.x) if step.x != 0 else INF
	var d_y: float = World.TILE / absf(way.y) if step.y != 0 else INF
	var gone: float = 0.0
	for i: int in MOST_TILES:
		if t_x < t_y:
			gone = t_x
			tile.x += step.x
			t_x += d_x
		else:
			gone = t_y
			tile.y += step.y
			t_y += d_y
		if not open_in(where, tile):
			break
	return from + way * gone
