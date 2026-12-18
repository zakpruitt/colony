class_name ClericDrawer
extends ClassDrawer
## The looks of the Cleric's abilities: gilt and clean rings, columns and rays. Each ability's look
## is a [ClericLook] of its own ([ClericJudgment], [ClericMend], [ClericConsecrate],
## [ClericSunburst]), which this hands the ability's events and acts to; here is what the four
## share: where a fighter's head and middle are, the room as it is drawn round the fight, and
## lines, rings and columns painted as runs of pixels rather than a call a pixel.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached (and where each stood, so a look can draw over one the
## landing killed) and the Cleric's own shots due, bolts and heals, and hands each on as the sync
## settles ([method advance]) or the fight ends ([method fight_over]), whichever is first. A
## fight's end ends what waits on it, but what is under way plays out (a column, a ring passing
## down, rays).

## Where the staff's foot stands from the Cleric's feet, toward its facing.
const STAFF: float = 5.0
## Pixels a unit ring is worked out for, at most, round its edge.
const RING_POINTS: int = 96
## Tiles a ray or a column is followed through the room, at most.
const MOST_TILES: int = 40

## A unit circle's points, worked out once.
var _unit := PackedVector2Array()


func _init() -> void:
	_book_asks_middles = true
	add_look(ClericJudgment.ID, ClericJudgment.new(self))
	add_look(ClericMend.ID, ClericMend.new(self))
	add_look(ClericConsecrate.ID, ClericConsecrate.new(self))
	add_look(ClericSunburst.ID, ClericSunburst.new(self))
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))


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


## A line of whole pixels from [param from] to [param to] in [param colour], painted as runs
## along its longer way.
func line(from: Vector2, to: Vector2, colour: Color) -> void:
	var x0: int = roundi(from.x)
	var y0: int = roundi(from.y)
	var x1: int = roundi(to.x)
	var y1: int = roundi(to.y)
	var wide: int = absi(x1 - x0)
	var tall: int = absi(y1 - y0)
	var steps: int = maxi(wide, tall)
	if steps == 0:
		_put(x0, y0, colour)
		return
	var across: bool = wide >= tall
	var main: Vector2i = Vector2i(x0, x1) if across else Vector2i(y0, y1)
	var minor: Vector2i = Vector2i(y0, y1) if across else Vector2i(x0, x1)
	var step: int = signi(main.y - main.x)
	var lanes: int = absi(minor.y - minor.x)
	var lane_step: int = signi(minor.y - minor.x)
	for j: int in lanes + 1:
		# Steps a to b sit on lane j: those whose share of the minor way rounds to it.
		var a: int = 0 if j == 0 else ceili((j - 0.5) * steps / float(lanes))
		var b: int = steps if j == lanes else ceili((j + 0.5) * steps / float(lanes)) - 1
		var lane: int = minor.x + lane_step * j
		_run(across, lane, main.x + step * a, main.x + step * b, colour)


## A ring about [param centre], [param radius] across and down, in [param colour], from a unit
## circle's points worked out once, painted as runs along its rows. With [param on] above 0 it is
## dashed: of every [param on] + [param off] points, [param on] lit, the pattern turned by
## [param turn] radians. With [param upper] false its top half is left out (the half behind a
## figure).
func ring(
	centre: Vector2,
	radius: Vector2,
	colour: Color,
	on: int = 0,
	off: int = 0,
	turn: float = 0.0,
	upper: bool = true
) -> void:
	var count: int = _unit.size()
	if count == 0 or radius.x < 0.5:
		return
	var step: int = maxi(1, count / maxi(8, ceili((radius.x + radius.y) * 4.0)))
	var period: int = on + off
	var shift: int = roundi(turn / TAU * count / step)
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	var i: int = 0
	var n: int = 0
	while i < count:
		var lit: bool = on <= 0 or posmod(n + shift, period) < on
		var point: Vector2 = _unit[i]
		i += step
		n += 1
		if not lit or (not upper and point.y < -0.01):
			if have:
				_run(true, row, first, last, colour)
				have = false
			continue
		var x: int = roundi(centre.x + point.x * radius.x)
		var y: int = roundi(centre.y + point.y * radius.y)
		if have and y == row and (x == last + 1 or x == last or x == last - 1):
			last = x
			continue
		if have:
			_run(true, row, first, last, colour)
		have = true
		row = y
		first = x
		last = x
	if have:
		_run(true, row, first, last, colour)


# --- Inside -------------------------------------------------------------------


## A laying of one of the four, and the end of a status of theirs, are their look's too.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.EFFECT_LAID:
			var by: AbilityLook = _looks.get(event.ability_id)
			if by != null and _world.character(event.source_id) != null:
				by.laid(event)
		SimEvent.Kind.STATUS_ENDED:
			if _looks.has(event.ability_id):
				_looks[event.ability_id].status_ended(event)
	super(event)
