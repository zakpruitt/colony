class_name AmbienceLevel
extends Node2D
## The decoration of one built level: torches on the chambers' back walls, props that
## say what kind each chamber is, things buried in the earth, and the small motion around them
## (the area's air, embers, drips, critters, glints, and what the party's passing throws up:
## [method stir], [method tread]).
##
## Everything is placed from the level's layout and tile positions, never from a clock, so
## rebuilding a level places the same things in the same places. Motion is stepped in
## [method advance] from a random stream seeded by the level. Each chamber is dressed on its own
## floor and ceiling, so the rooms of a winding stage are, floor by floor.
##
## This node draws what stands still and is lit like the world (under the darkness, see
## [Ambience]): the torches' brackets and the props, painted again only when a torch is lit or put
## out ([method relit]), with each lit torch's light on the rock's edges ([AmbienceSheen]). What
## moves is drawn by a child of its own, so nothing still is painted for it: Motes the dust, drips
## and critters, over the props; Glow, over the darkness, the flames and the glowing props, drawn
## as a flame steps; Sparks, over that, the embers and glints. Its child Buried draws the things
## in the earth and the work on the back walls, behind it and only when the level is built, as
## they never move; Backdrop, over that, the holes in the walls ([AmbienceBackdrop]). A torch or a
## campfire that is not lit ([member AmbienceProp.lit], which [AmbienceRooms] sets) is drawn cold:
## no flame, no embers. All are shown in the band's area's colours ([AmbienceSwap]).

enum Part { MAP, PLAN, ROOM, DRESS, CACHE, WAYS, SHEEN, LISTS, MOTION }

const DIR: String = "res://assets/sprites/ambience/"
const TILE: int = LabyrinthView.TILE
## Glow is drawn over the darkness, which is drawn at [constant Ambience.DARKNESS_Z].
const GLOW_Z: int = 101

# Torches.
## One torch per this many tiles of chamber width, so one per 6 to 8 tiles, and at least one.
const TORCH_SPACING: float = 7.0
## The torch's tile is this many rows above the floor row, so its bracket ends a tile above the
## floor and its flame is just over the heads of the party.
const TORCH_ROWS_ABOVE_FLOOR: int = 2
## Where the flame's centre is in the torch's 16x16 canvas.
const FLAME_CENTRE: Vector2 = Vector2(8, 5)
const TORCH_RADIUS: float = 76.0
const TORCH_ENERGY: float = 0.8
## How much a torch's strength wavers (a fraction of it).
const TORCH_FLICKER: float = 0.12
## Flame frames a second.
const FLAME_RATE: float = 8.0

# Lights of chamber props.
const CAMPFIRE_RADIUS: float = 120.0
const CAMPFIRE_ENERGY: float = 0.9
const CAMPFIRE_FLICKER: float = 0.2
const GLEAM_RADIUS: float = 44.0
const GLEAM_ENERGY: float = 0.55
const GLEAM_FLICKER: float = 0.25
const GLOW_RADIUS: float = 40.0
const GLOW_ENERGY: float = 0.5
## Glowing props past this many on a level still glow, but cast no light, to keep the
## lights in view few.
const MAX_GLOW_LIGHTS: int = 2
## What a cache room's rolls are salted with, by its side path's place: past any chamber's index.
const CACHE_SALT: int = 16

## Rows of the open map's lamplight worked out in one part of a level being placed.
const MAP_ROWS: int = 8
## Tries at standing a decoration made in one part of a level being placed.
const DRESS_TRIES: int = 3

## Parts placed by every level through [method work], for tests.
static var worked: int = 0

## The depth this level decorates.
var depth: int
## What its rooms are dressed from: [constant AmbienceDecor.TABLE], or a copy set before
## [method build].
var table: Array[Dictionary] = AmbienceDecor.TABLE
## Torches, left to right.
var torches: Array[AmbienceProp] = []
## Chamber props: those that say what kind a room is (the campfire, webs, a chest...) and its
## decorations ([member AmbienceProp.decor]), drawn from [member table].
var props: Array[AmbienceProp] = []
## The same for the cache rooms of the level's side paths, which are no chamber of its route:
## each one's torch, and its props.
var cache_torches: Array[AmbienceProp] = []
var cache_props: Array[AmbienceProp] = []
## What stands in the tunnels of its route ([AmbienceWays]), which is in no room.
var way_props: Array[AmbienceProp] = []
## The holes in its back walls and the work on them.
var backdrop: AmbienceBackdrop
## What answers as the party passes; null until the level is built.
var stirs: AmbienceStirs
## Buried things by world tile.
var details: Dictionary[Vector2i, StringName] = {}
## Everything small that moves in it.
var motion := AmbienceMotion.new()
## The lights of this level's torches and props.
var lights: Array[AmbienceLight] = []
## How much light reaches each tile of the band (one pixel per tile, red channel): all of it in
## open space, less in the earth (see [constant AmbienceMood.EDGE_EXPOSURE]).
var exposure: Image
## How many times the buried things have been drawn (for tests).
var buried_draws: int = 0
## How many torches the level last painted with their lit bracket.
var painted_lit: int = 0
## How many times the level asked to be painted again: only when what it paints changed.
var repaints: int = 0

