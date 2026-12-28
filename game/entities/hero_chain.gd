class_name HeroChain
extends RefCounted
## A short chain of links that hangs from a point on a hero and lags behind it as the hero stands,
## runs and turns: what a ribbon ([HeroCloth]) and the Charmer's snake are drawn along.
##
## Its links live in the pixels of the hero's parent, divided by the hero's own scale (the world's,
## for a hero in the [World]), y growing downward: gravity is the world's, so a fallen hero's chain
## lies on the floor. Whoever draws along it moves it on once a frame ([method follow]).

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
## The longest frame it moves by, in seconds: a stall does not fling it.
const MAX_STEP: float = 0.1
## A move in one frame further than this many pixels, and further than JUMP_RUNS times what the
## world's fastest run ([constant World.RUN_SPEED]) covers in that frame at the pace, is a hero
## placed, not moved: the chain is laid out anew behind it.
const JUMP: float = 16.0
const JUMP_RUNS: float = 2.0

## The links, anchor first.
var links: PackedVector2Array = []
## True from the first frame it has hung.
var laid: bool = false
## How many of its links, from the first, are drawn two rows deep: they lie a pixel higher.
var deep: int = 0
## How many times as high as cloth it waves.
var sway: float = 1.0

## A link's length, how much lower than the one before each rests, and its hero's body at rest,
## facing right, in pixels from the pivot pixel: what a fallen hero lies on. The body is read from
## the sheet as the chain is first hung, when its hero has all that belongs to it.
var _length: float
var _drop: float
var _box: Rect2
var _sheet: PixelSheet
var _time: float = 0.0


## A chain of [param count] links, each [param length] pixels long and resting [param drop] lower
## than the one before, on a hero drawn from [param sheet].
func _init(sheet: PixelSheet, count: int, length: float, drop: float = DROP) -> void:
	links.resize(count)
	_length = length
	_drop = drop
	_sheet = sheet


## Moves it on by [param delta] seconds (at most [constant MAX_STEP]) as it hangs from
## [param anchor] on [param hero], mirrored or not: each link eases toward its place behind the one
## before, waving [param phase] radians along its wave. Laid out straight instead on its first
## frame, after the hero was placed somewhere new (see [constant JUMP]), and while [param held].
## From a hero lying on the floor it hangs a whole link length lower a link.
func follow(
	hero: Node2D, mirrored: bool, anchor: Vector2, delta: float, phase: float, held: bool = false
) -> void:
	var zoom: float = zoom_of(hero)
	if not laid:
		_box = _body_box(_sheet, hero as CharacterSprite)
	# The middle of the lowest row a link may lie on.
	var lowest: float = floorf(SpriteBounds.floor_edge(hero, _box, mirrored) / zoom) - 0.5
	var behind: float = _length if mirrored else -_length
	var drop: float = lerpf(_drop, _length, absf(sin(hero.rotation)))
	var jump: float = maxf(JUMP, JUMP_RUNS * World.RUN_SPEED * GamePace.RATE * delta / zoom)
	if held or not laid or anchor.distance_to(links[0]) > jump:
		laid = true
		_lay(anchor, Vector2(behind, drop).normalized() * _length, lowest)
		return
	var seconds: float = minf(delta, MAX_STEP)
	_time += seconds
	_swing(
		anchor, Vector2(behind, drop), seconds, _time * WAVE_SPEED + links.size() + phase, lowest
	)


## How many of the world's pixels one of [param hero]'s own is.
static func zoom_of(hero: Node2D) -> float:
	return maxf(absf(hero.scale.y), 0.001)


## Lays the links out straight from [param anchor], each [param gap] past the one before, none lower
## than [param lowest].
func _lay(anchor: Vector2, gap: Vector2, lowest: float) -> void:
	for index: int in links.size():
		var at: Vector2 = anchor + gap * index
		var low: float = lowest - 1.0 if index < deep else lowest
		links[index] = Vector2(at.x, minf(at.y, low))


## Moves the links on by [param seconds]: the first to [param anchor], each other toward its place
## [param gap] past the one before, [param turn] radians along its wave; none lower than
## [param lowest].
func _swing(anchor: Vector2, gap: Vector2, seconds: float, turn: float, lowest: float) -> void:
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


## The opaque pixels of [param sheet]'s parts at rest, facing right, from its pivot pixel, but for
## those that [param hero]'s companion plays off the figure.
static func _body_box(sheet: PixelSheet, hero: CharacterSprite) -> Rect2:
	var beside: HeroCompanion = hero.companion if hero != null else null
	var box := Rect2i()
	for part_name: String in sheet.part_names:
		if beside != null and beside.plays(StringName(part_name)):
			continue
		var part: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		if part.size == Vector2i.ZERO:
			continue
		part.position -= sheet.pivot
		box = part if box.size == Vector2i.ZERO else box.merge(part)
	return Rect2(box)
