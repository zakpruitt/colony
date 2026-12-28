class_name LamplighterFlame
extends RefCounted
## The Lamplighter's flame, small and in whole pixels: as it stands on a weapon, a lamp or an enemy
## ([method stand]), as it hops from one to the next ([method hop]), and as it bursts where it is
## thrown at ([method burst]). It is white at its heart, hot around that and the class's colour at
## its tongue, which never stands still.

## Of a flame's height, from its foot: the share that is as wide as it gets, and the white one.
const WIDE_TO: float = 0.5
const HEART: float = 0.2
## Of a flame in the air: how tall it is, how many pixels of its trail are seen and how far behind
## each other, as a share of its way.
const HOPS_TALL: int = 5
const TRAIL: int = 6
const TRAIL_STEP: float = 0.045
## The ring where a flame has come to: from how far out to how far.
const RING: Vector2 = Vector2(4, 13)
## A burst: how many tongues, how far they reach, and how much further up than down.
const TONGUES: int = 7
const BURST: float = 10.0
const BURST_UP: float = 1.5


## Draws a flame of [param tall] rows on [param canvas], its foot at [param at]. [param beat] counts
## its flickers.
static func stand(
	canvas: DrawerCanvas, tone: DeepglowTone, at: Vector2, tall: int, beat: int
) -> void:
	var foot := Vector2i(at.round())
	if tall < 2:
		canvas.px(Vector2(foot), tone.hot if beat % 2 == 0 else Color.WHITE)
		return
	var wide: int = ceili(tall * WIDE_TO)
	var heart: int = ceili(tall * HEART)
	canvas.px_rect(Rect2i(foot.x - 1, foot.y - wide + 1, 3, wide), tone.colour)
	canvas.px_rect(Rect2i(foot.x, foot.y - wide + 1, 1, wide), tone.hot)
	canvas.px_rect(Rect2i(foot.x, foot.y - heart + 1, 1, heart), Color.WHITE)
	var top: int = tall - (1 if (beat + foot.x) % 3 == 0 else 0)
	for up: int in range(wide, top):
		var sway: int = (beat + up / 2 + foot.x) % 3 - 1
		var colour: Color = tone.hot if up * 3 <= tall * 2 else tone.colour
		canvas.px(Vector2(foot.x + sway, foot.y - up), colour)


## Draws a flame on its way from [param from] to [param to], [param share] of it gone, over a bow
## [param high] pixels high.
static func hop(
	canvas: DrawerCanvas,
	tone: DeepglowTone,
	from: Vector2,
	to: Vector2,
	share: float,
	high: float,
	beat: int
) -> void:
	for i: int in range(TRAIL, 0, -1):
		var behind: float = share - i * TRAIL_STEP
		if behind > 0.0:
			var at: Vector2 = LamplighterLook.over(from, to, behind, high)
			canvas.px(at, tone.hot if i < 3 else tone.colour if i < 5 else tone.dim)
	stand(canvas, tone, LamplighterLook.over(from, to, share, high), HOPS_TALL, beat)


## Draws the ring that opens about [param at] where a flame has come to, [param share] of it gone.
static func arrive(canvas: DrawerCanvas, colour: Color, at: Vector2, share: float) -> void:
	var size := Vector2.ONE * lerpf(RING.x, RING.y, DrawerMath.ease_out(share))
	var dashed: Vector3 = Vector3.ZERO
	if share > 0.4:
		dashed = DrawerCanvas.dashes(size, 3, 2 + int(share * 4.0), share)
	canvas.ring(at, size, colour, dashed, DrawerCanvas.RING_POINTS, canvas.floor_row())


## Draws a burst about [param at], [param share] of it gone: tongues that shoot up further than
## down. [param salt] is its steady randomness.
static func burst(
	canvas: DrawerCanvas, tone: DeepglowTone, at: Vector2, share: float, salt: int
) -> void:
	var out: float = DrawerMath.ease_out(share)
	for tongue: int in TONGUES:
		var way: Vector2 = Vector2.from_angle(TAU * tongue / TONGUES - PI / 2.0)
		way.y *= BURST_UP if way.y < 0.0 else 1.0 / BURST_UP
		var far: float = BURST * lerpf(0.6, 1.0, LamplighterLook.chance(salt, tongue))
		var colour: Color = Color.WHITE if share < 0.35 else tone.hot
		canvas.line(at + way * far * out * out, at + way * far * out, colour)
	if share < 0.5:
		canvas.px_rect(Rect2i(Vector2i(at.round()) - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)
