class_name ClockmakerCompanion
extends HeroCompanion
## The hand of the Clockmaker's watch, which steps round its face twice a second, a twelfth of the
## way at a time. It is gone while the watch is out of its hands, and stops while its hero lies
## fallen.

const WATCH: StringName = &"weapon"
## On the part's canvas, the pixel the hand turns about; its length in pixels, and how far apart
## they are.
const PIN: Vector2 = Vector2(23, 12)
const LENGTH: int = 4
const SPACING: float = 0.9
const STEPS_PER_SECOND: float = 2.0
const STEPS_ROUND: int = 12

## The hand, on the watch's canvas.
var hand := PixelInk.new()

var _face: Node2D
var _step: int = -1


func head() -> Vector2:
	return _spot_on(WATCH, PIN)


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_step = -1


func _begin() -> void:
	_face = _open_canvas(func() -> void: hand.draw_on(_face), WATCH)


func _move(_delta: float) -> void:
	var step: int = floori(clock * STEPS_PER_SECOND) % STEPS_ROUND
	if step == _step or down:
		return
	_step = step
	hand.clear()
	var way: Vector2 = Vector2.UP.rotated(TAU * step / STEPS_ROUND) * SPACING
	for i: int in LENGTH:
		hand.put(PIN + (way * i).round(), tone.hot if i < LENGTH - 1 else Color.WHITE)
	_face.queue_redraw()
