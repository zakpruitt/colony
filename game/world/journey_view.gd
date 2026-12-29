class_name JourneyView
extends Node2D
## The party on its way to another area: a passage between the two, which it walks along out of the
## light of the area it leaves and into the light of the one it comes to. It only shows a journey;
## how long one takes and what it does are the simulation's.
##
## The passage is a strip of rock over the labyrinth's first row, far from any stage, as wide as
## the camera's band and repeating every [constant JourneyPassage.PERIOD] columns, so a party that
## has walked one stretch is put back by it with the same picture round it and can walk for ever.
## The heroes shown are the world's own sprites: while the passage shows, [World] puts each at
## [method place_of] and the camera rides with them.
##
## It is made a few parts a frame ([constant PARTS]) while the screen dims, shown once the screen
## is dark and it is whole, and freed on arrival. One [JourneyPassage] is drawn for the area left
## and, over it, one for the area ahead, which takes its place as a front passes along the view in
## the middle of the way ([member _sweep]). Turned to another area, the party walks on: a change
## under way is finished, and the new area is then the one ahead. While the world catches up there
## is no passage: nothing is made, and the stage shows, in the dark.

## The passage's first world row and how many it has, and the row the party's feet are in.
const TOP_ROW: int = -64
const ROWS: int = 28
const FLOOR_ROW: int = -48
const FLOOR_PX: float = (FLOOR_ROW + 1) * World.TILE
## The rows from floor to ceiling, least and most, and the columns the ceiling keeps one height.
const HEIGHT: Vector2i = Vector2i(5, 7)
const RUN: Vector2i = Vector2i(3, 7)
const CEILING_SEED: int = 300
## Parts of the passage made in one frame.
const PARTS: int = 4
## The column of pixels the leader sets out from, seen from the side it walks away from.
const START: float = 480.0
const STRETCH: float = JourneyPassage.PERIOD * World.TILE
## The shares of a journey between which one area gives way to the other.
const TURN_FROM: float = 0.36
const TURN_TO: float = 0.64
## How far ahead of the leader the front starts and how far behind it ends, in pixels: past the
## view's edges, and past the reach of a lamp beyond them.
const REACH: float = 460.0
## How many times its own pace a change goes at most when the clock is ahead of it, and the share of
## the change it may be behind by before it hurries (as much again, and it goes its fastest).
const LATE: float = 3.0
const LATE_FROM: float = 0.05

## Parts made by every journey, for tests.
static var built: int = 0

## How far the party has walked since the passage was shown, in pixels.
var walked: float = 0.0

var _world: World
var _map: AmbienceOpenMap
var _leaving: JourneyPassage
## The area ahead, or null while the party is wholly in the light of the one it goes to.
var _arriving: JourneyPassage
var _darkness: AmbienceDarkness
var _shown: bool = false
## The way the party walks: 1 right, -1 left.
var _facing: int = 1
## How far the area ahead has taken the place of the one left, 0 to 1.
var _sweep: float = 0.0
var _party_light: AmbienceLight
var _lights: Array[AmbienceLight] = []
var _time: float = 0.0


## Call once, before the first [method follow].
func setup(world: World) -> void:
	_world = world


## True while the passage is what the world shows.
func is_shown() -> bool:
	return _shown


## How far the area ahead has taken the place of the one left, 0 to 1; 0 again once it has, as it
## is then the one the party walks in.
func swept() -> float:
	return _sweep


## Follows the simulation's journey, once a frame, after [member World.crossing]: makes the
## passage, shows it once the screen is dark, walks [param delta] real seconds along it, and lets
## it go on arrival or while the world catches up ([param catching_up]).
func follow(delta: float, catching_up: bool) -> void:
	var run: Expedition = _world.simulation.expedition
	if run.state != Expedition.State.JOURNEYING or catching_up:
		_let_go()
		return
	var left: float = run.travel.arrive_tick - _world.simulation.tick
	var gone: float = AreaTravel.JOURNEY_SECONDS - left / Simulation.TICKS_PER_SECOND
	if _map == null:
		_begin(run, gone > AreaTravel.JOURNEY_SECONDS / 2.0)
	_head_for(run)
	_work()
	if not _shown:
		var dimmed: bool = _world.crossing.darkness() >= 1.0 and gone >= ZoneCrossing.FADE_SECONDS
		if dimmed and _leaving.is_whole():
			_show()
		return
	walked += World.WALK_SPEED * GamePace.RATE * delta
	_change(gone / AreaTravel.JOURNEY_SECONDS, delta * GamePace.RATE / AreaTravel.JOURNEY_SECONDS)


