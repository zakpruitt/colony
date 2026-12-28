extends PlayFixture
## Spec 405: what makes each of the eight new heroes alive as it stands: its companion, and the
## small things that move by the clock. Headless Godot draws nothing, so these read what each
## companion would draw and where. A lone sprite here processes nothing by itself: each frame poses
## it and moves its life on by hand, as the world and the life's own _process do.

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
## The place of the healer in the party's four, and a colourway to put on a hero.
const HEALER: int = 3
const COLOURWAY: StringName = &"bard_seafoam"
## Where a lone sprite stands, its feet on this row.
const SPOT: Vector2 = Vector2(200, 160)
## Room for floating-point error, in pixels.
const NEAR: float = 0.001

# --- Helpers -------------------------------------------------------------------


## A hero of [param class_id] standing alone at SPOT, facing right, processing nothing by itself.
func _alone(class_id: StringName) -> CharacterSprite:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	sprite.set_process(false)
	holder.add_child(sprite)
	sprite.position = SPOT
	for node: Node in WindowFigure.extras_of(sprite):
		node.set_process(false)
	return sprite


## [param seconds] of frames of [param sprite]: posed, and its life moved on; [param each], when
## given, is called after each.
static func _let_live(sprite: CharacterSprite, seconds: float, each: Callable = Callable()) -> void:
	for i: int in roundi(seconds / STEP):
		sprite.advance(STEP)
		_life_of(sprite).advance(STEP)
		if each.is_valid():
			each.call()


static func _life_of(sprite: CharacterSprite) -> HeroLife:
	return sprite.get_node("Mirror/Life") as HeroLife


## The classes with a companion: those with a script of their own for it.
static func _with_companions() -> Array[StringName]:
	var found: Array[StringName] = []
	for class_id: StringName in TODAY + EIGHT:
		if ResourceLoader.exists("%s/%s_companion.gd" % [HeroCompanion.DIR, class_id]):
			found.append(class_id)
	return found


## Every canvas [param companion] draws on, and none that is a [Sprite2D].
func _canvases(companion: HeroCompanion) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = [companion]
	if companion.front != null:
		found.append(companion.front)
	for canvas: CanvasItem in found.duplicate():
		for child: Node in canvas.find_children("*", "CanvasItem", true, false):
			found.append(child as CanvasItem)
	for canvas: CanvasItem in found:
		assert_false(canvas is Sprite2D, "%s is no part of the figure" % canvas.name)
	return found


## Whether [param look]'s [param parameter] was last given [param value].
static func _given(look: ShaderMaterial, parameter: StringName, value: Variant) -> bool:
	var held: Variant = look.get_shader_parameter(parameter) if look != null else null
	return held == value


## Whether [param first] and [param second] hold the same colours.
static func _same_tone(first: DeepglowTone, second: DeepglowTone) -> bool:
	if first == null or second == null:
		return false
	return first.colour == second.colour and first.hot == second.hot and first.dim == second.dim


## A simulation whose healer is a hero of [param class_id], at the start of a long fight, its world
## shown.
func _fight_with(class_id: StringName) -> void:
	if not Content.hero_class_ids().has(class_id):
		add_class_like(&"cleric", class_id, "Stand-in").looks_like = &""
	var sim := Simulation.new(1)
	stand_in(sim.party, class_id, HEALER)
	to_a_long_fight(sim)
	_show(sim)


## The world's sprite of the healer.
func _healer() -> CharacterSprite:
	return _world.character(_sim.party.heroes[HEALER].id)


## A frame of play, the healer's life moved on after it as its own _process would.
func _live(stepping: bool = true) -> void:
	_play_frame(stepping)
	_life_of(_healer()).advance(_frame_seconds)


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
		_let_live(sprite, 0.5)
		for canvas: CanvasItem in canvases:
			assert_false(canvas.is_visible_in_tree(), "%s: %s is gone" % [class_id, canvas.name])
		companion.give_back()
		for canvas: CanvasItem in canvases:
			assert_true(canvas.is_visible_in_tree(), "%s: %s is back" % [class_id, canvas.name])

		# It lies down as its hero falls, and is up again with it.
		assert_false(companion.down, "%s stands" % class_id)
		sprite.play_death()
		_let_live(sprite, 0.1)
		assert_true(companion.down, "%s: down with its hero" % class_id)
		sprite.revive()
		_let_live(sprite, 0.1)
		assert_false(companion.down, "%s: up with it" % class_id)


