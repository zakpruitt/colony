extends "res://tests/support/dark_stage_fixture.gd"
## Acceptance tests for specs/262-the-beacons-light/spec.md, one per requirement: each stage of
## the Beacon lights the labyrinth a step more, and changes nothing that is counted.
##
## Each test stands a party on a winding stage with the Beacon built to a stage, shows the world
## over it and plays frames, the ambience moved on with each; each looks at the stage below the
## one that lights it (nothing) and at that stage.

const BEACON: StringName = &"beacon"
const FIREBRICK: StringName = &"firebrick"
## Where the gates' baked sheets are.
const SHEETS: String = "res://assets/sprites/props/"
## Real seconds in an hour, in ticks at the game's pace.
const AN_HOUR: int = 3600 * 15

# --- Helpers -------------------------------------------------------------------


## A winding simulation of [constant SEED] arrived on [param stage] with the Beacon at
## [param beacon], the world shown over it.
func _lit_by(beacon: int, stage: int = STAGE) -> Simulation:
	var sim: Simulation = _arrived(SEED, stage, stage + 1)
	sim.works.great.restore(BEACON, beacon)
	_watch_rooms(sim)
	return sim


## The most saturated opaque colour of [param gate]'s baked sheet, the brighter of two as
## saturated.
static func _sheet_colour(gate: StringName) -> Color:
	var sheet: Texture2D = load(SHEETS + String(gate) + ".png")
	var image: Image = sheet.get_image()
	if image.is_compressed():
		image.decompress()
	var best: Color = Color.TRANSPARENT
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			if colour.a < 1.0:
				continue
			if best.a < 1.0 or colour.s > best.s or (colour.s == best.s and colour.v > best.v):
				best = colour
	return best


## Stands [param sim]'s party in the middle of route room [param room] of [constant STAGE], the
## room cleared, and plays until it has settled there and nothing fades.
func _stand_in(sim: Simulation, room: int) -> void:
	var cleared := ChamberState.new(STAGE)
	cleared.cleared_tick = sim.tick
	sim.expedition.chambers._records[Vector2i(STAGE, room)] = cleared
	var stretch: Vector2 = _shown_level().course.stretch_of(room)
	sim.expedition._place((stretch.x + stretch.y) / 2.0)
	sim.expedition._reset_trail()
	sim.expedition._entered_key = sim.expedition._key_here()
	_walk_until(
		func() -> bool:
			return (
				_ambience.rooms.is_lit(room) and _settled_in(room) and _ambience.seen.fading() == 0
			),
		"the party settles in room %d" % room
	)


## The party's own light.
func _party_light() -> AmbienceLight:
	for light: AmbienceLight in _ambience.lights():
		if light.kind == &"party":
			return light
	fail_test("no party light")
	return null