## Where hero [param id]'s feet are in the passage, in world pixels: a whole pixel, so the heroes
## and the camera that rides with them move as one.
func place_of(id: int) -> Vector2:
	var heroes: Array[Hero] = _world.simulation.party.heroes
	for rank: int in heroes.size():
		if heroes[rank].id == id:
			return _place(rank)
	return _place(heroes.size())


## Puts the pet behind the last hero. [PetView], which knows no passage, sends it to that hero's
## feet each frame, so it is always seen walking.
func place_pet() -> void:
	var pet: Node2D = _world.pet.figure()
	if _shown and pet != null:
		pet.position = _place(_world.simulation.party.heroes.size())


## Lights the passage round the party, once a frame, after the camera has moved.
func light_up(delta: float) -> void:
	if not _shown:
		_light_a_pose()
		return
	_time += delta
	var front: float = _front()
	_party_light.position = _world.ambience.party_light_position
	_lights.clear()
	_lights.append(_party_light)
	_leaving.advance(_time, front, _facing, false)
	_leaving.lit_lights(_lights)
	if _sweep > 0.0:
		_arriving.advance(_time, front, _facing, true)
		_arriving.lit_lights(_lights)
	_dress()
	var size: Vector2 = _world.get_viewport_rect().size / _world.camera.zoom
	_darkness.show_lights(Rect2(_world.camera.position - size / 2.0, size), _lights)


## Every light lit in the passage now: the party's, then the lamps'. Read it, never change it.
func lights() -> Array[AmbienceLight]:
	return _lights


## The light at a world pixel of the passage, as it is drawn (1 in each channel is unlit).
func light_at(at: Vector2) -> Color:
	if not _shown:
		return Color.BLACK
	var tile := Vector2i((at / World.TILE).floor())
	var exposure: float = _map.exposure_at(tile)
	var light: Color = AmbienceMood.light_at(at, _lights, exposure, _leaving.look)
	if _sweep <= 0.0:
		return light
	return light.lerp(AmbienceMood.light_at(at, _lights, exposure, _arriving.look), _sweep)


## The world column the front is at: off the strip while no change is under way.
func _front() -> float:
	var ahead: float = lerpf(REACH, -REACH, _sweep)
	if _sweep <= 0.0:
		ahead = WorldCamera.BAND_WIDTH
	return _place(0).x + ahead * _facing


func _place(rank: int) -> Vector2:
	var along: float = START + fposmod(walked, STRETCH)
	var leader: float = along if _facing > 0 else WorldCamera.BAND_WIDTH - along
	var behind: float = rank * PartyPlaces.HERO_SPACING * World.TILE
	return Vector2(roundf(leader) - _facing * behind, FLOOR_PX)


# --- Making it -----------------------------------------------------------------


## Begins the passage; [param late] (picked up past the middle of the way), in the light of the area
## [param run] is going to from the start.
func _begin(run: Expedition, late: bool) -> void:
	_map = AmbienceOpenMap.of_columns(TOP_ROW, ROWS, _ceilings(), FLOOR_ROW)
	if late:
		_leaving = _passage(_look_ahead(run), run.area)
	else:
		_leaving = _passage(_world.labyrinth_view.zone_look(), _world.labyrinth_view.area)
	_leaving.visible = true
	_darkness = AmbienceDarkness.new()
	_darkness.z_index = Ambience.DARKNESS_Z
	_darkness.z_as_relative = false
	_darkness.visible = false
	_darkness.set_zone(_leaving.look)
	add_child(_darkness)
	_party_light = AmbienceLight.new(
		&"party",
		Vector2.ZERO,
		Ambience.PARTY_RADIUS,
		Ambience.PARTY_ENERGY,
		Deepglow.colour(&"white")
	)
	_party_light.core = Ambience.PARTY_CORE


## The first open row over each column, in level runs, the same in every stretch.
static func _ceilings() -> PackedInt32Array:
	var rows: PackedInt32Array = []
	var stretch: PackedInt32Array = []
	var run: int = 0
	while stretch.size() < JourneyPassage.PERIOD:
		var roll: int = AmbienceLevel.mix(CEILING_SEED, run)
		var height: int = HEIGHT.x + (roll >> 4) % (HEIGHT.y - HEIGHT.x + 1)
		for i: int in RUN.x + (roll >> 12) % (RUN.y - RUN.x + 1):
			stretch.append(FLOOR_ROW + 1 - height)
		run += 1
	for column: int in Labyrinth.LEVEL_WIDTH:
		rows.append(stretch[column % JourneyPassage.PERIOD])
	return rows