## What is still to place, between [method begin] and the last part; null once built.
var _placing: Placing
var _seed: int
## The band's open tiles, its first world row and how many rows it has.
var _map: AmbienceOpenMap
## The level's rooms as drawn, or null where each is drawn as its rectangle.
var _shapes: StageShapes
var _top: int
var _rows: int
var _band: int
## The light of the area whose colours the band wears.
var _tone: DeepglowTone
## The floor line, in world pixels, of the chamber being dressed.
var _floor_px: float
var _rng := RandomNumberGenerator.new()
var _glow: Node2D
var _buried: Node2D
var _time: float = 0.0
## Of the chamber being dressed: the columns kept clear for a ladder or a doorway, and those of
## them where its floor is whole (see [AmbienceClearings]).
var _shaft_columns: Dictionary[int, bool] = {}
var _incoming_columns: Dictionary[int, bool] = {}
## Every torch and every prop, the route's and the cache rooms': what is lit, moved and drawn.
var _all_torches: Array[AmbienceProp] = []
var _all_props: Array[AmbienceProp] = []
## Of those, the ones with a picture over the darkness, torches first, and the ones whose picture
## steps through frames.
var _glowing: Array[AmbienceProp] = []
var _stepping: Array[AmbienceProp] = []
## Whether each torch was lit when this node was last asked to paint.
var _torch_lit: PackedByteArray = []
var _motes_layer: Node2D
var _sparks_layer: Node2D
## Whether the last frame left a mote on each of those layers: one more draw clears the last.
var _motes_shown: bool = false
var _sparks_shown: bool = false


## Places the decoration of [param level_depth] as the [param view] draws it, at once.
func build(view: LabyrinthView, level_depth: int) -> void:
	begin(view, level_depth)
	finish()


## Starts the decoration of [param level_depth] as the [param view] draws it: nothing is placed
## until [method work] or [method finish]. Placed a part at a time, at once, or in any mix of the
## two, it is the same decoration: the parts are done in one order, on one random stream.
func begin(view: LabyrinthView, level_depth: int) -> void:
	depth = level_depth
	name = "Depth%d" % depth
	_placing = Placing.new()
	_placing.view = view
	_placing.level = view.labyrinth.level(depth)


## True once every part is placed.
func is_built() -> bool:
	return _placing == null


## Places up to [param parts] more parts; returns how many it placed.
func work(parts: int) -> int:
	var done: int = 0
	while _placing != null and done < parts:
		_place_next()
		done += 1
	worked += done
	return done


## Places everything not yet placed, at once.
func finish() -> void:
	while _placing != null:
		_place_next()


func _place_next() -> void:
	var placing: Placing = _placing
	var level: LabyrinthLevel = placing.level
	match placing.part:
		Part.MAP:
			if _map == null:
				_start(placing.view, level)
			elif _map.work(MAP_ROWS):
				placing.part = Part.PLAN
		Part.PLAN:
			placing.clearings = AmbienceClearings.new(placing.view, depth)
			placing.dresser = AmbienceDresser.new(table)
			placing.part = Part.ROOM
		Part.ROOM:
			if placing.room >= level.chambers.size():
				placing.room = 0
				placing.part = Part.CACHE
			else:
				_place_lamps(placing, level.chambers[placing.room])
				placing.part = Part.DRESS
		Part.DRESS:
			var chamber: LabyrinthChamber = level.chambers[placing.room]
			if placing.dresser.carry_on(DRESS_TRIES):
				_place_drips(chamber)
				_place_span(chamber)
				placing.room += 1
				placing.part = Part.ROOM
		Part.CACHE:
			if placing.room >= level.side_paths.size():
				placing.part = Part.WAYS
			else:
				_place_cache(placing, placing.room)
				placing.room += 1
		Part.WAYS:
			way_props = AmbienceWays.things(placing.view, level, _band, _seed)
			for tunnel: Rect2i in level.tunnels:
				backdrop.work(tunnel)
			placing.room = 0
			placing.part = Part.SHEEN
		Part.SHEEN:
			if placing.room >= torches.size() + cache_torches.size():
				placing.part = Part.LISTS
			else:
				var own: int = placing.room - torches.size()
				var torch: AmbienceProp = torches[placing.room] if own < 0 else cache_torches[own]
				AmbienceSheen.give(torch, _map, _band)
				placing.room += 1
		Part.LISTS:
			_list_placed()
			_place_details()
			placing.part = Part.MOTION
		Part.MOTION:
			_start_motion()
			_add_layers()
			_placing = null


