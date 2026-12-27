class_name Ambience
extends Node2D
## Ambient life over the labyrinth view: darkness with stepped pools of torchlight,
## a light that follows the party, things buried in the earth, props that say what kind each
## chamber is, and small motion everywhere (flames, dust, embers, drips, critters, glints).
## Told where a party is ([method follow_party]), it keeps every room dark until the party has
## stepped into it ([AmbienceRooms]), and everything it has not seen black ([AmbienceSeen]).
## It changes no rules and decides nothing.
##
## Put it in the tree after the [LabyrinthView] and before the characters, at the view's
## position, then call [method setup]. Props draw over the tiles and under the characters; the
## darkness ([AmbienceDarkness], z [constant DARKNESS_Z]) draws over both, so the party and the
## monsters dim with the world; flames and glints draw over the darkness, so they shine.
##
## Each level the view builds gets an [AmbienceLevel], placed only from the labyrinth and tile
## positions, and freed with the level. The stage the view has made ahead
## ([method LabyrinthView.made_ahead]) gets its own a part each [method advance], kept out of the
## tree, so it is not drawn, lit or moved, until the view shows that stage.

## Where the darkness is drawn: over everything at z 0, under each level's glow.
const DARKNESS_Z: int = 100
## The party's light, white so the heroes keep their true colours. Within its core (the
## formation of four, 17 pixels apart, and a tile either side of it, measured from its middle)
## it lifts any stratum's darkness all the way to unlit; past it, rings fade out to its radius.
const PARTY_CORE: float = 58.0
const PARTY_RADIUS: float = 100.0
const PARTY_ENERGY: float = 0.9
## Seconds the party's light takes to widen to a new reach.
const WIDEN_SECONDS: float = 0.5
## The camp's fire is tinted toward ember by this share, as the start room's campfire is, and
## seeds its flicker with this.
const CAMP_EMBER: float = 0.3
const CAMP_LIGHT_SEED: int = 7177
## Parts of the decoration of the stage made ahead that one [method advance] places, and then
## places of it that [member seen] lists.
const AHEAD_PARTS: int = 1
const AHEAD_PLACES: int = 3

## Where the party's light is, in world pixels. Whoever owns the party sets it every frame.
var party_light_position: Vector2
## How many times the camp fire's colour has been worked out (for tests).
var camp_colours_made: int = 0

## Which rooms of the stage shown are lit, and the torches catching in one just entered.
var rooms := AmbienceRooms.new()
## What of the stage shown is out of the black: the lit rooms, the ways that touch them and the
## earth round those. Off (nothing black) until a party is followed on a winding stage.
var seen := AmbienceSeen.new()
## The Beacon's stage as the view reads it: how far the light reaches.
var beacon := BeaconLight.new()
## What the Elder Tree sends drifting past the party, drawn under the darkness.
var drift := TreeDrift.new()
## The Beacon's stage the light was last set for, -1 before the first; and the share of its reach
## the party's light has now, moving to [method BeaconLight.torch_scale].
var _beacon_at: int = -1
var _torch: float = 1.0
var _seen_at: int = -1
## The lit lights, listed again only when [member AmbienceRooms.changes] has moved on.
var _lights: Array[AmbienceLight] = []
var _lights_at: int = -1
## [member AmbienceRooms.changes] when the levels were last told their lamps had changed.
var _relit_at: int = -1
## The view's built depths the levels were last matched with.
var _matched: Array[int] = []
## The light of the party's camp fire, made at the first camp, and whether it burns now.
var _camp_light: AmbienceLight
var _camp_lit: bool = false
## The band whose tint the camp fire's colour was worked out for.
var _camp_band: int = -1
## Seconds since the ambience began: the camp fire flickers by it.
var _time: float = 0.0

var _view: LabyrinthView
var _levels: Dictionary[int, AmbienceLevel] = {}
## The decoration of the stage the view has made ahead, out of the tree, and the labyrinth and
## area it is of; null while there is none.
var _ahead: AmbienceLevel
var _ahead_maze: Labyrinth
var _ahead_area: StringName = &""
## True once the decoration ahead is placed and its stage's places are listed.
var _ahead_whole: bool = false
var _darkness: AmbienceDarkness
var _party_light: AmbienceLight
## The built levels' exposure maps in one texture for the darkness; remade when levels change.
var _exposure := ImageTexture.new()
var _exposure_stale: bool = true
## The look the darkness was last given: its band and stage, or (-1, 0) for none, and
## (-2, 0) before the first.
var _zone: Vector2i = Vector2i(-2, 0)