func _passage(look: ZoneLook, area: StringName) -> JourneyPassage:
	var made := JourneyPassage.new(look, area, _map)
	made.visible = false
	add_child(made)
	return made


## Makes the area [param run] is going to the one ahead, once no change to another is under way.
func _head_for(run: Expedition) -> void:
	var ahead: StringName = _arriving.area if _arriving != null else _leaving.area
	if ahead == run.area or _sweep > 0.0:
		return
	if _arriving != null:
		_arriving.free()
		_arriving = null
	if run.area != _leaving.area:
		_arriving = _passage(_look_ahead(run), run.area)


## How the stage [param run] is on its way to looks.
static func _look_ahead(run: Expedition) -> ZoneLook:
	return ZoneLook.of(run.area, run.travel.journey_stage(run))


func _work() -> void:
	if not _map.is_whole():
		_map.work(ROWS / PARTS)
		built += 1
		if _map.is_whole():
			_darkness.set_exposure(ImageTexture.create_from_image(_map.exposure), TOP_ROW)
		return
	var done: int = _leaving.work(PARTS)
	if done < PARTS and _arriving != null:
		done += _arriving.work(PARTS - done)
	built += done


func _show() -> void:
	_shown = true
	walked = 0.0
	_facing = PartyPlaces.world_facing(_world.simulation.expedition)
	_darkness.visible = true
	_world.ambience.visible = false  # its darkness covers whatever the view shows
	_world.camera.rows = Vector2.ZERO
	if _world.bubbles != null:
		_world.bubbles.clear()
	_stand_up()


## Puts on its feet at once whoever is still rising from a wipe or a fall, and ends the wipe's
## story, which steers the camera for as long as it is told.
func _stand_up() -> void:
	var fallen: FallenParty = _world.fallen_party
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null and fallen.is_standing(hero.id):
			fallen.let_go(hero.id, sprite)
			sprite.revive()
	if fallen.is_telling():
		fallen.revived(FallenParty.STAND_SECONDS)


## Moves the front on with the share of the way gone, [param step] being this frame's share. Once
## begun a change goes on to its end at a journey's own pace, wherever the clock is (the party may
## have turned); one the clock is ahead of is faster, up to [constant LATE] times.
func _change(share: float, step: float) -> void:
	var due: float = clampf((share - TURN_FROM) / (TURN_TO - TURN_FROM), 0.0, 1.0)
	if _arriving == null or not _arriving.is_whole() or maxf(due, _sweep) <= 0.0:
		return
	var behind: float = clampf((due - _sweep) / LATE_FROM - 1.0, 0.0, 1.0)
	_sweep = minf(_sweep + step / (TURN_TO - TURN_FROM) * lerpf(1.0, LATE, behind), 1.0)
	_arriving.visible = true
	_darkness.set_between(_leaving.look, _arriving.look, _sweep)
	if _sweep >= 1.0:
		_leaving.free()
		_leaving = _arriving
		_arriving = null
		_sweep = 0.0
		_darkness.set_zone(_leaving.look)


## Gives one hero a frame the rim of light of the area whose light the party is in, as it is seen
## now, and once all have it draws them in it in the poses they aren't in.
func _dress() -> void:
	var area: StringName = _arriving.area if _sweep >= 0.5 else _leaving.area
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null and sprite.area != area:
			sprite.area = area
			return
	_light_a_pose()


## Draws one pose of one hero a frame in the light that hero has come into, with a journey under way
## or not, until none waits for it.
func _light_a_pose() -> void:
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null and sprite.look.light_next():
			return


func _let_go() -> void:
	if _map == null:
		return
	for child: Node in get_children():
		child.free()
	_map = null
	_leaving = null
	_arriving = null
	_darkness = null
	_lights.clear()
	_sweep = 0.0
	if not _shown:
		return
	_shown = false
	_world.ambience.visible = true
	_world.camera.rows = WorldCamera.rows_of(_world.simulation.labyrinth, _world.shown_stage())
	for hero: Hero in _world.simulation.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null:
			sprite.area = _world.labyrinth_view.area
