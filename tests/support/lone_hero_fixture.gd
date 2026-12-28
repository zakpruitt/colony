class_name LoneHeroFixture
extends PlayFixture
## A test that watches one hero live: alone in the test's tree ([method _alone]), each of its frames
## played by hand as the world and the life's own _process play them ([method _let_live]), or as the
## healer of a party in a long fight ([method _fight_with]). It reads what the hero's companion and
## extras would draw, and where: headless Godot draws nothing.

## The place of the healer in the party's four.
const HEALER: int = 3
## Where a lone sprite stands, its feet on this row.
const SPOT: Vector2 = Vector2(200, 160)
## Room for floating-point error, in pixels.
const NEAR: float = 0.001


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


## A simulation whose healer is a hero of [param class_id], at the start of a long fight, its world
## shown, and the marks of its statuses with it if [param with_effects].
func _fight_with(class_id: StringName, with_effects: bool = false) -> void:
	var sim := Simulation.new(1)
	stand_in(sim.party, class_id, HEALER)
	to_a_long_fight(sim)
	_show(sim, with_effects)


## The same, of a party of [param classes], one for each of its four places.
func _fight_of(classes: Array[StringName]) -> void:
	var sim := Simulation.new(1)
	for place: int in classes.size():
		stand_in(sim.party, classes[place], place)
	to_a_long_fight(sim)
	_show(sim)


## The world's sprite of the hero in place [param place] of the party's four.
func _sprite_at(place: int) -> CharacterSprite:
	return _world.character(_sim.party.heroes[place].id)


## The world's sprite of the healer.
func _healer() -> CharacterSprite:
	return _sprite_at(HEALER)


## A frame of play, each hero's life moved on after it as its own _process would.
func _live(stepping: bool = true) -> void:
	_play_frame(stepping)
	for place: int in _sim.party.heroes.size():
		_life_of(_sprite_at(place)).advance(_frame_seconds)


## A frame of play, then [param riders] moved on and asked for their drawing as they are in the
## game; returns how many objects that made.
func _ride(riders: Array[Node]) -> int:
	_play_frame(true)
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	WindowFigure.advance_extras(riders, _frame_seconds)
	return int(Performance.get_monitor(Performance.OBJECT_COUNT) - before)


## Has [param drawer] borrow the healer's companion and its pose for [param seconds] game seconds,
## and asserts that it has them for as long as it asks: the companion alone, when [param stands] is
## false.
func _borrow(drawer: BorrowingDrawer, seconds: float = 600.0, stands: bool = true) -> void:
	var id: int = _sim.party.heroes[HEALER].id
	var began := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, id, id)
	drawer.begin(&"play", began, seconds)
	for i: int in 3:
		_live()
		var sprite: CharacterSprite = _healer()
		assert_true(sprite.companion.taken, "(its companion is borrowed)")
		if stands:
			assert_eq(sprite.look.pose, &"play", "(and it holds a pose)")


## Plays on until [param drawer] borrows nothing for the healer, and asserts that it has the
## companion until then, and that in that very frame the companion is there and the hero is drawn as
## itself: [param what] is what ended it.
func _assert_back(drawer: BorrowingDrawer, what: String) -> void:
	var id: int = _sim.party.heroes[HEALER].id
	var asks: Callable = func(act: ClassDrawer.Act) -> bool: return act.source == id
	var missed: int = 0
	for i: int in 2000:
		_live()
		if not drawer.acts().any(asks):
			break
		missed += 0 if _healer().companion.taken else 1
	assert_false(drawer.acts().any(asks), "(%s: that ends it)" % what)
	assert_eq(missed, 0, "%s: borrowed until then" % what)
	var sprite: CharacterSprite = _healer()
	assert_false(sprite.companion.taken, "%s: its companion is back" % what)
	assert_eq(sprite.look.pose, &"", "%s: and so is its own figure" % what)


## How many pieces of each of [param kinds] the extras of [param sprite] start in [param seconds].
static func _count_starts(
	sprite: CharacterSprite, kinds: Array[StringName], seconds: float
) -> Array[int]:
	var sparks := sprite.get_node_or_null("Sparks") as HeroSparks
	for i: int in roundi(seconds / STEP):
		sprite.advance(STEP)
		_life_of(sprite).advance(STEP)
		if sparks != null:
			sparks.advance(STEP)
	var found: Array[int] = []
	for kind: StringName in kinds:
		found.append(sparks.started(kind) if sparks != null else 0)
	return found


