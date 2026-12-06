class_name MonsterMoves
extends RefCounted
## How one monster moves (docs/style-bible.md, "Monsters in Deepglow"): a script of its own,
## `<id>_moves.gd` in [constant DIR], extending this class. Its formulas are the world sheet's
## mock-up's, on the mock-up's clock ([MonsterBody]'s [code]u[/code] and [code]t[/code]), written
## as the sheet faces: +x is forward, a positive lean or turn tips the top forward, and a sprite x
## of the mock-up (which faces left) is the sheet's width less one, less that x.
##
## [method pose] sets the figure each frame it is seen alive and free, and while it settles into a
## stun (then at rest: [code]u[/code] 0, its clock stopped); [method landed] is
## told once as its blow lands, [member MonsterBody.struck] then 0: a mark the blow leaves is
## timed on [code]struck[/code], which a stun does not stop, never on [code]t[/code];
## [method draw] draws its pieces (what the sheet cannot hold) on the
## canvas in whole pixels, with [method dot] and [method line], from the feet in the sheet's
## pixels. Every colour it draws is one of its area's light ([member MonsterBody.light]), its cave
## colours ([method Deepglow.ramp]) or [code]fill[/code], opaque.

enum Bit {
	GOO,  ## Falls, sticks to the floor and cools.
	MOTE,  ## Rises.
	SPARK,  ## Falls a little, hot, then its colour, then dim.
	SHARD,  ## A black chip that bounces.
}

const DIR: String = "res://game/entities/monsters/"
## The most bits one monster has at once: a new one ends the oldest.
const MOST_BITS: int = 32

## True to keep what [method dot] and [method rect] drew since [member drawn] was last cleared
## (tests).
var recording: bool = false
## The colours, and the places, drawn while [member recording].
var drawn: PackedColorArray = []
var drawn_at: PackedVector2Array = []


## [code]<id>_moves.gd[/code]'s script, made new for one monster; null when the monster has none.
static func of(monster_id: StringName) -> MonsterMoves:
	var path: String = "%s%s_moves.gd" % [DIR, monster_id]
	if not ResourceLoader.exists(path):
		return null
	var script: GDScript = load(path) as GDScript
	if script == null:
		return null
	return script.new() as MonsterMoves


## 0 before [param a], eased out to 1 at [param b], eased in back to 0 at [param c] (the mock-up's
## bump).
static func bump(u: float, a: float, b: float, c: float) -> float:
	var rise: float = seg(a, b, u)
	var fall: float = seg(b, c, u)
	return (1.0 - (1.0 - rise) * (1.0 - rise)) * (1.0 - fall * fall)


## How far [param u] is from [param a] to [param b], 0 to 1.
static func seg(a: float, b: float, u: float) -> float:
	return clampf((u - a) / (b - a), 0.0, 1.0)


## A sheet pixel's middle on the body posed by [param form], about [param pivot]: what
## [method MonsterBody.at_pixel] gives for a part that never turns, with the transform taken once.
static func on_body(form: Transform2D, pixel: Vector2, pivot: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - pivot)).floor()


## How many pixels above its feet it floats.
func hover() -> float:
	return 0.0


## Pixels the body rises on each step of a walk on the floor.
func hop() -> float:
	return 1.5


## How long before its blow its wind-up begins, on the mock-up's clock.
func lead() -> float:
	return 0.5


## How long after its blow its move goes on, on the mock-up's clock.
func tail() -> float:
	return 0.5


## Sets [param body]'s pose: every frame it is seen alive, but for one resting in a stun.
func pose(_body: MonsterBody) -> void:
	pass


## Told once, as its blow lands.
func landed(_body: MonsterBody) -> void:
	pass


## Draws its pieces on [param canvas], from the feet, in the sheet's pixels.
func draw(_body: MonsterBody, _canvas: CanvasItem) -> void:
	pass


## Draws one pixel of [param colour] at [param at] (floored to the whole pixel) on [param canvas]
## (on none, a test's, it is only recorded).
func dot(canvas: CanvasItem, at: Vector2, colour: Color) -> void:
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2.ONE), colour)
	if recording:
		drawn.append(colour)
		drawn_at.append(at.floor())


## Paints a rectangle on [param canvas] (if any) and records its pixels when recording.
func rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), size), colour)
	if recording:
		for y: int in int(size.y):
			for x: int in int(size.x):
				drawn.append(colour)
				drawn_at.append(at.floor() + Vector2(x, y))


## Draws a line of pixels from [param from] to [param to] in [param colour] on [param canvas].
func line(canvas: CanvasItem, from: Vector2, to: Vector2, colour: Color) -> void:
	var steps: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i: int in steps + 1:
		var share: float = float(i) / steps if steps > 0 else 0.0
		dot(canvas, from.lerp(to, share).round(), colour)
