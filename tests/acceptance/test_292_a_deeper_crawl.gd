extends DarkStageFixture
## Acceptance tests for specs/292-a-deeper-crawl/spec.md, one per requirement: what lies behind
## the caves' walls, the work on them, the light on the rock, each area's air, what answers the
## party, what stands in the tunnels and what a step throws up.

const AREAS: Array[StringName] = [&"mossy_hollow", &"claypits", &"old_crypt", &"ember_deep"]
const SEEDS: int = 3
const STAGES: int = 3

# --- Helpers -------------------------------------------------------------------


## Calls [param each] with (what, band, level, view, dressed) for stages of every area.
func _each_stage(each: Callable) -> void:
	for band: int in AREAS.size():
		for seed_value: int in range(1, SEEDS + 1):
			var maze: Labyrinth = winding_labyrinth(seed_value, AreaTravel.label(AREAS[band]))
			for stage: int in range(1, STAGES + 1):
				var view: LabyrinthView = zoned_view(maze, stage, AREAS[band])
				var what: String = "%s seed %d stage %d" % [AREAS[band], seed_value, stage]
				each.call(what, band, maze.level(stage), view, _dressed(view, stage))
				view.free()


func _dressed(view: LabyrinthView, stage: int) -> AmbienceLevel:
	var ambience := Ambience.new()
	add_child_autofree(ambience)
	ambience.set_process(false)
	ambience.setup(view)
	return ambience.level(stage)


## Stage 2 of [param area], dressed.
func _second_stage(area: StringName) -> AmbienceLevel:
	return _dressed(zoned_view(winding_labyrinth(1, AreaTravel.label(area)), 2, area), 2)


static func _motes_of(level: AmbienceLevel, kind: StringName) -> Array[AmbienceMote]:
	var found: Array[AmbienceMote] = []
	for mote: AmbienceMote in level.motion.motes:
		if mote.kind == kind:
			found.append(mote)
	return found


func _is_open(view: LabyrinthView, box: Rect2) -> bool:
	for y: int in range(floori(box.position.y / TILE), ceili(box.end.y / TILE)):
		for x: int in range(floori(box.position.x / TILE), ceili(box.end.x / TILE)):
			if not view.is_open(Vector2i(x, y)):
				return false
	return true


## Every ladder of [param level] in world pixels.
func _ladders(level: LabyrinthLevel) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for ladder: Rect2i in level.ladders + level.side_ladders():
		found.append(Rect2(ladder.position * int(TILE), ladder.size * int(TILE)))
	return found


## Walks the party's middle past [param at], from 60 pixels before it to 60 past.
func _walk_past(level: AmbienceLevel, at: Vector2) -> void:
	for step: int in range(-15, 16):
		level.stir(at + Vector2(step * 4, 0))


# --- R1 ------------------------------------------------------------------------


func test_r1_something_lies_behind_the_wall() -> void:
	var many: Dictionary[int, int] = {}
	_each_stage(
		func(
			what: String,
			band: int,
			level: LabyrinthLevel,
			view: LabyrinthView,
			dressed: AmbienceLevel
		) -> void:
			many[band] = many.get(band, 0) + dressed.backdrop.holes.size()
			for hole: AmbienceBackdrop.Piece in dressed.backdrop.holes:
				assert_true(_is_open(view, hole.rect), "%s: a hole in the open" % what)
				for ladder: Rect2 in _ladders(level):
					assert_false(ladder.intersects(hole.rect), "%s: clear of ladders" % what)
				for prop: AmbienceProp in dressed.props + dressed.cache_props:
					assert_false(
						prop.rect.intersects(hole.rect), "%s: %s before it" % [what, prop.name]
					)
				var foot := Rect2(hole.rect.position, hole.rect.size + Vector2(0, TILE * 3))
				assert_true(_is_open(view, foot), "%s: three rows over the floor" % what)
	)
	for band: int in AREAS.size():
		assert_gt(many[band], SEEDS * STAGES, "%s: holes to see through" % AREAS[band])
	var cut: AtlasTexture = PixelSheet.load_sheet(AmbienceLevel.DIR + "hollow.png").part(
		&"loam_big"
	)
	for flip: bool in [false, true]:
		var box: Rect2 = AmbienceMoteDraw.box_of(cut, Vector2(40, 8), flip)
		assert_eq(box.position, Vector2(40, 8), "drawn where it is cut, mirrored or not")
		assert_eq(box.size.x < 0.0, flip, "a mirrored one by a width below nothing")
	var backdrop: AmbienceBackdrop = _second_stage(AREAS[0]).backdrop
	backdrop.look_from(Vector2.ZERO)
	backdrop.look_from(Vector2(100, 0))
	var moved: float = -backdrop.shift.x
	assert_between(moved, 20.0, 80.0, "what is behind goes part of the camera's way with it")
	var seen: ShaderMaterial = backdrop.material as ShaderMaterial
	var told: Vector2 = seen.get_shader_parameter(&"shift")
	assert_eq(told, Vector2(-moved, 0), "and is shown there")


