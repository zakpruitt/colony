extends LoneHeroFixture
## Spec 405: what makes each of the eight new heroes alive as it stands: its companion, and the
## small things that move by the clock.

const EIGHT: Array[StringName] = [
	&"shellback",
	&"charmer",
	&"reaper",
	&"enforcer",
	&"lamplighter",
	&"clockmaker",
	&"druid",
	&"shepherd"
]
const TODAY: Array[StringName] = [
	&"knight", &"mage", &"rogue", &"cleric", &"bard", &"tinker", &"witch_doctor"
]
## The four a party starts with, and those that keep what they hold as they hold it when they sit.
const STARTERS: Array[StringName] = [&"knight", &"mage", &"rogue", &"cleric"]
const HOLD_ON: Array[StringName] = [&"reaper", &"enforcer"]
## A colourway to put on a hero.
const COLOURWAY: StringName = &"bard_seafoam"


## A sprite breathes and sways by how many were made before it: here from the first on.
func before_each() -> void:
	super()
	CharacterSprite._created = 0


# --- Helpers -------------------------------------------------------------------


## The classes with a companion: those with a script of their own for it.
static func _with_companions() -> Array[StringName]:
	var found: Array[StringName] = []
	for class_id: StringName in TODAY + EIGHT:
		if ResourceLoader.exists("%s/%s_companion.gd" % [HeroCompanion.DIR, class_id]):
			found.append(class_id)
	return found


# --- R2 ------------------------------------------------------------------------


func test_r2_extras_by_the_clock() -> void:
	# What starts at a time of its own, over a minute: [least, most].
	var shown: Dictionary[StringName, Dictionary] = {
		&"druid": {&"leaf": [40, 80]},
		&"lamplighter": {&"mote": [80, 160]},
		&"clockmaker": {&"eyeglass": [13, 14]},
		&"shepherd": {&"tuft": [28, 60]},
		&"enforcer": {&"chip": [200, 400], &"breath": [70, 75]},
		&"reaper": {&"glint": [19, 20], &"cold_air": [80, 200]},
		&"shellback": {&"spiral": [16, 17], &"back_light": [14, 15], &"drip": [22, 48]},
	}
	for class_id: StringName in shown:
		var kinds: Array[StringName] = []
		kinds.assign(shown[class_id].keys())
		var counts: Array[int] = _count_starts(_alone(class_id), kinds, 60.0)
		for i: int in kinds.size():
			var bounds: Array = shown[class_id][kinds[i]]
			var least: int = bounds[0]
			var most: int = bounds[1]
			assert_between(counts[i], least, most, "%s: a %s now and then" % [class_id, kinds[i]])
	_assert_antlers()
	_assert_lamp()
	_assert_watch()
	assert_push_error_count(0)


## A leaf, a mote, a drip, a wisp of cold air: what is loose stays where it is in the world in every
## frame of a run, those its beat lets pass among them; the Druid's lit antlers go with their hero.
func test_r2_what_is_loose_stays_in_the_world() -> void:
	var loose: Dictionary[StringName, StringName] = {
		&"druid": &"leaf",
		&"lamplighter": &"mote",
		&"shepherd": &"tuft",
		&"enforcer": &"breath",
		&"reaper": &"cold_air",
		&"shellback": &"drip",
	}
	for class_id: StringName in loose:
		var sprite: CharacterSprite = _alone(class_id)
		var sparks := sprite.get_node("Sparks") as HeroSparks
		var strays: Dictionary[StringName, float] = {}
		sprite.play_walk()
		var frames: int = 0
		while frames < 60:
			sprite.position.x += World.RUN_SPEED * STEP
			_let_live(sprite, STEP)
			sparks.advance(STEP)
			if sparks._drawn > sparks._own:  # something loose is seen
				frames += 1
				await get_tree().process_frame  # which draws it
				_note_strays(sparks, strays)
		var gone: float = strays[strays.keys()[-1]]
		assert_gt(sparks.started(loose[class_id]), 0, "(%s: a %s)" % [class_id, loose[class_id]])
		assert_lt(gone, NEAR, "%s: a %s stays where it is" % [class_id, loose[class_id]])
		if class_id == &"druid":
			assert_gt(strays[&"Sparks"], 1.0, "its antlers' lights go with it")


## The six tips of the Druid's antlers light and fade, each in its own time.
func _assert_antlers() -> void:
	var druid: CharacterSprite = _alone(&"druid")
	var sparks := druid.get_node_or_null("Sparks") as HeroSparks
	assert_not_null(sparks, "the druid has its extras")
	if sparks == null:
		return
	var tone: DeepglowTone = HeroLooks.class_tone(&"druid")
	var lit: Dictionary[int, Array] = {}
	for i: int in roundi(10.0 / STEP):
		druid.advance(STEP)
		sparks.advance(STEP)
		var tips: PackedVector2Array = sparks.places(&"antler")
		assert_eq(tips.size(), 6, "six tips")
		if tips.size() != 6:
			return
		for tip: int in 6:
			var colour: Color = Color.TRANSPARENT
			var at: int = sparks.pixels().find(tips[tip])
			if at >= 0:
				colour = sparks.colours()[at]
			if not lit.has(tip):
				lit[tip] = []
			lit[tip].append(colour)
	var first_lit: Dictionary[int, bool] = {}
	for tip: int in 6:
		assert_has(lit[tip], tone.hot, "tip %d lights" % tip)
		assert_has(lit[tip], tone.dim, "tip %d fades" % tip)
		first_lit[lit[tip].find(tone.hot)] = true
	assert_gt(first_lit.size(), 3, "each in its own time: %s" % [first_lit.keys()])


