class_name CharmerJaws
extends RefCounted
## The jaws of the Charmer's snake as they close over whoever it bites, for every look in which it
## does: open they come from above and below, and shut they are seen for a moment.

## The upper one: `m` its gums and `w` its teeth. The lower one is the same upside down.
const JAW: Array[String] = ["..mmmmmmm..", ".mm.....mm.", ".ww.w.w.ww.", "..w.....w.."]
## How far each is from the middle, wide open; the seconds they close in, and are seen shut for.
const GAPE: float = 8.0
const SNAPS: float = 0.1
const SHUT: float = 0.16

var _look: CharmerLook


func _init(look: CharmerLook) -> void:
	_look = look


## Draws them over one that is bitten at [param at], [param open] of the way open, from 0 to 1, the
## lower one no lower than row [param floor_at].
func draw(at: Vector2, open: float, floor_at: float = INF) -> void:
	var ink: CharmerInk = _look.ink
	var gums: Color = _look.tone().colour
	var middle: Vector2 = at.round()
	var off: float = roundf(GAPE * open)
	var under: float = minf(middle.y + JAW.size() - 1.0 + off, floor_at)
	ink.clear()
	for y: int in JAW.size():
		var row: String = JAW[y]
		for x: int in row.length():
			if row[x] == ".":
				continue
			var colour: Color = Color.WHITE if row[x] == "w" else gums
			var across: float = middle.x + x - row.length() / 2
			ink.put(Vector2(across, middle.y - JAW.size() - off + y), colour)
			ink.put(Vector2(across, under - y), colour)
	ink.draw_on(_look.drawer)


## Draws them shut over each of [param those], [param since] seconds after they were bitten.
func draw_shut(those: CharmerLook.Reached, since: float) -> void:
	if since >= SHUT:
		return
	for i: int in those.ids.size():
		draw(_look.struck_at(those, i), 0.0)