func _process(delta: float) -> void:
	if _view != null:
		advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ahead):
		_ahead.free()  # never in the tree, so freed by nothing else


## Call once, before the first advance. Ambience adds itself what it needs around the view.
func setup(view: LabyrinthView) -> void:
	_view = view
	position = view.position
	drift.z_index = DARKNESS_Z - 1
	drift.z_as_relative = false
	add_child(drift)
	_darkness = AmbienceDarkness.new()
	_darkness.z_index = DARKNESS_Z
	_darkness.z_as_relative = false
	add_child(_darkness)
	_party_light = AmbienceLight.new(
		&"party", party_light_position, PARTY_RADIUS, PARTY_ENERGY, Deepglow.colour(&"white")
	)
	_party_light.core = PARTY_CORE
	view.level_built.connect(_on_level_built)
	view.level_freed.connect(_on_level_freed)
	for depth: int in view.built_depths():
		_on_level_built(depth)


## Follows the labyrinth view's built levels and advances animation. Called every frame;
## tests call it.
func advance(delta: float) -> void:
	_sync_levels()
	_place_ahead()
	var look: ZoneLook = _view.zone_look()
	var key: Vector2i = Vector2i(look.band, look.stage) if look != null else Vector2i(-1, 0)
	if key != _zone:
		_zone = key
		_darkness.set_zone(look)
	_party_light.position = party_light_position
	_follow_beacon()
	if _torch != beacon.torch_scale():
		var rate: float = (BeaconLight.TORCH_REACH - 1.0) / WIDEN_SECONDS
		_set_torch(move_toward(_torch, beacon.torch_scale(), delta * rate))
	_time += delta
	drift.advance(delta, party_light_position)
	if _camp_lit:
		_camp_light.advance(_time)
	rooms.advance(delta)
	if _relit_at != rooms.changes:
		_relit_at = rooms.changes
		for depth: int in _levels:
			_levels[depth].relit()
	seen.advance(delta)
	if _seen_at != seen.changes:
		_seen_at = seen.changes
		_darkness.set_seen(seen.texture if seen.is_on() else null, seen.origin)
	for depth: int in _levels:
		_levels[depth].stir(party_light_position)
		_levels[depth].advance(delta)
	if _exposure_stale:
		_update_exposure()
	var shown: Rect2 = _visible_rect()
	_darkness.show_lights(shown, lights())
	for depth: int in _levels:
		_levels[depth].backdrop.look_from(shown.get_center())


## Tells the rooms where [param run]'s party is on [param stage], the stage shown, once a frame,
## at simulation tick [param tick]:
## a room it steps into lights; with [param arrived] only the room it stands in is lit, at once;
## with [param quiet] (a picture catching up) that room is lit at once and the rest kept. See
## [method AmbienceRooms.follow]. What the party has not seen of a winding stage shown as its
## own place is black from then on ([AmbienceSeen]).
func follow_party(run: Expedition, stage: int, arrived: bool, quiet: bool, tick: int) -> void:
	_follow_beacon()
	rooms.follow(run, stage, arrived, quiet, tick)
	var hides_it: bool = (
		_view != null and _view.zoned and run.labyrinth.shape == Labyrinth.Shape.WINDING
	)
	if hides_it:
		seen.follow(run.labyrinth.level(stage), _view.shapes(stage), rooms, rooms.at_once)
	else:
		seen.follow(null, null, rooms, rooms.at_once)


## Lights the labyrinth as the Beacon's stage asks, when that has changed: at once the first time,
## and after that over the fades.
func _follow_beacon() -> void:
	if beacon.stage == _beacon_at:
		return
	var first: bool = _beacon_at < 0
	_beacon_at = beacon.stage
	rooms.light_all(beacon.lights_all())
	seen.set_reach(beacon.seen_reach(), first)
	seen.see_all(beacon.lights_all(), first)
	if first:
		_set_torch(beacon.torch_scale())


## Sets the party's light to [param share] of its reach with no Beacon, core and rings.
func _set_torch(share: float) -> void:
	_torch = share
	_party_light.base_radius = PARTY_RADIUS * share
	_party_light.radius = _party_light.base_radius
	_party_light.core = PARTY_CORE * share


