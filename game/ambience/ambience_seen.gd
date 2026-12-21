class_name AmbienceSeen
extends RefCounted
## What of the stage shown the party has seen: the view's own memory, beside [AmbienceRooms].
## A place is seen if it is a lit room, a tunnel or ladder that touches a lit room (its whole
## length), or earth within [member reach] tiles of one of those; everything else is black. Told
## the whole stage is seen ([method see_all]), nothing of it is black.
##
## It is decided from the level's rectangles (rooms, tunnels, ladders, side paths), never from
## which tiles are open. A room drawn in a shape of its own counts as the bounds of that shape,
## so the earth over a room opened upward is seen as over any other. It keeps one small map,
## a pixel a tile, that the darkness's veil reads
## ([member texture]): how near each tile is to something seen, so the black's edge is soft. A
## place just seen comes out of the black over [constant SHOW_SECONDS], one forgotten goes back
## into it over [constant HIDE_SECONDS]; told to settle at once, neither fades. The map is
## remade only while something fades.
##
## It is off (everything seen) until [method follow] is given a level.

## How many tiles of earth round a seen place are seen with no Beacon: the nearest whole, the rest
## fading.
const REACH: int = 3
## Seconds for the black to leave a place, and to close over one.
const SHOW_SECONDS: float = 0.4
## Places of the level followed listed again a frame when the reach changes, as a stage made
## ahead is listed a few a frame.
const WIDEN_PLACES: int = 3
const HIDE_SECONDS: float = 0.6
const TILE: int = LabyrinthView.TILE


## One room, tunnel or ladder: the rooms that make it seen (itself, for a room), the map's
## tiles inside it, and those round it with how near each is.
class Place:
	extends RefCounted
	var rooms: PackedInt32Array = []
	var inside: PackedInt32Array = []
	var around: PackedInt32Array = []
	var nearness: PackedByteArray = []
	## How far each tile round it is from it, in tiles, so its nearness can be worked out again
	## for another reach.
	var distance: PackedFloat32Array = []
	## How much of it is out of the black, 0 to 1, and where that is heading.
	var shown: float = 0.0
	var goal: float = 0.0


## The places of one level and the room of its map, listed a few at a time.
class Survey:
	extends RefCounted
	var level: LabyrinthLevel
	## The tiles of earth round a place it lists.
	var reach: int
	var origin: Vector2i
	var size: Vector2i
	var rooms: Array[Place] = []
	var links: Array[Place] = []
	## The rectangles still to make places of, the rooms' first, and the rooms that light each.
	var _rects: Array[Rect2i] = []
	var _lit_by: Array[PackedInt32Array] = []
	var _room_count: int = 0
	var _at: int = 0

	func _init(of_level: LabyrinthLevel, shapes: StageShapes, tiles: int) -> void:
		level = of_level
		reach = tiles
		var cover: Rect2i = level.band.grow(reach + 1)
		origin = cover.position
		size = cover.size
		var bounds: Dictionary[int, Rect2i] = {}
		for room: LabyrinthChamber in level.chambers:
			bounds[room.index] = AmbienceSeen._bounds(shapes, room)
		for at: int in level.side_paths.size():
			bounds[AmbienceRooms.CACHE + at] = AmbienceSeen._bounds(
				shapes, level.side_paths[at].room
			)
		for room: int in bounds:
			_rects.append(bounds[room])
			_lit_by.append(PackedInt32Array([room]))
		_room_count = _rects.size()
		var ways: Array[Rect2i] = level.tunnels + level.ladders
		for path: SidePath in level.side_paths:
			ways.append(path.tunnel)
			ways.append(path.ladder)
		for way: Rect2i in ways:
			if not way.has_area():
				continue
			var touched: PackedInt32Array = []
			for room: int in bounds:
				if way.grow(1).intersects(bounds[room]):
					touched.append(room)
			_rects.append(way)
			_lit_by.append(touched)

	## How many places are still to make.
	func left() -> int:
		return _rects.size() - _at

	## Makes up to [param places] more places; true once every one is made.
	func work(places: int) -> bool:
		var last: int = mini(_at + places, _rects.size())
		while _at < last:
			var made: Place = AmbienceSeen._place(_rects[_at], _lit_by[_at], origin, size, reach)
			if _at < _room_count:
				rooms.append(made)
			else:
				links.append(made)
			_at += 1
		return _at >= _rects.size()


