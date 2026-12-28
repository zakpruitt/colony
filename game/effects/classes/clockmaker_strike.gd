extends HeroStrike
## The Clockmaker's strike: the watch swings round its hand once on the chain, lashes out at the one
## it strikes and comes back into the hand, from wherever it is when that one falls first. The hand
## is empty until it does (its pose `bare`).

## The part that is the hand and the watch in it, and of it the pixel of the hand and the watch's
## middle one.
const HOLDS: StringName = &"weapon"
const HAND := Vector2(21, 19)
const WATCH := Vector2(23, 12)
## How far the watch is from the hand as its round begins and as it ends, how flat that round is,
## and how far over the hand its middle is.
const CHAIN: Vector2 = Vector2(6, 14)
const FLAT: float = 0.8
const ROUND_OVER: float = 2.0
## How far this side of the middle of the one it strikes it stops.
const SHORT: float = 4.0
## How far apart the links of the chain are.
const LINK: float = 2.0
## Half as long as each row of the watch is, from its middle down, and of the black inside its rim.
const RIM: Array[int] = [3, 3, 2, 1]
const FACE: Array[int] = [2, 2, 1]
## The pixels its two hands light, from its middle.
const HANDS: Array[Vector2] = [Vector2(0, 0), Vector2(0, -1), Vector2(1, 0)]

var _hand: Vector2 = Vector2.ZERO


func _init() -> void:
	_swing = {&"arm": Vector2(-0.42, 0.63), &"lean": Vector2(0.0, 0.1)}


func class_id() -> StringName:
	return &"clockmaker"


func _is_out() -> bool:
	return true


func _strikes_at() -> Vector2:
	return Vector2(mark.x - way * SHORT, mark.y)


func _borrow(sprite: CharacterSprite) -> void:
	sprite.hold_pose(&"bare")


func _place() -> void:
	_hand = on_figure(HOLDS, HAND)
	match stage:
		Stage.WINDING:
			var share: float = gone_by(began, leaves)
			at = _swung(share)
			if late.is_finite():
				at = late.lerp(at, share)
		Stage.OUT:
			var out: float = gone_by(leaves, lands)
			at = _swung(1.0).lerp(there, out * out)
		Stage.BACK:
			at = there.lerp(on_figure(HOLDS, WATCH), DrawerMath.ease_out(gone_by(lands, home)))


## Where the watch is on its way round the hand, [param share] of it gone.
func _swung(share: float) -> Vector2:
	var angle: float = share * TAU * way - PI / 2.0
	var long: float = lerpf(CHAIN.x, CHAIN.y, share)
	return _hand + Vector2(cos(angle) * long, sin(angle) * long * FLAT - ROUND_OVER)


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	var links: int = maxi(ceili(_hand.distance_to(at) / LINK), 1)
	for i: int in links:
		px(_hand.lerp(at, float(i) / links), worn.colour if i % 2 == 1 else worn.dim)
	var middle := Vector2i(at.round())
	for row: int in RIM.size():
		_two_rows(middle, row, RIM[row], worn.colour)
	for row: int in FACE.size():
		_two_rows(middle, row, FACE[row], dark)
	for lit: Vector2 in HANDS:
		px(Vector2(middle) + Vector2(lit.x * way, lit.y), worn.hot)


## The rows of a disc about [param middle] that are [param row] over it and under it, one and the
## same for 0, [param side] pixels to either side.
func _two_rows(middle: Vector2i, row: int, side: int, colour: Color) -> void:
	px_rect(Rect2i(middle.x - side, middle.y - row, side * 2 + 1, 1), colour)
	if row > 0:
		px_rect(Rect2i(middle.x - side, middle.y + row, side * 2 + 1, 1), colour)