func _start(view: LabyrinthView, level: LabyrinthLevel) -> void:
	_seed = level_seed(level)
	_rng.seed = _seed
	_band = view.band_of(depth)
	_tone = Deepglow.of_area(AmbienceSwap.area_of(_band))
	_map = AmbienceOpenMap.new(view, depth, false)
	_shapes = view.shapes(depth)
	exposure = _map.exposure
	backdrop = AmbienceBackdrop.new(_band, _seed, _map)
	backdrop.kept = AmbienceWays.kept(view, level)
	add_child(backdrop)  # at once: a level dropped half placed frees it
	_top = _map.top()
	_rows = _map.rows()
	motion.begin(_rng, _map, _shapes, _band)


## The first half of a chamber: its room as its props see it, its torches and what its kind holds.
func _place_lamps(placing: Placing, chamber: LabyrinthChamber) -> void:
	var clearings: AmbienceClearings = placing.clearings
	_floor_px = (chamber.floor_row() + 1) * TILE
	_shaft_columns = clearings.columns(chamber.index)
	_incoming_columns = clearings.closed_columns(chamber.index)
	placing.dressed = _room(chamber, clearings.standing(chamber))
	_place_torches(chamber)
	AmbienceRoomProps.place(placing.dressed)
	backdrop.dress(placing.dressed)
	placing.dresser.begin(placing.dressed, chamber.index * 101, false)


## A cache room: one torch, and a room's decoration, more sparsely, kept in the caches' lists.
func _place_cache(placing: Placing, place: int) -> void:
	var clearings: AmbienceClearings = placing.clearings
	var route_torches: Array[AmbienceProp] = torches
	var route_props: Array[AmbienceProp] = props
	torches = cache_torches
	props = cache_props
	var room: LabyrinthChamber = placing.level.side_paths[place].room
	_floor_px = (room.floor_row() + 1) * TILE
	_shaft_columns = clearings.cache_columns(place)
	_incoming_columns = clearings.cache_closed_columns(place)
	var dressed: AmbienceRoom = _room(room, clearings.cache_standing(place))
	_place_torches(room, 1)
	backdrop.dress(dressed)
	placing.dresser.dress(dressed, (CACHE_SALT + place) * 101, true)
	torches = route_torches
	props = route_props


func _list_placed() -> void:
	_all_torches = torches + cache_torches
	_all_props = props + cache_props + way_props
	stirs = AmbienceStirs.new(_all_props, AmbienceSwap.area_of(_band))
	for prop: AmbienceProp in _all_torches + _all_props:
		if not prop.frames.is_empty():
			_glowing.append(prop)
		if prop.frames.size() > 1 and prop.frame_rate > 0.0:
			_stepping.append(prop)
	for torch: AmbienceProp in _all_torches:
		_torch_lit.append(1 if torch.lit else 0)


func _start_motion() -> void:
	for torch: AmbienceProp in _all_torches:
		lights.append(torch.light)
	for prop: AmbienceProp in _all_props:
		if prop.light != null:
			lights.append(prop.light)
	motion.start(torches)


func _add_layers() -> void:
	_buried = Node2D.new()
	_buried.name = "Buried"
	_buried.show_behind_parent = true
	_buried.draw.connect(_draw_buried)
	add_child(_buried)
	move_child(_buried, 0)
	_motes_layer = Node2D.new()
	_motes_layer.name = "Motes"
	_motes_layer.draw.connect(_draw_motes)
	add_child(_motes_layer)
	_glow = Node2D.new()
	_glow.name = "Glow"
	_glow.z_index = GLOW_Z
	_glow.z_as_relative = false
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_sparks_layer = Node2D.new()
	_sparks_layer.name = "Sparks"
	_sparks_layer.z_index = GLOW_Z
	_sparks_layer.z_as_relative = false
	_sparks_layer.draw.connect(_draw_sparks)
	add_child(_sparks_layer)
	var swap: ShaderMaterial = AmbienceSwap.material(AmbienceSwap.area_of(_band))
	for drawn: CanvasItem in [self, _buried, _motes_layer, _glow, _sparks_layer]:
		drawn.material = swap