## The map: a tile a pixel, red for how near that tile is to something seen. One object for
## good; its pixels change only while a place fades.
var texture := ImageTexture.new()
## The world tile of the map's first pixel.
var origin: Vector2i = Vector2i.ZERO
## Goes up each time the map's pixels, its place or whether it is on changes.
var changes: int = 0
## How many tiles of earth round a seen place are seen ([method set_reach]).
var reach: int = REACH

var _level: LabyrinthLevel
var _rooms: Array[Place] = []
var _links: Array[Place] = []
var _size: Vector2i = Vector2i.ZERO
var _bytes: PackedByteArray = []
## The map's pixels as the texture takes them: one object, filled again from the bytes.
var _map: Image
var _lit_at: int = -1
var _fading: int = 0
## The places of a level that may be followed next, listed before it is; null for none.
var _ahead: Survey
## The rooms as drawn of the level followed.
var _shapes: StageShapes
## The reach the earth is shown at now, moving to [member reach], and the one it moves from.
var _reach_shown: float = REACH
var _reach_from: float = REACH
## The level followed listed again for a new reach, a few places a frame; null while none is.
var _widening: Survey
## How much of the whole stage is out of the black (0 to 1), and where that is heading.
var _whole: float = 0.0
var _whole_goal: float = 0.0


## True while there is a stage whose unseen places are black.
func is_on() -> bool:
	return _level != null


## How many places are coming out of the black or going into it, the earth widening and the whole
## stage coming out counted as one each.
func fading() -> int:
	var widening: bool = _widening != null or _reach_shown != reach
	return _fading + int(widening) + int(_whole != _whole_goal)


## Takes what is seen from [param rooms], the lit rooms of [param level] (the stage shown);
## null for a stage with nothing hidden. [param shapes] are its rooms as drawn, or null where
## they are drawn as their rectangles. [param at_once], or a level not followed before, shows
## it with no fade.
func follow(
	level: LabyrinthLevel, shapes: StageShapes, rooms: AmbienceRooms, at_once: bool
) -> void:
	var fresh: bool = level != _level
	if fresh:
		_level = level
		_shapes = shapes
		_widening = null
		_reach_shown = reach
		_survey(shapes)
	if level == null or not (fresh or at_once or _lit_at != rooms.changes):
		return
	_lit_at = rooms.changes
	var moved: bool = fresh
	_fading = 0
	for place: Place in _rooms:
		moved = _aim(place, rooms, fresh or at_once) or moved
	for place: Place in _links:
		moved = _aim(place, rooms, fresh or at_once) or moved
	if moved:
		_compose()


## Lists up to [param places] more places of [param level], a stage that may be followed next,
## so that following it lists none; true once every one is listed. A null level forgets the
## one listed. It changes nothing that is shown.
func survey_ahead(level: LabyrinthLevel, shapes: StageShapes, places: int) -> bool:
	if level == null:
		_ahead = null
		return true
	if _ahead == null or _ahead.level != level or _ahead.reach != reach:
		_ahead = Survey.new(level, shapes, reach)
	return _ahead.work(places)


## Sees [param tiles] tiles of earth round a seen place from now on. With [param at_once] the
## places of the level followed are listed again now and shown at that reach; otherwise they are
## listed [constant WIDEN_PLACES] a frame, and once all are the earth widens over
## [constant SHOW_SECONDS]. Each place listed again is as far out of the black, and heading
## where, it was.
func set_reach(tiles: int, at_once: bool) -> void:
	if tiles == reach:
		return
	reach = tiles
	_ahead = null
	_widening = null
	if _level == null or at_once:
		_reach_shown = reach
	if _level == null:
		return
	if at_once:
		_take(Survey.new(_level, _shapes, reach))
	else:
		_widening = Survey.new(_level, _shapes, reach)


