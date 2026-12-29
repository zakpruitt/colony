class_name EnforcerFists
extends RefCounted
## The bare arms of an Enforcer in a fight, which its figure in the pose [code]bare[/code] has none
## of: from its shoulders to wherever a look has its two fists. Static functions only.

## Its shoulders on the sheet, the one behind it and the one before it.
const SHOULDERS: Array[Vector2] = [Vector2(12, 18), Vector2(19, 18)]
const BODY: NodePath = ^"Mirror/Rig/body"
const FIST: Array[String] = [
	".mmm.",
	"m##oo",
	"m##oo",
	"m##oo",
	".mmm.",
]
## A fist that hits, or has just.
const HITS: Array[String] = [
	".oOO.",
	"o##OW",
	"o##OW",
	"o##OW",
	".oOO.",
]
## How far a line of speed is from the arm it goes along, and how far behind the fist it begins.
const BESIDE: float = 4.0
const AFTER: float = 2.0

static var _at_rest := EnforcerStamp.new(FIST, Vector2i(2, 2))
static var _hitting := EnforcerStamp.new(HITS, Vector2i(2, 2))


## Paints with [param look] the arm that ends in a fist at [param fist] on [param sprite], from its
## shoulder [param side] (0 or 1), the knuckles to [param way]: a fist that [param hits] is lit.
static func paint(
	look: EnforcerLook,
	sprite: CharacterSprite,
	side: int,
	fist: Vector2,
	way: float,
	inks: PackedColorArray,
	hits: bool
) -> void:
	var from: Vector2 = look.on_figure(sprite, BODY, SHOULDERS[side])
	var level: bool = absf(fist.x - from.x) >= absf(fist.y - from.y)
	for lane: int in [-2, 2, -1, 0, 1]:
		var aside := Vector2(0.0, lane) if level else Vector2(lane, 0.0)
		var ink: Color = inks[1] if absi(lane) == 2 else inks[0]
		look.drawer.line(from + aside, fist + aside, ink)
	var picture: EnforcerStamp = _hitting if hits else _at_rest
	picture.paint(look.drawer, inks, fist, way < 0.0)


## Lines of speed along an arm whose fist has come [param long] pixels [param along] to
## [param fist].
static func paint_speed(
	look: EnforcerLook, fist: Vector2, along: Vector2, long: float, inks: PackedColorArray
) -> void:
	var aside: Vector2 = along.orthogonal() * BESIDE
	var from: Vector2 = fist - along * AFTER
	look.drawer.line(from + aside, from + aside - along * long, inks[3])
	look.drawer.line(from - aside, from - aside - along * long * 0.6, inks[2])


## 0 before [param from] and after [param gone], 1 from [param full] until [param until], eased
## between them, at [param now].
static func swell(now: float, from: float, full: float, until: float, gone: float) -> float:
	if now <= from or now >= gone:
		return 0.0
	if now < full:
		return smoothstep(from, full, now)
	return 1.0 if now <= until else 1.0 - smoothstep(until, gone, now)
