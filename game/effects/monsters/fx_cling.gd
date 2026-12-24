class_name FxCling
extends FxMove
## What a guardian's move leaves on a hero, for as long as the status it left lasts: frost that
## hangs on it and glints, or embers that rise off it. It follows the hero and goes over
## [constant GO_SECONDS] once let go.

enum Kind { FROST, EMBERS }

const GO_SECONDS: float = 0.25
## How many there are, and seconds one takes to sink (frost) or rise (embers) through its way.
const FROSTS: int = 9
const FROST_SECONDS: float = 2.6
const EMBERS: int = 8
const EMBER_SECONDS: float = 0.8
## Pixels past the body's sides they may hang.
const BESIDE: float = 4.0

var hero_id: int = -1
## How many the last draw drew: for tests.
var shown: int = 0

var _world: World
var _kind: Kind = Kind.FROST
var _colours: PackedColorArray = []
## The most seconds it may last, whether or not it is told that its status ended.
var _life: float = 0.0
var _going: float = -1.0
var _body: Rect2


## Hangs [param kind] in [param colours] on hero [param hero], for at most [param seconds].
func cling(world: World, hero: int, kind: Kind, colours: PackedColorArray, seconds: float) -> void:
	_world = world
	hero_id = hero
	_kind = kind
	_colours = colours
	_life = seconds
	var sprite: CharacterSprite = world.character(hero)
	if sprite != null:
		_body = SpriteBounds.body_rect(sprite, Vector2.ZERO)
		position = sprite.position


## The status is put on again: it lasts [param seconds] more from now.
func renew(seconds: float) -> void:
	_life = age + seconds
	_going = -1.0


## The status has ended.
func let_go() -> void:
	if _going < 0.0:
		_going = 0.0


func what() -> Kind:
	return _kind


## True once its status has ended.
func is_going() -> bool:
	return _going >= 0.0


func advance(delta: float) -> bool:
	age += delta
	var sprite: CharacterSprite = _world.character(hero_id)
	if sprite == null or sprite.is_dead():
		return false
	if _going < 0.0 and age >= _life:
		_going = 0.0
	if _going >= 0.0:
		_going += delta
		if _going >= GO_SECONDS:
			return false
	position = sprite.position
	visible = sprite.visible
	queue_redraw()
	return true


func _draw() -> void:
	_begin_draw()
	shown = 0
	var many: int = FROSTS if _kind == Kind.FROST else EMBERS
	if _going >= 0.0:
		many = ceili(many * (1.0 - _going / GO_SECONDS))
	for i: int in many:
		var side: float = fposmod(i * 0.618034 + 0.2, 1.0)
		var x: float = lerpf(_body.position.x - BESIDE, _body.end.x + BESIDE, side)
		if _kind == Kind.FROST:
			_draw_frost(i, x)
		else:
			_draw_ember(i, x)
		shown += 1


## A fleck hanging in the air by the body, sinking slowly, a cross of light as it glints.
func _draw_frost(i: int, x: float) -> void:
	var run: float = fposmod(age / FROST_SECONDS + i * 0.381966, 1.0)
	var at := Vector2(x, lerpf(_body.position.y - 2.0, -2.0, run))
	at.x += sin(age * 1.7 + i) * 1.5
	at = at.round()
	var glint: float = sin(age * 5.0 + i * 2.1)
	if glint > 0.45:
		_block(at + Vector2(-1.0, 0.0), Vector2(3, 1), _colours[0])
		_block(at + Vector2(0.0, -1.0), Vector2(1, 3), _colours[0])
		_block(at, Vector2.ONE, _colours[1])
	else:
		_block(at, Vector2.ONE, _colours[0])


## An ember rising off the body, swaying, hot at first and dim at the end.
func _draw_ember(i: int, x: float) -> void:
	var run: float = fposmod(age / EMBER_SECONDS + i * 0.381966, 1.0)
	var low: float = lerpf(-3.0, _body.position.y * 0.6, fposmod(i * 0.414214, 1.0))
	var at := Vector2(x + sin(run * TAU + i) * 2.0, low - 16.0 * run)
	var size: float = 2.0 if run < 0.45 else 1.0
	var step: int = 0 if run < 0.25 else (1 if run < 0.7 else 2)
	_block(at, Vector2(size, size), _colours[step])
