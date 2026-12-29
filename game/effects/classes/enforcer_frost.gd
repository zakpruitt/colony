class_name EnforcerFrost
extends RefCounted
## The cold of the Enforcer's Frozen Puck: the smoke that comes off the puck, and the ice that sets
## round the feet of those it has gone through. Static functions only.

## The smoke: how many wisps there are, how far apart, how long each is and how high they get, and
## how many pixels a second they rise.
const WISPS: int = 3
const WISPS_APART: float = 2.0
const WISP: int = 3
const WISP_HIGH: float = 10.0
const WISP_RISES: float = 17.0
## The ice: a shard for each of these shares of the way from the feet's middle to their side, as
## tall as this and leaning as far out, in pixels; and the seconds it takes to set.
const SHARDS: Array[Vector3] = [
	Vector3(-1.0, 4.0, -2.0),
	Vector3(-0.5, 6.0, -1.0),
	Vector3(0.05, 4.0, 0.0),
	Vector3(0.5, 7.0, 1.0),
	Vector3(1.0, 4.0, 2.0),
]
const SETS: float = 0.12


## The colour of that ice for a hero that wears [param worn].
static func ice_of(worn: DeepglowTone) -> Color:
	return EnforcerCompanion.ice_colour(worn, EnforcerCompanion.THICK)


## Paints on [param canvas] the smoke that stands over the puck at [param at], [param now] seconds
## into its move, in the colours of [param worn].
static func smoke(canvas: DrawerCanvas, at: Vector2, now: float, worn: DeepglowTone) -> void:
	for i: int in WISPS:
		var up: float = fposmod(now * WISP_RISES + i * WISP_HIGH / WISPS, WISP_HIGH)
		for y: int in WISP:
			var high: float = up + y
			var aside: float = sin(high * 0.8 + i * 2.0) * (0.5 + high * 0.15)
			var lit: Color = worn.colour if high < WISP_HIGH * 0.5 else worn.dim
			canvas.px(at + Vector2((i - 1) * WISPS_APART + aside, -2.0 - high), lit)


## Paints on [param canvas] the ice that set [param since] seconds ago round the feet at
## [param feet], which reach [param half] pixels to each side.
static func set_round(
	canvas: DrawerCanvas, feet: Vector2, half: float, since: float, worn: DeepglowTone
) -> void:
	var grown: float = clampf(since / SETS, 0.0, 1.0)
	var ice: Color = ice_of(worn)
	var row: float = feet.y - 1.0
	var out: int = roundi((half + 1.0) * grown)
	canvas.px_rect(Rect2i(roundi(feet.x) - out, roundi(row), out * 2 + 1, 1), ice)
	for shard: Vector3 in SHARDS:
		var root := Vector2(roundf(feet.x + shard.x * half), row)
		var tip: Vector2 = root + Vector2(shard.z, -shard.y) * grown
		var inner: float = 1.0 if shard.x <= 0.0 else -1.0
		canvas.line(root + Vector2(inner, 0.0), root + Vector2(inner, -shard.y * 0.4 * grown), ice)
		canvas.line(root, tip, ice)
		canvas.px(root.lerp(tip, 0.6), worn.colour)
		canvas.px(tip, worn.hot)
