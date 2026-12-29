class_name CharmerGrip
extends RefCounted
## The Charmer's snake wound round an enemy too big to swallow: from the hood its neck
## ([CharmerMaw]) goes to that one's feet and round it, each loop over the one before, half of each
## behind it and half before, and over the last its head looks it in the face. It winds on or off
## ([member wound]), and presses ([member presses]).

## How often it goes round, how far over the floor the lowest loop begins, how deep one goes, how
## thick the snake is each way there, and how far up the body the head is, as a share of its height.
const TURNS: float = 2.0
const LOW: float = 5.0
const DEEP: float = 4.5
const THICK: float = 3.1
const HIGH: float = 0.7
## How far past the body the loops lie, and how much further as they are let go.
const PAST: float = 1.0
## Where its head is as it looks: how far ahead of the end of its body, and how high over that.
const LOOKS := Vector2(3, 6)
## In how many stretches half a loop is laid, and the head's own bit of neck.
const STRETCHES: int = 10

## How much of it is wound, from 0 to 1, and how far its loops are drawn in, in pixels, below 0 for
## open ones.
var wound: float = 0.0
var presses: float = 0.0
## How long its loops are together, as they were laid last.
var long: float = 0.0
## Which way the one it holds is from the hood, 1 for the right.
var way: float = 1.0
## The middle of that one's body, how wide it is each way and high, and the row it stands on.
var middle: float = 0.0
var half: float = 0.0
var high: float = 0.0
var foot: float = 0.0
## Where its head is, which way it looks, and whether that is behind the one it holds.
var head: Vector2 = Vector2.ZERO
var looks: float = 1.0
var is_behind: bool = false

var _line: PackedVector2Array = []
var _radii: PackedFloat32Array = []


func _init() -> void:
	_line.resize(STRETCHES + 1)
	_radii.resize(STRETCHES + 1)


## Holds the one whose body is [param body], which stands on row [param on] and is to the side
## [param toward] of the hood.
func hold(body: Rect2, on: float, toward: float) -> void:
	middle = body.get_center().x
	half = body.size.x / 2.0
	high = body.size.y
	foot = on
	way = toward


## Where the neck comes to it.
func begins() -> Vector2:
	return _on_loop(0.0)


## Lays its loops in [param snake] from its head on, which is at [member head] then.
func lay(snake: CharmerSnake) -> void:
	var tip: float = TURNS * TAU * wound
	var end: Vector2 = _on_loop(tip)
	is_behind = sin(tip) < -0.01
	looks = way * (-1.0 if is_behind else 1.0)
	head = end
	var gone: float = 0.0
	var raised: float = smoothstep(0.85, 1.0, wound)
	if raised > 0.0:
		head = end + Vector2(way * LOOKS.x, -LOOKS.y) * raised
		_line[0] = head
		_line[1] = end.lerp(head, 0.5) - Vector2(way * 2.0, 0.0)
		_line[2] = end
		for i: int in 3:
			_radii[i] = THICK
		gone = snake.lay_part(_line, _radii, 3, gone, snake.over)
	var from: float = tip
	while from > 0.001:
		var to: float = maxf((ceilf(from / PI - 0.001) - 1.0) * PI, 0.0)
		var before: bool = sin((from + to) / 2.0) > 0.0
		var count: int = maxi(ceili(STRETCHES * (from - to) / PI), 1) + 1
		for i: int in count:
			_line[i] = _on_loop(lerpf(from, to, float(i) / (count - 1)))
			_radii[i] = THICK
		gone = snake.lay_part(_line, _radii, count, gone, snake.over if before else snake.behind)
		from = to
	long = gone


## The place of its body a turn of [param turn] round, from where the neck comes to it.
func _on_loop(turn: float) -> Vector2:
	var reach: float = maxf(half + PAST - presses, 4.0)
	var up: float = (high * HIGH - LOOKS.y) * turn / (TURNS * TAU)
	return Vector2(middle - way * cos(turn) * reach, foot - LOW - up + DEEP * sin(turn))
