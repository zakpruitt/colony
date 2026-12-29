class_name EnforcerSpoils
extends RefCounted
## What the one that the Enforcer fights loses by it: its shirt, over its head; its helmet, which
## flies off and spins on the ice; and a tooth. Static functions only: a look says of whom, and
## since when.

const HELMET: Array[String] = [
	"...ooo...",
	".o#####o.",
	"o#######o",
	"o#######O",
	"o###OOOOO",
]
const STEPS: int = 12
## It lies on its head and spins, first the one way round and then the other: seen from its side,
## and ever narrower.
const LIES: Array[Array] = [
	["OOOOOOOOO", "o#######o", ".o#####o.", "..ooooo.."],
	[".OOOOOOO.", ".o#####o.", "..o###o..", "...ooo..."],
	["...OOO...", "...o#o...", "...o#o...", "....o...."],
]
const TOOTH: Array[String] = ["WWW", "WWW", "W.W"]
## How the helmet flies: seconds, how high, how often round, and how far past the one it is off; and
## how fast it spins then, in turns a second, losing so much of that in each.
const FLIES: float = 0.42
const HIGH: float = 17.0
const ROUND: float = 1.5
const PAST: float = 15.0
const SPINS: float = 5.0
const SLOWS: float = 1.3
## How the tooth flies: seconds, how high, how far; how long it is seen for in all; and how many
## times in a second it blinks.
const TOOTH_FLIES: float = 0.5
const TOOTH_HIGH: float = 20.0
const TOOTH_FAR: float = 30.0
const TOOTH_STAYS: float = 1.0
const BLINKS: float = 7.0
## The shirt: how much it covers of the one that has it over its head, how far down and how wide to
## each side it goes at most, by how much each of its rows is narrower than that; and how wide its
## sleeves are waved, how fast, and how long they are.
const COVERS: float = 0.5
const DEEPEST: float = 14.0
const WIDEST: float = 11.0
const SHAPE: Array[float] = [-4.0, -2.0, -1.0, 0.0, 0.0, 1.0]
const LANES: Array[int] = [-2, 2, -1, 0, 1]
const WAVES: float = 0.95
const WAVES_FAST: float = 24.0
const SLEEVE: float = 8.0
const SIDES: Array[float] = [-1.0, 1.0]

static var _helmet: Array[EnforcerStamp] = EnforcerStamp.turned(HELMET, Vector2i(4, 2), STEPS)
static var _spinning: Array[EnforcerStamp] = _lying()
static var _tooth := EnforcerStamp.new(TOOTH, Vector2i(1, 1))


## The shirt over the head of [param foe], which looks to [param facing]: its top half is dark, and
## its arms wave.
static func paint_shirt(
	canvas: DrawerCanvas, foe: EnforcerFight.Foe, facing: float, now: float, inks: PackedColorArray
) -> void:
	var up := Vector2(-facing * sin(foe.turned), -cos(foe.turned))
	var side := Vector2(-up.y, up.x)
	var tall: float = 1.0 - foe.head.position.y
	var ahead: float = (foe.head.position.x + (foe.head.size.x - 1) / 2) * facing
	var top: Vector2 = foe.middle() + side * ahead + up * (tall - foe.tall * 0.5 + 1.0)
	var deep: float = minf(roundf(tall * COVERS) + 1.0, DEEPEST)
	var wide: float = maxf(minf(foe.half, tall * 0.36), foe.head.size.x * 0.5)
	wide = minf(wide, WIDEST)
	for each: float in SIDES:
		var from: Vector2 = top - up * deep * 0.6 + side * each * (wide - 1.0)
		var angle: float = 0.45 + WAVES * sin(now * WAVES_FAST + each * 1.4)
		var hand: Vector2 = from + (side * each * cos(angle) + up * sin(angle)) * SLEEVE
		for lane: int in LANES:
			var ink: Color = inks[1] if absi(lane) == 2 else inks[0]
			canvas.line(from + Vector2(0.0, lane), hand + Vector2(0.0, lane), ink)
		canvas.px_rect(Rect2i(Vector2i(hand.round()) - Vector2i.ONE, Vector2i(2, 3)), inks[2])
	var steps: int = roundi(deep)
	for i: int in steps + 1:
		# Narrow at the crown, as wide as its shoulders from the third row on.
		var half: float = wide + SHAPE[mini(i, SHAPE.size() - 1)]
		var row: Vector2 = top - up * i
		canvas.line(row - side * half, row + side * half, inks[3] if i == steps else inks[0])
		if i < steps:
			canvas.px(row - side * half, inks[1])
			canvas.px(row + side * half, inks[1])
	canvas.line(top - side * (wide + SHAPE[0]), top + side * (wide + SHAPE[0]), inks[1])


## The helmet that flew off a head at [param from] [param since] seconds ago, to [param way], and
## comes down [param past] pixels on.
static func paint_helmet(
	canvas: DrawerCanvas,
	from: Vector2,
	past: float,
	way: float,
	since: float,
	inks: PackedColorArray
) -> void:
	var row: float = canvas.floor_row() - 1.0
	var share: float = since / FLIES
	if share < 1.0:
		var at: Vector2 = from.lerp(Vector2(from.x + way * (past + PAST), row - 2.0), share)
		at.y -= 4.0 * HIGH * share * (1.0 - share)
		var step: int = posmod(roundi(ROUND * share * STEPS), STEPS)
		_helmet[step].paint(canvas, inks, at, way < 0.0)
		return
	var spun: float = since - FLIES
	var turns: float = SPINS * (1.0 - exp(-SLOWS * spun)) / SLOWS
	var face: int = posmod(int(turns * 4.0), 4)
	_spinning[face].paint(canvas, inks, Vector2(from.x + way * (past + PAST), row), way < 0.0)


## The tooth that flew out at [param from] [param since] seconds ago, to [param way].
static func paint_tooth(
	canvas: DrawerCanvas, from: Vector2, way: float, since: float, inks: PackedColorArray
) -> void:
	if since >= TOOTH_STAYS:
		return
	var row: float = canvas.floor_row() - 2.0
	var share: float = minf(since / TOOTH_FLIES, 1.0)
	var at: Vector2 = from.lerp(Vector2(from.x + way * TOOTH_FAR, row), share)
	at.y -= 4.0 * TOOTH_HIGH * share * (1.0 - share)
	_tooth.paint(canvas, inks, at)
	var beat: float = fposmod(since * BLINKS, 1.0)
	if beat < 0.45:
		var long: float = 4.0 if beat < 0.2 else 2.0
		canvas.line(at - Vector2(long, 0.0), at + Vector2(long, 0.0), Color.WHITE)
		canvas.line(at - Vector2(0.0, long), at + Vector2(0.0, long), Color.WHITE)


## The helmet on the ice, in the four quarters of a turn.
static func _lying() -> Array[EnforcerStamp]:
	var all: Array[EnforcerStamp] = []
	for face: int in [0, 1, 2, 1]:
		all.append(EnforcerStamp.new(PackedStringArray(LIES[face]), Vector2i(4, 3)))
	return all