## A hero's foot comes down at [param at] (world pixels) on stage [param stage], going
## [param heading] (1 right, -1 left): see [method AmbienceLevel.tread].
func tread(stage: int, at: Vector2, heading: int) -> void:
	if _levels.has(stage):
		_levels[stage].tread(at, heading)


## Lights the camp's fire at [param at] (world pixels), or puts it out with [param lit] false.
## Called every frame of a rest: the fire's colour is worked out only as it is lit or when the
## area's band changes.
func set_camp_light(at: Vector2, lit: bool) -> void:
	if not lit:
		if _camp_lit:
			_camp_lit = false
			_lights_at = -1
		return
	if _camp_light == null:
		_camp_light = AmbienceLight.new(
			&"campfire",
			at,
			AmbienceLevel.CAMPFIRE_RADIUS,
			AmbienceLevel.CAMPFIRE_ENERGY,
			Color.WHITE,
			AmbienceLevel.CAMPFIRE_FLICKER,
			CAMP_LIGHT_SEED
		)
	var look: ZoneLook = _view.zone_look() if _view != null else null
	var band: int = look.band if look != null else 0
	if not _camp_lit or band != _camp_band:
		_camp_band = band
		camp_colours_made += 1
		_camp_light.color = AmbienceMood.band_tint(band).lerp(Deepglow.colour(&"ember"), CAMP_EMBER)
	_camp_light.position = at
	_camp_light.advance(_time)
	if not _camp_lit:
		_camp_lit = true
		_lights_at = -1


## How many lights there are, for tests and the budget of lights.
func light_count() -> int:
	return lights().size()


## How many motes there are, for tests and the budget of motes.
func particle_count() -> int:
	var count: int = 0
	for depth: int in _levels:
		count += _levels[depth].motion.motes.size()
	return count


## The decoration placed in a chamber, as prop names, for tests.
func props_in(depth: int, chamber_index: int) -> PackedStringArray:
	var names: PackedStringArray = []
	if _levels.has(depth):
		for prop: AmbienceProp in _levels[depth].props:
			if prop.chamber == chamber_index:
				names.append(prop.name)
	return names


## The decoration of a built level, or null. For tests.
func level(depth: int) -> AmbienceLevel:
	if _levels.has(depth):
		return _levels[depth]
	return null


## The stage whose decoration is placed, whole, ahead of the view showing it, or 0 while there
## is none.
func made_ahead() -> int:
	return _ahead.depth if _ahead != null and _ahead_whole else 0


## Depths decorated now, ascending. For tests.
func built_depths() -> Array[int]:
	var depths: Array[int] = []
	for depth: int in _levels:
		depths.append(depth)
	depths.sort()
	return depths


## Every light that is lit now: the party's, its camp fire's while it burns, then each level's in
## its lit rooms. The ambience's own list, the same one every time: read it, never change it.
func lights() -> Array[AmbienceLight]:
	if _lights_at != rooms.changes:
		_lights_at = rooms.changes
		_lights.clear()
		if _party_light != null:
			_lights.append(_party_light)
		if _camp_lit:
			_lights.append(_camp_light)
		for depth: int in _levels:
			rooms.lit_lights(depth, _lights)
	return _lights


## The light at a world pixel, as the darkness and the black over the unseen draw it (1 in each
## channel is unlit, 0 in each is black).
func light_at(world_pixels: Vector2) -> Color:
	var look: ZoneLook = _view.zone_look() if _view != null else null
	var light: Color = AmbienceMood.light_at(
		world_pixels, lights(), _exposure_at(world_pixels), look
	)
	var kept: float = _unveiled(world_pixels)
	return Color(light.r * kept, light.g * kept, light.b * kept)


## True where the world is drawn black at a world pixel: a place the party has not seen, out of
## its own light. What shows only in the black (eyes) and what must not (a tip) ask this.
func hides(world_pixels: Vector2) -> bool:
	return _unveiled(world_pixels) <= 0.0


## How much of the world shows through the black at a world pixel, 0 to 1
## ([method AmbienceMood.unveiled]).
func _unveiled(world_pixels: Vector2) -> float:
	if not seen.is_on():
		return 1.0
	var point := Vector2(floorf(world_pixels.x) + 0.5, floorf(world_pixels.y) + 0.5)
	var party: float = 0.0
	if _party_light != null:
		party = AmbienceMood.falloff(
			point.distance_to(_party_light.position), _party_light.radius, _party_light.core
		)
	return AmbienceMood.unveiled(seen.nearness_at(world_pixels), party)