## Shows the places of [param survey], the level followed listed again, each as the place it
## replaces showed.
func _take(survey: Survey) -> void:
	var rooms: Array[Place] = _rooms
	var links: Array[Place] = _links
	var lit_at: int = _lit_at
	var ahead: Survey = _ahead
	_ahead = survey
	_survey(_shapes)
	_ahead = ahead
	_lit_at = lit_at
	for i: int in mini(rooms.size(), _rooms.size()):
		_keep(_rooms[i], rooms[i])
	for i: int in mini(links.size(), _links.size()):
		_keep(_links[i], links[i])
	_reach_from = _reach_shown
	_near_again()
	_compose()


## Shows the whole stage followed, and every stage after it, with [param whole] (nothing black);
## at once with [param at_once], or out of the black over [constant SHOW_SECONDS].
func see_all(whole: bool, at_once: bool) -> void:
	_whole_goal = 1.0 if whole else 0.0
	if at_once and _whole != _whole_goal:
		_whole = _whole_goal
		if _level != null:
			_compose()


## Moves the fades on by [param delta] seconds. Nothing to do, and nothing done, while none runs.
func advance(delta: float) -> void:
	if _widening != null and _widening.work(WIDEN_PLACES):
		var listed: Survey = _widening
		_widening = null
		_take(listed)
	var widening: bool = _widening == null and _reach_shown != reach
	if _fading == 0 and not widening and _whole == _whole_goal:
		return
	_whole = move_toward(_whole, _whole_goal, delta / SHOW_SECONDS)
	if widening:
		var rate: float = maxf(absf(reach - _reach_from), 1.0) / SHOW_SECONDS
		_reach_shown = move_toward(_reach_shown, reach, delta * rate)
		_near_again()
	if _level == null:
		return
	_fading = 0
	for place: Place in _rooms:
		_fade(place, delta)
	for place: Place in _links:
		_fade(place, delta)
	_compose()


## How near the world pixel [param world_pixels] is to something seen, 0 (black) to 1, as the
## veil's shader reads the map: between the tiles' middles, a blend of the four round it.
func nearness_at(world_pixels: Vector2) -> float:
	if _level == null:
		return 1.0
	var point := Vector2(floorf(world_pixels.x) + 0.5, floorf(world_pixels.y) + 0.5)
	var cell: Vector2 = point / TILE - Vector2(origin)
	if cell.x < 0.0 or cell.y < 0.0 or cell.x > _size.x or cell.y > _size.y:
		return 0.0
	cell -= Vector2(0.5, 0.5)
	var low := Vector2i(cell.floor())
	var share: Vector2 = cell - Vector2(low)
	var top: float = lerpf(_byte(low.x, low.y), _byte(low.x + 1, low.y), share.x)
	var bottom: float = lerpf(_byte(low.x, low.y + 1), _byte(low.x + 1, low.y + 1), share.x)
	return lerpf(top, bottom, share.y) / 255.0


func _byte(x: int, y: int) -> float:
	return _bytes[clampi(y, 0, _size.y - 1) * _size.x + clampi(x, 0, _size.x - 1)]


## Sets where [param place] is heading by whether one of its rooms is lit, and there at once
## with [param at_once]. True if what it shows changed.
func _aim(place: Place, rooms: AmbienceRooms, at_once: bool) -> bool:
	var goal: float = 0.0
	for room: int in place.rooms:
		if rooms.is_lit(room):
			goal = 1.0
			break
	place.goal = goal
	if at_once:
		var moved: bool = place.shown != goal
		place.shown = goal
		return moved
	if place.shown != goal:
		_fading += 1
	return false


func _fade(place: Place, delta: float) -> void:
	if place.shown == place.goal:
		return
	if place.goal > place.shown:
		place.shown = minf(place.shown + delta / SHOW_SECONDS, place.goal)
	else:
		place.shown = maxf(place.shown - delta / HIDE_SECONDS, place.goal)
	if place.shown != place.goal:
		_fading += 1