## Steps the flames, flicker and motion by [param delta] seconds, and has each layer that moved
## drawn again: the flames when one on show steps a frame, the motes and the sparks while there
## are any.
func advance(delta: float) -> void:
	_time += delta
	var flamed: bool = false
	for prop: AmbienceProp in _stepping:
		var frame: int = prop.frame
		prop.advance(_time)
		if prop.frame != frame and (prop.lit or not prop.flame):
			flamed = true
	for light: AmbienceLight in lights:
		light.advance(_time)
	motion.step(delta)
	if flamed:
		_glow.queue_redraw()
	var drifting: bool = motion.motes.size() > motion.sparks.size()
	if drifting or _motes_shown:
		_motes_shown = drifting
		_motes_layer.queue_redraw()
	var sparking: bool = not motion.sparks.is_empty()
	if sparking or _sparks_shown:
		_sparks_shown = sparking
		_sparks_layer.queue_redraw()


## A lamp of the level was lit or put out ([member AmbienceProp.lit]): its flame comes or goes,
## and this node is painted again if a torch now shows its other bracket.
func relit() -> void:
	_glow.queue_redraw()
	var changed: bool = false
	for i: int in _all_torches.size():
		var lit: int = 1 if _all_torches[i].lit else 0
		if lit != _torch_lit[i]:
			_torch_lit[i] = lit
			changed = true
			if lit == 1 and _all_torches[i].light.swell != 1.0:  # catching, not lit at once
				motion.throw_embers(_all_torches[i])
	if changed:
		repaints += 1
		queue_redraw()


## The party's middle is at [param at] (world pixels): what it has just come by answers
## ([AmbienceStirs]), and a beetle it comes near runs from it to the end of its floor.
func stir(at: Vector2) -> void:
	var lit: int = stirs.candles.size()
	for prop: AmbienceProp in stirs.pass_by(at):
		for fleck: AmbienceMote in stirs.flecks(prop, _floor_under(prop), _rng):
			motion.add(fleck)
	if stirs.candles.size() != lit:
		_glow.queue_redraw()
	motion.scare_from(at)


## A foot comes down at [param at] (world pixels, on a floor), going [param heading] (1 right, -1
## left): flecks of the area's ground go up behind it.
func tread(at: Vector2, heading: int) -> void:
	for fleck: AmbienceMote in AmbienceAir.trodden(_band, at, heading, _rng):
		motion.add(fleck)


## The floor line what [param prop] gives up falls to, in world pixels: its own foot, or the
## first earth under it.
func _floor_under(prop: AmbienceProp) -> float:
	if prop.anchor == AmbienceProp.Anchor.FLOOR:
		return prop.rect.end.y
	var tile := Vector2i((prop.rect.get_center() / TILE).floor())
	while _map.is_open(tile):
		tile.y += 1
	return tile.y * TILE


## A seed for a level, from its layout: the same labyrinth seed and depth always give the same.
static func level_seed(level: LabyrinthLevel) -> int:
	var h: int = mix(level.depth, level.floor_y)
	for chamber: LabyrinthChamber in level.chambers:
		h = mix(h, chamber.rect.position.x * 4099 + chamber.rect.size.x * 31 + chamber.rect.size.y)
		h = mix(h, chamber.kind)
	return mix(h, level.shaft_down.position.x)


## A well-mixed, non-negative hash of two numbers.
static func mix(a: int, b: int) -> int:
	var h: int = a * 0x2545F491 + b * 0x9E3779B1 + 0x632BE5AB
	h = (h ^ (h >> 15)) * 0x2C1B3C6D
	h = (h ^ (h >> 12)) * 0x297A2D39
	return (h ^ (h >> 15)) & 0x7FFFFFFF


static func _sheet(sheet_name: String) -> PixelSheet:
	return PixelSheet.load_sheet(DIR + sheet_name + ".png")


static func _part(sheet_name: String, part_name: String) -> AtlasTexture:
	return _sheet(sheet_name).part(StringName(part_name))


## Whether [param x] or a column next to it is in [param columns].
static func _near(columns: Dictionary[int, bool], x: int) -> bool:
	return columns.has(x - 1) or columns.has(x) or columns.has(x + 1)


