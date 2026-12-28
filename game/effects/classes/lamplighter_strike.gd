extends HeroStrike
## The Lamplighter's strike: the flame swells in the lantern as it is lifted, hops out of it and
## falls in an arc on the one it strikes, leaving sparks. The lantern burns on, and nothing comes
## back: when that one falls first, the flame goes out where it is.

const LANTERN: StringName = &"weapon"
## How high over the straight way to its target the flame hops.
const ARC: float = 12.0
## The tongue of the flame flickers this many times a tick.
const FLICKERS: float = 1.5
## Its tail: how many pixels, and how far apart they are on its way, as a share of it.
const TAIL: int = 4
const TAIL_STEP: float = 0.05
## It leaves a spark every this many pixels of its way, which lives this many seconds and falls.
const SPARK_EVERY: float = 7.0
const SPARK_LIFE: float = 0.45
const SPARK_FALL: float = 50.0
## The share of the wind-up after which the flame is seen to swell in the lantern.
const SWELLS_AT: float = 0.35
## How many embers fall from a flame that goes out in the air.
const EMBERS: int = 4

## Where the lantern was as the flame left it, and how far it had come when it left a spark last.
var _left: Vector2 = Vector2.ZERO
var _shed: float = 0.0


func _init() -> void:
	_least_out = 3.0
	_most_back = 1.0
	_swing = {&"arm": Vector2(-0.45, 0.52), &"lean": Vector2(0.0, 0.09)}


func class_id() -> StringName:
	return &"lamplighter"


func _began() -> void:
	_shed = 0.0


func _lost() -> void:
	if not turned:
		return
	for i: int in EMBERS:
		var drift := Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-10.0, 6.0))
		spark(at, drift, tone().colour if i % 2 == 0 else tone().dim, SPARK_LIFE, SPARK_FALL)


func _place() -> void:
	if turned:
		return  # it goes out where it is
	if stage == Stage.WINDING:
		_left = on_figure(LANTERN, LamplighterCompanion.WICK)
	var gone: float = gone_by(leaves, lands)
	at = _on_its_way(gone)
	var come: float = _left.distance_to(mark) * gone
	if stage == Stage.OUT and come - _shed >= SPARK_EVERY:
		_shed = come
		var drift := Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-14.0, 4.0))
		spark(at, drift, tone().colour, SPARK_LIFE, SPARK_FALL)


## Where the flame is with [param gone] of its way behind it.
func _on_its_way(gone: float) -> Vector2:
	return _left.lerp(mark, gone) - Vector2(0.0, sin(gone * PI) * ARC)


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	if stage == Stage.WINDING:
		if gone_by(began, leaves) > SWELLS_AT:
			_draw_flame(at, worn, worn.hot)
	elif stage == Stage.OUT:
		var gone: float = gone_by(leaves, lands)
		for i: int in range(TAIL, 0, -1):
			if gone >= i * TAIL_STEP:
				var behind: Vector2 = _on_its_way(gone - i * TAIL_STEP)
				px(behind, worn.colour if i <= 2 else worn.dim)
		_draw_flame(at, worn, worn.colour)
	elif turned:
		var left: float = 1.0 - gone_by(lands, home)
		px(at, worn.hot if left > 0.5 else worn.dim)
		if left > 0.5:
			px(at + Vector2.UP, worn.colour)


## A flame with its heart at [param spot], [param glow] its body's colour: three pixels wide, its
## tongue flickering to and fro.
func _draw_flame(spot: Vector2, worn: DeepglowTone, glow: Color) -> void:
	var heart := Vector2i(spot.round())
	px_rect(Rect2i(heart.x - 1, heart.y - 1, 3, 3), glow)
	px_rect(Rect2i(heart.x, heart.y - 1, 1, 3), worn.hot)
	px(heart, Color.WHITE)
	var aside: int = roundi(now * FLICKERS) % 2
	px(heart + Vector2i(aside, -2), worn.colour)
	px(heart + Vector2i(aside, -3), worn.dim)