## The lamb is no part of its hero's bounds, though it is one of the sheet's.
func test_r3_it_is_outside_the_bounds() -> void:
	var sprite: CharacterSprite = _alone(&"shepherd")
	var sheet: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(&"shepherd", &""))
	var body := Rect2i()
	for part_name: String in sheet.part_names:
		if part_name == "pet":
			continue
		var box: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		box.position -= sheet.pivot
		body = box if body.size == Vector2i.ZERO else body.merge(box)
	assert_eq(SpriteBounds.box_of(sprite), body, "the shepherd's own pixels alone")
	assert_lt(sprite.companion.place().x, SPOT.x - 6.0, "and the lamb is behind it")
	var parts: Array[Sprite2D] = SpriteBounds.parts_of(sprite)
	assert_eq(parts.size(), sheet.part_names.size(), "a node for each part of the sheet")


## In the world: it falls and rises with its hero, keeping to the floor, and a stall moves nothing.
func test_r3_down_and_up_with_its_hero() -> void:
	_fight_with(&"shepherd")
	for i: int in 30:
		_live()
	var sprite: CharacterSprite = _healer()
	var companion: HeroCompanion = sprite.companion
	assert_not_null(companion, "the world's shepherd has its lamb")
	if companion == null:
		return

	# A stall: it stands still, whatever the frame's length.
	var before: float = companion.clock
	for i: int in World.STALL_TICKS + 5:
		_sim.step()
	_world.sync(STEP)
	assert_true(_world.catching_up(), "a stalled frame")
	_life_of(sprite).advance(STEP)
	assert_eq(companion.clock, before, "nothing of it moved on")
	_live()
	assert_gt(companion.clock, before, "and then it does again")

	assert_false(companion.down, "up beside its hero")
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = 0
	assert_true(_play_until(SimEvent.Kind.PARTY_WIPED), "the party falls")
	var feet: Vector2 = _world.feet_position(_sim.party.heroes[HEALER].id)
	for i: int in 60:
		_live()
	assert_almost_eq(absf(sprite.rotation), PI / 2.0, NEAR, "its hero lies on its back")
	assert_true(companion.down, "and it lies too")
	var drawn: Transform2D = _world.global_transform.affine_inverse() * companion.global_transform
	assert_almost_eq(drawn.get_rotation(), 0.0, NEAR, "upright, not turned with its hero")
	assert_almost_eq(drawn.origin.y, feet.y + World.FEET_LIFT.y, NEAR, "on the same floor")
	assert_true(_play_until(SimEvent.Kind.PARTY_REVIVED), "the party is revived")
	var rose: bool = false
	for i: int in 120:
		_live()
		if companion.down:
			continue
		rose = rose or absf(sprite.rotation) > 0.1
	assert_true(rose, "it is up before its hero stands straight")
	assert_false(companion.down, "and stands")
	assert_eq(sprite.rotation, 0.0, "beside its hero, on its feet")
	assert_eq(companion.transform, Transform2D.IDENTITY, "where the figure stands")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_lamb_on_its_own_legs() -> void:
	var sprite: CharacterSprite = _alone(&"shepherd")
	var lamb: ShepherdCompanion = sprite.companion as ShepherdCompanion
	assert_not_null(lamb, "a lamb")
	if lamb == null:
		return
	assert_lt(lamb.place().x, SPOT.x - 6.0, "it stands behind its hero")
	assert_gt(lamb.place().y, SPOT.y - 6.0, "low by the floor")

	# Standing: two hops in a row, every 5 seconds.
	var hops: Array[float] = []
	var seconds: Array[float] = [0.0]
	var up: Array[bool] = [false]
	var watch: Callable = func() -> void:
		seconds[0] += STEP
		assert_gte(lamb.lift, 0.0, "never under the floor")
		if lamb.lift > 0.0 and not up[0]:
			hops.append(seconds[0])
		up[0] = lamb.lift > 0.0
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

	# Still again, it stands; fallen, it lies.
	sprite.play_idle()
	_let_live(sprite, 1.0)
	assert_eq(lamb.stance, ShepherdCompanion.Stance.STANDING, "it stands")
	sprite.play_death()
	_let_live(sprite, 0.3)
	assert_eq(lamb.stance, ShepherdCompanion.Stance.LYING, "it lies down")
	assert_eq(lamb.lift, 0.0, "on the floor")
	sprite.revive()
	_let_live(sprite, 0.2)
	assert_eq(lamb.stance, ShepherdCompanion.Stance.STANDING, "and gets up")
