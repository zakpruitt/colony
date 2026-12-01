class_name ClassDrawer
extends Node2D
## The looks of one class's abilities, drawn in whole world pixels in the class's three Deepglow
## colours and white. A class's drawer says which abilities it draws ([method abilities]); for
## those, and only those, [ClassDrawers] tells it of the wind-up beginning ([method _started]),
## the use ([method _used]), each later landing with the effect that landed ([method _landed]) and
## each blow or heal credited to the ability ([method _struck]). Nothing else draws those
## abilities.
##
## What it shows is made of acts and sparks. An act is one thing happening (a cut, a column, a
## patch on the floor): it has a place, an age and a life, and the class draws it from its age
## ([method _draw_act]) and may shed sparks from it as it ages ([method _tick]). A spark is a
## single pixel that flies, falls and bounces on the fight's floor. Nothing is faded but by
## going: a piece ends, blinks out or shrinks, never turns translucent. At most
## [constant MOST_ACTS] acts and [constant MOST_SPARKS] sparks: one more ends the oldest. Acts
## age and sparks fly at the game's speed ([member World.speed]).
##
## A child of the [World] beside [member World.effects_layer], at its absolute z and on the glow's
## layer. The world advances it after each sync's events; with nothing live it does not redraw.
## A class's look of a new ability is a function in its class's drawer.

const MOST_ACTS: int = 24
const MOST_SPARKS: int = 160
## What a spark keeps of its speed across the floor as it bounces.
const SPARK_GRIP: float = 0.7
## A colour that [method px_crescent]'s colour callable returns to leave a pixel out.
const NONE: Color = Color(0, 0, 0, 0)
## The floats of one quad in [member _quads]: a 2D transform's rows (its width, 0, 0, left; 0,
## its height, 0, top), then its colour.
const QUAD_FLOATS: int = 12
## The quads the buffers first hold; they double as a redraw paints more.
const FIRST_QUADS: int = 256


## One thing a drawer shows happening.
class Act:
	extends RefCounted
	var ability_id: StringName = &""
	## The drawer's own name for what this is.
	var look: StringName = &""
	## Fighter ids; -1 for none.
	var source: int = -1
	var target: int = -1
	## World pixels.
	var from: Vector2 = Vector2.ZERO
	var at: Vector2 = Vector2.ZERO
	## Pixels; 0 for one aimed at a fighter.
	var reach: float = 0.0
	## 1 toward the enemy side, -1 away.
	var facing: float = 1.0
	## Game seconds it has been showing, and that it shows for.
	var age: float = 0.0
	var life: float = 0.0
	## For an act that lasts as long as a patch, the simulation tick it ends on; -1 otherwise.
	var end_tick: int = -1
	## Steady randomness for this act.
	var salt: int = 0


## The quad every drawer paints a pixel with, made once.
static var _unit: ArrayMesh

## How many times it has asked to be redrawn: a still drawer does not.
var redraws: int = 0
## With it on, each drawing notes every pixel it puts, by place ([member recorded]): for tests.
var recording: bool = false
var recorded: Dictionary[Vector2i, Color] = {}