## How bright the world is drawn at a world pixel, 0 (black) to 1 (unlit).
func brightness_at(world_pixels: Vector2) -> float:
	return AmbienceMood.brightness(light_at(world_pixels))


func _on_level_built(depth: int) -> void:
	if _levels.has(depth):
		return
	var decoration: AmbienceLevel = _ahead
	if _is_ahead(depth):
		_ahead = null
		decoration.finish()
	else:
		decoration = AmbienceLevel.new()
		decoration.build(_view, depth)
	add_child(decoration)
	_levels[depth] = decoration
	rooms.dress(decoration, _view.labyrinth.level(depth))
	_exposure_stale = true


func _on_level_freed(depth: int) -> void:
	if _levels.has(depth):
		rooms.strip(depth)
		_levels[depth].free()
		_levels.erase(depth)
		_exposure_stale = true


## Places a part of the decoration of the stage the view has made ahead, and frees one placed
## for a stage that is no longer the one ahead.
func _place_ahead() -> void:
	if _view.resting:
		return
	var depth: int = _view.made_ahead()
	if _ahead != null and not _is_ahead(depth):
		_ahead.free()
		_ahead = null
		seen.survey_ahead(null, null, 0)
	if depth == 0 or (_ahead != null and _ahead_whole):
		return
	if _ahead == null:
		_ahead = AmbienceLevel.new()
		_ahead.begin(_view, depth)
		_ahead_maze = _view.labyrinth
		_ahead_area = _view.area
		_ahead_whole = false
	if not _ahead.is_built():
		_ahead.work(AHEAD_PARTS)
	elif _view.labyrinth.shape != Labyrinth.Shape.WINDING:
		_ahead_whole = true  # nothing of a flat stage is black, so no place is listed
	else:
		var stage: LabyrinthLevel = _view.labyrinth.level(depth)
		_ahead_whole = seen.survey_ahead(stage, _view.shapes(depth), AHEAD_PLACES)


## True if the decoration placed ahead is of stage [param depth] of the labyrinth and area the
## view shows now.
func _is_ahead(depth: int) -> bool:
	if _ahead == null or _ahead.depth != depth:
		return false
	return _ahead_maze == _view.labyrinth and _ahead_area == _view.area


## The share of lamplight that reaches a world pixel: its tile's, as the shaders read it.
func _exposure_at(world_pixels: Vector2) -> float:
	return _tile_exposure(Vector2i((world_pixels / LabyrinthView.TILE).floor()))


func _tile_exposure(tile: Vector2i) -> float:
	var decorated: AmbienceLevel = level(maxi(1, floori(float(tile.y) / _rows()) + 1))
	if decorated == null:
		return AmbienceMood.EARTH_EXPOSURE
	return decorated.exposure_at(tile)


func _update_exposure() -> void:
	_exposure_stale = false
	var depths: Array[int] = built_depths()
	if depths.is_empty():
		return
	var first: int = depths[0]
	var rows: int = (depths[-1] - first + 1) * _rows()
	var map: Image = Image.create_empty(Labyrinth.LEVEL_WIDTH, rows, false, Image.FORMAT_R8)
	map.fill(Color(AmbienceMood.EARTH_EXPOSURE, 0.0, 0.0))
	for depth: int in depths:
		var band: Image = _levels[depth].exposure
		map.blit_rect(
			band, Rect2i(Vector2i.ZERO, band.get_size()), Vector2i(0, (depth - first) * _rows())
		)
	_exposure.set_image(map)
	_darkness.set_exposure(_exposure, (first - 1) * _rows())


## Rows of world each of the view's stages takes.
func _rows() -> int:
	return _view.labyrinth.band_height()


## Catches up with the view if a level was built or freed while not listening.
func _sync_levels() -> void:
	var built: Array[int] = _view.built_depths()
	if built == _matched and built.size() == _levels.size():
		return
	_matched = built
	for depth: int in _levels.keys():
		if not built.has(depth):
			_on_level_freed(depth)
	for depth: int in built:
		_on_level_built(depth)


## The world pixels the camera shows.
func _visible_rect() -> Rect2:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return Rect2()
	var screen := Rect2(Vector2.ZERO, viewport.get_visible_rect().size)
	return get_global_transform_with_canvas().affine_inverse() * screen