## Three moths circle the Lamplighter's lamp, beating their wings; its flame breathes; the floor
## under it is lit 13 pixels to each side.
func _assert_lamp() -> void:
	var sprite: CharacterSprite = _alone(&"lamplighter")
	var lamp: LamplighterCompanion = sprite.companion as LamplighterCompanion
	assert_not_null(lamp, "a lamp with moths")
	if lamp == null:
		return
	assert_eq(LamplighterCompanion.MOTHS, 3, "three moths")
	var beats: Array[Array] = [[], [], []]
	var across: Array[Array] = [[], [], []]
	var flames: Dictionary[String, bool] = {}
	var lights: Dictionary[int, bool] = {}
	var reach := Vector2(INF, -INF)
	var watch: Callable = func() -> void:
		for moth: int in 3:
			across[moth].append(lamp.moth_at(moth).x - lamp.head().x)
			beats[moth].append(lamp.wings_up(moth))
		flames[str(lamp.flame.pixels()) + str(lamp.flame._colours)] = true
		lights[lamp.light.pixels().size()] = true
	_let_live(sprite, 12.0, watch)
	for moth: int in 3:
		var out: Array[float] = []
		out.assign(across[moth])
		var span: Vector2 = _range_of(out)
		assert_between(span.y, 6.0, 10.5, "moth %d: 7 to 10 pixels out (%s)" % [moth, span])
		assert_between(-span.x, 6.0, 10.5, "moth %d: and to the other side" % moth)
		var up: Array[bool] = []
		up.assign(beats[moth])
		assert_between(_rises(up).size(), 60, 100, "moth %d: beats 7 times a second" % moth)
	assert_gt(flames.size(), 1, "the flame breathes")
	assert_gt(lights.size(), 1, "and its light with it")
	for pixel: Vector2 in lamp.light.pixels():
		assert_eq(pixel.y, 1.0, "on the floor's top row")
		reach = Vector2(minf(reach.x, pixel.x), maxf(reach.y, pixel.x))
	assert_eq(lamp.under, lamp.head().x, "under the lamp")
	assert_between(-reach.x, 9.0, 13.0, "13 pixels back at the most")
	assert_between(reach.y, 9.0, 13.0, "and 13 on")


## The hand of the Clockmaker's watch goes round in six seconds, in twelve steps; its eyeglass
## flashes for 0.3 seconds.
func _assert_watch() -> void:
	var sprite: CharacterSprite = _alone(&"clockmaker")
	var watch: ClockmakerCompanion = sprite.companion as ClockmakerCompanion
	assert_not_null(watch, "a watch that goes")
	if watch == null:
		return
	var ends: Array[Vector2] = []
	var changes: Array[int] = [0]
	var see: Callable = func() -> void:
		var pixels: PackedVector2Array = watch.hand.pixels()
		if pixels.is_empty():
			return
		var end: Vector2 = pixels[-1] - pixels[0]
		if ends.is_empty() or ends[-1] != end:
			changes[0] += 1
			ends.append(end)
	_let_live(sprite, 6.0, see)
	assert_between(changes[0], 12, 13, "twelve steps in six seconds")
	var turned: float = 0.0
	for i: int in range(1, ends.size()):
		turned += wrapf(ends[i].angle() - ends[i - 1].angle(), -PI, PI)
	assert_almost_eq(turned, TAU, TAU / 6.0, "once round, clockwise")
	sprite.hold_pose(&"bare")
	_let_live(sprite, STEP)
	assert_false(watch._face.visible, "no hand with the watch out of its hands")
	var row: Dictionary = {}
	for extra: Dictionary in HeroSparks.EXTRAS.get(&"clockmaker", []):
		if extra["kind"] == &"eyeglass":
			row = extra
	var flash: float = row.get("life", 0.0)
	var every: float = row.get("every", 0.0)
	assert_eq(flash, 0.3, "the eyeglass flashes for 0.3 s")
	assert_eq(every, 4.4, "every 4.4 s")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_companion_lives_beside_its_hero() -> void:
	for class_id: StringName in TODAY:
		assert_null(CharacterSprite.for_hero(class_id).companion, "%s has none" % class_id)
	var with_one: Array[StringName] = _with_companions()
	assert_gt(with_one.size(), 0, "some have one")
	for class_id: StringName in with_one:
		var sprite: CharacterSprite = _alone(class_id)
		var companion: HeroCompanion = sprite.companion
		assert_not_null(companion, "%s has a companion" % class_id)
		if companion == null:
			continue
		_let_live(sprite, 1.0)
		var canvases: Array[CanvasItem] = _canvases(companion)

		# It mirrors with its hero, about the middle of the pixel its hero stands on.
		var right: Vector2 = companion.place()
		sprite.set_facing(-1)
		var left: Vector2 = companion.place()
		assert_almost_eq(left.y, right.y, NEAR, "%s: as high" % class_id)
		assert_almost_eq(left.x + right.x, 2.0 * SPOT.x + 1.0, NEAR, "%s: mirrored" % class_id)
		sprite.set_facing(1)

		# A status's tint and a hit's white are on it as on the figure.
		sprite.look.set_status(Color.RED, 0.4, 0.5)
		sprite.play_hit()
		for canvas: CanvasItem in canvases:
			var worn: ShaderMaterial = canvas.material as ShaderMaterial
			assert_not_null(worn, "%s: %s has a look" % [class_id, canvas.name])
			if worn == null:
				continue
			assert_true(_given(worn, &"tint", Color.RED), "%s: tinted" % class_id)
			assert_true(_given(worn, &"tint_share", 0.4), "%s: as far" % class_id)
			assert_true(_given(worn, &"flash", 1.0), "%s: white when hit" % class_id)
		var mirror: Node2D = sprite.get_node("Mirror")
		assert_true(mirror.is_ancestor_of(companion), "%s: it fades with its hero" % class_id)
		_let_live(sprite, 1.0)
		for canvas: CanvasItem in canvases:
			var worn: ShaderMaterial = canvas.material as ShaderMaterial
			assert_true(_given(worn, &"flash", 0.0), "%s: and is itself again" % class_id)

		# Its hero's colourway is on it.
		assert_true(_same_tone(companion.tone, HeroLooks.class_tone(class_id)), "its own colours")
		sprite.look.colourway = COLOURWAY
		var other: DeepglowTone = HeroLooks.tone_for(class_id, COLOURWAY)
		assert_true(_same_tone(companion.tone, other), "%s: in the colourway's" % class_id)
		sprite.look.colourway = &""
		assert_true(_same_tone(companion.tone, HeroLooks.class_tone(class_id)), "and out of it")

		# It is taken, and given back.
		for canvas: CanvasItem in canvases:
			assert_true(canvas.is_visible_in_tree(), "%s: %s shows" % [class_id, canvas.name])
		companion.take()
		_let_live(sprite, 0.5, companion.take)
		assert_gt(companion._loose.size(), 0, "%s: something is taken" % class_id)
		for canvas: CanvasItem in canvases:
			var gone: bool = companion._loose.has(canvas)
			var said: String = "%s: %s is %s" % [class_id, canvas.name, "gone" if gone else "left"]
			assert_eq(canvas.is_visible_in_tree(), not gone, said)
		companion.give_back()
		for canvas: CanvasItem in canvases:
			assert_true(canvas.is_visible_in_tree(), "%s: %s is back" % [class_id, canvas.name])