# --- R2 ------------------------------------------------------------------------


func test_r2_each_areas_walls_are_worked() -> void:
	var rooms: Dictionary[int, Vector2i] = {}
	var tunnels: Dictionary[int, Vector2i] = {}
	var sheet: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "wall.png")
	_each_stage(
		func(
			what: String,
			band: int,
			level: LabyrinthLevel,
			view: LabyrinthView,
			dressed: AmbienceLevel
		) -> void:
			var own: Array[Rect2] = []
			for i: int in AmbienceBackdrop.WORKS:
				var part := StringName("%s_%d" % [LabyrinthTiles.STRATA[band], i])
				own.append(sheet.part(part).region)
			var works: Array[AmbienceBackdrop.Piece] = dressed.backdrop.works
			for work: AmbienceBackdrop.Piece in works:
				assert_has(own, work.texture.region, "%s: the area's own work" % what)
				assert_true(_is_open(view, work.rect), "%s: on open wall" % what)
				for box: Rect2 in _ladders(level) + view.doorways(level.depth):
					assert_false(box.intersects(work.rect), "%s: not over a way" % what)
				for hole: AmbienceBackdrop.Piece in dressed.backdrop.holes:
					assert_false(hole.rect.intersects(work.rect), "%s: never over a hole" % what)
			var worked: Callable = func(area: Rect2i) -> int:
				var box := Rect2(area.position * int(TILE), area.size * int(TILE))
				for work: AmbienceBackdrop.Piece in works:
					if box.intersects(work.rect):
						return 1
				return 0
			for room: LabyrinthChamber in level.chambers:
				var got: int = worked.call(room.rect)
				rooms[band] = rooms.get(band, Vector2i.ZERO) + Vector2i(got, 1)
			for tunnel: Rect2i in level.tunnels:
				if tunnel.size.x > 5:
					var got: int = worked.call(tunnel)
					tunnels[band] = tunnels.get(band, Vector2i.ZERO) + Vector2i(got, 1)
	)
	for band: int in AREAS.size():
		for found: Vector2i in [rooms[band], tunnels[band]]:
			assert_gt(found.x * 10, found.y * 8, "%s: worked %s" % [AREAS[band], found])


# --- R3 ------------------------------------------------------------------------


func test_r3_light_catches_the_rock() -> void:
	for area: StringName in AREAS:
		var level: AmbienceLevel = _second_stage(area)
		var tone: DeepglowTone = Deepglow.of_area(area)
		var allowed: Array[Color] = [Deepglow.ramp(area)[5], tone.dim, tone.colour]
		for torch: AmbienceProp in level.torches:
			torch.lit = true
			var image: Image = torch.shine().get_image()
			var shining: int = 0
			var hottest: float = 0.0
			for y: int in image.get_height():
				for x: int in image.get_width():
					var colour: Color = image.get_pixel(x, y)
					if colour.a == 0.0:
						continue
					var at: Vector2 = torch.sheen_at + Vector2(x, y)
					var tile := Vector2i((at / TILE).floor())
					var is_own: bool = false
					for one: Color in allowed:
						is_own = is_own or one.is_equal_approx(colour)
					if not is_own or level._map.is_open(tile):
						fail_test("%s: %s at %s" % [area, colour, at])
						return
					shining += 1
					var away: float = at.distance_to(torch.light.position)
					assert_lt(away, AmbienceSheen.REACH, "%s: none past its reach" % area)
					if colour.is_equal_approx(tone.colour):
						hottest = maxf(hottest, away)
			assert_gt(shining, 20, "%s: the rock's edges shine" % area)
			assert_lt(hottest, AmbienceSheen.REACH * 0.7, "%s: the light only near it" % area)
			torch.lit = false
			assert_null(torch.shine(), "%s: none from a torch that is out" % area)
		level.relit()
		level.motion.motes.clear()
		var caught: AmbienceProp = level.torches[0]
		caught.lit = true
		caught.light.swell = 1.0
		level.relit()
		assert_eq(_motes_of(level, &"ember").size(), 0, "%s: lit at once, no burst" % area)
		caught.lit = false
		level.relit()
		caught.lit = true
		caught.light.swell = 0.2
		level.relit()
		assert_gt(_motes_of(level, &"ember").size(), 3, "%s: catching, a burst" % area)


