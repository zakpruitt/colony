class_name EnforcerGloves
extends RefCounted
## What the Enforcer throws off for a fight: its gloves and its stick. They fly from its hands, lie
## on the ice about its place, and fly back to it as it comes home. Times are ages of the act that
## has them; places on it are pixels the way it looks and up from its feet.


## One of the two gloves: where it is on its figure, where it lies, how high it flies between the
## two, how far round, in radians, and how many seconds it is on its way back.
class Glove:
	extends RefCounted
	var from: Vector2
	var lies: Vector2
	var bow: float
	var turns: float
	var returns_in: float

	func _init(
		on_it: Vector2, on_ice: Vector2, high: float, round_by: float, seconds: float
	) -> void:
		from = on_it
		lies = on_ice
		bow = high
		turns = round_by
		returns_in = seconds


const PICTURE: Array[String] = [
	".mmmm..",
	"m####OO",
	"m#mm#OO",
	"m####OO",
	".mmmm..",
]
const STEPS: int = 16
## One that slips onto the hand of a figure that is whole again, for the last of its way.
const SMALL: Array[String] = [".m.", "m#m", ".m."]
const SLIPS_ON: float = 0.72
## Seconds they are in the air, thrown away; and on their way back, the stick and the last of them.
const FLIES: float = 0.36
const STICK_RETURNS: float = 0.18
const RETURNS: float = 0.22
## The stick, held by its middle: how far its butt and its blade are from that, how long the blade
## is; how far on and up its middle is, held and lying, and how far its blade hangs down, in
## radians.
const BUTT: float = 13.0
const SHAFT: float = 10.0
const BLADE: float = 5.0
const STICK_HELD := Vector2(1.0, 8.0)
const STICK_LIES := Vector2(1.0, 1.0)
const HANGS: float = 0.46

static var _pictures: Array[EnforcerStamp] = EnforcerStamp.turned(PICTURE, Vector2i(3, 2), STEPS)
static var _small: EnforcerStamp = EnforcerStamp.turned(SMALL, Vector2i.ONE, 1)[0]
static var _two: Array[Glove] = [
	Glove.new(Vector2(-4, 13), Vector2(-15, 2), 15.0, 7.0, RETURNS),
	Glove.new(Vector2(6, 12), Vector2(17, 2), 19.0, -9.0, 0.14),
]

## When they were thrown, and when they set out to fly back.
var thrown: float = 0.0
var returns: float = INF


## Whether they have all come to lie at [param now], and lie there still.
func lie(now: float) -> bool:
	return now >= thrown + FLIES and now < returns


## How much of their way back they have done at [param now], 0 to 1.
func back(now: float, within: float = RETURNS) -> float:
	return clampf((now - returns) / within, 0.0, 1.0)


## Paints them on [param canvas] at [param now], thrown by one with its feet at [param feet] that
## looks [param way], in [param inks], the stick in the colours of [param worn]. One that is back is
## painted on its figure, or not at all if that is [param whole] again.
func paint(
	canvas: DrawerCanvas,
	now: float,
	feet: Vector2,
	way: float,
	inks: PackedColorArray,
	worn: DeepglowTone,
	whole: bool
) -> void:
	var off: float = clampf((now - thrown) / FLIES, 0.0, 1.0)
	for glove: Glove in _two:
		var come: float = back(now, glove.returns_in)
		if whole and come >= 1.0:
			continue
		var at: Vector2 = glove.from.lerp(glove.lies, off)
		at.y = lerpf(glove.from.y, glove.lies.y, off * off) + 4.0 * glove.bow * off * (1.0 - off)
		at = at.lerp(glove.from, come) + Vector2(0.0, 36.0 * come * (1.0 - come))
		var step: int = posmod(roundi(glove.turns * (off - come) / TAU * STEPS), STEPS)
		var seen: EnforcerStamp = _small if whole and come > SLIPS_ON else _pictures[step]
		seen.paint(canvas, inks, feet + Vector2(at.x * way, -at.y), way < 0.0)
	var come_to_hand: float = back(now, STICK_RETURNS)
	if whole and come_to_hand >= 1.0:
		return
	var held: float = maxf(1.0 - off * off, come_to_hand)
	var middle: Vector2 = STICK_LIES.lerp(STICK_HELD, held)
	var along := Vector2(cos(HANGS * held) * way, sin(HANGS * held))
	var hand: Vector2 = feet + Vector2(middle.x * way, -middle.y)
	var heel: Vector2 = hand + along * SHAFT
	canvas.line(hand - along * BUTT, heel, worn.dim)
	canvas.line(heel, heel + Vector2(way * BLADE, 0.0), worn.hot)