## The lamb is no part of its hero's bounds, though it is one of the sheet's.
func test_r3_it_is_outside_the_bounds() -> void:
	var sprite: CharacterSprite = _alone(&"shepherd")
	var sheet: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(&"shepherd", &""))
	var body := Rect2i()
	var played: Array[String] = []
	for part_name: String in sheet.part_names:
		if sprite.companion.plays(StringName(part_name)):
			played.append(part_name)
			continue
		var box: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		box.position -= sheet.pivot
		body = box if body.size == Vector2i.ZERO else body.merge(box)
	assert_eq(played, ["pet"] as Array[String], "what its companion says it plays")
	assert_eq(SpriteBounds.box_of(sprite), body, "the shepherd's own pixels alone")
	assert_lt(sprite.companion.place().x, SPOT.x - 6.0, "and the lamb is behind it")
	var parts: Array[Sprite2D] = SpriteBounds.parts_of(sprite)
	assert_eq(parts.size(), sheet.part_names.size(), "a node for each part of the sheet")


## In the world, four of them at a time: each lies down as its hero falls, or goes out, keeps to the
## floor and lies still, and is there again as its hero gets up. A stall moves nothing of it.
func test_r3_down_and_up_with_its_hero() -> void:
	for from: int in [0, 4]:
		var four: Array[StringName] = EIGHT.slice(from, from + 4)
		_fight_of(four)
		for i: int in 120:
			_live()  # the last has come to a stand too: one that strikes on its way holds up the next
		var before: Array[float] = _clocks()
		for i: int in World.STALL_TICKS + 5:
			_sim.step()
		_live(false)
		assert_true(_world.catching_up(), "(a stalled frame)")
		assert_eq(_clocks(), before, "in a stall nothing of them moves on")
		_live()
		for place: int in 4:
			assert_true(_clocks()[place] > before[place] or before[place] < 0.0, "then it does")
			_assert_shows(four[place], _sprite_at(place), true)

		for fighter: Combatant in _sim.expedition.battle.heroes:
			fighter.health = 0
		assert_true(_play_until(SimEvent.Kind.PARTY_WIPED), "(the party falls)")
		for i: int in 110:
			_live()  # down, and what trails has come to rest
		var lying: Array[PackedStringArray] = []
		for place: int in 4:
			_assert_shows(four[place], _sprite_at(place), false)
			_assert_on_the_floor(four[place], place)
			lying.append(CompanionPictures.drawn_by(_sprite_at(place)))
		for i: int in 50:
			_live()
			if i % 9 == 0:
				for place: int in 4:
					var now: PackedStringArray = CompanionPictures.drawn_by(_sprite_at(place))
					assert_eq(
						CompanionPictures.apart(now, lying[place]),
						"",
						"%s lies, and still" % four[place]
					)

		assert_true(_play_until(SimEvent.Kind.PARTY_REVIVED), "(the party is revived)")
		var rose: Dictionary[int, bool] = {}
		for i: int in 150:
			_live()
			for place: int in 4:
				var sprite: CharacterSprite = _sprite_at(place)
				if sprite.companion == null or not sprite.companion.down:
					rose[place] = rose.get(place, false) or absf(sprite.rotation) > 0.1
		for place: int in 4:
			assert_true(rose[place], "%s: up before its hero stands straight" % four[place])
			_sprite_at(place).play_idle()  # the party walks on, and the ice is where one stands
			_let_live(_sprite_at(place), 1.0)
			_assert_shows(four[place], _sprite_at(place), true)
			var beside: HeroCompanion = _sprite_at(place).companion
			if beside != null:
				assert_eq(beside.transform, Transform2D.IDENTITY, "where the figure stands")


## The clock of each hero's companion; -1 for one with none.
func _clocks() -> Array[float]:
	var found: Array[float] = []
	for place: int in 4:
		var beside: HeroCompanion = _sprite_at(place).companion
		found.append(beside.clock if beside != null else -1.0)
	return found


## Asserts that all of the companion of [param class_id]'s [param sprite] that goes out with a
## fallen hero is there when [param up], beside a hero on its feet, and gone beside one on its back.
func _assert_shows(class_id: StringName, sprite: CharacterSprite, up: bool) -> void:
	var said: String = "%s %s" % [class_id, "up" if up else "down"]
	assert_almost_eq(absf(sprite.rotation), 0.0 if up else PI / 2.0, NEAR, "(%s)" % said)
	if sprite.companion == null:
		return
	assert_eq(sprite.companion.down, not up, "%s: and so is its companion" % said)
	var there: Dictionary[String, bool] = CompanionPictures.goes_out(sprite)
	for what: String in there:
		assert_eq(there[what], up, "%s: %s" % [said, what])


