class_name WitchDoctorStamp
extends RefCounted
## One of the ability sheet's stamps (a doll, a skull, its jaw, the curse mark), turned into runs
## once as it is made: each row's stretch of one character is one rectangle of [member scale]
## pixels a cell. Its characters are of two kinds, the stamp's body and the one [param lit]
## names (eyes); a dot is left out. Each run has a steady rank from 0 to 1, so a stamp can form
## or dissolve run by run ([method draw]'s [param shown]) without a pixel turning translucent.

var width: int = 0
var height: int = 0
var _x := PackedInt32Array()
var _y := PackedInt32Array()
var _w := PackedInt32Array()
var _lit := PackedByteArray()
var _rank := PackedFloat32Array()
var _scale: int = 1


func _init(rows: Array[String], scale: int, lit: String = "") -> void:
	_scale = scale
	height = rows.size() * scale
	for j: int in rows.size():
		var row: String = rows[j]
		width = maxi(width, row.length() * scale)
		var i: int = 0
		while i < row.length():
			var cell: String = row[i]
			var from: int = i
			while i < row.length() and row[i] == cell:
				i += 1
			if cell == ".":
				continue
			_x.append(from * scale)
			_y.append(j * scale)
			_w.append((i - from) * scale)
			_lit.append(1 if cell == lit else 0)
			var n: float = float(_x.size()) * 12.9898 + 78.233
			_rank.append(fposmod(sin(n) * 43758.5453, 1.0))


## How many runs it is made of.
func runs() -> int:
	return _x.size()


## Draws it with its top left at [param at], its body in [param body] and its lit cells in
## [param lit]; only the runs ranked under [param shown] (0 none, 1 all).
func draw(drawer: ClassDrawer, at: Vector2i, body: Color, lit: Color, shown: float = 1.0) -> void:
	for i: int in _x.size():
		if _rank[i] >= shown:
			continue
		var rect := Rect2i(at.x + _x[i], at.y + _y[i], _w[i], _scale)
		drawer.px_rect(rect, lit if _lit[i] == 1 else body)