var _world: World
var _tone: DeepglowTone
var _rng := RandomNumberGenerator.new()
var _acts: Array[Act] = []
## The acts begun in each fighter's wind-up whose use has not come yet, by fighter id.
var _winding: Dictionary[int, Array] = {}
var _drawn: Dictionary[StringName, int] = {}
## The sparks, in packed arrays made once: place, velocity, colour, age, life, gravity, what a
## bounce keeps of the fall, and the floor's pixel row.
var _spark_at := PackedVector2Array()
var _spark_velocity := PackedVector2Array()
var _spark_colour := PackedColorArray()
var _spark_age := PackedFloat32Array()
var _spark_life := PackedFloat32Array()
var _spark_gravity := PackedFloat32Array()
var _spark_bounce := PackedFloat32Array()
var _spark_floor := PackedFloat32Array()
## The pixels of each crescent shape drawn, by its measures, worked out once: offsets from the
## centre, and each pixel's share along the sweep (x) and across the band (y).
var _crescents: Dictionary[Vector4, Array] = {}
## What a redraw paints: a quad of the unit square for each pixel or rectangle, in the order
## painted, handed to the engine together as the redraw ends ([method _paint]). Made once and
## grown, never made again. A pixel's quad writes only its place and colour: every quad's size is
## 1 by 1 but a rectangle's, which [member _sized] notes to be set back.
var _quads := PackedFloat32Array()
var _painted: int = 0
var _sized := PackedInt32Array()
var _sized_count: int = 0
var _multimesh: MultiMesh
## The engine calls the last redraw made: for tests.
var _commands: int = 0


## Call once: the drawer stands beside [param world]'s effects layer from then on.
func setup(world: World) -> void:
	_world = world
	name = "%sDrawer" % String(class_id()).to_pascal_case()
	z_index = World.EFFECTS_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	_rng.seed = hash(class_id())


# --- Overridden by each class -------------------------------------------------


## The class whose abilities this draws.
func class_id() -> StringName:
	return &""


## The abilities this draws.
func abilities() -> Array[StringName]:
	return []


## An ability's wind-up begins ([param ability] as its user holds it).
func _started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## An ability is used ([param ability] as its user holds it).
func _used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## An effect that comes later has landed: [param effect] is the effect, an augment's counted as
## [LaterLayout] counts them.
func _landed(_event: SimEvent, _effect: AbilityEffect) -> void:
	pass


## A blow or heal ([param event], a HIT or HEALED) was credited to [param ability_id].
func _struck(_event: SimEvent, _ability_id: StringName) -> void:
	pass


## [param act] has aged by [param delta] game seconds: the sparks it sheds.
func _tick(_act: Act, _delta: float) -> void:
	pass


## Draws [param act] as it is at its age, with the px functions.
func _draw_act(_act: Act) -> void:
	pass


# --- For the class's code -----------------------------------------------------


## The class's three Deepglow colours.
func tone() -> DeepglowTone:
	if _tone == null:
		_tone = Deepglow.of_class(class_id())
	return _tone


## Begins an act named [param look] for [param event], lasting [param life] game seconds: from
## its user's feet, at its target's feet (a later landing's: its place on the fight's floor),
## facing from one to the other. One past [constant MOST_ACTS] ends the oldest.
func begin(look: StringName, event: SimEvent, life: float) -> Act:
	var act := Act.new()
	act.ability_id = event.ability_id
	act.look = look
	act.source = event.source_id
	act.life = life
	act.salt = _rng.randi()
	var later: bool = event.kind in [SimEvent.Kind.EFFECT_LAID, SimEvent.Kind.EFFECT_LANDED]
	act.target = -1 if later else event.target_id
	var user: CharacterSprite = _world.character(event.source_id)
	act.from = user.position if user != null else Vector2.ZERO
	if later:
		act.at = Vector2(event.x * World.TILE, _floor())
	else:
		var aimed: CharacterSprite = _world.character(event.target_id)
		act.at = aimed.position if aimed != null else act.from
	if act.at.x != act.from.x:
		act.facing = signf(act.at.x - act.from.x)
	else:
		act.facing = 1.0 if event.source_id < Expedition.FIRST_MONSTER_ID else -1.0
	if _acts.size() >= MOST_ACTS:
		_acts.remove_at(0)
	_acts.append(act)
	_drawn[act.ability_id] = _drawn.get(act.ability_id, 0) + 1
	if event.kind == SimEvent.Kind.ABILITY_STARTED:
		var winding: Array = _winding.get(act.source, [])
		winding.append(act)
		_winding[act.source] = winding
	_redraw()
	return act


