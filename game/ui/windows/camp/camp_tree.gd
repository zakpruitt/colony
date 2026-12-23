class_name CampTree
extends CampGreatWork
## The Elder Tree in [CampScene]. From [constant FIREFLIES_FROM] fireflies wander under its crown,
## and from [constant PETALS_FROM] petals fall from it. Each is placed by the time alone and drawn
## on [member life], so nothing is made or kept for them.

const TREE: StringName = &"elder_tree"
const FIREFLIES_FROM: int = 3
const PETALS_FROM: int = 4
const FIREFLIES: int = 6
const PETALS: int = 12
## Sprite pixels: half the crown's width, how high over the ground a petal starts, and half the
## width and the height of the room the fireflies keep to.
const CROWN_HALF: float = 26.0
const CROWN_FOOT: float = 24.0
const FLY_ROOM: Vector2 = Vector2(22, 9)
const FLY_HEIGHT: float = 11.0
## Seconds a petal takes to the ground, and a firefly's light from dark to dark.
const FALL_SECONDS: float = 6.0
const GLOW_SECONDS: float = 2.6
const FLY_COLOUR: StringName = &"mossy_hollow_flora"

## Where the fireflies and petals are drawn, over the look.
var life: Node2D

var _fly: Color
var _petal: Color
var _petal_hot: Color


func _init() -> void:
	super(TREE)
	name = "CampTree"
	light = &"mossy_hollow_7"


func _make_over() -> void:
	_fly = Deepglow.colour(FLY_COLOUR)
	_petal = Deepglow.colour(TreeDrift.PETAL)
	_petal_hot = Deepglow.colour(TreeDrift.PETAL_HOT)
	life = Node2D.new()
	life.name = "Life"
	life.visible = false
	life.draw.connect(_draw_life)
	_holder.add_child(life)


## Its light at [param stage]: its fireflies' under the crown, then its blossom's.
static func lamp_at(stage: int) -> CampLight.Light:
	if stage >= PETALS_FROM:
		return CampLight.Light.new(TREE, Vector2(0, -26), TreeDrift.PETAL, 46.0, 0.2, false)
	if stage >= FIREFLIES_FROM:
		return CampLight.Light.new(TREE, Vector2(0, -12), FLY_COLOUR, 34.0, 0.16, false)
	return null


func _staged() -> void:
	life.visible = _stage >= FIREFLIES_FROM


func _live() -> void:
	if life.visible:
		life.queue_redraw()


## Where firefly [param index] is at [param time] seconds, in sprite pixels from the spot.
static func fly_at(index: int, time: float) -> Vector2:
	var own: float = index * 2.4
	var across: float = sin(time * 0.31 + own) * 0.7 + sin(time * 0.83 + own * 1.7) * 0.3
	var up: float = sin(time * 0.47 + own * 1.3)
	return Vector2(across * FLY_ROOM.x, -FLY_HEIGHT - up * FLY_ROOM.y)


## Where petal [param index] is at [param time] seconds, in sprite pixels from the spot.
static func petal_at(index: int, time: float) -> Vector2:
	var fallen: float = fposmod(time / FALL_SECONDS + index / float(PETALS), 1.0)
	var from: float = (fposmod(index * 0.618, 1.0) * 2.0 - 1.0) * CROWN_HALF
	return Vector2(from + sin(time * 1.4 + index) * 3.0 - fallen * 6.0, (fallen - 1.0) * CROWN_FOOT)


func _draw_life() -> void:
	for index: int in FIREFLIES:
		var glow: float = sin(TAU * (_time / GLOW_SECONDS + index * 0.37))
		if glow > -0.2:
			life.draw_rect(Rect2(fly_at(index, _time).round(), Vector2.ONE), _fly)
	if _stage < PETALS_FROM:
		return
	for index: int in PETALS:
		var colour: Color = _petal_hot if index % 3 == 0 else _petal
		life.draw_rect(Rect2(petal_at(index, _time).round(), Vector2.ONE), colour)