## [param chamber] as its props see it, before its torches are placed: the room being dressed,
## with [param kept] (what stands in it already) and the lists its props join.
func _room(chamber: LabyrinthChamber, kept: Array[Rect2]) -> AmbienceRoom:
	var room := AmbienceRoom.new(chamber, _band, _seed, _shapes, _map)
	room.clear = _shaft_columns
	room.closed = _incoming_columns
	room.kept = kept
	room.torches = torches
	room.props = props
	room.first_torch = torches.size()
	room.first_prop = props.size()
	room.emitters = motion.emitters
	room.gleams = motion.gleams
	return room


## A number from this level's seed, [param salt] and a position: the same every build.
func _roll(salt: int, a: int, b: int = 0) -> int:
	return mix(mix(mix(_seed, salt), a), b)


# -------------------------------------------------------------------- torches


## The torches of [param chamber]: one per TORCH_SPACING tiles, or [param most] if that is fewer
## (0: no limit).
func _place_torches(chamber: LabyrinthChamber, most: int = 0) -> void:
	var rect: Rect2i = chamber.rect
	var count: int = maxi(1, roundi(rect.size.x / TORCH_SPACING))
	if most > 0:
		count = mini(count, most)
	var row: int = rect.end.y - 1 - TORCH_ROWS_ABOVE_FLOOR
	var used: Dictionary[int, bool] = {}
	for i: int in count:
		var column: int = rect.position.x + floori((i + 0.5) * rect.size.x / count)
		column = _clear_of_ladder(column, rect, used)
		if column < 0:
			continue
		used[column] = true
		var torch: AmbienceProp = torch_at(
			Vector2i(column, row), chamber.index, _band, _roll(2, column)
		)
		torch.phase = (_roll(1, column) % 1000) / 1000.0
		torches.append(torch)
		motion.emitters.append(torch)
		var room := Rect2(rect.position * TILE, rect.size * TILE).grow(-3)
		var home: Rect2 = room.intersection(
			Rect2(torch.light.position - AmbienceMotion.DUST_RANGE, AmbienceMotion.DUST_RANGE * 2)
		)
		home = AmbienceAir.home_of(_band, _under_ceiling(chamber, home), _floor_px)
		motion.add_home(home, _floor_px)


## A lit torch in world tile [param tile] of chamber [param chamber], as an area of look
## [param band] burns them, its flicker seeded by [param seed_from].
static func torch_at(tile: Vector2i, chamber: int, band: int, seed_from: int) -> AmbienceProp:
	var torch := AmbienceProp.new(
		&"torch", chamber, Rect2(tile * TILE, Vector2(TILE, TILE)), AmbienceProp.Anchor.WALL
	)
	torch.texture = _part("torch", "bracket")
	torch.unlit = _part("torch", "unlit")
	torch.flame = true
	for frame: int in 4:
		# The deep stratum's torches have frames of their own, in Ember Deep's light.
		var flame: String = "teal_%d" if band == 3 else "flame_%d"
		torch.frames.append(_part("torch", flame % frame))
	torch.frame_rate = FLAME_RATE
	torch.light = AmbienceLight.new(
		&"torch",
		torch.rect.position + FLAME_CENTRE,
		TORCH_RADIUS,
		TORCH_ENERGY,
		AmbienceMood.band_tint(band),
		TORCH_FLICKER,
		seed_from
	)
	return torch


## [param column] or the nearest column inside the chamber's walls that is not on or next to a
## ladder and not already taken; -1 if there is none.
func _clear_of_ladder(column: int, rect: Rect2i, used: Dictionary[int, bool]) -> int:
	for offset: int in rect.size.x:
		for candidate: int in [column + offset, column - offset]:
			if candidate < rect.position.x + 1 or candidate > rect.end.x - 2:
				continue
			if used.has(candidate):
				continue
			if _near(_shaft_columns, candidate):
				continue
			return candidate
	return -1


# ------------------------------------------------------------- buried things


func _place_details() -> void:
	details = AmbienceBuried.place(_map, _band, depth, _seed)
	for tile: Vector2i in details:
		if AmbienceBuried.ORES.has(details[tile]):
			motion.ores.append(tile)


## How much light reaches a world tile of this band: 1 in open space, less in the earth.
func exposure_at(tile: Vector2i) -> float:
	return _map.exposure_at(tile)