## Sends a spark from [param at] at [param velocity] (pixels a second) in [param colour] for
## [param life] game seconds, falling by [param gravity] (negative lifts it) and keeping
## [param bounce] of its fall as it meets the fight's floor. One past [constant MOST_SPARKS] ends
## the oldest.
func spark(
	at: Vector2,
	velocity: Vector2,
	colour: Color,
	life: float,
	gravity: float = 0.0,
	bounce: float = 0.0
) -> void:
	if _spark_at.size() >= MOST_SPARKS:
		_drop_spark(0)
	_spark_at.append(at)
	_spark_velocity.append(velocity)
	_spark_colour.append(colour)
	_spark_age.append(0.0)
	_spark_life.append(life)
	_spark_gravity.append(gravity)
	_spark_bounce.append(bounce)
	_spark_floor.append(_floor() - 1.0)
	_redraw()


## Puts one pixel of [param colour] at [param at], rounded to the whole pixel.
func px(at: Vector2, colour: Color) -> void:
	# The body of _put, written again: a call a pixel is most of what a pixel costs.
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var index: int = _painted * QUAD_FLOATS
	if index == _quads.size():
		_grow()
	_quads[index + 3] = x
	_quads[index + 7] = y
	_quads[index + 8] = colour.r
	_quads[index + 9] = colour.g
	_quads[index + 10] = colour.b
	_quads[index + 11] = colour.a
	_painted += 1
	if recording:
		recorded[Vector2i(x, y)] = colour


## Fills [param rect] with [param colour].
func px_rect(rect: Rect2i, colour: Color) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var index: int = _painted * QUAD_FLOATS
	if index == _quads.size():
		_grow()
	if _sized_count == _sized.size():
		_sized.resize(maxi(_sized.size() * 2, 16))
	_sized[_sized_count] = index
	_sized_count += 1
	_quads[index] = rect.size.x
	_quads[index + 3] = rect.position.x
	_quads[index + 5] = rect.size.y
	_quads[index + 7] = rect.position.y
	_quads[index + 8] = colour.r
	_quads[index + 9] = colour.g
	_quads[index + 10] = colour.b
	_quads[index + 11] = colour.a
	_painted += 1
	if recording:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				recorded[Vector2i(x, y)] = colour