# --- R4 ------------------------------------------------------------------------


func test_r4_each_area_has_its_own_air() -> void:
	var colours: Dictionary[Color, StringName] = {}
	for area: StringName in AREAS:
		var level: AmbienceLevel = _second_stage(area)
		var air: Array[AmbienceMote] = _motes_of(level, &"dust")
		assert_eq(
			air.size(),
			level.motion._homes.size() * AmbienceMotion.DUST_PER_TORCH,
			"%s: as much" % area
		)
		var up: int = 0
		var down: int = 0
		var mist: int = 0
		for mote: AmbienceMote in air:
			up += 1 if mote.velocity.y < -1.0 else 0
			down += 1 if mote.velocity.y > 1.0 else 0
			mist += 1 if mote.wide > 1 else 0
			assert_true(
				not colours.has(mote.colour) or colours[mote.colour] == area,
				"%s: a colour of its own" % area
			)
			colours[mote.colour] = area
		match area:
			&"claypits":
				assert_eq(down, air.size(), "dust sinks")
			&"old_crypt":
				assert_gt(mist * 2, air.size(), "mist lies there")
				for mote: AmbienceMote in air:
					var under: float = level.motion._home_floors[mote.source] - mote.position.y
					assert_true(mote.wide <= 1 or under < 14.0, "along the floor")
			_:
				assert_eq(up, air.size(), "%s: it rises" % area)
				assert_eq(mist, 0, "%s: no mist" % area)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_cave_answers_the_party() -> void:
	var crypt: AmbienceLevel = _second_stage(&"old_crypt")
	var candle: AmbienceProp = null
	for prop: AmbienceProp in crypt.stirs._unlit:
		candle = prop
	assert_not_null(candle, "the crypt has a candle to light")
	var by_it: Vector2 = candle.rect.get_center()
	crypt.stir(by_it + Vector2(900, 0))
	crypt.stir(by_it)
	assert_eq(crypt.stirs.candles.size(), 0, "a party put beside it lights nothing")
	crypt.stir(by_it + Vector2(900, 0))
	_walk_past(crypt, by_it)
	assert_true(crypt.stirs.candles.has(candle.drawn_at + AmbienceStirs.WICK), "walked by: lit")
	var lit: int = crypt.stirs.candles.size()
	_walk_past(crypt, by_it)
	assert_eq(crypt.stirs.candles.size(), lit, "it stays lit")

	var moss: AmbienceLevel = _second_stage(&"mossy_hollow")
	var mushroom: AmbienceProp = null
	for prop: AmbienceProp in moss.stirs._things:
		if prop.name == &"mushroom":
			mushroom = prop
	assert_not_null(mushroom, "the moss has a mushroom")
	var at: Vector2 = mushroom.rect.get_center()
	var stirs := AmbienceStirs.new([mushroom], &"mossy_hollow")
	var answers: int = 0
	for step: int in range(-15, 16):
		answers += stirs.pass_by(at + Vector2(step * 4, 0)).size()
	assert_eq(answers, 1, "it answers once a pass")
	for step: int in range(-15, 16):
		answers += stirs.pass_by(at - Vector2(step * 4, 0)).size()
	assert_eq(answers, 2, "and once the next")
	moss.motion.motes.clear()
	moss.stir(at + Vector2(900, 0))
	_walk_past(moss, at)
	assert_gt(_motes_of(moss, &"fleck").size(), 0, "its spores go up")

	moss.motion.motes.clear()
	var span: Vector2 = moss.motion._spans[0]
	var beetle := AmbienceMote.new(&"beetle", Vector2((span.x + span.y) / 2, 0), 60.0)
	beetle.velocity = Vector2(AmbienceMotion.BEETLE_SPEED, 0)
	beetle.source = 0
	moss.motion.motes.append(beetle)
	moss.stir(beetle.position + Vector2(10, 0))
	assert_true(beetle.scared, "a beetle takes fright")
	assert_lt(beetle.velocity.x, -AmbienceMotion.BEETLE_SPEED, "and runs from the party")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_tunnels_are_not_bare() -> void:
	var many: Dictionary[int, int] = {}
	_each_stage(
		func(
			what: String,
			band: int,
			level: LabyrinthLevel,
			view: LabyrinthView,
			dressed: AmbienceLevel
		) -> void:
			many[band] = many.get(band, 0) + dressed.way_props.size()
			var kept: Array[Rect2] = _ladders(level)
			kept.append_array(view.doorways(level.depth))
			for path: SidePath in level.side_paths:
				var gate: Vector2 = WorldPlaces.feet(path.course.point_at(path.gate_at))
				kept.append(Rect2(gate - Vector2(8, 32), Vector2(16, 32)))
			for prop: AmbienceProp in dressed.way_props:
				var inside: bool = false
				for tunnel: Rect2i in level.tunnels:
					var box := Rect2(tunnel.position * int(TILE), tunnel.size * int(TILE))
					inside = inside or box.grow(3.0).encloses(prop.rect)
				assert_true(inside, "%s: %s in a tunnel" % [what, prop.name])
				for box: Rect2 in kept:
					assert_false(box.intersects(prop.rect), "%s: %s clear" % [what, prop.name])
				if prop.anchor == AmbienceProp.Anchor.FLOOR:
					assert_lte(prop.rect.size.y, 14.0, "%s: %s is small" % [what, prop.name])
	)
	for band: int in AREAS.size():
		assert_gt(many[band], SEEDS * STAGES * 2, "%s: things on the way" % AREAS[band])
	var maze: Labyrinth = winding_labyrinth(1)
	var crossed: LabyrinthLevel = maze.level(STAGE)
	var plain: LabyrinthView = zoned_view(maze, STAGE, AREAS[0])
	var props: Array[AmbienceProp] = AmbienceWays.things(plain, crossed, 0, 1)
	var stood: Rect2 = props[0].rect
	var ladder := Rect2i(Vector2i((stood.position / TILE).floor()), Vector2i(2, 3))
	crossed.ladders.append(ladder)
	for prop: AmbienceProp in AmbienceWays.things(plain, crossed, 0, 1):
		assert_false(prop.rect.intersects(stood), "nothing where a ladder is")