# --- R4 ------------------------------------------------------------------------


func test_r4_the_scarf_is_a_snake() -> void:
	var sprite: CharacterSprite = _alone(&"charmer")
	var snake: CharmerCompanion = sprite.companion as CharmerCompanion
	assert_not_null(snake, "a snake")
	if snake == null:
		return
	for child: Node in sprite.get_children():
		assert_false(child is HeroCloth, "in place of a ribbon")
	assert_eq(HeroMaterial.worn(snake.material), HeroMaterial.Kind.SCALES, "in scales")
	_let_live(sprite, 2.0)

	# Its tail: 15 links of 2 pixels, behind its hero, hanging and swinging more than cloth.
	var links: PackedVector2Array = snake.links()
	assert_eq(links.size(), 15, "15 links")
	if links.size() != 15:
		return
	var sheet: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(&"charmer", &""))
	var cloth := HeroChain.new(sheet, 15, 2.0)
	var hangs: Array[Array] = [[] as Array[float], [] as Array[float]]
	var behind: Array[float] = []
	var trail: Callable = func() -> void:
		cloth.follow(sprite, false, snake.links()[0], STEP, 0.0)
		behind.append(snake.links()[0].x - snake.links()[14].x)
		hangs[0].append(snake.links()[14].y - snake.links()[0].y)
		hangs[1].append(cloth.links[14].y - cloth.links[0].y)
	var wave: float = TAU / HeroChain.WAVE_SPEED
	_let_live(sprite, wave * 8.0, trail)
	var stretch: Vector2 = _range_of(behind)
	assert_between(stretch.x, 22.0, 28.5, "links of 2 pixels (%s in all)" % stretch)
	assert_between(stretch.y, 22.0, 28.5, "at any moment")
	assert_gt(_mean_of(hangs[0]), _mean_of(hangs[1]) + 0.5, "it hangs lower than cloth")
	var swung: Vector2 = _range_of(hangs[0])
	var swung_cloth: Vector2 = _range_of(hangs[1])
	assert_gt(swung.y - swung.x, (swung_cloth.y - swung_cloth.x) * 1.1, "and swings more")
	for i: int in range(1, 15):
		assert_lt(snake.links()[i].x, snake.links()[0].x, "link %d trails behind" % i)
	var standing: float = snake.links()[0].x - snake.links()[14].x
	sprite.play_walk()
	var run: Callable = func() -> void: sprite.position.x += World.RUN_SPEED * STEP
	_let_live(sprite, 1.0, run)
	assert_gt(snake.links()[0].x - snake.links()[14].x, standing, "running, further behind")
	sprite.play_idle()
	_let_live(sprite, 1.0)

	# Three pixels thick over the hood, one at the end of its tail.
	var thick: int = _rows_at(snake.neck.pixels(), 15).size()
	assert_eq(thick, 3, "three pixels thick where it lies over the hood")
	var end := Vector2i(snake.links()[14].floor())
	var thin: int = 0
	for pixel: Vector2 in snake.tail.pixels():
		thin = maxi(thin, 1 if Vector2i(pixel) == end else 0)
	assert_eq(thin, 1, "its tail reaches the last link")
	for beside: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
		assert_eq(snake.tail.colour_at(end + beside).a, 0.0, "one pixel thick at the end")
	_assert_bands(sprite, snake)
	_assert_its_head(sprite, snake)
	assert_push_error_count(0)


## Bands of its colour run along the snake, to the tail: one is on the hood's front first, then
## further back.
func _assert_bands(sprite: CharacterSprite, snake: CharmerCompanion) -> void:
	var tone: DeepglowTone = HeroLooks.class_tone(&"charmer")
	var ahead: Array[bool] = []
	var behind: Array[bool] = []
	var see: Callable = func() -> void:
		for column: int in [15, 12]:
			var lit: bool = false
			for row: int in _rows_at(snake.neck.pixels(), column):
				lit = lit or snake.neck.colour_at(Vector2i(column, row)) == tone.colour
			(ahead if column == 15 else behind).append(lit)
	_let_live(sprite, 4.0, see)
	var first: Array[float] = _rises(ahead)
	var then: Array[float] = _rises(behind)
	assert_between(first.size(), 3, 6, "a band a second goes by: %s" % [first])
	var later: int = 0
	for at: float in first:
		for seen: float in then:
			if seen > at and seen < at + 0.7:
				later += 1
				break
	assert_gte(later, first.size() - 1, "three pixels on, a little later: %s" % [then])