## The middle of tile [param tile], in world pixels.
static func _at(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE


## The tiles of the shown stage's band.
func _band_tiles() -> Array[Vector2i]:
	var band: Rect2i = _shown_level().band
	var tiles: Array[Vector2i] = []
	for y: int in range(band.position.y, band.end.y):
		for x: int in range(band.position.x, band.end.x):
			tiles.append(Vector2i(x, y))
	return tiles


## How many of the shown stage's band's tiles are drawn black.
func _black_tiles() -> int:
	var black: int = 0
	for tile: Vector2i in _band_tiles():
		black += int(_ambience.hides(_at(tile)))
	return black


## Every rectangle of [param level] a place of what is seen is made of: rooms as drawn, cache
## rooms, tunnels and ladders.
func _places(level: LabyrinthLevel) -> Array[Rect2i]:
	var shapes: StageShapes = _world.labyrinth_view.shapes(_world.shown_stage())
	var rects: Array[Rect2i] = []
	for room: LabyrinthChamber in level.chambers:
		rects.append(AmbienceSeen._bounds(shapes, room))
	for path: SidePath in level.side_paths:
		rects.append(AmbienceSeen._bounds(shapes, path.room))
		rects.append(path.tunnel)
		rects.append(path.ladder)
	rects.append_array(level.tunnels + level.ladders)
	return rects


## How many tiles [param tile] is from [param rect], straight across or down; 0 inside it.
static func _tiles_off(tile: Vector2i, rect: Rect2i) -> float:
	var across: int = maxi(maxi(rect.position.x - tile.x, tile.x - rect.end.x + 1), 0)
	var down: int = maxi(maxi(rect.position.y - tile.y, tile.y - rect.end.y + 1), 0)
	return Vector2(across, down).length()


## A tile of earth 5 tiles over or under the party's room, at least 8 from every other place of
## the stage and out of the reach of the party's widest light; Vector2i.MAX if none.
func _five_off_the_room() -> Vector2i:
	var level: LabyrinthLevel = _shown_level()
	var shapes: StageShapes = _world.labyrinth_view.shapes(_world.shown_stage())
	var home: Rect2i = AmbienceSeen._bounds(shapes, level.chambers[_party_room()])
	var others: Array[Rect2i] = []
	for rect: Rect2i in _places(level):
		if rect.has_area() and rect != home:
			others.append(rect)
	var light: Vector2 = _ambience.party_light_position
	for row: int in [home.position.y - 5, home.end.y + 4]:
		for x: int in range(home.position.x, home.end.x):
			var tile := Vector2i(x, row)
			if _at(tile).distance_to(light) <= Ambience.PARTY_RADIUS * 1.25 + TILE:
				continue
			var clear: bool = true
			for rect: Rect2i in others:
				clear = clear and _tiles_off(tile, rect) >= 8.0
			if clear:
				return tile
	return Vector2i.MAX


## A waiting monster's sprite, stood with its probe of the black on [param tile]; null if none.
func _monster_on(tile: Vector2i) -> CharacterSprite:
	for id: int in _world.cast.monsters:
		var sprite: CharacterSprite = _world.character(id)
		if sprite != null and not sprite.is_dead():
			sprite.position = _at(tile) - WorldCast.UNSEEN_PROBE
			_world.cast.hide_unseen()
			return sprite
	return null


## The parts the glint of the gate of side path [param index] shows over a pulse and a half of
## idle frames.
func _gate_glints_seen(index: int) -> Dictionary[StringName, bool]:
	var key := Vector2i(_world.shown_stage(), index)
	return _glints_seen(func() -> StringName: return _world.side_props.gate_glints.part(key))


## The side paths of the shown stage whose gates stand where the world is drawn black.
func _gates_in_the_black() -> Array[int]:
	var found: Array[int] = []
	for index: int in _shown_level().side_paths.size():
		var gate: SideProp = _world.side_props.gate_at(_world.shown_stage(), index)
		var middle: Vector2 = gate.position + gate.offset + gate.texture.get_size() / 2.0
		if _ambience.hides(middle):
			found.append(index)
	return found


# --- R1 ------------------------------------------------------------------------


## R1: the party's own light reaches 1.25 times as far, core and rings, at stage 1 and above;
## as far as ever at stage 0.
func test_r1_the_party_torch_burns_wider() -> void:
	var reaches: Array[Vector2] = []
	for beacon: int in [0, 1, 2, 4]:
		_lit_by(beacon)
		var light: AmbienceLight = _party_light()
		reaches.append(Vector2(light.radius, light.core))
		_world.free()
	var plain := Vector2(Ambience.PARTY_RADIUS, Ambience.PARTY_CORE)
	assert_eq(reaches[0], plain, "stage 0: as it was")
	for i: int in range(1, reaches.size()):
		assert_almost_eq(
			reaches[i], plain * BeaconLight.TORCH_REACH, Vector2(0.001, 0.001), "%d" % i
		)


# --- R2 ------------------------------------------------------------------------


## R2: a tile of earth 5 tiles from the lit room is black at stage 1 and seen at stage 2, and a
## monster standing there is hidden, then shown.
func test_r2_the_black_stands_further_back() -> void:
	_lit_by(1)
	var tile: Vector2i = _five_off_the_room()
	assert_ne(tile, Vector2i.MAX, "a tile of earth 5 tiles from the party's room")
	if tile == Vector2i.MAX:
		return
	assert_true(_ambience.hides(_at(tile)), "stage 1: it is black")
	var monster: CharacterSprite = _monster_on(tile)
	assert_not_null(monster, "a monster waits")
	if monster != null:
		assert_false(monster.visible, "stage 1: a monster standing there is hidden")
	_world.free()
	_lit_by(2)
	assert_eq(_five_off_the_room(), tile, "(the same tile)")
	assert_false(_ambience.hides(_at(tile)), "stage 2: it is seen")
	assert_gt(_ambience.seen.nearness_at(_at(tile)), 0.0, "as the seen places' earth")
	monster = _monster_on(tile)
	if monster != null:
		assert_true(monster.visible, "stage 2: a monster standing there is shown")
	# Earth 7 tiles off is still black.
	var far := Vector2i(
		tile.x, tile.y + (-2 if tile.y < _shown_level().chambers[0].rect.position.y else 2)
	)
	assert_true(_ambience.hides(_at(far)), "stage 2: earth 7 tiles off is black")


# --- R3 ------------------------------------------------------------------------


## R3: at stage 3 each gate in the black glints, in its sheet's colour, over the black; none at
## stage 2; and a gate's glint is gone once the party has seen its room.
func test_r3_side_paths_glow_from_a_distance() -> void:
	_lit_by(2)
	var unseen: Array[int] = _gates_in_the_black()
	assert_gt(unseen.size(), 0, "a gate stands in the black")
	for index: int in unseen:
		assert_eq(_gate_glints_seen(index).keys(), [&""], "stage 2: gate %d has no glint" % index)
	_world.free()
	var sim: Simulation = _lit_by(3)
	var glints: PropGlints = _world.side_props.gate_glints
	assert_eq(_gates_in_the_black(), unseen, "(the same gates in the black)")
	assert_eq(glints.z_index, AmbienceDarkness.HINTS_Z, "drawn as the hints in the black are")
	assert_false(glints.z_as_relative, "(at that z, whatever holds it)")
	for index: int in unseen:
		var seen: Dictionary[StringName, bool] = _gate_glints_seen(index)
		assert_true(seen.has(&"small") and seen.has(&"big"), "stage 3: gate %d glints" % index)
		var gate: StringName = _shown_level().side_paths[index].gate
		var tone: DeepglowTone = glints.tone_of(Vector2i(STAGE, index))
		assert_not_null(tone, "gate %d has a tone" % index)
		if tone != null:
			assert_eq(tone.colour, _sheet_colour(gate), "in %s's sheet's colour" % gate)
			assert_gt(tone.colour.s, 0.2, "(a colour, not a grey: %s)" % tone.colour)
	# The party lights the room the first gate stands in, then stands in a room out of the
	# torch's reach of the gate: the room is seen, and the glint is gone.
	var index: int = unseen[0]
	var feet: Vector2 = SideProps.gate_spot_in(sim.labyrinth, STAGE, index) / TILE
	var room: int = AmbienceRooms._room_at(_shown_level(), feet - Vector2(0, 0.5))
	assert_between(room, 0, _shown_level().chambers.size() - 1, "the gate stands in a room")
	if room < 0:
		return
	_stand_in(sim, room)
	var door: SideProp = _world.side_props.gate_at(STAGE, index)
	var middle: Vector2 = door.position + door.offset + door.texture.get_size() / 2.0
	var reach: float = Ambience.PARTY_RADIUS * BeaconLight.TORCH_REACH
	var away: int = -1
	for other: int in [room + 1, room - 1, room + 2, room - 2]:
		if other < 0 or other >= _shown_level().chambers.size() or away >= 0:
			continue
		var stretch: Vector2 = _shown_level().course.stretch_of(other)
		var stands: Vector2 = _shown_level().course.point_at((stretch.x + stretch.y) / 2.0)
		if (stands * TILE).distance_to(middle) > reach + 6.0 * TILE:
			away = other
	assert_gt(away, -1, "a room near the gate's, out of the torch's reach of it")
	if away < 0:
		return
	_stand_in(sim, away)
	assert_true(_ambience.rooms.is_lit(room), "(the gate's room stays lit)")
	assert_gt(_ambience.seen.nearness_at(middle), 0.0, "(the gate's place is seen)")
	assert_gt(
		_ambience.party_light_position.distance_to(middle),
		reach + 2.0 * TILE,
		"the party's torch is far from the gate"
	)
	assert_eq(_gate_glints_seen(index).keys(), [&""], "seen, its glint is gone")


# --- R4 ------------------------------------------------------------------------


## R4: at stage 4 no tile of the stage shown is black and every room's torches are lit; at
## stage 3 some are black and some torches out.
func test_r4_every_stage_is_lit_to_its_walls() -> void:
	_lit_by(3)
	assert_gt(_black_tiles(), 100, "stage 3: much of the stage is black")
	var dark: int = 0
	for torch: AmbienceProp in _ambience.level(STAGE).torches:
		dark += int(not torch.lit)
	assert_gt(dark, 0, "stage 3: some torches are out")
	_world.free()
	_lit_by(4)
	assert_eq(_black_tiles(), 0, "stage 4: no tile of the stage is black")
	var torches: Array[AmbienceProp] = _ambience.level(STAGE).torches
	torches = torches + _ambience.level(STAGE).cache_torches
	assert_gt(torches.size(), 4, "(torches stand on the stage)")
	for torch: AmbienceProp in torches:
		assert_true(torch.lit, "stage 4: the torch at %s is lit" % torch.rect.position)
	for room: LabyrinthChamber in _shown_level().chambers:
		assert_true(_ambience.rooms.is_lit(room.index), "stage 4: room %d is lit" % room.index)


# --- R5 ------------------------------------------------------------------------


## R5: a stage raised mid-play widens the party's light and takes the black away within a
## second of frames, neither at once; a save loaded at stage 4 has no black on its first frame.
func test_r5_it_follows_the_stage_without_a_jolt() -> void:
	var sim: Simulation = _lit_by(0)
	for i: int in 4:
		_play_frame()
	var black: int = _black_tiles()
	assert_gt(black, 100, "(stage 0: much is black)")
	var all_four: int = 0
	for price: int in Content.great_work(BEACON).stage_prices:
		all_four += price
	sim.works.restore_material(FIREBRICK, all_four)
	for i: int in 4:
		sim.works.raise(BEACON)
	var raised: bool = false
	for i: int in FRAMES_PER_TICK * 2:
		raised = _has(_play_frame(), SimEvent.Kind.GREAT_WORK_RAISED)
		if raised:
			break
	assert_true(raised, "the Beacon was raised mid-play")
	assert_eq(sim.works.stage(BEACON), 4, "(to stage 4)")
	var light: AmbienceLight = _party_light()
	var wide: float = Ambience.PARTY_RADIUS * BeaconLight.TORCH_REACH
	assert_gt(light.radius, Ambience.PARTY_RADIUS, "the light starts to widen")
	assert_lt(light.radius, wide, "and does not jump")
	assert_gt(_black_tiles(), 0, "the black does not leave at once")
	for i: int in 60:
		_play_frame()
	assert_almost_eq(light.radius, wide, 0.001, "within a second, the light is wide")
	assert_eq(_black_tiles(), 0, "and nothing is black")
	_world.free()
	# A save of the stage at 4, loaded.
	var saved: Simulation = winding_simulation(SEED)
	Arrival.from_save(saved.expedition, saved.tick, STAGE, STAGE, STAGE + 1, false)
	saved.works.great.restore(BEACON, 4)
	var data: Dictionary = _through_json(saved.to_save())
	var loaded: Simulation = Simulation.from_save(data, Labyrinth.Shape.WINDING)
	assert_not_null(loaded, "the save loads: %s" % ", ".join(Simulation.save_problems(data)))
	if loaded == null:
		return
	loaded.set_auto_push(false)
	_watch_rooms(loaded)
	assert_true(
		_ambience.seen.is_on(),
		"(the loaded party is on a winding stage, %d)" % _sim.expedition.depth
	)
	assert_eq(_black_tiles(), 0, "loaded at stage 4: nothing is black on the first frame")
	assert_almost_eq(_party_light().radius, wide, 0.001, "and the light is wide")


# --- R6 ------------------------------------------------------------------------


## R6: a seeded hour at stage 4 ends with the gold, XP, kills and depth of the same hour at stage
## 0; and the world reads the stage no more than once in 60 frames of play.
func test_r6_nothing_counted_changes_and_a_still_frame_costs_no_more() -> void:
	var plain := Simulation.new(SEED)
	var lit := Simulation.new(SEED)
	lit.works.great.restore(BEACON, 4)
	for i: int in AN_HOUR:
		plain.step()
		lit.step()
	assert_eq(lit.party.gold, plain.party.gold, "the same gold")
	assert_gt(plain.party.gold, 0, "(gold was earned)")
	var xp: Array = []
	var lit_xp: Array = []
	for hero: Hero in plain.party.roster():
		xp.append([hero.level, hero.xp])
	for hero: Hero in lit.party.roster():
		lit_xp.append([hero.level, hero.xp])
	assert_eq(lit_xp, xp, "the same XP")
	var kills: int = 0
	var lit_kills: int = 0
	for id: StringName in Content.area_ids():
		kills += plain.expedition.mastery.kills(id)
		lit_kills += lit.expedition.mastery.kills(id)
	assert_eq(lit_kills, kills, "the same kills")
	assert_gt(kills, 0, "(monsters were killed)")
	assert_eq(lit.expedition.deepest_depth, plain.expedition.deepest_depth, "the same depth")
	_lit_by(4)
	var beacon: BeaconLight = _ambience.beacon
	var reads: int = beacon.reads
	assert_eq(beacon.stage, 4, "(the view reads stage 4)")
	for i: int in 60:
		_play_frame()
	assert_lte(beacon.reads - reads, 1, "the stage is read no more than once in 60 frames")
	var listed: int = _world.side_props.gate_lists
	for i: int in 60:
		_play_frame(false)
	assert_eq(_world.side_props.gate_lists, listed, "stage 4: 60 still frames list no gate")
	assert_eq(listed, 0, "stage 4: the gates are never looked over")
	_world.free()
	_lit_by(3)
	for i: int in 4:
		_play_frame(false)
	listed = _world.side_props.gate_lists
	assert_gt(listed, 0, "stage 3: the gates in the black were listed")
	for i: int in 60:
		_play_frame(false)
	assert_eq(_world.side_props.gate_lists, listed, "stage 3: 60 still frames list them no more")
