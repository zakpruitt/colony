class_name CharmerNeck
extends RefCounted
## The snake on the Charmer's own hood, for every look that stretches it out from there: its neck
## and its head are taken from the companion in each frame ([method take]) and painted here, while
## its tail hangs where it hung. A figure with no such companion has none to lend, and what a look
## shows of it goes by where it would be.
##
## Let go of while it is out, it draws home over the one its hero has back at once
## ([method go_home]).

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
## Seconds in which it is home when it is let go of while it is out.
const HURRIES: float = 0.14

## The look that holds this, weakly, so neither keeps the other alive.
var _held_by: WeakRef
## The points its neck is laid through, from its head back.
var _line: PackedVector2Array = []
## The act it was painted for last, by its instance, at what age of that, where its head was then
## and which way it looked.
var _shown_for: int = 0
var _shown_at: float = 0.0
var _head: Vector2 = Vector2.ZERO
var _way: float = 1.0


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


## Paints the snake of [param act]'s hero as it bites, [param left] seconds before that or after it
## (below 0): from [param base], where its head is else, to [param there] and back, looking the way
## the act faces. It has to be taken in this frame.
func bite(act: ClassDrawer.Act, base: Vector2, there: Vector2, left: float) -> void:
	var way: float = act.facing
	var out: float = 0.0
	if left < 0.0:
		out = 1.0 - smoothstep(0.0, 1.0, (-left - STAYS) / HOMES)
	else:
		base += DRAWN * Vector2(way, 1.0) * smoothstep(0.0, 1.0, 1.0 - (left - SHOOTS) / DRAWS)
		out = DrawerMath.ease_out(1.0 - left / SHOOTS) if left < SHOOTS else 0.0
	var bites: bool = left < SHOOTS and left > -STAYS
	stretch(act, base.lerp(there, out).round(), way, BOWS * out, bites)


## Paints the snake of [param act]'s hero stretched from the hood to its head at [param head], its
## neck bowed [param bow] pixels up on the way there, looking [param way] and with its jaws open
## when it [param bites]. It has to be taken in this frame ([method take]).
func stretch(act: ClassDrawer.Act, head: Vector2, way: float, bow: float, bites: bool) -> void:
	_shown_for = act.get_instance_id()
	_shown_at = act.age
	_head = head
	_way = way
	_paint(act, head, way, bow, bites, _line.size())


## Whether it is out for [param act], or was a moment ago and is not home yet.
func is_out(act: ClassDrawer.Act) -> bool:
	return _shown_for == act.get_instance_id() and act.age - _shown_at < HURRIES


## Paints it on its way home from where [param act] had to let go of it. No more than its head and
## what is before the hood: the rest is there again. Nobody else may have the figure since.
func go_home(act: ClassDrawer.Act) -> void:
	var look: CharmerLook = _look()
	if not is_out(act) or not look.drawer.standing(act.source):
		return
	if look.drawer.figures.holder(act.source) != null:
		return
	var hood: Transform2D = on_hood(look.drawer.world().character(act.source))
	var gone: float = (act.age - _shown_at) / HURRIES
	var home: Vector2 = hood * CharmerCompanion.OVER[-1]
	_paint(act, _head.lerp(home, gone).round(), _way, 0.0, false, BENDS + 1)


## Paints it from its head at [param head] on through [param many] of its points.
func _paint(
	act: ClassDrawer.Act, head: Vector2, way: float, bow: float, bites: bool, many: int
) -> void:
	var look: CharmerLook = _look()
	var sprite: CharacterSprite = look.drawer.world().character(act.source)
	var hood: Transform2D = on_hood(sprite)
	var over: Array[Vector2] = CharmerCompanion.OVER
	var root: Vector2 = hood * over[-1]
	for i: int in BENDS:
		var share: float = float(i) / BENDS
		_line[i] = head.lerp(root, share) - Vector2(0.0, 4.0 * bow * share * (1.0 - share))
	for i: int in over.size():
		_line[BENDS + i] = hood * over[over.size() - 1 - i]
	var companion: CharmerCompanion = on(sprite)
	var snake: CharmerSnake = look.snake
	snake.clear()
	snake.run = -float(companion.neck.step) if companion != null else 0.0
	snake.lay(_line, many)
	snake.lay_head(snake.over, head, way, bites)
	snake.over.draw_on(look.drawer)


func _look() -> CharmerLook:
	return _held_by.get_ref() as CharmerLook