## Its head looks out over the Charmer's, sways, looks back now and then and flicks its tongue.
func _assert_its_head(sprite: CharacterSprite, snake: CharmerCompanion) -> void:
	var tone: DeepglowTone = HeroLooks.class_tone(&"charmer")
	var xs: Array[float] = []
	var ys: Array[float] = []
	var backs: Array[bool] = []
	var tongues: Array[bool] = []
	var see: Callable = func() -> void:
		xs.append(snake.head().x)
		ys.append(snake.head().y)
		backs.append(snake.looking_back)
		var tongue: bool = false
		for pixel: Vector2 in snake.face.pixels():
			if absf(pixel.x - snake.at.x) >= 4.0:
				tongue = tongue or snake.face.colour_at(Vector2i(pixel)) == tone.hot
		tongues.append(tongue)
	_let_live(sprite, 21.0, see)
	var over: Vector2 = _range_of(ys)
	assert_lt(over.y, -25.0, "over the Charmer's head (%s)" % over)
	var across: Vector2 = _range_of(xs)
	assert_gt(across.x, 2.0, "looking out ahead of it")
	assert_between(across.y - across.x, 1.5, 4.0, "it sways (%s)" % across)
	assert_eq(_rises(backs).size(), 3, "it looks back every 7 seconds")
	assert_between(_rises(tongues).size(), 7, 30, "and flicks its tongue")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_lamb_on_its_own_legs() -> void:
	var sprite: CharacterSprite = _alone(&"shepherd")
	var lamb: ShepherdCompanion = sprite.companion as ShepherdCompanion
	assert_not_null(lamb, "a lamb")
	if lamb == null:
		return
	assert_lt(lamb.place().x, SPOT.x - 6.0, "it stands behind its hero")
	assert_gt(lamb.place().y, SPOT.y - 6.0, "low by the floor")

	# Standing: two hops in a row, every 5 seconds, counted from between two pairs.
	while fposmod(lamb.clock, ShepherdCompanion.HOPS_EVERY) > 2.0 * STEP:
		_let_live(sprite, STEP)
	var hops: Array[float] = []
	var seconds: Array[float] = [0.0]
	var up: Array[bool] = [false]
	var watch: Callable = func() -> void:
		seconds[0] += STEP
		assert_gte(lamb.lift, 0.0, "never under the floor")
		if lamb.lift >= 4.0 and not up[0]:
			hops.append(seconds[0])
			up[0] = true
		elif lamb.lift <= 1.0:
			up[0] = false
	_let_live(sprite, 20.0, watch)
	assert_eq(hops.size(), 8, "twice every 5 seconds, over 20: %s" % [hops])
	var close: int = 0
	for i: int in range(1, hops.size()):
		if hops[i] - hops[i - 1] < 0.8:
			close += 1
	assert_eq(close, 4, "the two of a pair follow at once")

	# Walking: it runs, legs out in the air and together on the floor.
	sprite.play_walk()
	var stances: Array[ShepherdCompanion.Stance] = []
	var highest: Array[float] = [0.0]
	var run: Callable = func() -> void:
		highest[0] = maxf(highest[0], lamb.lift)
		if stances.is_empty() or stances[-1] != lamb.stance:
			stances.append(lamb.stance)
	_let_live(sprite, 2.0, run)
	assert_has(stances, ShepherdCompanion.Stance.STRETCHED, "legs out")
	assert_has(stances, ShepherdCompanion.Stance.GATHERED, "legs together")
	assert_gt(stances.size(), 12, "again and again (%d)" % stances.size())
	assert_gte(highest[0], 2.0, "off the floor")

	# Still again, it stands.
	sprite.play_idle()
	_let_live(sprite, 1.0)
	assert_eq(lamb.stance, ShepherdCompanion.Stance.STANDING, "it stands")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_reaper_stands_in_its_own_mist() -> void:
	var sprite: CharacterSprite = _alone(&"reaper")
	var mist: ReaperCompanion = sprite.companion as ReaperCompanion
	assert_not_null(mist, "a bank of mist")
	if mist == null:
		return
	_let_live(sprite, 1.0)
	var bank: Rect2 = ReaperCompanion.BANK
	assert_between(-bank.position.x, 22.0, 24.0, "22 pixels back")
	assert_between(bank.end.x, 21.0, 24.0, "and 22 on")
	assert_between(-bank.position.y, 12.0, 14.0, "up to 12 high")
	assert_eq(bank.end.y, 1.0, "on the floor")

	# The figure stands in it: its last rows, its ribbon's end and the lower bank before it are
	# worked out in its own shader, which leaves its bright pixels as they are.
	var look: ShaderMaterial = sprite.look.figure
	assert_eq(mist.thick, 1.0, "as thick as it gets")
	assert_true(_given(look, &"mist", 1.0), "the figure is in the mist")
	assert_true(_given(look, &"mist_feet", sprite.global_position), "about its feet")
	assert_true(_given(sprite.look.cloth, &"mist", 1.0), "its ribbon comes apart too")
	var code: String = CharacterSprite.FLASH_SHADER.code
	var numbers: Dictionary[String, String] = {
		"MIST_BACK": "vec2(22.0, 12.0)",
		"MIST_FRONT": "vec2(17.0, 6.0)",
		"MIST_HEM": "11.0",
		"MIST_SPARES": "0.7",
		"MIST_FLASH": "0.6",  # a hit whitens it no more than this, and less where it is thin
	}
	for named: String in numbers:
		assert_string_contains(code, "%s = %s;" % [named, numbers[named]])
	var sheet: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(&"reaper", &""))
	var tone: DeepglowTone = HeroLooks.class_tone(&"reaper")
	for shown: Color in [tone.colour, tone.hot]:
		assert_gt(maxf(shown.r, maxf(shown.g, shown.b)), 0.7, "its eyes and blade are spared")
	for eye: Vector2i in sheet.eyes(&"head"):
		var colour: Color = Pictures.shown(sheet.part(&"head")).get_pixelv(eye)
		assert_true(colour.is_equal_approx(tone.hot), "(its eyes are of its hot)")

	# Always moving, by its own clock.
	var was: Variant = look.get_shader_parameter(&"mist_clock")
	_let_live(sprite, RiderBeat.EVERY + STEP)
	assert_false(_given(look, &"mist_clock", was), "it moves on")

	# The robe is whole where there is none: as its hero falls, or it is taken.
	sprite.play_death()
	_let_live(sprite, 1.0)
	assert_true(_given(look, &"mist", 0.0), "gone as it lies")
	sprite.revive()
	_let_live(sprite, 1.0)
	mist.take()
	assert_true(_given(look, &"mist", 0.0), "taken, it is not on the figure either")
	mist.give_back()
	_let_live(sprite, STEP)
	assert_true(_given(look, &"mist", 1.0), "given back, it is")
	assert_push_error_count(0)
	for class_id: StringName in [&"knight", &"druid"]:
		var other: ShaderMaterial = _alone(class_id).look.figure
		assert_true(_given(other, &"mist", null), "%s is in no mist" % class_id)


# --- R7 ------------------------------------------------------------------------


