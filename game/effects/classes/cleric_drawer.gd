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

## A fighter's height while it has no picture, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0
## Where the staff's foot stands from the Cleric's feet, toward its facing.
const STAFF: float = 5.0
## Pixels a unit ring is worked out for, at most, round its edge.
const RING_POINTS: int = 96
## Tiles a ray or a column is followed through the room, at most.
const MOST_TILES: int = 40

## Each ability's look, by its id.
var _looks: Dictionary[StringName, ClericLook] = {}
## The augment (or, for one of its own, the ability) of each of the four abilities' effects.
var _later: Dictionary[AbilityEffect, StringName] = {}
## Each fighter's picture height, read once a fight.
var _heights: Dictionary[int, float] = {}
## What each act's look worked out once as it began, by act.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []
## The later landings heard and whom they reached; made as the drawer is set up.
var _book: LandingBook
## Hands a settled landing to its look, made once.
var _draw_landing: Callable
## A unit circle's points, worked out once.
var _unit := PackedVector2Array()


func _init() -> void:
	_looks[ClericJudgment.ID] = ClericJudgment.new(self)
	_looks[ClericMend.ID] = ClericMend.new(self)
	_looks[ClericConsecrate.ID] = ClericConsecrate.new(self)
	_looks[ClericSunburst.ID] = ClericSunburst.new(self)
	_draw_landing = _hand_on
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))


func setup(stage: World) -> void:
	super(stage)
	_book = LandingBook.new(stage, class_id(), LandingBook.ANYWHERE, [])
	_book.middle_of = middle_of
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"cleric"


func abilities() -> Array[StringName]:
	return [ClericJudgment.ID, ClericMend.ID, ClericConsecrate.ID, ClericSunburst.ID]


## Draws the landings this sync heard that reached someone, then ages everything.
func advance(delta: float, catching_up: bool) -> void:
	if _book != null:
		if catching_up:
			_book.clear()
		else:
			_book.settle(_draw_landing)
	super(delta, catching_up)
	_let_go()


## Draws the landings heard before it (the one that ended the fight among them), lets what is
## under way play out, and ends what waits on the fight.
func fight_over() -> void:
	if _book != null:
		_book.settle(_draw_landing)
		_book.fight_over()
	for act: Act in _acts:
		_looks[act.ability_id].ending(act)
	super()
	_let_go()
	_heights.clear()


func clear() -> void:
	if _book != null:
		_book.clear()
		_book.fight_over()
	super()
	_shapes.clear()
	_heights.clear()


func _started(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].started(event, ability)


func _used(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].used(event, ability)


func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if _world.character(event.source_id) == null:
		return
	_book.open(event, effect)


func _struck(event: SimEvent, ability_id: StringName) -> void:
	_looks[ability_id].struck(event)


func _tick(act: Act, delta: float) -> void:
	_looks[act.ability_id].tick(act, delta)


func _draw_act(act: Act) -> void:
	_looks[act.ability_id].draw(act)


# --- For the looks ------------------------------------------------------------


## The world the drawer stands in.
func world() -> World:
	return _world


## The drawer's own randomness, for shapes worked out once.
func rng() -> RandomNumberGenerator:
	return _rng


## The pixel row of the fight's floor.
func floor_row() -> float:
	return _floor()


## The newest act of [param look] begun by fighter [param source] (on fighter [param target],
## when one is given; standing nearest [param x], within a tile, when that is given), or null.
func find(look: StringName, source: int, target: int = -2, x: float = NAN) -> Act:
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


## Keeps [param shape] as what [param act]'s look worked out for it, until the act ends.
func keep(act: Act, shape: RefCounted) -> void:
	_shapes[act] = shape


## What [param act]'s look worked out for it as it began, or null.
func shape_of(act: Act) -> RefCounted:
	return _shapes.get(act, null)


## The id of the [param index]th fighter the landing being handed in reached ([method
## ClericLook.landed] gives where its fighters begin and how many there are).
func reached(index: int) -> int:
	return _book.reached_id(index)


## Where the [param index]th fighter the landing being handed in reached stood as the landing
## was told: its feet, or with [param middle] where a blow strikes it.
func reached_at(index: int, middle: bool = false) -> Vector2:
	return _book.reached_at(index, middle)


## The height of fighter [param id]'s picture, read once a fight; 0 when it is not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	var height: float = NO_PICTURE
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			height = float(part.texture.get_height())
			break
	_heights[id] = height
	return height


## Where a blow strikes fighter [param id]: its middle, over its feet, a floating monster's whole
## hover higher; the floor at x 0 when it is not shown.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	return sprite.position - Vector2(0.0, roundf(up))


## The top of fighter [param id]'s picture, over its feet; the floor at x 0 when it is not shown.
func head_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	return sprite.position - Vector2(0.0, roundf(height_of(id) + SpriteBounds.hover(sprite)))


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()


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


## One run of a line: across (a row, [param lane] its y) or upright (a column), from
## [param first] to [param last] along it.
func _run(across: bool, lane: int, first: int, last: int, colour: Color) -> void:
	var low: int = mini(first, last)
	var long: int = absi(last - first) + 1
	if across:
		px_rect(Rect2i(low, lane, long, 1), colour)
	else:
		px_rect(Rect2i(lane, low, 1, long), colour)


## Tells the book every event; a status of one of the four outside a landing, and its end, and
## a laying, are their look's.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.EFFECT_LAID:
			var by: ClericLook = _looks.get(event.ability_id)
			if by != null and _world.character(event.source_id) != null:
				by.laid(event)
		SimEvent.Kind.STATUS_ENDED:
			if _looks.has(event.ability_id):
				_looks[event.ability_id].status_ended(event)
	_book.hear(event)
	if event.kind != SimEvent.Kind.STATUS_BEGAN or _book.telling():
		return
	if _looks.has(event.ability_id) and _world.character(event.source_id) != null:
		if _world.may_animate(event):
			_looks[event.ability_id].status(event)


## Hands a landing the book settled to its look, with the fighters it reached.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	var look: ClericLook = _looks[landing.ability_id]
	look.landed(landing, effect, _augment_of(effect), 0, _book.reached_count())


## Lets go of the shapes of acts that have ended.
func _let_go() -> void:
	if _shapes.is_empty():
		return
	_gone.clear()
	for act: Act in _shapes:
		if not _acts.has(act):
			_gone.append(act)
	for act: Act in _gone:
		_shapes.erase(act)


## The id of the augment of one of the four abilities that adds [param effect], or the
## ability's own id for one of its own.
func _augment_of(effect: AbilityEffect) -> StringName:
	if _later.is_empty():
		for ability_id: StringName in abilities():
			var ability: AbilityDef = Content.ability(ability_id)
			if ability == null:
				continue
			for own: AbilityEffect in ability.effects:
				_later[own] = ability_id
			for augment: AugmentDef in ability.augments:
				for added: AbilityEffect in augment.adds:
					_later[added] = augment.id
	return _later.get(effect, &"")
