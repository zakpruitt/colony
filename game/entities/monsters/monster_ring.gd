class_name MonsterRing
extends RefCounted
## Every place a one-pixel ring about a middle can hold as it grows from [member radii]'s first
## radius to its last, for [method MonsterMoves.draw_halo]: worked out once, by a script's first
## monster, and kept in a static of that script.

## The ring's first and last radius.
var radii: Vector2
## Each place from the middle, nearer distances first, with its distance and whether it is lit
## (1) once the ring is dashed.
var at: PackedVector2Array = []
var far: PackedFloat32Array = []
var dash: PackedByteArray = []
## Where in those the places [code]k[/code] to [code]k + 1[/code] pixels out begin, by
## [code]k[/code].
var starts: PackedInt32Array = []


## The places for radii [param from_to], dashed into [param dashes] about the ring: two passes
## over the square, counting each whole distance's places and then setting them.
func _init(from_to: Vector2, dashes: int) -> void:
	radii = from_to
	var most: int = ceili(radii.y) + 1
	var counts: PackedInt32Array = []
	counts.resize(most + 2)
	counts.fill(0)
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var distance: float = Vector2(x, y).length()
			if distance <= radii.y and distance >= radii.x - 1.0:
				counts[floori(distance) + 1] += 1
	starts.resize(most + 2)
	starts.fill(0)
	for k: int in range(1, most + 2):
		starts[k] = starts[k - 1] + counts[k]
	var size: int = starts[most + 1]
	at.resize(size)
	far.resize(size)
	dash.resize(size)
	var next: PackedInt32Array = starts.duplicate()
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var distance: float = Vector2(x, y).length()
			if distance <= radii.y and distance >= radii.x - 1.0:
				var index: int = next[floori(distance)]
				next[floori(distance)] += 1
				at[index] = Vector2(x, y)
				far[index] = distance
				var around: float = (rad_to_deg(atan2(x, -y)) + 180.0) / 360.0
				dash[index] = 1 if floori(around * dashes) % 2 == 1 else 0
