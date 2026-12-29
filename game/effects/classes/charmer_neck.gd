class_name CharmerNeck
extends RefCounted
## The snake on the Charmer's own hood, for every look that stretches it out from there: its neck
## and its head are taken from the companion in each frame ([method take]) and painted here, while
## its tail hangs where it hung. A figure with no such companion has none to lend, and what a look
## shows of it goes by where it would be.

## The part of the figure whose hood the snake lies over.
const HOOD: NodePath = ^"Mirror/Rig/head"
## The stretches its neck is bent in on its way from the hood to its head.
const BENDS: int = 7
## As it bites it draws its head back, shoots out, stays in, and is home, each in so many seconds;
## how far it draws back, how far short of whoever it bites its nape stays, and how high it bows.
const DRAWS: float = 0.14
const SHOOTS: float = 0.16
const STAYS: float = 0.08
const HOMES: float = 0.24
const DRAWN := Vector2(-6, 1)
const SHORT: float = 3.0
const BOWS: float = 5.0

## The look that holds this, weakly, so neither keeps the other alive.
var _held_by: WeakRef
## The points its neck is laid through, from its head back.
var _line: PackedVector2Array = []


func _init(look: CharmerLook) -> void:
	_held_by = weakref(look)
	_line.resize(BENDS + CharmerCompanion.OVER.size())


## The snake of [param sprite] as its companion has it; null for a figure without one.
static func on(sprite: CharacterSprite) -> CharmerCompanion:
	return sprite.companion as CharmerCompanion if sprite != null else null


## Has the companion of [param sprite] show neither neck nor head in this frame
## ([method CharmerCompanion.take_head]).
static func take(sprite: CharacterSprite) -> void:
	var companion: CharmerCompanion = on(sprite)
	if companion != null:
		companion.take_head()


## What takes a pixel of the figure's head to where [param sprite] draws it now, in the world's
## pixels.
func on_hood(sprite: CharacterSprite) -> Transform2D:
	var part := sprite.get_node(HOOD) as Sprite2D
	var stage: World = _look().drawer.world()
	var seen: Transform2D = stage.global_transform.affine_inverse() * part.global_transform
	seen = seen.translated_local(part.offset + HeroCompanion.CENTRE)
	return seen.translated(-HeroCompanion.CENTRE)


## Where the head of the snake is at rest on the hood of [param sprite].
func rests_at(sprite: CharacterSprite) -> Vector2:
	var companion: CharmerCompanion = on(sprite)
	return on_hood(sprite) * (companion.at if companion != null else CharmerCompanion.REST)


## Whether it is on its way to a bite [param left] seconds ahead, or home from one that far behind
## (below 0).
static func is_biting(left: float) -> bool:
	return left < SHOOTS + DRAWS and left > -STAYS - HOMES


## Paints the snake of [param sprite] as it bites, [param left] seconds before that or after it
## (below 0): from [param base], where its head is else, to [param there] and back, looking
## [param way]. It has to be taken in this frame.
func bite(sprite: CharacterSprite, base: Vector2, there: Vector2, way: float, left: float) -> void:
	var out: float = 0.0
	if left < 0.0:
		out = 1.0 - smoothstep(0.0, 1.0, (-left - STAYS) / HOMES)
	else:
		base += DRAWN * Vector2(way, 1.0) * smoothstep(0.0, 1.0, 1.0 - (left - SHOOTS) / DRAWS)
		out = DrawerMath.ease_out(1.0 - left / SHOOTS) if left < SHOOTS else 0.0
	var bites: bool = left < SHOOTS and left > -STAYS
	stretch(sprite, base.lerp(there, out).round(), way, BOWS * out, bites)


## Paints the snake of [param sprite] stretched from the hood to its head at [param head], its neck
## bowed [param bow] pixels up on the way there, looking [param way] and with its jaws open when it
## [param bites]. It has to be taken in this frame ([method take]).
func stretch(sprite: CharacterSprite, head: Vector2, way: float, bow: float, bites: bool) -> void:
	var hood: Transform2D = on_hood(sprite)
	var over: Array[Vector2] = CharmerCompanion.OVER
	var root: Vector2 = hood * over[-1]
	for i: int in BENDS:
		var share: float = float(i) / BENDS
		_line[i] = head.lerp(root, share) - Vector2(0.0, 4.0 * bow * share * (1.0 - share))
	for i: int in over.size():
		_line[BENDS + i] = hood * over[over.size() - 1 - i]
	var companion: CharmerCompanion = on(sprite)
	var look: CharmerLook = _look()
	var snake: CharmerSnake = look.snake
	snake.clear()
	snake.run = -float(companion.neck.step) if companion != null else 0.0
	snake.lay(_line, _line.size())
	snake.lay_head(snake.over, head, way, bites)
	snake.over.draw_on(look.drawer)


func _look() -> CharmerLook:
	return _held_by.get_ref() as CharmerLook
