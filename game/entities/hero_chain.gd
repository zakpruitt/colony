class_name HeroChain
extends RefCounted
## How a short chain of links hangs from a point on a hero and lags behind it as the hero stands,
## runs and turns: what a ribbon ([HeroCloth]) and the Charmer's snake are drawn along. Static
## functions only; whoever draws along a chain holds its links, anchor first, in whole-pixel units
## of its own: y grows downward.

## How much lower than the one before each link of cloth rests, in pixels.
const DROP: float = 0.5
## The wave along the chain: radians a second, radians from one link to the next, and its height in
## pixels at the anchor and how much that grows each link.
const WAVE_SPEED: float = 5.0
const WAVE_SHIFT: float = 0.8
const WAVE_HEIGHT: float = 0.5
const WAVE_GROWTH: float = 0.12
## The share of its gap a link has still to close after a second of easing; each link further out
## eases EASE_FADE more slowly.
const EASE_LEFT: float = 1e-7
const EASE_FADE: float = 0.03
## No link is further than this many link lengths from the one before.
const STRETCH: float = 1.5


## Lays [param links] out straight from [param anchor], each [param gap] past the one before, none
## lower than [param lowest], the first [param deep] of them a pixel higher.
static func lay(
	links: PackedVector2Array, anchor: Vector2, gap: Vector2, lowest: float, deep: int = 0
) -> void:
	for index: int in links.size():
		var at: Vector2 = anchor + gap * index
		var low: float = lowest - 1.0 if index < deep else lowest
		links[index] = Vector2(at.x, minf(at.y, low))


## Moves [param links] on by [param seconds]: the first to [param anchor], each other toward its
## place [param gap] past the one before, waving [param sway] times as high as cloth, [param turn]
## radians along its wave; none lower than [param lowest], the first [param deep] of them a pixel
## higher.
static func swing(
	links: PackedVector2Array,
	anchor: Vector2,
	gap: Vector2,
	seconds: float,
	turn: float,
	sway: float,
	lowest: float,
	deep: int = 0
) -> void:
	var before := Vector2(anchor.x, minf(anchor.y, lowest - 1.0 if deep > 0 else lowest))
	links[0] = before
	var reach: float = STRETCH * absf(gap.x)
	# What each link has still to close of its gap: one link's share is the last one's, eased less.
	var left: float = pow(EASE_LEFT, seconds)
	var slower: float = pow(EASE_LEFT, -EASE_FADE * seconds)
	var height: float = WAVE_HEIGHT * sway
	var growth: float = WAVE_GROWTH * sway
	for index: int in range(1, links.size()):
		left *= slower
		height += growth
		turn -= WAVE_SHIFT
		var target := Vector2(before.x + gap.x, before.y + gap.y + height * sin(turn))
		var way: Vector2 = target + (links[index] - target) * left - before
		if way.length_squared() > reach * reach:
			way = way.limit_length(reach)
		before += way
		var low: float = lowest - 1.0 if index < deep else lowest
		if before.y > low:
			before.y = low
		links[index] = before