## A line of whole pixels from [param from] to [param to].
func px_line(from: Vector2, to: Vector2, colour: Color) -> void:
	var steps: int = maxi(roundi(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	for i: int in steps + 1:
		var at: Vector2 = from.lerp(to, float(i) / steps)
		_put(roundi(at.x), roundi(at.y), colour)


## A ring of whole pixels about [param centre], [param radius] across and down.
func px_ring(centre: Vector2, radius: Vector2, colour: Color) -> void:
	var count: int = ceili((radius.x + radius.y) * 4.0) + 4
	for i: int in count:
		var angle: float = TAU * i / count
		var at: Vector2 = centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y)
		_put(roundi(at.x), roundi(at.y), colour)


## A crescent about [param centre] between radii [param inner] and [param outer], swept from
## [param from_degrees] to [param to_degrees] (0 straight up, growing clockwise; a sweep to a
## smaller angle goes the other way round). [param colour] is called with each pixel's share
## along the sweep (0 at its start, 1 at its end), its share across the band (0 inside, 1
## outside) and its place, and returns its colour, or [constant NONE] to leave it out. The
## shape's pixels are worked out once.
func px_crescent(
	centre: Vector2,
	inner: float,
	outer: float,
	from_degrees: float,
	to_degrees: float,
	colour: Callable
) -> void:
	var shape: Array = _crescent(inner, outer, from_degrees, to_degrees)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var x: int = roundi(centre.x)
	var y: int = roundi(centre.y)
	for i: int in offsets.size():
		var share: Vector2 = shares[i]
		var place := Vector2i(x + int(offsets[i].x), y + int(offsets[i].y))
		var each: Color = colour.call(share.x, share.y, place)
		if each.a > 0.0:
			_put(place.x, place.y, each)


# --- For tests and the world --------------------------------------------------


## The acts showing, oldest first.
func acts() -> Array[Act]:
	return _acts.duplicate()


## How many sparks are flying.
func sparks() -> int:
	return _spark_at.size()


## How many acts have been begun for [param ability_id] since the drawer was made.
func drawn(ability_id: StringName) -> int:
	return _drawn.get(ability_id, 0)


## Ages every act and moves every spark on by [param delta] real seconds at the game's speed;
## with [param catching_up] (a stall) clears everything at once. The world calls it after each
## sync's events.
func advance(delta: float, catching_up: bool) -> void:
	if catching_up:
		clear()
		return
	if _acts.is_empty() and _spark_at.is_empty():
		return
	var step: float = delta * maxi(_world.speed, 1)
	var now: int = _world.simulation.tick
	var kept: int = 0
	for act: Act in _acts:
		act.age += step
		var over: bool = now >= act.end_tick if act.end_tick >= 0 else act.age >= act.life
		if over:
			continue
		_tick(act, step)
		_acts[kept] = act
		kept += 1
	_acts.resize(kept)
	_fly_sparks(step)
	_redraw()  # once more as the last goes, to clear


## Ends every act and spark.
func clear() -> void:
	_winding.clear()
	if _acts.is_empty() and _spark_at.is_empty():
		return
	_acts.clear()
	_fly_sparks(INF)  # every spark's life is over
	_redraw()


## Fighter [param id] has died or been stunned: what it began in a wind-up whose use has not come
## ends.
func lost(id: int) -> void:
	var winding: Array = _winding.get(id, [])
	_winding.erase(id)
	if winding.is_empty():
		return
	for act: Act in winding:
		_acts.erase(act)
	_redraw()


## The fight is over: what waited on it ends (an act begun in a wind-up, one that lasts as long as
## a patch); a cut already begun and the sparks play out.
func fight_over() -> void:
	var ending: Array[Act] = []
	for act: Act in _acts:
		if act.end_tick >= 0:
			ending.append(act)
	for winding: Array in _winding.values():
		for act: Act in winding:
			ending.append(act)
	_winding.clear()
	if ending.is_empty():
		return
	for act: Act in ending:
		_acts.erase(act)
	_redraw()


## Fighter [param id] has used an ability: what it began in its wind-up is its use's now.
func used_by(id: int) -> void:
	_winding.erase(id)


# --- Inside -------------------------------------------------------------------


func _fly_sparks(delta: float) -> void:
	var kept: int = 0
	for i: int in _spark_at.size():
		var age: float = _spark_age[i] + delta
		if age >= _spark_life[i]:
			continue
		var velocity: Vector2 = _spark_velocity[i]
		velocity.y += _spark_gravity[i] * delta
		var at: Vector2 = _spark_at[i] + velocity * delta
		if at.y > _spark_floor[i] and velocity.y > 0.0:
			at.y = _spark_floor[i]
			velocity.y = -velocity.y * _spark_bounce[i]
			velocity.x *= SPARK_GRIP
		_spark_at[kept] = at
		_spark_velocity[kept] = velocity
		_spark_colour[kept] = _spark_colour[i]
		_spark_age[kept] = age
		_spark_life[kept] = _spark_life[i]
		_spark_gravity[kept] = _spark_gravity[i]
		_spark_bounce[kept] = _spark_bounce[i]
		_spark_floor[kept] = _spark_floor[i]
		kept += 1
	_spark_at.resize(kept)
	_spark_velocity.resize(kept)
	_spark_colour.resize(kept)
	_spark_age.resize(kept)
	_spark_life.resize(kept)
	_spark_gravity.resize(kept)
	_spark_bounce.resize(kept)
	_spark_floor.resize(kept)


func _drop_spark(index: int) -> void:
	_spark_at.remove_at(index)
	_spark_velocity.remove_at(index)
	_spark_colour.remove_at(index)
	_spark_age.remove_at(index)
	_spark_life.remove_at(index)
	_spark_gravity.remove_at(index)
	_spark_bounce.remove_at(index)
	_spark_floor.remove_at(index)


## The pixel row of the fight's floor.
func _floor() -> float:
	return WorldPlaces.fight_line(_world.simulation.expedition)


## The pixels of a crescent's shape, made the first time it is asked for.
func _crescent(inner: float, outer: float, from_degrees: float, to_degrees: float) -> Array:
	var key := Vector4(inner, outer, from_degrees, to_degrees)
	if _crescents.has(key):
		return _crescents[key]
	var offsets := PackedVector2Array()
	var shares := PackedVector2Array()
	var span: float = absf(to_degrees - from_degrees)
	var turn: float = signf(to_degrees - from_degrees)
	var most: int = ceili(outer) + 1
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var distance: float = sqrt(float(x * x + y * y))
			if distance < inner or distance > outer or span <= 0.0:
				continue
			var angle: float = rad_to_deg(atan2(float(x), float(-y)))
			var along: float = fposmod((angle - from_degrees) * turn, 360.0)
			if along > span:
				continue
			offsets.append(Vector2(x, y))
			shares.append(Vector2(along / span, (distance - inner) / maxf(outer - inner, 0.001)))
	var shape: Array = [offsets, shares]
	_crescents[key] = shape
	return shape


## Puts one pixel of [param colour] at whole pixel ([param x], [param y]).
func _put(x: int, y: int, colour: Color) -> void:
	var index: int = _painted * QUAD_FLOATS
	if index == _quads.size():
		_grow()
	_quads[index + 3] = x
	_quads[index + 7] = y
	_quads[index + 8] = colour.r
	_quads[index + 9] = colour.g
	_quads[index + 10] = colour.b
	_quads[index + 11] = colour.a
	_painted += 1
	if recording:
		recorded[Vector2i(x, y)] = colour


## Doubles the quads [member _quads] holds, each new one 1 by 1.
func _grow() -> void:
	var had: int = _quads.size() / QUAD_FLOATS
	var most: int = maxi(had * 2, FIRST_QUADS)
	_quads.resize(most * QUAD_FLOATS)
	for quad: int in range(had, most):
		_quads[quad * QUAD_FLOATS] = 1.0
		_quads[quad * QUAD_FLOATS + 5] = 1.0
	if _multimesh == null:
		_multimesh = MultiMesh.new()
		_multimesh.transform_format = MultiMesh.TRANSFORM_2D
		_multimesh.use_colors = true
		_multimesh.mesh = _unit_square()
	_multimesh.instance_count = most


## The quad every pixel is drawn with: the unit square, its corner at its place.
static func _unit_square() -> ArrayMesh:
	if _unit == null:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array(
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		)
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_unit = ArrayMesh.new()
		_unit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _unit


## Hands the engine the quads this redraw painted, in one command; a later one over an earlier.
func _paint() -> void:
	if _painted == 0:
		return
	_multimesh.visible_instance_count = _painted
	RenderingServer.multimesh_set_buffer(_multimesh.get_rid(), _quads)
	draw_multimesh(_multimesh, null)
	_commands += 1


func _redraw() -> void:
	redraws += 1
	queue_redraw()


func _draw() -> void:
	_commands = 0
	_painted = 0
	for i: int in _sized_count:
		_quads[_sized[i]] = 1.0
		_quads[_sized[i] + 5] = 1.0
	_sized_count = 0
	if recording:
		recorded.clear()
	for act: Act in _acts:
		_draw_act(act)
	for i: int in _spark_at.size():
		var at: Vector2 = _spark_at[i]
		_put(roundi(at.x), roundi(at.y), _spark_colour[i])
	_paint()