func test_r7_the_enforcer_brings_its_own_ice() -> void:
	var sprite: CharacterSprite = _alone(&"enforcer")
	var rink: EnforcerCompanion = sprite.companion as EnforcerCompanion
	assert_not_null(rink, "its ice")
	if rink == null:
		return
	_let_live(sprite, 1.0)
	var reach := Vector2(INF, -INF)
	var on: Dictionary[int, bool] = {}
	for pixel: Vector2 in rink.ice.pixels():
		assert_eq(pixel.y, 1.0, "on the floor's top row")
		reach = Vector2(minf(reach.x, pixel.x), maxf(reach.y, pixel.x))
		on[int(pixel.x)] = true
	assert_between(-reach.x, 12.0, 15.0, "15 pixels back")
	assert_between(reach.y, 16.0, 19.0, "and 19 on")
	var gaps: int = 0
	for x: int in range(-15, 20):
		if x >= -9 and x <= 13:
			assert_true(on.has(x), "whole in the middle (%d)" % x)
		elif not on.has(x):
			gaps += 1
	assert_gt(gaps, 0, "thinning at its ends")

	# The glint slides along it; the puck runs to and fro, and the stick sways with it.
	var glints: Array[float] = []
	var pucks: Array[float] = []
	var turns: Array[float] = []
	var stick: Sprite2D = sprite_part(sprite, &"weapon")
	var brightest: Color = HeroLooks.class_tone(&"enforcer").hot
	var lowest: Array[int] = [-100]
	var sink: Callable = func() -> void:
		for pixel: Vector2i in Pictures.covered_by(sprite, sprite):
			lowest[0] = maxi(lowest[0], pixel.y)
	var see: Callable = func() -> void:
		sink.call()
		for pixel: Vector2 in rink.ice.pixels():
			if rink.ice.colour_at(Vector2i(pixel)) == brightest:
				glints.append(pixel.x)
				break
		pucks.append(rink.head().x)
		turns.append(stick.rotation)
	_let_live(sprite, 6.0, see)
	var slid: Vector2 = _range_of(glints)
	assert_gt(slid.y - slid.x, 20.0, "a glint slides along the ice (%s)" % slid)
	var run: Vector2 = _range_of(pucks)
	assert_between(run.x, 7.0, 9.0, "the puck runs back (%s)" % run)
	assert_between(run.y, 15.0, 18.0, "and out")
	var middle: float = 0.0
	for turn: float in turns:
		middle += turn / turns.size()
	var together: float = 0.0
	for i: int in pucks.size():
		together += (pucks[i] - 12.0) * (turns[i] - middle)
	assert_lt(together, 0.0, "the stick's blade goes the way of the puck")
	var sway: Vector2 = _range_of(turns)
	assert_between(sway.y - sway.x, 0.05, 0.2, "a little (%s)" % sway)
	# A blow and a pose hold the stick themselves.
	for pose: StringName in [&"", &"swing"]:
		var hold: Callable = func() -> void:
			sink.call()
			sprite.hold_pose(pose)
		sprite.hold_pose(pose)
		for i: int in 8:
			sprite.play_attack(0.3, false)
			_let_live(sprite, 1.3, hold)
		assert_eq(sprite.look.pose, pose, "(as it is posed)")
	sprite.hold_pose(&"")
	assert_eq(lowest[0], 0, "its blade on the floor, never under it")

	sprite.play_walk()
	_let_live(sprite, 1.0)
	assert_eq(rink.ice.pixels().size(), 0, "no ice while it walks")
	assert_false(rink.sheds(), "nor a chip off it")
	sprite.play_idle()
	_let_live(sprite, 1.0)
	assert_gt(rink.ice.pixels().size(), 25, "and there again where it stands")
	assert_push_error_count(0)


# --- R8 ------------------------------------------------------------------------


func test_r8_the_shellbacks_eyes_go_their_own_ways() -> void:
	var sprite: CharacterSprite = _alone(&"shellback")
	var snail: ShellbackCompanion = sprite.companion as ShellbackCompanion
	assert_not_null(snail, "eyes on stalks")
	if snail == null:
		return
	assert_false(sprite_part(sprite, &"stalks").visible, "the sheet's stalks stand still, unseen")
	assert_eq(SpriteBounds.box_of(sprite).position.y, -31, "and are of its height")
	var at: Array[Array] = [[], []]
	var out: Array[Array] = [[], []]
	var looks: Array[Dictionary] = [{}, {}]
	var tone: DeepglowTone = HeroLooks.class_tone(&"shellback")
	var see: Callable = func() -> void:
		for eye: int in 2:
			at[eye].append(snail.eye_at(eye))
			out[eye].append(snail.eye_out(eye) > 0.9)
			for x: int in 2:
				var pixel := Vector2i(snail.eye_at(eye)) + Vector2i(x, 1)
				if snail.stalks[eye].colour_at(pixel) == tone.hot:
					looks[eye][x] = true
	_let_live(sprite, 60.0, see)
	var together: int = 0
	for i: int in range(20, at[0].size(), 20):
		var one: Vector2 = at[0][i] - at[0][i - 20]
		var other: Vector2 = at[1][i] - at[1][i - 20]
		together += 1 if one == other and one != Vector2.ZERO else 0
	assert_lt(together, 20, "each to its own time (%d of 180 alike)" % together)
	for eye: int in 2:
		var xs: Array[float] = []
		for place: Vector2 in at[eye]:
			xs.append(place.x)
		var sway: Vector2 = _range_of(xs)
		assert_between(sway.y - sway.x, 1.0, 5.0, "eye %d sways a pixel or so" % eye)
		var shown: Array[bool] = []
		shown.assign(out[eye])
		var most: int = 13 if eye == 0 else 11
		assert_between(_rises(shown).size(), most - 2, most, "eye %d draws in and out" % eye)
		assert_eq(looks[eye].size(), 2, "eye %d looks about" % eye)

	# A wave runs along its foot.
	var places: Dictionary[String, bool] = {}
	var wave: Callable = func() -> void:
		var lit: Array[int] = []
		for pixel: Vector2 in snail.foot.pixels():
			if snail.foot.colour_at(Vector2i(pixel)) == tone.colour:
				lit.append(int(pixel.x))
		places[str(lit)] = true
	_let_live(sprite, 1.0, wave)
	assert_between(places.size(), 6, 7, "a wave runs along its foot, six pixels long")

	# The slime behind it: 13 pixels, thinning.
	var near: int = 0
	var far: int = 0
	for pixel: Vector2 in snail.slime.pixels():
		assert_eq(pixel.y, 0.0, "on the floor")
		assert_between(pixel.x, -28.0, -15.0, "behind it, 13 pixels")
		near += 1 if pixel.x > -22.0 else 0
		far += 1 if pixel.x <= -22.0 else 0
	assert_gt(far, 0, "a trail of slime")
	assert_gt(near, far, "thinning")
	assert_push_error_count(0)


