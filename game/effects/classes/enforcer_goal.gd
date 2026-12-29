class_name EnforcerGoal
extends RefCounted
## A small goal at the far end of the rink in one of the Enforcer's moves, its mouth towards the
## Enforcer: it comes up out of the ice, its net bulges as a puck goes in, and of the lamps on it
## one more is lit for each. All its times are ages of the act that has it.

## Seconds it takes to come up and to go.
const RISES: float = 0.25
const SINKS: float = 0.25
## Its pixels: how high it is, how deep over the ice, how far back its roof goes and how high it is
## at the back; and how far apart the strings of its net are.
const TALL: int = 27
const DEEP: int = 20
const ROOF: int = 11
const BACK: int = 7
const MESH: int = 5
## The net bulges by so many pixels, for so many seconds.
const BULGE: int = 3
const BULGES: float = 0.45
## The lamps: how many, how far the first is behind the post, and one behind another; the colour of
## one that is lit, and of its glass between two flashes; and how often it flashes in a second.
const LAMPS: int = 3
const FIRST: int = 1
const APART: int = 4
const RED := Color(1.0, 0.18, 0.22)
const DARK_RED := Color(0.6, 0.08, 0.12)
const FLASHES: float = 6.0
## The rays of one that has just come on: seconds, and how long they are; and of the big one.
const RAYS: float = 0.24
const LONG: float = 5.0
const BIG_RAYS: float = 0.7
const BIG_LONG: float = 9.0

## The goal by how far its net bulges.
static var _nets: Array[EnforcerStamp] = _hung()

## The column of its post, the floor's row, and the way its net lies from there: 1 to the right, -1
## to the left.
var x: float = 0.0
var row: float = 0.0
var way: float = 1.0
## When it began to come up, when it begins to go, and when a puck went in last.
var rose: float = -INF
var goes: float = INF
var struck: float = -INF
## When each lamp came on, when they all went out, and when the big one came on.
var lit := PackedFloat32Array()
var out: float = INF
var big: float = INF


## A puck goes in at [param now], and a lamp comes on: the big one, once the others are out.
func score(now: float) -> void:
	struck = now
	if now >= out:
		big = now
	else:
		lit.append(now)


## How much of it is up at [param now], 0 to 1 and a little over.
func up(now: float) -> float:
	if now >= goes:
		return 1.0 - clampf((now - goes) / SINKS, 0.0, 1.0)
	return EnforcerLook.back_out((now - rose) / RISES) if now > rose else 0.0


## The middle of its mouth.
func mouth() -> Vector2:
	return Vector2(x + way * 3.0, row - TALL * 0.5)


## Paints it on [param canvas] at [param now], in [param inks].
func paint(canvas: DrawerCanvas, now: float, inks: PackedColorArray) -> void:
	var share: float = up(now)
	if share <= 0.0:
		return
	var left: float = clampf(1.0 - (now - struck) / BULGES, 0.0, 1.0) if now >= struck else 0.0
	var foot := Vector2(x, row - 1.0 + roundf(TALL * (1.0 - share)))
	_nets[roundi(left * BULGE)].paint(canvas, inks, foot, way < 0.0)
	var top: float = foot.y - TALL
	if now >= big:
		_paint_big(canvas, Vector2(x + way * (FIRST + APART + 1), top), now)
		return
	for i: int in LAMPS:
		var at := Vector2(x + way * (FIRST + 1 + i * APART), top)
		_paint_lamp(canvas, at, now - lit[i] if i < lit.size() and now < out else -1.0, inks)


## A lamp whose foot is at [param at], on for [param since] seconds, off below 0.
func _paint_lamp(canvas: DrawerCanvas, at: Vector2, since: float, inks: PackedColorArray) -> void:
	if at.y >= row:
		return
	var glass := Rect2i(roundi(at.x) - 1, roundi(at.y) - 2, 3, 3)
	if since < 0.0:
		canvas.px_rect(glass, inks[0])
		canvas.px_rect(Rect2i(glass.position + Vector2i(0, 2), Vector2i(3, 1)), inks[1])
		canvas.px(Vector2(at.x, at.y - 3.0), inks[1])
		return
	var red: Color = RED if fposmod(since * FLASHES, 1.0) < 0.6 else DARK_RED
	canvas.px_rect(glass, red)
	canvas.px(Vector2(at.x, at.y - 3.0), red)
	canvas.px(at - Vector2(0.0, 1.0), Color.WHITE)
	if since < RAYS:
		_paint_rays(canvas, at - Vector2(0.0, 1.0), 4.0, LONG * (1.0 - since / RAYS), 0.0)


## The big one, its foot at [param at].
func _paint_big(canvas: DrawerCanvas, at: Vector2, now: float) -> void:
	if at.y >= row:
		return
	var since: float = now - big
	var red: Color = RED if fposmod(since * FLASHES, 1.0) < 0.6 else DARK_RED
	var foot := Vector2i(at.round())
	for y: int in 6:
		var half: int = 5 if y < 3 else 8 - y
		canvas.px_rect(Rect2i(foot.x - half, foot.y - y, 2 * half + 1, 1), red)
	canvas.px_rect(Rect2i(foot.x - 2, foot.y - 3, 5, 2), Color.WHITE)
	if since < BIG_RAYS:
		var long: float = BIG_LONG * (1.0 - since / BIG_RAYS)
		_paint_rays(canvas, at - Vector2(0.0, 2.0), 8.0, long, since * 2.5)


## Rays out of a lamp at [param at], [param from] pixels from it on, [param long] of them, turned by
## [param turned] radians.
static func _paint_rays(
	canvas: DrawerCanvas, at: Vector2, from: float, long: float, turned: float
) -> void:
	for i: int in 8:
		var along := Vector2.from_angle(TAU * i / 8.0 + turned)
		if long >= 1.0 and (turned != 0.0 or along.y < 0.1):
			canvas.line(at + along * from, at + along * (from + long), RED)


## The goal as its net hangs, and with it bulging by one pixel more each, held by the foot of its
## post: that and the bar over it lit, and behind them the net, dark, which slopes down to its back.
static func _hung() -> Array[EnforcerStamp]:
	var all: Array[EnforcerStamp] = []
	for bulge: int in BULGE + 1:
		var tops := PackedInt32Array()
		var back: int = DEEP + bulge
		for column: int in back + 1:
			var slope: float = clampf(float(column - ROOF) / (back - ROOF), 0.0, 1.0)
			tops.append(roundi((TALL - BACK) * pow(slope, 1.3)))
		var rows := PackedStringArray()
		for y: int in TALL:
			var line: String = ""
			for column: int in back + 1:
				line += _ink_at(column, y, tops)
			rows.append(line)
		all.append(EnforcerStamp.new(rows, Vector2i(0, TALL - 1)))
	return all


## The letter for the goal's pixel [param column] behind its post and [param y] under its bar, the
## net's upper edge being at [param tops].
static func _ink_at(column: int, y: int, tops: PackedInt32Array) -> String:
	if column == 0 or (y == 0 and column <= ROOF):
		return "O"
	var above: int = tops[column]
	if y < mini(above, tops[column - 1] + 1):
		return "."
	if y <= above or column == tops.size() - 1:
		return "m"
	var strung: bool = posmod(column + y, MESH) == 0 or posmod(column - y, MESH) == 0
	return "n" if strung or y == TALL - 1 else "."