## The ceiling line, in world pixels, over [param column] of [param chamber] as it is drawn.
func _ceiling_px(chamber: LabyrinthChamber, column: int) -> float:
	if _shapes == null:
		return chamber.rect.position.y * TILE
	return _shapes.shape_of(chamber).ceiling_row(column) * TILE


## [param home], a dust home in [param chamber], kept under the lowest ceiling over its columns.
func _under_ceiling(chamber: LabyrinthChamber, home: Rect2) -> Rect2:
	var lowest: float = home.position.y
	for column: int in range(floori(home.position.x / TILE), ceili(home.end.x / TILE)):
		lowest = maxf(lowest, _ceiling_px(chamber, column) + AmbienceMotion.DUST_CLEAR)
	return home.grow_side(SIDE_TOP, home.position.y - lowest)


## Where the drip of [param chamber] falls from: its stalactite's tip, or else a spot of its ceiling
## clear of the ladders.
func _place_drips(chamber: LabyrinthChamber) -> void:
	var rect: Rect2i = chamber.rect
	var from: Vector2 = Vector2.INF
	for prop: AmbienceProp in props:
		if prop.chamber == chamber.index and prop.name == &"stalactite":
			# The stalactite's tip: under its lowest pixel, in the middle of its 8-pixel canvas.
			from = Vector2(prop.drawn_at.x + 3, prop.rect.end.y)
	if from == Vector2.INF:
		for attempt: int in 6:
			var x: int = (
				rect.position.x + 1 + _roll(30 + attempt, chamber.index) % (rect.size.x - 2)
			)
			if not _near(_shaft_columns, x):
				var inside: int = 3 + _roll(36, x) % 10
				from = Vector2(x * TILE + inside, _ceiling_px(chamber, x))
				break
	if from == Vector2.INF:
		return
	motion.add_drip(from, _floor_px)


## The stretch of [param chamber]'s floor a beetle can cross, if it is long enough.
func _place_span(chamber: LabyrinthChamber) -> void:
	var rect: Rect2i = chamber.rect
	var from: float = rect.position.x * TILE + 6
	var to: float = rect.end.x * TILE - 6
	for x: int in _shaft_columns:
		if x >= rect.position.x and x < rect.end.x and not _incoming_columns.has(x):
			# The shaft down opens in this floor: keep to the wider side of the hole.
			var hole_from: float = (x - 0.25) * TILE
			var hole_to: float = (x + 1.25) * TILE
			if hole_from - from > to - hole_to:
				to = minf(to, hole_from)
			else:
				from = maxf(from, hole_to)
	if to - from > TILE * 3:
		motion.add_span(from, to, _floor_px)


# -------------------------------------------------------------------- drawing


func _draw_buried() -> void:
	buried_draws += 1
	var buried: PixelSheet = _sheet("buried")
	for tile: Vector2i in details:
		_buried.draw_texture(buried.part(details[tile]), Vector2(tile * TILE))
	backdrop.draw_wall(_buried)


func _draw() -> void:
	painted_lit = 0
	for prop: AmbienceProp in _all_torches:
		if prop.shine() != null:
			draw_texture(prop.shine(), prop.sheen_at)
	for prop: AmbienceProp in _all_torches:
		painted_lit += 1 if prop.lit else 0
		_draw_prop(self, prop, prop.base())
	for prop: AmbienceProp in _all_props:
		if prop.texture != null:
			_draw_prop(self, prop, prop.texture)


func _draw_motes() -> void:
	AmbienceMoteDraw.lit(_motes_layer, motion.motes, _time, _tone)


func _draw_glow() -> void:
	for prop: AmbienceProp in _glowing:
		var texture: Texture2D = prop.glowing()
		if texture != null:
			_draw_prop(_glow, prop, texture)
	AmbienceMoteDraw.candles(_glow, stirs.candles, _time, _tone)


func _draw_sparks() -> void:
	AmbienceMoteDraw.glow(_sparks_layer, motion.sparks)


static func _draw_prop(canvas: CanvasItem, prop: AmbienceProp, texture: Texture2D) -> void:
	AmbienceMoteDraw.prop(canvas, prop, texture)


## What a level being placed keeps between its parts.
class Placing:
	extends RefCounted
	var view: LabyrinthView
	var level: LabyrinthLevel
	var clearings: AmbienceClearings
	var dresser: AmbienceDresser
	var part: Part = Part.MAP
	## The chamber, then the cache room, the next part places.
	var room: int = 0
	## The chamber whose lamps are placed and whose decoration is not.
	var dressed: AmbienceRoom
