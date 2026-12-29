class_name EnforcerBlade
extends RefCounted
## The blade of the Enforcer's stick, broken off by a shot: it turns over in the air on its way over
## the enemies, comes down on them in splinters, and those stick in each for a while. The stick goes
## without it until they are gone. All its times are ages of the act that has it.

## Half how long it is, how fast it turns, in radians a second, and how high over the floor it gets.
const HALF: float = 3.0
const SPINS: float = 26.0
const UP: float = 30.0
## How much higher its way bows than straight, and the seconds of it that are seen behind it.
const BOW: float = 12.0
const TRAIL: float = 0.07
const TRAIL_PIECES: int = 5
## Its splinters come down from so high in so many seconds, and are in them for so many.
const FROM: float = 22.0
const FALLS: float = 0.05
const STUCK: float = 0.6
## Where they stick, from the middle of a body, and which way each points.
const SPLINTERS: Array[Vector4] = [
	Vector4(-4, -3, -2, -4), Vector4(1, -5, 0, -5), Vector4(5, -2, 3, -4), Vector4(-1, 2, -3, -3)
]
## A glint as the stick has a new one: for how long, and how wide.
const GLINT: float = 0.14
const GLINT_WIDE: float = 4.0

## When it breaks off, and when it comes down on them.
var breaks: float = INF
var comes_down: float = INF

var _look: EnforcerLook
var _from: Vector2 = Vector2.ZERO
var _over: Vector2 = Vector2.ZERO
var _flies: bool = false
var _stuck_in: EnforcerLook.Reached


func _init(look: EnforcerLook) -> void:
	_look = look


## It flies off at [param from], for over [param middle], a column.
func fly(from: Vector2, middle: float) -> void:
	_flies = true
	_from = from
	_over = Vector2(middle, from.y - UP)


## Its splinters have come down, on [param those].
func stick_in(those: EnforcerLook.Reached, now: float) -> void:
	_stuck_in = those
	comes_down = now


## When the stick has a new one.
func ends() -> float:
	return comes_down + STUCK


## Paints it at [param now]: in the air, or in those it came down on, and the end of the stick of
## [param sprite], unless that is null, without it.
func paint(sprite: CharacterSprite, now: float) -> void:
	if now < breaks or now >= ends() + GLINT:
		return
	if now < comes_down and _flies:
		_paint_flight(now)
	elif _stuck_in != null and now < ends():
		_paint_splinters(now - comes_down)
	if sprite != null:
		_paint_stump(sprite, now - ends())


func _paint_flight(now: float) -> void:
	var canvas: EnforcerDrawer = _look.drawer
	var from: Vector2 = _place(now)
	for i: int in TRAIL_PIECES:
		var before: float = now - (i + 1) * TRAIL / TRAIL_PIECES
		if before <= breaks:
			break
		var to: Vector2 = _place(before)
		canvas.line(from, to, _look.lines.colour if i < 3 else _look.tone().dim)
		from = to
	var at: Vector2 = _place(now)
	var half: Vector2 = Vector2.from_angle(now * SPINS) * HALF
	canvas.line(at - half, at + half, _look.tone().hot)
	canvas.line(at - half + Vector2.DOWN, at + half + Vector2.DOWN, _look.tone().hot)
	canvas.px(at, Color.WHITE)


## Where it is in the air at [param now].
func _place(now: float) -> Vector2:
	var share: float = clampf(inverse_lerp(breaks, comes_down, now), 0.0, 1.0)
	return _from.lerp(_over, share) - Vector2(0.0, BOW * EnforcerLook.there_and_back(share))


func _paint_splinters(since: float) -> void:
	if since > STUCK * 0.6 and DrawerMath.blinked(since):
		return
	var falls: float = FROM * maxf(1.0 - since / FALLS, 0.0)
	for i: int in _stuck_in.ids.size():
		var middle: Vector2 = _look.struck_at(_stuck_in, i)
		for each: Vector4 in SPLINTERS:
			var tip: Vector2 = middle + Vector2(each.x, each.y - falls)
			_look.drawer.line(tip, tip + Vector2(each.z, each.w), _look.tone().hot)
			_look.drawer.px(tip, _look.tone().dim)


## The stick's end is dark where [param sprite] would have the blade, until [param since], the
## seconds since it has a new one, is 0: that glints.
func _paint_stump(sprite: CharacterSprite, since: float) -> void:
	var up: bool = sprite.look.pose == &"up"
	var blade: Array[Vector2] = EnforcerStick.BLADE_UP if up else EnforcerStick.BLADE_DOWN
	if since < 0.0:
		for pixel: Vector2 in blade:
			_look.drawer.px(_look.on_figure(sprite, EnforcerStick.WEAPON, pixel), _look.drawer.dark)
		return
	var at: Vector2 = _look.on_figure(sprite, EnforcerStick.WEAPON, blade[1])
	var wide: float = roundf(GLINT_WIDE * EnforcerLook.there_and_back(since / GLINT))
	_look.drawer.line(at - Vector2(wide, 0.0), at + Vector2(wide, 0.0), _look.tone().hot)
	_look.drawer.line(at - Vector2(0.0, wide), at, _look.tone().hot)