# --- R10 -----------------------------------------------------------------------


func test_r10_what_is_borrowed_comes_back() -> void:
	_fight_with(&"charmer", true)
	var drawer := BorrowingDrawer.new()
	_world.class_drawers.put(drawer)
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_sim.party.heroes[HEALER].id)
	fighter.abilities = []  # out of its skin it would take no stun
	for i: int in 30:
		_live()
	var foe: Combatant = battle.monsters[0]

	_borrow(drawer, 0.3)
	_assert_back(drawer, "its time is up")

	_borrow(drawer, 0.3)
	_world.freeze(5.0)
	_assert_back(drawer, "its time is up in a hit-stop")
	assert_gt(_world._frozen, 0.0, "(the hit-stop goes on)")
	_world._frozen = 0.0

	_borrow(drawer)
	for i: int in ClassDrawer.MOST_ACTS:
		drawer.begin(&"", SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, -5, -5), 60.0)
	_assert_back(drawer, "one act too many")
	drawer.clear()

	_borrow(drawer)
	for i: int in World.STALL_TICKS + 5:
		_sim.step()
	_assert_back(drawer, "a stall")
	assert_true(_world.catching_up(), "(a stall it was)")
	_live()

	var stun := AbilityEffect.new()
	stun.status = AbilityEffect.Status.STUNNED
	stun.seconds = 3.0
	_borrow(drawer)
	BattleStatuses.apply(battle, foe, fighter, stun, &"")
	_assert_back(drawer, "a stun")
	assert_true(_healer().held, "(stunned it is)")
	_borrow(drawer, 0.3)
	_assert_back(drawer, "its time is up in a stun")
	assert_true(_healer().held, "(stunned still)")
	BattleStatuses.end(battle, fighter, AbilityEffect.Status.STUNNED)

	_borrow(drawer)
	battle.deal(foe, fighter, 10 * fighter.max_health, false, Battle.Via.STRIKE)
	_assert_back(drawer, "a fall")
	assert_true(_healer().is_dead(), "(fallen it is)")

	# One that goes on borrowing after the fall, and ends as its hero lies.
	for i: int in 60:
		_live()
	assert_almost_eq(absf(_healer().rotation), PI / 2.0, NEAR, "(it lies on its back)")
	_borrow(drawer, 0.3, false)
	_assert_back(drawer, "its time is up as its hero lies")

	end_fight(_sim)
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	var run: Expedition = _sim.expedition
	run.travel.open[&"claypits"] = true
	_sim.set_destination(&"claypits", 1)
	_pace_frames(true)
	for i: int in LIMIT_TICKS_5_MIN:
		if run.state == Expedition.State.JOURNEYING:
			break
		_live()
	assert_eq(run.state, Expedition.State.JOURNEYING, "(the party sets out)")
	_borrow(drawer)
	_assert_back(drawer, "a change of area")
	assert_eq(_world.labyrinth_view.area, &"claypits", "(another area it is)")
	assert_push_error_count(0)


## Two who ask at once: each has what it asked for last, and it is back when neither asks.
func test_r10_two_who_ask_at_once() -> void:
	var sprite: CharacterSprite = _alone(&"enforcer")
	_let_live(sprite, 1.0)
	var puck: Node2D = (sprite.companion as EnforcerCompanion)._puck_canvas
	assert_true(puck.visible, "(its puck is there)")
	var ask: Callable = func(pose: StringName) -> void:
		sprite.companion.take()
		sprite.hold_pose(pose)
	for i: int in 10:
		ask.call(&"wind")
		ask.call(&"swing")
		_let_live(sprite, STEP)
		assert_eq(sprite.look.pose, &"swing", "the last to ask has its pose")
		assert_false(puck.visible, "and the puck is taken")
	for i: int in 10:
		ask.call(&"wind")
		_let_live(sprite, STEP)
		assert_eq(sprite.look.pose, &"wind", "one has done: the other has its own")
		assert_false(puck.visible, "and the puck is taken still")
	sprite.advance(STEP)
	assert_eq(sprite.look.pose, &"", "both have done: it is itself")
	assert_true(puck.visible, "and the puck is back")

	# Either may let go at once.
	ask.call(&"up")
	sprite.hold_pose(&"")
	sprite.companion.give_back()
	assert_eq(sprite.look.pose, &"", "let go of at once")
	assert_true(puck.visible, "given back at once")
	_let_live(sprite, 2.0 * STEP)
	assert_eq(sprite.look.pose, &"", "and it stays so")
	assert_true(puck.visible, "and there it is")


# --- R9 ------------------------------------------------------------------------


