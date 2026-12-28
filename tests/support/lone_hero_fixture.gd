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


## The world's sprite of the healer.
func _healer() -> CharacterSprite:
	return _world.character(_sim.party.heroes[HEALER].id)


## A frame of play, the healer's life moved on after it as its own _process would.
func _live(stepping: bool = true) -> void:
	_play_frame(stepping)
	_life_of(_healer()).advance(_frame_seconds)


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