# --- R7 ------------------------------------------------------------------------


func test_r7_footfalls() -> void:
	var steps := Footfalls.new()
	var fell: int = 0
	for x: int in 110:
		fell += 1 if steps.falls(1, Vector2(x, 0), true) else 0
	assert_between(fell, 8, 10, "a foot comes down every few steps")
	fell = 0
	for y: int in 110:
		fell += 1 if steps.falls(1, Vector2(109, y), true) else 0
	assert_eq(fell, 0, "none on a ladder")
	for x: int in 110:
		fell += 1 if steps.falls(1, Vector2(109 + x, 109), false) else 0
	assert_eq(fell, 0, "none from a hero not walking")
	assert_false(steps.falls(1, Vector2(900, 109), true), "none from one put in place")

	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	var level: AmbienceLevel = _ambience.level(_world.shown_stage())
	level.stirs = AmbienceStirs.new([], &"mossy_hollow")
	var flecks: int = 0
	for i: int in 900:
		_hurry()
		_play_frame()
		flecks = maxi(flecks, _motes_of(level, &"fleck").size())
	assert_gt(flecks, 0, "the party walking the stage throws up its ground")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_same_seed_draws_the_same_stage() -> void:
	for area: StringName in AREAS:
		var made_of: Array[Array] = []
		for i: int in 2:
			var level: AmbienceLevel = _second_stage(area)
			var made: Array = []
			for piece: AmbienceBackdrop.Piece in level.backdrop.holes + level.backdrop.works:
				made.append([piece.at, piece.flip, piece.texture.region])
			for prop: AmbienceProp in level.way_props:
				made.append([prop.name, prop.drawn_at])
			for torch: AmbienceProp in level.torches:
				made.append([torch.sheen_at, torch.sheen.get_image().get_data()])
			made_of.append(made)
		assert_gt(made_of[0].size(), 5, "%s: something to compare" % area)
		assert_eq(made_of[0], made_of[1], "%s: drawn the same twice" % area)
		var still: AmbienceLevel = _second_stage(area)
		var painted: int = still.repaints
		for i: int in 60:
			still.stir(Vector2(i * 4, 0))
			still.advance(STEP)
		assert_eq(still.repaints, painted, "%s: no wall painted again" % area)
	var dropped := AmbienceLevel.new()
	dropped.begin(zoned_view(winding_labyrinth(1), STAGE, AREAS[0]), STAGE)
	dropped.work(12)
	assert_false(dropped.is_built(), "a stage dropped half placed")
	var wall: AmbienceBackdrop = dropped.backdrop
	dropped.free()
	assert_false(is_instance_valid(wall), "leaves nothing behind")