## What a fallen hero trails lies on the floor it lies on, and so does the lamb, upright.
func _assert_on_the_floor(class_id: StringName, place: int) -> void:
	var sprite: CharacterSprite = _sprite_at(place)
	var feet: Vector2 = _world.feet_position(_sim.party.heroes[place].id)
	var trail: PackedVector2Array = []
	if class_id == &"charmer":
		trail = (sprite.companion as CharmerCompanion).tail.pixels()
	else:
		for i: int in 60:
			sprite.look.ribbon.step(STEP)
		trail = sprite.look.ribbon.pixels()
	var lowest: float = -INF
	for pixel: Vector2 in trail:
		lowest = maxf(lowest, pixel.y)
	assert_between(lowest, feet.y - 3.0, feet.y, "%s: what it trails lies too" % class_id)
	if class_id == &"shepherd":
		var lamb: HeroCompanion = sprite.companion
		var drawn: Transform2D = _world.global_transform.affine_inverse() * lamb.global_transform
		assert_almost_eq(drawn.get_rotation(), 0.0, NEAR, "the lamb is not turned with its hero")
		assert_almost_eq(drawn.origin.y, feet.y + World.FEET_LIFT.y, NEAR, "on the same floor")


## Notes in [param strays], by the canvases' names, how far what each canvas of [param sparks] shows
## has gone in the world since it drew it, at the most: the canvas of the loose pieces comes last.
func _note_strays(sparks: HeroSparks, strays: Dictionary[StringName, float]) -> void:
	var home: Node2D = sparks.get_parent().get_parent() as Node2D
	var canvases: Array[Node2D] = [sparks]
	canvases.assign([sparks] + sparks.find_children("*", "Node2D", true, false))
	for canvas: Node2D in canvases:
		var lies: Callable = func() -> Vector2:
			return (home.global_transform.affine_inverse() * canvas.global_transform).origin
		if not canvas.has_meta(&"drawn_at"):
			canvas.set_meta(&"drawn_at", lies.call())
			canvas.draw.connect(func() -> void: canvas.set_meta(&"drawn_at", lies.call()))
		var at: Vector2 = lies.call()
		var drawn_at: Vector2 = canvas.get_meta(&"drawn_at")
		var most: float = strays.get(canvas.name, 0.0)
		strays[canvas.name] = maxf(most, at.distance_to(drawn_at))


## The highest and the lowest row that [param sprite] covers, from its feet's: its figure but for
## part [param without].
func _rows_of(sprite: CharacterSprite, without: StringName = &"weapon") -> Vector2i:
	var found := Vector2i(1000, -1000)
	for pixel: Vector2i in Pictures.covered_by(sprite, sprite.get_parent() as Node2D, without):
		var row: int = pixel.y - int(SPOT.y)
		found = Vector2i(mini(found.x, row), maxi(found.y, row))
	return found


## Every canvas [param companion] draws on, and none that is a [Sprite2D].
func _canvases(companion: HeroCompanion) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = [companion]
	found.append_array(companion._canvases)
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


## The rows, from the highest up to the lowest, that [param pixels] are on in column [param x].
static func _rows_at(pixels: PackedVector2Array, x: int) -> Array[int]:
	var found: Array[int] = []
	for pixel: Vector2 in pixels:
		if int(pixel.x) == x and not found.has(int(pixel.y)):
			found.append(int(pixel.y))
	found.sort()
	return found


## The least and the most of [param values], as x and y.
static func _range_of(values: Array[float]) -> Vector2:
	var found := Vector2(INF, -INF)
	for value: float in values:
		found = Vector2(minf(found.x, value), maxf(found.y, value))
	return found


static func _mean_of(values: Array[float]) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / maxi(values.size(), 1)


## The seconds, of [param step] each, at which [param states] goes from false to true.
static func _rises(states: Array[bool], step: float = STEP) -> Array[float]:
	var found: Array[float] = []
	for i: int in range(1, states.size()):
		if states[i] and not states[i - 1]:
			found.append(i * step)
	return found
