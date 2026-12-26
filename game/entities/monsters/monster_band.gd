class_name MonsterBand
extends RefCounted
## The trail a swung claw, blade or club leaves, for a script's [method MonsterMoves.draw]: the
## pixels about a middle between two radii and two angles, row by row. Worked out once, by a
## script's first monster, and kept in a static of that script. Along a row inside the sweep the
## angle only rises or only falls, so what is drawn of a row is one run of columns, its outer
## half hot.

## Further than any band reaches from its middle: an open side of a row's span stops here, so
## it rounds to a column.
const REACH: float = 64.0

## The angles the stroke sweeps from and to (degrees, 0 forward, negative up).
var from: float
var to: float

## Each row's height from the middle, its first and last column, and the first column of its
## outer, hot, half.
var _rows: PackedInt32Array = []
var _firsts: PackedInt32Array = []
var _lasts: PackedInt32Array = []
var _hots: PackedInt32Array = []


## The band between [param radii], swept from [param from_angle] to [param to_angle].
func _init(radii: Vector2, from_angle: float, to_angle: float) -> void:
	from = from_angle
	to = to_angle
	var low: float = minf(from, to)
	var high: float = maxf(from, to)
	var most: int = ceili(radii.y) + 1
	for y: int in range(-most, most + 1):
		var first: int = most + 1
		var last: int = -most - 1
		var hot: int = most + 1
		for x: int in range(-most, most + 1):
			var distance: float = Vector2(x, y).length()
			if distance < radii.x or distance > radii.y:
				continue
			var angle: float = rad_to_deg(atan2(y, x))
			if angle < low or angle > high:
				continue
			first = mini(first, x)
			last = maxi(last, x)
			if (distance - radii.x) / (radii.y - radii.x) > 0.5:
				hot = mini(hot, x)
		if first <= last:
			_rows.append(y)
			_firsts.append(first)
			_lasts.append(last)
			_hots.append(mini(hot, last + 1))


## Draws it for [param moves] about [param middle], [param share] of the stroke gone: from where
## the stroke has reached (all of the sweep by half its time) back to where it trails, which sets
## out later and comes up with it at the end.
func draw(
	moves: MonsterMoves, canvas: CanvasItem, middle: Vector2, share: float, light: DeepglowTone
) -> void:
	var reached: float = lerpf(from, to, clampf(share * 2.0, 0.0, 1.0))
	var trails: float = lerpf(from, to, clampf(share * 1.3 - 0.3, 0.0, 1.0))
	var low: float = minf(reached, trails)
	var high: float = maxf(reached, trails)
	var low_cot: float = MonsterMoves.cot(low)
	var high_cot: float = MonsterMoves.cot(high)
	for row: int in _rows.size():
		var y: int = _rows[row]
		var span: Vector2 = MonsterMoves.angle_span(y, low, high, low_cot, high_cot)
		var first: int = maxi(_firsts[row], ceili(clampf(span.x, -REACH, REACH) - 0.0001))
		var last: int = mini(_lasts[row], floori(clampf(span.y, -REACH, REACH) + 0.0001))
		if first > last:
			continue
		var hot: int = _hots[row]
		var pale: int = mini(last, hot - 1) - first + 1
		moves.rect(canvas, middle + Vector2(first, y), Vector2(pale, 1.0), light.colour)
		var outer: int = maxi(first, hot)
		moves.rect(canvas, middle + Vector2(outer, y), Vector2(last - outer + 1, 1.0), light.hot)