## Takes the level's places, listed ahead ([method survey_ahead]) or now, and makes the map's
## room: the level's band and the earth round it that can be seen, with a tile of black beyond.
func _survey(shapes: StageShapes) -> void:
	_rooms = []
	_links = []
	_lit_at = -1
	_fading = 0
	changes += 1
	if _level == null:
		return
	var survey: Survey = _ahead
	if survey == null or survey.level != _level or survey.reach != reach:
		survey = Survey.new(_level, shapes, reach)
	_ahead = null
	survey.work(survey.left())
	origin = survey.origin
	_size = survey.size
	_rooms = survey.rooms
	_links = survey.links
	_bytes.resize(_size.x * _size.y)
	_bytes.fill(0)
	_map = Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, _bytes)
	texture.set_image(_map)


## The tiles [param room] reaches as drawn: its shape's bounds, or its rectangle with no shape.
static func _bounds(shapes: StageShapes, room: LabyrinthChamber) -> Rect2i:
	var shape: RoomShape = shapes.shape_of(room) if shapes != null else null
	return shape.bounds() if shape != null else room.rect


## The place of [param rect] (world tiles), seen while one of [param rooms] is lit, on a map
## whose first tile is [param first] and that is [param span] tiles, with the earth
## [param tiles] round it.
static func _place(
	rect: Rect2i, rooms: PackedInt32Array, first: Vector2i, span: Vector2i, tiles: int
) -> Place:
	var made := Place.new()
	made.rooms = rooms
	var covered: Rect2i = rect.grow(tiles).intersection(Rect2i(first, span))
	for y: int in range(covered.position.y, covered.end.y):
		for x: int in range(covered.position.x, covered.end.x):
			var cell: int = (y - first.y) * span.x + (x - first.x)
			var out := Vector2(
				maxi(maxi(rect.position.x - x, x - rect.end.x + 1), 0),
				maxi(maxi(rect.position.y - y, y - rect.end.y + 1), 0)
			)
			if out == Vector2.ZERO:
				made.inside.append(cell)
				continue
			var near: float = _near(out.length(), tiles)
			if near > 0.0:
				made.around.append(cell)
				made.nearness.append(roundi(near * 255.0))
				made.distance.append(out.length())
	return made


## How near earth [param distance] tiles from a seen place is, 0 to 1, seen [param tiles] round.
static func _near(distance: float, tiles: float) -> float:
	return clampf((tiles + 1.0 - distance) / tiles, 0.0, 1.0)


## Works out the nearness of the earth round every place again, for the reach shown now.
func _near_again() -> void:
	_near_again_in(_rooms)
	_near_again_in(_links)


func _near_again_in(places: Array[Place]) -> void:
	for place: Place in places:
		for i: int in place.around.size():
			place.nearness[i] = roundi(_near(place.distance[i], _reach_shown) * 255.0)


## Shows [param made] as [param was] showed: its share out of the black and where that heads.
func _keep(made: Place, was: Place) -> void:
	made.shown = was.shown
	made.goal = was.goal
	if made.shown != made.goal:
		_fading += 1


## Remakes the map from how much of each place is shown. The earth takes the most any place
## round it gives; a place's own tiles take only its own share, so nothing seen beside a black
## room shows into it, but for a seen ladder that runs through one.
func _compose() -> void:
	_bytes.fill(int(255.0 * _whole))
	_spread(_rooms)
	_spread(_links)
	_own(_links, false)
	_own(_rooms, false)
	_own(_links, true)
	_map.set_data(_size.x, _size.y, false, Image.FORMAT_R8, _bytes)
	texture.update(_map)
	changes += 1


## Gives the earth round each of [param places] its share, where that is the most so far.
func _spread(places: Array[Place]) -> void:
	for place: Place in places:
		if place.shown <= 0.0:
			continue
		for i: int in place.around.size():
			var near: int = int(place.nearness[i] * place.shown)
			if near > _bytes[place.around[i]]:
				_bytes[place.around[i]] = near


## Gives the tiles of each of [param places] its own share; with [param most], only where that
## is more than they have.
func _own(places: Array[Place], most: bool) -> void:
	var least: int = int(255.0 * _whole)
	for place: Place in places:
		var own: int = maxi(int(255.0 * place.shown), least)
		for cell: int in place.inside:
			if not most or own > _bytes[cell]:
				_bytes[cell] = own