## No object and no node, in four seconds of a fight, as what hangs on each of the eight moves, nor
## as it is drawn. Lists are not counted here: the test after this one holds those.
func test_r9_nothing_is_made_in_a_fight() -> void:
	for class_id: StringName in EIGHT:
		_fight_with(class_id)
		var sprite: CharacterSprite = _healer()
		var riders: Array[Node] = WindowFigure.extras_of(sprite)
		assert_eq(sprite.companion != null, class_id != &"druid", "%s's companion" % class_id)
		for i: int in 60:
			_ride(riders)
		var nodes: int = sprite.find_children("*", "", true, false).size()
		var made: int = 0
		for i: int in 240:
			made += _ride(riders)
		assert_eq(made, 0, "%s: no object made in four seconds of a fight" % class_id)

		# The world waits, so that what a frame of the engine makes is made by drawing these.
		_world.process_mode = Node.PROCESS_MODE_DISABLED
		var canvases: Array[CanvasItem] = []
		canvases.assign(riders)
		if sprite.companion != null:
			canvases.append_array(_canvases(sprite.companion))
		var drawn: Array[int] = [0]
		for canvas: CanvasItem in canvases:
			canvas.draw.connect(func() -> void: drawn[0] += 1)
		var before: float = 0.0
		for i: int in 16:
			if i == 4:
				drawn[0] = 0
				before = Performance.get_monitor(Performance.OBJECT_COUNT)
			WindowFigure.advance_extras(riders, _frame_seconds)
			await get_tree().process_frame
		var after: float = Performance.get_monitor(Performance.OBJECT_COUNT)
		assert_eq(after, before, "%s: nor as it is drawn" % class_id)
		assert_gt(drawn[0], 5, "(%s: drawn %d times)" % [class_id, drawn[0]])
		assert_eq(
			sprite.find_children("*", "", true, false).size(), nodes, "%s: nor a node" % class_id
		)
	assert_push_error_count(0)


## What a companion draws with keeps the lists it has as it is laid anew, and all their room: an
## emptied ink, and a snake's body whose line grows and shrinks as it moves.
func test_r9_what_is_laid_anew_keeps_its_lists() -> void:
	var ink := PixelInk.new()
	for x: int in 12:
		ink.put(Vector2(x, 3), Color.RED)
	var lists: Array = [ink._lines, ink._colours]
	ink.clear()
	assert_eq(ink.pixels().size(), 0, "emptied")
	assert_eq(ink.colour_at(Vector2i(2, 3)).a, 0.0, "of all its colours")
	assert_eq([ink._lines.size(), ink._colours.size()], [24, 12], "it keeps its room")
	ink.run(Vector2(5, 7), 2, Color.BLUE)
	var two: PackedVector2Array = [Vector2(5, 7), Vector2(6, 7)]
	assert_eq(ink.pixels(), two, "laid anew it has what was put")
	assert_eq(ink.colour_at(Vector2i(6, 7)), Color.BLUE, "in its colour")
	assert_eq(ink.colour_at(Vector2i(2, 3)).a, 0.0, "and nothing of before")
	for i: int in 2:
		assert_true(is_same([ink._lines, ink._colours][i], lists[i]), "in the lists it had")

	var tone: DeepglowTone = HeroLooks.class_tone(&"charmer")
	var tube := PixelTube.new(20, 1, 6, 12)
	tube.paint(tone, Color.GRAY, Color.WHITE)
	var line_list: PackedVector2Array = tube._lines
	for length: int in [18, 4, 9, 15]:
		var line: PackedVector2Array = [Vector2(2, 5), Vector2(2 + length - 1, 5)]
		tube.lay(line)
		var pixels: PackedVector2Array = tube.pixels()
		var wanted: int = length + 2 * mini(length, 6) + 2 * mini(length, 12)
		assert_eq(pixels.size(), wanted, "%d long: with its sides" % length)
		assert_eq(pixels[-1], Vector2(2 + length - 1, 5), "%d long: to its last pixel" % length)
		var beyond := Vector2i(2 + length + 1, 5)  # past the side of its last pixel
		assert_eq(tube.colour_at(beyond).a, 0.0, "%d long: no further" % length)
		assert_true(is_same(tube._lines, line_list), "%d long: in the list it had" % length)
		assert_eq(tube._lines.size(), 40, "%d long: with all its room" % length)
		for side: int in PixelTube.SIDES.size():
			var row: PackedColorArray = tube._colours[tube.step][side]
			var said: String = "%d long: side %d goes with its colours, uncut" % [length, side]
			assert_eq(tube._sides[side].size(), 2 * row.size(), said)


# --- R11 -----------------------------------------------------------------------


## Each sits on the floor, its own body and not what it holds: as low as the starters, that is with
## as much of its height left.
func test_r11_all_can_sit() -> void:
	var kept := Vector2(INF, -INF)
	for class_id: StringName in STARTERS + EIGHT:
		CharacterSprite._created = 0  # each at the same moment of its breath
		var sprite: CharacterSprite = _alone(class_id)
		_let_live(sprite, 0.5)
		var stood: Vector2i = _rows_of(sprite)
		assert_eq(stood.y, 0, "(%s stands on the floor)" % class_id)
		sprite.sitting = true
		_let_live(sprite, 0.5)
		assert_eq(sprite.seat.shown(), 1.0, "(%s sits)" % class_id)
		var sat: Vector2i = _rows_of(sprite)
		assert_eq(sat.y, 1, "%s: on the floor's own top row" % class_id)
		assert_lte(_rows_of(sprite, &"").y, 1, "%s: nor is what it holds under it" % class_id)
		var share: float = float(sat.y - sat.x) / (stood.y - stood.x)
		if class_id in STARTERS:
			kept = Vector2(minf(kept.x, share), maxf(kept.y, share))
		else:
			assert_between(share, kept.x - 0.05, kept.y + 0.05, "%s: as low as they" % class_id)
		var held: float = sprite_part(sprite, &"weapon").rotation
		if class_id in HOLD_ON:
			assert_almost_eq(held, 0.0, 0.05, "%s holds on to it as it stands" % class_id)
		else:
			assert_lt(held, -1.0, "%s lays it down behind it" % class_id)
