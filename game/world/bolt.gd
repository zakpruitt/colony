class_name Bolt
extends Node2D
## A small shot or heal in flight, drawn as a short streak of one colour with a white
## head. It travels from where it was launched to its target over its flight time; the world
## keeps [member to] on the target as it moves, and frees the bolt once it has arrived.

## How long the streak is, and how thick, in pixels.
const LENGTH: int = 7
const THICKNESS: int = 2

## The colour of the streak, and of its head.
var color: Color
var head_color: Color
## Where it set off from and where it is going, in world pixels.
var from: Vector2
var to: Vector2
## The hero or monster it flies at.
var target_id: int = -1
## Seconds of flight in all, and so far.
var duration: float = 0.1
var elapsed: float = 0.0
var healing: bool = false
var _tangent := Vector2.RIGHT


## A bolt from [param start] to [param goal] taking [param seconds], already [param age] seconds
## into its flight, a streak of [param colour] (its caster's) with a white head.
static func launch(
	start: Vector2,
	goal: Vector2,
	seconds: float,
	age: float,
	colour: Color,
	target: int,
	is_heal: bool = false
) -> Bolt:
	var bolt := Bolt.new()
	bolt.from = start
	bolt.to = goal
	bolt.duration = maxf(seconds, 0.001)
	bolt.elapsed = clampf(age, 0.0, bolt.duration)
	bolt.target_id = target
	bolt.healing = is_heal
	bolt.color = colour
	bolt.head_color = UiColours.colour(UiColours.WHITE)
	bolt.name = "Bolt"
	bolt._place()
	return bolt


## Moves the bolt on by [param delta] seconds. True once it has reached its target.
func advance(delta: float) -> bool:
	elapsed = minf(elapsed + delta, duration)
	_place()
	return arrived()


## True when the flight time is over and the bolt is at its target.
func arrived() -> bool:
	return elapsed >= duration


func _place() -> void:
	var t: float = elapsed / duration
	var span: Vector2 = to - from
	var height: float = (
		minf(14.0, absf(span.x) * 0.22) if healing else minf(5.0, absf(span.x) * 0.07)
	)
	position = to if arrived() else from.lerp(to, t) + Vector2.UP * (4.0 * height * t * (1.0 - t))
	# The derivative follows the arc even as the target moves. Rotate the path
	# of the pixels, keeping the squares themselves on the world grid.
	var tangent: Vector2 = span + Vector2.UP * (4.0 * height * (1.0 - 2.0 * t))
	_tangent = tangent.normalized() if not tangent.is_zero_approx() else Vector2.RIGHT
	queue_redraw()


func _draw() -> void:
	var tail: int = mini(LENGTH, ceili(position.distance_to(from)))
	for i: int in range(1, tail + 1):
		var width: int = THICKNESS if i < 4 else 1
		draw_rect(Rect2((-_tangent * i).round(), Vector2.ONE * width), color)
	if healing:
		draw_rect(Rect2(-2, 0, 5, 1), color)
		draw_rect(Rect2(0, -2, 1, 5), color)
		draw_rect(Rect2(0, 0, 1, 1), head_color)
	else:
		draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * THICKNESS), head_color)
