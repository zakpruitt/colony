class_name ReaperSmear
extends RefCounted
## What the Reaper's blade leaves in the air as it swings: a band of pixels about its shoulder, for
## one radius. They are worked out once, as the first look that swings so far is made, and walked by
## index: nothing is asked for the colour of each.

## From where to where the blade is swept (degrees, 0 straight up, toward the enemies) and how thick
## the band is. Its outer part is the brighter, and its tail that much thinner.
const SWEEP: Vector2 = Vector2(-60.0, 112.0)
const THICK: float = 3.0
const HOT: float = 0.55
const THINS: float = 0.8

static var _made: Dictionary[float, ReaperSmear] = {}

## The pixels in the order they are swept, from the shoulder of one that faces right; and for each
## its share of the sweep (0 at its start) and of the band (0 inside).
var _at := PackedVector2Array()
var _along := PackedFloat32Array()
var _across := PackedFloat32Array()


## The band that is [param radius] pixels about the shoulder on its outside.
static func of(radius: float) -> ReaperSmear:
	if not _made.has(radius):
		_made[radius] = ReaperSmear.new()
		_made[radius]._work_out(radius)
	return _made[radius]


## Paints on [param canvas], about [param shoulder], what lies between the two shares in
## [param swept] of the sweep of one that faces [param way]: [param hot] outside, [param cold]
## inside.
func draw(
	canvas: DrawerCanvas, shoulder: Vector2, way: int, swept: Vector2, hot: Color, cold: Color
) -> void:
	var middle := Vector2i(shoulder.round())
	var thins: float = THINS / maxf(swept.y - swept.x, 0.001)
	for i: int in range(_along.bsearch(swept.x), _along.size()):
		var along: float = _along[i]
		if along > swept.y:
			return
		var across: float = _across[i]
		if across < (swept.y - along) * thins:
			continue
		var off := Vector2i(_at[i])
		var place := Vector2i(middle.x + way * off.x, middle.y + off.y)
		canvas.px_rect(Rect2i(place, Vector2i.ONE), hot if across > HOT else cold)


func _work_out(radius: float) -> void:
	var found: Array[Vector4] = []
	var most: int = ceili(radius)
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var across: float = (Vector2(x, y).length() - radius + THICK) / THICK
			var turned: float = fposmod(rad_to_deg(atan2(x, -y)) - SWEEP.x, 360.0)
			var along: float = turned / (SWEEP.y - SWEEP.x)
			if across >= 0.0 and across <= 1.0 and along <= 1.0:
				found.append(Vector4(along, across, x, y))
	found.sort()
	for each: Vector4 in found:
		_along.append(each.x)
		_across.append(each.y)
		_at.append(Vector2(each.z, each.w))
